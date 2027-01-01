class_name BalloonView
extends Node3D
## Shows the small balloon that is tied to the ice, the big one that it calls, its rope ladder, the flags and the ring
## where the rider will come down. RiderView puts the rider onto the ladder and into the basket. In the scene this node
## comes before the snow and the rider, so that both find everything in its place.

const Phase = BalloonRide.Phase

const SMALL: float = 0.155
const SMALL_SHOWN: float = 260.0
## Seconds that it is seen flying up as a signal.
const SIGNAL_SECONDS: float = 4.5
## Seconds after the call until the ladder is thrown, and how long before the end of the way down.
const THROW_AT: float = 3.7
const THROW_BEFORE: float = 1.7
## Seconds to haul the ladder in.
const HAUL_SECONDS: float = 2.4
## Where the ladder is tied to the rim.
const TOP: Vector3 = Vector3(0.0, BalloonRide.RIM + 0.06, BalloonRide.HOLD)
## After the jump it is shown until it is this far behind the rider, or this many seconds.
const GONE_BEHIND: float = 60.0
const GONE_SECONDS: float = 12.0
const FLAGS: int = 14
const FLAG_WIDTH: float = 8.2
const CORD: ArrayMesh = preload("res://items/models/balloon_cord.res")
const PEG: ArrayMesh = preload("res://items/models/balloon_peg.res")

@export var run: SlopeRun

var model: BalloonModel
var ladder: RopeLadder
## The flame, 0 to 1, and 1 when the balloon is close, for the sound.
var burn: float = 0.0
var near: float = 0.0
## How fast the balloon is pushed to the side. What hangs under it swings the other way.
var push: float = 0.0
## Seconds since the balloon is alone, or below 0.
var home_time: float = -1.0

var _small: BalloonModel
var _peg: MeshInstance3D
var _tether: MeshInstance3D
var _landing: LandingPlace
var _clock: float = 0.0
var _phase: Phase = Phase.NONE
var _out: float = 0.0
var _side: float = 0.0
var _hang: SoftValue = SoftValue.new()
var _lean_side: SoftValue = SoftValue.new()
var _lean_back: SoftValue = SoftValue.new()
var _tip: SoftValue = SoftValue.new()
## The balloon alone: x, height over the lie of the land, distance. And its speed.
var _home: Vector3
var _home_speed: Vector3
## Where the small one is tied that is shown now, and how far it is above the ice.
var _spot: Vector3
var _tied: float
## The small one after it was taken: seconds, x, height over the lie of the land, metres ahead, and how fast it rises.
var _signal_time: float = -1.0
var _signal: Vector3
var _signal_rise: float = 0.0
var _first_frames: int = 4


func _ready() -> void:
	model = BalloonModel.new()
	_small = BalloonModel.new(SMALL)
	ladder = RopeLadder.new(run)
	_landing = LandingPlace.new(run, FLAGS)
	for part: Node3D in [model, _small, ladder, _landing]:
		add_child(part)
	_peg = ItemLook.add(self, PEG, ItemLook.scenery())
	_tether = ItemLook.add(self, CORD, ItemLook.scenery())
	_take_spot()


func _process(delta: float) -> void:
	_clock += delta
	if _first_frames > 0:
		_first_frames -= 1
		_warm_up()
		if _first_frames > 0:
			return
	var ride: BalloonRide = run.rider.balloon
	var time: float = ride.view_time(Engine.get_physics_interpolation_fraction())
	if ride.phase != _phase:
		_begin(ride)
	var burning: bool = ride.burning
	if home_time >= 0.0:
		burning = home_time < 1.7 or fmod(home_time, 2.4) < 1.0
	burn = lerpf(burn, 1.0 if burning and ride.phase != Phase.NONE or home_time >= 0.0 and burning else 0.0, 1.0 - exp(-delta / (0.05 if burning else 0.09)))
	if _carries():
		_stand(delta, ride, time)
	elif home_time >= 0.0:
		_fly_home(delta)
	else:
		model.visible = false
	near = clampf(1.0 - (model.position - Vector3(run.view_x, run.view_y, 0.0)).length() / 90.0, 0.0, 1.0) if model.visible else 0.0
	_move_ladder(delta, ride, time)
	_show_small(delta)
	var shown: float = 0.0
	if ride.phase == Phase.DOWN and ride.vault <= 0.0:
		shown = smoothstep(5.0, 7.0, ride.depth)
	elif ride.phase == Phase.JUMP:
		shown = 1.0
	_landing.show_ring(delta, ride.forecast, shown)
	_landing.show_flags(delta)
	_cast_shadow()


