class_name LifeDust
extends MultiMeshInstance3D
## Smoke, breath, snow thrown up by hooves, and flames, all on the mountains. A fixed pool of soft grains. Each is
## written once, and the shader lets it fly.

const COUNT: int = 150
## Kept between rides. Otherwise every return to the start would prepare the shader again.
const SHADER: Shader = preload("res://vfx/shaders/dust.gdshader")

var _material: ShaderMaterial = ShaderMaterial.new()
var _next: int = 0
var _clock: float = 0.0


func _init() -> void:
	_material.shader = SHADER
	MoodLight.add(_material)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-90, -150, -200), Vector3(180, 340, 260))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.custom_aabb = custom_aabb
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = COUNT
	for i: int in COUNT:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


## "place" and "speed" are x, height, and metres along the slope.
func add(place: Vector3, speed: Vector3, seconds: float, size: float, colour: Color, grow: float, pull: float) -> void:
	multimesh.set_instance_transform(_next, Transform3D(
		Vector3(speed.x, speed.y, -speed.z), Vector3(_clock, seconds, size), Vector3(pull, grow, 0.0), Vector3(place.x, place.y, -place.z)))
	multimesh.set_instance_color(_next, colour)
	_next = (_next + 1) % COUNT


func step(delta: float, travelled: float) -> void:
	_clock += delta
	_material.set_shader_parameter("clock", _clock)
	_material.set_shader_parameter("travelled", travelled)
