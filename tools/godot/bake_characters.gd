extends SceneTree
## Sculpts the characters in player/models/ from soft shapes that melt into each other, one skin per character.
## Usage: tools/bake_characters.sh [character id ...]

const CELL: float = 0.056
const BLOCK: int = 8
const DARK: Color = Color(0.15, 0.12, 0.18)
const BONE_REACH: float = 0.035
## Where colours of two shapes meet, they mix over about this distance.
const COLOUR_REACH: float = 0.003
## Patches with a softer edge than this fade out. All others get a clean border.
const SOFT_EDGE: float = 0.04
const NECK: Vector3 = Vector3(0.0, 1.10, 0.0)
const HEAD: Vector3 = Vector3(0.0, 1.55, -0.05)

enum Kind { BALL, CONE, BOX, RING, DISC }


## One soft shape. Distances are in metres, below zero on the inside.
class Shape:
	var kind: Kind
	var size: Vector3
	var length: float
	var from_world: Transform3D
	var colour: Color
	## Shapes with the same name share the patches that are painted on that name.
	var name: StringName
	var bone: int
	## How far it melts into the shapes before it.
	var melt: float
	## Quilted cloth: depth and distance of the seams.
	var seam: float = 0.0
	var seam_every: float = 0.19
	var shine: float = 0.0

	func far(at: Vector3) -> float:
		var p: Vector3 = from_world * at
		match kind:
			Kind.BALL:
				var a: float = (p / size).length()
				var b: float = (p / (size * size)).length()
				return a * (a - 1.0) / b if b > 0.00001 else -minf(size.x, minf(size.y, size.z))
			Kind.CONE:
				var slope: float = (size.x - size.y) / length
				var c: float = sqrt(1.0 - slope * slope)
				var q: Vector2 = Vector2(Vector2(p.x, p.z).length(), p.y)
				var k: float = q.dot(Vector2(-slope, c))
				var d: float = 0.0
				if k < 0.0:
					d = q.length() - size.x
				elif k > c * length:
					d = (q - Vector2(0.0, length)).length() - size.y
				else:
					d = q.dot(Vector2(c, slope)) - size.x
				return d if seam == 0.0 else d + seam * (0.5 + 0.5 * cos(p.y / seam_every * TAU))
			Kind.BOX:
				var e: Vector3 = p.abs() - size + Vector3.ONE * length
				return e.max(Vector3.ZERO).length() + minf(maxf(e.x, maxf(e.y, e.z)), 0.0) - length
			Kind.RING:
				# size: radius of the ring, half its thickness, half its height.
				var r: Vector2 = Vector2(Vector2(p.x, p.z).length() - size.x, p.y * size.y / size.z)
				return (r.length() - size.y) * minf(1.0, size.z / size.y)
			_:
				# size: radius, half the height. length: how round the edge is.
				var f: Vector2 = Vector2(Vector2(p.x, p.z).length() - size.x + length, absf(p.y) - size.y + length)
				return f.max(Vector2.ZERO).length() + minf(maxf(f.x, f.y), 0.0) - length


var _look: CharacterDef
var _shapes: Array[Shape] = []
## Patches of colour, and hollows, by the name of the shapes that they work on.
var _paints: Array[Shape] = []
var _hollows: Array[Shape] = []
var _model: CharacterMesh
var _bone: int = 0

var _points: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colours: PackedColorArray = []
var _faces: PackedInt32Array = []
var _bones: PackedInt32Array = []
var _weights: PackedFloat32Array = []
## The soft shadow at each point.
var _shades: PackedColorArray = []
## Points on the border between two colours, with the shapes around them.
var _border: Dictionary[int, Array] = {}


func _initialize() -> void:
	var catalog: Catalog = load("res://data/catalog.tres") as Catalog
	for id: String in OS.get_cmdline_user_args():
		var look: CharacterDef = catalog.find_character(StringName(id))
		if look == null:
			printerr("no character ", id)
			quit(1)
			return
		_bake(look)
	quit()


func _bake(look: CharacterDef) -> void:
	var began: int = Time.get_ticks_msec()
	_look = look
	_model = CharacterMesh.new()
	_shapes.clear()
	_paints.clear()
	_hollows.clear()
	_points.clear()
	_normals.clear()
	_colours.clear()
	_faces.clear()
	_bones.clear()
	_weights.clear()
	_border.clear()
	_shades.clear()
	_build_body()
	_build_scarf()
	_build_tail()
	_build_head()
	_carve_skin()
	_split_borders()
	_measure_goggles()
	_build_face()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_INDEX] = _faces
	arrays[Mesh.ARRAY_BONES] = _bones
	arrays[Mesh.ARRAY_WEIGHTS] = _weights
	_model.mesh = ArrayMesh.new()
	_model.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var path: String = "res://player/models/%s.res" % look.id
	var failed: Error = ResourceSaver.save(_model, path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d points, %d triangles, %d bones, %.1f s%s" % [look.id, _points.size(), _faces.size() / 3, _model.bones.size(), (Time.get_ticks_msec() - began) / 1000.0, "" if failed == OK else ", NOT SAVED"])


# ---- Building blocks ----

## Adds a bone, and makes it the one that the next shapes belong to.
func _new_bone(name: StringName, parent: StringName, place: Vector3, end: Vector3) -> void:
	_model.bones.append(name)
	_model.parents.append(_model.bones.find(parent))
	_model.places.append(place)
	_model.ends.append(end - place)
	_bone = _model.bones.size() - 1


func _use_bone(name: StringName) -> void:
	_bone = _model.bones.find(name)


func _shape(kind: Kind, size: Vector3, place: Transform3D, colour: Color, name: StringName, melt: float) -> Shape:
	var made: Shape = Shape.new()
	made.kind = kind
	made.size = size
	made.from_world = place.affine_inverse()
	made.colour = colour
	made.name = name
	made.melt = melt
	made.bone = _bone
	return made


func _add(made: Shape) -> Shape:
	_shapes.append(made)
	return made


func _ball(at: Vector3, radii: Vector3, colour: Color, name: StringName = &"fur", melt: float = 0.08, turn: Vector3 = Vector3.ZERO) -> Shape:
	return _add(_shape(Kind.BALL, radii, Transform3D(Basis.from_euler(turn), at), colour, name, melt))


func _cone(from: Vector3, to: Vector3, wide: float, narrow: float, colour: Color, name: StringName = &"fur", melt: float = 0.08) -> Shape:
	var way: Vector3 = to - from
	var made: Shape = _shape(Kind.CONE, Vector3(wide, narrow, 0.0), Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), from), colour, name, melt)
	made.length = way.length()
	return _add(made)


func _box(at: Vector3, half: Vector3, roundness: float, colour: Color, name: StringName, melt: float = 0.02, turn: Vector3 = Vector3.ZERO) -> Shape:
	var made: Shape = _shape(Kind.BOX, half, Transform3D(Basis.from_euler(turn), at), colour, name, melt)
	made.length = roundness
	return _add(made)


