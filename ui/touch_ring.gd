class_name TouchRing
extends Control
## A faint ring under the finger. It shows where straight ahead is and how far the turn goes.

@export var input: SteerInput

var _shown: float = 0.0
var _centre: Vector2
var _knob: Vector2


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	var held: bool = input.is_held() and Settings.ring and is_visible_in_tree()
	if not held and _shown <= 0.0:
		return
	_shown = move_toward(_shown, 1.0 if held else 0.0, delta / 0.15)
	if held:
		_centre = input.centre()
		_knob = _centre + Vector2(input.throw() * input.reach(), 0.0)
	queue_redraw()


func _draw() -> void:
	if _shown <= 0.0:
		return
	var from_corner: Vector2 = get_global_rect().position
	var size_: float = input.reach()
	draw_arc(_centre - from_corner, size_, 0.0, TAU, 48, Color(1, 1, 1, 0.30 * _shown), size_ * 0.05, true)
	draw_circle(_knob - from_corner, size_ * 0.26, Color(1, 1, 1, 0.42 * _shown))
