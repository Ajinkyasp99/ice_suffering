class_name Wonder
extends RefCounted
## The northern lights. Once in each night the rider pushes the goggles up, looks at the sky, and rides on.
## Pure rules with no nodes. The rider finds the way alone and nothing can end the run in the meantime.

signal started
signal ended

## Metres into the night, when the sky is fully dark, and the last place to begin.
const FROM: float = 380.0
const UNTIL: float = 1390.0
const NIGHT: int = 2
## The goggles go over the eyes this far before, so that they can come off.
const READY: float = 260.0
const SECONDS: float = 5.6
## Seconds after which a press ends it.
const SKIP_AFTER: float = 1.1
## The part in which the look at the sky is over and the camera goes back.
const BACK: float = 0.86
const GRACE: float = 0.9
## No ramp, jetpack, aeroplane or balloon may come within this many metres: the way that a fast rider goes in the meantime.
const RAMP_CLEAR: float = 200.0
## An avalanche has to be this far away, in seconds after and metres before.
const AFTER_SNOW: float = 6.0
const BEFORE_SNOW: float = 420.0

var _terrain: SlopeTerrain
var _jets: JetLine
var _planes: PlaneLine
var _balloons: BalloonLine
## Seconds since it began, or below 0.
var _time: float = -1.0
var _grace: float = 0.0
var _seen: int = -1
var _since_snow: float = 100.0
var _ready: bool = false


func _init(terrain: SlopeTerrain, jets: JetLine, planes: PlaneLine, balloons: BalloonLine) -> void:
	_terrain = terrain
	_jets = jets
	_planes = planes
	_balloons = balloons


func is_on() -> bool:
	return _time >= 0.0


## 0 to 1 through the look at the sky.
func part() -> float:
	return clampf(_time / SECONDS, 0.0, 1.0)


func is_safe() -> bool:
	return is_on() or _grace > 0.0


## The lights are about to come.
func is_near() -> bool:
	return _ready and not is_on()


## The player wants to go on.
func skip() -> void:
	if _time > SKIP_AFTER:
		_time = maxf(_time, SECONDS * BACK)


## "calm" is true when no avalanche may come now.
func step(delta: float, rider: SlopeRider, snow: Avalanche) -> void:
	_grace = maxf(0.0, _grace - delta)
	_since_snow = 0.0 if snow.is_on() else _since_snow + delta
	if rider.finished:
		return
	if is_on():
		_time += delta
		if _time >= SECONDS:
			_time = -1.0
			_grace = GRACE
			ended.emit()
		return
	var night: int = floori(rider.distance / SkyMood.EVERY)
	var into: float = rider.distance - night * SkyMood.EVERY
	var is_night: bool = posmod(night, SkyMood.TINTS.size()) == NIGHT and _seen != night
	_ready = is_night and into > FROM - READY and into < UNTIL and not snow.is_on()
	if not is_night or into < FROM or into > UNTIL or _since_snow < AFTER_SNOW:
		return
	if rider.distance > snow.next_start() - BEFORE_SNOW or not _is_good_place(rider):
		return
	_seen = night
	_ready = false
	_time = 0.0
	started.emit()


## On the ground, with no ramp, no jetpack, aeroplane or balloon and no gorge on the way.
func _is_good_place(rider: SlopeRider) -> bool:
	if not rider.grounded or rider.is_taken():
		return false
	# These are always the next ones that the rider has not passed.
	if minf(minf(_jets.spot.z, _planes.spot.z), _balloons.spot.z) < rider.distance + RAMP_CLEAR:
		return false
	# Rock walls would hide the sky.
	if Route.wall(rider.distance) > 0.0 or Route.wall(rider.distance + 90.0) > 0.0 or Route.wall(rider.distance + RAMP_CLEAR) > 0.0:
		return false
	var cell: int = floori(rider.distance / SlopeTerrain.KICKER_CELL)
	for i: int in range(cell - 1, floori((rider.distance + RAMP_CLEAR) / SlopeTerrain.KICKER_CELL) + 1):
		var jump: Vector3 = _terrain.kicker(i)
		if jump.z > 0.0 and jump.x < rider.distance + RAMP_CLEAR and jump.x + SlopeTerrain.KICKER_LENGTH > rider.distance:
			return false
	return true
