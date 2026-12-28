class_name SlopeCamera
extends Camera3D
## High, trailing camera. It lags a little behind every move, which is what makes the ride feel smooth.

const MAX_RISE: float = 3.0
## At full side speed the rider may leave the middle by this share of half the screen, and by this many metres.
## A tall phone screen shows only a few metres to each side, so there the camera has to stay closer.
const LAG_SHARE: float = 0.24
const LAG_METRES: float = 2.6

@export var run: SlopeRun
@export var offset: Vector3 = Vector3(0.0, 7.4, 13.5)
@export var pitch_degrees: float = -20.0
## Close view for the home and shop screens.
@export var home_offset: Vector3 = Vector3(0.0, 2.5, 8.8)
@export var home_pitch_degrees: float = -9.0

## Moves the rider up or left on screen to make room for a panel. Set by the interface.
var home_shift: Vector2 = Vector2.ZERO
## Extra metres away from the rider, for the shop.
var home_back: float = 0.0

var _x: float
var _y: float
var _roll: float = 0.0
var _kick: float = 0.0
var _shift: Vector2 = Vector2.ZERO
var _back: float = 0.0
var _fly: float = 0.0
var _steep: float = 0.0
var _dip: float = 0.0
var _dip_speed: float = 0.0
var _shake: float = 0.0
var _clock: float = 0.0
## 1 on the home screen, 0 while riding.
var _home: float = 1.0


func _ready() -> void:
	_x = run.rider.x
	_y = run.rider.y
	fov = run.tuning.fov_min - 14.0
	run.boosted.connect(func() -> void: _kick = 1.0)
	run.rider.crashed.connect(func() -> void: _shake = 1.0)
	run.rider.landed.connect(func(impact: float, _seconds: float) -> void:
		_dip_speed -= minf(impact, 16.0) * 0.42)


func _process(delta: float) -> void:
	_clock += delta
	var rider: SlopeRider = run.rider
	var ground: float = run.terrain.height(run.view_x, run.view_distance)
	# In the air, stay between the rider and the snow so that both remain in view.
	var follow: float = lerpf(run.view_y, ground, 0.3)
	_x = lerpf(_x, run.view_x, 1.0 - exp(-follow_rate(_half_width(), run.tuning.side_speed) * delta))
	_y = lerpf(_y, follow, 1.0 - exp(-9.0 * delta))
	# On big jumps, rise with the rider so that they never leave the top of the screen.
	_y = maxf(_y, run.view_y - MAX_RISE)
	_roll = lerpf(_roll, -run.view_side / run.tuning.side_speed * 0.045, 1.0 - exp(-6.0 * delta))
	_kick = move_toward(_kick, 0.0, delta / 1.1)
	_fly = lerpf(_fly, 1.0 if rider.jet_left > 0.0 else 0.0, 1.0 - exp(-2.2 * delta))
	# Look down into the valleys and up at the mountains.
	var climb: float = (run.terrain.mountain(run.view_distance + 45.0) - run.terrain.mountain(run.view_distance - 5.0)) / 50.0
	_steep = lerpf(_steep, climb, 1.0 - exp(-3.0 * delta))
	_shake = move_toward(_shake, 0.0, delta / 0.45)
	# A damped spring for landings, stepped finely so that slow frames stay stable.
	var steps: int = maxi(1, ceili(delta / 0.01))
	for i: int in steps:
		_dip_speed += (-_dip * 150.0 - _dip_speed * 15.0) * delta / steps
		_dip += _dip_speed * delta / steps
	# Never let a hill come between the camera and the rider.
	var floor_y: float = run.terrain.height(_x, run.view_distance - offset.z) + 3.0
	var pull: float = 1.0 + 0.16 * run.pace + 0.10 * _kick
	var wants_home: float = 1.0 if run.state == SlopeRun.State.HOME else 0.0
	_home = lerpf(_home, wants_home, 1.0 - exp(-5.5 * delta))
	position = Vector3(_x, maxf(_y + (offset.y + 0.6 * _fly) * pull + _dip, floor_y), offset.z * pull)
	position += Vector3(sin(_clock * 71.0), cos(_clock * 83.0), 0.0) * _shake * _shake * 0.35
	rotation = Vector3(deg_to_rad(pitch_degrees + 26.0 * _steep + 3.0 * _fly), 0.0, _roll)
	position = position.lerp(Vector3(run.view_x, run.view_y, 0.0) + home_offset + Vector3(0.0, 0.0, _back), _home)
	rotation.x = lerpf(rotation.x, deg_to_rad(home_pitch_degrees), _home)
	_back = lerpf(_back, home_back, 1.0 - exp(-9.0 * delta))
	_shift = _shift.lerp(home_shift, 1.0 - exp(-9.0 * delta))
	h_offset = _shift.x * _home
	v_offset = _shift.y * _home
	var wanted: float = lerpf(run.tuning.fov_min, run.tuning.fov_max, run.pace) - 14.0 * (1.0 - run.slow.scale) + 7.0 * _kick - 14.0 * _home
	fov = lerpf(fov, wanted, 1.0 - exp(-5.0 * delta))


## How quickly the camera follows sideways, per second. Following at this rate lags by side_speed / rate metres.
static func follow_rate(half_width: float, side_speed: float) -> float:
	return side_speed / clampf(half_width * LAG_SHARE, 0.5, LAG_METRES)


## Metres that the screen shows to each side of the rider.
func _half_width() -> float:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return tan(deg_to_rad(fov) * 0.5) * offset.length() * screen.x / maxf(screen.y, 1.0)
