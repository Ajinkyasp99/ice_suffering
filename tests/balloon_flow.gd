extends SceneTree
## Plays the hot air balloon in the real scene, once with each kind of ride, and watches what is drawn: nothing jumps, the
## rider stays in the picture, hands and feet hold on, and afterwards everything is as before.
## Usage: godot --headless --fixed-fps 60 --path . --script res://tests/balloon_flow.gd [-- <0, 1 or 2 for only one ride>]

const Phase = BalloonRide.Phase
## How much the step of the rider and of the camera, in metres, may change from one picture to the next, and the most
## that the camera turns. A leap to the ladder begins with a jerk, but a soft one.
const RIDER_JOLT: float = 0.20
const CAMERA_JOLT: float = 0.10
const CAMERA_TURN: float = 0.05
## Rides with a character, and whether the player jumps as early as possible.
const RIDES: Array[Array] = [[&"timber", &"pip", false], [&"drift", &"bruno", true], [&"comet", &"ember", false]]

var _failed: int = 0
var _title: String = ""
var _worst: Dictionary[String, float] = {}
var _where: Dictionary[String, String] = {}


func _initialize() -> void:
	Settings.path = "user://balloon_settings_%d.cfg" % OS.get_process_id()
	Settings.ready()
	_play()


func _play() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in RIDES.size():
		if only.is_empty() or int(only[0]) == i:
			Settings.calm = i == 2
			await _ride(RIDES[i][0] as StringName, RIDES[i][1] as StringName, RIDES[i][2] as bool)
	print("%d failed" % _failed)
	quit(1 if _failed > 0 else 0)


