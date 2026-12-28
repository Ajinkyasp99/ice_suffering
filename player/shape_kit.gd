class_name ShapeKit
extends RefCounted
## Small helpers that build characters and rides from simple shapes.

## Collects shapes into one mesh. SurfaceTool is not used, because it reads every shape back from the
## graphics card, and a browser has to wait for each of those reads.
class Joined:
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colours: PackedColorArray = []
	var faces: PackedInt32Array = []

	func add(shape: PrimitiveMesh, colour: Color, place: Transform3D) -> void:
		var arrays: Array = ShapeKit._points_of(shape)
		var first: int = points.size()
		points.append_array(place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array:
			normals.append((place.basis * normal).normalized())
		for corner: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			faces.append(first + corner)
		var painted: PackedColorArray = []
		painted.resize(points.size() - first)
		painted.fill(colour)
		colours.append_array(painted)

	func mesh() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_INDEX] = faces
		var result: ArrayMesh = ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return result


static var _shader: Shader = load("res://vfx/shaders/solid.gdshader") as Shader
## Shared by all joined meshes.
static var _paint: ShaderMaterial
static var _materials: Dictionary[Color, ShaderMaterial] = {}
## Every shape is made once and then shared, also by the next rides.
static var _shapes: Dictionary[String, PrimitiveMesh] = {}
static var _points: Dictionary[PrimitiveMesh, Array] = {}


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
	var joined: Joined = Joined.new()
	_gather(root, Transform3D.IDENTITY, moving, joined)
	if joined.points.is_empty():
		return
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = joined.mesh()
	node.material_override = _painted()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


static func _gather(node: Node3D, place: Transform3D, moving: Array[Node3D], joined: Joined) -> void:
	for child: Node in node.get_children():
		var part: Node3D = child as Node3D
		if part == null:
			continue
		if part in moving:
			merge(part, moving)
			continue
		_gather(part, place * part.transform, moving, joined)
		var shape: MeshInstance3D = part as MeshInstance3D
		if shape != null:
			joined.add(shape.mesh as PrimitiveMesh, (shape.material_override as ShaderMaterial).get_shader_parameter("tint") as Color, place * shape.transform)
		node.remove_child(part)
		part.free()


static func _painted() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = _shader
		_paint.set_shader_parameter("vertex_colours", true)
		_paint.set_shader_parameter("near_shrink", false)
		MoodLight.add(_paint)
	return _paint


static func material(colour: Color) -> ShaderMaterial:
	if not _materials.has(colour):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = _shader
		made.set_shader_parameter("tint", colour)
		MoodLight.add(made)
		_materials[colour] = made
	return _materials[colour]


## Godot reads these back from the graphics card. In a browser each read waits for the card, so it is done once.
static func _points_of(shape: PrimitiveMesh) -> Array:
	if not _points.has(shape):
		_points[shape] = shape.get_mesh_arrays()
	return _points[shape]


static func ball(radius: float) -> Mesh:
	var key: String = "ball %s" % [[radius]]
	if not _shapes.has(key):
		var shape: SphereMesh = SphereMesh.new()
		shape.radius = radius
		shape.height = radius * 2.0
		shape.radial_segments = 20
		shape.rings = 10
		_shapes[key] = shape
	return _shapes[key]


static func box(size: Vector3) -> Mesh:
	var key: String = "box %s" % [[size]]
	if not _shapes.has(key):
		var shape: BoxMesh = BoxMesh.new()
		shape.size = size
		_shapes[key] = shape
	return _shapes[key]


static func capsule(radius: float, length: float) -> Mesh:
	var key: String = "capsule %s" % [[radius, length]]
	if not _shapes.has(key):
		var shape: CapsuleMesh = CapsuleMesh.new()
		shape.radius = radius
		shape.height = length
		shape.radial_segments = 12
		shape.rings = 4
		_shapes[key] = shape
	return _shapes[key]


static func cone(radius: float, length: float, top: float = 0.0) -> Mesh:
	var key: String = "cone %s" % [[radius, length, top]]
	if not _shapes.has(key):
		var shape: CylinderMesh = CylinderMesh.new()
		shape.top_radius = top
		shape.bottom_radius = radius
		shape.height = length
		shape.radial_segments = 14
		shape.rings = 1
		_shapes[key] = shape
	return _shapes[key]


static func torus(inner: float, outer: float) -> Mesh:
	var key: String = "torus %s" % [[inner, outer]]
	if not _shapes.has(key):
		var shape: TorusMesh = TorusMesh.new()
		shape.inner_radius = inner
		shape.outer_radius = outer
		shape.rings = 18
		shape.ring_segments = 8
		_shapes[key] = shape
	return _shapes[key]
