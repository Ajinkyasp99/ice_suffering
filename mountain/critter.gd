class_name Critter
extends RigSkin
## An animal on the mountain. It lives calmly until the rider comes near: then it starts, stares for a second, and gets
## scared. "act" says where it is and what it does at each moment of that; animate() turns this into a pose.

## Seconds before the rider arrives when it notices, and how long it stares.
const NOTICE: float = 3.0
const STARE: float = 1.05

## What an animal does at one moment. One object is used again and again.
class Moment:
	var x: float
	## Metres along the slope from the middle of the scene.
	var d: float
	## Height, for those on a rock. NAN on the snow.
	var y: float
	## Above the snow or the rock.
	var lift: float
	var turn: float
	## Penguins: steps on the spot, in metres. Everybody else steps only as far as the body really moves.
	var gone: float
	## Penguins: 1 on the belly.
	var slide: float
	## Bears and leopards: two poses, and how far from one to the other.
	var from: StringName
	var to: StringName
	var part: float

	func clear() -> void:
		y = NAN
		lift = 0.0
		gone = 0.0
		slide = 0.0
		from = &"stand"
		to = &"stand"
		part = 0.0


var size: float = 1.0
var number: int = 0
## func(now: Moment, clock: float, seen: float, fear: float, hop: float) -> void
var act: Callable
var now: Moment = Moment.new()
## 0 to 1. Some are quicker than others.
var jitter: float = 0.0
## Seconds since it noticed the rider, below 0 before.
var seen: float = -1.0
var fear: float = 0.0
var alert: float = 0.0
var hop: float = 0.0
## Where it stood when the scene was built.
var home: float = 0.0
## The place of the rock that it is on, or NAN.
var hold: float = NAN

## Forwards along the snow, in its own sizes a second. Below 0 backwards.
var speed: float = 0.0
## The same with the steps for turning round, never below 0.
var busy: float = 0.0
## Rounds of the legs until now, and how far one round carries it, in its own sizes.
var rounds: float = 0.0
var stride: float = 0.0

var _rest: Dictionary[StringName, Vector3] = {}
## Where it was when it last moved, which way it looked, and when that was.
var _at: Vector3 = Vector3.INF
var _turn: float = 0.0
var _when: float = 0.0


func _init(title: String, material: Material) -> void:
	super(load("res://mountain/models/%s.res" % title) as CharacterMesh, material)
	live = false
	loosen()
	for bone: StringName in bones:
		bones[bone].rotation_order = EULER_ORDER_XYZ
		_rest[bone] = bones[bone].position


func forget() -> void:
	seen = -1.0
	fear = 0.0
	alert = 0.0
	hop = 0.0
	speed = 0.0
	busy = 0.0
	_at = Vector3.INF


## Rounds of the legs in a second when it moves this fast. Made by each kind.
func beat(fast: float) -> float:
	return sqrt(fast)


## Moves the legs on by what the body has really moved since the last time, so that no foot slides over the snow.
## "at" is on the snow, without a hop.
func tread(at: Vector3, turn: float, clock: float) -> void:
	var time: float = clock - _when
	var way: Vector3 = at - _at
	var turned: float = absf(wrapf(turn - _turn, -PI, PI))
	var fresh: bool = not _at.is_finite() or time > 1.0 or time < 0.0
	if not fresh and time == 0.0:
		return
	_at = at
	_turn = turn
	_when = clock
	if fresh:
		return
	var flat: float = Vector2(way.x, way.z).length()
	var gone: float = 0.0
	if flat > 0.0001:
		gone = (-way.x * sin(turn) - way.z * cos(turn)) * way.length() / flat / size
	var soft: float = 1.0 - exp(-30.0 * time)
	speed = lerpf(speed, gone / time, soft)
	busy = lerpf(busy, Vector2(gone, turned * 0.35).length() / time, soft)
	var often: float = maxf(0.4, beat(busy))
	stride = speed / often
	rounds += clampf(gone / stride, 0.0, 1.6 * often * time) if absf(stride) > 0.03 else often * time


## Where a foot is at "q" of its round when it is on the snow until "hold": x goes from -1 in front to 1 at the back, and y
## is how much of the way back to the front is done, or -1 on the snow. It takes off and lands as fast as the snow goes by.
static func foot(q: float, hold: float) -> Vector2:
	if q < hold:
		return Vector2(2.0 * q / hold - 1.0, -1.0)
	var u: float = (q - hold) / (1.0 - hold)
	var pull: float = 2.0 * (1.0 - hold) / hold
	return Vector2(1.0 - 2.0 * u * u * (3.0 - 2.0 * u) + pull * u * (1.0 - u) * (1.0 - 2.0 * u), u)


## "arrives" is the number of seconds until the rider is level with it.
func notice(delta: float, arrives: float) -> void:
	if seen < 0.0:
		if arrives > NOTICE - jitter * 0.45:
			return
		seen = 0.0
	seen += delta
	fear = maxf(0.0, seen - STARE)
	var calm: float = 1.0 - smoothstep(6.0, 7.5, seen)
	alert = smoothstep(0.0, 0.22, seen) * calm
	hop = sin((seen - 0.16) / 0.42 * PI) if seen > 0.16 and seen < 0.58 else 0.0


## 1 when it is as scared as it gets.
func fright() -> float:
	return smoothstep(0.0, 0.3, fear) * (1.0 - smoothstep(6.0, 7.5, seen))


## True from the moment it runs off until it has calmed down.
func is_running() -> bool:
	return fear > 0.0 and seen < 7.5


## From one direction to another, the short way round.
static func spin(from: float, to: float, part: float) -> float:
	return from + wrapf(to - from, -PI, PI) * part


## "look" is the direction to the rider seen from here, "tip" how far up. Made by each kind.
func animate(_delta: float, _clock: float, _look: float, _tip: float) -> void:
	pass
