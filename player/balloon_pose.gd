class_name BalloonPose
extends RefCounted
## How the rider holds on to the hot air balloon: the leap to the ladder, rung after rung, over the rim, in the basket,
## and the jump at the end. Works out where the rider, both hands, both feet and the ride are. RiderView moves the body.
## All places are places in the picture. Pure numbers, it draws nothing.

const Phase = BalloonRide.Phase
const GAP: float = BalloonRide.GAP
## The hands hold this far above the root of the rider, and the feet stand a little above it.
const HANDS: float = GAP * 6.0
const FEET: float = GAP * 2.0
## The body stays this far behind the rungs.
const BEHIND: float = 0.48
## Where the rope of the ride is tied to the rider, how long it is, and where it is tied to each kind of ride.
const HIP: Vector3 = Vector3(0.0, 0.62, 0.42)
const ROPE: float = 1.6
const NOSES: Dictionary[StringName, Vector3] = {&"sled": Vector3(0.0, 0.62, -1.62), &"skis": Vector3(0.34, 0.12, -1.45), &"board": Vector3(0.0, 0.15, -1.20)}
## In the basket the rider stands here, and the ride hangs outside on its hook.
const FLOOR: Vector3 = Vector3(0.0, 0.12, 0.12)
const HOOK: Vector3 = Vector3(1.48, 0.66, 0.05)

var place: Transform3D
var ride_at: Transform3D
var hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## How much the hands and the feet are held there, and how far the ride is from the feet, 0 to 1.
var hold: float = 0.0
var stand: float = 0.0
var stow: float = 0.0
## Shoulders back, head up, head and shoulders to the side, and how much longer the arms get.
var lean: float = 0.0
var up: float = 0.0
var look: float = 0.0
var longer: float = 0.0
var fear: float = 0.0
## How far the hands were up already when the rider leapt.
var reached: float = 0.0
## The ride hangs on its rope.
var roped: bool = false

var _run: SlopeRun
var _shown: BalloonView
var _nose: Vector3
var _clock: float = 0.0
var _cord: SoftValue = SoftValue.new()
## The ride on its rope: how far it swings to the side and back, and how fast.
var _swing: Vector2 = Vector2.ZERO
var _swing_speed: Vector2 = Vector2.ZERO


func _init(run: SlopeRun, shown: BalloonView) -> void:
	_run = run
	_shown = shown


## "from" and "ride_from" are where the rider and the ride were when this part began, seen from "here", which is where
## the rules have the rider now.
func step(delta: float, time: float, here: Vector3, from: Transform3D, ride_from: Transform3D, kind: StringName) -> void:
	_clock += delta
	_nose = NOSES.get(kind, NOSES[&"sled"])
	var ride: BalloonRide = _run.rider.balloon
	var on: Vector2 = ride.view_rider(Engine.get_physics_interpolation_fraction())
	_swing_speed += (Vector2(-_shown.push * 0.35, 0.0) - _swing * 5.2 - _swing_speed * 0.55) * delta
	_swing = (_swing + _swing_speed * delta).clampf(-0.9, 0.9)
	look = 0.0
	fear = 0.0
	lean = 0.16
	hold = 1.0
	stand = 1.0
	stow = 1.0
	longer = 0.32
	match ride.phase:
		Phase.CLIMB:
			_climb(ride, time, on, here, from)
			_carry_ride(on.y, minf(1.0, time / (BalloonRide.HOP + 0.35)), ride_from.translated(here))
		Phase.FLY:
			_ride_along(delta, ride, time)
			_carry_ride(1.0, 1.0, ride_from)
		Phase.DOWN:
			up = -0.22 * smoothstep(0.0, 0.5, time - BalloonRide.DROP_SECONDS - 1.0)
			_on_rungs(on.x)
			if on.y > 0.0:
				_over_the_rim(on.y)
			_carry_ride(on.y, 1.0, ride_from)
		Phase.JUMP:
			_jump(time, here, from, ride_from.translated(here))


