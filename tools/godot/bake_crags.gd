extends SceneTree
## Bakes the large rocks of the mountains into track/crag_*.res.
## Usage: godot --headless --path . --script res://tools/godot/bake_crags.gd
## x points down to the valley, y up, z along the way. The mountain is steep there, about 45 degrees and more, so a rock
## goes down far on the side of the valley and is open below, where the snow hides it. Broken blocks stand against each
## other. Layers, joints and breaks are cut into them, and COLOR.r is how much light gets into the corners.

const CELL: float = 1.75
const LOW: Vector3 = Vector3(-15, -46, -24)
const HIGH: Vector3 = Vector3(21, 23, 24)

class Block:
	var middle: Vector3
	var planes: Array[Plane] = []


var _blocks: Array[Block] = []
var _noise: FastNoiseLite = FastNoiseLite.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _dip: Vector3


func _initialize() -> void:
	# Each block: middle x and z, height of the top, half the depth, half the width, turn.
	_bake("wall", 21, [
		[-1.0, 0.0, 15.0, 7.5, 6.0, 0.10], [0.5, -8.5, 11.5, 6.5, 5.0, -0.22], [0.0, 8.0, 12.5, 6.5, 4.6, 0.30],
		[4.5, 3.5, 5.0, 5.0, 4.6, -0.12], [3.5, -14.0, 3.5, 5.0, 4.2, 0.25], [4.0, 13.5, 2.0, 5.0, 4.0, -0.30],
		[6.5, -5.0, -2.0, 4.6, 5.0, 0.35]])
	_bake("tower", 34, [
		[-1.0, 1.0, 19.5, 5.2, 4.6, 0.35], [1.5, -4.0, 13.0, 5.0, 4.2, -0.15], [1.0, 6.2, 9.0, 5.4, 4.0, 0.12],
		[4.5, 0.5, 6.0, 4.6, 4.4, 0.55], [4.0, -8.5, 2.5, 4.8, 4.0, 0.30], [6.5, 5.5, -3.0, 4.4, 4.4, -0.40]])
	_bake("rib", 47, [
		[-3.0, -4.0, 11.5, 6.5, 5.4, -0.40], [2.0, -1.5, 7.0, 5.5, 4.8, -0.25], [-1.0, 6.5, 8.5, 6.0, 5.2, 0.15],
		[5.5, 3.0, 0.5, 4.8, 5.0, 0.05], [6.0, -7.5, -1.0, 4.6, 4.4, -0.50], [2.5, 12.5, 1.5, 5.0, 3.8, 0.35]])
	quit()


func _bake(title: String, number: int, shape: Array) -> void:
	_rng.seed = number
	_noise.seed = number
	_noise.fractal_octaves = 3
	_noise.frequency = 1.0
	_dip = Vector3(_rng.randf_range(-0.10, 0.02), 1.0, _rng.randf_range(-0.16, 0.16)).normalized()
	_blocks.clear()
	for each: Array in shape:
		_blocks.append(_block(each))
	var count: Vector3i = Vector3i(((HIGH - LOW) / CELL).ceil())
	var row: int = count.x + 1
	var sheet: int = row * (count.y + 1)
	var field: PackedFloat32Array = []
	field.resize(sheet * (count.z + 1))
	for z: int in count.z + 1:
		for y: int in count.y + 1:
			for x: int in row:
				field[x + y * row + z * sheet] = _far(LOW + Vector3(x, y, z) * CELL)
	# One point in every cell that the surface goes through, and a face across every edge that it cuts.
	var points: PackedVector3Array = []
	var point_of: Dictionary[int, int] = {}
	for z: int in count.z:
		for y: int in count.y:
			for x: int in count.x:
				var n: int = x + y * row + z * sheet
				var sum: Vector3 = Vector3.ZERO
				var cuts: int = 0
				for a: int in 8:
					for bit: int in [1, 2, 4]:
						if a & bit:
							continue
						var from: float = field[n + _corner(a, row, sheet)]
						var to: float = field[n + _corner(a | bit, row, sheet)]
						if (from < 0.0) != (to < 0.0):
							var p: Vector3 = Vector3(a & 1, a >> 1 & 1, a >> 2)
							sum += p.lerp(Vector3((a | bit) & 1, (a | bit) >> 1 & 1, (a | bit) >> 2), from / (from - to))
							cuts += 1
				if cuts > 0:
					var at: Vector3 = LOW + (Vector3(x, y, z) + sum / cuts) * CELL
					for i: int in 3:
						at -= _slope(at, 0.12) * clampf(_far(at), -0.35, 0.35) * CELL * 0.7
					point_of[n] = points.size()
					points.append(at)
	var faces: PackedInt32Array = []
	var strides: Array[int] = [1, row, sheet]
	for n: int in point_of:
		for axis: int in 3:
			var inside: bool = field[n] < 0.0
			if inside == (field[n + strides[axis]] < 0.0):
				continue
			var u: int = strides[(axis + 1) % 3]
			var v: int = strides[(axis + 2) % 3]
			var q: Array[int] = []
			for k: int in [n, n - u, n - u - v, n - v]:
				q.append(point_of.get(k, -1) as int)
			if q.has(-1) or q.all(func(i: int) -> bool: return _is_buried(points[i])):
				continue
			if inside:
				q.reverse() # Godot draws clockwise faces.
			if points[q[0]].distance_squared_to(points[q[2]]) <= points[q[1]].distance_squared_to(points[q[3]]):
				faces.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
			else:
				faces.append_array([q[1], q[2], q[3], q[1], q[3], q[0]])
	_save(title, points, faces)


