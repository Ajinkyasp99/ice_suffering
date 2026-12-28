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
## A flick has to go this much further up or down than sideways. A thumb that steers moves in a curve.
const FLICK_STRAIGHT: float = 1.4
## The middle of a pull down follows the finger this slowly, in seconds, so that only a quick pull counts.
const DRIFT_SECONDS: float = 0.35
## Finger movement around the middle that is ignored, as a share of the full reach.
const STILL: float = 0.04
## Above 1, small finger movements make small corrections while a full turn stays as strong.
const CURVE: float = 1.4
## Seconds that take the trembling out of a finger. Too short to notice as a delay.
const CALM_SECONDS: float = 0.03

@export var tuning: Tuning

var steer: float = 0.0
var diving: bool = false

var _finger: int = -1
var _centre: Vector2
var _finger_y: float = 0.0
var _touch_steer: float = 0.0
var _touch_dive: bool = false
var _flick_from: float = 0.0
var _flick_seconds: float = 0.0
var _flick_used: bool = false
var _flick_from_x: float = 0.0
var _reach: float = 160.0
var _keys: float = 0.0
var _calm: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.ready()


func _physics_process(delta: float) -> void:
	var left: bool = Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
	var right: bool = Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
	var down: bool = Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
	# Keys ramp up quickly instead of snapping, so that a tap is a small correction.
	_keys = move_toward(_keys, float(right) - float(left), delta / 0.09 * Settings.turn)
	var wanted: float = shape(_touch_steer) if _finger != -1 else _keys
	_calm = lerpf(_calm, wanted, 1.0 - exp(-delta / CALM_SECONDS))
	if absf(wanted - _calm) < 0.01:
		_calm = wanted
	steer = _calm
	diving = down or _touch_dive


func _process(delta: float) -> void:
	_flick_seconds += delta
	if _finger != -1 and not _touch_dive:
		_centre.y = lerpf(_centre.y, _finger_y, 1.0 - exp(-delta / DRIFT_SECONDS))


## Turns finger travel, -1 to 1, into steering.
static func shape(travel: float) -> float:
	return signf(travel) * pow(clampf((absf(travel) - STILL) / (1.0 - STILL), 0.0, 1.0), CURVE)


func is_held() -> bool:
	return _finger != -1


## Where the finger means straight ahead, in interface pixels.
func centre() -> Vector2:
	return _centre


## Finger travel from there, -1 to 1.
func throw() -> float:
	return _touch_steer


## Travel for a full turn, in interface pixels.
func reach() -> float:
	return _reach


func _unhandled_input(event: InputEvent) -> void:
	var width: float = get_viewport().get_visible_rect().size.x
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_reach = tuning.steer_reach / Settings.turn * minf(width, get_viewport().get_visible_rect().size.y)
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
	_finger_y = position.y
	_touch_steer = 0.0
	_start_flick(position)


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
	_reach = tuning.steer_reach / Settings.turn * screen_width
	_finger_y = position.y
	# Move the centre along, so that turning back always reacts at once.
	_centre.x = clampf(_centre.x, position.x - _reach, position.x + _reach)
	_touch_steer = (position.x - _centre.x) / _reach
	var low: bool = position.y - _centre.y > FLICK_REACH * 1.2 * screen_width
	if low and not _touch_dive:
		dive_pressed.emit()
	_touch_dive = low
	if position.y > _flick_from or _flick_seconds > FLICK_SECONDS:
		_start_flick(position)
	elif not _flick_used and _flick_from - position.y > maxf(FLICK_REACH * screen_width, absf(position.x - _flick_from_x) * FLICK_STRAIGHT):
		_flick_used = true
		hop_pressed.emit()


func _start_flick(from: Vector2) -> void:
	_flick_from = from.y
	_flick_from_x = from.x
	_flick_seconds = 0.0
	_flick_used = false
