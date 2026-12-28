class_name Scenery
extends Node3D
## Trees, rocks, crystals, arches and boost pads. Every kind is one MultiMesh, and an item that
## falls behind moves to the front. Nothing is created or freed during a run.

const BEHIND: float = 30.0
## Item positions are stored relative to an anchor, which moves before numbers get large.
const REANCHOR: float = 600.0

class Kind:
	var layout: ObstacleLayout
	var meshes: MultiMeshInstance3D
	var count: int
	var next: int = 0
	## The slot furthest behind, and the next slot the rider will reach.
	var oldest: int = 0
	var ahead: int = 0
	var index: PackedInt32Array = []
	var sizes: PackedFloat32Array = []
	var place: PackedVector4Array = [] # x, y, distance, half width as drawn (0 for none)


@export var run: SlopeRun

var _kinds: Array[Kind] = []
var _pads: Kind
var _anchor: float = 0.0
var _markers: Array[Node3D] = []
var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_material.shader = load("res://vfx/shaders/solid.gdshader") as Shader
	_material.set_shader_parameter("vertex_colours", true)
	MoodLight.add(_material)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var solids: Array[ObstacleLayout] = ObstacleLayout.solids()
	_add(MeshKit.pine(rng), 64, solids[0])
	_add(MeshKit.pine(rng), 34, solids[1])
	_add(MeshKit.rocks(rng), 20, solids[2])
	_add(MeshKit.cliff(rng), 14, _plain(50, 27.0, 62.0, 86.0, 1.9))
	_add(MeshKit.crystals(rng), 12, solids[3])
	_add(MeshKit.flag(rng), 16, _plain(70, 22.0, 26.5, 26.5, 1.0))
	_add(MeshKit.arch(rng), 1, _plain(80, 940.0, 0.0, 0.0, 1.0))
	_pads = _add(MeshKit.pad(), 3, _plain(90, SlopeTerrain.KICKER_CELL, 0.0, 0.0, 1.0))
	for kind: Kind in _kinds:
		for slot: int in kind.count:
			_place(kind, slot)
	_add_marker(MeshKit.gate(Color(0.98, 0.45, 0.30)), 48.0, "")
	if run.best > 60:
		_add_marker(MeshKit.gate(Color(1.0, 0.78, 0.22)), run.best, "BEST %d m" % run.best)


## Items stay in order along the slope, so only the front of each line needs a look.
func _physics_process(_delta: float) -> void:
	var rider: SlopeRider = run.rider
	if run.state != SlopeRun.State.RIDING:
		return
	if Trace.enabled() and Engine.get_physics_frames() % 6 == 0:
		_trace_obstacles()
	for kind: Kind in _kinds:
		while kind.place[kind.oldest].z < rider.distance - BEHIND:
			_place(kind, kind.oldest)
			kind.oldest = (kind.oldest + 1) % kind.count
		if kind.layout.radius <= 0.0 and kind != _pads:
			continue
		# Sweep the whole step, so that nothing is skipped at high speed or on a slow frame.
		while kind.place[kind.ahead].z - kind.layout.front() < rider.distance:
			_meet(kind, kind.ahead)
			kind.ahead = (kind.ahead + 1) % kind.count


## Tells tests where the next tree and the next stone on the slope are.
func _trace_obstacles() -> void:
	var line: String = "near"
	for kind: Kind in _kinds:
		if kind.layout.title.is_empty() or kind.layout.on_slope == 0:
			continue
		var best: Vector4 = Vector4(0, 0, INF, 0)
		for spot: Vector4 in kind.place:
			if absf(spot.x) < 25.0 and spot.z < best.z and spot.z - run.rider.distance > 25.0:
				best = spot
		line += " %s=%.1f %sd=%.0f" % [kind.layout.title, best.x, kind.layout.title, best.z]
	Trace.write(line)


func _meet(kind: Kind, slot: int) -> void:
	var rider: SlopeRider = run.rider
	var spot: Vector4 = kind.place[slot]
	if kind == _pads:
		if absf(rider.x - spot.x) < spot.w and rider.y < spot.y + 3.0:
			rider.boost()
			run.boosted.emit()
		return
	var gap: float = kind.layout.gap(spot, rider.x, rider.y)
	if gap >= 0.0:
		if gap < ObstacleLayout.CLOSE:
			run.count_close_call()
	elif run.powers.take_hit():
		# The shield breaks it to pieces.
		Trace.write("shield saves from %s at %.0f m" % [kind.layout.title, spot.z])
		kind.place[slot].w = 0.0
		kind.sizes[slot] = 0.0001
		_write(kind, slot)
		run.snow_burst.emit(Vector3(run.view_x, run.view_y + 0.6, -1.5))
	else:
		Trace.write("hit %s at %.0f m" % [kind.layout.title, spot.z])
		rider.crash(1.0 if rider.x >= spot.x else -1.0)


