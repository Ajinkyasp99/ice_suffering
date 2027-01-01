class_name BalloonLine
extends RefCounted
## Where the small balloons that call the big one are tied to the ice. Pure rules with no nodes.

## Each stretch of this length has one, if there is a good place in it.
const FIRST: float = 2600.0
const EVERY: float = 2600.0
const STEP: float = 5.0
const REACH_X: float = 5.0
const REACH_Y: float = 16.0
## It does not stand right below a hill that hides it, and that throws riders over it: metres down in the last 30.
const STEEPEST: float = 9.0
## Behind a ramp that ends less than this before it, it flies higher on its rope. Otherwise the ramp would hide it, and
## this way the rider jumps right at it.
const RAMP_NEAR: float = 85.0
const TIED: float = 1.35
const TIED_HIGH: float = 3.8
## The balloon is low between these, in metres after the small one, so nothing may hang over the path there.
const LOW_FROM: float = 125.0
const LOW_UNTIL: float = 300.0
## No plane stands before this. A jetpack may wait a little earlier, when the ladder has been caught.
const BUSY: float = 450.0
const CAUGHT: float = 350.0
## Metres a second, for a fast rider below the ladder.
const FAST: float = 36.0
## The rider is about here when the ladder can be caught.
const CATCH_FROM: float = 130.0
const CATCH_UNTIL: float = 215.0
## The flight begins about here, and is that long. Its end needs a free place.
const FLIES_FROM: Array[float] = [265.0, 290.0, 315.0, 345.0]
const USUAL: float = 588.0
const SPEED: float = 42.0
## All of it, with the way down.
const WHOLE: float = 1320.0
## And when the flight ends as late as possible.
const LATEST: float = 1650.0
## From one small balloon to the next, at least.
const APART: float = 2300.0
## An avalanche may come down this far after the small balloon, which is when the rider is almost back on the snow.
const SNOW_FROM: float = 1150.0
## Trees and stones on the slope keep this far from the middle until the ladder is caught.
const HALF_WIDTH: float = 9.5

## x, y and distance of the next small balloon. Far beyond every ride when there is none.
var spot: Vector3

var _terrain: SlopeTerrain
var _index: int = -1
## The one before. The trees beyond it stay away.
var _last: float = -1.0e6
## The planes of the slope, as far as they have been asked for.
var _planes: PackedFloat32Array = []
var _plane_line: PlaneLine
## A plane may wait this far before the balloon.
var _after_plane: float = PlaneLine.WHOLE
## Answers of this search: for a place, and for the end of a flight and the plane near it.
var _grounds: Dictionary[float, bool] = {}
var _ends: Dictionary[Vector2, bool] = {}


func _init(terrain: SlopeTerrain) -> void:
	_terrain = terrain
	_plane_line = PlaneLine.new(terrain)
	_next()


## Call after the rider has moved. Returns true when the rider went through it.
func step(rider: SlopeRider) -> bool:
	if rider.distance < spot.z:
		return false
	var taken: bool = absf(rider.x - spot.x) < REACH_X and absf(rider.y - spot.y) < REACH_Y and not rider.is_flying() and not rider.balloon.is_safe()
	_next()
	return taken


## Metres of the small balloon above the ice.
func tied() -> float:
	return TIED_HIGH if BalloonRide.has_ramp(_terrain, spot.z - RAMP_NEAR, spot.z) else TIED


## True where a tree or stone would stand in the way of a rider who looks up at the ladder.
func blocks(x: float, distance: float) -> bool:
	for from: float in [_last, spot.z]:
		if distance > from + 20.0 and distance < from + BUSY and absf(_terrain.off_middle(x, distance)) < HALF_WIDTH:
			return true
	return false


func _next() -> void:
	if spot != Vector3.ZERO:
		_last = spot.z
	_grounds.clear()
	_ends.clear()
	for i: int in 8:
		_index += 1
		if _find(maxf(FIRST + _index * EVERY, _last + APART), FIRST + (_index + 1) * EVERY):
			return
	spot = Vector3(0.0, 0.0, 1.0e9)


## The first good place, at best without a ramp where the ladder is caught, and best after the flight of a plane that waits
## before it. Without another place, a rider who took that plane floats over the balloon.
func _find(from: float, until: float) -> bool:
	for kind: int in 3:
		var ramps: bool = kind == 0
		_after_plane = PlaneLine.WHOLE if kind < 2 else PlaneLine.JUMP + 30.0
		var at: float = from
		while at < until:
			if not (ramps and BalloonRide.has_ramp(_terrain, at + CATCH_FROM, at + CATCH_UNTIL)) and is_good_place(at):
				var across: float = _terrain.path_x(at)
				spot = Vector3(across, _terrain.height(across, at), at)
				return true
			at += STEP
	return false


func is_good_place(at: float) -> bool:
	while _planes.is_empty() or _planes[-1] < at + LATEST:
		_planes.append(_plane_line.take().z)
	# A flight before this one must be over, and no other may begin before the ladder is caught.
	for plane: float in _planes:
		if plane > at - _after_plane and plane < at + BUSY:
			return false
	if not _is_good_ground(at):
		return false
	# A plane further on may stay, if the flight can end away from it.
	for plane: float in _planes:
		if plane >= at + BUSY and plane < at + LATEST and not _can_end(at, plane):
			return false
	return true


## All that has nothing to do with planes. The answers are kept, because the same places are asked for up to three times.
func _is_good_ground(at: float) -> bool:
	if not _grounds.has(at):
		_grounds[at] = _look_at_ground(at)
	return _grounds[at]


## Cheap questions first, because this is asked for many places.
func _look_at_ground(at: float) -> bool:
	if BalloonRide.has_ramp(_terrain, at - 25.0, at + 30.0):
		return false
	for i: int in range(maxi(0, floori((at - JetLine.FIRST) / JetLine.EVERY) - 1), floori((at + WHOLE) / JetLine.EVERY) + 1):
		var jet: float = JetLine.along(_terrain, i)
		if jet > at - PlaneLine.JET_WAY and jet < at + CAUGHT:
			return false
	for i: int in range(maxi(0, floori((at - Avalanche.FIRST) / Avalanche.EVERY) - 1), floori((at + WHOLE) / Avalanche.EVERY) + 1):
		var snow: float = Avalanche.start(_terrain, i)
		if snow > at - 1000.0 and snow < at + SNOW_FROM:
			return false
	var ground: float = _terrain.height(_terrain.path_x(at), at)
	for back: float in [15.0, 30.0, 60.0]:
		if _terrain.height(_terrain.path_x(at - back), at - back) - ground > STEEPEST * maxf(back / 30.0, 0.7):
			return false
	return BalloonRide.is_free_way(_terrain, at + LOW_FROM, at + LOW_UNTIL, BalloonRide.LOW, 0.0, FAST) and _can_end(at, INF)


## However early or late the flight begins, there is a place for its end. Neighbours share these places, so they are kept.
func _can_end(at: float, plane: float) -> bool:
	for start: float in FLIES_FROM:
		var end: Vector2 = Vector2(at + start + USUAL, plane)
		if not _ends.has(end):
			_ends[end] = BalloonRide.shift_for(_terrain, end.x, SPEED, false, plane) < INF
		if not _ends[end]:
			return false
	return true
