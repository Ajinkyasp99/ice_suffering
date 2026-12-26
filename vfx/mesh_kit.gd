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


## A six-sided gold piece with a raised snowflake.
func coin() -> void:
	var gold: Color = Color(1.0, 0.74, 0.16)
	for side: float in [-1.0, 1.0]:
		var face_z: Vector3 = Vector3(0, 0, side * 0.10)
		for i: int in 6:
			var a: Vector3 = _around(i, 0.80)
			var b: Vector3 = _around(i + 1, 0.80)
			var inner_a: Vector3 = _around(i, 0.62) + face_z
			var inner_b: Vector3 = _around(i + 1, 0.62) + face_z
			face(a + face_z, b + face_z, inner_a, -face_z, gold.lightened(0.25))
			face(b + face_z, inner_b, inner_a, -face_z, gold.lightened(0.25))
			face(inner_a, inner_b, face_z * 0.6, -face_z, gold.darkened(0.08))
			face(a + face_z, b + face_z, a, Vector3.ZERO, gold.darkened(0.15))
			face(b + face_z, b, a, Vector3.ZERO, gold.darkened(0.15))
			var spoke: Vector3 = _around(i, 0.46)
			var wide: Vector3 = spoke.cross(Vector3.BACK).normalized() * 0.075
			face(face_z * 1.5 + wide, face_z * 1.5 - wide, spoke + face_z * 1.5, -face_z, Color(1.0, 0.96, 0.78))


func _around(corner: int, radius: float) -> Vector3:
	return Vector3(sin(TAU * corner / 6.0), cos(TAU * corner / 6.0), 0) * radius


static func pine(rng: RandomNumberGenerator) -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	kit.ring(Vector3(0, -1.5, 0), Vector3(0, 1.4, 0), 0.38, 0.3, 6, Color(0.42, 0.28, 0.24))
	for layer: int in 4:
		var y: float = 0.9 + layer * 1.45
		var radius: float = 2.3 - layer * 0.5
		var green: Color = Color(0.20, 0.55, 0.50).lerp(Color(0.38, 0.72, 0.60), layer / 3.0)
		kit.ring(Vector3(0, y, 0), Vector3(0, y + 2.3, 0), radius, 0.0, 8, green, 2.0, rng.randf())
		kit.ring(Vector3(0, y + 1.05, 0), Vector3(0, y + 2.45, 0), radius * 0.58, 0.0, 8, SNOW, 2.0, rng.randf())
	return kit.done()


static func rocks(rng: RandomNumberGenerator) -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	var stone: Color = Color(0.72, 0.66, 0.74)
	kit.boulder(Vector3(0, 0.8, 0), Vector3(2.4, 2.2, 2.2), stone, rng)
	kit.boulder(Vector3(2.1, 0.2, 0.8), Vector3(1.3, 1.2, 1.4), stone.lightened(0.08), rng)
	return kit.done()


## A tall stack of stone for the sides of the valley.
static func cliff(rng: RandomNumberGenerator) -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	var stone: Color = Color(0.76, 0.67, 0.72)
	kit.boulder(Vector3(0, 4, 0), Vector3(10, 9, 9), stone, rng)
	kit.boulder(Vector3(4, 12, -2), Vector3(7.5, 7, 7), stone.lightened(0.05), rng)
	kit.boulder(Vector3(-7, 1, 5), Vector3(6, 6, 6), stone.darkened(0.05), rng)
	kit.boulder(Vector3(2, 19, -1), Vector3(4.6, 4.4, 4.6), stone.lightened(0.1), rng)
	return kit.done()


static func crystals(rng: RandomNumberGenerator) -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	for i: int in 6:
		var turn: float = TAU * i / 6.0 + rng.randf()
		var out: Vector3 = Vector3(cos(turn), 0, sin(turn)) * (0.0 if i == 0 else rng.randf_range(1.2, 2.2))
		var tall: float = 7.5 if i == 0 else rng.randf_range(2.6, 5.0)
		var width: float = tall * 0.15 + 0.15
		var lean: Vector3 = out * 0.45 + Vector3(0, tall, 0)
		var colour: Color = Color(0.36, 0.78, 0.92).lerp(Color(0.62, 0.62, 0.98), rng.randf())
		kit.ring(out - Vector3(0, 1.5, 0), out + lean * 0.78, width * 0.8, width, 6, colour)
		kit.ring(out + lean * 0.78, out + lean, width, 0.0, 6, colour.lightened(0.45))
	return kit.done()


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


static func flag(_rng: RandomNumberGenerator) -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	kit.ring(Vector3(0, -1, 0), Vector3(0, 4.2, 0), 0.09, 0.09, 5, Color(0.16, 0.2, 0.42))
	kit.face(Vector3(0, 4.1, 0), Vector3(0, 2.7, 0), Vector3(1.9, 3.4, 0), Vector3(0.5, 3.4, -1), Color(1.0, 0.45, 0.32))
	kit.face(Vector3(0, 4.1, 0), Vector3(0, 2.7, 0), Vector3(1.9, 3.4, 0), Vector3(0.5, 3.4, 1), Color(1.0, 0.45, 0.32))
	return kit.done()


