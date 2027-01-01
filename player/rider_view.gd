class_name RiderView
extends Node3D
## Draws the equipped character and ride, and animates them: home pose, ride, flight and wipeout.

@export var run: SlopeRun

## Seconds to lie down after picking up the jetpack, and to get back on the ride at the end.
const LIE_DOWN_SECONDS: float = 0.5
## A hop shorter than this, over a bump, does not take the sticks or the hand off the ice.
const BUMP_SECONDS: float = 0.3
const GET_UP_SECONDS: float = 0.75
## The height of the leap into the plane.
const LEAP: float = 3.5
## The hands on the stick of the plane, and on the handles of the parachute, as seen from the root of the rider. The
## second one comes down when the rider pulls.
const ON_STICK: Vector3 = Vector3(0.17, 1.50, -0.34)
const ON_HANDLE: Vector3 = Vector3(0.78, 2.16, 0.02)
const PULL_DOWN: float = 0.70
## Seconds after the landing until everything is as usual again.
const SETTLE_SECONDS: float = 1.4
## This many metres before a plane the goggles come down.
const GOGGLES_FROM: float = 46.0
const CHUTE_PACK: ArrayMesh = preload("res://items/models/chute_pack.res")
const ROPE: ArrayMesh = preload("res://items/models/balloon_rope.res")
## Where the hands go up to for the ladder of the balloon.
const FOR_LADDER: Vector3 = Vector3(0.34, 2.05, -0.55)

## In the cockpit everybody sits like on a sled.
static var _pilot: CharacterModel.Seat = CharacterModel.seat_on(&"sled")

## Extra turn on the home and shop screens, set by dragging.
var turn_offset: float = 0.0

var _vehicle: Node3D
var _person: CharacterModel
var _person_root: Node3D
var _kind: StringName
var _person_kind: StringName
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
var _push: PushCycle = PushCycle.new()
var _sticks: Array[Node3D] = []
var _stick_length: float = 1.6
## 0 while the arms are free (home, air, flight), 1 while they work the sticks.
var _stick_work: float = 0.0
var _planted: bool = false
## Where the hands go, in the space of the body.
var _hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_place: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _lean: float = 0.0
## The pose of the push in this picture.
var _key: PushCycle.Pose
## How far a hand is down on the ice: below zero the left one, above zero the right one. It passes zero in between,
## so that the hands never swap in one picture.
var _drag: float = 0.0
var _air_ease: SoftValue = SoftValue.new()
var _stick_ease: SoftValue = SoftValue.new()
var _drag_ease: SoftValue = SoftValue.new()
## 1 when standing still at home, 0 on the way.
var _still: float = 1.0
var _moments: RiderMoments = RiderMoments.new()
var _fright: Fright = Fright.new()
var _gaze: Gaze = Gaze.new()
var _sky_look: SoftValue = SoftValue.new()
var _sky_side: SoftValue = SoftValue.new()
var _awe: SoftValue = SoftValue.new()
var _open_arms: SoftValue = SoftValue.new()
## Waves back at people on the mountain.
var _greet: SoftValue = SoftValue.new()
var _greeted: float = 0.0
## The same values, but soft. The eyes go first, then the head, then the shoulders: that makes a turn look alive.
var _eye_look: SoftValue = SoftValue.new()
var _head_look: SoftValue = SoftValue.new()
var _body_look: SoftValue = SoftValue.new()
var _fear: SoftValue = SoftValue.new()
var _hear: SoftValue = SoftValue.new()
var _panic: SoftValue = SoftValue.new()
var _grab: SoftValue = SoftValue.new()
## Goggles that are not worn all the time are drawn a few times, tiny, while loading.
var _first_frames: int = 3
## The aeroplane, the pack with the parachute, and the part of the flight that was shown last.
var _plane: PlaneView
var _chute_pack: Node3D
var _part: PlaneRide.Phase = PlaneRide.Phase.NONE
## The rider and the ride where that part began.
var _part_from: Transform3D
var _part_ride: Transform3D
## Where the rider was in the last picture.
var _was: Vector3
## Seconds since the landing.
var _settled: float = 100.0
## 1 sitting in the plane like on a sled, whatever the ride is.
var _sit: float = 0.0
## 1 with the sticks strapped to the ride.
var _stow: float = 0.0
## How much the hands hold on to these places, as seen from the root of the rider.
var _hold: float = 0.0
var _hold_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _pulls: Array[SoftValue] = [SoftValue.new(), SoftValue.new()]
var _hang_turn: SoftValue = SoftValue.new()
var _hang_lean: SoftValue = SoftValue.new()
var _tail_size: SoftValue = SoftValue.new(1.0)
## The goggles, the fear and the hand at the goggles that the plane asks for.
var _plane_worn: float = 0.0
var _plane_fear: float = 0.0
var _plane_grab: float = 0.0
## The hot air balloon, how the rider holds on to it, and the part of the ride that was shown last.
var _balloon: BalloonView
var _aloft: BalloonPose
var _aloft_part: BalloonRide.Phase = BalloonRide.Phase.NONE
## The rope between the rider and the ride.
var _rope: MeshInstance3D
## The rider came down from the balloon and not from the plane.
var _by_balloon: bool = false
## How much the feet stand on these places, as seen from the root of the rider.
var _stand: float = 0.0
var _stand_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Both hands up for the ladder, the head up, and head and shoulders to the side.
var _reach_up: SoftValue = SoftValue.new()
var _head_up: SoftValue = SoftValue.new()
var _aside_look: SoftValue = SoftValue.new()
var _upright: SoftValue = SoftValue.new()
var _longer: SoftValue = SoftValue.new()
var _breeze: SoftValue = SoftValue.new(1.0)
## How far the ladder carries the rider to the side of the balloon, and how fast the rider goes that way.
var _swung: float = 0.0
var _swung_speed: float = 0.0
## Snow stuck to the fur, one node for each lot that comes off.
var _snow: Array[Node3D] = []


