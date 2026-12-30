extends SceneTree
## Bakes two pictures for the slope. Usage: godot --headless --path . --script res://tools/godot/bake_nature.gd
## vfx/puffs.png: four lumps of snow cloud. R and G are the way that the surface points, B is the soft shade, A the outline.
## vfx/branch.png: one spruce branch from above. R is how light the needles are, G where snow lies, A the outline.

const PUFF: int = 256
const BRANCH: int = 256

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	_rng.seed = 12
	_puffs().save_png(ProjectSettings.globalize_path("res://vfx/puffs.png"))
	_rng.seed = 5
	_branch().save_png(ProjectSettings.globalize_path("res://vfx/branch.png"))
	quit()


func _puffs() -> Image:
	var out: Image = Image.create_empty(PUFF * 2, PUFF * 2, false, Image.FORMAT_RGBA8)
	for k: int in 4:
		var high: PackedFloat32Array = _lump()
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.DOWN]:
			high = _blurred(high, way)
		for y: int in PUFF:
			for x: int in PUFF:
				var slope: Vector3 = Vector3(_at(high, x - 5, y) - _at(high, x + 5, y), _at(high, x, y - 5) - _at(high, x, y + 5), 20.0 / PUFF).normalized()
				var here: float = _at(high, x, y)
				var around: float = (_at(high, x - 9, y) + _at(high, x + 9, y) + _at(high, x, y - 9) + _at(high, x, y + 9)) / 4.0
				var far: float = Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * PUFF * 0.5) / PUFF * 2.0
				out.set_pixel(x + (k & 1) * PUFF, y + (k >> 1) * PUFF, Color(slope.x * 0.5 + 0.5, slope.y * 0.5 + 0.5, clampf(0.62 + (here - around) * 3.2, 0.0, 1.0), smoothstep(0.02, 0.50, here) * (1.0 - smoothstep(0.66, 0.97, far))))
	return out


## The height of many balls that melt into one lump.
func _lump() -> PackedFloat32Array:
	var sums: PackedFloat32Array = []
	sums.resize(PUFF * PUFF)
	for i: int in 31:
		var far: float = 0.0 if i == 0 else sqrt(_rng.randf()) * 0.60
		var middle: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * far
		var radius: float = 0.55 if i == 0 else lerpf(0.36, 0.17, far / 0.6) * _rng.randf_range(0.7, 1.3)
		var lift: float = 0.0 if i == 0 else sqrt(maxf(0.0, 0.36 - far * far)) * 0.8
		var low: Vector2i = Vector2i(((middle - Vector2.ONE * radius + Vector2.ONE) * PUFF * 0.5).floor()).clampi(0, PUFF - 1)
		var top: Vector2i = Vector2i(((middle + Vector2.ONE * radius + Vector2.ONE) * PUFF * 0.5).ceil()).clampi(0, PUFF - 1)
		for y: int in range(low.y, top.y + 1):
			for x: int in range(low.x, top.x + 1):
				var left: float = radius * radius - ((Vector2(x + 0.5, y + 0.5) * 2.0 / PUFF - Vector2.ONE) - middle).length_squared()
				if left > 0.0:
					sums[y * PUFF + x] += exp(8.0 * (lift + sqrt(left)))
	for i: int in sums.size():
		sums[i] = log(1.0 + sums[i]) / 8.0
	return sums


func _at(high: PackedFloat32Array, x: int, y: int) -> float:
	return high[clampi(y, 0, PUFF - 1) * PUFF + clampi(x, 0, PUFF - 1)]


func _blurred(high: PackedFloat32Array, way: Vector2i) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	out.resize(high.size())
	for y: int in PUFF:
		for x: int in PUFF:
			var sum: float = 0.0
			for i: int in range(-2, 3):
				sum += _at(high, x + way.x * i, y + way.y * i)
			out[y * PUFF + x] = sum / 5.0
	return out


func _branch() -> Image:
	var needles: Image = Image.create_empty(BRANCH, BRANCH, false, Image.FORMAT_RGBAF)
	needles.fill(Color(0.47, 0.0, 0.0, 0.0))
	for i: int in 13:
		var part: float = i / 13.0
		var long: float = 104.0 * pow(sin(PI * (0.20 + 0.80 * part)), 0.75) + 10.0
		for side: float in [-1.0, 1.0]:
			_twig(needles, Vector2(8.0 + part * 212.0, 128.0), side * _rng.randf_range(0.72, 0.98), long * _rng.randf_range(0.85, 1.05), 15.0)
	_twig(needles, Vector2(2.0, 128.0), 0.0, 246.0, 16.0)
	needles.convert(Image.FORMAT_RGBA8)
	return needles


func _twig(on: Image, from: Vector2, angle: float, long: float, thick: float) -> void:
	var way: Vector2 = Vector2.from_angle(angle)
	var steps: int = ceili(long / 2.2)
	for i: int in steps:
		var part: float = float(i) / steps
		for side: float in [-1.0, 1.0]:
			var tip: Vector2 = Vector2.from_angle(angle + side * _rng.randf_range(0.45, 0.95)) * thick * (1.0 - 0.55 * part)
			_stroke(on, from + way * long * part, from + way * long * part + tip, _rng.randf_range(0.55, 1.0), _rng.randf_range(0.27, 0.78), 0.0)
	var part: float = 0.02
	while part < 0.86:
		# Snow gathers in soft heaps along the middle.
		if _rng.randf() > 0.16:
			var spot: Vector2 = from + way * long * part + Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5))
			_stroke(on, spot, spot, thick * _rng.randf_range(0.36, 0.68) * (1.0 - 0.55 * part), -1.0, _rng.randf_range(0.6, 1.0))
		part += 0.055


## A line with round ends. A shade below 0 leaves the needles as they are.
func _stroke(on: Image, a: Vector2, b: Vector2, radius: float, shade: float, snow: float) -> void:
	var low: Vector2i = Vector2i((a.min(b) - Vector2.ONE * (radius + 1.0)).floor()).clampi(0, BRANCH - 1)
	var top: Vector2i = Vector2i((a.max(b) + Vector2.ONE * (radius + 1.0)).ceil()).clampi(0, BRANCH - 1)
	for y: int in range(low.y, top.y + 1):
		for x: int in range(low.x, top.x + 1):
			var at: Vector2 = Vector2(x + 0.5, y + 0.5)
			var cover: float = clampf(radius + 0.5 - at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)), 0.0, 1.0)
			if cover <= 0.0:
				continue
			var old: Color = on.get_pixel(x, y)
			if shade >= 0.0:
				old.r = lerpf(old.r, shade, cover)
			old.g = lerpf(old.g, 1.0, cover * snow)
			old.a = maxf(old.a, cover * maxf(snow, float(shade >= 0.0)))
			on.set_pixel(x, y, old)