## Everything is drawn a few times, tiny, while loading. Otherwise the first time would stop the picture for a moment.
func _warm_up() -> void:
	var place: Vector3 = Vector3(run.view_x, run.view_y + 1.0, 0.0)
	var tiny: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), place)
	for balloon: BalloonModel in [model, _small]:
		balloon.shown_size = 0.001 if _first_frames > 0 else 1.0
		balloon.stand(place, Basis.IDENTITY, Basis.IDENTITY, 0.5)
	ladder.step(0.0, place, 1.0 if _first_frames > 0 else 0.0, false, -1.0, Vector2.ZERO)
	ladder.scale = Vector3.ONE * (0.001 if _first_frames > 0 else 1.0)
	if _first_frames > 0:
		ladder.position = place
	_peg.transform = tiny
	_tether.transform = tiny
	_landing.warm_up(tiny)


## The balloon goes where the rules say.
func _carries() -> bool:
	return _phase >= Phase.CALL and _phase <= Phase.DOWN


## What starts with each part of the ride.
func _begin(ride: BalloonRide) -> void:
	_phase = ride.phase
	model.wait(not _carries())
	match _phase:
		Phase.CALL:
			home_time = -1.0
			_out = 0.0
			_side = 0.0
			for soft: SoftValue in [_hang, _lean_side, _lean_back, _tip]:
				soft.value = 0.0
				soft.speed = 0.0
			_signal_time = 0.0
			_signal = Vector3(_spot.x, _spot.y + _tied - run.terrain.lie(_spot.z), 0.0)
			_signal_rise = 3.0
		Phase.DOWN:
			_landing.begin(ride.forecast(run.rider))
		Phase.JUMP:
			home_time = 0.0
			var distance: float = run.view_distance - model.position.z
			_home = Vector3(model.position.x, model.position.y - run.terrain.lie(distance), distance)
			_home_speed = Vector3(ride.side, 0.0, run.rider.forward_speed)
			_landing.put_flags(0, FLAGS, ride.forecast(run.rider).y - 34.0, FLAG_WIDTH)


## Heavy and slow: the cloth leads, and the basket hangs under it like a pendulum.
func _stand(delta: float, ride: BalloonRide, time: float) -> void:
	var part: float = Engine.get_physics_interpolation_fraction()
	var place: Vector3 = ride.view_place(part)
	var on: Vector2 = ride.view_rider(part)
	push = clampf((ride.side - _side) / maxf(delta, 0.001), -12.0, 12.0) if time > 0.1 or _phase != Phase.CALL else 0.0
	_side = ride.side
	# The weight on the ladder tips the basket a little.
	var weight: float = 0.05 * (1.0 - on.y) if _phase == Phase.CLIMB or _phase == Phase.DOWN else 0.0
	_put_model(delta, Vector3(place.x, run.terrain.lie(run.view_distance + place.z) + place.y, -place.z), ride.side, 0.10 * (1.0 - time / BalloonRide.CALL_SECONDS) if _phase == Phase.CALL else 0.0, weight)
	model.visible = place.y < 130.0 and place.z < 400.0


func _put_model(delta: float, place: Vector3, side: float, back: float, weight: float) -> void:
	var hang: float = _hang.follow(clampf(push * 0.022, -0.16, 0.16) + 0.012 * sin(_clock * 1.1), 3.2, delta)
	var to_side: float = _lean_side.follow(clampf(-push * 0.020 - side * 0.004, -0.2, 0.2) + 0.014 * sin(_clock * 0.8), 2.2, delta)
	var to_back: float = _lean_back.follow(back + 0.012 * sin(_clock * 0.67 + 1.0), 2.0, delta)
	var tip: float = _tip.follow(weight, 4.0, delta)
	var flicker: float = burn * (0.86 + 0.14 * sin(_clock * 37.0) * sin(_clock * 23.0))
	model.stand(place, Basis.from_euler(Vector3(-tip, 0.05 * sin(_clock * 0.31), hang)), Basis.from_euler(Vector3(to_back + tip, 0.0, to_side - hang)), flicker)


## Lighter without the rider, it climbs away and stays behind.
func _fly_home(delta: float) -> void:
	home_time += delta
	push = 0.0
	_home_speed = Vector3(_home_speed.x * exp(-delta), lerpf(_home_speed.y, 6.5, 1.0 - exp(-delta / 0.9)), lerpf(_home_speed.z, 12.0, 1.0 - exp(-0.55 * delta)))
	_home += _home_speed * delta
	var ahead: float = _home.z - run.view_distance
	_put_model(delta, Vector3(_home.x, run.terrain.lie(_home.z) + _home.y, -ahead), _home_speed.x, 0.0, 0.0)
	model.visible = true
	if ahead < -GONE_BEHIND or home_time > GONE_SECONDS:
		home_time = -1.0