func _ready() -> void:
	_plane = run.get_node(^"Plane") as PlaneView
	_balloon = run.get_node(^"Balloon") as BalloonView
	_aloft = BalloonPose.new(run, _balloon)
	_rope = ItemLook.add(self, ROPE, ItemLook.scenery())
	_rope.top_level = true
	_rope.visible = false
	show_items(Profile.shared().ride(), Profile.shared().character())
	run.rider.landed.connect(func(impact: float, seconds: float) -> void:
		_squash_speed -= clampf(impact * 0.5, 1.0, 7.0)
		if not run.wonder.is_on() and _moments.land(impact, seconds):
			run.big_landing.emit())
	run.rider.launched.connect(func() -> void: _squash_speed += 2.5)
	run.rider.crashed.connect(_start_fall)


## Rebuilds the models only when something really changed.
func show_items(ride: RideDef, character: CharacterDef) -> void:
	var key: String = "%s/%s" % [ride.id, character.id]
	if key == _shown:
		return
	_shown = key
	_kind = ride.kind
	for old: Node in [_vehicle, _person_root] + _sticks:
		if old != null:
			old.queue_free()
	_sticks.clear()
	_stick_length = 1.4 if _kind == &"sled" else 1.62
	for i: int in 2:
		_sticks.append(_new_stick())
	_vehicle = ShapeKit.group(self)
	RideModel.build(_vehicle, ride)
	_person_root = ShapeKit.group(self)
	_person = CharacterModel.new(_person_root, character, _kind)
	_person_kind = character.species
	_pack = JetPack.new()
	_pack.visible = false
	_person.body.add_child(_pack)
	_pack.position = Vector3(0, 0.74, 0.56)
	_pack.scale = Vector3.ONE * 1.15
	_chute_pack = ItemLook.add(_person.body, CHUTE_PACK)
	_chute_pack.position = Vector3(0, 0.52, 0.42)
	_chute_pack.scale = Vector3.ONE * 0.001
	_stick_snow()
	_squash_speed = 3.0


## Flat, ragged patches of snow on the back and the head, hidden until a very hard landing.
func _stick_snow() -> void:
	_snow.clear()
	var places: RandomNumberGenerator = RandomNumberGenerator.new()
	places.seed = 5
	for lot: int in RiderMoments.SNOW_LOTS:
		var on_head: bool = lot % 2 == 1
		var parent: Node3D = _person.head if on_head else _person.body
		var centre: Vector3 = Vector3(0, 0.45, -0.05) if on_head else Vector3(0, 0.55, 0)
		var radii: Vector3 = Vector3(0.60, 0.53, 0.55) if on_head else Vector3(0.48, 0.52, 0.48)
		var group: Node3D = ShapeKit.group(parent)
		var middle: Vector3 = Vector3.ZERO
		for i: int in 6:
			# Mostly on the back and on top, where the camera sees it.
			var way: Vector3 = Vector3(places.randf_range(-1.0, 1.0), places.randf_range(-0.2, 1.0), places.randf_range(-0.1, 1.0)).normalized()
			var spot: Vector3 = centre + way * radii * 0.97
			var patch: MeshInstance3D = ShapeKit.add(group, ShapeKit.ball(0.11 if on_head else 0.15), Color(0.96, 0.98, 1.0), spot)
			var size: Vector3 = Vector3(places.randf_range(0.5, 1.2), places.randf_range(0.4, 1.0), 0.14)
			patch.basis = Basis(Quaternion(Vector3.BACK, (way / radii).normalized())) * Basis(Vector3.BACK, places.randf() * TAU) * Basis.from_scale(size)
			middle += spot / 6.0
		ShapeKit.merge(group)
		group.set_meta("middle", middle)
		group.visible = false
		_snow.append(group)


func _process(delta: float) -> void:
	_clock += delta
	if _fall >= 0.0:
		_step_fall(delta)
		return
	var rider: SlopeRider = run.rider
	if rider.plane.is_on():
		_step_plane(delta, rider.plane)
		return
	if rider.balloon.is_on():
		_step_balloon(delta, rider.balloon)
		return
	var riding: bool = run.state == SlopeRun.State.RIDING
	_was = Vector3(run.view_x, run.view_y, 0.0)
	_settle(delta)
	# Leans a little ahead of the turn, so that the body answers the finger at once.
	var lean: float = lerpf(run.view_side / run.tuning.side_speed, rider.steer, 0.35) if riding else 0.0
	_bank = lerpf(_bank, lean, 1.0 - exp(-20.0 * delta))
	var bank: float = _bank
	position = Vector3(run.view_x, run.view_y + 0.05, 0.0)

	var facing_home: float = PI + 0.42 + sin(_clock * 0.8) * 0.10 + turn_offset
	_yaw = lerp_angle(_yaw, facing_home if run.state == SlopeRun.State.HOME else 0.0, 1.0 - exp(-9.0 * delta))
	var climb: float = rider.climb / maxf(rider.forward_speed, 8.0) if riding else 0.0
	_pitch = lerpf(_pitch, atan(climb) * (0.6 if rider.jet_left > 0.0 else 1.0) * (1.0 if rider.grounded else 0.75), 1.0 - exp(-14.0 * delta))
	_air = _air_ease.follow(0.0 if rider.grounded else 1.0, 16.0, delta)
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
	_step_fright(delta)
	var steady: float = 1.0 - 0.7 * _head_look.value
	rotation = Vector3(_pitch, _yaw - bank * 0.55 * drift * steady, -bank * (0.5 + 0.35 * _fly) * steady)
	if flip != 0.0:
		# Turn around the middle of the body, not around the feet.
		var middle: Vector3 = Vector3(0.0, 1.25, 0.0)
		var before: Basis = basis
		rotation.x += flip
		position += before * middle - basis * middle
	if _settled < 0.3:
		# From hanging under the parachute to riding.
		basis = Basis(_part_from.basis.get_rotation_quaternion().slerp(basis.get_rotation_quaternion(), smoothstep(0.0, 0.3, _settled)))
	_spring(delta)
	var off_ice: bool = not rider.grounded and rider.air_seconds > BUMP_SECONDS
	var busy: bool = not riding or off_ice or rider.brake > 0.0 or rider.jet_left > 0.0 or run.flips.direction != 0 or _fright.look > 0.4 or _fright.grab > 0.1 or run.avalanche.is_fright() or run.wonder.is_on() or _gaze.grab > 0.1 or _reach_up.value > 0.2
	# A pause or a fall stops the push where it is.
	var turn: float = run.view_side / run.tuning.side_speed
	var breathes: bool = _moments.step(delta, turn, not busy, _push.part >= 0.0)
	# A hand on the ice cannot push.
	_push.step(delta, rider.elapsed, _kind == &"skis", not busy and _moments.drag < 0.3, rider.is_pushing() or rider.hurry > 0.05)
	_stick_work = _stick_ease.follow(1.0 if riding and not off_ice and rider.jet_left <= 0.0 else 0.0, 15.0, delta)
	_drag = _drag_ease.follow(_moments.drag * _moments.side, 15.0, delta)
	_key = _push.pose()
	_pose(bank, delta)
	_pose_wonder()
	_look_for_balloon(delta, rider.balloon)
	_pose_fright()
	_wave_back(delta, riding and not busy)
	_drag_hand()
	_shake_off(riding)
	_reach_for_ladder()
	_move_limbs()
	var still: float = 1.0 - smoothstep(0.0, 0.06, run.pace) if not riding else 0.0
	_still = lerpf(_still, still, 1.0 - exp(-4.0 * delta))
	_person.trail(delta, _clock, clampf(rider.forward_speed / 20.0, 0.0, 1.0) * (1.0 - _still), _still, _lie)
	if breathes and riding and not flying and _person_kind != &"robot":
		run.breathed.emit(_person.head.to_global(Vector3(0, 0.30, -0.85)))


