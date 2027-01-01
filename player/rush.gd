class_name Rush
extends RefCounted
## Flips, close calls and airtime fill a meter. A full one gives a few seconds of more speed and double coins.
## Pure rules with no nodes.

signal started
signal ended

const SECONDS: float = 8.0
const FLIP: float = 0.25
const CLOSE_CALL: float = 0.14
const AIR_SECOND: float = 0.02
## Extra cruising speed in m/s, and how quickly it comes and goes.
const SPEED: float = 4.5
const SPEED_EASE: float = 4.0

## 0 to 1.
var fill: float = 0.0
## Seconds of rush left. It is on while this is above 0.
var left: float = 0.0
## Rushes started in this run.
var count: int = 0


func is_on() -> bool:
	return left > 0.0


func add(amount: float) -> void:
	if is_on():
		return
	fill = minf(1.0, fill + amount)
	if fill >= 1.0:
		fill = 0.0
		left = SECONDS
		count += 1
		started.emit()


func step(delta: float, rider: SlopeRider) -> void:
	if is_on():
		left -= delta
		if left <= 0.0:
			left = 0.0
			ended.emit()
	elif not rider.grounded and not rider.is_flying():
		add(AIR_SECOND * delta)
	rider.extra_speed = move_toward(rider.extra_speed, SPEED if is_on() else 0.0, SPEED_EASE * delta)
