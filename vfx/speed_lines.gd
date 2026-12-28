class_name SpeedLines
extends Control
## Soft streaks that rush outwards from the vanishing point. A few triangles, so it is cheap to draw.

const COUNT: int = 30

## 0 none to 1 full speed.
var amount: float = 0.0

var _angle: PackedFloat32Array = []
var _age: PackedFloat32Array = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	for i: int in COUNT:
		_angle.append(_rng.randf() * TAU)
		_age.append(_rng.randf())


func _process(delta: float) -> void:
	for i: int in COUNT:
		_age[i] += delta * (1.5 + 1.8 * amount) * (0.8 + 0.4 * float(i % 5) / 4.0)
		if _age[i] >= 1.0:
			_age[i] = 0.0
			_angle[i] = _rng.randf() * TAU
	queue_redraw()


func _draw() -> void:
	var centre: Vector2 = size * Vector2(0.5, 0.40)
	var reach: float = size.length() * 0.62
	var shown: int = roundi(COUNT * clampf(amount * 1.3, 0.0, 1.0))
	if shown == 0 or amount < 0.01:
		return
	# All in one go: a draw call for every line costs phones more than the lines themselves.
	var corners: PackedVector2Array = []
	var colours: PackedColorArray = []
	var faces: PackedInt32Array = []
	for i: int in shown:
		var way: Vector2 = Vector2.from_angle(_angle[i])
		var from: float = reach * lerpf(0.30, 0.85, _age[i])
		var length: float = reach * lerpf(0.10, 0.42, _age[i])
		var side: Vector2 = way.orthogonal() * size.length() * 0.0016 * (0.6 + _age[i])
		var tip: Vector2 = centre + way * from
		var end: Vector2 = centre + way * (from + length)
		var glow: Color = Color(1, 1, 1, sin(_age[i] * PI) * amount * 0.6)
		corners.append_array([tip, end + side, end - side])
		colours.append_array([Color(1, 1, 1, 0), glow, glow])
		faces.append_array([i * 3, i * 3 + 1, i * 3 + 2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), faces, corners, colours)
