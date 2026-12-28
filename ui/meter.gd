class_name Meter
extends Control
## A rounded bar that fills from the left. With steps it shows separate pieces, as for upgrade levels.

var value: float = 0.0:
	set(wanted):
		var kept: float = clampf(wanted, 0.0, 1.0)
		if absf(kept - value) > 0.001 or (kept != value and (kept == 0.0 or kept == 1.0)):
			value = kept
			queue_redraw()
var colour: Color:
	set(wanted):
		if wanted != colour:
			colour = wanted
			_front.bg_color = wanted
			queue_redraw()

var _back: StyleBoxFlat
var _front: StyleBoxFlat
var _steps: int
var _edge: float


func _init(height: float, colour_: Color = UiKit.BLUE, track: Color = UiKit.TRACK, steps: int = 1, edge: float = 0.0) -> void:
	_back = UiKit.box(track, height)
	_front = UiKit.box(colour_, height)
	colour = colour_
	_steps = steps
	_edge = UiKit.px(edge)
	custom_minimum_size.y = UiKit.px(height)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if _steps > 1:
		var gap: float = UiKit.px(3)
		var width: float = (size.x - gap * (_steps - 1)) / _steps
		for i: int in _steps:
			draw_style_box(_front if i < roundi(value * _steps) else _back, Rect2(i * (width + gap), 0.0, width, size.y))
		return
	draw_style_box(_back, Rect2(Vector2.ZERO, size))
	var inner: Vector2 = size - Vector2.ONE * _edge * 2.0
	if value > 0.0:
		draw_style_box(_front, Rect2(Vector2.ONE * _edge, Vector2(maxf(inner.y, inner.x * value), inner.y)))
