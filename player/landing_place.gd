class_name LandingPlace
extends Node3D
## Where a rider comes down out of the air: a ring on the snow, blue where the landing is good, and flags beside the ice.
## The aeroplane and the balloon both use it.

const SHOWN_AHEAD: float = 330.0
const RING_SIZE: float = 4.2
const RING_SHADER: Shader = preload("res://vfx/shaders/landing.gdshader")
const FLAG: ArrayMesh = preload("res://items/models/flag.res")
const FLAG_GAP: float = 16.0
## The forecast is worked out only in every such picture, and the ring follows it softly.
const FORECAST_EVERY: int = 4

var _run: SlopeRun
var _ring: MeshInstance3D
var _ring_look: ShaderMaterial = ShaderMaterial.new()
var _flags: MultiMesh = MultiMesh.new()
## x, height and distance of each flag, and its age.
var _flag_spots: PackedVector4Array = []
var _clock: float = 0.0
var _end: Vector3
var _end_x: SoftValue = SoftValue.new()
var _end_d: SoftValue = SoftValue.new()
var _good: SoftValue = SoftValue.new()
var _pictures: int = 0


func _init(run: SlopeRun, flags: int) -> void:
	_run = run
	_ring = MeshInstance3D.new()
	var flat: PlaneMesh = PlaneMesh.new()
	flat.size = Vector2.ONE * 2.0
	_ring.mesh = flat
	_ring_look.shader = RING_SHADER
	MoodLight.add(_ring_look)
	_ring.material_override = _ring_look
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flags.transform_format = MultiMesh.TRANSFORM_3D
	_flags.mesh = FLAG
	_flags.instance_count = flags
	var flag_node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	flag_node.multimesh = _flags
	flag_node.material_override = ItemLook.scenery()
	flag_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag_node.custom_aabb = AABB(Vector3(-90, -200, -900), Vector3(180, 400, 960))
	add_child(_ring)
	add_child(flag_node)
	_flag_spots.resize(flags)
	_flag_spots.fill(Vector4(0.0, 0.0, -1000.0, 0.0))


## Everything is drawn a few times, tiny, while loading.
func warm_up(tiny: Transform3D) -> void:
	_ring.transform = tiny
	_ring_look.set_shader_parameter("shown", 0.01)
	for i: int in _flag_spots.size():
		_flags.set_instance_transform(i, tiny)


## Pairs of flags along the ice from this distance on.
func put_flags(first: int, count: int, from: float, half: float) -> void:
	for i: int in count:
		var d: float = from + FLAG_GAP * floorf(i * 0.5)
		var x: float = _run.terrain.path_x(d) + half * (-1.0 if i % 2 == 0 else 1.0)
		_flag_spots[first + i] = Vector4(x, _run.terrain.height(x, d), d, 0.0)


func show_flags(delta: float) -> void:
	_clock += delta
	for i: int in _flag_spots.size():
		var spot: Vector4 = _flag_spots[i]
		var ahead: float = spot.z - _run.view_distance
		if ahead < -40.0 or ahead > SHOWN_AHEAD:
			_flags.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, 0.0, 100.0)))
			continue
		spot.w += delta
		_flag_spots[i] = spot
		var turn: Basis = Basis(Vector3.UP, 0.16 * sin(_clock * 2.6 + spot.z) + (PI if i % 2 == 0 else 0.0))
		_flags.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * 0.9 * maxf(smoothstep(0.0, 0.7, spot.w), 0.001)), Vector3(spot.x, spot.y, -ahead)))


## The rider begins to fall. "end" is x, distance, and 1 for a good landing.
func begin(end: Vector3) -> void:
	_end = end
	_end_x = SoftValue.new(end.x)
	_end_d = SoftValue.new(end.y)
	_good = SoftValue.new(end.z)


## "forecast" gives the place where the rider comes down as things are now.
func show_ring(delta: float, forecast: Callable, shown: float) -> void:
	_ring.visible = shown > 0.0
	if not _ring.visible:
		return
	_pictures += 1
	if _pictures % FORECAST_EVERY == 0:
		_end = forecast.call(_run.rider) as Vector3
	var x: float = _end_x.follow(_end.x, 9.0, delta)
	var d: float = _end_d.follow(_end.y, 9.0, delta)
	var terrain: SlopeTerrain = _run.terrain
	var along: Vector3 = Vector3(0.0, terrain.height(x, d + 2.5) - terrain.height(x, d - 2.5), -5.0).normalized()
	var across: Vector3 = Vector3(5.0, terrain.height(x + 2.5, d) - terrain.height(x - 2.5, d), 0.0).normalized()
	_ring.transform = Transform3D(Basis(across * RING_SIZE, along.cross(across) * -RING_SIZE, along * -RING_SIZE), Vector3(x, terrain.height(x, d) + 0.2, _run.view_distance - d))
	_ring_look.set_shader_parameter("good", clampf(_good.follow(_end.z, 14.0, delta), 0.0, 1.0))
	_ring_look.set_shader_parameter("shown", shown)
