class_name BalloonRide
extends RefCounted
## The ride in the hot air balloon: it comes down out of the sky, drops a ladder, takes the rider up, and lets them climb
## down again and jump. Until the ladder is caught the usual rules steer the rider, then SlopeRider hands over to this.
## Heights are kept above the lie of the land, as in PlaneRide. Pure rules with no nodes.

signal changed(phase: Phase)

## CALL: it comes down. REACH: its ladder swings over the path. LAND is the first moment back on the snow.
enum Phase { NONE, CALL, REACH, CLIMB, FLY, DOWN, JUMP, LAND }

## Metres between two rungs, and from the rim of the basket to the lowest one.
const GAP: float = 0.34
const LADDER: float = GAP * 22.0
## The rim is this far above the floor of the basket, and the ladder hangs this far behind the middle of it.
const RIM: float = 1.3
const HOLD: float = 1.27
const CALL_SECONDS: float = 5.2
## Metres of the floor above the snow, while a rider can catch the ladder.
const LOW: float = 6.4
## It waits this far ahead of the rider, and comes closer for one who is behind the ladder.
const LEAD: float = 10.0
const CLOSE: float = 3.0
const NEAR_X: float = 2.2
const REACH_X: float = 1.2
## The lowest rung may be this far above the feet.
const REACH_Y: float = 3.2
## The ladder wanders over the path. After HELP_FROM seconds the pilot comes to a rider who does not find it.
const WANDER: float = 2.6
const HELP_FROM: float = 1.8
const HELP_FULL: float = 4.2
## Seconds of the leap to the ladder, metres a second up the rungs, and seconds over the rim.
const HOP: float = 0.55
const CLIMB_SPEED: float = 2.5
const TOP: float = 1.7
const VAULT_SECONDS: float = 1.0
## Between these heights the player burns and sinks. The pilot flame saves a balloon that comes too low.
const FLOOR: float = 32.0
const ROOF: float = 50.0
const RISE: float = 8.5
const SINK: float = -5.0
## Where it goes for the way down, how long that takes at least, and how far down the ladder the rider climbs.
const DROP: float = 11.6
const DROP_SECONDS: float = 2.6
const END: float = GAP * 26.0
## Metres from the floor of the basket down to the feet there.
const LADDER_END: float = END - RIM
const HANG_SECONDS: float = 1.1
## The player may let go of the ladder in this phase once the feet are on it.
const JUMP_UP: float = 4.4
const GRAVITY: float = 9.8
## Metres above the ice, up to the highest part, of what hangs over the path.
const STRINGS_TOP: float = 17.0
const BRIDGE_TOP: float = 26.0
const ARCH_TOP: float = 41.0
## It stays this far above them, and is that high this many seconds before.
const CLEAR: float = 3.0
const EARLY: float = 2.0
## So fast it can climb when it has to.
const HURRY: float = 11.0
## It knows what hangs over the path this far ahead.
const SEES: float = 360.0
## Half the length of the balloon along the way.
const HALF: float = 9.0
## The way down goes from here to here, in metres after the end of the flight. Then the rider lets go, and the balloon
## stays behind.
const DOWN_FROM: float = 60.0
const DOWN_UNTIL: float = 285.0
## By then it must be low enough, and not have to rise for anything that comes later.
const CLIMBS_OUT: float = 135.0
## Here, in metres after the end of the flight, the rider hangs on the ladder and lands.
const LAND_FROM: float = 130.0
const LAND_UNTIL: float = 360.0
## No aeroplane stands between these, below the ladder and where the rider lands.
const PLANE_FROM: float = 60.0
const PLANE_UNTIL: float = 380.0
## A flight is at most this many seconds longer than usual.
const LONGEST: float = 8.0
## Metres from the rim of the basket to letting go.
const CLIMB_OUT: float = 160.0
## The basket stays this far above a hill while the rider climbs in.
const BASKET: float = 2.6
## The feet of a rider on the ladder stay this far above the snow.
const FEET: float = 0.3
## It answers this many seconds late, so it looks that far ahead at the hills.
const LAG: float = 0.7
const FORECAST_STEP: float = 0.05

