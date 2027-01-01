class_name PlaneView
extends Node3D
## Shows the aeroplane from waiting on the path until it flies home alone, its smoke, the flags beside the run and the
## landing place, the ring where the rider will come down, and what happens to the parachute after the landing.
## RiderView puts the rider into the seat and holds the parachute. In the scene this node comes before the snow and the
## rider, so that both find everything in its place.

const Phase = PlaneRide.Phase

## On its skis and the small ski at the tail, the nose points up by this much.
const TAIL_DOWN: float = 0.17
const SHOWN_AHEAD: float = 330.0
## Seconds that the plane is seen flying home, and the parachute lying in the snow.
const HOME_SECONDS: float = 9.0
const FREED_SECONDS: float = 2.6
const RUN_FLAGS: int = 12
const LANDING_FLAGS: int = 14
const RUN_WIDTH: float = 9.6
const LANDING_WIDTH: float = 8.2

@export var run: SlopeRun

var chute: Parachute
var model: PlaneModel
## How the full roll moves the plane, for the camera: turn round its body, metres up, and how much of it, 0 to 1.
var spin_turn: float = 0.0
var spin_up: float = 0.0
var spin_much: float = 0.0
## 1 when the plane is close, for the sound.
var near: float = 0.0
## Seconds since the plane is alone, or below 0.
var home_time: float = -1.0

var _smoke: PlaneSmoke = PlaneSmoke.new()
var _trails: WingTrails = WingTrails.new()
var _landing: LandingPlace
var _flags_at: float = -1.0
var _clock: float = 0.0
var _phase: Phase = Phase.NONE
## The place of the rider beside the middle of the plane when both begin to run.
var _aside: float = 0.0
## Height of the skis over the rider's own, which fades after the take-off.
var _above: float = 0.0
var _pitch: SoftValue = SoftValue.new()
var _yaw: SoftValue = SoftValue.new()
var _roll: SoftValue = SoftValue.new()
var _ailerons: SoftValue = SoftValue.new()
var _elevator: SoftValue = SoftValue.new()
var _rudder: SoftValue = SoftValue.new()
## The plane alone: x, height over the lie of the land, distance. And its speed.
var _home: Vector3
var _home_speed: float = 0.0
var _seen_distance: float = 0.0
var _freed: float = -1.0
var _freed_at: Vector3
var _freed_turn: Quaternion
var _first_frames: int = 4


func _ready() -> void:
	model = PlaneModel.new()
	chute = Parachute.new()
	_landing = LandingPlace.new(run, RUN_FLAGS + LANDING_FLAGS)
	for part: Node3D in [model, chute, _smoke, _trails, _landing]:
		add_child(part)
	_seen_distance = run.view_distance


func _process(delta: float) -> void:
	_clock += delta
	if _first_frames > 0:
		_first_frames -= 1
		_warm_up()
		if _first_frames > 0:
			return
		_trails.visible = false
	var ride: PlaneRide = run.rider.plane
	var time: float = ride.view_time(Engine.get_physics_interpolation_fraction())
	if ride.phase != _phase:
		_begin(ride)
	spin_much = 0.0
	spin_up = 0.0
	spin_turn = 0.0
	match ride.phase:
		Phase.BOARD:
			_wait_for_rider(delta, ride, time)
		Phase.ROLL:
			_run(delta, ride, time)
		Phase.FLY:
			_fly(delta, ride, time)
		_:
			if home_time >= 0.0:
				_fly_home(delta)
			else:
				_wait(delta)
	model.turn(delta)
	_smoke.step(delta, model.transform, run.view_distance)
	var strength: float = 0.0
	if ride.phase == Phase.FLY and not Settings.calm:
		strength = maxf(smoothstep(0.0, 0.35, spin_much), 0.35 * smoothstep(0.5, 1.0, ride.hard / PlaneRide.HARD_SECONDS))
	var camera: Camera3D = get_viewport().get_camera_3d()
	_trails.step(delta, model.transform, run.view_distance - _seen_distance, strength, camera.global_position if camera != null else Vector3.ZERO)
	_seen_distance = run.view_distance
	_landing.show_ring(delta, ride.forecast, 0.0 if not ride.is_falling() else smoothstep(1.2, 1.8, time) if ride.phase == Phase.JUMP else 1.0)
	_landing.show_flags(delta)
	_leave_chute(delta, ride)
	_cast_shadow(ride)


## The place of the rider's root in the cockpit, and of the ride that hangs under the plane.
func seat() -> Transform3D:
	return Transform3D(model.basis, model.transform * PlaneModel.SEAT)


func belly() -> Transform3D:
	return Transform3D(model.basis, model.transform * PlaneModel.BELLY)