## The knees and the body give way and swing back. In small steps, so that slow pictures stay calm.
func _spring(delta: float) -> void:
	var steps: int = maxi(1, ceili(delta / 0.01))
	for i: int in steps:
		_squash_speed += (-_squash * 260.0 - _squash_speed * 17.0) * delta / steps
		_squash += _squash_speed * delta / steps


## Before the plane the goggles come down. After the landing the hands let go, and the sticks come back.
func _settle(delta: float) -> void:
	_settled += delta
	if _part != PlaneRide.Phase.NONE or _aloft_part != BalloonRide.Phase.NONE:
		_by_balloon = _aloft_part != BalloonRide.Phase.NONE
		_part = PlaneRide.Phase.NONE
		_aloft_part = BalloonRide.Phase.NONE
		_part_from = transform
		_settled = 0.0
		_rope.visible = false
		_stand = 0.0
		for limb: Limb in _person.arms + _person.legs:
			limb.stretch = 1.0
	_sit = 0.0
	# After the balloon the hands and the sticks are free already.
	_stow = minf(_stow, 1.0 - smoothstep(0.25, 0.80, _settled))
	_hold = minf(_hold, 1.0 - smoothstep(0.05, 0.40, _settled))
	_tail_size.follow(1.0, 14.0, delta)
	_dress_for_plane(0.0 if _by_balloon else 1.0 - smoothstep(0.15, 0.50, _settled))
	var good: bool = run.rider.balloon.is_good_landing if _by_balloon else run.rider.plane.is_good_landing
	_plane_fear = 0.0 if good else 0.5 * (1.0 - smoothstep(0.4, 1.2, _settled))
	_plane_worn = 0.0 if _by_balloon else 1.0 - smoothstep(0.9, 1.3, _settled)
	_plane_grab = 0.0
	var ahead: float = run.planes.spot.z - run.view_distance
	if run.rider.grounded and ahead > 0.0 and ahead < GOGGLES_FROM + 6.0 and run.state == SlopeRun.State.RIDING:
		_plane_worn = maxf(_plane_worn, smoothstep(GOGGLES_FROM, 38.0, ahead))
		_plane_grab = smoothstep(GOGGLES_FROM + 6.0, GOGGLES_FROM, ahead) * smoothstep(34.0, 38.0, ahead)


## The pack on the back, and the tail, which is curled up small in the cockpit.
func _dress_for_plane(pack: float) -> void:
	_chute_pack.visible = pack > 0.01
	_chute_pack.scale = Vector3.ONE * maxf(pack, 0.001)
	if _person.skin.bones.has(&"tail_0"):
		(_person.skin.bones[&"tail_0"] as Node3D).scale = Vector3.ONE * _tail_size.value


