class_name PlaneLine
extends RefCounted
## Where the aeroplanes wait on the ice path. Each stands before a straight run that has no ramp at first.
## Pure rules with no nodes.

## As rare as the jetpack, and half way between two of them.
const FIRST: float = 1400.0
const EVERY: float = 2600.0
## The first good place within this many metres is taken. Without one, this plane is left out.
const SEARCH: float = 1050.0
const STEP: float = 5.0
const REACH_X: float = 6.5
## A rider who comes flying over a hill climbs in too.
const REACH_Y: float = 16.0
## Metres before and after the plane without a ramp. One that comes later only throws the plane up.
const RAMP_BEFORE: float = 45.0
const RAMP_AFTER: float = 55.0
const STEEPEST: float = 0.30
const RUN_UP: float = 130.0
## About here the plane takes off, and here the rider jumps out.
const TAKE_OFF: float = 135.0
## A plane that is held down for longer than this is no fun.
const LOWEST: float = 260.0
const JUMP: float = 802.0
## All of it, with the way down.
const WHOLE: float = 1160.0
## A flight with the jetpack can take this long.
const JET_WAY: float = 380.0
## Trees and stones on the slope keep this far from the middle, where the wings pass.
const HALF_WIDTH: float = 14.0

## x, y and distance of the next plane. Far beyond every ride when there is none.
var spot: Vector3

var _terrain: SlopeTerrain
var _index: int = -1


func _init(terrain: SlopeTerrain) -> void:
	_terrain = terrain
	_next()


## Call after the rider has moved. Returns true when the rider starts to climb in. Then "spot" is already the next one,
## and "taken" the one that was reached.
func step(rider: SlopeRider) -> bool:
	var ahead: float = spot.z - rider.distance
	if ahead > PlaneRide.reach(rider.forward_speed):
		return false
	if ahead < -40.0:
		_next()
		return false
	if ahead < 0.35 * PlaneRide.reach(rider.forward_speed) or rider.is_flying():
		return false
	return absf(rider.x - spot.x) < REACH_X and absf(rider.y - spot.y) < REACH_Y


## The rider took this one.
func take() -> Vector3:
	var taken: Vector3 = spot
	_next()
	return taken


## True where a tree or stone would stand in the way of the wings.
func blocks(x: float, distance: float) -> bool:
	return distance > spot.z - 30.0 and distance < spot.z + RUN_UP + 20.0 and absf(_terrain.off_middle(x, distance)) < HALF_WIDTH


func _next() -> void:
	for i: int in 4:
		_index += 1
		var from: float = FIRST + _index * EVERY
		var best: float = -1.0
		var least: float = INF
		var at: float = from
		while at < from + SEARCH and least > 0.0:
			if is_good_place(at):
				# At best the plane can climb at once, no ramp is where the rider comes down, and there is no avalanche.
				var down: float = at + JUMP + PlaneRide.jump_shift(_terrain, at + JUMP)
				var bad: float = _low_way(at) + 150.0 * float(BalloonRide.has_ramp(_terrain, down + PlaneRide.LAND_FROM, down + PlaneRide.LAND_BEFORE)) + 50.0 * float(_meets_avalanche(at))
				if bad < least:
					least = bad
					best = at
			at += STEP
		if best > 0.0:
			var across: float = _terrain.path_x(best)
			spot = Vector3(across, _terrain.height(across, best), best)
			return
	spot = Vector3(0.0, 0.0, 1.0e9)


## Cheap questions first, because this is asked for many places.
func is_good_place(at: float) -> bool:
	for cell: int in range(floori((at - RAMP_BEFORE) / SlopeTerrain.KICKER_CELL), floori((at + RAMP_AFTER) / SlopeTerrain.KICKER_CELL) + 1):
		var jump: Vector3 = _terrain.kicker(cell)
		if jump.z > 0.0 and jump.x < at + RAMP_AFTER and jump.x + SlopeTerrain.KICKER_LENGTH > at - RAMP_BEFORE:
			return false
	for ahead: float in [0.0, 60.0, 140.0, 220.0, 270.0]:
		if Route.wall(at + ahead) > 0.3:
			return false
	for i: int in range(maxi(0, floori((at - JetLine.FIRST) / JetLine.EVERY) - 1), floori((at + WHOLE) / JetLine.EVERY) + 1):
		if _is_between(JetLine.along(_terrain, i), at - JET_WAY, at + WHOLE):
			return false
	# A plane stands on fairly flat ground, not right below a hill that throws riders over it.
	var ground: float = _terrain.height(_terrain.path_x(at), at)
	if _terrain.lie(at - 60.0) - ground > STEEPEST * 60.0 or absf(_terrain.height(_terrain.path_x(at + 6.0), at + 6.0) - _terrain.height(_terrain.path_x(at - 6.0), at - 6.0)) > STEEPEST * 12.0:
		return false
	# Not far uphill, and without a sharp bend.
	if _terrain.lie(at + RUN_UP) > _terrain.lie(at) + 20.0:
		return false
	if absf(_terrain.path_x(at + RUN_UP) - 2.0 * _terrain.path_x(at + RUN_UP * 0.5) + _terrain.path_x(at)) > 12.0:
		return false
	if not _is_seen(at) or _low_way(at) > LOWEST or not Wonder.has_room(_terrain, at):
		return false
	# The rider falls and hangs under the parachute, so nothing may cross the sky.
	return PlaneRide.jump_shift(_terrain, at + JUMP) < INF


## No hill hides the wings and the propeller from a rider who is 80 m away. The camera is about 7 m above the snow.
func _is_seen(at: float) -> bool:
	var eye: float = _terrain.height(_terrain.path_x(at - 80.0), at - 80.0) + 7.0
	var goal: float = _terrain.height(_terrain.path_x(at), at) + 2.5
	for i: int in range(1, 8):
		var along: float = at - 80.0 + i * 10.0
		if _terrain.height(_terrain.path_x(along), along) > lerpf(eye, goal, i / 8.0):
			return false
	return true


## For so many metres after the start, strings of lamps or an arch of ice hold the plane down.
func _low_way(at: float) -> float:
	var up: float = at + TAKE_OFF
	var until: float = maxf(up, Route.strings_until(up, PlaneRide.CLIMB_WAY))
	var half: float = PlaneRide.CLIMB_ALL * 0.5
	var arch: float = Scenery.near_arch(_terrain, until + half)
	return until - up + (half + arch if absf(arch) < half + 10.0 else 0.0)


## An avalanche would start during the flight, or already chase the rider here.
func _meets_avalanche(at: float) -> bool:
	for i: int in range(maxi(0, floori((at - Avalanche.FIRST) / Avalanche.EVERY) - 1), floori((at + WHOLE) / Avalanche.EVERY) + 1):
		if _is_between(Avalanche.start(_terrain, i), at - 1000.0, at + WHOLE):
			return true
	return false


static func _is_between(value: float, from: float, to: float) -> bool:
	return value > from and value < to
