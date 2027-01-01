class_name SlopeRider
extends RefCounted
## Gliding, free steering, hills and airtime. Pure rules with no nodes, so tests and bots can run it.

signal launched
signal landed(impact: float, air_seconds: float)
## Hit a tree or a rock: the rider falls off and the run is over.
signal crashed
signal jet_started

## Climb speed over the surface, in m/s, that counts as a launch.
const LAUNCH_MARGIN: float = 0.12

var distance: float = 0.0
var x: float = 0.0
var y: float = 0.0
var side_velocity: float = 0.0
var climb: float = 0.0
var grounded: bool = true
var air_seconds: float = 0.0
var total_air_seconds: float = 0.0
var forward_speed: float = 0.0
## 0 on snow to 1 on ice. 0 in the air.
var on_ice: float = 0.0
var finished: bool = false
var has_crashed: bool = false
## Which way the rider is thrown: -1 left, 1 right.
var crash_side: float = 1.0
var elapsed: float = 0.0
## Seconds of jetpack left. The rider flies while this is above 0.
var jet_left: float = 0.0
## The aeroplane and the parachute.
var plane: PlaneRide
## The hot air balloon and its ladder.
var balloon: BalloonRide
## Makes extra speed last longer. Comes from the ride and its upgrades.
var glide: float = 1.0
## Extra cruising speed in m/s, from Rush.
var extra_speed: float = 0.0
## Faster by this share, also at the top speed, while running from an avalanche.
var hurry: float = 0.0
## Input: -1 full left to 1 full right.
var steer: float = 0.0
var diving: bool = false
## Input: burn, so that the balloon rises.
var rising: bool = false
## Input: slow down. Only works on the snow.
var braking: bool = false
## How hard the brake grips, 0 to 1.
var brake: float = 0.0
## Input: push harder and go faster. Only works on the snow.
var sprinting: bool = false
## Extra speed in m/s from the player's own pushing.
var effort: float = 0.0

var _tuning: Tuning
var _terrain: SlopeTerrain
var _start_left: float = 0.0
var _power: float = 1.0
## Follows on_ice softly, so that crossing the edge of the ice is not a jerk.
var _ice_part: float = 0.0
## Seconds left of the push that a short press gives.
var _push_left: float = 0.0
## Sideways push in m/s each second, and how quickly the ride answers. Both change softly.
var _push: float = 0.0
var _answer: float = 0.0


func _init(tuning: Tuning, terrain: SlopeTerrain) -> void:
	_tuning = tuning
	_terrain = terrain
	plane = PlaneRide.new(tuning, terrain)
	balloon = BalloonRide.new(tuning, terrain)
	x = terrain.path_x(0.0)
	y = terrain.height(x, 0.0)


## Rolls off gently. Power is the ride's speed strength, and sets how fast the start gets.
func start(power: float) -> void:
	forward_speed = _tuning.roll_speed
	_power = 1.0 + (power - 1.0) * _tuning.power_share
	_start_left = _tuning.start_seconds


func step(delta: float) -> void:
	if finished:
		return
	elapsed += delta
	if plane.is_on():
		plane.step(delta, self)
		return
	if balloon.is_on():
		balloon.step(delta, self)
		return
	_step_speed(delta)
	_step_side(delta)
	distance += forward_speed * delta
	if jet_left > 0.0:
		_step_jet(delta)
	else:
		_step_height(delta)
	if balloon.is_called():
		balloon.follow(delta, self)


## In the air by jetpack, aeroplane, parachute or balloon. A jump does not count.
func is_flying() -> bool:
	return jet_left > 0.0 or plane.is_on() or balloon.is_on()


## A flight has begun, is about to begin or has just ended, so no other one may start.
func is_taken() -> bool:
	return is_flying() or balloon.is_safe()


## The rider climbs into the plane that waits at "spot".
func board(spot: Vector3) -> void:
	if finished or is_flying():
		return
	_rest_legs()
	_start_left = 0.0
	plane.begin(self, spot)


