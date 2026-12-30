class_name LifeLook
extends RefCounted
## The materials and simple things of the mountain scenes. Each material is made once and shared.

const SHADER: Shader = preload("res://vfx/shaders/life.gdshader")

const SHADE: Shader = preload("res://vfx/shaders/shade.gdshader")

static var _shade: ShaderMaterial
static var _plain: ShaderMaterial
static var _spotted: ShaderMaterial
static var _lamps: ShaderMaterial
static var _stone: ShaderMaterial


static func plain() -> ShaderMaterial:
	if _plain == null:
		_plain = _make({"glow": 0.45})
	return _plain


## For the snow leopards.
static func spotted() -> ShaderMaterial:
	if _spotted == null:
		_spotted = _make({"glow": 0.45, "spots": true})
	return _spotted


## For tents and houses, whose windows shine by themselves.
static func lamps() -> ShaderMaterial:
	if _lamps == null:
		_lamps = _make({"glow": 0.18, "lamps": true})
	return _lamps


static func stone() -> ShaderMaterial:
	if _stone == null:
		_stone = _make({"glow": 0.12})
	return _stone


static func _make(values: Dictionary) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = SHADER
	for key: String in values:
		made.set_shader_parameter(key, values[key])
	MoodLight.add(made)
	return made


static func model(title: String) -> Mesh:
	return (load("res://mountain/models/%s.res" % title) as CharacterMesh).mesh


static func thing(title: String, material: Material) -> MeshInstance3D:
	return shown(model(title), material)


static func shown(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Room for this many soft shadows, drawn in one go.
static func shades(room: int) -> MultiMeshInstance3D:
	if _shade == null:
		_shade = ShaderMaterial.new()
		_shade.shader = SHADE
		# On the snow, but under smoke and powder.
		_shade.render_priority = -5
		MoodLight.add(_shade)
	var quad: QuadMesh = QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	var meshes: MultiMesh = MultiMesh.new()
	meshes.transform_format = MultiMesh.TRANSFORM_3D
	meshes.use_colors = true
	meshes.mesh = quad
	meshes.instance_count = room
	meshes.visible_instance_count = 0
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = meshes
	node.material_override = _shade
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A cloth between two poles. "row" is its picture in vfx/banners.png, from the top, and "tall" its height.
static func banner(row: int, width: float, tall: float, up: float) -> Node3D:
	var group: Node3D = Node3D.new()
	var kit: MeshKit = MeshKit.new()
	for side: float in [-0.5, 0.5]:
		kit.ring(Vector3(side * width, -1.5, 0.0), Vector3(side * width, up + 0.4, 0.0), 0.07, 0.055, 6, Color(0.36, 0.25, 0.18))
	group.add_child(shown(kit.done(), plain()))
	var cloth: ShaderMaterial = ShaderMaterial.new()
	cloth.shader = load("res://vfx/shaders/cloth.gdshader") as Shader
	cloth.set_shader_parameter("pictures", load("res://vfx/banners.png"))
	cloth.set_shader_parameter("row", float(row))
	MoodLight.add(cloth)
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = Vector2(width, tall)
	sheet.subdivide_width = 23
	var node: MeshInstance3D = shown(sheet, cloth)
	node.position.y = up - 0.35
	group.add_child(node)
	return group