var phase: Phase = Phase.NONE
## Seconds in this phase.
var time: float = 0.0
## The middle of the balloon: sideways place, height of the floor above the lie of the land, and metres ahead of the rider.
var x: float = 0.0
var over: float = 0.0
var ahead: float = 0.0
## How fast the first two change.
var side: float = 0.0
var rise: float = 0.0
## Metres of the rider's root below the rim, and 0 on the ladder to 1 in the basket.
var depth: float = 0.0
var vault: float = 0.0
var burning: bool = false
## Seconds at the end of the ladder.
var hang: float = 0.0
## Seconds of this flight. A little more or less than usual, so that nothing hangs over the way down.
## Where the next aeroplane waits.
var plane: float = INF
var fly_seconds: float = 0.0
## The side of the path from which it comes: 1 is the right one.
var way: float = 1.0
var is_good_landing: bool = false
## How far the ladder swings to the side at the rider, and how fast. The view sets it, because the ladder hangs there.
var swing: Vector2 = Vector2.ZERO

var _tuning: Tuning
var _terrain: SlopeTerrain
var _delta: float = 0.0
var _wants_down: bool = false
## Where the rider was beside and below the ladder at the catch. That fades in the leap.
var _off: Vector2 = Vector2.ZERO
## And how fast that changed, so that the leap goes on where the ride was.
var _off_speed: Vector2 = Vector2.ZERO
## The same three numbers and the depth and vault one step before, for drawing.
var _was: Vector3 = Vector3.ZERO
var _was_on: Vector2 = Vector2.ZERO


func _init(tuning: Tuning, terrain: SlopeTerrain) -> void:
	_tuning = tuning
	_terrain = terrain


## From the catch until the feet are back on the snow.
func is_on() -> bool:
	return phase >= Phase.CLIMB and phase <= Phase.JUMP


## The balloon comes for a rider who is still on the snow.
func is_called() -> bool:
	return phase == Phase.CALL or phase == Phase.REACH


## Nothing may end the run now: the eyes are on the ladder.
func is_safe() -> bool:
	return phase != Phase.NONE


func in_basket() -> bool:
	return phase == Phase.FLY or (is_on() and phase != Phase.JUMP and vault > 0.6)


## On the rungs or on the way over the rim.
func on_ladder() -> bool:
	return phase == Phase.CLIMB or (phase == Phase.DOWN and vault < 1.0)


## The rider hangs on the lowest rungs, or is about to.
func may_let_go() -> bool:
	return phase == Phase.DOWN and vault <= 0.0


## Seconds in this phase at a moment between the last two steps, 0 to 1.
func view_time(part: float) -> float:
	return maxf(0.0, time - (1.0 - part) * _delta)


## x, height over the lie of the land, and metres ahead at such a moment.
func view_place(part: float) -> Vector3:
	return _was.lerp(Vector3(x, over, ahead), part)


## Depth and vault at such a moment.
func view_rider(part: float) -> Vector2:
	return _was_on.lerp(Vector2(depth, vault), part)


## The rider went through the small balloon.
func call_down(rider: SlopeRider) -> void:
	way = -1.0 if rider.x > _terrain.path_x(rider.distance) else 1.0
	vault = 0.0
	depth = LADDER
	burning = false
	swing = Vector2.ZERO
	_wants_down = false
	_come(0.0, rider)
	side = 0.0
	rise = 0.0
	_remember()
	_go(Phase.CALL)


## Climb down now, or let go of the ladder.
func ask_jump() -> void:
	_wants_down = may_let_go()


## While the rider is on the snow. Call it after the rider has moved.
func follow(delta: float, rider: SlopeRider) -> void:
	_begin_step(delta)
	if phase == Phase.CALL:
		_come(delta, rider)
		if time >= CALL_SECONDS:
			_go(Phase.REACH)
	elif phase == Phase.REACH:
		_offer(delta, rider)


