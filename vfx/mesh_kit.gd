class_name MeshKit
extends RefCounted
## Builds low-poly, flat-shaded scenery from code, with colours stored in the vertices.

const SNOW: Color = Color(0.96, 0.99, 1.0)

var _tool: SurfaceTool = SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func done() -> ArrayMesh:
	return _tool.commit()


## Adds one triangle facing away from the inside point. Faces that look up can carry snow.
func face(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, colour: Color, snow_from: float = 2.0) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	if normal.dot((a + b + c) / 3.0 - inside) < 0.0:
		normal = -normal
	else:
		# Godot draws clockwise faces.
		var swap: Vector3 = b
		b = c
		c = swap
	for point: Vector3 in [a, b, c]:
		_tool.set_normal(normal)
		_tool.set_color(SNOW if normal.y > snow_from else colour)
		_tool.add_vertex(point)


## A cone or prism between two rings. A top radius of 0 makes a point.
func ring(base: Vector3, top: Vector3, base_radius: float, top_radius: float, sides: int, colour: Color, snow_from: float = 2.0, twist: float = 0.0) -> void:
	var inside: Vector3 = (base + top) * 0.5
	for i: int in sides:
		var a0: float = TAU * i / sides + twist
		var a1: float = TAU * (i + 1) / sides + twist
		var b0: Vector3 = base + Vector3(cos(a0), 0, sin(a0)) * base_radius
		var b1: Vector3 = base + Vector3(cos(a1), 0, sin(a1)) * base_radius
		var t0: Vector3 = top + Vector3(cos(a0), 0, sin(a0)) * top_radius
		var t1: Vector3 = top + Vector3(cos(a1), 0, sin(a1)) * top_radius
		face(b0, b1, t0, inside, colour, snow_from)
		if top_radius > 0.0:
			face(b1, t1, t0, inside, colour, snow_from)
			face(t0, t1, top, inside, colour, snow_from)
		face(b0, b1, base, inside, colour)


## A faceted boulder with a snow cap.
func boulder(centre: Vector3, size: Vector3, colour: Color, rng: RandomNumberGenerator) -> void:
	const RINGS: int = 5
	const SIDES: int = 7
	var points: Array[PackedVector3Array] = []
	for r: int in RINGS + 1:
		var row: PackedVector3Array = []
		var tilt: float = PI * r / RINGS
		for s: int in SIDES:
			var turn: float = TAU * (s + 0.5 * (r % 2)) / SIDES
			var bump: float = rng.randf_range(0.82, 1.14) if r > 0 and r < RINGS else 1.0
			row.append(centre + Vector3(sin(tilt) * cos(turn), cos(tilt) * 0.9, sin(tilt) * sin(turn)) * size * bump)
		points.append(row)
	for r: int in RINGS:
		for s: int in SIDES:
			var n: int = (s + 1) % SIDES
			var shade: Color = colour.darkened(rng.randf_range(0.0, 0.14))
			face(points[r][s], points[r][n], points[r + 1][s], centre, shade, 0.55)
			face(points[r][n], points[r + 1][n], points[r + 1][s], centre, shade, 0.55)


## A natural bridge of ice that crosses the whole slope.
static func arch(rng: RandomNumberGenerator) -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	const PIECES: int = 25
	for i: int in PIECES:
		var turn: float = PI * i / (PIECES - 1)
		var place: Vector3 = Vector3(cos(turn) * 37.0, sin(turn) * 33.0 + 1.0, 0)
		var size: float = lerpf(8.0, 5.4, sin(turn)) * rng.randf_range(0.9, 1.15)
		kit.boulder(place, Vector3(size, size, size * 0.85), Color(0.66, 0.86, 0.96), rng)
	return kit.done()


## A pink snow goose facing forward, with wings along x.
static func bird() -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	var pink: Color = Color(1.0, 0.45, 0.62)
	var tip: Color = Color(0.22, 0.20, 0.50)
	var beak: Color = Color(1.0, 0.78, 0.20)
	# Nose to tail, as rings around z.
	var rings: Array[Vector3] = [Vector3(0.10, 0.03, -1.10), Vector3(0.09, 0.09, -0.92), Vector3(0.02, 0.07, -0.62), Vector3(0.0, 0.20, -0.25), Vector3(0.0, 0.19, 0.20), Vector3(0.04, 0.05, 0.62)]
	for i: int in rings.size() - 1:
		for side: int in 6:
			var a: Vector3 = _hoop(rings[i], side)
			var b: Vector3 = _hoop(rings[i], side + 1)
			var c: Vector3 = _hoop(rings[i + 1], side)
			var d: Vector3 = _hoop(rings[i + 1], side + 1)
			var inside: Vector3 = Vector3(0, (rings[i].x + rings[i + 1].x) * 0.5, (rings[i].z + rings[i + 1].z) * 0.5)
			kit.face(a, b, c, inside, beak if i == 0 else pink)
			kit.face(b, d, c, inside, beak if i == 0 else pink)
	kit.face(Vector3(0, 0.05, 0.5), Vector3(-0.28, 0.06, 0.95), Vector3(0.28, 0.06, 0.95), Vector3(0, -1, 0.7), pink.darkened(0.06))
	for way: float in [-1.0, 1.0]:
		var line: Array[Vector3] = [Vector3(0.10, 0.10, -0.36), Vector3(0.75, 0.12, -0.42), Vector3(1.30, 0.12, -0.18), Vector3(1.75, 0.12, 0.16)]
		var back: Array[Vector3] = [Vector3(0.10, 0.10, 0.26), Vector3(0.75, 0.12, 0.20), Vector3(1.30, 0.12, 0.22), Vector3(1.75, 0.12, 0.18)]
		for i: int in 3:
			var m: Vector3 = Vector3(way, 1, 1)
			var shade: Color = tip if i == 2 else Color(1.0, 0.82, 0.88) if i == 1 else pink
			kit.face(line[i] * m, line[i + 1] * m, back[i] * m, Vector3(way, -1, 0), shade)
			kit.face(line[i + 1] * m, back[i + 1] * m, back[i] * m, Vector3(way, -1, 0), shade)
	return kit.done()


## x is the height of the ring's centre, y its radius and z its place.
static func _hoop(shape: Vector3, side: int) -> Vector3:
	return Vector3(cos(TAU * side / 6.0) * shape.y, shape.x + sin(TAU * side / 6.0) * shape.y, shape.z)


## Three glowing arrows that lie on the snow and give a burst of speed.
static func pad() -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	for i: int in 3:
		var z: float = 2.6 - i * 2.6
		var colour: Color = Color(1.0, 0.62, 0.24).lerp(Color(1.0, 0.86, 0.45), i / 2.0)
		for side: float in [-1.0, 1.0]:
			var tip: Vector3 = Vector3(0, 0, z - 1.7)
			var tail: Vector3 = Vector3(side * 2.9, 0, z + 0.5)
			var back: Vector3 = Vector3(0, 0, z + 1.25)
			kit.face(tip, tail, back.lerp(tip, 0.55), Vector3(0, -5, z), colour)
			kit.face(tail, tail + Vector3(0, 0, 1.3), back.lerp(tip, 0.55), Vector3(0, -5, z), colour)
	return kit.done()
