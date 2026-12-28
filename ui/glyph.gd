class_name Glyph
extends Control
## Small line icons, drawn so that they are sharp at any size. Each is a list of lines on a 24 by 24 field.

const LINES: Dictionary[StringName, Array] = {
	&"close": [[6, 6, 18, 18], [18, 6, 6, 18]],
	&"pause": [[8.5, 5, 8.5, 19], [15.5, 5, 15.5, 19]],
	&"chevrons": [[1.5, 5, 7.5, 12, 1.5, 19], [8.5, 5, 14.5, 12, 8.5, 19], [15.5, 5, 21.5, 12, 15.5, 19]],
	&"sled": [[3, 9, 16, 9], [6, 9, 6, 15.5], [13, 9, 13, 15.5], [2, 15.5, 17, 15.5, 20, 14.5, 21.5, 11.5]],
	&"flag": [[6, 21.5, 6, 3, 18, 7.5, 6, 12]],
	&"check": [[4, 12.5, 9.5, 18, 20, 6.5]],
	&"shield": [[12, 2.5, 20, 5.5, 20, 11.5, 17.5, 17, 12, 21.5, 6.5, 17, 4, 11.5, 4, 5.5, 12, 2.5]],
	&"magnet": [[5, 4, 5, 12, 6.3, 16, 9, 18.6, 12, 19.3, 15, 18.6, 17.7, 16, 19, 12, 19, 4, 14.5, 4, 14.5, 12, 12, 14.6, 9.5, 12, 9.5, 4, 5, 4], [5, 8, 9.5, 8], [14.5, 8, 19, 8]],
	&"gift": [[3.5, 9, 20.5, 9, 20.5, 13, 3.5, 13, 3.5, 9], [5, 13, 5, 21, 19, 21, 19, 13], [12, 9, 12, 21], [12, 9, 8.5, 8.6, 7, 6.5, 7.6, 4.2, 9.8, 3.8, 11.4, 5.8, 12, 9, 12.6, 5.8, 14.2, 3.8, 16.4, 4.2, 17, 6.5, 15.5, 8.6, 12, 9]],
	&"home": [[3, 11.5, 12, 3.5, 21, 11.5], [5.5, 10, 5.5, 20.5, 18.5, 20.5, 18.5, 10], [10, 20.5, 10, 14.5, 14, 14.5, 14, 20.5]],
	&"ghost": [[5, 20.5, 5, 11, 6.5, 6.5, 9.2, 4, 12, 3.3, 14.8, 4, 17.5, 6.5, 19, 11, 19, 20.5, 16.6, 18, 14.3, 20.5, 12, 18, 9.7, 20.5, 7.4, 18, 5, 20.5], [9.5, 10, 9.5, 11.5], [14.5, 10, 14.5, 11.5]],
	&"mountain": [[2, 20, 9, 6, 13, 14, 15.5, 10, 22, 20, 2, 20], [6.8, 10.4, 9, 12, 11, 10]],
}

var _name: StringName
var _colour: Color


func _init(title: StringName, size_: float, colour: Color = UiKit.INK) -> void:
	_name = title
	_colour = colour
	custom_minimum_size = Vector2.ONE * UiKit.px(size_)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_as(title: StringName) -> void:
	_name = title
	queue_redraw()


func _draw() -> void:
	var unit: float = minf(size.x, size.y) / 24.0
	var from: Vector2 = (size - Vector2.ONE * 24.0 * unit) * 0.5
	var thick: float = unit * (3.4 if _name == &"chevrons" else 2.3)
	if _name == &"gear":
		draw_arc(from + Vector2(12, 12) * unit, 5.0 * unit, 0.0, TAU, 32, _colour, thick, true)
		for i: int in 8:
			var way: Vector2 = Vector2.from_angle(TAU * i / 8.0)
			_line([from + (Vector2(12, 12) + way * 7.4) * unit, from + (Vector2(12, 12) + way * 9.8) * unit], thick)
		return
	for flat: Array in LINES[_name]:
		var points: PackedVector2Array = []
		for i: int in range(0, flat.size(), 2):
			points.append(from + Vector2(flat[i], flat[i + 1]) * unit)
		_line(points, thick)


func _line(points: PackedVector2Array, thick: float) -> void:
	draw_polyline(points, _colour, thick, true)
	for point: Vector2 in points:
		draw_circle(point, thick * 0.5, _colour, true, -1.0, true)
