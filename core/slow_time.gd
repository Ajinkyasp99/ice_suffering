class_name SlowTime
extends RefCounted
## Short slow-motion moments. Eases in and out, and leaves a pause between two moments.

const REST: float = 3.2

var scale: float = 1.0

var _wanted: float = 1.0
var _left: float = 0.0
var _rest: float = 0.0


## Strong moments, such as a ramp, are allowed during the rest.
func ask(speed: float, seconds: float, strong: bool = false) -> bool:
	if _rest > 0.0 and not strong:
		return false
	_wanted = speed
	_left = seconds
	_rest = seconds + REST
	return true


## Takes real seconds, not slowed ones. Returns the new time scale.
func step(real_delta: float) -> float:
	_left -= real_delta
	_rest = maxf(0.0, _rest - real_delta)
	var goal: float = _wanted if _left > 0.0 else 1.0
	scale = move_toward(scale, goal, real_delta * (4.5 if goal < scale else 1.8))
	return scale