func _ring(at: Vector3, radius: float, thick: float, high: float, colour: Color, name: StringName, melt: float = 0.02, turn: Vector3 = Vector3.ZERO) -> Shape:
	return _add(_shape(Kind.RING, Vector3(radius, thick, high), Transform3D(Basis.from_euler(turn), at), colour, name, melt))


func _disc(at: Vector3, radius: float, half_height: float, roundness: float, colour: Color, name: StringName, melt: float = 0.02, turn: Vector3 = Vector3.ZERO) -> Shape:
	var made: Shape = _shape(Kind.DISC, Vector3(radius, half_height, 0.0), Transform3D(Basis.from_euler(turn), at), colour, name, melt)
	made.length = roundness
	return _add(made)


## Colours the inside of a ball on all shapes with this name.
func _paint(on: StringName, at: Vector3, radii: Vector3, colour: Color, soft: float = 0.004, turn: Vector3 = Vector3.ZERO) -> Shape:
	var made: Shape = _shape(Kind.BALL, radii, Transform3D(Basis.from_euler(turn), at), colour, on, soft)
	_paints.append(made)
	return made


## Takes the inside of a ball away from all shapes with this name, and colours the hollow.
func _hollow(on: StringName, at: Vector3, radii: Vector3, colour: Color, turn: Vector3 = Vector3.ZERO) -> void:
	_hollows.append(_shape(Kind.BALL, radii, Transform3D(Basis.from_euler(turn), at), colour, on, 0.04))


# ---- The figure ----

func _build_body() -> void:
	var coat: Color = _look.coat
	var trim: Color = _look.scarf
	var trousers: Color = coat.darkened(0.42).lerp(DARK, 0.25)
	if _look.species == &"yeti":
		trousers = _look.fur
	var robot: bool = _look.species == &"robot"
	var snowman: bool = _look.species == &"snowman"
	var quilt: float = 0.0 if robot or snowman else 0.030
	_new_bone(&"body", &"", Vector3.ZERO, Vector3(0, 1.1, 0))
	if robot:
		_box(Vector3(0, 0.50, 0.0), Vector3(0.47, 0.50, 0.38), 0.24, coat, &"coat", 0.0)
		_box(Vector3(0, 0.56, -0.36), Vector3(0.27, 0.20, 0.06), 0.05, _look.fur, &"plate", 0.02)
		_box(Vector3(0, 0.60, 0.42), Vector3(0.32, 0.32, 0.15), 0.09, _look.fur, &"plate", 0.02)
		_box(Vector3(0, 0.70, 0.56), Vector3(0.20, 0.06, 0.04), 0.03, _look.belly, &"lamp", 0.01).shine = 0.7
	elif snowman:
		_ball(Vector3(0, 0.32, 0.0), Vector3(0.60, 0.54, 0.56), coat, &"coat", 0.0)
		_ball(Vector3(0, 0.86, 0.0), Vector3(0.45, 0.40, 0.42), coat, &"coat", 0.05)
	else:
		_ball(Vector3(0, 0.04, 0.02), Vector3(0.45, 0.27, 0.41), trousers, &"trousers", 0.0)
		_cone(Vector3(0, 0.36, 0.01), Vector3(0, 0.90, 0.0), 0.50, 0.33, coat, &"coat", 0.02).seam = quilt
		# A band of the second colour across the chest, and a hem.
		var band: Shape = _shape(Kind.BOX, Vector3(1, 0.055, 1), Transform3D(Basis.IDENTITY, Vector3(0, 0.665, 0)), trim, &"coat", 0.004)
		_paints.append(band)
		_ring(Vector3(0, 0.07, 0.01), 0.415, 0.075, 0.075, coat.darkened(0.28), &"hem", 0.02)
	for side: float in [-1.0, 1.0]:
		_build_arm(side, coat, trim, quilt)
		_build_leg(side, trousers if not snowman else coat, coat, trim)


func _build_arm(side: float, coat: Color, trim: Color, quilt: float) -> void:
	var tag: String = "l" if side < 0.0 else "r"
	var way: Vector3 = Vector3(side * 0.80, -0.60, 0.0)
	var shoulder: Vector3 = Vector3(side * 0.34, 0.88, -0.02)
	var elbow: Vector3 = shoulder + way * 0.37
	var wrist: Vector3 = elbow + way * 0.35
	var robot: bool = _look.species == &"robot"
	var sleeve: Color = _look.fur if robot else coat
	_new_bone(StringName("arm_" + tag), &"body", shoulder, elbow)
	var top: Shape = _cone(shoulder, elbow, 0.175, 0.15, sleeve, &"sleeve", 0.07)
	_new_bone(StringName("fore_" + tag), StringName("arm_" + tag), elbow, wrist)
	var fore: Shape = _cone(elbow, wrist - way * 0.03, 0.15, 0.135, sleeve, &"sleeve", 0.03)
	for part: Shape in [top, fore]:
		part.seam = quilt * 0.75
		part.seam_every = 0.17
		part.shine = 0.25 if robot else 0.0
	_new_bone(StringName("hand_" + tag), StringName("fore_" + tag), wrist, wrist + way * 0.16)
	var tilt: Vector3 = Vector3(0, 0, side * atan2(0.80, 0.60))
	_ring(wrist - way * 0.02, 0.105, 0.055, 0.050, trim.darkened(0.18), &"cuff", 0.01, tilt)
	_ball(wrist + way * 0.13, Vector3(0.130, 0.165, 0.150), trim, &"mitten", 0.015, tilt)
	_cone(wrist + way * 0.07 + Vector3(0, 0, -0.08), wrist + way * 0.15 + Vector3(0, 0.03, -0.17), 0.065, 0.055, trim, &"mitten", 0.05)


func _build_leg(side: float, trousers: Color, coat: Color, trim: Color) -> void:
	var tag: String = "l" if side < 0.0 else "r"
	var hip: Vector3 = Vector3(side * 0.235, 0.14, 0.0)
	var knee: Vector3 = hip + Vector3(side * 0.02, -0.36, 0.0)
	var ankle: Vector3 = knee + Vector3(side * 0.02, -0.35, 0.0)
	var boot: Color = coat.darkened(0.55).lerp(Color(0.24, 0.17, 0.16), 0.55)
	_new_bone(StringName("leg_" + tag), &"body", hip, knee)
	_cone(hip, knee, 0.205, 0.165, trousers, &"trousers", 0.05)
	_new_bone(StringName("shin_" + tag), StringName("leg_" + tag), knee, ankle)
	_cone(knee, ankle + Vector3(0, 0.08, 0), 0.165, 0.150, trousers, &"trousers", 0.03)
	_new_bone(StringName("foot_" + tag), StringName("shin_" + tag), ankle, ankle + Vector3(0, -0.1, -0.2))
	_ring(ankle + Vector3(0, 0.10, 0), 0.115, 0.075, 0.060, trim.lerp(Color.WHITE, 0.35), &"boot_top", 0.01)
	_cone(ankle + Vector3(0, 0.02, 0.02), ankle + Vector3(0, -0.05, 0.03), 0.150, 0.150, boot, &"boot", 0.01)
	_cone(ankle + Vector3(0, -0.05, 0.03), ankle + Vector3(0, -0.05, -0.20), 0.155, 0.150, boot, &"boot", 0.05)
	_box(ankle + Vector3(0, -0.17, -0.07), Vector3(0.170, 0.058, 0.285), 0.055, DARK.lightened(0.06), &"sole", 0.01)


