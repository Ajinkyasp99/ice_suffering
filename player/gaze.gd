class_name Gaze
extends RefCounted
## What the rider does under the northern lights: puts the goggles on in the dark, stops short, pushes them up, looks
## at the whole sky with an open mouth, and rides on. Only for show. No nodes. Works like Fright.

const PUT_ON: float = 0.9
const SLIDE_SECONDS: float = 0.18

## All of these go from 0 to 1.
var worn: float = 0.0
var grab: float = 0.0
## The head goes back.
var up: float = 0.0
## Wide eyes and an open mouth.
var awe: float = 0.0
## The arms open.
var arms: float = 0.0
var pair: float = 0.0
## -1 to 1, the head follows the lights.
var side: float = 0.0

var _near: float = 0.0


func step(delta: float, wonder: Wonder) -> void:
	grab = 0.0
	up = 0.0
	awe = 0.0
	arms = 0.0
	side = 0.0
	var wants: float = 0.0
	if wonder.is_on():
		var p: float = wonder.part()
		_near = 0.0
		pair = 1.0
		up = Fright._pulse(p, 0.02, 0.16, 0.84, 0.97)
		grab = Fright._pulse(p, 0.10, 0.18, 0.28, 0.37)
		wants = float(p < 0.23)
		awe = Fright._pulse(p, 0.25, 0.33, 0.84, 0.95)
		arms = Fright._pulse(p, 0.42, 0.54, 0.80, 0.93)
		side = sin((p - 0.30) * 9.0) * Fright._pulse(p, 0.32, 0.45, 0.78, 0.88)
	elif wonder.is_near():
		_near += delta
		pair = maxf(pair, smoothstep(0.0, 0.3, _near))
		grab = Fright._pulse(_near, 0.1, 0.35, PUT_ON, PUT_ON + 0.3)
		wants = float(_near > 0.5)
	else:
		_near = 0.0
		if worn <= 0.0:
			pair = move_toward(pair, 0.0, delta / 0.4)
	worn = move_toward(worn, wants, delta / SLIDE_SECONDS)