## The big balloon comes down to the rider.
func call_balloon() -> void:
	if finished or is_taken():
		return
	_start_left = 0.0
	balloon.call_down(self)


func hop() -> bool:
	if not grounded or finished:
		return false
	climb = maxf(climb, 0.0) + _tuning.hop_speed
	leave_ground()
	return true


## A short press: one push, even when the key is let go at once.
func push() -> void:
	if grounded and not finished:
		_push_left = _tuning.push_seconds


## The player is making the rider push.
func is_pushing() -> bool:
	return sprinting or _push_left > 0.0


## The speed that the ride always returns to. It only ever grows during a run, apart from the player's own pushing.
func cruise() -> float:
	_ice_part = lerpf(_ice_part, on_ice, 0.03) if grounded else _ice_part
	return minf(plain_cruise() * (1.0 + hurry) + _tuning.ice_speed * _ice_part + extra_speed + effort, top_speed())


func top_speed() -> float:
	return _tuning.speed_cap * (1.0 + hurry)


## The cruising speed on snow, with no help from ice, Rush or fear.
func plain_cruise() -> float:
	return lerpf(_tuning.cruise_speed, _tuning.cruise_speed_late, smoothstep(0.0, _tuning.grow_seconds, elapsed)) * _power


func boost() -> void:
	forward_speed = minf(forward_speed + _tuning.pad_boost, top_speed())


func start_jet() -> void:
	if finished:
		return
	jet_left = _tuning.jet_seconds
	_start_left = 0.0
	if grounded:
		leave_ground()
	jet_started.emit()


## Seconds until the rider touches the snow, looking up to 4 s ahead.
func air_time_left() -> float:
	if grounded or is_flying():
		return 0.0
	var fall: float = _gravity() * (_tuning.dive_gravity if diving else 1.0)
	var t: float = 0.0
	while t < 4.0:
		t += 0.05
		if y + climb * t - 0.5 * fall * t * t < _terrain.height(x, distance + forward_speed * t):
			break
	return t


func crash(side: float = 1.0) -> void:
	if finished:
		return
	crash_side = side
	finished = true
	has_crashed = true
	crashed.emit()


func _step_jet(delta: float) -> void:
	jet_left -= delta
	# A soft spring up to the flying height. The wanted climb already includes the mountain's own slope.
	var follow: float = (_terrain.cruise(distance + 1.0) - _terrain.cruise(distance)) * forward_speed
	var wanted: float = clampf((_terrain.cruise(distance) - y) * 2.2, -20.0, 24.0) + follow
	climb = lerpf(climb, wanted, 1.0 - exp(-5.0 * delta))
	y = maxf(y + climb * delta, _terrain.height(x, distance) + 0.5)
	if jet_left <= 0.0:
		jet_left = 0.0
		air_seconds = 0.0


