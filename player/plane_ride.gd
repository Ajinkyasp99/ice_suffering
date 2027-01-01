class_name PlaneRide
extends RefCounted
## The flight in the aeroplane and the way down under the parachute. SlopeRider hands over to it while it is on.
## Heights are kept above the lie of the land, so that a flight feels the same over a mountain and in a valley.
## Pure rules with no nodes.

signal changed(phase: Phase)
## The plane tips over its wing and turns once right round. 1 is to the right.
signal rolled(way: float)

## LAND is the first moment back on the snow. The usual rules steer the ride again, only its speed comes from here.
enum Phase { NONE, BOARD, ROLL, FLY, JUMP, CHUTE, LAND }

## Seconds from the snow into the seat. The plane begins to move meanwhile, and is as fast as the rider at the end.
const BOARD_SECONDS: float = 1.25
const ROLL_SECONDS: float = 2.7
const ROLL_SPEED: float = 46.0
const ROLL_PUSH: float = 8.0
## And in the air, until it is at its full speed.
const FLY_PUSH: float = 9.0
## Weight on the ground run. Less than elsewhere, because the wings carry, so the plane skips over the short hills.
const ROLL_GRAVITY: float = 9.0
## A ramp throws the plane up no faster than this, in m/s.
const ROLL_LEAP: float = 3.5
## Steering harder than HARD for HARD_SECONDS rolls the plane once right round.
const HARD: float = 0.8
const HARD_SECONDS: float = 0.8
const SPIN_SECONDS: float = 1.5
## A full roll needs height: not in the first seconds.
const SPIN_AFTER: float = 2.4
## The wings rock for this long to say goodbye.
const GOODBYE_SECONDS: float = 1.8
## The player may jump out by hand after this many seconds.
const JUMP_AFTER: float = 3.5
const JUMP_UP: float = 7.5
const JUMP_SPEED: float = 42.0
## The air slows the falling rider down by this much each second.
const JUMP_DRAG: float = 11.0
## The ride hangs this far above the skis of the plane.
const JUMP_FROM: float = 1.2
const FALL_SECONDS: float = 2.3
const FALL_GRAVITY: float = 9.8
const LAND_SECONDS: float = 1.5
## This close to the middle of the way, the landing counts as good and gives speed. Beside it the snow is deep.
const GOOD_WITHIN: float = 5.8
const GOOD_SPEED: float = 32.0
const DEEP_SPEED: float = 9.0
const DEEP_DRAG: float = 20.0
## The flare before the landing begins this far above the snow, and then the rider still sinks this fast.
const FLARE: float = 6.0
const FLARE_SINK: float = 4.5
## Nothing on the slope is higher than this above the lie of the land.
const CLEAR: float = 14.0
## The plane flies over the arches of ice, and a little higher over the rope bridge, which begins this far away. Only an
## arch that comes before the plane is up, within CLIMB_ALL metres, has it below. Metres above the snow at the arch.
const UNDER_ARCH: float = 20.3
const OVER_ARCH: float = 46.0
const CLIMB_ALL: float = 300.0
const OVER_BRIDGE: float = 5.0
## How fast it climbs and sinks, and how quickly it goes to the wanted height.
const CLIMB: float = 14.0
const SINK: float = -9.0
const ANSWER: float = 0.7
## Strings of lamps and pennants hang lower than the usual height. A plane that would climb through them stays below.
const UNDER_STRINGS: float = 4.0
## Low over the snow the plane looks this far ahead for hills and ramps, and keeps its skis this high above them.
const LOOK_AHEAD: float = 45.0
const SKIS_CLEAR: float = 1.4
## Under strings of lamps it looks less far, or it would rise into them before a hill.
const LOOK_UNDER: float = 27.0
const CLIMB_WAY: float = 175.0
const EVADE_FROM: float = 330.0
const EVADE_FULL: float = 90.0
## Metres after the jump where the rider would fall through strings of lamps and pennants, and from where on the rope
## bridge and the top of an arch would be in the way.
const FALL_FROM: float = 135.0
const FALL_UNTIL: float = 345.0
const UNDER_BRIDGE: float = 90.0
const UNDER_TOP: float = 50.0
## And about here the feet touch the snow.
const LAND_FROM: float = 255.0
const LAND_UNTIL: float = 420.0
## Without a place for that, at least no ramp before here.
const LAND_BEFORE: float = 340.0
## The jump may come this many metres later or earlier than usual.
const LATER: float = 200.0
const EARLIER: float = 80.0
const SHIFT_STEP: float = 10.0
## The forecast of the landing works in steps of this many seconds.
const FORECAST_STEP: float = 0.12
## And close to the snow, where the hills count, in finer ones.
const FORECAST_FINE: float = 0.05