func _build_scarf() -> void:
	var colour: Color = _look.scarf
	_use_bone(&"body")
	_ring(Vector3(0, 1.075, 0.0), 0.285, 0.125, 0.105, colour, &"scarf", 0.01, Vector3(0.07, 0, 0.05))
	_ring(Vector3(0, 1.005, -0.01), 0.315, 0.110, 0.085, colour.darkened(0.06), &"scarf", 0.015, Vector3(-0.06, 0, -0.07))
	_ball(Vector3(0.20, 1.04, 0.33), Vector3(0.115, 0.115, 0.095), colour, &"scarf", 0.03)
	_scarf_end(&"scarf", Vector3(0.22, 1.02, 0.38), 5, 0.105)
	_scarf_end(&"short", Vector3(0.13, 0.98, 0.38), 3, 0.090)


func _scarf_end(name: String, start: Vector3, links: int, wide: float) -> void:
	var link: Vector3 = Vector3(0.0, -0.02, 0.235)
	for i: int in links:
		var at: Vector3 = start + link * i
		_new_bone(StringName("%s_%d" % [name, i]), &"body" if i == 0 else StringName("%s_%d" % [name, i - 1]), at, at + link)
		var last: bool = i == links - 1
		_box(at + link * 0.5, Vector3(wide * (1.0 + 0.08 * i), 0.046, 0.150), 0.044, _look.scarf.darkened(0.22) if last else _look.scarf, StringName(name), 0.012)


func _build_tail() -> void:
	var fur: Color = _look.fur
	var start: Vector3 = Vector3(0, 0.16, 0.36)
	match _look.species:
		&"fox":
			_tail(start, Vector3(0, 0.05, 0.27), [0.10, 0.17, 0.235, 0.255, 0.20, 0.05], [fur, fur, fur, fur, _look.belly])
		&"dragon":
			_tail(start, Vector3(0, 0.0, 0.29), [0.23, 0.20, 0.165, 0.125, 0.085, 0.04], [fur, fur, fur, fur, fur])
			for i: int in 5:
				_use_bone(StringName("tail_%d" % i))
				var top: Vector3 = start + Vector3(0, 0.17 - i * 0.032, 0.29 * i + 0.13)
				_cone(top, top + Vector3(0, 0.15 - i * 0.012, 0.07), 0.07, 0.034, _look.scarf, &"spine", 0.02)
		&"owl":
			_tail(start, Vector3(0, -0.03, 0.20), [0.17, 0.17, 0.13, 0.07], [fur, fur.darkened(0.08), fur.darkened(0.2)])
		&"penguin":
			_tail(start - Vector3(0, 0.06, 0), Vector3(0, -0.02, 0.17), [0.15, 0.11, 0.04], [fur, fur])
		&"robot", &"snowman":
			pass
		_:
			_use_bone(&"body")
			var big: float = 0.17 if _look.species in [&"bunny", &"yeti"] else 0.13
			_ball(Vector3(0, 0.12, 0.50), Vector3.ONE * big, _look.belly if _look.species == &"panda" else fur, &"fur", 0.03)


func _tail(start: Vector3, link: Vector3, widths: Array[float], colours: Array[Color]) -> void:
	for i: int in colours.size():
		var at: Vector3 = start + link * i
		_new_bone(StringName("tail_%d" % i), &"body" if i == 0 else StringName("tail_%d" % (i - 1)), at, at + link)
		_cone(at, at + link, widths[i], widths[i + 1], colours[i], &"tail", 0.012)


