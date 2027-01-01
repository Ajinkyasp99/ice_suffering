class_name PlaneSmoke
extends MultiMeshInstance3D
## Smoke from the two exhaust pipes under the nose of the plane. A fixed pool of puffs. Each is written once, when it
## leaves the pipe, and the shader lets it fly.

const COUNT: int = 220
const SHADER: Shader = preload("res://vfx/shaders/exhaust.gdshader")
const PICTURE: Texture2D = preload("res://vfx/puffs.png")

## Puffs a second from each pipe. Dark goes from 0 to 1 black, and pace is how fast the plane goes.
var rate: float = 0.0
var dark: float = 0.0
var thick: float = 0.0
var pace: float = 0.0
var climb: float = 0.0
var flying: bool = false

var _material: ShaderMaterial = ShaderMaterial.new()
var _next: int = 0
var _clock: float = 0.0
var _owed: float = 0.0
## Where the pipes were in the last picture. z is metres along the way, below zero.
var _last: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter("puffs", PICTURE)
	MoodLight.add(_material)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -300, -460), Vector3(400, 600, 520))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.custom_aabb = custom_aabb
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = COUNT
	for i: int in COUNT:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


## One faint puff, so that the graphics card prepares itself while loading.
func warm_up(place: Vector3) -> void:
	_put(place, Vector3.ZERO, 0.0, 0.3, 0.01, 0.0, 0.01, 0.0)


func step(delta: float, plane: Transform3D, travelled: float) -> void:
	_clock += delta
	_material.set_shader_parameter("clock", _clock)
	_owed = _owed + rate * delta if rate > 0.0 else 0.0
	var count: int = floori(_owed)
	_owed -= count
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var now: Vector3 = plane * (PlaneModel.PIPE * Vector3(side, 1.0, 1.0)) - Vector3(0.0, 0.0, travelled)
		var old: Vector3 = _last[i] if _last[i].distance_to(now) < 4.0 else now
		_last[i] = now
		for k: int in count:
			# Spread between this picture and the one before, so that the stream has no gaps.
			var part: float = (k + _rng.randf()) / count
			var speed: Vector3 = Vector3(side * _rng.randf_range(0.1, 0.5) + _rng.randf_range(-0.3, 0.3),
				(_rng.randf_range(-2.6, -1.4) if flying else _rng.randf_range(0.2, 0.9)) + climb * 0.42,
				_rng.randf_range(3.0, 6.0) - pace * _rng.randf_range(0.35, 0.5))
			_put(old.lerp(now, part), speed, (1.0 - part) * delta, _rng.randf_range(0.75, 1.2) if flying else _rng.randf_range(0.9, 1.7),
				_rng.randf_range(0.8, 1.25), dark * _rng.randf_range(0.75, 1.0), thick, 0.0)
	_material.set_shader_parameter("travelled", travelled)


## "travelled" of a puff is left at 0, because its place is already counted from the start of the slope.
func _put(place: Vector3, speed: Vector3, age: float, seconds: float, size: float, black: float, solid: float, travelled: float) -> void:
	multimesh.set_instance_transform(_next, Transform3D(speed, Vector3(_clock - age, seconds, size), Vector3(_rng.randf() * TAU, float(_next % 4), travelled), place))
	multimesh.set_instance_color(_next, Color(black, solid, 0.0))
	_next = (_next + 1) % COUNT