## Moves the rider and the balloon.
func step(delta: float, rider: SlopeRider) -> void:
	_begin_step(delta)
	var before: float = rider.y
	rider.distance += rider.forward_speed * delta
	match phase:
		Phase.CLIMB:
			_climb(delta, rider)
		Phase.FLY:
			_fly(delta, rider)
		Phase.DOWN:
			_come_down(delta, rider)
		Phase.JUMP:
			_fall(delta, rider)
	if is_on():
		rider.climb = (rider.y - before) / delta


## Call instead of step() after the landing. Sets the speed of the ride.
func step_landing(delta: float, rider: SlopeRider) -> void:
	_begin_step(delta)
	var fast: float = minf(maxf(PlaneRide.GOOD_SPEED, rider.cruise()), rider.top_speed())
	rider.forward_speed = move_toward(rider.forward_speed, fast if is_good_landing else PlaneRide.DEEP_SPEED, (17.0 if is_good_landing else PlaneRide.DEEP_DRAG) * delta)
	if time >= PlaneRide.LAND_SECONDS:
		_go(Phase.NONE)


## Height of the floor of the basket in the world.
func floor_y(rider: SlopeRider) -> float:
	return _terrain.lie(rider.distance + ahead) + over


## Where the rider will touch the snow, when letting go now: x, distance, and 1 for a good landing.
func forecast(rider: SlopeRider) -> Vector3:
	var at: Vector3 = Vector3(rider.x, rider.y - _terrain.lie(rider.distance), rider.distance)
	var speed: Vector3 = Vector3(rider.side_velocity, rise, rider.forward_speed)
	if phase == Phase.DOWN:
		at.x += swing.x
		speed = Vector3(swing.y, JUMP_UP, rider.forward_speed)
	for i: int in 80:
		speed.x = _steered(at.x, at.z, speed.x, 0.0, 5.0, 0.5, 14.0, FORECAST_STEP, speed.z)
		speed.y -= GRAVITY * FORECAST_STEP
		at += speed * FORECAST_STEP
		# The real steps are finer, so the rider falls a little less far in the same time.
		at.y += 0.5 * GRAVITY * FORECAST_STEP * (FORECAST_STEP - 1.0 / 60.0)
		if _terrain.lie(at.z) + at.y <= _terrain.height(at.x, at.z):
			break
	return Vector3(at.x, at.z, float(absf(_terrain.off_middle(at.x, at.z)) < PlaneRide.GOOD_WITHIN))


## Places in the sky for the coins of a flight that begins now: metres along, height above the lie of the land, and
## metres beside the path. They go up and down, so that the burner has something to do.
func sky_line(rider: SlopeRider, count: int) -> PackedVector3Array:
	var found: PackedVector3Array = []
	var speed: float = _tuning.balloon_speed
	var gap: float = maxf(4.0, speed * (fly_seconds - 3.0) / count)
	for i: int in count:
		var beyond: float = 44.0 + i * gap
		var along: float = rider.distance + beyond
		var height: float = maxf(42.0 + 5.0 * sin(beyond * 0.53 / speed - 0.9), least(along, 0.0, speed) + 1.0)
		# The first ones hang where a balloon that burns from the start comes by.
		found.append(Vector3(along, minf(height, over + 0.94 * RISE * beyond / speed), 7.0 * sin(beyond * 0.65 / speed) * way))
	return found


## The floor may not be lower than this above the lie of the land here, or the balloon would touch something soon.
## "hangs" is how far the ladder and the rider reach down.
func least(distance: float, hangs: float, speed: float) -> float:
	var result: float = -100.0
	for thing: Vector3 in over_the_path(_terrain, distance - HALF, distance + SEES):
		var to: float = maxf(0.0, thing.x - HALF - distance)
		var at: float = clampf(distance, thing.x, thing.y)
		var top: float = _terrain.height(_terrain.path_x(at), at) - _terrain.lie(at) + thing.z + CLEAR + hangs
		# Close by, a thing further up the slope is higher.
		top += maxf(0.0, _terrain.lie(at) - _terrain.lie(distance)) * smoothstep(40.0, HALF, absf(at - distance))
		result = maxf(result, top - HURRY * maxf(0.0, to / speed - EARLY))
	return result