func _build_head() -> void:
	var fur: Color = _look.fur
	var belly: Color = _look.belly
	_new_bone(&"head", &"body", NECK, HEAD)
	if _look.species == &"robot":
		_robot_head()
		return
	_ball(HEAD, Vector3(0.60, 0.53, 0.55), fur, &"fur", 0.0)
	if _look.species != &"snowman":
		for side: float in [-1.0, 1.0]:
			_ball(HEAD + Vector3(side * 0.27, -0.17, -0.14), Vector3(0.30, 0.26, 0.30), fur, &"fur", 0.14)
	match _look.species:
		&"fox":
			_snout(Vector3(0, -0.13, -0.36), Vector3(0, -0.13, -0.80), 0.25, 0.085, fur)
			for side: float in [-1.0, 1.0]:
				_paint(&"fur", HEAD + Vector3(side * 0.30, -0.27, -0.34), Vector3(0.34, 0.25, 0.40), belly, 0.004)
				_ear(side, Vector3(0.31, 0.34, 0.03), Vector3(0.45, 0.86, 0.05), 0.20, 0.045, fur, DARK.lerp(fur, 0.25))
				_paint(&"ear", HEAD + Vector3(side * 0.46, 0.88, 0.05), Vector3.ONE * 0.24, DARK)
			_paint(&"fur", HEAD + Vector3(0, -0.30, -0.60), Vector3(0.26, 0.21, 0.50), belly, 0.004)
		&"bear":
			_snout(Vector3(0, -0.15, -0.38), Vector3(0, -0.14, -0.57), 0.25, 0.20, belly)
			for side: float in [-1.0, 1.0]:
				_round_ear(side, Vector3(0.43, 0.40, 0.03), 0.20, fur, belly)
			for i: int in 3:
				_cone(HEAD + Vector3((i - 1) * 0.07, 0.47, -0.08), HEAD + Vector3((i - 1) * 0.13, 0.62, -0.14), 0.08, 0.036, fur, &"fur", 0.05)
		&"panda":
			_snout(Vector3(0, -0.15, -0.38), Vector3(0, -0.14, -0.55), 0.23, 0.18, fur)
			for side: float in [-1.0, 1.0]:
				_round_ear(side, Vector3(0.43, 0.41, 0.03), 0.205, belly, belly.lightened(0.14))
				_paint(&"fur", HEAD + Vector3(side * 0.245, 0.02, -0.46), Vector3(0.145, 0.195, 0.30), belly, 0.004, Vector3(0, 0, side * 0.5))
		&"penguin":
			for side: float in [-1.0, 1.0]:
				_paint(&"fur", HEAD + Vector3(side * 0.20, 0.03, -0.50), Vector3(0.26, 0.31, 0.42), belly, 0.004)
				_paint(&"fur", HEAD + Vector3(side * 0.40, -0.17, -0.45), Vector3(0.10, 0.07, 0.25), Color(1.0, 0.66, 0.66), 0.05)
			_paint(&"fur", HEAD + Vector3(0, -0.28, -0.42), Vector3(0.40, 0.24, 0.44), belly, 0.004)
			var beak: Color = Color(1.0, 0.60, 0.13)
			_cone(HEAD + Vector3(0, -0.09, -0.48), HEAD + Vector3(0, -0.13, -0.74), 0.125, 0.045, beak, &"beak", 0.02).shine = 0.25
			_cone(HEAD + Vector3(0, -0.17, -0.48), HEAD + Vector3(0, -0.19, -0.64), 0.09, 0.04, beak.darkened(0.12), &"beak", 0.01).shine = 0.25
			for i: int in 3:
				_cone(HEAD + Vector3((i - 1) * 0.06, 0.47, 0.0), HEAD + Vector3((i - 1) * 0.15, 0.70 - absf(i - 1) * 0.05, 0.12), 0.075, 0.034, fur, &"fur", 0.05)
		&"reindeer":
			_snout(Vector3(0, -0.13, -0.34), Vector3(0, -0.17, -0.68), 0.26, 0.195, fur)
			_paint(&"fur", HEAD + Vector3(0, -0.25, -0.70), Vector3(0.32, 0.24, 0.34), belly, 0.004)
			var horn: Color = Color(0.90, 0.76, 0.55)
			for side: float in [-1.0, 1.0]:
				_ear(side, Vector3(0.50, 0.20, 0.05), Vector3(0.86, 0.30, 0.08), 0.12, 0.05, fur, belly)
				_use_bone(&"head")
				var root: Vector3 = HEAD + Vector3(side * 0.20, 0.44, 0.04)
				var middle: Vector3 = HEAD + Vector3(side * 0.36, 0.78, 0.10)
				var top: Vector3 = HEAD + Vector3(side * 0.38, 1.10, 0.02)
				_cone(root, middle, 0.068, 0.058, horn, &"horn", 0.02)
				_cone(middle, top, 0.060, 0.040, horn, &"horn", 0.03)
				_cone(root.lerp(middle, 0.55), HEAD + Vector3(side * 0.22, 0.82, -0.20), 0.055, 0.040, horn, &"horn", 0.03)
				_cone(middle, HEAD + Vector3(side * 0.62, 0.98, 0.14), 0.055, 0.040, horn, &"horn", 0.03)
		&"snowman":
			_cone(HEAD + Vector3(0, -0.05, -0.50), HEAD + Vector3(0.0, -0.09, -1.02), 0.105, 0.034, belly, &"carrot", 0.01).seam = 0.010
			_shapes[-1].seam_every = 0.12
			var tilt: Vector3 = Vector3(-0.10, 0, 0.09)
			var felt: Color = DARK.lightened(0.05)
			_disc(HEAD + Vector3(0, 0.43, 0.02), 0.56, 0.045, 0.04, felt, &"hat", 0.01, tilt)
			_disc(HEAD + Vector3(-0.03, 0.70, 0.05), 0.37, 0.29, 0.06, felt, &"crown", 0.05, tilt)
			_paints.append(_shape(Kind.BOX, Vector3(1.0, 0.065, 1.0), Transform3D(Basis.from_euler(tilt), HEAD + Vector3(-0.01, 0.55, 0.03)), _look.scarf, &"crown", 0.004))
		&"yeti":
			_paint(&"fur", HEAD + Vector3(0, -0.03, -0.50), Vector3(0.40, 0.33, 0.36), belly, 0.004)
			# A ragged mane around the face.
			for i: int in 13:
				var a: float = TAU * i / 13.0 + 0.24
				var out: Vector3 = Vector3(sin(a), cos(a), 0.0)
				var from: Vector3 = HEAD + Vector3(out.x * 0.47, out.y * 0.41 - 0.02, -0.14)
				_cone(from, from + Vector3(out.x * 0.20, out.y * 0.17 - 0.04, -0.13), 0.125, 0.036, fur, &"mane", 0.07)
			for side: float in [-1.0, 1.0]:
				_cone(HEAD + Vector3(side * 0.42, 0.34, 0.08), HEAD + Vector3(side * 0.66, 0.50, 0.06), 0.105, 0.075, Color(0.94, 0.86, 0.70), &"horn", 0.02)
				_cone(HEAD + Vector3(side * 0.66, 0.50, 0.06), HEAD + Vector3(side * 0.68, 0.78, 0.00), 0.075, 0.034, Color(0.94, 0.86, 0.70), &"horn", 0.05)
		&"bunny":
			_ball(HEAD + Vector3(0, -0.15, -0.46), Vector3(0.21, 0.15, 0.16), fur.lightened(0.3), &"fur", 0.06)
			for side: float in [-1.0, 1.0]:
				_ear(side, Vector3(0.19, 0.42, 0.04), Vector3(0.27, 0.80, 0.07), 0.13, 0.155, fur, belly, Vector3(0.33, 1.22, 0.10))
				_paint(&"fur", HEAD + Vector3(side * 0.40, -0.14, -0.42), Vector3(0.11, 0.075, 0.25), belly, 0.05)
		&"owl":
			for side: float in [-1.0, 1.0]:
				_paint(&"fur", HEAD + Vector3(side * 0.225, 0.02, -0.52), Vector3(0.255, 0.285, 0.36), belly, 0.004)
				_ear(side, Vector3(0.34, 0.36, 0.0), Vector3(0.52, 0.74, 0.03), 0.15, 0.03, fur.darkened(0.14), fur.darkened(0.14))
			_paint(&"fur", HEAD + Vector3(0, -0.32, -0.42), Vector3(0.30, 0.18, 0.40), belly, 0.004)
			_use_bone(&"head")
			_cone(HEAD + Vector3(0, -0.07, -0.52), HEAD + Vector3(0, -0.22, -0.66), 0.082, 0.026, Color(1.0, 0.66, 0.18), &"beak", 0.01).shine = 0.25
		&"dragon":
			_snout(Vector3(0, -0.12, -0.34), Vector3(0, -0.13, -0.68), 0.28, 0.215, fur)
			_paint(&"fur", HEAD + Vector3(0, -0.36, -0.56), Vector3(0.36, 0.21, 0.46), belly, 0.004)
			for side: float in [-1.0, 1.0]:
				_cone(HEAD + Vector3(side * 0.24, 0.42, 0.10), HEAD + Vector3(side * 0.36, 0.72, 0.24), 0.095, 0.062, belly, &"horn", 0.02)
				_cone(HEAD + Vector3(side * 0.36, 0.72, 0.24), HEAD + Vector3(side * 0.36, 0.92, 0.24), 0.062, 0.036, belly, &"horn", 0.04)
				_ear(side, Vector3(0.50, 0.08, 0.10), Vector3(0.84, 0.26, 0.24), 0.105, 0.03, fur, _look.scarf)
			_use_bone(&"head")
			for i: int in 4:
				var a: float = 0.05 + i * 0.52
				var from: Vector3 = HEAD + Vector3(0, cos(a) * 0.50, sin(a) * 0.52)
				_cone(from, from + Vector3(0, cos(a + 0.5), sin(a + 0.5)) * (0.20 - i * 0.02), 0.09, 0.036, _look.scarf, &"spine", 0.03)


