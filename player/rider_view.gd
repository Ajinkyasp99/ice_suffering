class_name RiderView
extends Node3D
## Draws the equipped character and ride, and animates them: home pose, ride, flight and wipeout.

@export var run: SlopeRun

## Seconds to lie down after picking up the jetpack, and to get back on the ride at the end.
const LIE_DOWN_SECONDS: float = 0.5
const GET_UP_SECONDS: float = 0.75

## Extra turn on the home and shop screens, set by dragging.
var turn_offset: float = 0.0

var _vehicle: Node3D
var _person: CharacterModel
var _person_root: Node3D
var _kind: StringName
var _shown: String = ""
var _yaw: float = PI
var _pitch: float = 0.0
var _bank: float = 0.0
var _air: float = 0.0
## Follows the ice softly: at the edge and at take-off it changes from one step to the next.
var _ice: float = 0.0
var _squash: float = 0.0
var _squash_speed: float = 0.0
var _pack: JetPack
var _fly: float = 0.0
## 0 riding, 1 lying in the air like a superhero, with the ride gone.
var _lie_part: float = 0.0
var _lie: float = 0.0
var _clock: float = 0.0
var _fall: float = -1.0
var _fall_speed: Vector3
var _stars: Node3D


func _ready() -> void:
	show_items(Profile.shared().ride(), Profile.shared().character())
	run.rider.landed.connect(func(impact: float, _seconds: float) -> void:
		_squash_speed -= clampf(impact * 0.5, 1.0, 7.0))
	run.rider.launched.connect(func() -> void: _squash_speed += 2.5)
	run.rider.crashed.connect(_start_fall)


## Rebuilds the models only when something really changed.
func show_items(ride: RideDef, character: CharacterDef) -> void:
	var key: String = "%s/%s" % [ride.id, character.id]
	if key == _shown:
		return
	_shown = key
	_kind = ride.kind
	for old: Node in [_vehicle, _person_root]:
		if old != null:
			old.queue_free()
	_vehicle = ShapeKit.group(self)
	RideModel.build(_vehicle, ride)
	_person_root = ShapeKit.group(self)
	_person = CharacterModel.new(_person_root, character, _kind)
	_pack = JetPack.new()
	_pack.visible = false
	_person.body.add_child(_pack)
	_pack.position = Vector3(0, 0.78, 0.62)
	_pack.scale = Vector3.ONE * 1.15
	_squash_speed = 3.0


func _process(delta: float) -> void:
	_clock += delta
	if _fall >= 0.0:
		_step_fall(delta)
		return
	var rider: SlopeRider = run.rider
	var riding: bool = run.state == SlopeRun.State.RIDING
	# Leans a little ahead of the turn, so that the body answers the finger at once.
	var lean: float = lerpf(run.view_side / run.tuning.side_speed, rider.steer, 0.35) if riding else 0.0
	_bank = lerpf(_bank, lean, 1.0 - exp(-20.0 * delta))
	var bank: float = _bank
	position = Vector3(run.view_x, run.view_y + 0.05, 0.0)

	var facing_home: float = PI + 0.42 + sin(_clock * 0.8) * 0.10 + turn_offset
	_yaw = lerp_angle(_yaw, facing_home if run.state == SlopeRun.State.HOME else 0.0, 1.0 - exp(-9.0 * delta))
	var climb: float = rider.climb / maxf(rider.forward_speed, 8.0) if riding else 0.0
	_pitch = lerpf(_pitch, atan(climb) * (0.6 if rider.jet_left > 0.0 else 1.0) * (1.0 if rider.grounded else 0.75), 1.0 - exp(-14.0 * delta))
	_air = lerpf(_air, 0.0 if rider.grounded else 1.0, 1.0 - exp(-10.0 * delta))
	var flying: bool = rider.jet_left > 0.0
	_fly = lerpf(_fly, 1.0 if flying else 0.0, 1.0 - exp(-7.0 * delta))
	# The ride comes back a moment before the engine stops, so it is there well before the landing.
	var before_lie: float = _lie_part
	_lie_part = move_toward(_lie_part, 1.0 if rider.jet_left > 0.45 else 0.0, delta / (LIE_DOWN_SECONDS if rider.jet_left > 0.45 else GET_UP_SECONDS))
	_lie = smoothstep(0.0, 1.0, _lie_part)
	if _lie_part >= 1.0 and before_lie < 1.0:
		Trace.write("ride away")
	elif _lie_part <= 0.0 and before_lie > 0.0:
		Trace.write("ride back")
	_pack.visible = _fly > 0.05
	_pack.burning = flying
	_pack.scale = Vector3.ONE * 1.15 * minf(1.0, _fly * 1.6 + 0.01)
	_place_vehicle()
	var flip: float = run.flips.view_turn(Engine.get_physics_interpolation_fraction())
	# Ice slides: the ride points further into the turn than it travels.
	_ice = lerpf(_ice, rider.on_ice, 1.0 - exp(-8.0 * delta))
	var drift: float = 1.0 + 0.55 * _ice
	rotation = Vector3(_pitch, _yaw - bank * 0.55 * drift, -bank * (0.5 + 0.35 * _fly))
	if flip != 0.0:
		# Turn around the middle of the body, not around the feet.
		var middle: Vector3 = Vector3(0.0, 1.25, 0.0)
		var before: Basis = basis
		rotation.x += flip
		position += before * middle - basis * middle

	var steps: int = maxi(1, ceili(delta / 0.01))
	for i: int in steps:
		_squash_speed += (-_squash * 260.0 - _squash_speed * 17.0) * delta / steps
		_squash += _squash_speed * delta / steps
	_pose(bank)