## Everything is drawn a few times, tiny, while loading. Otherwise the first time would stop the picture for a moment.
func _warm_up() -> void:
	var place: Vector3 = Vector3(run.view_x, run.view_y + 1.0, 0.0)
	var tiny: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), place)
	model.power = 0.5
	model.turn(0.0)
	chute.fly(tiny, 0.0, 1.0, Vector2.ZERO)
	model.transform = tiny
	_landing.warm_up(tiny)
	_smoke.warm_up(place - Vector3(0.0, 0.0, run.view_distance))
	_smoke.step(0.0, tiny, run.view_distance)
	_trails.warm_up(place)


## What starts with each part of the flight.
func _begin(ride: PlaneRide) -> void:
	var before: Phase = _phase
	_phase = ride.phase
	match _phase:
		Phase.BOARD:
			home_time = -1.0
			_freed = -1.0
			model.wait(false)
		Phase.ROLL:
			_aside = run.terrain.path_x(run.view_distance + 1.0) - run.view_x
		Phase.JUMP:
			home_time = 0.0
			var place: Vector3 = model.transform * PlaneModel.SKI
			_home = Vector3(place.x, place.y - run.terrain.lie(run.view_distance - place.z), run.view_distance - place.z)
			_home_speed = run.rider.forward_speed
			_yaw = SoftValue.new(_yaw.value)
			var end: Vector3 = ride.forecast(run.rider)
			_landing.begin(end)
			_landing.put_flags(RUN_FLAGS, LANDING_FLAGS, end.y - 32.0, LANDING_WIDTH)
		Phase.LAND:
			if before == Phase.CHUTE:
				_freed = 0.0
				_freed_at = Vector3(0.0, chute.position.y - run.terrain.height(run.view_x, run.view_distance), 0.0)
				_freed_turn = chute.basis.get_rotation_quaternion()


## It stands on the path with its engine running.
func _wait(delta: float) -> void:
	var spot: Vector3 = run.planes.spot
	var ahead: float = spot.z - run.view_distance
	model.visible = ahead > -14.0 and ahead < SHOWN_AHEAD
	near = clampf(1.0 - absf(ahead) / 110.0, 0.0, 1.0) if model.visible else 0.0
	_smoke.rate = 0.0
	if not model.visible:
		return
	if _flags_at != spot.z:
		_flags_at = spot.z
		_landing.put_flags(0, RUN_FLAGS, spot.z - 6.0, RUN_WIDTH)
	model.wait(true)
	model.power = lerpf(model.power, 0.34, 1.0 - exp(-4.0 * delta))
	_smoke.dark = 0.3
	_smoke.thick = 0.42
	_smoke.pace = 0.0
	_smoke.climb = 0.0
	_smoke.flying = false
	_smoke.rate = 15.0 if near > 0.0 else 0.0
	_stand_on_snow(spot.z)
	# The engine shakes it a little, and the wind plays with the rudder.
	model.position.y += 0.012 * sin(_clock * 41.0)
	model.steer(0.0, 0.15 * sin(_clock * 2.2), 0.5 * sin(_clock * 1.54))


func _stand_on_snow(distance: float) -> void:
	var x: float = run.terrain.path_x(distance)
	var pitch: float = atan(run.terrain.slope_forward(x, distance)) + TAIL_DOWN
	var yaw: float = -atan(run.terrain.path_x(distance + 1.0) - x)
	_pitch = SoftValue.new(pitch)
	_yaw = SoftValue.new(yaw)
	_roll = SoftValue.new()
	model.stand(Vector3(x, run.terrain.height(x, distance), run.view_distance - distance), pitch, yaw, 0.0)


## The rider leaps into the seat while the plane begins to move.
func _wait_for_rider(delta: float, ride: PlaneRide, time: float) -> void:
	var part: float = clampf(time / ride.board_seconds, 0.0, 1.0)
	model.visible = true
	near = 1.0
	_stand_on_snow(run.view_distance + ride.lead(time) + 1.0 * part)
	model.power = lerpf(model.power, lerpf(0.35, 1.0, part), 1.0 - exp(-4.0 * delta))
	model.steer(0.0, 0.0, 0.0)
	# A black cough when the engine gets going.
	_smoke.rate = lerpf(16.0, 80.0, part)
	_smoke.dark = 0.4 + 0.6 * smoothstep(0.1, 0.4, part) * (1.0 - smoothstep(0.8, 1.0, part))
	_smoke.thick = 0.6
	_smoke.pace = run.rider.forward_speed * part