func _move_ladder(delta: float, ride: BalloonRide, time: float) -> void:
	var pulled: bool = false
	match _phase:
		Phase.CALL:
			_out = _fallen(time - THROW_AT)
		Phase.REACH, Phase.CLIMB:
			_out = 1.0
		Phase.DOWN:
			var loose: float = time - BalloonRide.DROP_SECONDS + THROW_BEFORE
			pulled = loose <= 0.0
			_out = maxf(0.0, _out - delta / HAUL_SECONDS) if pulled else maxf(_out if loose > 0.1 else 0.0, _fallen(loose))
		_:
			pulled = true
			_out = maxf(0.0, _out - delta / HAUL_SECONDS)
	if _out <= 0.0 and not ladder.visible:
		return
	var on: Vector2 = ride.view_rider(Engine.get_physics_interpolation_fraction())
	var holds: bool = _phase == Phase.CLIMB and time > BalloonRide.HOP * 0.8 and on.y < 0.3 or _phase == Phase.DOWN and on.y <= 0.0 and on.x > BalloonRide.TOP
	ladder.step(delta, model.transform * TOP, _out, pulled, maxf(0.4, on.x - BalloonRide.TOP) if holds else -1.0, Vector2(_side if _carries() else _home_speed.x, run.rider.forward_speed))
	ladder.visible = ladder.visible and model.visible


## How much of the ladder is out this long after it was thrown.
static func _fallen(seconds: float) -> float:
	return clampf(3.6 * seconds * maxf(0.0, seconds) / BalloonRide.LADDER, 0.0, 1.0)


func _take_spot() -> void:
	_spot = run.balloons.spot
	_tied = run.balloons.tied()


## It bobs over the ice on its rope. Once it is taken it shoots up into the sky.
func _show_small(delta: float) -> void:
	if _signal_time >= 0.0:
		_signal_time += delta
		_signal_rise += 16.0 * delta
		# At once ahead of the rider, so that it never flies up between them and the camera.
		_signal += Vector3(0.0, _signal_rise, 7.0 + 9.0 * _signal_time) * delta
		var up: Vector3 = Vector3(_signal.x + 0.5 * sin(_signal_time * 5.0), run.terrain.lie(run.view_distance + _signal.z) + _signal.y, -_signal.z)
		_small.wait(false)
		_small.stand(up, Basis.from_euler(Vector3(0.0, _signal_time * 1.4, 0.12 * sin(_signal_time * 7.0))), Basis.IDENTITY, 1.0)
		_small.visible = true
		_peg.visible = false
		_tether.visible = false
		if _signal_time > SIGNAL_SECONDS:
			_signal_time = -1.0
			_take_spot()
		return
	var ahead: float = _spot.z - run.view_distance
	if _spot != run.balloons.spot and ahead < -14.0:
		_take_spot()
		ahead = _spot.z - run.view_distance
	var shown: bool = ahead > -14.0 and ahead < SMALL_SHOWN
	_small.visible = shown
	_peg.visible = shown
	_tether.visible = shown
	if not shown:
		return
	var foot: Vector3 = Vector3(_spot.x, _spot.y, -ahead)
	var place: Vector3 = foot + Vector3(0.22 * sin(_clock * 0.9), _tied + 0.12 * sin(_clock * 2.1), 0.0)
	_small.wait(true)
	_small.stand(place, Basis.from_euler(Vector3(0.0, _clock * 0.5, 0.06 * sin(_clock * 1.3))), Basis(Vector3.BACK, 0.05 * sin(_clock * 1.3 + 1.0)), 1.0 if sin(_clock * 2.4) > 0.5 else 0.0)
	_peg.transform = Transform3D(Basis.IDENTITY, foot)
	stretch(_tether, foot + Vector3(-0.02, 0.35, 0.0), place, 0.03)


## Pulls a piece of rope from one place to the other.
static func stretch(cord: Node3D, from: Vector3, to: Vector3, thick: float) -> void:
	var way: Vector3 = to - from
	var far: float = maxf(way.length(), 0.001)
	cord.transform = Transform3D(Basis(Quaternion(Vector3.UP, way / far)).scaled_local(Vector3(thick, far, thick)), from)


## The round shadow of the cloth. The snow draws it, and only one at a time.
func _cast_shadow() -> void:
	var place: Vector3
	var wide: float = BalloonModel.WIDEST
	if model.visible:
		place = model.transform * BalloonModel.MIDDLE
	elif _small.visible and run.shade.z == 0.0:
		place = _small.transform * BalloonModel.MIDDLE
		wide *= SMALL
	else:
		return
	var lift: float = maxf(0.0, place.y - run.terrain.height(place.x, run.view_distance - place.z))
	run.shape = Vector4(wide, wide, 0.01, 0.01)
	run.shade = Vector4(place.x + 0.45 * lift, -place.z + 0.36 * lift, 0.36 / (1.0 + 0.008 * lift), 0.07 + minf(0.4, lift * 0.006))
