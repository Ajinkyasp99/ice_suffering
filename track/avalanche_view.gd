class_name AvalancheView
extends MultiMeshInstance3D
## The wall of tumbling snow behind the rider, and snowballs that roll past on both sides. The camera looks ahead,
## so the ends of the wall run forward along the sides of the slope, where they can be seen.
## A fixed pool: nothing is created during a run.

const WALL: int = 54
const RUNNERS: int = 16
const HALF_WIDTH: float = 36.0
const FLANK_LEAD: float = 74.0
const FAR: float = 130.0
## Runners keep this far from the rider's line, so that they never look like something to steer around.
const CLEAR: float = 4.5
## Snow of the wall that is level with the rider or ahead stays this far from the rider's line, plus its own size.
const WALL_CLEAR: float = 7.5

@export var run: SlopeRun

var _shown: float = FAR
var _clock: float = 0.0
var _side: PackedFloat32Array = []
var _size: PackedFloat32Array = []
var _runner: PackedVector2Array = [] # sideways place, metres ahead
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _first_frames: int = 3


func _ready() -> void:
	_rng.seed = 21
	# Round and white, so that it is snow and not one more rock.
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.8
	ball.radial_segments = 16
	ball.rings = 8
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ball
	multimesh.instance_count = WALL + RUNNERS
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://vfx/shaders/solid.gdshader") as Shader
	material.set_shader_parameter("vertex_colours", true)
	material.set_shader_parameter("tint", Color(0.84, 0.91, 0.97))
	MoodLight.add(material)
	material_override = material
	custom_aabb = AABB(Vector3(-150, -150, -200), Vector3(300, 300, 350))
	for i: int in WALL + RUNNERS:
		_side.append((i + 0.5) / WALL * 2.0 - 1.0 if i < WALL else 0.0)
		_size.append(_rng.randf_range(2.6, 5.6) if i < WALL else _rng.randf_range(0.5, 1.2))
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(run.view_x, run.view_y, 0.0)))
	for i: int in RUNNERS:
		_runner.append(Vector2.ZERO)
	run.avalanche.started.connect(func() -> void:
		visible = true
		_first_frames = 0
		_shown = FAR
		for i: int in RUNNERS:
			_start_runner(i, -_rng.randf_range(20.0, 90.0)))


func _process(delta: float) -> void:
	if not visible:
		return
	# Drawn once, tiny, while loading. Otherwise the first avalanche would stop the picture for a moment.
	if _first_frames > 0:
		_first_frames -= 1
		visible = _first_frames > 0
		return
	_clock += delta
	var chasing: bool = run.avalanche.is_on()
	if run.buried:
		_shown = move_toward(_shown, -30.0, delta * 60.0)
	else:
		_shown = lerpf(_shown, run.avalanche.gap, 1.0 - exp(-3.0 * delta)) if chasing else _shown + delta * 38.0
	if _shown > FAR + 20.0:
		visible = false
		return
	for i: int in WALL:
		var side: float = _side[i]
		var roll: float = _clock * 3.4 + i * 2.4
		var ahead: float = -_shown + FLANK_LEAD * pow(absf(side), 1.4) + 5.0 * sin(roll * 0.7)
		var x: float = side * HALF_WIDTH + 1.5 * sin(roll)
		if not run.buried:
			var off: float = x - run.view_x
			var least: float = (WALL_CLEAR + _size[i]) * smoothstep(-14.0, -4.0, ahead)
			x = run.view_x + (signf(off) if off != 0.0 else 1.0) * maxf(absf(off), least)
		var y: float = run.terrain.height(x, run.view_distance + ahead) + _size[i] * (0.35 + 0.45 * absf(sin(roll)))
		_put(i, Vector3(x, y, -ahead), Vector3(-roll, i, 0.4 * sin(roll)), _size[i])
	for i: int in RUNNERS:
		_runner[i].y += delta * (16.0 + 9.0 * _size[WALL + i])
		if _runner[i].y > 75.0 and chasing:
			_start_runner(i, -_rng.randf_range(8.0, 45.0))
		var away: float = _runner[i].x - run.view_x
		var x: float = run.view_x + (signf(away) if away != 0.0 else 1.0) * maxf(absf(away), CLEAR)
		var size: float = _size[WALL + i]
		var y: float = run.terrain.height(x, run.view_distance + _runner[i].y) + size * 0.7 + absf(sin(_clock * 4.0 + i)) * 1.2
		_put(WALL + i, Vector3(x, y, -_runner[i].y), Vector3(-_clock * 7.0 - i, 0.0, 0.0), size if _runner[i].y < 75.0 else 0.001)


func _start_runner(i: int, ahead: float) -> void:
	_runner[i] = Vector2(run.view_x + (1.0 if i % 2 == 0 else -1.0) * _rng.randf_range(CLEAR, 15.0), ahead)


func _put(i: int, place: Vector3, turn: Vector3, size: float) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(turn).scaled(Vector3.ONE * size), place))