## Over the snow: it gets faster, lifts its tail, and at the end its nose.
func _run(delta: float, _ride: PlaneRide, time: float) -> void:
	var rider: SlopeRider = run.rider
	var fast: float = maxf(rider.forward_speed, 1.0)
	near = 1.0
	model.power = lerpf(model.power, 1.0, 1.0 - exp(-5.0 * delta))
	_aside *= exp(-4.0 * delta)
	var x: float = run.view_x + _aside
	var over: float = run.view_y - run.terrain.height(run.view_x, run.view_distance)
	var ground: float = run.terrain.height(x, run.view_distance + 1.0)
	var y: float = lerpf(ground, run.view_y, smoothstep(0.0, 0.6, over)) + 0.03 * absf(sin(_clock * 21.0))
	_above = y - run.view_y
	var pitch: float = atan(rider.climb / fast) + TAIL_DOWN * (1.0 - smoothstep(0.5, 1.5, time)) + 0.16 * smoothstep(PlaneRide.ROLL_SECONDS - 0.35, PlaneRide.ROLL_SECONDS, time)
	_stand(delta, Vector3(x, y, -1.0), pitch, -run.view_side * 0.012 + 0.012 * sin(_clock * 17.0))
	model.steer(_ailerons.follow(rider.steer, 12.0, delta), _elevator.follow(0.7 if time < 1.0 else 0.9 if time > 2.2 else -0.3, 9.0, delta), _rudder.follow(rider.steer * 0.8, 9.0, delta))
	_smoke.rate = 80.0
	_smoke.dark = lerpf(0.9, 0.5, smoothstep(0.0, 1.8, time))
	_smoke.thick = 0.55
	_smoke.pace = fast
	_smoke.climb = rider.climb
	_smoke.flying = time > 1.5


func _fly(delta: float, ride: PlaneRide, time: float) -> void:
	var rider: SlopeRider = run.rider
	var fast: float = maxf(rider.forward_speed, 1.0)
	near = 1.0
	model.power = lerpf(model.power, 1.0, 1.0 - exp(-5.0 * delta))
	_aside *= exp(-4.0 * delta)
	_above *= exp(-2.5 * delta)
	# Two rocks of the wings say goodbye before the jump.
	var left: float = ride.fly_seconds - time
	var goodbye: float = 0.42 * sin((1.7 - left) / 1.7 * TAU * 2.0) * smoothstep(1.7, 1.5, left) * smoothstep(0.0, 0.25, left)
	var pitch: float = clampf(atan(rider.climb / fast), -0.45, 0.45) + 0.05 + 0.10 * (1.0 - smoothstep(0.0, 1.6, time))
	var roll: float = -run.view_side * 0.045 * lerpf(0.25, 1.0, smoothstep(0.6, 2.6, time)) * (1.0 + 0.55 * ride.hard / PlaneRide.HARD_SECONDS) + goodbye
	var y: float = run.view_y + _above + 0.12 * sin(_clock * 1.7) * smoothstep(1.0, 3.0, time)
	_stand(delta, Vector3(run.view_x + _aside, y, -1.0), pitch, roll)
	if ride.spin > 0.0:
		_turn_over(ride, fast)
	model.steer(_ailerons.follow(clampf(rider.steer * 1.1 - roll * 0.5 + ride.spin_way * 1.6 * spin_much, -1.0, 1.0), 12.0, delta),
		_elevator.follow(clampf((run.tuning.plane_height - ride.over) * 0.06 - ride.rise * 0.12 + absf(roll) * 0.3, -1.0, 1.0), 9.0, delta),
		_rudder.follow(rider.steer * 0.8, 9.0, delta))
	_smoke.rate = 72.0
	_smoke.dark = 0.35 + 0.35 * spin_much
	_smoke.thick = 0.46 + 0.14 * spin_much
	_smoke.pace = fast
	_smoke.climb = rider.climb
	_smoke.flying = true


## The full roll: once round, on the path of a small corkscrew. It turns round its own body, not round its skis.
func _turn_over(ride: PlaneRide, fast: float) -> void:
	var part: float = ride.view_spin(Engine.get_physics_interpolation_fraction())
	var way: float = ride.spin_way
	var round_: float = TAU * part * part * (3.0 - 2.0 * part)
	var speed: float = TAU * 6.0 * part * (1.0 - part) / PlaneRide.SPIN_SECONDS
	spin_much = sin(PI * part)
	spin_turn = -way * round_
	spin_up = 1.4 * (1.0 - cos(round_))
	model.position += Vector3(-way * 0.9 * sin(round_), spin_up, 0.0)
	model.basis = Basis.from_euler(Vector3(_pitch.value + atan(1.4 * sin(round_) * speed / fast), _yaw.value + atan(way * 0.9 * cos(round_) * speed / fast), _roll.value + spin_turn))


