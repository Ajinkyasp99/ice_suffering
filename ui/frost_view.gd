class_name FrostView
extends Control
## Powder that hit the screen after a very long jump: frost around the edges and a few drops, which melt away.
## Drawn once when it comes, then only faded, so it costs little.

const SECONDS: float = 2.6
const FULL: float = 0.7
## It starts this far above the screen, so that sliding down never shows an edge.
const ABOVE: float = 28.0

var _edge: GradientTexture2D
var _blob: GradientTexture2D
var _age: float = SECONDS
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_top = -UiKit.px(ABOVE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge = _round([0.0, 0.55, 1.0], [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(0.93, 0.97, 1.0, 0.95)], Vector2(1.12, 0.5))
	_blob = _round([0.0, 1.0], [Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.0)], Vector2(1.0, 0.5))
	visible = false
	set_process(false)


func splash() -> void:
	_age = 0.0
	modulate.a = 0.0
	visible = true
	set_process(true)
	queue_redraw()


## Gone at once, when the ride is over.
func clear() -> void:
	_age = SECONDS
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	if _age >= SECONDS:
		visible = false
		set_process(false)
		return
	modulate.a = minf(_age / 0.12, 1.0) * (1.0 - smoothstep(FULL, SECONDS, _age))
	# It slides down a little as it melts.
	position.y = UiKit.px(_age * 8.0 - ABOVE)


func _draw() -> void:
	draw_texture_rect(_edge, Rect2(Vector2.ZERO, size), false)
	for i: int in 90:
		var spot: Vector2 = _rim()
		var radius: float = UiKit.px(_rng.randf_range(4.0, 20.0))
		draw_texture_rect(_blob, Rect2(spot - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)
	for i: int in 16:
		_crystal(_rim(), UiKit.px(_rng.randf_range(9.0, 24.0)), _rng.randf() * TAU)
	# A few drops nearer the middle.
	for i: int in 12:
		var spot: Vector2 = Vector2(_rng.randf_range(0.08, 0.92), _rng.randf_range(0.14, 0.72)) * size
		var radius: float = UiKit.px(_rng.randf_range(3.0, 8.0))
		draw_circle(spot, radius, Color(1, 1, 1, 0.75), true, -1.0, true)
		draw_circle(spot + Vector2(0.2, 0.25) * radius, radius * 0.55, Color(0.59, 0.75, 0.88, 0.55), true, -1.0, true)


## A place away from the middle, so that the way ahead stays clear.
func _rim() -> Vector2:
	var spot: Vector2 = Vector2(0.5, 0.5)
	while spot.distance_to(Vector2(0.5, 0.5)) < 0.38:
		spot = Vector2(_rng.randf(), _rng.randf())
	return spot * size


## Six arms, each with two little branches.
func _crystal(middle: Vector2, long: float, turn: float) -> void:
	var lines: PackedVector2Array = []
	for arm: int in 6:
		var way: float = turn + arm * PI / 3.0
		var out: Vector2 = Vector2.from_angle(way)
		lines.append_array([middle, middle + out * long])
		for half: float in [-0.8, 0.8]:
			lines.append_array([middle + out * long * 0.55, middle + out * long * 0.55 + Vector2.from_angle(way + half) * long * 0.3])
	draw_multiline(lines, Color(1, 1, 1, 0.95), UiKit.px(1.2), true)


static func _round(offsets: Array, colours: Array, to: Vector2) -> GradientTexture2D:
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array(offsets)
	fade.colors = PackedColorArray(colours)
	var picture: GradientTexture2D = GradientTexture2D.new()
	picture.gradient = fade
	picture.width = 128
	picture.height = 128
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = to
	return picture