func _robot_head() -> void:
	var trim: Color = _look.scarf
	_box(HEAD + Vector3(0, 0.02, 0), Vector3(0.56, 0.45, 0.47), 0.20, _look.fur, &"metal", 0.0).shine = 0.3
	_box(HEAD + Vector3(0, 0.02, -0.40), Vector3(0.44, 0.29, 0.10), 0.09, DARK, &"screen", 0.01).shine = 0.55
	for side: float in [-1.0, 1.0]:
		_disc(HEAD + Vector3(side * 0.58, 0.02, 0), 0.17, 0.075, 0.05, trim, &"trim", 0.015, Vector3(0, 0, PI / 2)).shine = 0.3
	_cone(HEAD + Vector3(0, 0.44, 0), HEAD + Vector3(0, 0.72, 0.0), 0.045, 0.038, DARK, &"dark", 0.02)
	_ball(HEAD + Vector3(0, 0.80, 0), Vector3.ONE * 0.105, trim, &"trim", 0.01).shine = 0.6


func _snout(from: Vector3, to: Vector3, wide: float, narrow: float, colour: Color) -> void:
	_cone(HEAD + from, HEAD + to, wide, narrow, colour, &"fur" if colour == _look.fur else &"snout", 0.12 if colour == _look.fur else 0.04)


## A pointed ear with a hollow in front. With a tip, it bends in the middle.
func _ear(side: float, from: Vector3, to: Vector3, wide: float, narrow: float, colour: Color, inside: Color, tip: Vector3 = Vector3.ZERO) -> void:
	var flip: Vector3 = Vector3(side, 1, 1)
	var tag: String = "l" if side < 0.0 else "r"
	var a: Vector3 = HEAD + from * flip
	var b: Vector3 = HEAD + to * flip
	_new_bone(StringName("ear_" + tag), &"head", a, b)
	_cone(a, b, wide, narrow, colour, &"ear", 0.06)
	var end: Vector3 = b
	if tip != Vector3.ZERO:
		end = HEAD + tip * flip
		_new_bone(StringName("ear_tip_" + tag), StringName("ear_" + tag), b, end)
		_cone(b, end, narrow, narrow * 0.55, colour, &"ear", 0.05)
	if inside != colour:
		var way: Vector3 = end - a
		var turn: Vector3 = Basis(Quaternion(Vector3.UP, way.normalized())).get_euler()
		var middle: Vector3 = a + way * (0.52 if tip != Vector3.ZERO else 0.42)
		_hollow(&"ear", middle + Vector3(0, 0, -wide * 1.02), Vector3(wide * 0.60, way.length() * 0.42, wide * 0.55), inside, turn)


func _round_ear(side: float, at: Vector3, radius: float, colour: Color, inside: Color) -> void:
	var tag: String = "l" if side < 0.0 else "r"
	var middle: Vector3 = HEAD + Vector3(at.x * side, at.y, at.z)
	_new_bone(StringName("ear_" + tag), &"head", middle - Vector3(side * 0.10, 0.10, 0), middle + Vector3(side * 0.10, 0.12, 0))
	_ball(middle, Vector3(radius, radius, radius * 0.72), colour, &"ear", 0.05)
	_hollow(&"ear", middle + Vector3(side * 0.01, 0.01, -radius * 0.80), Vector3(radius * 0.62, radius * 0.62, radius * 0.42), inside)
	_use_bone(&"head")


## How the goggles of player/goggles.gd fit this head, on the forehead and over the eyes: the radius of the strap in
## each direction, and how far forward the glasses have to be to clear the face.
func _measure_goggles() -> void:
	var head: Array[Shape] = []
	for shape: Shape in _shapes:
		if shape.name in [&"fur", &"metal", &"screen", &"trim"]:
			head.append(shape)
	_model.strap.clear()
	_model.glasses = Vector2.ZERO
	for place: int in 2:
		var turn: Basis = Basis(Vector3.RIGHT, Goggles.UP_TURN if place == 0 else 0.0)
		for i: int in Goggles.STRAP_PARTS + 1:
			var a: float = TAU * i / Goggles.STRAP_PARTS - PI
			var way: Vector3 = Vector3(sin(a), 0.0, cos(a))
			var far: float = _outside(head, turn, Vector3(0, Goggles.EYE_LINE, 0), way, 1.0)
			_model.strap.append(clampf(far, 0.40, 0.70) + 0.014)
		var front: float = 0.0
		for x: float in [-0.36, -0.28, -0.20, -0.12, 0.12, 0.20, 0.28, 0.36]:
			for y: float in [-0.06, 0.0, 0.07, 0.13]:
				var far: float = _outside(head, turn, Vector3(x, Goggles.EYE_LINE + y, 0), Vector3.FORWARD, 1.0)
				front = maxf(front, far + Goggles.WRAP * x * x)
		_model.glasses[place] = minf(front + (0.01 if place == 0 else 0.065), 0.70)


## How far out the head reaches on this side, seen from its middle.
func _outside(head: Array[Shape], turn: Basis, from: Vector3, way: Vector3, far: float) -> float:
	for i: int in 200:
		var left: float = _far_of(HEAD + turn * (from + way * far), head)
		if left < 0.001 or far < 0.0:
			break
		far -= left * 0.7
	return far


# ---- Eyes, noses and mouths: small and crisp, so they are added as they are ----