var phase: Phase = Phase.NONE
## Seconds in this phase.
var time: float = 0.0
## Metres above the lie of the land, and how fast that grows.
var over: float = 0.0
var rise: float = 0.0
## Where the plane waited, and how far away it was when the rider began to climb in.
var stand: Vector3 = Vector3.ZERO
var gap: float = 0.0
## Metres above the snow at that moment.
var board_from: float = 0.0
var board_seconds: float = BOARD_SECONDS
## 0 to HARD_SECONDS: how long the player has been steering hard.
var hard: float = 0.0
## Seconds into a full roll, or 0. And its side: 1 is to the right.
var spin: float = 0.0
var spin_way: float = 1.0
var spins: int = 0
## Which way the wind blows the parachute: 1 is to the right.
var wind: float = 1.0
var is_good_landing: bool = false

var _tuning: Tuning
var _terrain: SlopeTerrain
var _delta: float = 0.0
var _may_spin: bool = true
var _wants_out: bool = false
## Seconds of this flight. A little more or less than usual, so that no lamps hang where the rider comes down.
var fly_seconds: float = 0.0
## The plane stays low until here, and below arches until there.
var _low_until: float = 0.0
var _under_until: float = 0.0
var _scout: SlopeRider


func _init(tuning: Tuning, terrain: SlopeTerrain) -> void:
	_tuning = tuning
	_terrain = terrain


## From climbing in until the feet are back on the snow.
func is_on() -> bool:
	return phase != Phase.NONE and phase != Phase.LAND


func is_seated() -> bool:
	return phase == Phase.ROLL or phase == Phase.FLY


func is_falling() -> bool:
	return phase == Phase.JUMP or phase == Phase.CHUTE


## Nothing may end the run now.
func is_safe() -> bool:
	return phase != Phase.NONE


## Seconds in this phase at a moment between the last two steps, 0 to 1.
func view_time(part: float) -> float:
	return maxf(0.0, time - (1.0 - part) * _delta)


## The same for a full roll: 0 to 1 through it.
func view_spin(part: float) -> float:
	return clampf((spin - (1.0 - part) * _delta) / SPIN_SECONDS, 0.0, 1.0) if spin > 0.0 else 0.0


## How far before the plane a rider with this speed starts to climb in.
static func reach(speed: float) -> float:
	return clampf(speed * BOARD_SECONDS * 0.5, 8.0, 27.0)


## The rider starts to climb into the plane that waits at "spot": x, y and distance.
func begin(rider: SlopeRider, spot: Vector3) -> void:
	stand = spot
	gap = maxf(spot.z - rider.distance, 1.0)
	board_seconds = 2.0 * gap / maxf(rider.forward_speed, 5.0)
	board_from = maxf(0.0, rider.y - _terrain.height(rider.x, rider.distance))
	hard = 0.0
	spin = 0.0
	spins = 0
	_may_spin = true
	_wants_out = false
	rider.leave_ground()
	_go(Phase.BOARD)


## Jump out now, or as soon as the plane is level.
func ask_jump() -> void:
	if phase == Phase.FLY and time > JUMP_AFTER:
		_wants_out = true


## Metres that the plane is ahead of the rider while the rider climbs in, "at" seconds after the start.
func lead(at: float) -> float:
	var left: float = 1.0 - clampf(at / board_seconds, 0.0, 1.0)
	return gap * left * left


