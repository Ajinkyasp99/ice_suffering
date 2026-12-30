class_name Goggles
extends Node3D
## Ski goggles that slide from the forehead down over the eyes. Add them at the middle of the head.
## The mesh is made on the forehead, and the shader moves the strap and the glasses from there.

## The turn on the forehead, and how high the glasses sit over the middle of the head when they are over the eyes.
const UP_TURN: float = 0.86
const EYE_LINE: float = 0.055
const STRAP_PARTS: int = 32
## The strap leaves these parts open on both sides of the glasses.
const STRAP_GAP: int = 3
## How strongly the glasses curve round the face.
const WRAP: float = 0.95
const SIZE: Vector2 = Vector2(0.405, 0.185)
const LOOP: int = 40

var _paint: ShaderMaterial
var _glass: ShaderMaterial
var _glasses: Vector2
var _worn: float = 0.0

static var _frame_shader: Shader = load("res://vfx/shaders/goggles.gdshader") as Shader
static var _glass_shader: Shader = load("res://vfx/shaders/glass.gdshader") as Shader


## "material" replaces the usual colours, for the ghost.
func _init(model: CharacterMesh, material: Material = null) -> void:
	_glasses = model.glasses
	rotation.x = UP_TURN
	if material == null:
		_paint = ShaderMaterial.new()
		_paint.shader = _frame_shader
		MoodLight.add(_paint)
		_glass = ShaderMaterial.new()
		_glass.shader = _glass_shader
		MoodLight.add(_glass)
	_show(_frame(model), material if material != null else _paint)
	if material == null:
		_show(_lens(), _glass)
	wear(0.0, 0.0)


## "worn" is 0 on the forehead and 1 over the eyes. "glint" goes from 0 to 1 while light runs over the glass.
func wear(worn: float, glint: float) -> void:
	_worn = worn
	rotation.x = UP_TURN * (1.0 - worn)
	if _paint == null:
		return
	# Lifted a little on the way, so that it clears the brows.
	var slide: float = _glasses.x - lerpf(_glasses.x, _glasses.y, worn) - 0.07 * sin(PI * worn)
	_paint.set_shader_parameter("worn", worn)
	_paint.set_shader_parameter("slide", slide)
	_glass.set_shader_parameter("slide", slide)
	_glass.set_shader_parameter("thick", 1.0 - worn)
	_glass.set_shader_parameter("glint", lerpf(-0.75, 0.75, glint))


## Where a hand takes hold, in the space of the head's parent bone. "side" is -1 for the left edge and 1 for the right.
func edge(side: float) -> Vector3:
	return transform * Vector3(side * 0.40, EYE_LINE - 0.05, 0.10 - lerpf(_glasses.x, _glasses.y, _worn))


func _show(mesh: ArrayMesh, material: Material) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## A rounded rectangle that wraps round the face, with room for the nose.
static func _rim(turn: float, share: float = 1.0) -> Vector3:
	var x: float = signf(cos(turn)) * pow(absf(cos(turn)), 0.62) * SIZE.x * share
	var y: float = signf(sin(turn)) * pow(absf(sin(turn)), 0.66) * SIZE.y * share
	if sin(turn) < 0.0:
		y += 0.045 * exp(-x * x / 0.01) * share
	return Vector3(x, y, WRAP * x * x)


## Frame and strap. COLOR.a is 1 on the parts that slide with the glasses. On the strap, UV holds its two radii.
func _frame(model: CharacterMesh) -> ArrayMesh:
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colours: PackedColorArray = []
	var radii: PackedVector2Array = []
	var faces: PackedInt32Array = []
	for tube: Array in [[0.040, 0.0, 1.0, Color(0.95, 0.96, 0.99)], [0.047, 0.040, 0.97, Color(0.17, 0.165, 0.22)]]:
		var thick: float = tube[0]
		const SIDES: int = 8
		var first: int = points.size()
		for i: int in LOOP:
			var at: Vector3 = _rim(TAU * i / LOOP)
			var along: Vector3 = (_rim(TAU * (i + 0.5) / LOOP) - _rim(TAU * (i - 0.5) / LOOP)).normalized()
			var out: Vector3 = Vector3(at.x, at.y, 0.0).slide(along).normalized()
			var up: Vector3 = along.cross(out)
			for k: int in SIDES:
				var way: Vector3 = out * cos(TAU * k / SIDES) + up * sin(TAU * k / SIDES)
				var middle: Vector3 = Vector3(at.x * (tube[2] as float), at.y * (tube[2] as float), at.z + (tube[1] as float))
				points.append(middle + way * thick + Vector3(0, EYE_LINE, -_glasses.x))
				normals.append(way)
				colours.append(tube[3])
				radii.append(Vector2.ZERO)
				var next: int = (i + 1) % LOOP
				var side: int = (k + 1) % SIDES
				faces.append_array([first + i * SIDES + k, first + next * SIDES + k, first + i * SIDES + side, first + i * SIDES + side, first + next * SIDES + k, first + next * SIDES + side])
	var start: int = points.size()
	for i: int in range(STRAP_GAP, STRAP_PARTS - STRAP_GAP + 1):
		var a: float = TAU * i / STRAP_PARTS - PI
		var way: Vector3 = Vector3(sin(a), 0.0, cos(a))
		var both: Vector2 = Vector2(model.strap[i], model.strap[STRAP_PARTS + 1 + i])
		for edge_: float in [1.0, -1.0]:
			points.append(way * both.x + Vector3(0, EYE_LINE + 0.05 * edge_, 0))
			normals.append((way + Vector3(0, 0.15 * edge_, 0)).normalized())
			colours.append(Color(0.24, 0.225, 0.29, 0.0))
			radii.append(both)
	for i: int in STRAP_PARTS - STRAP_GAP * 2:
		var a: int = start + i * 2
		faces.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	return _mesh(points, normals, colours, radii, faces)


func _lens() -> ArrayMesh:
	const RINGS: int = 5
	var points: PackedVector3Array = [Vector3(0, EYE_LINE, -0.03 - _glasses.x)]
	var normals: PackedVector3Array = [Vector3.FORWARD]
	var colours: PackedColorArray = [Color.WHITE]
	var places: PackedVector2Array = [Vector2.ZERO]
	var faces: PackedInt32Array = []
	for r: int in range(1, RINGS + 1):
		var share: float = float(r) / RINGS
		for i: int in LOOP:
			var at: Vector3 = _rim(TAU * i / LOOP, share)
			points.append(at + Vector3(0, EYE_LINE, -0.03 * (1.0 - share * share) - _glasses.x))
			normals.append(Vector3.FORWARD)
			colours.append(Color.WHITE)
			places.append(Vector2(at.x, at.y))
	for i: int in LOOP:
		var next: int = (i + 1) % LOOP
		faces.append_array([0, 1 + i, 1 + next])
		for r: int in RINGS - 1:
			var a: int = 1 + r * LOOP
			faces.append_array([a + i, a + LOOP + i, a + next, a + next, a + LOOP + i, a + LOOP + next])
	return _mesh(points, normals, colours, places, faces)


static func _mesh(points: PackedVector3Array, normals: PackedVector3Array, colours: PackedColorArray, places: PackedVector2Array, faces: PackedInt32Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_INDEX] = faces
	var result: ArrayMesh = ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
