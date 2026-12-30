class_name ItemLook
extends RefCounted
## How the models in items/models are drawn. tools/bake_items.sh makes them.

## Kept between rides. Otherwise every return to the start would prepare the shader again.
const SHADER: Shader = preload("res://vfx/shaders/item.gdshader")

static var _pickup: ShaderMaterial
static var _scenery: ShaderMaterial


## For things that wait to be picked up, and the pack on the rider's back. They stay bright at night.
static func pickup() -> ShaderMaterial:
	if _pickup == null:
		_pickup = _made(false, 0.55)
	return _pickup


## For signs, flags and gates. They dissolve when they are passed, like the trees.
static func scenery() -> ShaderMaterial:
	if _scenery == null:
		_scenery = _made(true, 0.12)
	return _scenery


static func add(parent: Node3D, mesh: ArrayMesh, material: ShaderMaterial = pickup()) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func _made(passes: bool, glow: float) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = SHADER
	made.set_shader_parameter("scenery", passes)
	made.set_shader_parameter("glow", glow)
	MoodLight.add(made)
	return made
