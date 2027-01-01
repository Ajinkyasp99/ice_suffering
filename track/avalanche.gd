class_name Avalanche
extends RefCounted
## A rare stretch where a wall of snow chases the rider. It begins with a fright: the rider looks back and puts the
## goggles on, and nothing can go wrong. Then both hurry. The wall is a little faster than a ride that only cruises,
## so ice, hills, pads and Rush are the way out. It moves down the slope by itself, in surges, and it does not stop for
## a rider who falls. Pure rules with no nodes.

signal started
signal escaped
signal caught

## Both fit the long hills, which are 760 m from top to top: each of these places is just after a top. The first two are
## in the sunlight of track/sky_mood.gd, where the snow is seen best.
const FIRST: float = 2360.0
const EVERY: float = 4560.0
const SPREAD: float = 200.0
const SECONDS: float = 28.0
const START_GAP: float = 52.0
## For each metre that it is further behind than START_GAP, the wall is faster by this much, in m/s. So it stays a
## threat, but it is never tied to the rider.
const CHASE: float = 0.35
## It comes in surges: up to this much faster and slower, in m/s, and the seconds from one surge to the next. Close to
## the rider they fade, so that no surge alone ends a run.
const SURGE: float = 9.0
const SURGE_SECONDS: float = 6.0
const CALM_GAP: float = 8.0
const WILD_GAP: float = 30.0
## Faster than the plain cruising speed by this much, in m/s.
## A rider who stays on the ice loses little ground to the wall, one beside it loses much more. So the ice saves.
const PUSH: float = 2.4
## Seconds of the rider's time that the fright takes, and how long the rider stays safe after it, while the camera
## comes back.
const FRIGHT: float = 2.2
const GRACE: float = 0.9
## A frightened rider is faster by this share, and so is the wall. These are the seconds until all of it is there, and
## until it is gone again.
const HURRY: float = 0.15
const HURRY_SECONDS: float = 1.0
const CALM_SECONDS: float = 2.5
## The camera looks back during the fright, so no ramp may come up within this many metres.
const RAMP_CLEAR: float = 100.0
## It starts at most this many metres late for a rider who is still in the air.
const LATEST: float = 400.0

## Metres between the wall and the rider.
var gap: float = START_GAP
## Seconds until the wall gives up, without the fright. It is there while this is above 0.
var left: float = 0.0
## Seconds of fright left.
var fright: float = 0.0
var escapes: int = 0

var _terrain: SlopeTerrain
var _index: int = 0
var _grace: float = 0.0
## Seconds of the chase so far.
var _chased: float = 0.0


func _init(terrain: SlopeTerrain) -> void:
	_terrain = terrain


func is_on() -> bool:
	return left > 0.0


func is_fright() -> bool:
	return fright > 0.0


## 0 to 1 through the fright.
func fright_part() -> float:
	return 1.0 - fright / FRIGHT if is_fright() else 0.0


## Nothing may end the run now.
func is_safe() -> bool:
	return is_fright() or _grace > 0.0


## Steering that brings the rider to the ice, while the player cannot see the way.
func guide(rider: SlopeRider) -> float:
	var goal: float = _terrain.path_x(rider.distance + rider.forward_speed * 0.45)
	return clampf((goal - rider.x) / 5.0, -1.0, 1.0)


## The next one starts here, or as soon after it as the place is right.
func next_start() -> float:
	return start(_terrain, _index)


## The place of the n-th one.
static func start(terrain: SlopeTerrain, n: int) -> float:
	return FIRST + n * EVERY + SPREAD * terrain.roll(n, 95)


## How fast the snow comes down the slope now, in m/s.
func speed(rider: SlopeRider) -> float:
	var surge: float = SURGE * sin(TAU * _chased / SURGE_SECONDS) * smoothstep(CALM_GAP, WILD_GAP, gap)
	return rider.plain_cruise() * (1.0 + rider.hurry) + PUSH + surge + CHASE * maxf(0.0, gap - START_GAP)


func step(delta: float, rider: SlopeRider) -> void:
	if rider.finished:
		if is_on():
			_come_closer(delta, rider, 0.0)
		return
	var hurries: bool = is_on() and not is_fright()
	rider.hurry = move_toward(rider.hurry, HURRY if hurries else 0.0, HURRY * delta / (HURRY_SECONDS if hurries else CALM_SECONDS))
	_grace = maxf(0.0, _grace - delta)
	if not is_on():
		if rider.distance >= next_start():
			if rider.jet_left > 0.0 or ((rider.plane.is_on() or rider.balloon.is_safe()) and rider.distance > next_start() + LATEST):
				# In the air there is nothing to run from. It waits for a plane that is almost down.
				_index += 1
			elif _is_good_place(rider):
				_index += 1
				left = SECONDS
				fright = FRIGHT
				gap = START_GAP
				_chased = 0.0
				started.emit()
		return
	if rider.is_flying():
		_escape()
		return
	if is_fright():
		fright -= delta
		if fright <= 0.0:
			fright = 0.0
			_grace = GRACE
		return
	left -= delta
	_come_closer(delta, rider, rider.forward_speed)
	if is_on() or gap <= 0.0:
		return
	_escape()


func _come_closer(delta: float, rider: SlopeRider, ride_speed: float) -> void:
	_chased += delta
	gap += (ride_speed - speed(rider)) * delta
	if gap <= 0.0:
		gap = 0.0
		left = 0.0
		fright = 0.0
		caught.emit()


func _escape() -> void:
	left = 0.0
	fright = 0.0
	escapes += 1
	escaped.emit()


## Snow comes down a hill, to a rider who is on the ground, with no ramp in the next seconds.
func _is_good_place(rider: SlopeRider) -> bool:
	if not rider.grounded or rider.balloon.is_safe() or _terrain.mountain(rider.distance) >= _terrain.mountain(rider.distance - 40.0):
		return false
	var cell: int = floori(rider.distance / SlopeTerrain.KICKER_CELL)
	for i: int in [cell - 1, cell, cell + 1]:
		var jump: Vector3 = _terrain.kicker(i)
		if jump.z > 0.0 and jump.x < rider.distance + RAMP_CLEAR and jump.x + SlopeTerrain.KICKER_LENGTH > rider.distance:
			return false
	return true