func _build_face() -> void:
	var species: StringName = _look.species
	var face: Vector3 = HEAD
	var eye: Vector2 = Vector2(0.235, 0.06)
	_new_bone(&"eyes", &"head", HEAD + Vector3(0, eye.y, 0), HEAD)
	for side: float in [-1.0, 1.0]:
		# Each eye moves on its own, for fear and for looking to the side.
		var middle: Vector2 = {&"robot": Vector2(0.19, 0.05), &"owl": Vector2(0.215, 0.05), &"yeti": Vector2(0.19, 0.07)}.get(species, eye)
		var spot: Vector3 = _front(face, side * middle.x, middle.y)
		_new_bone(&"eye_l" if side < 0.0 else &"eye_r", &"eyes", spot, spot + Vector3(0, 0.1, 0))
		match species:
			&"robot":
				_dot(face, side * 0.19, 0.05, Vector3(0.085, 0.115, 0.03), _look.belly, 0.0)
			&"owl":
				_dot(face, side * 0.215, 0.05, Vector3(0.155, 0.165, 0.05), Color(1.0, 0.70, 0.16), 0.6)
				_dot(face, side * 0.205, 0.05, Vector3(0.105, 0.115, 0.04), DARK * 0.6, 1.0, 0.035)
				_dot(face, side * 0.205 + 0.035, 0.095, Vector3(0.034, 0.036, 0.02), Color.WHITE, 0.0, 0.062)
			&"yeti":
				_dot(face, side * 0.19, 0.07, Vector3(0.125, 0.135, 0.06), Color(0.98, 0.99, 1.0), 0.5)
				_dot(face, side * 0.175, 0.06, Vector3(0.070, 0.082, 0.04), DARK * 0.6, 1.0, 0.040)
				_dot(face, side * 0.175 + 0.022, 0.092, Vector3(0.024, 0.026, 0.016), Color.WHITE, 0.0, 0.070)
			_:
				var size: float = 0.82 if species == &"panda" else 1.0
				_dot(face, side * eye.x, eye.y, Vector3(0.086, 0.112, 0.05) * size, DARK * (0.55 if species != &"panda" else 0.3), 1.0)
				_dot(face, side * eye.x + 0.028 * size, eye.y + 0.045 * size, Vector3(0.031, 0.034, 0.018) * size, Color.WHITE, 0.0, 0.037 * size)
				_dot(face, side * eye.x - 0.026 * size, eye.y - 0.045 * size, Vector3(0.015, 0.016, 0.010) * size, Color.WHITE, 0.0, 0.038 * size)
	_use_bone(&"head")
	var line: Color = DARK.lerp(_look.fur, 0.12)
	match species:
		&"robot":
			_line([Vector2(-0.10, -0.12), Vector2(-0.05, -0.145), Vector2(0, -0.152), Vector2(0.05, -0.145), Vector2(0.10, -0.12)], 0.016, _look.belly)
			return
		&"snowman":
			for i: int in 5:
				_dot(face, (i - 2) * 0.095, -0.30 + absf(i - 2) * absf(i - 2) * 0.017, Vector3(0.036, 0.036, 0.026), DARK, 0.2)
			_use_bone(&"body")
			for i: int in 3:
				_dot(Vector3.ZERO, 0.0, 0.36 + i * 0.23, Vector3(0.056, 0.056, 0.035), DARK, 0.2)
			return
		&"fox":
			_dot(face, 0.0, -0.10, Vector3(0.082, 0.066, 0.065), DARK, 0.7, 0.01)
		&"bear", &"panda":
			_dot(face, 0.0, -0.085, Vector3(0.095, 0.068, 0.055), DARK, 0.7)
		&"reindeer":
			_dot(face, 0.0, -0.10, Vector3(0.125, 0.115, 0.10), Color(0.93, 0.13, 0.16), 0.8)
		&"bunny":
			_dot(face, 0.0, -0.085, Vector3(0.055, 0.040, 0.035), Color(0.96, 0.52, 0.62), 0.5)
			for side: float in [-1.0, 1.0]:
				_dot(face, side * 0.032, -0.265, Vector3(0.032, 0.050, 0.020), Color.WHITE, 0.3)
		&"yeti":
			_dot(face, 0.0, -0.05, Vector3(0.085, 0.052, 0.045), DARK, 0.6)
			for side: float in [-1.0, 1.0]:
				_dot(face, side * 0.10, -0.215, Vector3(0.026, 0.050, 0.022), Color.WHITE, 0.3)
		&"dragon":
			for side: float in [-1.0, 1.0]:
				_dot(face, side * 0.085, -0.04, Vector3(0.030, 0.024, 0.016), _look.fur.darkened(0.55), 0.0)
	if not species in [&"penguin", &"owl"]:
		var low: float = {&"fox": -0.215, &"dragon": -0.215, &"reindeer": -0.265, &"yeti": -0.175}.get(species, -0.195)
		var wide: float = {&"dragon": 0.17, &"fox": 0.085, &"yeti": 0.17}.get(species, 0.10)
		var smile: Array[Vector2] = []
		for i: int in 9:
			var x: float = (i - 4) / 4.0
			smile.append(Vector2(x * wide, low + 0.030 * x * x))
		var lips: Vector3 = _front(face, 0.0, low - 0.02)
		_new_bone(&"mouth", &"head", lips, lips + Vector3(0, 0.1, 0))
		_use_bone(&"head")
		_line(smile, 0.013, line)
	# Brows give the face its mood.
	if species in [&"bear", &"yeti", &"fox", &"reindeer", &"dragon"]:
		for side: float in [-1.0, 1.0]:
			var brow: Vector3 = _front(face, side * 0.235, 0.25)
			_new_bone(&"brow_l" if side < 0.0 else &"brow_r", &"head", brow, brow + Vector3(0, 0.1, 0))
			_line([Vector2(side * 0.16, 0.235), Vector2(side * 0.235, 0.262), Vector2(side * 0.305, 0.235)], 0.021, _look.fur.darkened(0.45))
	_use_bone(&"body")
	for i: int in 2:
		_dot(Vector3.ZERO, 0.0, 0.32 + i * 0.19, Vector3(0.044, 0.044, 0.028), _look.scarf, 0.5)


## The place on the skin that is seen from the front at this spot.
func _front(origin: Vector3, x: float, y: float) -> Vector3:
	var at: Vector3 = Vector3(origin.x + x, origin.y + y, -1.6)
	for i: int in 200:
		var left: float = _far(at)
		if left < 0.001 or at.z > 0.5:
			break
		at.z += left * 0.7
	return at


## A small ball that sits flat on the skin.
func _dot(origin: Vector3, x: float, y: float, radii: Vector3, colour: Color, shine: float, lift: float = 0.0) -> void:
	var at: Vector3 = _front(origin, x, y)
	var out: Vector3 = _slope(at)
	# Do not follow every curve, or eyes on round cheeks look away from each other.
	out = out.lerp(Vector3.FORWARD, 0.45).normalized()
	var turn: Basis = Basis.looking_at(out)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var size: float = maxf(radii.x, radii.y)
	ball.radial_segments = clampi(roundi(size * 200.0), 8, 24)
	ball.rings = ball.radial_segments / 2
	_append(ball.get_mesh_arrays(), Transform3D(turn * Basis.from_scale(radii), at + out * lift), Color(colour, shine))