## From the leap into the plane until the feet touch the snow.
func _step_plane(delta: float, ride: PlaneRide) -> void:
	var rider: SlopeRider = run.rider
	var time: float = ride.view_time(Engine.get_physics_interpolation_fraction())
	var here: Vector3 = Vector3(run.view_x, run.view_y, 0.0)
	if ride.phase != _part:
		_part = ride.phase
		# From the seat on, the height of the rider counts from there and not from the skis.
		var was: Vector3 = _was + (Vector3(0.0, PlaneRide.JUMP_FROM, 0.0) if ride.phase == PlaneRide.Phase.JUMP else Vector3.ZERO)
		_part_from = transform.translated(-was)
		_part_ride = (transform * _vehicle.transform).translated(-was)
	_was = here
	var falling: bool = ride.is_falling()
	_leave_the_snow(delta)
	_plane_worn = 1.0
	var open: float = 0.04
	var place: Transform3D = _plane.seat()
	var ride_at: Transform3D = _plane.belly()
	var pack: float = 1.0
	_hold_at = [Vector3(-1.0, 1.0, 1.0) * ON_STICK, ON_STICK]
	match ride.phase:
		PlaneRide.Phase.BOARD:
			var part: float = clampf(time / ride.board_seconds, 0.0, 1.0)
			var way: float = smoothstep(0.10, 0.94, part)
			var from: Transform3D = _part_from.translated(here)
			place = Transform3D(_mixed(from, place, way), from.origin.lerp(place.origin, way) + Vector3(0.0, LEAP * 4.0 * way * (1.0 - way), 0.0))
			_stow = smoothstep(0.30, 1.0, part)
			_sit = way
			_hold = way * way
			for i: int in 2:
				_hold_at[i] = _hold_at[i].lerp(Vector3(-1.05 if i == 0 else 1.05, 2.1, 0.0), sin(PI * way))
			var ground: Transform3D = _part_ride.translated(here)
			ride_at = Transform3D(_mixed(ground, ride_at, _stow), ground.origin.lerp(ride_at.origin, _stow))
			pack = smoothstep(0.55, 0.90, part)
		PlaneRide.Phase.ROLL:
			_sit = 1.0
		PlaneRide.Phase.FLY:
			_sit = 1.0
			_plane_fear = 0.25 * smoothstep(0.0, 0.2, time) * (1.0 - smoothstep(0.7, 1.3, time)) + 0.45 * _plane.spin_much
		PlaneRide.Phase.JUMP:
			place = _jump(time, here)
			open = 0.04
			_plane_fear = 0.85 * smoothstep(0.05, 0.25, time) * (1.0 - smoothstep(1.2, 1.9, time))
			for i: int in 2:
				_hold_at[i] = Vector3(-1.12 if i == 0 else 1.12, 1.62 + 0.10 * sin(_clock * 15.0 + i * 2.0), 0.12)
			# The ride drops out of its hooks, and the rider falls down onto it.
			var caught: float = smoothstep(0.45, 1.65, time)
			_sit = 1.0 - caught
			var loose: Transform3D = _part_ride.translated(here + Vector3(0.0, -6.9 * time, 0.0))
			ride_at = Transform3D(_mixed(loose, place, caught), loose.origin.lerp(place.origin, caught))
		PlaneRide.Phase.CHUTE:
			_sit = 0.0
			open = maxf(0.04, smoothstep(0.0, 0.6, time) * (1.0 + 0.16 * sin(time * 9.0) * exp(-3.0 * time)))
			place = _hang(delta, time, here)
			ride_at = place
			_plane_fear = 0.6 * (1.0 - smoothstep(0.2, 1.0, time))
			for i: int in 2:
				_hold_at[i] = Vector3(-ON_HANDLE.x if i == 0 else ON_HANDLE.x, ON_HANDLE.y - PULL_DOWN * _pulls[i].value, ON_HANDLE.z)
	transform = place
	_vehicle.visible = true
	_vehicle.transform = place.affine_inverse() * ride_at
	_tail_size.follow(1.0 if falling else 0.3, 14.0, delta)
	_dress_for_plane(pack)
	_sit_down(delta, _bank * (0.6 if not falling else 0.0))
	_move_limbs()
	_person.trail(delta, _clock, clampf(rider.forward_speed / 20.0, 0.0, 1.0), 0.0, 0.0)
	if falling:
		for i: int in 2:
			_plane.chute.hands[i] = _person.grip(i, _person_root.transform)
		_plane.chute.fly(place, delta, open, Vector2(_pulls[0].value, _pulls[1].value))


## What the plane and the balloon share: nothing touches the snow any more.
func _leave_the_snow(delta: float) -> void:
	_bank = lerpf(_bank, clampf(run.view_side / run.tuning.side_speed, -1.0, 1.0), 1.0 - exp(-12.0 * delta))
	_air = _air_ease.follow(0.0, 16.0, delta)
	_stick_work = _stick_ease.follow(0.0, 15.0, delta)
	_drag = _drag_ease.follow(0.0, 15.0, delta)
	_pitch = lerpf(_pitch, 0.0, 1.0 - exp(-14.0 * delta))
	_yaw = 0.0
	_fly = lerpf(_fly, 0.0, 1.0 - exp(-7.0 * delta))
	_lie_part = 0.0
	_lie = 0.0
	_pack.visible = false
	_settled = 0.0
	_stow = 1.0
	_hold = 1.0
	_plane_worn = 0.0
	_plane_fear = 0.0
	_plane_grab = 0.0
	run.hand_hits.clear()


## The pose of the body, which sits like on a sled where _sit says so.
func _sit_down(delta: float, bank: float) -> void:
	_step_fright(delta)
	_push.step(delta, run.rider.elapsed, false, false, false)
	_key = _push.pose()
	_spring(delta)
	_pose(bank, delta)
	if _sit > 0.0:
		_person_root.position = _person_root.position.lerp(_pilot.body, _sit)
		_person.body.rotation.y = lerpf(_person.body.rotation.y, 0.0, _sit)
		# The pilot looks into the turn.
		_person.head.rotation.y = lerpf(_person.head.rotation.y, -_bank * 0.5, _sit)


## Arms, legs and sticks, when the pose of the body is complete.
func _move_limbs() -> void:
	_hold_on()
	for i: int in 2:
		_person.reach(i, _hands[i])
	_place_feet()
	_place_sticks()
	_strap_sticks()
	_person.blink(_clock if _fear.value < 0.3 else 1.0)


## From the leap to the ladder until the feet touch the snow.
func _step_balloon(delta: float, ride: BalloonRide) -> void:
	var time: float = ride.view_time(Engine.get_physics_interpolation_fraction())
	var here: Vector3 = Vector3(run.view_x, run.view_y, 0.0)
	if ride.phase != _aloft_part:
		if _aloft_part == BalloonRide.Phase.NONE:
			_aloft.reached = _reach_up.value
		_aloft_part = ride.phase
		# The rider lets go beside the middle of the balloon, where the ladder swung to.
		var was: Vector3 = _was + (Vector3(ride.swing.x, 0.0, 0.0) if ride.phase == BalloonRide.Phase.JUMP else Vector3.ZERO)
		_part_from = transform.translated(-was)
		_part_ride = (transform * _vehicle.transform).translated(-was)
	_was = here
	_leave_the_snow(delta)
	_reach_up.value = 0.0
	_aloft.step(delta, time, here, _part_from, _part_ride, _kind)
	transform = _aloft.place
	var inwards: Transform3D = transform.affine_inverse()
	_vehicle.visible = true
	_vehicle.transform = inwards * _aloft.ride_at
	for i: int in 2:
		_hold_at[i] = inwards * _aloft.hands[i]
		_stand_at[i] = inwards * _aloft.feet[i]
	_hold = _aloft.hold
	_stand = _aloft.stand
	_stow = _aloft.stow
	_sit = _aloft.stow
	_plane_fear = _aloft.fear
	if ride.phase == BalloonRide.Phase.DOWN:
		var off: float = transform.origin.x - here.x
		_swung_speed = lerpf(_swung_speed, run.view_side + (off - _swung) / maxf(delta, 0.001), 1.0 - exp(-12.0 * delta)) if time > 0.05 else run.view_side
		_swung = off
		ride.swing = Vector2(off, clampf(_swung_speed, -7.0, 7.0))
	_rope.visible = _aloft.roped
	if _rope.visible:
		BalloonView.stretch(_rope, _aloft.rope_top(), _aloft.rope_end(), 0.035)
	_tail_size.follow(0.55 if ride.phase == BalloonRide.Phase.FLY else 1.0, 14.0, delta)
	_dress_for_plane(0.0)
	_sit_down(delta, 0.0)
	_look_around(delta, _aloft.up, _aloft.look, _aloft.lean)
	var stretch: float = _longer.follow(_aloft.longer, 9.0, delta) * _hold
	for i: int in 2:
		_person.arms[i].stretch = 1.0 + stretch
		_person.legs[i].stretch = 1.0 + 0.18 * _stand
	_move_limbs()
	# A balloon goes with the wind, so up there the air stands still.
	_person.trail(delta, _clock, _breeze.follow(0.25 if ride.phase == BalloonRide.Phase.FLY else clampf(run.rider.forward_speed / 20.0, 0.0, 1.0), 3.0, delta), 0.0, 0.0)