func step(delta: float, rider: SlopeRider) -> void:
	_delta = delta
	time += delta
	var before: float = rider.y
	rider.distance += rider.forward_speed * delta
	match phase:
		Phase.BOARD:
			_board(delta, rider)
		Phase.ROLL:
			_roll(delta, rider)
		Phase.FLY:
			_fly(delta, rider)
		Phase.JUMP:
			_fall(delta, rider)
		Phase.CHUTE:
			_glide(delta, rider)
	if phase == Phase.FLY or is_falling():
		rider.climb = (rider.y - before) / delta


## Call instead of step() after the landing. Sets the speed of the ride.
func step_landing(delta: float, rider: SlopeRider) -> void:
	_delta = delta
	time += delta
	var fast: float = minf(maxf(GOOD_SPEED, rider.cruise()), rider.top_speed())
	rider.forward_speed = move_toward(rider.forward_speed, fast if is_good_landing else DEEP_SPEED, (17.0 if is_good_landing else DEEP_DRAG) * delta)
	if time >= LAND_SECONDS:
		_go(Phase.NONE)


## Where the rider will touch the snow without any more steering: x, distance, and 1 for a good landing. Only while falling.
func forecast(rider: SlopeRider) -> Vector3:
	if _scout == null:
		_scout = SlopeRider.new(_tuning, _terrain)
	var ahead: PlaneRide = _scout.plane
	for value: StringName in [&"distance", &"x", &"y", &"side_velocity", &"climb", &"forward_speed"]:
		_scout.set(value, rider.get(value))
	for value: StringName in [&"phase", &"time", &"over", &"rise", &"wind"]:
		ahead.set(value, get(value))
	for i: int in 140:
		var from: Vector3 = Vector3(_scout.x, _scout.y, _scout.distance)
		var above: float = from.y - _terrain.height(from.x, from.z) if ahead.over < CLEAR + FLARE else CLEAR
		# The speeds change quickly at first.
		var long: float = FORECAST_FINE if above < FLARE + 2.0 and ahead.over < CLEAR + FLARE else FORECAST_STEP if ahead.phase == Phase.CHUTE and ahead.time > 1.2 else FORECAST_STEP * 0.7
		ahead.step(long, _scout)
		if ahead.phase == Phase.LAND:
			# It touched down somewhere in this step.
			var part: float = clampf(above / maxf(-ahead.rise * long, 0.01), 0.0, 1.0)
			var at: Vector3 = from.lerp(Vector3(_scout.x, _scout.y, _scout.distance), part)
			return Vector3(at.x, at.z, float(absf(_terrain.off_middle(at.x, at.z)) < GOOD_WITHIN))
	return Vector3(_scout.x, _scout.distance, 0.0)


## Places in the sky for the coins of a flight that begins now: metres along and height above the lie of the land.
func sky_line(rider: SlopeRider, count: int) -> PackedVector2Array:
	var found: PackedVector2Array = []
	var speed: float = rider.forward_speed
	var along: float = stand.z + gap
	var at: float = 0.0
	while at < ROLL_SECONDS:
		speed = move_toward(speed, maxf(ROLL_SPEED, speed), ROLL_PUSH * 0.1)
		along += speed * 0.1
		at += 0.1
	var height: float = _terrain.height(_terrain.path_x(along), along) - _terrain.lie(along)
	var lift: float = 0.0
	_plan(along)
	at = 0.0
	var next: float = 0.0
	while found.size() < count and at < fly_seconds:
		speed = move_toward(speed, _tuning.plane_speed, FLY_PUSH * 0.1)
		along += speed * 0.1
		at += 0.1
		lift = lerpf(lift, _wanted_rise(height, at, along), 1.0 - exp(-0.26))
		height += lift * 0.1
		if at > SPIN_AFTER and along >= next:
			found.append(Vector2(along, height))
			next = along + maxf(6.0, speed * (fly_seconds - SPIN_AFTER - 1.0) / count)
	return found