## Only the points that are left in use.
func _save(title: String, points: PackedVector3Array, faces: PackedInt32Array) -> void:
	var used: Dictionary[int, int] = {}
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var kept: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var shades: PackedColorArray = []
	for i: int in faces.size():
		var old: int = faces[i]
		if not used.has(old):
			used[old] = kept.size()
			var at: Vector3 = points[old]
			var normal: Vector3 = _slope(at, 0.30)
			var open: float = 1.0
			for reach: float in [0.8, 2.0, 4.0]:
				open -= 0.34 * clampf(1.0 - _far(at + normal * reach) / reach, 0.0, 1.0)
			kept.append(at)
			normals.append(normal)
			shades.append(Color(clampf(open, 0.0, 1.0), 0.0, 0.0))
		faces[i] = used[old]
	arrays[Mesh.ARRAY_VERTEX] = kept
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = shades
	arrays[Mesh.ARRAY_INDEX] = faces
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	print("crag %s: %d points, %d triangles, %s, error %d" % [title, kept.size(), faces.size() / 3, made.get_aabb(), ResourceSaver.save(made, "res://track/crag_%s.res" % title, ResourceSaver.FLAG_COMPRESS)])


## Deep enough under the snow that nobody can see it. The ground falls towards the valley, and rises and falls along the way.
func _is_buried(at: Vector3) -> bool:
	return at.y < -2.1 * maxf(at.x, 0.0) - 0.6 * minf(at.x, 0.0) - 0.75 * absf(at.z) - 5.5


func _corner(a: int, row: int, sheet: int) -> int:
	return (a & 1) + (a >> 1 & 1) * row + (a >> 2) * sheet


## A block with steep sides that lean back a little, a sloping top, and broken corners.
func _block(shape: Array) -> Block:
	var made: Block = Block.new()
	var top: float = shape[2]
	made.middle = Vector3(shape[0] as float, 0.0, shape[1] as float)
	var turn: float = shape[5]
	for side: int in 4:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, turn + side * PI * 0.5 + _rng.randf_range(-0.16, 0.16))
		var half: float = shape[3 if side % 2 == 0 else 4]
		var lean: float = _rng.randf_range(0.05, 0.17) if side != 0 else _rng.randf_range(0.10, 0.24)
		made.planes.append(Plane((way + Vector3(0, lean, 0)).normalized(), made.middle + way * half))
	made.planes.append(Plane(Vector3(_rng.randf_range(-0.10, 0.34), 1.0, _rng.randf_range(-0.30, 0.30)).normalized(), made.middle + Vector3(0, top, 0)))
	# Broken corners, near the top and down the edges.
	for i: int in 7:
		var way: Vector3 = Vector3(_rng.randf_range(-0.5, 1.0), _rng.randf_range(0.1, 0.9), _rng.randf_range(-1.0, 1.0)).normalized()
		var from: Vector3 = made.middle + Vector3(0, top - _rng.randf_range(3.0, 11.0), 0)
		made.planes.append(Plane(way, from + way * _rng.randf_range(5.0, 6.8)))
	return made


## Metres to the surface, about. Below 0 inside.
func _far(at: Vector3) -> float:
	# Nothing in nature is quite flat.
	var bent: Vector3 = at + 1.1 * Vector3(_noise.get_noise_3dv(at * 0.07), 0.0, _noise.get_noise_3dv(at * 0.07 + Vector3(40, 0, 0)))
	var result: float = INF
	for block: Block in _blocks:
		var own: float = -INF
		for plane: Plane in block.planes:
			own = maxf(own, plane.distance_to(bent))
		result = minf(result, own)
	if absf(result) > 4.0:
		return result
	# Layers of different hardness: some stand out as ledges, others are worn back.
	var layer: float = bent.dot(_dip) / 2.9 + 0.5 * _noise.get_noise_3dv(at * 0.05 + Vector3(0, 90, 0))
	var here: float = floorf(layer)
	result += lerpf(_worn(here), _worn(here + 1.0), smoothstep(0.80, 1.0, layer - here))
	# Joints that run down, and rough breaks.
	var joint: float = absf(_noise.get_noise_3d(at.x * 0.16, at.y * 0.022, at.z * 0.16 + 70.0))
	result += 1.3 * (1.0 - smoothstep(0.0, 0.10, joint))
	return result + 0.75 * _noise.get_noise_3dv(at * 0.22) + 0.30 * absf(_noise.get_noise_3dv(at * 0.6))


func _worn(layer: float) -> float:
	return 1.15 * float(posmod(hash(int(layer) * 31 + _noise.seed), 1000)) / 1000.0


func _slope(at: Vector3, step: float) -> Vector3:
	return Vector3(
		_far(at + Vector3(step, 0, 0)) - _far(at - Vector3(step, 0, 0)),
		_far(at + Vector3(0, step, 0)) - _far(at - Vector3(0, step, 0)),
		_far(at + Vector3(0, 0, step)) - _far(at - Vector3(0, 0, step))).normalized()
