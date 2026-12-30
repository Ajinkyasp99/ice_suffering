extends SceneTree
## Bakes the two rock walls of the gorge into track/gorge.res.
## Usage: godot --headless --path . --script res://tools/godot/bake_gorge.gd
## x is metres from the middle of the way, y metres above it, z metres along from the middle of the gorge. The shader
## vfx/shaders/cliff.gdshader only bends the walls along the way. The rock is not worked out there: the graphics card
## does that twice for a picture, and two results that differ by a hair leave holes.

const ROWS: int = 25
const CAPS: int = 4
const LONG: float = 126.0
const STEP: float = 2.25


func _initialize() -> void:
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var faces: PackedInt32Array = []
	var columns: int = roundi(LONG * 2.0 / STEP) + 1
	for side: float in [-1.0, 1.0]:
		var first: int = points.size()
		for row: int in ROWS + CAPS:
			var part: float = row / (ROWS - 1.0) if row < ROWS else 1.0 + (row - ROWS + 1.0) / CAPS
			for column: int in columns:
				var d: float = column * STEP - LONG
				var here: Vector3 = _place(side, part, d)
				points.append(here)
				normals.append(((_place(side, part + 0.03, d) - here).cross(_place(side, part, d + 1.2) - here) * side).normalized())
		for row: int in ROWS + CAPS - 1:
			for column: int in columns - 1:
				var a: int = first + row * columns + column
				faces.append_array([a, a + 1, a + columns, a + 1, a + columns + 1, a + columns])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = faces
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var inside: int = 0
	for i: int in points.size():
		inside += int(normals[i].x * points[i].x <= 0.05 or normals[i].y > 0.5)
	print("gorge: %d points, %d%% face the way, error %d" % [points.size(), roundi(100.0 * inside / points.size()), ResourceSaver.save(made, "res://track/gorge.res", ResourceSaver.FLAG_COMPRESS)])
	quit()


## One point of a wall. "part" is 0 at the foot, 1 at the edge, and up to 2 over the snow on top.
func _place(side: float, part: float, d: float) -> Vector3:
	var at: float = Route.middle(1, 0) + d
	var along: float = d + side * 211.0 + 400.0
	var top: float = (34.0 + 20.0 * _bumps(along / 38.0, 3.0) + 7.0 * _bumps(along / 11.0, 9.0)) * Route.wall(at)
	var cap: float = maxf(0.0, part - 1.0)
	var h: float = minf(part, 1.0) * (top + 5.0) - 5.0
	# Layers of rock, each a little further back than the one below.
	var layer: float = h / 8.0 + 1.4 * _bumps(along / 50.0, 20.0) + 0.35 * _bumps(along / 9.0, 31.0)
	var out: float = 4.8 + 0.07 * maxf(h, 0.0) + 1.5 * (floorf(layer) + smoothstep(0.70, 1.0, layer - floorf(layer)))
	# Buttresses with gullies between them, and smaller breaks.
	out += 5.0 * smoothstep(0.30, 0.72, _bumps(along / 21.0, h / 70.0 + 40.0))
	out += 2.4 * _bumps(along / 6.5, h / 11.0 + 60.0) + 0.9 * _bumps(along / 2.9, h / 4.0 + 80.0)
	return Vector3(side * (Route.width(at) + out + cap * 34.0), h + cap * 5.0, -d)


func _bumps(x: float, y: float) -> float:
	var cell: Vector2 = Vector2(floorf(x), floorf(y))
	var f: Vector2 = Vector2(x, y) - cell
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	return lerpf(lerpf(_hash(cell), _hash(cell + Vector2(1, 0)), f.x), lerpf(_hash(cell + Vector2(0, 1)), _hash(cell + Vector2(1, 1)), f.x), f.y)


func _hash(cell: Vector2) -> float:
	return float(hash(Vector2i(cell)) % 10007) / 10007.0