## True when a balloon can stay as low as "low" from here to there, also with what comes after that.
static func is_free_way(terrain: SlopeTerrain, from: float, until: float, low: float, hangs: float, speed: float) -> bool:
	for thing: Vector3 in over_the_path(terrain, from - HALF, until + 400.0):
		if thing.x - HALF < until + ((thing.z + CLEAR + hangs - low) / HURRY + EARLY) * speed:
			return false
	return true


## Everything that hangs over the path between two places: where it begins and ends, and how high it is above the ice.
static func over_the_path(terrain: SlopeTerrain, from: float, to: float) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for n: int in range(maxi(0, floori((from - Route.FIRST) / Route.PERIOD) - 1), floori((to - Route.FIRST) / Route.PERIOD) + 2):
		for thing: Vector3 in [
			Vector3(Route.middle(0, n) - Route.STRINGS, Route.middle(0, n) + Route.STRINGS, STRINGS_TOP),
			Vector3(Route.middle(1, n) + Route.BRIDGE - 3.0, Route.middle(1, n) + Route.BRIDGE + 3.0, BRIDGE_TOP),
			Vector3(Route.middle(3, n) - Route.STRINGS, Route.middle(3, n) + Route.STRINGS, STRINGS_TOP),
		]:
			if thing.y > from and thing.x < to:
				found.append(thing)
	for n: int in range(maxi(0, floori((from - ObstacleLayout.FIRST) / Scenery.ARCH_SPACING) - 1), maxi(0, floori((to - ObstacleLayout.FIRST) / Scenery.ARCH_SPACING)) + 1):
		var arch: float = Scenery.arch_at(terrain, n)
		if arch + 6.0 > from and arch - 6.0 < to:
			found.append(Vector3(arch - 6.0, arch + 6.0, ARCH_TOP))
	return found


func _go(next: Phase) -> void:
	phase = next
	time = 0.0
	changed.emit(next)


func _begin_step(delta: float) -> void:
	_delta = delta
	time += delta
	_remember()


func _remember() -> void:
	_was = Vector3(x, over, ahead)
	_was_on = Vector2(depth, vault)


## Height above the lie of the land for a floor that is "high" above the snow here. The balloon is too big to follow
## every small hill, so it takes the middle of them, over "span" metres.
func _low(distance: float, high: float, span: float = 28.0) -> float:
	var ground: float = 0.0
	for i: int in 5:
		var at: float = distance + (i - 2) * 0.25 * span
		ground += (_terrain.height(_terrain.path_x(at), at) - _terrain.lie(at)) * 0.2
	return ground + high


## Down out of the sky, from far ahead and from one side. It slows down over the path.
func _come(delta: float, rider: SlopeRider) -> void:
	var part: float = clampf(time / CALL_SECONDS, 0.0, 1.0)
	var left: float = pow(1.0 - part, 2.2)
	ahead = LEAD + 125.0 * left
	var at: float = rider.distance + ahead
	var goal: Vector2 = Vector2(_terrain.path_x(at) + way * 30.0 * left, maxf(_low(at, LOW) + 36.0 * pow(1.0 - part, 1.7) - sin(PI * smoothstep(0.72, 1.0, part)), least(at, 0.0, rider.forward_speed)))
	if delta > 0.0:
		side = (goal.x - x) / delta
		rise = (goal.y - over) / delta
	x = goal.x
	over = goal.y
	burning = part > 0.5 and part < 0.9