func _look_around(delta: float, up: float, aside: float, lean: float) -> void:
	var back: float = _upright.follow(lean, 9.0, delta)
	var turned: float = _aside_look.follow(aside, 8.0, delta)
	_person.body.rotation.x += back
	_person.body.rotation.y -= 0.85 * turned
	_person.head.rotation.x += _head_up.follow(up, 9.0, delta) - 0.75 * back
	_person.head.rotation.y -= 1.42 * turned


## On the snow the rider looks up at the balloon that comes down, and lifts both hands when the ladder is close.
func _look_for_balloon(delta: float, ride: BalloonRide) -> void:
	var up: float = 0.0
	var aside: float = 0.0
	var close: float = 0.0
	if ride.phase == BalloonRide.Phase.CALL:
		up = 0.42 * smoothstep(0.2, 0.7, ride.time) * (1.0 - smoothstep(4.6, BalloonRide.CALL_SECONDS, ride.time) * 0.3)
		aside = 0.18 * clampf((ride.x - run.view_x) / 12.0, -1.0, 1.0)
	elif ride.phase == BalloonRide.Phase.REACH:
		up = 0.30
		close = smoothstep(6.5, 2.4, ride.ahead - BalloonRide.HOLD) * (1.0 - smoothstep(1.2, 2.4, absf(run.view_x - ride.x)))
	_look_around(delta, up, aside, 0.0)
	_reach_up.follow(0.9 * smoothstep(0.45, 1.0, close), 12.0, delta)


func _reach_for_ladder() -> void:
	var part: float = _reach_up.value if _reach_up.value > 0.001 else 0.0
	_person.arms[0].stretch = 1.0 + 0.12 * part
	if part <= 0.0:
		return
	var inwards: Transform3D = _person.to_body(_person_root.transform)
	for i: int in 2:
		var goal: Vector3 = FOR_LADDER * Vector3(-1.0 if i == 0 else 1.0, 1.0, 1.0) + Vector3(0.0, 0.06 * sin(_clock * 9.0 + i * 2.0), 0.0)
		_hands[i] = _hands[i].lerp(inwards * goal, part)
		_person.arms[i].stretch = maxf(_person.arms[i].stretch, 1.0 + 0.12 * part)


## One backward flip out of the seat, then flat on the wind with open arms.
func _jump(time: float, here: Vector3) -> Transform3D:
	var flat: Quaternion = Quaternion.from_euler(Vector3(-0.42 + 0.05 * sin(_clock * 5.0), 0.0, -run.view_side * 0.03 + 0.08 * sin(_clock * 3.1)))
	var turn: Quaternion = _part_from.basis.get_rotation_quaternion().slerp(flat, smoothstep(0.0, 0.8, time))
	var over: Quaternion = Quaternion(Vector3.RIGHT, smoothstep(0.12, 1.25, time) * TAU * (0.0 if Settings.calm else 1.0))
	var middle: Vector3 = Vector3(0.0, 1.3, 0.1)
	return Transform3D(Basis(turn * over), here + _part_from.origin * exp(-3.5 * time) + turn * (middle - over * middle))


## Far below the cloth the rider swings like a pendulum.
func _hang(delta: float, time: float, here: Vector3) -> Transform3D:
	var steer: float = run.rider.steer
	var dive: float = 0.8 if run.rider.diving else 0.0
	_pulls[0].follow(clampf(clampf(-steer, 0.0, 1.0) + dive, 0.0, 1.0), 9.0, delta)
	_pulls[1].follow(clampf(clampf(steer, 0.0, 1.0) + dive, 0.0, 1.0), 9.0, delta)
	var swing: float = 0.55 * exp(-1.5 * time) * sin(time * 3.6)
	var turned: float = _hang_turn.follow(-run.view_side * 0.045, 4.0, delta)
	var lean: float = _hang_lean.follow(-(steer * run.tuning.chute_steer - run.view_side) * 0.045 - run.view_side * 0.030, 5.0, delta)
	var hang: Quaternion = Quaternion.from_euler(Vector3(-0.06 + swing + 0.05 * (_pulls[0].value + _pulls[1].value), turned, lean + 0.03 * sin(_clock * 1.9)))
	return Transform3D(Basis(_part_from.basis.get_rotation_quaternion().slerp(hang, smoothstep(0.0, 0.45, time))), here)


static func _mixed(from: Transform3D, to: Transform3D, part: float) -> Basis:
	return Basis(from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), part))


## Puts the hands where they hold on in the plane and under the parachute.
func _hold_on() -> void:
	if _hold <= 0.0:
		return
	if _settled > 0.0:
		_hold_at = [Vector3(-0.95, 1.9, 0.0), Vector3(0.95, 1.9, 0.0)]
	var inwards: Transform3D = _person.to_body(_person_root.transform)
	for i: int in 2:
		_hands[i] = _hands[i].lerp(inwards * _hold_at[i], _hold)