## The ride drops away and shrinks when the flight starts, and swings back up under the feet at the end.
func _place_vehicle() -> void:
	_vehicle.visible = _lie < 0.97
	_vehicle.position = Vector3(0.0, -2.2, 1.6) * _lie
	_vehicle.rotation = Vector3(0.9, 0.0, 0.5) * _lie
	_vehicle.scale = Vector3.ONE * maxf(1.0 - _lie, 0.02)
	for pole: Node3D in _person.poles:
		pole.visible = _vehicle.visible
		pole.scale = _vehicle.scale


## Body flat, face forward, one fist ahead and one arm back.
func _pose_flight(bank: float) -> void:
	var body: Node3D = _person.body
	var breathe: float = 0.05 * sin(_clock * 3.1)
	body.rotation = body.rotation.lerp(Vector3(-PI / 2 + 0.16 + breathe, 0.0, 0.0), _lie)
	# Turn around the middle of the body, not around the feet.
	var middle: Vector3 = Vector3(0.0, 0.8, 0.0)
	body.position = (middle - body.basis * middle) * _lie
	_person.head.rotation = _person.head.rotation.lerp(Vector3(1.15, -bank * 0.4, bank * 0.2), _lie)
	_person.arms[0].rotation = _person.arms[0].rotation.lerp(Vector3(0.12, 0.0, -0.28), _lie)
	_person.arms[1].rotation = _person.arms[1].rotation.lerp(Vector3(PI - 0.15, 0.0, 0.10), _lie)
	for i: int in 2:
		var kick: float = 0.10 * sin(_clock * 7.0 + PI * i)
		var straight: float = -PI / 2 if _person.sitting else 0.0
		_person.legs[i].rotation = Vector3((straight + kick) * _lie, 0.0, 0.0)
	# Tail and scarf stream out behind.
	if not _person.tail.is_empty():
		_person.tail[0].rotation.x += 1.05 * _lie
	_person.scarf[0].rotation.x += 1.0 * _lie


func _pose(bank: float) -> void:
	var tall: float = clampf(1.0 + _squash, 0.6, 1.3)
	var crouch: float = 0.10 * run.pace
	var sideways: float = 0.0
	match _kind:
		&"sled":
			_person_root.position = Vector3(0, 0.42, 0.25)
		&"board":
			_person_root.position = Vector3(0, 0.78 - crouch, 0)
			sideways = -1.05
		_:
			_person_root.position = Vector3(0, 0.78 - crouch, 0.05)
	var body: Node3D = _person.body
	body.scale = Vector3(2.0 - tall, tall, 2.0 - tall).lerp(Vector3.ONE, 0.25)
	body.rotation = Vector3(-0.20 - 0.14 * run.pace + 0.25 * _air, sideways, -bank * 0.35)
	_person.head.rotation = Vector3(0.12 + _pitch * 0.4, -sideways * 0.9 - bank * 0.35, bank * 0.25)
	var cheer: float = maxf(_air, 0.75 * maxf(0.0, sin(_clock * 2.2)) if run.state == SlopeRun.State.HOME else 0.0)
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var wave: float = sin(_clock * 16.0 + side) * 0.14 * _air
		var lift: float = cheer if _air > 0.05 or i == 1 else 0.0
		_person.arms[i].rotation = Vector3(-0.9 + 0.5 * lift, 0.0, side * (0.55 + 1.35 * lift + wave))
	_sway(_person.tail, 9.0, 0.16, -bank * 0.35, -0.10 - 0.25 * _air)
	_sway(_person.scarf, 21.0 if run.pace > 0.02 else 5.0, 0.24, -bank * 0.25, 0.05 - 0.30 * _air + (0.35 if run.pace <= 0.02 else 0.0))
	_pose_flight(bank)