## The ladder swings over the path. When the rider comes behind it, the two come together.
func _offer(delta: float, rider: SlopeRider) -> void:
	var at: float = rider.distance + ahead
	var goal: float = lerpf(_terrain.path_x(at) + WANDER * sin(time * 0.62) * way, rider.x, smoothstep(HELP_FROM, HELP_FULL, time))
	var help: float = smoothstep(HELP_FROM, HELP_FULL, time)
	side += ((goal - x) * 3.0 + rider.side_velocity * help - side) * (1.0 - exp(-lerpf(3.0, 7.0, help) * delta))
	x += side * delta
	# The lowest rung also comes to a rider in a hollow, but the basket stays off the hill.
	var low: float = _low(at + rider.forward_speed * LAG, LOW)
	var down: float = minf(low, maxf(rider.y + LADDER - RIM + 0.4, _terrain.height(x, at) + 3.5) - _terrain.lie(at))
	_float_to(maxf(lerpf(low, down, help), least(at, 0.0, rider.forward_speed)), 7.0, 0.35, delta)
	var close: bool = absf(rider.x - x) < NEAR_X
	ahead = move_toward(ahead, CLOSE if close else LEAD, (5.0 if close else 4.0) * delta)
	burning = sin(time * 1.9) > 0.75
	var rung: float = floor_y(rider) + RIM - LADDER
	# After a while a higher leap will do too.
	var leap: float = clampf(1.5 * (time - HELP_FULL), 0.0, 6.0)
	if ahead - HOLD < 2.0 and absf(rider.x - x) < REACH_X and rung - rider.y < REACH_Y + leap and rider.y < floor_y(rider) + 3.0 + leap:
		# The leap goes to where the feet are a metre up the ladder, or to its end.
		depth = clampf(floor_y(rider) + RIM - rider.y - 1.0, TOP + GAP, LADDER + 0.5)
		vault = 0.0
		_was_on = Vector2(depth, vault)
		_off = Vector2(rider.x - x, rider.y - (floor_y(rider) + RIM - depth))
		_off_speed = Vector2(rider.side_velocity - side, rider.climb - rise - _terrain.lie_slope(at) * rider.forward_speed)
		rider.leave_ground()
		_go(Phase.CLIMB)


func _climb(delta: float, rider: SlopeRider) -> void:
	_drift(delta, rider, 4.0, 0.7, 12.0)
	ahead = lerpf(ahead, HOLD + 0.3, 1.0 - exp(-3.0 * delta))
	rider.forward_speed = move_toward(rider.forward_speed, _tuning.balloon_low_speed, 4.0 * delta)
	var must: float = least(rider.distance + ahead, maxf(0.0, depth - RIM) * (1.0 - vault), _speed(rider))
	# Snow that comes up under the feet sends the balloon up too.
	var hill: float = -100.0
	for to: float in [5.0, 13.0, 23.0, 34.0]:
		hill = maxf(hill, _terrain.height(rider.x, rider.distance + to) - _terrain.lie(rider.distance + to) + maxf(FEET + depth - RIM, BASKET))
	_float(clampf(maxf((must - over) * 0.9, (hill - over) * 2.5), 1.9 if time > 0.9 else 0.0, HURRY + 2.0), 0.8 if over > hill else 0.3, delta)
	burning = rise > 3.0 or (time > 0.7 and fmod(time, 1.6) < 0.95)
	if time > HOP:
		depth = maxf(TOP, depth - CLIMB_SPEED * smoothstep(0.0, 0.4, time - HOP) * delta)
	if depth <= TOP:
		vault = minf(1.0, vault + delta / VAULT_SECONDS)
	_put_rider(rider)
	if vault >= 1.0:
		_plan(rider.distance)
		_go(Phase.FLY)


func _fly(delta: float, rider: SlopeRider) -> void:
	_drift(delta, rider, 10.0, 0.75, 15.0)
	ahead = lerpf(ahead, HOLD + 0.3, 1.0 - exp(-3.0 * delta))
	rider.forward_speed = move_toward(rider.forward_speed, _tuning.balloon_speed, 5.0 * delta)
	var must: float = least(rider.distance + ahead, 0.0, _speed(rider))
	var low: float = maxf(FLOOR, must)
	burning = (rider.rising or over < low) and over < maxf(ROOF, low + 2.0)
	_float((HURRY + 2.0 if over < must else RISE) if burning else 0.0 if over < low else SINK, 0.95, delta)
	_put_rider(rider)
	if time >= fly_seconds:
		hang = 0.0
		_go(Phase.DOWN)