func _ride(ride: StringName, character: StringName, early: bool) -> void:
	_title = "%s with %s" % [ride, character]
	_worst = {"rider": 0.0, "camera": 0.0, "turn": 0.0, "hand": 0.0, "foot": 0.0, "rim": 0.0}
	_where = {}
	var save: String = "user://balloon_save_%d.json" % OS.get_process_id()
	var profile: Profile = Profile.new(SaveStore.new(save))
	profile.owned.append(ride)
	profile.equipped = ride
	profile.owned_characters.append(character)
	profile.character_id = character
	Profile.use(profile)
	var run: SlopeRun = (load("res://core/slope_run.tscn") as PackedScene).instantiate() as SlopeRun
	root.add_child(run)
	for i: int in 20:
		await process_frame
	run.begin()
	var input: SteerInput = run.get_node("SteerInput") as SteerInput
	input.set_physics_process(false)
	var rider: SlopeRider = run.rider
	var balloon: BalloonRide = rider.balloon
	var view: RiderView = run.get_node("Rider") as RiderView
	var shown: BalloonView = run.get_node("Balloon") as BalloonView
	var camera: Camera3D = run.get_node("Camera") as Camera3D
	rider.elapsed = 60.0
	rider.distance = run.balloons.spot.z - 90.0
	rider.x = run.terrain.path_x(rider.distance)
	rider.y = run.terrain.height(rider.x, rider.distance)
	rider.start(1.0)
	rider.push()
	rider.forward_speed = 27.0
	run.remember()
	for i: int in 60:
		await process_frame
	var seen: Dictionary[Phase, bool] = {}
	var out_of_picture: int = 0
	var rope_seen: bool = false
	var before: Vector3 = view.position
	var camera_before: Transform3D = camera.transform
	var step: Vector3 = Vector3.ZERO
	var camera_step: Vector3 = Vector3.ZERO
	# A boost and a landing kick the camera on purpose, one picture later.
	var kicked: Array[int] = [0]
	run.boosted.connect(func() -> void: kicked[0] = 3)
	rider.landed.connect(func(_impact: float, _seconds: float) -> void: kicked[0] = 12)
	var after: float = 0.0
	for i: int in 60 * 60:
		# This player does not look for trees and stones, so after the landing a shield takes care of them.
		run.powers.shield = true
		input.steer = clampf((SlopeBot.balloon_goal(rider, run.terrain, run.coins) - rider.x) / 5.0, -1.0, 1.0)
		input.lifting = balloon.is_on() and run.coins.sky_above(rider, rider.forward_speed * 1.1) > 0.0
		if early and balloon.may_let_go():
			input.hop_pressed.emit()
		await process_frame
		seen[balloon.phase] = true
		var note: String = "%s %.2f s" % [Phase.find_key(balloon.phase), balloon.time]
		var middle: Vector3 = view.transform * Vector3(0.0, 1.0, 0.0)
		var aloft: bool = balloon.is_on() or (balloon.phase == Phase.LAND and balloon.time < 0.5)
		if i > 1:
			if aloft:
				_most("rider", (middle - before - step).length(), note)
			if kicked[0] <= 0 and (camera.get("_balloon_part") as SoftValue).value > 0.02:
				_most("camera", (camera.position - camera_before.origin - camera_step).length(), note)
		kicked[0] -= 1
		step = middle - before
		camera_step = camera.position - camera_before.origin
		if (camera.get("_balloon_part") as SoftValue).value > 0.02:
			_most("turn", camera.quaternion.angle_to(camera_before.basis.get_rotation_quaternion()), note)
		before = middle
		camera_before = camera.transform
		if not camera.is_position_in_frustum(middle):
			out_of_picture += 1
		rope_seen = rope_seen or (view.get("_rope") as Node3D).visible
		_look_at_limbs(view, balloon, note)
		if seen.has(Phase.LAND) and balloon.phase == Phase.NONE:
			after += 1.0 / 60.0
			if after > 3.0:
				break
	_check(seen.size() == Phase.size(), "every part of the ride came")
	_check(run.state == SlopeRun.State.RIDING, "still riding afterwards")
	_check(_worst["rider"] < RIDER_JOLT, "the rider moves softly, at most %.2f m, %s" % [_worst["rider"], _where["rider"]])
	_check(_worst["camera"] < CAMERA_JOLT, "the camera moves softly, at most %.2f m, %s" % [_worst["camera"], _where["camera"]])
	_check(_worst["turn"] < CAMERA_TURN, "the camera turns softly, at most %.3f, %s" % [_worst["turn"], _where["turn"]])
	_check(_worst["hand"] < 0.25, "hands on the rungs, %.2f m off, %s" % [_worst["hand"], _where.get("hand", "never")])
	_check(_worst["foot"] < 0.20, "feet on the rungs, %.2f m off, %s" % [_worst["foot"], _where.get("foot", "never")])
	_check(_worst["rim"] < 0.35, "hands in the basket, %.2f m off, %s" % [_worst["rim"], _where.get("rim", "never")])
	_check(out_of_picture == 0, "out of the picture %d times" % out_of_picture)
	_check(rope_seen and not (view.get("_rope") as Node3D).visible, "the ride hung on its rope, and does no more")
	_check(not shown.ladder.visible, "the ladder is gone")
	_check((view.get("_vehicle") as Node3D).position.length() < 0.6, "the ride is under the feet")
	var person: CharacterModel = view.get("_person") as CharacterModel
	_check(is_equal_approx(person.arms[0].stretch, 1.0) and is_equal_approx(person.legs[0].stretch, 1.0), "arms and legs have their own length again")
	_check(is_equal_approx(Engine.time_scale, 1.0), "the time runs as usual")
	run.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save))


## How far hands and feet are from where they should hold on.
func _look_at_limbs(view: RiderView, balloon: BalloonRide, note: String) -> void:
	var climbs: bool = balloon.phase == Phase.CLIMB and balloon.time > 1.1 and balloon.vault <= 0.0
	var hangs: bool = balloon.phase == Phase.DOWN and balloon.vault <= 0.0
	var sits: bool = balloon.phase == Phase.FLY and balloon.time > 0.4
	if not (climbs or hangs or sits):
		return
	var person: CharacterModel = view.get("_person") as CharacterModel
	var root_at: Transform3D = view.transform * (view.get("_person_root") as Node3D).transform
	var pose: BalloonPose = view.get("_aloft") as BalloonPose
	for i: int in 2:
		_most("rim" if sits else "hand", person.grip(i, root_at).distance_to(pose.hands[i]), note)
		if climbs:
			_most("foot", (root_at * person.body.transform * person.legs[i].foot()).distance_to(pose.feet[i]), note)


func _most(what: String, value: float, note: String) -> void:
	if value > _worst[what] or not _where.has(what):
		_worst[what] = maxf(value, _worst[what])
		_where[what] = note


func _check(good: bool, what: String) -> void:
	print("ok  " if good else "FAIL ", _title, ": ", what)
	if not good:
		_failed += 1
