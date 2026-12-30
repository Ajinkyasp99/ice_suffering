class_name Fright
extends RefCounted
## What the rider does because of an avalanche: hears it, looks back, gets scared, puts the goggles on, runs, and
## pushes the goggles up again when it is over. Only for show, the rules do not use it. No nodes.

## Seconds between two looks back while running, and how long one takes.
const GLANCE_EVERY: float = 7.0
const GLANCE_SECONDS: float = 1.1
## Seconds after the escape when the hand goes up to the goggles.
const TAKE_OFF: float = 1.0
const SLIDE_SECONDS: float = 0.16

## All of these go from 0 to 1.
var hear: float = 0.0
## Looking back over the right shoulder.
var look: float = 0.0
var fear: float = 0.0
## Hands up.
var panic: float = 0.0
## One hand is at the goggles.
var grab: float = 0.0
## 0 on the forehead, 1 over the eyes.
var worn: float = 0.0
## The light that runs over the glass.
var glint: float = 0.0
## Characters without goggles on the forehead have a pair only while this is above 0.
var pair: float = 0.0

var _running: float = 0.0
var _after: float = 100.0


func step(delta: float, wall: Avalanche) -> void:
	hear = 0.0
	look = 0.0
	panic = 0.0
	grab = 0.0
	var wants: float = 0.0
	if wall.is_fright():
		var p: float = wall.fright_part()
		_running = 0.0
		_after = 0.0
		hear = _pulse(p, 0.0, 0.08, 0.26, 0.36)
		look = _pulse(p, 0.14, 0.28, 0.88, 1.0)
		fear = smoothstep(0.40, 0.50, p) * (1.0 - 0.4 * smoothstep(0.80, 1.0, p))
		panic = _pulse(p, 0.42, 0.49, 0.60, 0.67)
		grab = _pulse(p, 0.61, 0.69, 0.82, 0.91)
		wants = float(p > 0.72)
		pair = maxf(pair, smoothstep(0.59, 0.68, p))
	elif wall.is_on():
		_running += delta
		_after = 0.0
		wants = 1.0
		pair = 1.0
		var at: float = fmod(_running, GLANCE_EVERY)
		look = _pulse(at, GLANCE_EVERY - GLANCE_SECONDS, GLANCE_EVERY - GLANCE_SECONDS + 0.3, GLANCE_EVERY - 0.35, GLANCE_EVERY - 0.05)
		fear = move_toward(fear, 0.45 + 0.45 * look, delta * 3.0)
	else:
		_after += delta
		fear = move_toward(fear, 0.0, delta * 0.9)
		wants = float(worn > 0.0 and _after < TAKE_OFF + 0.25)
		grab = _pulse(_after, TAKE_OFF, TAKE_OFF + 0.2, TAKE_OFF + 0.45, TAKE_OFF + 0.7)
		if worn <= 0.0:
			pair = move_toward(pair, 0.0, delta / 0.25)
	worn = move_toward(worn, wants, delta / SLIDE_SECONDS)
	glint = move_toward(glint, 1.0, delta / 0.45) if worn >= 1.0 else 0.0


## 0, up to 1 between a and b, and back to 0 between c and d.
static func _pulse(at: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, at) * (1.0 - smoothstep(c, d, at))