## It sinks over the path, and the rider climbs over the rim and down the ladder.
func _come_down(delta: float, rider: SlopeRider) -> void:
	_drift(delta, rider, 7.0, 0.6, 9.0)
	rider.forward_speed = move_toward(rider.forward_speed, _tuning.balloon_low_speed, 3.0 * delta)
	var at: float = rider.distance + ahead
	# After the rider has climbed out, the balloon stays low until the end: the way was free.
	var must: float = least(at, 0.0, rider.forward_speed) if vault >= 1.0 else -100.0
	var goal: float = maxf(_low(at + rider.forward_speed * LAG, DROP, 68.0), must)
	if vault < 1.0:
		# Over a hill or a ramp the feet on the ladder need room.
		for to: float in [0.0, 12.0, 24.0, 36.0, 48.0, 60.0, 72.0]:
			goal = maxf(goal, _terrain.height(rider.x, rider.distance + to) - _terrain.lie(rider.distance + to) + 6.0 * FEET + LADDER_END)
	_float_to(goal, 12.0, 0.5, delta)
	burning = rise > 2.0 or (over < goal + 5.0 and fmod(time, 1.7) < 0.8)
	if vault > 0.0:
		# Nobody climbs out while something is in the way.
		if time > DROP_SECONDS and over < goal + 12.0 and (vault < 1.0 or over_the_path(_terrain, at - HALF, at + CLIMB_OUT).is_empty()):
			vault = maxf(0.0, vault - delta / VAULT_SECONDS)
		depth = TOP
	else:
		depth = minf(END, depth + CLIMB_SPEED * 1.2 * delta)
		if depth >= END:
			hang += delta
	_put_rider(rider)
	if may_let_go() and (hang > HANG_SECONDS or _wants_down):
		_let_go(rider)


## The rider flies on from the real place on the swinging ladder, with the speed of the swing.
func _let_go(rider: SlopeRider) -> void:
	rider.x += swing.x
	rider.side_velocity = swing.y
	over = rider.y - _terrain.lie(rider.distance)
	rise = JUMP_UP
	ahead = 0.0
	_go(Phase.JUMP)


## From here on "over" and "rise" are those of the rider. The balloon goes its own way.
func _fall(delta: float, rider: SlopeRider) -> void:
	rider.side_velocity = _steered(rider.x, rider.distance, rider.side_velocity, rider.steer, 5.0, 0.5, 14.0, delta, rider.forward_speed)
	rider.x += rider.side_velocity * delta
	rise -= GRAVITY * delta
	over += rise * delta
	rider.y = _terrain.lie(rider.distance) + over
	var ground: float = _terrain.height(rider.x, rider.distance)
	if rider.y > ground:
		return
	rider.y = ground
	is_good_landing = absf(_terrain.off_middle(rider.x, rider.distance)) < PlaneRide.GOOD_WITHIN
	_go(Phase.LAND)
	rider.touch_down(6.0 if is_good_landing else 9.5)


func _put_rider(rider: SlopeRider) -> void:
	var left: float = 1.0 - smoothstep(0.0, HOP, time) if phase == Phase.CLIMB else 0.0
	var off: Vector2 = (_off + _off_speed * time) * left
	rider.x = x + off.x
	rider.side_velocity = side
	var snow: float = _terrain.height(rider.x, rider.distance)
	if vault <= 0.0:
		# Feet do not go through the snow: the rider climbs out of its way.
		var room: float = depth
		for to: float in [0.0, 5.0, 11.0]:
			room = minf(room, _terrain.lie(rider.distance + to) + over + RIM - FEET - _terrain.height(rider.x, rider.distance + to))
		depth = move_toward(depth, maxf(TOP, room), 6.0 * _delta)
	var ladder: float = floor_y(rider) + RIM - depth
	rider.y = maxf(snow, lerpf(ladder, floor_y(rider), smoothstep(0.0, 1.0, vault)) + off.y)