## A thin round line across the skin.
func _line(spots: Array[Vector2], radius: float, colour: Color) -> void:
	for i: int in spots.size() - 1:
		var a: Vector3 = _front(HEAD, spots[i].x, spots[i].y)
		var b: Vector3 = _front(HEAD, spots[i + 1].x, spots[i + 1].y)
		var stroke: CapsuleMesh = CapsuleMesh.new()
		stroke.radius = radius
		stroke.height = a.distance_to(b) + radius * 2.0
		stroke.radial_segments = 8
		stroke.rings = 2
		_append(stroke.get_mesh_arrays(), Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5), Color(colour, 0.0))


func _append(arrays: Array, place: Transform3D, colour: Color) -> void:
	var first: int = _points.size()
	var straight: Basis = place.basis.inverse().transposed()
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		_points.append(place * points[i])
		_normals.append((straight * normals[i]).normalized())
		_colours.append(colour)
		_bones.append_array([_bone, 0, 0, 0])
		_weights.append_array([1.0, 0.0, 0.0, 0.0])
	for corner: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		_faces.append(first + corner)


# ---- From soft shapes to a skin ----

func _far(at: Vector3) -> float:
	return _far_of(at, _shapes)


func _far_of(at: Vector3, shapes: Array[Shape]) -> float:
	var all: float = 9.0
	for shape: Shape in shapes:
		var d: float = shape.far(at)
		if shape.name == &"ear" and not _hollows.is_empty():
			for hollow: Shape in _hollows:
				d = _melt(d, -hollow.far(at), -0.03)
		var k: float = shape.melt
		all = minf(all, d) if k <= 0.0 else _melt(all, d, k)
	return all


## The nearer of two distances, with a soft corner. With a k below zero: the farther of the two.
static func _melt(a: float, b: float, k: float) -> float:
	var h: float = maxf(absf(k) - absf(a - b), 0.0) / absf(k)
	return minf(a, b) - h * h * k * 0.25 if k > 0.0 else maxf(a, b) - h * h * k * 0.25


func _slope(at: Vector3) -> Vector3:
	return _slope_of(at, _shapes)


func _slope_of(at: Vector3, shapes: Array[Shape]) -> Vector3:
	const E: float = 0.006
	var a: Vector3 = Vector3(1, -1, -1)
	var b: Vector3 = Vector3(-1, -1, 1)
	var c: Vector3 = Vector3(-1, 1, -1)
	var d: Vector3 = Vector3(1, 1, 1)
	return (a * _far_of(at + a * E, shapes) + b * _far_of(at + b * E, shapes) + c * _far_of(at + c * E, shapes) + d * _far_of(at + d * E, shapes)).normalized()


func _carve_skin() -> void:
	var low: Vector3 = Vector3(-1.35, -0.95, -1.25)
	var high: Vector3 = Vector3(1.35, 2.95, 2.05)
	var blocks: Vector3i = Vector3i(((high - low) / (CELL * BLOCK)).ceil())
	var grid: Vector3i = blocks * BLOCK + Vector3i.ONE
	var field: PackedFloat32Array = []
	field.resize(grid.x * grid.y * grid.z)
	field.fill(NAN)
	var reach: float = CELL * BLOCK * sqrt(3.0) * 0.5
	var busy: Array[Vector3i] = []
	var near_of: Dictionary[Vector3i, Array] = {}
	for bz: int in blocks.z:
		for by: int in blocks.y:
			for bx: int in blocks.x:
				var block: Vector3i = Vector3i(bx, by, bz)
				var middle: Vector3 = low + (Vector3(block) + Vector3.ONE * 0.5) * CELL * BLOCK
				if absf(_far(middle)) > reach * 1.7 + 0.05:
					continue
				var near: Array[Shape] = []
				for shape: Shape in _shapes:
					if shape.far(middle) < reach * 2.0 + 0.2:
						near.append(shape)
				busy.append(block)
				near_of[block] = near
				for z: int in BLOCK + 1:
					for y: int in BLOCK + 1:
						for x: int in BLOCK + 1:
							var g: Vector3i = block * BLOCK + Vector3i(x, y, z)
							var n: int = g.x + grid.x * (g.y + grid.y * g.z)
							if is_nan(field[n]):
								field[n] = _far_of(low + Vector3(g) * CELL, near)
	var corners: Array[Vector3i] = []
	for i: int in 8:
		corners.append(Vector3i(i & 1, (i >> 1) & 1, i >> 2))
	var edges: Array[Vector2i] = []
	for i: int in 8:
		for bit: int in 3:
			if not i & (1 << bit):
				edges.append(Vector2i(i, i | (1 << bit)))
	var point_of: Dictionary[int, int] = {}
	for block: Vector3i in busy:
		var near: Array[Shape] = near_of[block]
		for z: int in BLOCK:
			for y: int in BLOCK:
				for x: int in BLOCK:
					var g: Vector3i = block * BLOCK + Vector3i(x, y, z)
					var n: int = g.x + grid.x * (g.y + grid.y * g.z)
					var values: PackedFloat32Array = []
					var inside: int = 0
					for corner: Vector3i in corners:
						var v: float = field[n + corner.x + grid.x * (corner.y + grid.y * corner.z)]
						values.append(v)
						inside += 1 if v < 0.0 else 0
					if inside == 0 or inside == 8:
						continue
					var sum: Vector3 = Vector3.ZERO
					var count: int = 0
					for edge: Vector2i in edges:
						var a: float = values[edge.x]
						var b: float = values[edge.y]
						if (a < 0.0) != (b < 0.0):
							sum += Vector3(corners[edge.x]).lerp(Vector3(corners[edge.y]), a / (a - b))
							count += 1
					point_of[n] = _points.size()
					_new_point(low + (Vector3(g) + sum / count) * CELL, near)
	var strides: Array[int] = [1, grid.x, grid.x * grid.y]
	for n: int in point_of:
		for axis: int in 3:
			var a: float = field[n]
			var b: float = field[n + strides[axis]]
			if (a < 0.0) == (b < 0.0):
				continue
			var u: int = strides[(axis + 1) % 3]
			var v: int = strides[(axis + 2) % 3]
			if not (point_of.has(n - u) and point_of.has(n - v) and point_of.has(n - u - v)):
				continue
			var quad: Array[int] = [point_of[n], point_of[n - u], point_of[n - u - v], point_of[n - v]]
			if a < 0.0:
				quad.reverse()
			# Split along the shorter side, which follows the curve better.
			if _points[quad[0]].distance_squared_to(_points[quad[2]]) <= _points[quad[1]].distance_squared_to(_points[quad[3]]):
				_faces.append_array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]])
			else:
				_faces.append_array([quad[1], quad[2], quad[3], quad[1], quad[3], quad[0]])