## In the flight the sticks lie along both sides of the ride.
func _strap_sticks() -> void:
	if _stow <= 0.0:
		return
	var low: float = 0.44 if _kind == &"sled" else 0.20
	for i: int in 2:
		var slot: Transform3D = _vehicle.transform * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.50 if i == 0 else 0.50, low, 0.75))
		_sticks[i].transform = _sticks[i].transform.interpolate_with(slot, _stow)


## Follows the avalanche, and moves the face and the goggles.
func _step_fright(delta: float) -> void:
	_fright.step(delta, run.avalanche)
	_gaze.step(delta, run.wonder)
	_sky_look.follow(_gaze.up, 7.0, delta)
	_sky_side.follow(_gaze.side, 5.0, delta)
	_awe.follow(_gaze.awe, 12.0, delta)
	_open_arms.follow(_gaze.arms, 9.0, delta)
	var worn: float = maxf(maxf(_fright.worn, _gaze.worn), _plane_worn)
	var pair: float = maxf(maxf(_fright.pair, _gaze.pair), minf(1.0, _plane_worn * 2.0))
	_eye_look.follow(_fright.look, 26.0, delta)
	_head_look.follow(_fright.look, 13.0, delta)
	_body_look.follow(_fright.look, 10.0, delta)
	_fear.follow(maxf(_fright.fear, _plane_fear), 14.0, delta)
	_hear.follow(_fright.hear, 18.0, delta)
	_panic.follow(_fright.panic, 18.0, delta)
	_grab.follow(maxf(maxf(_fright.grab, _gaze.grab), _plane_grab) * (1.0 - _lie), 18.0, delta)
	_person.show_fear(_fear.value, _hear.value, _eye_look.value - _head_look.value, worn, _clock)
	_person.show_awe(_awe.value, _clock)
	_person.goggles.wear(worn, _fright.glint)
	if not _person.keeps_goggles:
		_first_frames = maxi(0, _first_frames - 1)
		_person.goggles.visible = pair > 0.0 or _first_frames > 0
		_person.goggles.scale = Vector3.ONE * maxf(pair, 0.001)


## Stands up tall, puts the head back and opens the arms to the sky.
func _pose_wonder() -> void:
	var up: float = _sky_look.value
	if up < 0.001 and _open_arms.value < 0.001:
		return
	var head: Node3D = _person.head
	var body: Node3D = _person.body
	body.rotation.x += (0.16 - body.rotation.x) * 0.8 * up
	head.rotation.x = lerpf(head.rotation.x, 0.42, up)
	head.rotation.y += 0.38 * _sky_side.value
	head.rotation.z += 0.08 * _sky_side.value
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		_hands[i] = _hands[i].lerp(Vector3(side * 1.05, 1.24 + 0.04 * sin(_clock * 2.6 + i), -0.16), _open_arms.value)


## One hand with its stick goes up for people who cheer.
func _wave_back(delta: float, free: bool) -> void:
	var life: LifeView = run.get_node_or_null(^"Life") as LifeView
	_greeted = _greeted + delta if life != null and life.greets() else 0.0
	var part: float = _greet.follow(1.0 if free and _greeted > 0.25 and _greeted < 1.9 and absf(_drag) < 0.1 else 0.0, 11.0, delta)
	if part > 0.001:
		_hands[0] = _hands[0].lerp(Vector3(-0.92 + 0.16 * sin(_clock * 9.0), 1.42, -0.20), part)
		_person.head.rotation.x += 0.10 * part


## Looks back over the right shoulder, throws the hands up, and pulls the goggles down with one of them.
func _pose_fright() -> void:
	var turn: float = _body_look.value
	var head_turn: float = _head_look.value
	var shake: float = sin(_clock * 47.0) * 0.014 * _fear.value
	var body: Node3D = _person.body
	var head: Node3D = _person.head
	# Somebody who already stands sideways turns the shoulders less.
	var back: float = minf(-0.85, _person.seat.sideways - 0.45)
	_person_root.position.x += shake
	body.rotation.x += 0.22 * _panic.value + 0.10 * turn
	body.rotation.y = lerpf(body.rotation.y, back, turn)
	body.rotation.z += 0.10 * turn
	head.rotation.x += 0.16 * head_turn + 0.06 * _hear.value
	head.rotation.y = lerpf(head.rotation.y, -2.27 - back, head_turn) + shake * 2.0
	head.rotation.z += 0.10 * head_turn + 0.10 * _hear.value
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		# The hands follow the shoulders only half of the way.
		_hands[i] = Basis(Vector3.UP, 0.40 * turn) * _hands[i]
		_hands[i] = _hands[i].lerp(Vector3(side * (1.02 + 0.04 * sin(_clock * 33.0 + i * 2.0)), 1.20 + 0.06 * sin(_clock * 39.0 + i), -0.20), _panic.value)
	var hold: Vector3 = head.transform * _person.goggles.edge(lerpf(1.0, -1.0, clampf(head_turn, 0.0, 1.0)))
	_hands[1] = _hands[1].lerp(hold, _grab.value)
	_person.arms[1].stretch = 1.0 + 0.22 * _grab.value


## In a sharp turn the rider leans right over and drags the inner hand on the ice.
func _drag_hand() -> void:
	run.hand_hits.clear()
	var drag: float = absf(_drag) * (1.0 - _lie)
	if drag < 0.0001:
		return
	var side: float = signf(_drag)
	var body: Node3D = _person.body
	# A hard turn on the ice already rolls the rider far over. With a hand down it has to sit up a bit,
	# or it looks like a fall.
	rotation.z *= 1.0 - 0.4 * drag
	body.rotation.z = lerpf(body.rotation.z, -side * (0.30 if _kind == &"sled" else 0.38), drag)
	_person_root.position.y -= (0.06 if _kind == &"sled" else 0.24) * drag
	_person.head.rotation.z += side * 0.3 * drag
	var inner: int = 1 if side > 0.0 else 0
	var x: float = run.view_x + side * 1.15
	var ice: Vector3 = Vector3(x, run.terrain.height(x, run.view_distance + 0.10) + 0.10, -0.10)
	_hands[inner] = _hands[inner].lerp(body.to_local(ice), drag)
	# The other arm goes out for balance.
	_hands[1 - inner] = _hands[1 - inner].lerp(Vector3(-side * 1.02, 1.10, -0.10), drag)
	if drag > 0.65:
		var hand: Vector3 = body.to_global(_hands[inner])
		hand.y = ice.y
		run.hand_hits.append(hand)


