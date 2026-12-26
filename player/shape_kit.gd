class_name ShapeKit
extends RefCounted
## Small helpers that build characters and rides from simple shapes.

static var _shader: Shader = load("res://vfx/shaders/solid.gdshader") as Shader
## Shared by all joined meshes.
static var _paint: ShaderMaterial
static var _materials: Dictionary[Color, ShaderMaterial] = {}


static func group(parent: Node3D, place: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO) -> Node3D:
	var node: Node3D = Node3D.new()
	node.position = place
	node.rotation = turn
	parent.add_child(node)
	return node


static func add(parent: Node3D, shape: Mesh, colour: Color, place: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO, size: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material(colour)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = place
	node.rotation = turn
	node.scale = size
	parent.add_child(node)
	return node


## Joins the shapes under a node into one mesh, because every separate shape costs drawing time.
## Nodes in "moving" stay separate, so that they can still be animated.
static func merge(root: Node3D, moving: Array[Node3D] = []) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if _gather(root, Transform3D.IDENTITY, moving, tool) == 0:
		return
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _painted()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


static func _gather(node: Node3D, place: Transform3D, moving: Array[Node3D], tool: SurfaceTool) -> int:
	var count: int = 0
	for child: Node in node.get_children():
		var part: Node3D = child as Node3D
		if part == null:
			continue
		if part in moving:
			merge(part, moving)
			continue
		count += _gather(part, place * part.transform, moving, tool)
		var shape: MeshInstance3D = part as MeshInstance3D
		if shape != null:
			var arrays: Array = shape.mesh.surface_get_arrays(0)
			var colours: PackedColorArray = []
			colours.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			colours.fill((shape.material_override as ShaderMaterial).get_shader_parameter("tint") as Color)
			var plain: Array = []
			plain.resize(Mesh.ARRAY_MAX)
			plain[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX]
			plain[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
			plain[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
			plain[Mesh.ARRAY_COLOR] = colours
			var painted: ArrayMesh = ArrayMesh.new()
			painted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plain)
			tool.append_from(painted, 0, place * shape.transform)
			count += 1
		node.remove_child(part)
		part.free()
	return count


static func _painted() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = _shader
		_paint.set_shader_parameter("vertex_colours", true)
		_paint.set_shader_parameter("near_shrink", false)
	return _paint


static func material(colour: Color) -> ShaderMaterial:
	if not _materials.has(colour):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = _shader
		made.set_shader_parameter("tint", colour)
		_materials[colour] = made
	return _materials[colour]


static func ball(radius: float) -> Mesh:
	var shape: SphereMesh = SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 20
	shape.rings = 10
	return shape


static func box(size: Vector3) -> Mesh:
	var shape: BoxMesh = BoxMesh.new()
	shape.size = size
	return shape


static func capsule(radius: float, length: float) -> Mesh:
	var shape: CapsuleMesh = CapsuleMesh.new()
	shape.radius = radius
	shape.height = length
	shape.radial_segments = 12
	shape.rings = 4
	return shape


static func cone(radius: float, length: float, top: float = 0.0) -> Mesh:
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = radius
	shape.height = length
	shape.radial_segments = 14
	shape.rings = 1
	return shape


static func torus(inner: float, outer: float) -> Mesh:
	var shape: TorusMesh = TorusMesh.new()
	shape.inner_radius = inner
	shape.outer_radius = outer
	shape.rings = 18
	shape.ring_segments = 8
	return shape
