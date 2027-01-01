class_name Scenery
extends Node3D
## Trees, stones, arches and boost pads. Every kind is one MultiMesh, and an item that
## falls behind moves to the front. Nothing is created or freed during a run.

## Far enough for the look back at an avalanche.
const BEHIND: float = 62.0
## Item positions are stored relative to an anchor, which moves before numbers get large. That writes every item again
## in one picture, so it is rare.
const REANCHOR: float = 4000.0
const ARCH_SALT: int = 80
const ARCH_SPACING: float = 940.0
## Trees up to this far ahead have all their branches. Those further away are a light copy.
const FINE: float = 55.0
const WOODS: int = 330
const WOOD_SPACING: float = 1.35

## Kept between rides. Otherwise every return to the start would prepare the shaders again.
const TREE_SHADER: Shader = preload("res://vfx/shaders/tree.gdshader")
const STONE_SHADER: Shader = preload("res://vfx/shaders/stone.gdshader")
const BRANCH: Texture2D = preload("res://vfx/branch.png")
const NOISE: Texture2D = preload("res://vfx/snow_noise.png")

const CRAG_SHADER: Shader = preload("res://vfx/shaders/crag.gdshader")
const CRAGS: Array[ArrayMesh] = [preload("res://track/crag_wall.res"), preload("res://track/crag_tower.res"), preload("res://track/crag_rib.res")]
const FLAG: ArrayMesh = preload("res://items/models/flag.res")
const START_GATE: ArrayMesh = preload("res://items/models/gate_start.res")
const BEST_GATE: ArrayMesh = preload("res://items/models/gate_best.res")

const HIDDEN: Transform3D = Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

class Kind:
	var layout: ObstacleLayout
	var meshes: MultiMeshInstance3D
	var count: int
	var next: int = 0
	## Kinds that share one line of places take turns.
	var step: int = 1
	## Turned to the valley, because it is made for a steep mountain.
	var faces_valley: bool = false
	## The slot furthest behind, and the next slot the rider will reach.
	var oldest: int = 0
	var ahead: int = 0
	var index: PackedInt32Array = []
	var sizes: PackedFloat32Array = []
	var place: PackedVector4Array = [] # x, y, distance, half width as drawn (0 for none)
	## The full models near the rider, if the kind has a light one for further away, and the next slot to get one.
	var fine: MultiMeshInstance3D
	var fine_next: int = 0
	var fine_until: int = 0


@export var run: SlopeRun

var _kinds: Array[Kind] = []
var _pads: Kind
var _arches: Kind
## Trees that only fill the mountains. Nobody can reach them.
var _woods: Kind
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
	var needles: ShaderMaterial = _painted(TREE_SHADER, "branch", BRANCH)
	var granite: ShaderMaterial = _painted(STONE_SHADER, "noise_map", NOISE)
	_add_fine(_add(NatureKit.spruce(3, 7.4, 2.5, 6, 5, true), 70, solids[0], needles), NatureKit.spruce(3, 7.4, 2.5, 11, 8))
	_add_fine(_add(NatureKit.spruce(8, 8.4, 2.4, 6, 5, true), 37, solids[1], needles), NatureKit.spruce(8, 8.4, 2.4, 12, 7))
	_add(NatureKit.stones(1, Vector3(1.9, 1.9, 1.7)), 22, solids[2], granite)
	_add_crags()
	_add(NatureKit.stones(6, Vector3(2.1, 2.3, 1.9)), 13, solids[3], granite)
	_add(FLAG, 17, _plain(70, 22.0, 0.5, 0.5, 1.0), ItemLook.scenery())
	_arches = _add(MeshKit.arch(rng), 1, _plain(ARCH_SALT, ARCH_SPACING, 0.0, 0.0, 1.0))
	var flat: ShaderMaterial = _material.duplicate() as ShaderMaterial
	flat.set_shader_parameter("stays", true)
	MoodLight.add(flat)
	_pads = _add(MeshKit.pad(), 3, _plain(90, SlopeTerrain.KICKER_CELL, 0.0, 0.0, 1.0), flat)
	_woods = _add(NatureKit.spruce(5, 7.8, 2.7, 6, 5, true), WOODS, _plain(100, WOOD_SPACING, 0.0, 0.0, 1.0), needles)
	_add_fine(_woods, NatureKit.spruce(5, 7.8, 2.7, 8, 6))
	for kind: Kind in _kinds:
		for slot: int in kind.count:
			_place(kind, slot)
		_refine(kind, 0.0)
	_add_marker(START_GATE, 48.0, "")
	if run.best > 60:
		_add_marker(BEST_GATE, run.best, "BEST %d m" % run.best)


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
		_refine(kind, rider.distance)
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
			if spot.z < best.z and spot.z - run.rider.distance > 25.0 and absf(run.terrain.off_middle(spot.x, spot.z)) < 15.0:
				best = spot
		line += " %s=%.1f %sd=%.0f" % [kind.layout.title, best.x, kind.layout.title, best.z]
	Trace.write(line)