## Metres to jump later (or earlier, below 0) than here, so that nothing hangs across the way down, and best so that no
## ramp is where the feet touch the snow. INF without a place.
static func jump_shift(terrain: SlopeTerrain, distance: float) -> float:
	var free: float = INF
	var fair: float = INF
	for i: int in roundi(2.0 * LATER / SHIFT_STEP):
		# 0, one step later, one earlier and so on, and no flight is much shorter than usual.
		var shift: float = ceilf(i * 0.5) * (SHIFT_STEP if i % 2 == 1 else -SHIFT_STEP)
		var jump: float = distance + shift
		if shift < -EARLIER or not is_free_fall(terrain, jump):
			continue
		if not BalloonRide.has_ramp(terrain, jump + LAND_FROM, jump + LAND_UNTIL):
			return shift
		if fair == INF and not BalloonRide.has_ramp(terrain, jump + LAND_FROM, jump + LAND_BEFORE):
			fair = shift
		if free == INF:
			free = shift
	return fair if fair < INF else free


## True when a rider who jumps here meets no strings, no rope bridge and no arch.
static func is_free_fall(terrain: SlopeTerrain, distance: float) -> bool:
	if Route.strings_until(distance + FALL_FROM, FALL_UNTIL - FALL_FROM) > 0.0:
		return false
	var middle: float = distance + (UNDER_BRIDGE + FALL_UNTIL) * 0.5
	if absf(Route.near_bridge(middle)) < (FALL_UNTIL - UNDER_BRIDGE) * 0.5 + 8.0:
		return false
	middle = distance + (UNDER_TOP + FALL_UNTIL) * 0.5
	return absf(Scenery.near_arch(terrain, middle)) > (FALL_UNTIL - UNDER_TOP) * 0.5 + 8.0


## The flight begins at this distance.
func _plan(from: float) -> void:
	_low_until = Route.strings_until(from, CLIMB_WAY)
	_under_until = maxf(from, _low_until) + CLIMB_ALL
	var fast: float = _tuning.plane_speed
	# It loses a little way while it gets faster.
	var lost: float = (fast - ROLL_SPEED) * (fast - ROLL_SPEED) * 0.5 / FLY_PUSH
	var shift: float = jump_shift(_terrain, from + _tuning.plane_seconds * fast - lost)
	fly_seconds = _tuning.plane_seconds + (shift if shift < INF else 0.0) / fast


func _go(next: Phase) -> void:
	phase = next
	time = 0.0
	changed.emit(next)


func _board(delta: float, rider: SlopeRider) -> void:
	var goal: Vector2 = Vector2(rider.distance + lead(time), 0.0)
	goal.y = _terrain.path_x(goal.x)
	rider.side_velocity = lerpf(rider.side_velocity, (goal.y - rider.x) * 5.0, 1.0 - exp(-12.0 * delta))
	rider.x += rider.side_velocity * delta
	rider.y = _terrain.height(rider.x, rider.distance) + board_from * (1.0 - smoothstep(0.0, board_seconds, time))
	rider.climb = _surface_climb(rider)
	if time >= board_seconds:
		_go(Phase.ROLL)


func _roll(delta: float, rider: SlopeRider) -> void:
	rider.forward_speed = move_toward(rider.forward_speed, maxf(ROLL_SPEED, rider.forward_speed), ROLL_PUSH * delta)
	_steer(delta, rider, 7.0, 0.22, 8.0, 1.0)
	rider.climb -= ROLL_GRAVITY * delta
	var ground: float = _terrain.height(rider.x, rider.distance)
	var most: float = _terrain.lie_slope(rider.distance) * rider.forward_speed + ROLL_LEAP
	if rider.y > ground + 0.3 and rider.climb > most:
		# The pilot holds the plane down after a ramp.
		rider.climb = lerpf(rider.climb, most, 1.0 - exp(-9.0 * delta))
	rider.y += rider.climb * delta
	if rider.y <= ground:
		rider.y = ground
		rider.climb = maxf(rider.climb, _surface_climb(rider))
	if time >= ROLL_SECONDS:
		over = rider.y - _terrain.lie(rider.distance)
		rise = rider.climb - _terrain.lie_slope(rider.distance) * rider.forward_speed
		_plan(rider.distance)
		_go(Phase.FLY)


