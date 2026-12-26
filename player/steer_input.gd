class_name SteerInput
extends Node
## Drag anywhere to steer. The touch point is the centre, and it follows a finger that goes too far.
## Flick up to hop, or for a back flip in the air. Pull down in the air for a front flip and a faster landing.
## Keyboard: arrows or WASD to steer, Space or Up to hop and back flip, Down to front flip and dive.

signal hop_pressed
signal dive_pressed
signal pause_pressed

## Flick up this far, as a fraction of screen width, within FLICK_SECONDS to hop.
const FLICK_REACH: float = 0.12
const FLICK_SECONDS: float = 0.2

@export var tuning: Tuning

var steer: float = 0.0
var diving: bool = false

var _finger: int = -1
var _centre: Vector2
var _touch_steer: float = 0.0
var _touch_dive: bool = false
var _flick_from: float = 0.0
var _flick_seconds: float = 0.0
var _flick_used: bool = false
var _keys: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _physics_process(delta: float) -> void:
	var left: bool = Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
	var right: bool = Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
	var down: bool = Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
	# Keys ramp up quickly instead of snapping, so that a tap is a small correction.
	_keys = move_toward(_keys, float(right) - float(left), delta / 0.09)
	steer = _touch_steer if _finger != -1 else _keys
	diving = down or _touch_dive


func _process(delta: float) -> void:
	_flick_seconds += delta


func _unhandled_input(event: InputEvent) -> void:
	var width: float = get_viewport().get_visible_rect().size.x
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			press(touch.index, touch.position)
		else:
			release(touch.index)
	elif event is InputEventScreenDrag:
		var moved: InputEventScreenDrag = event
		drag(moved.index, moved.position, minf(width, get_viewport().get_visible_rect().size.y))
	elif event is InputEventKey:
		var key: InputEventKey = event
		if not key.pressed or key.echo:
			return
		match key.physical_keycode:
			KEY_SPACE, KEY_UP, KEY_W:
				hop_pressed.emit()
			KEY_DOWN, KEY_S:
				dive_pressed.emit()
			KEY_ESCAPE, KEY_P:
				pause_pressed.emit()


func press(finger: int, position: Vector2) -> void:
	if _finger != -1:
		return
	_finger = finger
	_centre = position
	_touch_steer = 0.0
	_start_flick(position.y)


func release(finger: int) -> void:
	if finger != _finger:
		return
	_finger = -1
	_touch_steer = 0.0
	_touch_dive = false
	_keys = 0.0


func drag(finger: int, position: Vector2, screen_width: float) -> void:
	if finger != _finger:
		return
	var reach: float = tuning.steer_reach * screen_width
	# Move the centre along, so that turning back always reacts at once.
	_centre.x = clampf(_centre.x, position.x - reach, position.x + reach)
	_touch_steer = (position.x - _centre.x) / reach
	var low: bool = position.y - _centre.y > FLICK_REACH * 1.2 * screen_width
	if low and not _touch_dive:
		dive_pressed.emit()
	_touch_dive = low
	if position.y > _flick_from or _flick_seconds > FLICK_SECONDS:
		_start_flick(position.y)
	elif not _flick_used and _flick_from - position.y > FLICK_REACH * screen_width:
		_flick_used = true
		hop_pressed.emit()


func _start_flick(from_y: float) -> void:
	_flick_from = from_y
	_flick_seconds = 0.0
	_flick_used = false
