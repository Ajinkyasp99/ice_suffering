class_name WingTrails
extends MeshInstance3D
## Thin white trails that the wing tips draw in the air, so that a full roll leaves a corkscrew behind.

const SECONDS: float = 0.6
const MOST: int = 36
const SHADER: Shader = preload("res://vfx/shaders/vapour.gdshader")


class Mark:
	var place: Vector3
	var age: float = 0.0
	var strength: float


var _marks: Array[Array] = [[], []]
var _shape: ImmediateMesh = ImmediateMesh.new()


func _init() -> void:
	mesh = _shape
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	MoodLight.add(material)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-80, -200, -80), Vector3(160, 400, 160))


## A small faint stroke, so that the graphics card prepares itself while loading.
func warm_up(place: Vector3) -> void:
	visible = true
	_shape.clear_surfaces()
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in 3:
		_shape.surface_set_color(Color(1, 1, 1, 0.01))
		_shape.surface_set_uv(Vector2(0, 0.5))
		_shape.surface_add_vertex(place + Vector3(0.01 * i, 0.01 * (i % 2), 0))
	_shape.surface_end()


## "moved" is how many metres the world went past since the last picture.
func step(delta: float, plane: Transform3D, moved: float, strength: float, eye: Vector3) -> void:
	var any: bool = false
	for i: int in 2:
		var marks: Array = _marks[i]
		for mark: Mark in marks:
			mark.place.z += moved
			mark.age += delta
		while not marks.is_empty() and ((marks[-1] as Mark).age > SECONDS or marks.size() >= MOST):
			marks.pop_back()
		if strength > 0.01:
			var mark: Mark = Mark.new()
			mark.place = plane * (PlaneModel.WING_TIP * Vector3(-1.0 if i == 0 else 1.0, 1.0, 1.0))
			mark.strength = strength
			marks.push_front(mark)
		any = any or marks.size() > 1
	if visible:
		_shape.clear_surfaces()
	visible = any
	if not any:
		return
	for marks: Array in _marks:
		if marks.size() < 2:
			continue
		_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k: int in marks.size():
			var mark: Mark = marks[k]
			var way: Vector3 = (marks[mini(k + 1, marks.size() - 1)] as Mark).place - (marks[maxi(k - 1, 0)] as Mark).place
			var part: float = mark.age / SECONDS
			var side: Vector3 = (eye - mark.place).cross(way).normalized() * (0.05 + 0.13 * part)
			# It thins out before it could pass close to the camera.
			var seen: float = 0.75 * mark.strength * (1.0 - part) * smoothstep(3.0, 8.0, eye.distance_to(mark.place))
			for edge: float in [0.0, 1.0]:
				_shape.surface_set_color(Color(1.0, 1.0, 1.0, seen))
				_shape.surface_set_uv(Vector2(0.0, edge))
				_shape.surface_add_vertex(mark.place + side * (1.0 - 2.0 * edge))
		_shape.surface_end()
