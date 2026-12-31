class_name SlopeCamera
extends Camera3D
## High, trailing camera. The rider stays on the part of the screen that the player steers to: sideways, the camera
## moves only while the rider moves, and never slides over by itself to put the rider back in the middle.

const MAX_RISE: float = 3.0
## The rider may leave the middle by this share of half the screen, and by this many metres.
## A tall phone screen shows only a few metres to each side, so there the camera has to stay closer.
const ROOM_SHARE: float = 0.35
const ROOM_METRES: float = 5.0

## Two views of the rider who looks back at an avalanche: first from ahead, with the snow behind, then close, on the
## face. Degrees round the rider (0 is behind), metres away, metres up, height and metres back of the point in the
## middle, and the lens.
const WIDE_SHOT: Array[float] = [142.0, 8.0, 2.4, 3.4, 4.0, 66.0]
const FACE_SHOT: Array[float] = [50.0, 6.2, 2.0, 1.95, 0.0, 48.0]
## The parts of the fright when the camera leaves, goes on to the face, and goes back.
const WIDE_FROM: float = 0.0
const FACE_FROM: float = 0.42
const BACK_FROM: float = 0.88
## The rider with the sled, from the snow to the ears, in metres, and how far the home view may step back for them.
const RIDER_TALL: float = 3.3
const RIDER_MIDDLE: float = 1.3
const MOST_BACK: float = 5.0
## The northern lights: low behind the rider with the whole sky ahead, then round to the face.
const SKY_SHOT: Array[float] = [2.0, 8.2, 0.7, 5.0, 0.0, 66.0]
const AWE_SHOT: Array[float] = [158.0, 6.0, 0.7, 3.3, 0.0, 62.0]
const SKY_FROM: float = 0.03
const AWE_FROM: float = 0.44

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
## Degrees up and to the side that keep a fallen rider in sight beside the results. Set by the interface.
var result_turn: Vector2 = Vector2.ZERO

var _x: float
## Where the rider was in the last picture.
var _rider_x: float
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
## 1 while an avalanche chases: the camera steps back to show more of it.
var _chase: float = 0.0
var _turned: Vector2 = Vector2.ZERO
var _clock: float = 0.0
## 1 on the home screen, 0 while riding.
var _home: float = 1.0
var _fov: float
## How much of the picture is the look at the frightened rider, and that view.
var _shot_part: SoftValue = SoftValue.new()
var _shot: Array[SoftValue] = []


func _ready() -> void:
	_x = run.rider.x
	_rider_x = _x
	_y = run.rider.y
	_fov = run.tuning.fov_min - 14.0
	fov = _fov
	for value: float in FACE_SHOT:
		_shot.append(SoftValue.new(value))
	run.boosted.connect(func() -> void: _kick = 1.0)
	run.rider.crashed.connect(func() -> void: _shake = 1.0)
	run.rider.landed.connect(func(impact: float, _seconds: float) -> void:
		_dip_speed -= minf(impact, 16.0) * (0.14 if Settings.calm else 0.42))


## Fits the rider between two heights of the home screen, for example a logo and the buttons.
## 0 is the top of the screen and 1 the bottom.
func frame_home(from: float, to: float) -> void:
	var pitch: float = deg_to_rad(-home_pitch_degrees)
	var seen: float = 2.0 * tan(deg_to_rad(run.tuning.fov_min - 14.0) * 0.5)
	var far: float = RIDER_TALL / (seen * maxf(to - from, 0.05))
	home_back = clampf(far - home_offset.z, 0.0, MOST_BACK)
	far = home_offset.z + home_back
	var above_middle: float = (RIDER_MIDDLE - home_offset.y) * cos(pitch) + far * sin(pitch)
	home_shift = Vector2(0.0, above_middle - (0.5 - (from + to) * 0.5) * seen * far)


