class_name CoinIcon
extends Control
## The gold coin with the pine tree, like the ones on the slope, drawn so that it is sharp at any size.

static var _tree: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-0.09, 0.40), Vector2(0.09, 0.40), Vector2(0.09, 0.64), Vector2(-0.09, 0.64)]),
	PackedVector2Array([Vector2(-0.50, 0.42), Vector2(0.50, 0.42), Vector2(0.0, -0.10)]),
	PackedVector2Array([Vector2(-0.40, 0.11), Vector2(0.40, 0.11), Vector2(0.0, -0.36)]),
	PackedVector2Array([Vector2(-0.29, -0.18), Vector2(0.29, -0.18), Vector2(0.0, -0.63)]),
]


func _init(size_: int = 40) -> void:
	custom_minimum_size = Vector2.ONE * size_
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5
	var edge: PackedVector2Array = []
	for i: int in 24:
		edge.append(centre + Vector2.from_angle(TAU * i / 24.0) * radius * (1.0 if i % 2 == 0 else 0.90))
	draw_colored_polygon(edge, Color(1.0, 0.76, 0.18))
	draw_circle(centre, radius * 0.75, Color(0.80, 0.47, 0.06), true, -1.0, true)
	for part: PackedVector2Array in _tree:
		draw_colored_polygon(Transform2D(0.0, Vector2.ONE * radius, 0.0, centre) * part, Color(1.0, 0.92, 0.58))