func _drift(delta: float, rider: SlopeRider, reach: float, answer: float, room: float) -> void:
	side = _steered(x, rider.distance, side, rider.steer, reach, answer, room, delta, rider.forward_speed)
	x += side * delta


func _speed(rider: SlopeRider) -> float:
	return maxf(rider.forward_speed, _tuning.balloon_speed)


## A new sideways speed at "fast" metres a second. It follows the bends of the path, and the edges push back softly.
func _steered(at_x: float, distance: float, speed: float, steer: float, reach: float, answer: float, room: float, delta: float, fast: float) -> float:
	var middle: float = _terrain.path_x(distance)
	var bend: float = (_terrain.path_x(distance + 1.0) - middle) * fast if phase != Phase.JUMP else 0.0
	var off: float = at_x - middle
	var wanted: float = clampf(steer, -1.0, 1.0) * reach + bend - signf(off) * maxf(0.0, absf(off) - room) * 5.0
	return lerpf(speed, wanted, 1.0 - exp(-delta / answer))


## Hot air answers slowly: the balloon never stops or starts at once.
func _float(speed: float, answer: float, delta: float) -> void:
	rise = lerpf(rise, speed, 1.0 - exp(-delta / answer))
	over += rise * delta


func _float_to(height: float, most: float, answer: float, delta: float) -> void:
	_float(clampf((height - over) * 1.6, -most, most), answer, delta)


## The flight begins here. It ends where nothing hangs over the way down, and best where no ramp is either.
func _plan(from: float) -> void:
	var speed: float = _tuning.balloon_speed
	fly_seconds = _tuning.balloon_seconds
	var free: float = best_shift(_terrain, from + fly_seconds * speed, speed, plane)
	if absf(free) <= LONGEST:
		fly_seconds += free


## The same as "shift_for", with the plane out of the way and no ramp at the landing if that is possible.
static func best_shift(terrain: SlopeTerrain, usual: float, speed: float, plane_at: float) -> float:
	for no_ramps: bool in [true, false]:
		var free: float = shift_for(terrain, usual, speed, no_ramps, plane_at)
		if absf(free) <= LONGEST:
			return free
	return shift_for(terrain, usual, speed, false)


## How many seconds later than usual, or below 0 earlier, a flight should end that would end here. INF without a place.
static func shift_for(terrain: SlopeTerrain, usual: float, speed: float, no_ramps: bool, plane_at: float = INF) -> float:
	for i: int in roundi(LONGEST * 4.0):
		# 0, 0.5 s later, 0.25 s earlier, 1 s later and so on. No flight is much shorter than usual.
		var shift: float = ceilf(i * 0.5) * (0.5 if i % 2 == 1 else -0.25)
		var end: float = usual + shift * speed
		if plane_at > end + PLANE_FROM and plane_at < end + PLANE_UNTIL:
			continue
		if over_the_path(terrain, end + DOWN_FROM, end + DOWN_UNTIL).is_empty() and is_free_way(terrain, end + DOWN_FROM, end + CLIMBS_OUT, DROP, 0.0, speed) and not (no_ramps and has_ramp(terrain, end + LAND_FROM, end + LAND_UNTIL)):
			return shift
	return INF


static func has_ramp(terrain: SlopeTerrain, from: float, to: float) -> bool:
	for cell: int in range(floori(from / SlopeTerrain.KICKER_CELL), floori(to / SlopeTerrain.KICKER_CELL) + 1):
		var jump: Vector3 = terrain.kicker(cell)
		if jump.z > 0.0 and jump.x < to and jump.x + SlopeTerrain.KICKER_LENGTH > from:
			return true
	return false