func _process(delta: float) -> void:
	if _clock == 0.0:
		# The first picture already stands where it should.
		_shift = home_shift
		_back = home_back
	_clock += delta
	var rider: SlopeRider = run.rider
	var ground: float = run.terrain.height(run.view_x, run.view_distance)
	# In the air, stay between the rider and the snow so that both remain in view.
	var middle_y: float = lerpf(run.view_y, ground, 0.3)
	_x = follow(_x, _rider_x, run.view_x, room(_half_width()))
	_rider_x = run.view_x
	_y = lerpf(_y, middle_y, 1.0 - exp(-9.0 * delta))
	# On big jumps, rise with the rider so that they never leave the top of the screen.
	_y = maxf(_y, run.view_y - MAX_RISE)
	_roll = lerpf(_roll, -run.view_side / run.tuning.side_speed * (0.0 if Settings.calm else 0.045), 1.0 - exp(-6.0 * delta))
	_kick = move_toward(_kick, 0.0, delta / 1.1)
	_fly = lerpf(_fly, 1.0 if rider.jet_left > 0.0 else 0.0, 1.0 - exp(-2.2 * delta))
	# Look down into the valleys and up at the mountains, but far less than they tilt. Otherwise steep looks flat.
	var climb: float = (run.terrain.mountain(run.view_distance + 45.0) - run.terrain.mountain(run.view_distance - 5.0)) / 50.0
	_steep = lerpf(_steep, climb, 1.0 - exp(-3.0 * delta))
	_shake = move_toward(_shake, 0.0, delta / 0.45)
	_chase = lerpf(_chase, 1.0 if run.avalanche.is_on() else 0.0, 1.0 - exp(-2.0 * delta))
	var tremble: float = 0.0
	if not Settings.calm:
		tremble = _shake * _shake * 0.35 + 0.05 * _chase * (1.0 - clampf(run.avalanche.gap / Avalanche.START_GAP, 0.0, 1.0))
	# A damped spring for landings, stepped finely so that slow frames stay stable.
	var steps: int = maxi(1, ceili(delta / 0.01))
	for i: int in steps:
		_dip_speed += (-_dip * 150.0 - _dip_speed * 15.0) * delta / steps
		_dip += _dip_speed * delta / steps
	# Never let a hill come between the camera and the rider.
	var floor_y: float = run.terrain.height(_x, run.view_distance - offset.z) + 3.0
	var pull: float = 1.0 + 0.16 * run.pace + 0.10 * _kick + 0.20 * _chase
	var wants_home: float = 1.0 if run.state == SlopeRun.State.HOME else 0.0
	_home = lerpf(_home, wants_home, 1.0 - exp(-5.5 * delta))
	position = Vector3(_x, maxf(_y + (offset.y + 0.6 * _fly) * pull + _dip, floor_y), offset.z * pull)
	position += Vector3(sin(_clock * 71.0), cos(_clock * 83.0), 0.0) * tremble
	rotation = Vector3(deg_to_rad(pitch_degrees + 14.0 * _steep + 3.0 * _fly), 0.0, _roll)
	var turn: Vector2 = result_turn
	if turn != Vector2.ZERO and run.fallen > 0.0:
		# The rider lies where the fall ended, which can be far to one side.
		turn.y -= rad_to_deg(atan2(run.fallen_spots.x - position.x, position.z + run.fallen_spots.y))
	_turned = _turned.lerp(turn, 1.0 - exp(-4.0 * delta))
	rotation += Vector3(deg_to_rad(_turned.x), deg_to_rad(_turned.y), 0.0)
	position = position.lerp(Vector3(run.view_x, run.view_y, 0.0) + home_offset + Vector3(0.0, 0.0, _back), _home)
	rotation.x = lerpf(rotation.x, deg_to_rad(home_pitch_degrees), _home)
	_back = lerpf(_back, home_back, 1.0 - exp(-9.0 * delta))
	_shift = _shift.lerp(home_shift, 1.0 - exp(-9.0 * delta))
	h_offset = _shift.x * _home
	v_offset = _shift.y * _home
	var wanted: float = lerpf(run.tuning.fov_min, run.tuning.fov_max, run.pace) - 14.0 * (1.0 - run.slow.scale) + 7.0 * _kick - 14.0 * _home
	_fov = lerpf(_fov, wanted, 1.0 - exp(-5.0 * delta))
	fov = _fov
	_show_fright(delta)