## Snow from a hard landing sticks to the fur, until the rider shakes it off.
func _shake_off(riding: bool) -> void:
	var shake: float = _moments.shake() * (1.0 - _lie)
	if shake > 0.0:
		_person.body.rotate_object_local(Vector3.UP, sin(_clock * 38.0) * 0.4 * shake)
		_person.head.rotation.y += sin(_clock * 38.0 + 1.6) * 0.6 * shake
	for lot: int in _snow.size():
		var group: Node3D = _snow[lot]
		var on: bool = riding and _moments.snow_on(lot)
		if group.visible and not on and riding:
			run.shed.emit((group.get_parent() as Node3D).to_global(group.get_meta("middle") as Vector3))
		group.visible = on


## A stick along its own y axis, held near the top, with an ice spike at the far end.
func _new_stick() -> Node3D:
	var stick: Node3D = ShapeKit.group(self)
	var metal: Color = Color(0.80, 0.86, 0.94)
	ShapeKit.add(stick, ShapeKit.capsule(0.030, _stick_length), metal.darkened(0.55), Vector3(0, _stick_length * 0.5 - 0.06, 0))
	ShapeKit.add(stick, ShapeKit.capsule(0.048, 0.34), CharacterModel.DARK, Vector3(0, 0.0, 0))
	ShapeKit.add(stick, ShapeKit.ball(0.060), Color(1.0, 0.52, 0.14), Vector3(0, -0.17, 0))
	ShapeKit.add(stick, ShapeKit.cone(0.10, 0.035, 0.07), Color(1.0, 0.52, 0.14), Vector3(0, _stick_length - 0.20, 0))
	ShapeKit.add(stick, ShapeKit.cone(0.035, 0.15, 0.006), metal, Vector3(0, _stick_length - 0.07, 0))
	ShapeKit.merge(stick)
	return stick


## Each stick points from the hand to where its spike should be. It never gets longer or shorter: when the spike is
## on the ice, the distance to the hand decides how far away that is.
func _place_sticks() -> void:
	run.stick_hits.clear()
	var key: PushCycle.Pose = _key
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var hand: Vector3 = _person.grip(i, _person_root.transform)
		var middle: float = _person_root.position.z
		var ahead: Vector2 = Vector2(side * key.tip.x - hand.x, key.tip.z + middle - hand.z).normalized()
		var drop: float = clampf(hand.y - key.tip.y, -_stick_length, _stick_length)
		var out: float = sqrt(_stick_length * _stick_length - drop * drop)
		var working: Vector3 = Vector3(ahead.x * out, -drop, ahead.y * out) / _stick_length
		var free: Vector3 = Vector3(side * 0.22, -0.62, 0.80).lerp(Vector3(side * 0.24, -1.0, -0.16), _still).normalized()
		var way: Vector3 = free.slerp(working, _stick_work)
		var up: float = maxf(maxf(maxf(_panic.value, _open_arms.value), _grab.value if i == 1 else _greet.value), _reach_up.value)
		if up > 0.001:
			way = way.slerp((_person.body.basis.orthonormalized() * Vector3(side * 0.70, -0.55 + 0.1 * sin(_clock * 31.0 + i), 0.45)).normalized(), up)
		if side * _drag > 0.0:
			# The stick in the hand that is down trails behind it, flat on the ice.
			var trail: Vector3 = to_local(to_global(hand) + Vector3(side * 0.25, 0.0, 1.2)) - hand
			trail.y = minf(trail.y, 0.0)
			way = way.slerp(trail.normalized(), absf(_drag))
		_sticks[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), hand)
		_sticks[i].visible = _vehicle.visible
		if _push.planted() and _stick_work > 0.8:
			run.stick_hits.append(to_global(hand + way * _stick_length))
	if not run.stick_hits.is_empty() and not _planted:
		run.stick_planted.emit()
	_planted = not run.stick_hits.is_empty()


## The ride drops away and shrinks when the flight starts, and swings back up under the feet at the end.
func _place_vehicle() -> void:
	_vehicle.visible = _lie < 0.97
	_vehicle.position = Vector3(0.0, -2.2, 1.6) * _lie
	_vehicle.rotation = Vector3(0.9, 0.0, 0.5) * _lie
	_vehicle.scale = Vector3.ONE * maxf(1.0 - _lie, 0.02)


func _pose(bank: float, delta: float) -> void:
	var riding: bool = run.state == SlopeRun.State.RIDING
	var home: bool = run.state == SlopeRun.State.HOME
	var seat: CharacterModel.Seat = _person.seat
	var body: Node3D = _person.body
	# The knees take up bumps and landings. Only a little of it squashes the body itself.
	var give: float = clampf(_squash, -0.45, 0.25)
	var breath: float = sin(_clock * 2.3) * (0.010 if home else 0.004)
	_person_root.position = seat.body
	if _person.sitting:
		_person_root.position.y += give * 0.12
	else:
		_person_root.position.y += give * 0.62 - 0.12 * run.pace * (1.0 - _air) + 0.03 * _air
	var tall: float = 1.0 + give * 0.28 + breath
	body.scale = Vector3(2.0 - tall, tall, 2.0 - tall)
	var key: PushCycle.Pose = _key
	var bend: float = key.bend * _stick_work
	var lean: float = -0.20 - 0.14 * run.pace + 0.25 * _air - bend + 0.35 * minf(give, 0.0)
	if home:
		lean = -0.06
	_lean = lerpf(_lean, lean, 1.0 - exp(-22.0 * delta))
	body.position = Vector3.ZERO
	# The upper body turns into a bend a little, and the head looks further ahead.
	body.rotation = Vector3(_lean, seat.sideways - bank * 0.18, -bank * 0.35)
	_person.head.rotation = Vector3(-_lean * 0.75 + _pitch * 0.4 + breath, -seat.sideways * 0.9 - bank * 0.38, bank * 0.25)
	var wave: float = 0.75 * maxf(0.0, sin(_clock * 1.1)) if home else 0.0
	var inwards: Transform3D = _person.to_body(_person_root.transform)
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var hand: Vector3 = Vector3(side * 0.74, 0.50 + breath, -0.24)
		# The arms go up for balance in the air. At home one of them waves.
		hand = hand.lerp(Vector3(side * 1.00, 1.16 + 0.10 * sin(_clock * 7.0 + side), -0.12), _air)
		if i == 1:
			hand = hand.lerp(Vector3(0.92 + 0.12 * sin(_clock * 8.0), 1.42, -0.16), smoothstep(0.0, 0.6, wave))
		# Set against the ride, so that both sticks reach the ice even when the body is turned, as on a board.
		var working: Vector3 = inwards * (_person_root.position + Vector3(side * key.hand.x, key.hand.y, key.hand.z))
		_hands[i] = hand.lerp(working, _stick_work)
	_pose_flight(bank)