func _climb(ride: BalloonRide, time: float, on: Vector2, here: Vector3, from: Transform3D) -> void:
	up = 0.26
	_on_rungs(on.x)
	if on.y > 0.0:
		_over_the_rim(on.y)
	var hop: float = clampf(time / BalloonRide.HOP, 0.0, 1.0)
	if hop >= 1.0:
		return
	# The leap: off the ride, up and forward, arms first.
	var part: float = smoothstep(0.0, 1.0, hop)
	var start: Transform3D = from.translated(here)
	place = Transform3D(_mixed(start, place, part), start.origin.lerp(place.origin, part) + Vector3(0.0, 0.55 * sin(PI * part), 0.0))
	hold = lerpf(reached, 1.0, smoothstep(0.0, 0.35, hop))
	for i: int in 2:
		hands[i] = (place * (RiderView.FOR_LADDER * Vector3(-1.0 if i == 0 else 1.0, 1.0, 1.0))).lerp(hands[i], smoothstep(0.0, 0.6, hop))
	stand = smoothstep(0.55, 1.0, hop)
	stow = smoothstep(0.0, 0.7, hop)
	up = 0.35


## On the ladder, "depth" metres below the rim, as steep as the ladder hangs there.
func _on_rungs(depth: float) -> void:
	var ladder: RopeLadder = _shown.ladder
	var top: float = BalloonRide.TOP
	var held: Vector3 = ladder.at(maxf(0.0, depth - top))
	var way: Vector3 = ladder.at(maxf(0.0, depth - top - 1.2)) - held
	way = way.normalized() if way.length() > 0.1 else Vector3.UP
	way = way.lerp(Vector3.UP, 1.0 - smoothstep(0.1, 1.6, depth - top)).normalized()
	var back: Vector3 = ladder.across(depth).cross(way).normalized()
	var across: Vector3 = way.cross(back)
	# The weight goes from one side to the other with each rung.
	var roll: float = sin(-depth / (2.0 * GAP) * TAU)
	place = Transform3D(Basis(across, way, back) * Basis(Vector3.BACK, 0.07 * roll), held - way * minf(depth, top) + back * BEHIND + across * 0.05 * roll)
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		# The left hand and the right foot go together.
		var hand: Vector2 = grip(depth, 0.5 * i, HANDS)
		var foot: Vector2 = grip(depth, 0.5 - 0.5 * i, FEET)
		var at: float = maxf(0.0, hand.x)
		hands[i] = ladder.at(at) + ladder.across(at) * side * 0.17 + Vector3(0.0, 0.03, 0.05 + 0.24 * hand.y)
		if foot.x < ladder.hangs + 0.05:
			at = maxf(0.0, foot.x)
			feet[i] = ladder.at(at) + ladder.across(at) * side * 0.18 + Vector3(0.0, 0.10, 0.12 + 0.24 * foot.y)
		else:
			# Nothing to stand on any more: the feet kick in the air.
			feet[i] = place * Vector3(side * 0.24, 0.12 + 0.10 * sin(_clock * 4.0 + i * 2.6), 0.10 + 0.22 * sin(_clock * 3.1 + i * 2.2))


## Which place on the ladder one hand or foot holds, in metres below the rim, and how far it is off the rungs on its way
## to the next one, 0 to 1. Works the same up and down.
static func grip(depth: float, half: float, top: float) -> Vector2:
	var stride: float = 2.0 * GAP
	var at: float = -depth / stride + half
	var number: float = floorf(at)
	var part: float = at - number
	return Vector2(-(number + smoothstep(0.62, 1.0, part) - half) * stride - top, sin(PI * clampf((part - 0.62) / 0.38, 0.0, 1.0)))


## Chest on the leather, legs up behind, then down onto the floor. "part" is 0 on the ladder and 1 in the basket.
func _over_the_rim(part: float) -> void:
	var basket: Transform3D = _shown.model.transform
	var way: float = smoothstep(0.0, 1.0, part)
	var over: float = sin(PI * way)
	place = Transform3D(_mixed(place, basket, way) * Basis(Vector3.RIGHT, -0.55 * over), place.origin.lerp(basket * FLOOR, smoothstep(0.25, 0.95, part)) + Vector3(0.0, 0.95 * over, 0.0))
	lean = 0.10
	up *= 1.0 - way
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var rim: Vector3 = basket * Vector3(side * 0.48, BalloonRide.RIM + 0.10, BalloonRide.HOLD - 0.10)
		hands[i] = hands[i].lerp(rim.lerp(basket * _front(side), smoothstep(0.72, 1.0, part)), smoothstep(0.0, 0.18, part))
		feet[i] = feet[i].lerp(place * Vector3(side * 0.34, 0.30, 0.75), smoothstep(0.0, 0.3, part)).lerp(basket * _sole(side), smoothstep(0.55, 0.95, part))