## 0 to 1: how much of the way to the evading height the plane should have gone, this far from something in the sky.
static func _near(ahead: float) -> float:
	return smoothstep(EVADE_FROM, EVADE_FULL, absf(ahead))


func _wanted_rise(height: float, at: float, distance: float) -> float:
	var lift: float = -INF
	if height < CLEAR:
		var look: float = LOOK_UNDER if distance < _low_until else LOOK_AHEAD
		for i: int in 6:
			var ahead: float = distance + look * i / 5.0
			var hill: float = _terrain.height(_terrain.path_x(ahead), ahead) - _terrain.lie(ahead) + SKIS_CLEAR
			lift = maxf(lift, (hill - height) * 2.2)
		lift = minf(lift, 15.0 if distance >= _low_until else 6.0)
	if distance < _low_until:
		return maxf(lift, clampf((UNDER_STRINGS - height) * 0.9, SINK, 5.0) * smoothstep(0.0, 1.2, at))
	var goal: float = _tuning.plane_height + OVER_BRIDGE * _near(Route.near_bridge(distance))
	var to_arch: float = Scenery.near_arch(_terrain, distance)
	if absf(to_arch) < EVADE_FROM:
		var arch: float = distance + to_arch
		var ice: float = _terrain.height(_terrain.path_x(arch), arch) - _terrain.lie(arch)
		if arch > _under_until:
			goal = lerpf(goal, maxf(goal, ice + OVER_ARCH), _near(to_arch))
		elif to_arch > -12.0:
			# Not up first and then down again.
			goal = minf(goal, ice + UNDER_ARCH)
	return maxf(lift, clampf((goal - height) * ANSWER, SINK, CLIMB) * smoothstep(0.0, 0.8, at))


func _fly(delta: float, rider: SlopeRider) -> void:
	rider.forward_speed = move_toward(rider.forward_speed, _tuning.plane_speed, FLY_PUSH * delta)
	_steer(delta, rider, 14.0, 0.32, 15.0, 1.0)
	rise = lerpf(rise, _wanted_rise(over, time, rider.distance), 1.0 - exp(-2.6 * delta))
	_follow_land(delta, rider)
	var ground: float = _terrain.height(rider.x, rider.distance)
	if rider.y < ground:
		over += ground - rider.y
		# Still on the ground: it follows the hill, as in the run.
		rider.y = ground
		rise = maxf(rise, _surface_climb(rider) - _terrain.lie_slope(rider.distance) * rider.forward_speed)
	elif rider.distance < _low_until and rise > ROLL_LEAP:
		# The pilot holds it down after a ramp, or it would fly into the strings.
		rise = move_toward(rise, ROLL_LEAP, 60.0 * delta)
	_step_spin(delta, rider)
	if time >= fly_seconds or (_wants_out and spin <= 0.0):
		over += JUMP_FROM
		rider.y += JUMP_FROM
		rise = JUMP_UP
		# Away from the tail.
		rider.side_velocity = rider.side_velocity * 0.5 + 2.2
		wind = 1.0 if rider.x > _terrain.path_x(rider.distance) else -1.0
		spin = 0.0
		_go(Phase.JUMP)