func _step_speed(delta: float) -> void:
	if jet_left > 0.0:
		_rest_legs()
		forward_speed = move_toward(forward_speed, maxf(_tuning.jet_speed, forward_speed), _tuning.jet_push * delta)
		return
	on_ice = _terrain.ice(x, distance) if grounded else 0.0
	if plane.phase == PlaneRide.Phase.LAND:
		plane.step_landing(delta, self)
		return
	if balloon.phase == BalloonRide.Phase.LAND:
		balloon.step_landing(delta, self)
		return
	brake = move_toward(brake, 1.0, delta / _tuning.brake_ease) if braking and grounded else 0.0
	var gained: float = 0.0
	if brake > 0.0:
		effort = 0.0
		_push_left = 0.0
	elif grounded:
		# In the air there is nothing to push against, so the speed from before is kept.
		var working: bool = is_pushing()
		var before: float = effort
		effort = move_toward(effort, _tuning.push_speed if working else 0.0, (_tuning.push_gain if working else _tuning.push_fade) * delta)
		gained = maxf(0.0, effort - before)
		if working:
			# Pushing also ends the slow start.
			_start_left = 0.0
		_push_left = maxf(0.0, _push_left - delta)
	var goal: float = cruise()
	# A push adds its speed at once, also when a hill has made the ride faster than cruising. Tapping again and again
	# cannot pile it up, because it stops one push above the cruising speed.
	forward_speed = minf(forward_speed + gained, maxf(forward_speed, minf(goal + _tuning.push_speed, top_speed())))
	if brake > 0.0:
		_start_left = 0.0
		if forward_speed < _tuning.brake_speed:
			forward_speed = minf(_tuning.brake_speed, forward_speed + _tuning.catch_up * delta)
		else:
			forward_speed -= minf(_tuning.brake_push, (forward_speed - _tuning.brake_speed) * 3.0) * brake * delta
		return
	if _start_left > 0.0:
		_start_left -= delta
		var part: float = 1.0 - maxf(_start_left, 0.0) / _tuning.start_seconds
		forward_speed = lerpf(_tuning.roll_speed, goal, smoothstep(0.0, 1.0, part))
		return
	if forward_speed < goal:
		forward_speed = minf(goal, forward_speed + _tuning.catch_up * delta)
	else:
		forward_speed = lerpf(forward_speed, goal, 1.0 - exp(-delta / (_tuning.fade_seconds * glide)))
	if grounded:
		forward_speed += maxf(0.0, -_terrain.slope_forward(x, distance)) * _tuning.downhill_pull * delta
	forward_speed = minf(forward_speed, top_speed())


func _step_side(delta: float) -> void:
	var response: float = lerpf(_tuning.steer_response, _tuning.ice_steer_response, on_ice) if grounded else _tuning.jet_steer_response if jet_left > 0.0 else _tuning.air_steer_response
	_answer = lerpf(_answer, response, 1.0 - exp(-delta / 0.12)) if _answer > 0.0 else response
	# Steering fades out as the sled comes to rest.
	var reach: float = _tuning.side_speed * smoothstep(0.0, 13.0, forward_speed)
	var wanted: float = clampf(steer, -1.0, 1.0) * reach
	# The banks at the edges push back, so the rider curves away from them.
	var off: float = _terrain.off_middle(x, distance)
	var over: float = maxf(0.0, absf(off) - Route.width(distance) + 3.0)
	wanted -= signf(off) * over * 6.0
	_push = lerpf(_push, (wanted - side_velocity) / _answer, 1.0 - exp(-delta / _tuning.steer_ease))
	side_velocity += _push * delta
	x += side_velocity * delta


func _step_height(delta: float) -> void:
	var ground: float = _terrain.height(x, distance)
	climb -= _gravity() * (_tuning.dive_gravity if diving and not grounded else 1.0) * delta
	y += climb * delta
	var surface_climb: float = _terrain.slope_forward(x, distance) * forward_speed + _terrain.slope_side(x, distance) * side_velocity
	# Leave the snow when it drops away faster than the rider falls. Comparing heights is not
	# enough: over one short step the gap is only millimetres, and hills would never launch.
	var lifting: bool = climb > surface_climb + LAUNCH_MARGIN and y > ground if grounded else y > ground
	if lifting:
		if grounded:
			leave_ground()
		air_seconds += delta
		total_air_seconds += delta
		return
	var impact: float = maxf(0.0, surface_climb - climb)
	y = ground
	climb = surface_climb
	if not grounded:
		grounded = true
		landed.emit(impact, air_seconds)


func _gravity() -> float:
	return _tuning.gravity * pow(maxf(1.0, forward_speed / _tuning.gravity_speed), _tuning.gravity_speed_power)


func leave_ground() -> void:
	grounded = false
	air_seconds = 0.0
	launched.emit()


## The end of a flight puts the rider down. It counts as a short jump, not as a long one.
func touch_down(impact: float) -> void:
	grounded = true
	climb = _terrain.slope_forward(x, distance) * forward_speed
	landed.emit(impact, 0.3)


## In the air there is no ice, no brake and nothing to push against.
func _rest_legs() -> void:
	on_ice = 0.0
	brake = 0.0
	effort = 0.0
	_push_left = 0.0
