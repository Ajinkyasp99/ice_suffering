class_name CoinIcon
extends Control
## The six-sided gold piece, drawn so that it is sharp at any size.


func _init(size_: int = 40) -> void:
	custom_minimum_size = Vector2.ONE * size_
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5
	draw_colored_polygon(_hexagon(centre, radius), Color(0.86, 0.52, 0.10))
	draw_colored_polygon(_hexagon(centre, radius * 0.88), Color(1.0, 0.82, 0.30))
	draw_colored_polygon(_hexagon(centre, radius * 0.66), Color(0.98, 0.70, 0.16))
	for i: int in 3:
		var arm: Vector2 = Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * radius * 0.46
		draw_line(centre - arm, centre + arm, Color(1.0, 0.96, 0.78), radius * 0.15, true)


func _hexagon(centre: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in 6:
		points.append(centre + Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * radius)
	return points
