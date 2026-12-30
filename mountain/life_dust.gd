class_name LifeDust
extends MultiMeshInstance3D
## Smoke, breath, snow thrown up by hooves, and flames, all on the mountains. A fixed pool of soft grains.

const COUNT: int = 150
## Kept between rides. Otherwise every return to the start would prepare the shader again.
const SHADER: Shader = preload("res://vfx/shaders/dust.gdshader")

## x, height, and distance along the slope.
var _place: PackedVector3Array = []
var _speed: PackedVector3Array = []
var _age: PackedFloat32Array = []
var _life: PackedFloat32Array = []
var _size: PackedFloat32Array = []
var _grow: PackedFloat32Array = []
var _pull: PackedFloat32Array = []
var _colour: PackedColorArray = []
var _next: int = 0
var _alive: int = 0


func _init() -> void:
	_place.resize(COUNT)
	_speed.resize(COUNT)
	_age.resize(COUNT)
	_life.resize(COUNT)
	_size.resize(COUNT)
	_grow.resize(COUNT)
	_pull.resize(COUNT)
	_colour.resize(COUNT)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	MoodLight.add(material)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = COUNT
	custom_aabb = AABB(Vector3(-90, -150, -200), Vector3(180, 340, 260))
	for i: int in COUNT:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func add(place: Vector3, speed: Vector3, seconds: float, size: float, colour: Color, grow: float, pull: float) -> void:
	if _life[_next] <= 0.0:
		_alive += 1
	_place[_next] = place
	_speed[_next] = speed
	_age[_next] = 0.0
	_life[_next] = seconds
	_size[_next] = size
	_colour[_next] = colour
	_grow[_next] = grow
	_pull[_next] = pull
	_next = (_next + 1) % COUNT


func step(delta: float, travelled: float) -> void:
	if _alive == 0:
		return
	for i: int in COUNT:
		if _life[i] <= 0.0:
			continue
		_age[i] += delta
		if _age[i] >= _life[i]:
			_life[i] = 0.0
			_alive -= 1
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		_speed[i].y -= _pull[i] * delta
		_place[i] += _speed[i] * delta
		var part: float = _age[i] / _life[i]
		var at: Vector3 = _place[i]
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.01, _size[i] + _grow[i] * _age[i])), Vector3(at.x, at.y, travelled - at.z)))
		multimesh.set_instance_color(i, Color(_colour[i], _colour[i].a * (1.0 - part) * minf(1.0, part * 9.0)))
