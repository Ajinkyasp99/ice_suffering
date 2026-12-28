class_name Flips
extends RefCounted
## Back flips and front flips. The player starts them in the air. A big jump does one by itself,
## for show only, if the player does nothing. Pure rules with no nodes.

signal started(direction: int)
## A flip of the player's own was finished. "chain" counts flips in the same jump.
signal scored(direction: int, chain: int)

## Seconds in the air before a big jump flips by itself.
const SHOW_AFTER: float = 0.45
const SHOW_NEEDS: float = 0.95
## How quickly the rest of a turn eases out after landing early, per second.
const EASE_OUT: float = 14.0

## 1 is a back flip, -1 a front flip, 0 none.
var direction: int = 0
## 0 to 1 through the current flip.
var part: float = 0.0
## Finished flips of the player's own in this run.
var count: int = 0
## Big jumps flip by themselves. Off for players who want less motion.
var show: bool = true

var _tuning: Tuning
var _seconds: float = 1.0
var _last_part: float = 0.0
var _own: bool = false
var _chain: int = 0
var _tried: bool = false
var _show_turn: int = 1
## Turn that is still drawn after the flip itself is over, now and one step earlier.
var _rest: float = 0.0
var _last_rest: float = 0.0


func _init(tuning: Tuning) -> void:
	_tuning = tuning


## Returns false when there is no time for a flip. While one is running, a new one has to wait.
func start(way: int, rider: SlopeRider) -> bool:
	return _begin(way, rider, true)


func step(delta: float, rider: SlopeRider) -> void:
	_last_part = part
	_last_rest = _rest
	_rest = _rest * exp(-EASE_OUT * delta) if absf(_rest) > 0.004 else 0.0
	if direction != 0:
		part += delta / _seconds
		# Landing a little early still counts.
		if part >= 1.0 or (rider.grounded and part > 0.75):
			_finish()
		elif rider.grounded:
			_ease_out()
			direction = 0
	if rider.grounded or rider.jet_left > 0.0:
		if _chain > 0 and rider.grounded:
			rider.forward_speed = minf(rider.forward_speed + _tuning.flip_boost * _chain, _tuning.speed_cap)
		_chain = 0
		_tried = false
	elif show and not _tried and direction == 0 and rider.air_seconds > SHOW_AFTER:
		_tried = true
		if rider.air_time_left() > SHOW_NEEDS and _begin(_show_turn, rider, false):
			_show_turn = -_show_turn


## Turn in radians for drawing, between the last two steps.
func view_turn(step_part: float) -> float:
	if direction == 0:
		return lerpf(_last_rest, _rest, step_part)
	return _turn(lerpf(_last_part, minf(part, 1.0), step_part))


func _turn(at: float) -> float:
	return direction * TAU * smoothstep(0.0, 1.0, at)


## A flip that ends in the snow does not snap upright. It goes on from here, the shorter way round.
func _ease_out() -> void:
	_rest = wrapf(_turn(minf(part, 1.0)), -PI, PI)
	_last_rest = _rest - (_turn(minf(part, 1.0)) - _turn(_last_part))


func _begin(way: int, rider: SlopeRider, own: bool) -> bool:
	if direction != 0 or rider.grounded or rider.finished or rider.jet_left > 0.0:
		return false
	var room: float = rider.air_time_left()
	if room < _tuning.flip_seconds_min:
		return false
	_seconds = clampf(room * 0.92, _tuning.flip_seconds_min, _tuning.flip_seconds)
	direction = way
	part = 0.0
	_last_part = 0.0
	_rest = 0.0
	_last_rest = 0.0
	_own = own
	_tried = true
	started.emit(way)
	return true


func _finish() -> void:
	var way: int = direction
	_ease_out()
	direction = 0
	part = 0.0
	if _own:
		_chain += 1
		count += 1
		scored.emit(way, _chain)
