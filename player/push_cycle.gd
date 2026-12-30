class_name PushCycle
extends RefCounted
## When the rider pushes with the ice sticks, and how the pose changes through one push. The ride pushes by itself:
## hard and often at the start, then now and then. Only for show, the speed rules do not use it. No nodes.

## The spike stays behind the hand all the time, as real skiers do it, so the stick never swings over to the front.
## One moment of a push, seen from the middle of the body: the right hand and the spike of its stick (x out, y up,
## z back; the height of the spike is above the ice), and how far the body bends forward. The left side mirrors it.
class Pose:
	var at: float
	var hand: Vector3
	var tip: Vector3
	var bend: float

	func _init(at_: float, hand_: Vector3, tip_: Vector3, bend_: float) -> void:
		at = at_
		hand = hand_
		tip = tip_
		bend = bend_


## Seconds of the start, when the pushes are hard and close together.
const START_SECONDS: float = 7.0
const PUSH_SECONDS_START: float = 0.9
const PUSH_SECONDS: float = 1.15
## When the player asks for speed, the pushes are quick and follow each other at once.
const PUSH_SECONDS_HARD: float = 0.75
## Rest between two pushes, at the start and later. Skis glide further, so they push about half as often.
const REST_START: float = 0.02
const REST: float = 2.2
const SKI_REST_START: float = 1.1
const SKI_REST: float = 6.0
## How fast a push that is broken off fades, per second.
const FADE: float = 11.0
## The spikes are in the ice between these two parts of a push.
const PLANT_FROM: float = 0.36
const PLANT_TO: float = 0.72

## 0 to 1 through a push, or -1 while gliding.
var part: float = -1.0

var _rest: float = 0.3
## What is left of a push that was broken off. It fades out, so that the arms never jump.
var _left: Pose = Pose.new(0.0, Vector3.ZERO, Vector3.ZERO, 0.0)
## Glide, reach forward, plant, sweep back, glide.
static var _keys: Array[Pose] = [
	Pose.new(0.00, Vector3(0.66, 0.50, -0.26), Vector3(0.98, 0.20, 1.25), 0.0),
	Pose.new(0.26, Vector3(0.50, 0.92, -0.74), Vector3(1.00, 0.34, -0.10), -0.10),
	Pose.new(0.38, Vector3(0.52, 0.76, -0.76), Vector3(1.02, 0.02, -0.16), 0.10),
	Pose.new(0.70, Vector3(0.62, 0.36, -0.06), Vector3(1.05, 0.02, 1.60), 0.40),
	Pose.new(1.00, Vector3(0.66, 0.50, -0.26), Vector3(0.98, 0.20, 1.25), 0.0),
]
static var _slopes: Array[Pose] = _find_slopes()


## "free" is false in the air, while braking and so on. A push under way is then dropped.
## "hard" is true while the player pushes for more speed.
func step(delta: float, elapsed: float, skis: bool, free: bool, hard: bool = false) -> void:
	var kept: float = exp(-FADE * delta)
	_left.hand *= kept
	_left.tip *= kept
	_left.bend *= kept
	if not free:
		if part >= 0.0:
			var now: Pose = pose()
			_left = Pose.new(0.0, now.hand - _keys[0].hand, now.tip - _keys[0].tip, now.bend)
		part = -1.0
		_rest = 0.3
		return
	var starting: bool = elapsed < START_SECONDS
	if part < 0.0:
		_rest = 0.0 if hard else _rest - delta
		if _rest <= 0.0:
			part = 0.0
		return
	part += delta / (PUSH_SECONDS_HARD if hard else PUSH_SECONDS_START if starting else PUSH_SECONDS)
	if part >= 1.0:
		part = -1.0
		if starting:
			_rest = SKI_REST_START if skis else REST_START
		else:
			_rest = SKI_REST if skis else REST


func planted() -> bool:
	return part >= PLANT_FROM and part <= PLANT_TO


func pose() -> Pose:
	var at: float = maxf(part, 0.0)
	if at == 0.0:
		return Pose.new(0.0, _keys[0].hand + _left.hand, _keys[0].tip + _left.tip, _left.bend)
	var i: int = 0
	while i < _keys.size() - 2 and at > _keys[i + 1].at:
		i += 1
	var a: Pose = _keys[i]
	var b: Pose = _keys[i + 1]
	var long: float = b.at - a.at
	var t: float = (at - a.at) / long
	# A curve through the keys that keeps its speed from one key to the next, and never swings past a key.
	var t2: float = t * t
	var t3: float = t2 * t
	var to: float = 3.0 * t2 - 2.0 * t3
	var leave: float = (t3 - 2.0 * t2 + t) * long
	var arrive: float = (t3 - t2) * long
	var from: Pose = _slopes[i]
	var onto: Pose = _slopes[i + 1]
	return Pose.new(at,
		a.hand.lerp(b.hand, to) + from.hand * leave + onto.hand * arrive + _left.hand,
		a.tip.lerp(b.tip, to) + from.tip * leave + onto.tip * arrive + _left.tip,
		lerpf(a.bend, b.bend, to) + from.bend * leave + onto.bend * arrive + _left.bend)


## How fast everything moves at each key. At the first and the last one it stands still.
static func _find_slopes() -> Array[Pose]:
	var found: Array[Pose] = []
	for i: int in _keys.size():
		var slope: Pose = Pose.new(_keys[i].at, Vector3.ZERO, Vector3.ZERO, 0.0)
		if i > 0 and i < _keys.size() - 1:
			var a: Pose = _keys[i - 1]
			var b: Pose = _keys[i]
			var c: Pose = _keys[i + 1]
			for axis: int in 3:
				slope.hand[axis] = _slope((b.hand[axis] - a.hand[axis]) / (b.at - a.at), (c.hand[axis] - b.hand[axis]) / (c.at - b.at))
				slope.tip[axis] = _slope((b.tip[axis] - a.tip[axis]) / (b.at - a.at), (c.tip[axis] - b.tip[axis]) / (c.at - b.at))
			slope.bend = _slope((b.bend - a.bend) / (b.at - a.at), (c.bend - b.bend) / (c.at - b.at))
		found.append(slope)
	return found


static func _slope(before: float, after: float) -> float:
	return 0.0 if before * after <= 0.0 else 2.0 * before * after / (before + after)