## A turn that is held too long tips the plane over its wing. It must be over before the goodbye, and not under an arch.
func _step_spin(delta: float, rider: SlopeRider) -> void:
	var steer: float = rider.steer
	if spin > 0.0:
		spin += delta
		if spin >= SPIN_SECONDS:
			spin = 0.0
		return
	var is_hard: bool = absf(steer) > HARD
	if absf(steer) < 0.5:
		_may_spin = true
	if is_hard and hard <= 0.0:
		spin_way = signf(steer)
	if is_hard and _may_spin and signf(steer) == spin_way:
		hard = minf(HARD_SECONDS, hard + delta)
	else:
		hard = maxf(0.0, hard - 2.5 * delta)
	if hard >= HARD_SECONDS and time > SPIN_AFTER and time < fly_seconds - GOODBYE_SECONDS - SPIN_SECONDS and rider.distance > _low_until and (rider.distance > _under_until or absf(Scenery.near_arch(_terrain, rider.distance + 27.0)) > 45.0):
		spin = delta
		spins += 1
		_may_spin = false
		rolled.emit(spin_way)


func _fall(delta: float, rider: SlopeRider) -> void:
	rider.forward_speed = move_toward(rider.forward_speed, minf(JUMP_SPEED, rider.forward_speed), JUMP_DRAG * delta)
	_steer(delta, rider, 5.0, 0.5, 12.0, 0.6)
	rise -= FALL_GRAVITY * delta
	_follow_land(delta, rider)
	if not _touches(rider) and time >= FALL_SECONDS:
		_go(Phase.CHUTE)


func _glide(delta: float, rider: SlopeRider) -> void:
	rider.forward_speed = lerpf(rider.forward_speed, _tuning.chute_speed, 1.0 - exp(-1.7 * delta))
	var sink: float = _tuning.chute_fast_sink if rider.diving else _tuning.chute_sink
	# Even where the land rises, a parachute goes down.
	sink = maxf(sink, _terrain.lie_slope(rider.distance) * rider.forward_speed + 1.0)
	# Close to the snow the rider pulls both handles and comes down along the hill, not against it.
	var flare: float = smoothstep(FLARE, 1.0, rider.y - _terrain.height(rider.x, rider.distance)) if over < CLEAR + FLARE else 0.0
	var along_hill: float = (_terrain.slope_forward(rider.x, rider.distance + 4.0) - _terrain.lie_slope(rider.distance)) * rider.forward_speed - FLARE_SINK
	rise = lerpf(rise, lerpf(-sink, along_hill, flare), 1.0 - exp(-lerpf(3.0, 9.0, flare) * delta))
	_steer(delta, rider, _tuning.chute_steer, 0.45, minf(12.0, Route.width(rider.distance) - 4.5), 0.5)
	rider.x += wind * _tuning.chute_wind * smoothstep(0.4, 1.8, time) * delta
	_follow_land(delta, rider)
	_touches(rider)


## Ends the flight when the feet reach the snow.
func _touches(rider: SlopeRider) -> bool:
	if over > CLEAR:
		return false
	var ground: float = _terrain.height(rider.x, rider.distance)
	if rider.y > ground:
		return false
	rider.y = ground
	is_good_landing = absf(_terrain.off_middle(rider.x, rider.distance)) < GOOD_WITHIN
	_go(Phase.LAND)
	rider.touch_down(6.0 if is_good_landing else 9.5)
	return true


## "along" is how much the plane follows the bends by itself. The edges push back softly.
func _steer(delta: float, rider: SlopeRider, side: float, answer: float, room: float, along: float) -> void:
	var middle: float = _terrain.path_x(rider.distance)
	var bend: float = (_terrain.path_x(rider.distance + 1.0) - middle) * rider.forward_speed * along
	var off: float = rider.x - middle
	var wanted: float = clampf(rider.steer, -1.0, 1.0) * side + bend - signf(off) * maxf(0.0, absf(off) - room) * 5.0
	rider.side_velocity = lerpf(rider.side_velocity, wanted, 1.0 - exp(-delta / answer))
	rider.x += rider.side_velocity * delta


func _follow_land(delta: float, rider: SlopeRider) -> void:
	over += rise * delta
	rider.y = _terrain.lie(rider.distance) + over


func _surface_climb(rider: SlopeRider) -> float:
	return _terrain.slope_forward(rider.x, rider.distance) * rider.forward_speed + _terrain.slope_side(rider.x, rider.distance) * rider.side_velocity