func _stand(delta: float, place: Vector3, pitch: float, roll: float) -> void:
	var yaw: float = -atan(run.view_side / maxf(run.rider.forward_speed, 1.0)) * 0.75
	model.stand(place, _pitch.follow(pitch, 11.0, delta), _yaw.follow(yaw, 7.0, delta), _roll.follow(roll, 8.0, delta))


## Alone, it climbs away over the ridge to the left.
func _fly_home(delta: float) -> void:
	home_time += delta
	_home_speed = lerpf(_home_speed, run.tuning.plane_speed, 1.0 - exp(-delta))
	var bend: float = run.terrain.path_x(_home.z + 1.0) - run.terrain.path_x(_home.z)
	var yaw: float = 0.34 * smoothstep(0.5, 3.2, home_time) - atan(bend) * (1.0 - smoothstep(0.5, 3.2, home_time))
	_home += Vector3(-sin(yaw) * _home_speed, lerpf(-2.5, 11.0, smoothstep(0.3, 2.2, home_time)), cos(yaw) * _home_speed) * delta
	var lie: float = run.terrain.lie(_home.z)
	var y: float = maxf(lie + _home.y, run.terrain.height(_home.x, _home.z) + 9.0 * smoothstep(1.0, 3.0, home_time))
	var ahead: float = _home.z - run.view_distance
	near = clampf(1.0 - ahead / 130.0, 0.0, 1.0)
	model.stand(Vector3(_home.x, y, -ahead),
		_pitch.follow(atan(run.terrain.lie_slope(_home.z)) * 0.7 + 0.22 * smoothstep(0.6, 2.2, home_time), 11.0, delta), _yaw.follow(yaw, 7.0, delta),
		_roll.follow(0.55 * smoothstep(0.2, 1.1, home_time) * (1.0 - smoothstep(2.6, 4.2, home_time)), 8.0, delta))
	model.steer(0.0, 0.1, 0.0)
	model.visible = ahead < 420.0
	_smoke.rate = 60.0 if near > 0.0 else 0.0
	_smoke.dark = 0.35
	_smoke.thick = 0.5
	_smoke.pace = _home_speed
	_smoke.climb = 0.0
	if home_time > HOME_SECONDS or not model.visible:
		home_time = -1.0


## After the landing the wind takes the parachute to the side and lays it on the snow, well away from the camera.
func _leave_chute(delta: float, ride: PlaneRide) -> void:
	if _freed < 0.0:
		chute.visible = ride.phase == Phase.CHUTE or (ride.phase == Phase.JUMP and ride.time > PlaneRide.FALL_SECONDS - 0.3)
		return
	_freed += delta
	chute.visible = _freed < FREED_SECONDS
	if not chute.visible:
		_freed = -1.0
		return
	var down: float = smoothstep(0.0, 1.0, _freed)
	_freed_at.x += ride.wind * 19.0 * smoothstep(0.0, 0.25, _freed) * (1.0 - smoothstep(0.7, 1.4, _freed)) * delta
	_freed_at.z += run.rider.forward_speed * smoothstep(0.1, 1.2, _freed) * delta
	var x: float = run.view_x + _freed_at.x
	var place: Vector3 = Vector3(x, run.terrain.height(x, run.view_distance - _freed_at.z) + lerpf(_freed_at.y, -Parachute.HANG * 0.55, down), _freed_at.z)
	chute.fly(Transform3D(Basis(_freed_turn.slerp(Quaternion(Vector3.BACK, -ride.wind * 0.75), down)), place), delta, lerpf(1.0, 0.62, down), Vector2.ZERO, down)


## The shadow of the plane, or of the cloth. The snow draws it.
func _cast_shadow(ride: PlaneRide) -> void:
	run.shade = Vector4.ZERO
	var place: Vector3
	if ride.phase == Phase.CHUTE:
		var high: float = maxf(0.0, run.view_y - run.terrain.height(run.view_x, run.view_distance))
		place = Vector3(run.view_x, run.view_y + 5.0 * high / (high + 4.0), 0.0)
		run.shape = Vector4(4.6, 1.5, 0.01, 0.01)
	elif model.visible:
		place = model.position - Vector3(0.0, 1.8, 0.0)
		run.shape = Vector4(maxf(0.9, 6.2 * absf(cos(spin_turn))), 1.1, 0.85, 4.7)
	else:
		return
	var lift: float = maxf(0.0, place.y - run.terrain.height(place.x, run.view_distance - place.z))
	run.shade = Vector4(place.x + 0.45 * lift, -place.z + 0.36 * lift, 0.40 / (1.0 + 0.025 * lift), 0.10 + minf(0.55, lift * 0.02))
