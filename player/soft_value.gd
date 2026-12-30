class_name SoftValue
extends RefCounted
## A number that follows another one softly. It starts slowly and stops slowly, without swinging past, at any frame rate.

var value: float
var speed: float = 0.0


func _init(start: float = 0.0) -> void:
	value = start


## A higher rate follows faster: most of the way is done after about 4 / rate seconds.
func follow(target: float, rate: float, delta: float) -> float:
	var off: float = value - target
	var push: float = (speed + rate * off) * delta
	var kept: float = exp(-rate * delta)
	speed = (speed - rate * push) * kept
	value = target + (off + push) * kept
	return value