func _process(_delta: float) -> void:
	if run.view_distance - _anchor > REANCHOR:
		_anchor = run.view_distance
		for kind: Kind in _kinds:
			for slot: int in kind.count:
				_write(kind, slot)
	position.z = run.view_distance - _anchor
	for marker: Node3D in _markers:
		marker.position.z = _anchor - (marker.get_meta("distance") as float)
		marker.visible = absf(marker.position.z + position.z) < 420.0


## The start gate, and a golden gate at the best distance so far.
func _add_marker(mesh: ArrayMesh, distance: float, text: String) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var x: float = run.terrain.path_x(distance)
	node.position = Vector3(x, minf(run.terrain.height(x - 11.0, distance), run.terrain.height(x + 11.0, distance)), 0.0)
	# High enough to pass over the camera.
	node.scale = Vector3.ONE * 1.6
	node.set_meta("distance", distance)
	add_child(node)
	_markers.append(node)
	if not text.is_empty():
		var label: Label3D = Label3D.new()
		label.text = text
		label.font = UiKit.font(700)
		label.font_size = 120
		label.pixel_size = 0.011
		label.outline_size = 0
		label.modulate = Color(0.10, 0.18, 0.38)
		label.position = Vector3(0, 8.3, 0.32)
		node.add_child(label)


## A layout for things that the rider passes through.
func _plain(salt: int, spacing: float, near_x: float, far_x: float, scale_max: float) -> ObstacleLayout:
	var layout: ObstacleLayout = ObstacleLayout.new()
	layout.salt = salt
	layout.spacing = spacing
	layout.near_x = near_x
	layout.far_x = far_x
	layout.scale_min = 1.0
	layout.scale_max = scale_max
	return layout


func _add(mesh: ArrayMesh, count: int, layout: ObstacleLayout) -> Kind:
	var kind: Kind = Kind.new()
	kind.layout = layout
	kind.count = count
	kind.sizes.resize(count)
	kind.index.resize(count)
	kind.place.resize(count)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = count
	kind.meshes = MultiMeshInstance3D.new()
	kind.meshes.multimesh = multimesh
	kind.meshes.material_override = _material
	kind.meshes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kind.meshes.custom_aabb = AABB(Vector3(-200, -120, -1400), Vector3(400, 280, 1500))
	add_child(kind.meshes)
	_kinds.append(kind)
	return kind


## Gives a slot the next position along the slope.
func _place(kind: Kind, slot: int) -> void:
	var n: int = kind.next
	kind.next += 1
	kind.index[slot] = n
	var terrain: SlopeTerrain = run.terrain
	var layout: ObstacleLayout = kind.layout
	var spot: Vector4 = layout.spot(terrain, n)
	if kind == _pads:
		spot = Vector4(terrain.path_x(spot.z), terrain.height(terrain.path_x(spot.z), spot.z), spot.z, 3.4)
	elif layout.near_x == layout.far_x and layout.near_x > 0.0:
		# Flags stand in pairs.
		spot.x = layout.near_x * (1.0 if n % 2 == 0 else -1.0)
		spot.z = ObstacleLayout.FIRST + floorf(n * 0.5) * layout.spacing * 2.0
		spot.y = terrain.height(spot.x, spot.z)
	kind.sizes[slot] = layout.size(terrain, n)
	kind.place[slot] = spot
	_write(kind, slot)


func _write(kind: Kind, slot: int) -> void:
	var spot: Vector4 = kind.place[slot]
	var n: int = kind.index[slot]
	var size: float = kind.sizes[slot]
	var basis_: Basis = Basis(Vector3.UP, run.terrain.roll(n, kind.layout.salt + 5) * TAU)
	var y: float = spot.y
	if kind == _pads:
		basis_ = Basis(Vector3.RIGHT, atan(run.terrain.slope_forward(spot.x, spot.z)))
		y += 0.45
	elif kind.layout.near_x == kind.layout.far_x:
		basis_ = Basis.IDENTITY
	var where: Vector3 = Vector3(spot.x, y, _anchor - spot.z)
	kind.meshes.multimesh.set_instance_transform(slot, Transform3D(basis_.scaled(Vector3.ONE * size), where))