## Bends a chain of parts like cloth in the wind.
func _sway(chain: Array[Node3D], rate: float, size: float, side: float, lift: float) -> void:
	for i: int in chain.size():
		var wave: float = sin(_clock * rate - i * 1.1) * size
		chain[i].rotation = Vector3(lift + wave * 0.6, side + wave, 0.0)


## The rider is thrown off to the side, towards the camera, tumbles in the snow and ends up sitting with stars around the head.
func _start_fall() -> void:
	_lie = 0.0
	_place_vehicle()
	_fall = 0.0
	_fall_speed = Vector3(run.rider.crash_side * clampf(run.crash_speed * 0.26, 7.5, 12.0), 8.0, 3.5)
	_stars = ShapeKit.group(_person.head, Vector3(0, 0.95, 0))
	for i: int in 5:
		var a: float = TAU * i / 5.0
		ShapeKit.add(_stars, ShapeKit.ball(0.10), Color(1.0, 0.82, 0.25), Vector3(cos(a), 0, sin(a)) * 0.75)
	_stars.scale = Vector3.ONE * 0.01


func _step_fall(delta: float) -> void:
	_fall += delta
	rotation = rotation.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	# The empty ride bounces back from the tree and rolls onto its side.
	var tip: float = minf(_fall / 0.5, 1.0)
	_vehicle.position = Vector3(-run.rider.crash_side * 3.4 * tip, 0.0, 3.4 * tip)
	var rest: float = run.terrain.height(position.x + _vehicle.position.x, run.view_distance - _vehicle.position.z) - position.y + 0.45
	var dropped: float = minf(_fall / 0.8, 1.0)
	_vehicle.position.y = lerpf(0.0, rest, dropped * dropped) + 0.9 * sin(tip * PI)
	_vehicle.rotation = Vector3(0.4 * sin(tip * PI), 1.4 * tip * run.rider.crash_side, 1.25 * tip)
	_fall_speed.y -= 24.0 * delta
	_fall_speed.x *= exp(-1.6 * delta)
	_fall_speed.z *= exp(-1.6 * delta)
	_person_root.position += _fall_speed * delta
	var place: Vector3 = _person_root.position
	var ground: float = run.terrain.height(position.x + place.x, run.view_distance - place.z) - position.y + (0.10 if _kind == &"sled" else 0.62)
	if place.y < ground:
		_person_root.position.y = ground
		if _fall_speed.y < -3.0:
			run.snow_burst.emit(position + _person_root.position)
		_fall_speed.y = -_fall_speed.y * 0.38 if _fall_speed.y < -3.0 else 0.0
	run.fallen = minf(_fall / 0.4, 1.0)
	run.fallen_spots = Vector4(position.x + place.x, -place.z, position.x + _vehicle.position.x, -_vehicle.position.z)
	var tumble: float = smoothstep(0.0, 1.15, _fall)
	_person_root.rotation = Vector3(-TAU * 2.0 * tumble, PI * 0.85 * tumble, 0.0)
	for i: int in 2:
		_person.arms[i].rotation = Vector3(0.0, 0.0, (-1.0 if i == 0 else 1.0) * lerpf(2.2 + sin(_clock * 22.0) * 0.4, 0.5, tumble))
	_stars.scale = Vector3.ONE * maxf(0.01, smoothstep(1.0, 1.3, _fall))
	_stars.rotation.y = _clock * 4.0
	_person.head.rotation.z = 0.18 * sin(_clock * 5.0) * tumble