## Body flat, face forward, one fist ahead and one arm back.
func _pose_flight(bank: float) -> void:
	if _lie <= 0.0:
		return
	var body: Node3D = _person.body
	var breathe: float = 0.05 * sin(_clock * 3.1)
	body.rotation = body.rotation.lerp(Vector3(-PI / 2 + 0.16 + breathe, 0.0, 0.0), _lie)
	# Turn around the middle of the body, not around the feet.
	var middle: Vector3 = Vector3(0.0, 0.8, 0.0)
	body.position = (middle - body.basis * middle) * _lie
	_person.head.rotation = _person.head.rotation.lerp(Vector3(0.95, -bank * 0.4, bank * 0.2), _lie)
	_hands[0] = _hands[0].lerp(Vector3(-0.60, 0.20, 0.10), _lie)
	_hands[1] = _hands[1].lerp(Vector3(0.70, 1.72, -0.34), _lie)


## The feet stay on the ride, whatever the body does. In the flight they stream out behind.
func _place_feet() -> void:
	var inwards: Transform3D = _person.to_body(_person_root.transform)
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var foot: Transform3D = inwards * _person.seat.feet[i]
		var knee: Vector3 = _person.seat.knees
		if _sit > 0.0:
			foot = foot.orthonormalized().interpolate_with((inwards * _pilot.feet[i]).orthonormalized(), _sit)
			knee = knee.lerp(_pilot.knees, _sit)
		if _stand > 0.0:
			foot.origin = foot.origin.lerp(inwards * _stand_at[i], _stand)
		if _lie > 0.0:
			var kick: float = 0.10 * sin(_clock * 7.0 + PI * i)
			foot = foot.orthonormalized().interpolate_with(Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(side * 0.20, -0.52, 0.06 + kick)), _lie)
			knee = knee.lerp(Vector3(0.1, 0.0, -1.0), _lie)
		_person.step_on(i, foot, knee)


## The rider is thrown off to the side, towards the camera, tumbles in the snow and ends up sitting with stars around the head.
func _start_fall() -> void:
	_lie = 0.0
	_rope.visible = false
	_place_vehicle()
	run.stick_hits.clear()
	run.hand_hits.clear()
	for group: Node3D in _snow:
		group.visible = false
	for stick: Node3D in _sticks:
		stick.visible = false
	_foot_place = [_person.legs[0].foot(), _person.legs[1].foot()]
	_fall = 0.0
	_fall_speed = Vector3(run.rider.crash_side * clampf(run.crash_speed * 0.26, 7.5, 12.0), 8.0, 3.5)
	_stars = ShapeKit.group(_person.head, Vector3(0, 1.38, 0))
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
	var ground: float = run.terrain.height(position.x + place.x, run.view_distance - place.z) - position.y + 0.24
	if place.y < ground:
		_person_root.position.y = ground
		if _fall_speed.y < -3.0:
			run.snow_burst.emit(position + _person_root.position)
		_fall_speed.y = -_fall_speed.y * 0.38 if _fall_speed.y < -3.0 else 0.0
	run.fallen = minf(_fall / 0.4, 1.0)
	run.fallen_spots = Vector4(position.x + place.x, -place.z, position.x + _vehicle.position.x, -_vehicle.position.z)
	var tumble: float = smoothstep(0.0, 1.15, _fall)
	_person_root.rotation = Vector3(-TAU * 2.0 * tumble, PI * 0.85 * tumble, 0.0)
	# Arms and legs fly about, and then the rider sits in the snow.
	var soft: float = 1.0 - exp(-14.0 * delta)
	_person.body.transform = _person.body.transform.orthonormalized().interpolate_with(Transform3D(Basis(Vector3.RIGHT, 0.10 * tumble), Vector3.ZERO), soft)
	_person.head.rotation = _person.head.rotation.lerp(Vector3(-0.08, 0.0, 0.18 * sin(_clock * 5.0) * tumble), soft)
	var loose: float = 1.0 - tumble
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var flail: float = sin(_clock * 13.0 + side * 1.4) * loose
		_hands[i] = _hands[i].lerp(Vector3(side * (0.80 + 0.15 * loose), 0.22 + (1.15 + 0.35 * flail) * loose, -0.12 + 0.3 * flail), soft)
		_person.reach(i, _hands[i])
		_foot_place[i] = _foot_place[i].lerp(Vector3(side * (0.34 + 0.12 * loose), 0.02 - 0.42 * loose, -0.62 + 0.40 * loose + 0.25 * flail), soft)
		_person.step_on(i, Transform3D(Basis(Vector3.RIGHT, 1.15 * tumble), _foot_place[i]), Vector3(0.4, 0.5, -1.0))
	_person.trail(delta, _clock, 0.0, 0.6 * tumble, 0.0)
	_stars.scale = Vector3.ONE * maxf(0.01, smoothstep(1.0, 1.3, _fall))
	_stars.rotation.y = _clock * 4.0