## Two posts with a cloth banner between them.
static func gate(colour: Color) -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	for side: float in [-7.0, 7.0]:
		for i: int in 6:
			kit.ring(Vector3(side, i * 1.7 - 1.2, 0), Vector3(side, i * 1.7 + 0.5, 0), 0.34, 0.34, 8, SNOW if i % 2 == 0 else colour)
		kit.ring(Vector3(side, 9.0, 0), Vector3(side, 10.1, 0), 0.55, 0.0, 8, colour)
	for front: float in [-1.0, 1.0]:
		var z: Vector3 = Vector3(0, 0, front * 0.12)
		for i: int in 10:
			var a: float = lerpf(-6.7, 6.7, i / 10.0)
			var b: float = lerpf(-6.7, 6.7, (i + 1) / 10.0)
			var sag_a: float = 0.05 * (1.0 - a * a / 45.0) * 8.0
			var sag_b: float = 0.05 * (1.0 - b * b / 45.0) * 8.0
			kit.face(Vector3(a, 9.1 - sag_a, 0) + z, Vector3(b, 9.1 - sag_b, 0) + z, Vector3(a, 7.4 - sag_a, 0) + z, Vector3(0, 8, 0) - z, colour)
			kit.face(Vector3(b, 9.1 - sag_b, 0) + z, Vector3(b, 7.4 - sag_b, 0) + z, Vector3(a, 7.4 - sag_a, 0) + z, Vector3(0, 8, 0) - z, colour)
	return kit.done()


## A wooden board on two posts. The picture shows a ramp, a bend or a steep way down.
static func sign_board(kind: StringName) -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	var wood: Color = Color(0.55, 0.35, 0.22)
	var ink: Color = Color(0.10, 0.16, 0.34)
	var paint: Color = Color(1.0, 0.80, 0.24)
	if kind == &"jump":
		paint = Color(1.0, 0.55, 0.22)
	elif kind == &"drop":
		paint = Color(0.45, 0.80, 0.98)
	for side: float in [-1.5, 1.5]:
		kit.ring(Vector3(side, -1.5, -0.25), Vector3(side, 5.9, -0.25), 0.17, 0.17, 6, wood)
	kit.slab(Vector2(0, 4.2), Vector2(5.4, 3.5), -0.12, 0.10, wood)
	kit.slab(Vector2(0, 4.2), Vector2(4.9, 3.0), 0.0, 0.16, paint)
	kit.slab(Vector2(0, 6.05), Vector2(5.7, 0.35), -0.2, 0.25, SNOW)
	match kind:
		&"jump":
			kit.flat([Vector2(-2.0, 3.0), Vector2(1.0, 3.0), Vector2(1.0, 4.3)], ink)
			kit.flat([Vector2(-0.9, 4.25), Vector2(-0.6, 3.85), Vector2(1.0, 4.85), Vector2(0.75, 5.2)], ink)
			kit.flat([Vector2(0.35, 5.45), Vector2(1.95, 5.5), Vector2(1.15, 4.35)], ink)
		&"drop":
			kit.flat([Vector2(-2.1, 3.0), Vector2(-2.1, 5.3), Vector2(1.9, 3.0)], ink)
			kit.flat([Vector2(-0.7, 5.35), Vector2(-0.35, 5.6), Vector2(1.15, 4.55), Vector2(0.85, 4.2)], ink)
			kit.flat([Vector2(0.55, 3.95), Vector2(1.45, 4.95), Vector2(2.05, 3.75)], ink)
		_:
			var way: float = -1.0 if kind == &"left" else 1.0
			for i: int in 3:
				var x: float = (i - 1) * 1.4 - 0.45
				kit.flat([Vector2(way * x, 5.4), Vector2(way * (x + 0.6), 5.4), Vector2(way * (x + 1.25), 4.2), Vector2(way * (x + 0.65), 4.2)], ink)
				kit.flat([Vector2(way * x, 3.0), Vector2(way * (x + 0.6), 3.0), Vector2(way * (x + 1.25), 4.2), Vector2(way * (x + 0.65), 4.2)], ink)
	return kit.done()


## A box that faces the camera.
func slab(centre: Vector2, size: Vector2, back: float, front: float, colour: Color) -> void:
	var inside: Vector3 = Vector3(centre.x, centre.y, (back + front) * 0.5)
	var c: Array[Vector3] = []
	for z: float in [back, front]:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var at: Vector2 = centre + corner * size * 0.5
			c.append(Vector3(at.x, at.y, z))
	for q: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		face(c[q[0]], c[q[1]], c[q[2]], inside, colour)
		face(c[q[0]], c[q[2]], c[q[3]], inside, colour)


## A painted shape on the front of a board, as a fan around its first point.
func flat(points: Array[Vector2], colour: Color) -> void:
	for i: int in range(1, points.size() - 1):
		var z: float = 0.19
		face(Vector3(points[0].x, points[0].y, z), Vector3(points[i].x, points[i].y, z), Vector3(points[i + 1].x, points[i + 1].y, z), Vector3(0, 4, -5), colour)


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