## 1 on an upright phone, 0 on a wide screen.
func _tallness() -> float:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return 1.0 - smoothstep(0.6, 1.2, screen.x / maxf(screen.y, 1.0))


## Swings round to the rider who looks back at the avalanche or up at the sky, and behind the rider again.
func _show_fright(delta: float) -> void:
	var part: float = run.avalanche.fright_part()
	var wants: bool = run.avalanche.is_fright() and part > WIDE_FROM and part < BACK_FROM and not Settings.calm
	var goal: Array[float] = WIDE_SHOT if part < FACE_FROM else FACE_SHOT
	var share_rate: float = 8.0
	var rate: float = 9.0
	if run.wonder.is_on() and not run.avalanche.is_on():
		part = run.wonder.part()
		wants = part > SKY_FROM and part < Wonder.BACK and not Settings.calm
		goal = SKY_SHOT if part < AWE_FROM else AWE_SHOT
		share_rate = 6.0
		rate = 4.2
		if _shot_part.value < 0.001:
			for i: int in _shot.size():
				_shot[i] = SoftValue.new(SKY_SHOT[i])
	_shot_part.follow(1.0 if wants else 0.0, share_rate, delta)
	if wants:
		for i: int in _shot.size():
			_shot[i].follow(goal[i], rate, delta)
	var share: float = _shot_part.value
	if share < 0.0005:
		return
	var middle: Vector3 = Vector3(run.view_x, run.view_y, 0.0)
	var from: Vector3 = position - middle
	var aim: Vector3 = position - basis.z * 15.0
	var roll: float = rotation.z
	# A tall screen shows little to the sides, so there the camera stays further away, and the snow comes from right
	# behind the rider.
	var tall: float = _tallness()
	var far: float = _shot[1].value * (1.0 + 0.30 * tall)
	# From ahead, the camera looks back along the valley, which winds.
	var back: float = atan2(run.terrain.path_x(run.view_distance - 50.0) - run.view_x, 50.0) * smoothstep(60.0, 140.0, _shot[0].value)
	var turn: float = atan2(from.x, from.z) * (1.0 - share) + (deg_to_rad(_shot[0].value * (1.0 + 0.17 * tall)) + back) * share
	far = lerpf(Vector2(from.x, from.z).length(), far, share)
	var place: Vector3 = middle + Vector3(sin(turn) * far, lerpf(from.y, _shot[2].value, share), cos(turn) * far)
	place.y = maxf(place.y, run.terrain.height(place.x, run.view_distance - place.z) + 0.9)
	# The snow comes from uphill, so look up with the slope.
	var uphill: float = run.terrain.height(run.view_x, run.view_distance - 40.0) - run.terrain.height(run.view_x, run.view_distance)
	var look: Vector3 = middle + Vector3(0.0, _shot[3].value + uphill * _shot[4].value / 40.0, _shot[4].value * (1.0 - 0.7 * tall))
	look_at_from_position(place, aim.lerp(look, share))
	rotate_object_local(Vector3.BACK, roll * (1.0 - share))
	fov = lerpf(fov, _shot[5].value, share)


## Metres that the rider may be away from the middle of the screen.
static func room(half_width: float) -> float:
	return clampf(half_width * ROOM_SHARE, 0.5, ROOM_METRES)


## The camera's new sideways place after the rider moved. It takes a growing share of a move outwards, all of it at
## the end of the room, and none of a move back in. A rider who holds a line leaves the camera where it is.
static func follow(camera: float, from: float, to: float, space: float) -> float:
	var moved: float = to - from
	var out: float = clampf((from - camera) / space * signf(moved), 0.0, 1.0)
	return clampf(camera + moved * out * out, to - space, to + space)


## Metres that the screen shows to each side of the rider.
func _half_width() -> float:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return tan(deg_to_rad(fov) * 0.5) * offset.length() * screen.x / maxf(screen.y, 1.0)