## In the basket: one hand on the rim, and the other goes up to the burner.
func _ride_along(delta: float, ride: BalloonRide, time: float) -> void:
	var basket: Transform3D = _shown.model.transform
	place = Transform3D(basket.basis, basket * FLOOR)
	var pull: float = _cord.follow(1.0 if ride.burning else 0.0, 12.0, delta)
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		hands[i] = basket * _front(side)
		feet[i] = basket * _sole(side)
	hands[1] = hands[1].lerp(basket * (BalloonModel.HANDLE + Vector3(0.0, 0.06 - 0.12 * _shown.burn, 0.0)), pull)
	lean = 0.12
	up = 0.30 * pull
	look = _run.rider.steer * 0.35 + 0.16 * sin(_clock * 0.6)
	fear = 0.3 * smoothstep(0.0, 0.2, time) * (1.0 - smoothstep(0.7, 1.4, time))


static func _front(side: float) -> Vector3:
	return Vector3(side * 0.52, BalloonRide.RIM + 0.12, -0.95)


static func _sole(side: float) -> Vector3:
	return Vector3(side * 0.24, 0.10, 0.02)


## One backward flip, and then the ride is under the feet again.
func _jump(time: float, here: Vector3, from: Transform3D, ride_from: Transform3D) -> void:
	var flat: Quaternion = Quaternion.from_euler(Vector3(-0.10, 0.0, -_run.view_side * 0.03))
	var turn: Quaternion = from.basis.get_rotation_quaternion().slerp(flat, smoothstep(0.0, 0.5, time))
	var over: Quaternion = Quaternion(Vector3.RIGHT, smoothstep(0.08, 0.98, time) * TAU * (0.0 if Settings.calm else 1.0))
	var middle: Vector3 = Vector3(0.0, 1.3, 0.1)
	place = Transform3D(Basis(turn * over), here + from.origin * exp(-4.0 * time) + turn * (middle - over * middle))
	hold = 1.0 - smoothstep(0.75, 1.05, time)
	stand = 1.0 - smoothstep(0.40, 0.75, time)
	stow = 1.0 - smoothstep(0.70, 1.05, time)
	longer = 0.12
	lean = 0.0
	up = 0.0
	fear = 0.6 * smoothstep(0.05, 0.2, time) * (1.0 - smoothstep(0.7, 1.0, time))
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		hands[i] = place * Vector3(side * 1.05, 1.75 + 0.08 * sin(_clock * 15.0 + i * 2.0), 0.05)
		feet[i] = place * Vector3(side * 0.28, 0.35, -0.12)
	var part: float = smoothstep(0.15, 0.95, time)
	ride_at = Transform3D(_mixed(ride_from, place, part), ride_from.origin.lerp(place.origin, part))
	roped = part < 0.6


## The ride hangs on a rope under the rider, or on the hook at the side of the basket. "in_basket" and "caught" are 0
## to 1: how far the rider is over the rim, and how far the ride has left the snow at "ground".
func _carry_ride(in_basket: float, caught: float, ground: Transform3D) -> void:
	var way: Vector3 = Vector3(sin(_swing.x), -cos(_swing.x) * cos(_swing.y), sin(_swing.y))
	var middle: Vector3 = place * HIP + way * (ROPE - _nose.z)
	middle.y = maxf(middle.y, _run.terrain.height(middle.x, _run.view_distance - middle.z) + 1.0)
	var hangs: Quaternion = Quaternion(Vector3.FORWARD, -way.normalized())
	var basket: Transform3D = _shown.model.transform
	var part: float = smoothstep(0.1, 1.0, in_basket)
	ride_at = Transform3D(Basis(hangs.slerp(basket.basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, -PI / 2.0), part)), middle.lerp(basket * HOOK, part) + Vector3(1.1 * sin(PI * part), 0.0, 0.0))
	roped = part < 0.6
	if caught < 1.0:
		var lifted: float = smoothstep(0.1, 1.0, caught)
		ride_at = Transform3D(_mixed(ground, ride_at, lifted), ground.origin.lerp(ride_at.origin, lifted))
		roped = lifted > 0.05


## Both ends of the rope between the rider and the ride.
func rope_top() -> Vector3:
	return place * HIP


func rope_end() -> Vector3:
	return ride_at * _nose


static func _mixed(from: Transform3D, to: Transform3D, part: float) -> Basis:
	return Basis(from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), part))