## Puts a point exactly on the skin, with its colour, soft shadow and bones.
func _new_point(at: Vector3, near: Array[Shape]) -> void:
	var out: Vector3 = Vector3.UP
	for i: int in 3:
		out = _slope_of(at, near)
		at -= out * clampf(_far_of(at, near), -CELL * 0.5, CELL * 0.5)
	var snapped: Vector3 = _to_border(at, out, near)
	if snapped != at:
		at = snapped
		_border[_points.size()] = near
	out = _slope_of(at, near)
	_points.append(at)
	_normals.append(out)
	var nearest: float = 9.0
	var fars: PackedFloat32Array = []
	for shape: Shape in near:
		var d: float = shape.far(at)
		fars.append(d)
		nearest = minf(nearest, d)
	var colour: Color = _colour_at(at, near)
	var pulls: Dictionary[int, float] = {}
	for i: int in near.size():
		var shape: Shape = near[i]
		var extra: float = fars[i] - nearest
		var pull: float = exp(-extra / BONE_REACH)
		if pull > 0.01:
			pulls[shape.bone] = maxf(pulls.get(shape.bone, 0.0), pull)
	# Soft shadow where parts are close to each other.
	var open: float = 1.0
	for step: Vector2 in [Vector2(0.05, 0.9), Vector2(0.11, 0.7), Vector2(0.20, 0.45), Vector2(0.32, 0.25)]:
		open -= step.y * clampf((step.x - _far(at + out * step.x)) / step.x, 0.0, 1.0) * 0.42
	open = clampf(open, 0.0, 1.0)
	# The hair is a little uneven, and lighter on top.
	var life: float = 1.0 + 0.04 * out.y + 0.010 * sin(at.x * 31.0 + sin(at.y * 23.0) * 2.0) * sin(at.z * 27.0 + at.y * 19.0)
	var shadow: Color = Color(0.50, 0.44, 0.58).lerp(Color.WHITE, open) * life
	_shades.append(shadow)
	_colours.append(_shaded(colour, shadow))
	var order: Array = pulls.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return pulls[a] > pulls[b])
	order.resize(mini(order.size(), 4))
	var all: float = 0.0
	for bone: int in order:
		all += pulls[bone]
	for i: int in 4:
		_bones.append(order[i] if i < order.size() else 0)
		_weights.append(pulls[order[i]] / all if i < order.size() else 0.0)


func _colour_of(shape: Shape, at: Vector3) -> Color:
	var colour: Color = shape.colour
	for paint: Shape in _paints:
		if paint.name == shape.name:
			colour = colour.lerp(paint.colour, smoothstep(paint.melt, -paint.melt, paint.far(at)))
	if shape.name == &"ear":
		for hollow: Shape in _hollows:
			colour = colour.lerp(hollow.colour, smoothstep(hollow.melt * 0.1, -hollow.melt * 0.1, hollow.far(at) - 0.012))
	return colour


func _colour_at(at: Vector3, near: Array[Shape]) -> Color:
	var nearest: float = 9.0
	var fars: PackedFloat32Array = []
	for shape: Shape in near:
		fars.append(shape.far(at))
		nearest = minf(nearest, fars[-1])
	var colour: Color = Color(0, 0, 0, 0)
	var total: float = 0.0
	for i: int in near.size():
		var share: float = exp((nearest - fars[i]) / COLOUR_REACH)
		if share > 0.002:
			var own: Color = _colour_of(near[i], at)
			colour += Color(own.r, own.g, own.b, near[i].shine) * share
			total += share
	return colour / total


static func _shaded(colour: Color, shadow: Color) -> Color:
	return Color(minf(colour.r * shadow.r, 1.0), minf(colour.g * shadow.g, 1.0), minf(colour.b * shadow.b, 1.0), colour.a)


## Below zero on one side of the nearest border between two colours, above zero on the other. 9 when there is none.
func _border_at(at: Vector3, first: Shape, second: Shape, paint: Shape) -> float:
	if paint != null:
		return paint.far(at) - (0.012 if paint in _hollows else 0.0)
	return first.far(at) - second.far(at)


## A point near a border between two colours moves onto it, along the skin. Then the border is a clean line.
func _to_border(at: Vector3, out: Vector3, near: Array[Shape]) -> Vector3:
	var first: Shape = null
	var second: Shape = null
	var one: float = 9.0
	var two: float = 9.0
	for shape: Shape in near:
		var d: float = shape.far(at)
		if d < one:
			if first == null or not first.colour.is_equal_approx(shape.colour) or first.name != shape.name:
				second = first
				two = one
			first = shape
			one = d
		elif d < two and (not first.colour.is_equal_approx(shape.colour) or first.name != shape.name):
			second = shape
			two = d
	var best: float = CELL * 0.6
	var paint: Shape = null
	var found: bool = false
	if second != null and not first.colour.is_equal_approx(second.colour) and two - one < best * 1.4:
		best = (two - one) / 1.4
		found = true
	var patches: Array[Shape] = _paints.duplicate()
	if first.name == &"ear":
		patches.append_array(_hollows)
	for patch: Shape in patches:
		if patch.name == first.name and patch.melt < SOFT_EDGE and absf(patch.far(at)) < best:
			best = absf(patch.far(at))
			paint = patch
			found = true
	if not found:
		return at
	var moved: Vector3 = at
	for i: int in 4:
		const E: float = 0.004
		var here: float = _border_at(moved, first, second, paint)
		var slope: Vector3 = Vector3(
			_border_at(moved + Vector3(E, 0, 0), first, second, paint) - here,
			_border_at(moved + Vector3(0, E, 0), first, second, paint) - here,
			_border_at(moved + Vector3(0, 0, E), first, second, paint) - here) / E
		slope -= out * slope.dot(out)
		if slope.length_squared() < 0.04:
			return at
		moved -= slope * here / slope.length_squared()
		out = _slope_of(moved, near)
		moved -= out * _far_of(moved, near)
	return moved if moved.distance_to(at) < CELL * 0.9 else at


## Every triangle at a border takes the colour of its own side, so its corners there are doubled.
func _split_borders() -> void:
	var twins: Dictionary[Vector4i, int] = {}
	for n: int in range(0, _faces.size(), 3):
		var middle: Vector3 = (_points[_faces[n]] + _points[_faces[n + 1]] + _points[_faces[n + 2]]) / 3.0
		for i: int in 3:
			var point: int = _faces[n + i]
			if not _border.has(point):
				continue
			var near: Array[Shape] = _border[point]
			var colour: Color = _shaded(_colour_at(_points[point].lerp(middle, 0.5), near), _shades[point])
			var key: Vector4i = Vector4i(point, roundi(colour.r * 24.0), roundi(colour.g * 24.0), roundi(colour.b * 24.0))
			if not twins.has(key):
				twins[key] = _points.size()
				_points.append(_points[point])
				_normals.append(_normals[point])
				_colours.append(colour)
				_bones.append_array(_bones.slice(point * 4, point * 4 + 4))
				_weights.append_array(_weights.slice(point * 4, point * 4 + 4))
			_faces[n + i] = twins[key]