func _meet(kind: Kind, slot: int) -> void:
	var rider: SlopeRider = run.rider
	var spot: Vector4 = kind.place[slot]
	if kind == _pads:
		if absf(rider.x - spot.x) < spot.w and rider.y < spot.y + 3.0 and not rider.is_flying():
			rider.boost()
			run.boosted.emit()
		return
	var gap: float = kind.layout.gap(spot, rider.x, rider.y)
	if gap >= 0.0:
		if gap < ObstacleLayout.CLOSE:
			run.count_close_call()
	elif run.is_safe() or run.powers.take_hit():
		# It breaks to pieces on the shield, or when the player could not see it.
		Trace.write("saved from %s at %.0f m" % [kind.layout.title, spot.z])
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
	node.material_override = ItemLook.scenery()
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
		label.pixel_size = 0.0078
		label.outline_size = 0
		label.modulate = Color(1.0, 0.89, 0.48)
		# On the board that hangs from the arch.
		label.position = Vector3(0, 7.6, 0.42)
		node.add_child(label)


static func _painted(shader: Shader, map: String, picture: Texture2D) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = shader
	made.set_shader_parameter(map, picture)
	MoodLight.add(made)
	return made


## The distance of the n-th arch. Its feet stand on the mountains to both sides.
static func arch_at(terrain: SlopeTerrain, n: int) -> float:
	return ObstacleLayout.FIRST + (n + 0.7 * terrain.roll(n, ARCH_SALT)) * ARCH_SPACING


## Metres from here to the nearest arch. Below 0 when it is behind.
static func near_arch(terrain: SlopeTerrain, distance: float) -> float:
	var best: float = INF
	var n: int = maxi(1, floori((distance - ObstacleLayout.FIRST) / ARCH_SPACING))
	for i: int in range(n - 1, n + 2):
		var ahead: float = arch_at(terrain, i) - distance
		best = ahead if absf(ahead) < absf(best) else best
	return best


## The large rocks on the mountains.
func _add_crags() -> Array[Kind]:
	var granite: ShaderMaterial = _painted(CRAG_SHADER, "noise_map", NOISE)
	var made: Array[Kind] = []
	for i: int in CRAGS.size():
		var kind: Kind = _add(CRAGS[i], 5, _plain(50, 27.0, 36.0, 60.0, 1.9), granite)
		kind.next = i
		kind.step = CRAGS.size()
		kind.faces_valley = true
		made.append(kind)
	return made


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


## Gives a kind full models for the ones near the rider.
func _add_fine(kind: Kind, mesh: ArrayMesh) -> void:
	var count: int = mini(kind.count, ceili((BEHIND + FINE) / kind.layout.spacing) + 3)
	kind.fine = _many(mesh, count, kind.meshes.material_override as ShaderMaterial)
	for i: int in count:
		kind.fine.multimesh.set_instance_transform(i, HIDDEN)


## Swaps the light model for the full one as items come near.
func _refine(kind: Kind, distance: float) -> void:
	if kind.fine == null:
		return
	if kind.fine_until <= kind.index[kind.oldest]:
		# After a jump over the whole line.
		kind.fine_next = kind.oldest
	while kind.fine_until < kind.next and kind.place[kind.fine_next].z < distance + FINE:
		var slot: int = kind.fine_next
		kind.fine_until = kind.index[slot] + 1
		kind.fine_next = (slot + 1) % kind.count
		_write(kind, slot)


func _add(mesh: ArrayMesh, count: int, layout: ObstacleLayout, material: ShaderMaterial = _material) -> Kind:
	var kind: Kind = Kind.new()
	kind.layout = layout
	kind.count = count
	kind.sizes.resize(count)
	kind.index.resize(count)
	kind.place.resize(count)
	kind.meshes = _many(mesh, count, material)
	_kinds.append(kind)
	return kind


