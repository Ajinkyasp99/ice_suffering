class_name NatureKit
extends RefCounted
## Builds the trees and stones of the slope from code. Unlike the scenery of MeshKit they have soft shapes, and
## shaders of their own draw the needles, the bark, the rock and the snow on them.

## Kept between rides. Building them again would hold up every return to the start.
static var _ready_made: Dictionary[String, ArrayMesh] = {}

var _points: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _places: PackedVector2Array = []
## R is the part: 0 a branch, 0.5 bark. G is how much light gets there.
var _parts: PackedColorArray = []
var _faces: PackedInt32Array = []
## Parts of each branch along its length.
var _pieces: int = 2
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _done() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _places
	arrays[Mesh.ARRAY_COLOR] = _parts
	arrays[Mesh.ARRAY_INDEX] = _faces
	var result: ArrayMesh = ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result


func _point(at: Vector3, normal: Vector3, place: Vector2 = Vector2.ZERO, part: float = 0.0, light: float = 1.0) -> int:
	_points.append(at)
	_normals.append(normal)
	_places.append(place)
	_parts.append(Color(part, light, 0.0))
	return _points.size() - 1


## A snowy spruce: a trunk with rings of drooping branches, wide at the bottom. "full" is the number of branches in
## the lowest ring.
static func spruce(seed_value: int, tall: float, wide: float, rings: int, full: int, far: bool = false) -> ArrayMesh:
	var key: String = "spruce %s" % [[seed_value, tall, wide, rings, full, far]]
	if _ready_made.has(key):
		return _ready_made[key]
	var kit: NatureKit = NatureKit.new()
	kit._rng.seed = seed_value
	kit._pieces = 1 if far else 2
	var rng: RandomNumberGenerator = kit._rng
	var fuller: float = 1.35 if far else 1.0
	for ring: int in rings:
		var part: float = (ring + 0.3) / rings
		var y: float = lerpf(tall * 0.10, tall * 0.95, pow(part, 0.84))
		var long: float = wide * pow(1.0 - part, 0.82) + 0.22
		var count: int = roundi(lerpf(full, 3.0 if far else 5.0, part))
		var start: float = rng.randf() * TAU
		for i: int in count:
			var own: float = long * rng.randf_range(0.80, 1.12)
			var turn: float = start + (i + rng.randf_range(-0.22, 0.22)) / count * TAU
			kit._branch(y + rng.randf_range(-0.16, 0.16), turn, own, own * lerpf(0.86, 0.98, part) * fuller, lerpf(-0.12, 0.22, part * part) + rng.randf_range(-0.08, 0.08), lerpf(0.24, 0.05, part), rng.randf_range(0.86, 1.08))
	for i: int in 3:
		kit._branch(tall * 0.90, TAU * i / 3.0, tall * 0.115, 0.34, 1.42, 0.0, 1.0)
	# The trunk goes deep into the snow, because the ground under it can be steep.
	var sides: int = 3 if far else 6
	var first: int = kit._points.size()
	for i: int in sides + 1:
		var way: Vector3 = Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
		kit._point(way * tall * 0.034 + Vector3(0, -1.6, 0), way, Vector2.ZERO, 0.5, 0.8)
		kit._point(way * 0.02 + Vector3(0, tall * 0.94, 0), way, Vector2.ZERO, 0.5, 0.8)
	for i: int in sides:
		var a: int = first + i * 2
		kit._faces.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	_ready_made[key] = kit._done()
	return _ready_made[key]


## One branch, folded along the middle like a little roof and bent down at the end.
func _branch(y: float, turn: float, long: float, broad: float, pitch: float, droop: float, light: float) -> void:
	var out: Vector3 = Vector3(cos(turn), 0, sin(turn))
	var across: Vector3 = Vector3(-out.z, 0, out.x)
	var first: int = _points.size()
	for i: int in _pieces + 1:
		var part: float = float(i) / _pieces
		var middle: Vector3 = out * long * part * cos(pitch) + Vector3(0, y + long * (sin(pitch) * part - droop * part * part), 0)
		for side: float in [-1.0, 0.0, 1.0]:
			var at: Vector3 = middle + across * side * broad * 0.5 - Vector3(0, absf(side) * broad * 0.20, 0)
			var normal: Vector3 = (out * (0.55 + 0.35 * part) + Vector3(0, 0.75, 0) + across * side * 0.45).normalized()
			_point(at, normal, Vector2(0.02 + 0.97 * part, 0.5 + side * 0.49), 0.0, light * lerpf(0.50, 1.0, pow(part, 0.7)))
	for i: int in _pieces:
		for k: int in 2:
			var a: int = first + i * 3 + k
			_faces.append_array([a, a + 3, a + 1, a + 1, a + 3, a + 4])


## A large stone with two smaller ones against it.
static func stones(seed_value: int, size: Vector3) -> ArrayMesh:
	var key: String = "stones %s" % [[seed_value, size]]
	if _ready_made.has(key):
		return _ready_made[key]
	var kit: NatureKit = NatureKit.new()
	kit._rng.seed = seed_value
	kit._stone(Vector3(0, size.y * 0.30, 0), size, 14, 9)
	for side: float in [-1.0, 1.0]:
		var small: Vector3 = size * kit._rng.randf_range(0.32, 0.46)
		kit._stone(Vector3(side * size.x * 0.88, small.y * 0.30, kit._rng.randf_range(-0.6, 0.6) * size.z), small, 9, 6)
	_ready_made[key] = kit._done()
	return _ready_made[key]


## A ball with flat broken faces and worn edges.
func _stone(middle: Vector3, size: Vector3, sides: int, rings: int) -> void:
	var cuts: Array[Plane] = []
	for i: int in 17:
		var way: Vector3 = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.5, 1.0), _rng.randf_range(-1.0, 1.0)).normalized()
		cuts.append(Plane(way, _rng.randf_range(0.66, 0.92) + 0.16 * maxf(0.0, way.y)))
	var grid: PackedVector3Array = []
	for ring: int in rings + 1:
		var tilt: float = PI * ring / rings
		for side: int in sides + 1:
			var turn: float = TAU * (side % sides) / sides
			var at: Vector3 = Vector3(sin(tilt) * cos(turn), cos(tilt), sin(tilt) * sin(turn))
			for cut: Plane in cuts:
				at -= cut.normal * maxf(0.0, cut.distance_to(at)) * 0.93
			grid.append(at * (1.0 + 0.035 * sin(at.x * 9.0 + size.x) * sin(at.y * 8.0 + 2.0) * sin(at.z * 10.0)) * size)
	var first: int = _points.size()
	var row: int = sides + 1
	for ring: int in rings + 1:
		for side: int in sides + 1:
			var left: Vector3 = grid[ring * row + posmod(side - 1, sides)]
			var right: Vector3 = grid[ring * row + (side + 1) % sides]
			var up: Vector3 = grid[maxi(ring - 1, 0) * row + side]
			var down: Vector3 = grid[mini(ring + 1, rings) * row + side]
			var normal: Vector3 = (right - left).cross(up - down).normalized()
			if ring == 0 or ring == rings:
				normal = Vector3.UP if ring == 0 else Vector3.DOWN
			elif normal.dot(grid[ring * row + side]) < 0.0:
				normal = -normal
			_point(middle + grid[ring * row + side], normal)
	for ring: int in rings:
		for side: int in sides:
			var a: int = first + ring * row + side
			_faces.append_array([a, a + row, a + 1, a + 1, a + row, a + row + 1])
