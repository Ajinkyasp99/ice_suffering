class_name RiderMoments
extends RefCounted
## Small things the rider does by itself: a hand on the ice in a sharp turn, cold breath, frost after a very long
## jump, and shaking snow off the fur after a very hard landing. Only for show, the rules do not use it. No nodes.

## Share of the full side speed: a turn this sharp puts the hand down, and it stays down until the turn is this soft.
const DRAG_FROM: float = 0.62
const DRAG_UNTIL: float = 0.45
const DRAG_EASE: float = 9.0
## Seconds between two breaths, and just after pushing.
const BREATH: float = 1.3
const BREATH_AFTER_PUSH: float = 0.45
const PUSH_REMEMBERED: float = 2.0
## A jump this long frosts the screen, and a landing this hard covers the fur in snow. Both rest afterwards.
const BIG_AIR: float = 2.2
const ROUGH_IMPACT: float = 23.0
const REST: float = 30.0
## The shake starts this long after the landing and takes this long.
const SHAKE_AT: float = 1.0
const SHAKE_SECONDS: float = 0.9
## The snow comes off in this many lots, one after the other.
const SNOW_LOTS: int = 5
const LOT_EVERY: float = 0.14

## 0 to 1, how far the hand is down, and on which side: -1 left, 1 right.
var drag: float = 0.0
var side: float = 1.0

var _dragging: bool = false
var _breath_left: float = BREATH
var _since_push: float = 99.0
var _since_rough: float = 99.0
var _frost_rest: float = 0.0
var _shake_rest: float = 0.0


## "turn" is the side speed as a share of the full one. "free" is false in the air and whenever the hands are busy.
## Returns true when it is time for a breath.
func step(delta: float, turn: float, free: bool, pushing: bool) -> bool:
	if _dragging:
		_dragging = free and turn * side >= DRAG_UNTIL
	elif free and absf(turn) > DRAG_FROM and (drag < 0.05 or signf(turn) == side):
		# The other hand waits until this one is up again.
		side = signf(turn)
		_dragging = true
	drag = lerpf(drag, 1.0 if _dragging else 0.0, 1.0 - exp(-DRAG_EASE * delta))
	_since_rough += delta
	_frost_rest -= delta
	_shake_rest -= delta
	_since_push = 0.0 if pushing else _since_push + delta
	_breath_left -= delta
	var gap: float = BREATH_AFTER_PUSH if _since_push < PUSH_REMEMBERED else BREATH
	_breath_left = minf(_breath_left, gap)
	if _breath_left > 0.0:
		return false
	_breath_left = gap
	return true


## Call on every landing. Returns true when the screen should frost over.
func land(impact: float, air_seconds: float) -> bool:
	if impact >= ROUGH_IMPACT and _shake_rest <= 0.0:
		_since_rough = 0.0
		_shake_rest = REST
	if air_seconds < BIG_AIR or _frost_rest > 0.0:
		return false
	_frost_rest = REST
	return true


## 0 to 1 and back again while the rider shakes.
func shake() -> float:
	var part: float = (_since_rough - SHAKE_AT) / SHAKE_SECONDS
	return sin(PI * part) if part > 0.0 and part < 1.0 else 0.0


## Whether this lot of snow still sticks to the fur.
func snow_on(lot: int) -> bool:
	return _since_rough < SHAKE_AT + 0.25 + lot * LOT_EVERY
