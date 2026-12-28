extends SceneTree
## Bakes vfx/snow_noise.png: R soft drifts, G ice cracks, B fine sparkle. All tile seamlessly.


const SIZE: int = 512


func _initialize() -> void:
	var soft: FastNoiseLite = FastNoiseLite.new()
	soft.frequency = 0.012 * 256.0 / SIZE
	soft.fractal_octaves = 4
	var a: Image = soft.get_seamless_image(SIZE, SIZE)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var out: Image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y: int in SIZE:
		for x: int in SIZE:
			out.set_pixel(x, y, Color(a.get_pixel(x, y).r, minf(_crack(x, y, 5, 1), _crack(x, y, 11, 2) * 1.6 + 0.10), rng.randf()))
	out.save_png(ProjectSettings.globalize_path("res://vfx/snow_noise.png"))
	quit()


## Distance to the nearest cell border, from 0 on a crack to 1 far away.
func _crack(x: int, y: int, cells: int, salt: int) -> float:
	var at: Vector2 = Vector2(x, y) / SIZE * cells
	at += Vector2(sin(at.y * TAU * 2.0 / cells + salt), cos(at.x * TAU * 3.0 / cells)) * 0.22
	var home: Vector2i = Vector2i(at.floor())
	var points: Array[Vector2] = []
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var cell: Vector2i = home + Vector2i(dx, dy)
			var key: Vector3i = Vector3i(posmod(cell.x, cells), posmod(cell.y, cells), salt)
			var shift: Vector2 = Vector2(posmod(hash(key), 997), posmod(hash(key + Vector3i(0, 0, 50)), 997)) / 997.0
			points.append(Vector2(cell) + shift)
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(at) < b.distance_squared_to(at))
	var border: float = 1.0
	for i: int in range(1, 6):
		border = minf(border, (at - (points[0] + points[i]) * 0.5).dot((points[i] - points[0]).normalized()) * -1.0)
	return clampf(border * 2.2, 0.0, 1.0)