func _many(mesh: ArrayMesh, count: int, material: ShaderMaterial) -> MultiMeshInstance3D:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = count
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, -120, -800.0 - REANCHOR), Vector3(400, 340, 900.0 + REANCHOR))
	add_child(node)
	return node


## Gives a slot the next position along the slope.
func _place(kind: Kind, slot: int) -> void:
	var n: int = kind.next
	kind.next += kind.step
	kind.index[slot] = n
	var terrain: SlopeTerrain = run.terrain
	var layout: ObstacleLayout = kind.layout
	var spot: Vector4 = layout.spot(terrain, n)
	if kind == _woods:
		spot = _wood_at(n)
	elif kind == _arches:
		spot.x = terrain.path_x(spot.z)
	elif kind == _pads:
		spot = Vector4(terrain.path_x(spot.z), terrain.height(terrain.path_x(spot.z), spot.z), spot.z, 3.4)
	elif layout.near_x == layout.far_x and layout.near_x > 0.0:
		# Flags stand in pairs.
		spot.z = ObstacleLayout.FIRST + floorf(n * 0.5) * layout.spacing * 2.0
		spot.x = terrain.path_x(spot.z) + (Route.width(spot.z) + layout.near_x) * (1.0 if n % 2 == 0 else -1.0)
		spot.y = terrain.height(spot.x, spot.z)
	if kind != _pads and kind != _arches and not layout.stands_on_slope(terrain, n) and run.life.blocks(spot.x, spot.z):
		# Up in the forest, so that nothing hides the people and animals on the terrace.
		var middle: float = terrain.path_x(spot.z)
		spot.x = middle + signf(spot.x - middle) * (LifeLine.OUTER + 3.0 + 14.0 * terrain.roll(n, layout.salt + 6))
		spot.y = terrain.height(spot.x, spot.z)
	if layout.stands_on_slope(terrain, n) and (run.planes.blocks(spot.x, spot.z) or run.balloons.blocks(spot.x, spot.z)):
		# Left out: here an aeroplane spreads its wings, or a rider looks up at the ladder of the balloon.
		spot.w = 0.0
		kind.sizes[slot] = 0.0001
		kind.place[slot] = spot
		_write(kind, slot)
		return
	kind.sizes[slot] = layout.size(terrain, n) if kind != _woods else lerpf(0.8, 1.7, terrain.roll(n, 103)) + (0.45 if Route.kind_at(spot.z) == Route.FOREST else 0.0)
	kind.place[slot] = spot
	_write(kind, slot)


## The place of the n-th tree that only fills the mountains: everywhere on them, and close to the slope in a forest.
func _wood_at(n: int) -> Vector4:
	var terrain: SlopeTerrain = run.terrain
	var at: float = (n + 0.7 * terrain.roll(n, 100)) * WOOD_SPACING - BEHIND
	var deep: float = smoothstep(Route.BLEND, 0.0, absf(at - Route.middle(2, maxi(0, floori((at - Route.FIRST) / Route.PERIOD)))) - Route.HALVES[2])
	var out: float = lerpf(lerpf(6.0, 58.0, pow(terrain.roll(n, 102), 1.4)), lerpf(2.6, 19.0, terrain.roll(n, 102)), deep)
	var middle: float = terrain.path_x(at)
	var x: float = middle + (1.0 if terrain.roll(n, 101) > 0.5 else -1.0) * (Route.width(at) + out + 44.0 * smoothstep(0.0, 0.35, Route.wall(at)))
	return Vector4(x, terrain.height(x, at), at, 0.0)


## How an item stands on the snow.
func _stand(kind: Kind, slot: int) -> Transform3D:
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
	elif kind.faces_valley:
		var turn: float = 0.5 * (run.terrain.roll(n, kind.layout.salt + 5) - 0.5)
		basis_ = Basis(Vector3.UP, turn if run.terrain.off_middle(spot.x, spot.z) < 0.0 else PI + turn)
	return Transform3D(basis_.scaled(Vector3.ONE * size), Vector3(spot.x, y, _anchor - spot.z))


func _write(kind: Kind, slot: int) -> void:
	var n: int = kind.index[slot]
	var there: Transform3D = _stand(kind, slot)
	if kind.fine != null and n < kind.fine_until:
		kind.fine.multimesh.set_instance_transform(n % kind.fine.multimesh.instance_count, there)
		there = HIDDEN
	kind.meshes.multimesh.set_instance_transform(slot, there)
