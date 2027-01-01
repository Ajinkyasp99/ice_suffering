extends SceneTree
## Plays the aeroplane and the parachute in the real scene, once with each kind of ride, and watches what is drawn:
## nothing jumps, the rider stays in the picture, the hands hold on, and afterwards everything is as before.
## Usage: godot --headless --fixed-fps 60 --path . --script res://tests/flight_flow.gd

const Phase = PlaneRide.Phase
## How much the step of the rider and of the camera, in metres, may change from one picture to the next. A steep slope
## makes long steps, but only a jolt changes them suddenly. And the most that the camera turns.
const RIDER_JOLT: float = 0.30
const CAMERA_JOLT: float = 0.20
const CAMERA_TURN: float = 0.05
const RIDES: Array[Array] = [[&"timber", &"pip"], [&"drift", &"bruno"], [&"comet", &"ember"]]

var _failed: int = 0


func _initialize() -> void:
	Settings.path = "user://flight_settings.cfg"
	Settings.ready()
	_play()


func _play() -> void:
	for i: int in RIDES.size():
		Settings.calm = i == 2
		await _fly(RIDES[i][0] as StringName, RIDES[i][1] as StringName, i == 0)
	print("%d failed" % _failed)
	quit(1 if _failed > 0 else 0)


func _fly(ride: StringName, character: StringName, turns_over: bool) -> void:
	var profile: Profile = Profile.new(SaveStore.new("user://flight_save_%d.json" % OS.get_process_id()))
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
	var plane: PlaneRide = rider.plane
	var view: RiderView = run.get_node("Rider") as RiderView
	var shown: PlaneView = run.get_node("Plane") as PlaneView
	var camera: Camera3D = run.get_node("Camera") as Camera3D
	rider.elapsed = 60.0
	rider.distance = run.planes.spot.z - 90.0
	rider.x = run.terrain.path_x(rider.distance)
	rider.y = run.terrain.height(rider.x, rider.distance)
	rider.start(1.0)
	rider.push()
	rider.forward_speed = 27.0
	run.remember()
	for i: int in 60:
		await process_frame
	var worst: Dictionary[String, float] = {"rider": 0.0, "camera": 0.0, "turn": 0.0, "stick": 0.0, "handle": 0.0}
	var where: Dictionary[String, String] = {}
	var seen: Dictionary[Phase, bool] = {}
	var out_of_picture: int = 0
	var spun: bool = false
	var before: Vector3 = view.position
	var camera_before: Transform3D = camera.transform
	var step: Vector3 = Vector3.ZERO
	var camera_step: Vector3 = Vector3.ZERO
	# A boost kicks the camera on purpose, one picture later.
	var kicked: Array[int] = [0]
	run.boosted.connect(func() -> void: kicked[0] = 3)
	var after: float = 0.0
	for i: int in 60 * 45:
		var goal: float = run.terrain.path_x(rider.distance + 12.0)
		if plane.is_falling():
			var end: Vector3 = plane.forecast(rider)
			goal = rider.x + 2.0 * (run.terrain.path_x(end.y) - end.x)
		# This player does not look for trees and stones, so after the landing a shield takes care of them.
		run.powers.shield = true
		input.steer = clampf((goal - rider.x) / 5.0, -1.0, 1.0)
		if turns_over and plane.phase == Phase.FLY and plane.time > 2.4 and plane.spins == 0:
			input.steer = 1.0
		await process_frame
		spun = spun or plane.spins > 0
		seen[plane.phase] = true
		var note: String = "%s %.2f s" % [Phase.find_key(plane.phase), plane.time]
		var middle: Vector3 = view.transform * Vector3(0.0, 1.0, 0.0)
		if i > 1:
			# Afterwards the ride goes over ramps again, which throw the rider up on purpose.
			if after == 0.0:
				_most(worst, where, "rider", (middle - before - step).length(), note)
			if kicked[0] <= 0 and (camera.get("_plane_part") as SoftValue).value > 0.02:
				_most(worst, where, "camera", (camera.position - camera_before.origin - camera_step).length(), note)
		kicked[0] -= 1
		step = middle - before
		camera_step = camera.position - camera_before.origin
		_most(worst, where, "turn", camera.quaternion.angle_to(camera_before.basis.get_rotation_quaternion()), note)
		before = middle
		camera_before = camera.transform
		if not camera.is_position_in_frustum(middle):
			out_of_picture += 1
		var person: CharacterModel = view.get("_person") as CharacterModel
		var root_at: Transform3D = (view.get("_person_root") as Node3D).transform
		for hand: int in 2:
			var held: Vector3 = person.grip(hand, root_at)
			if plane.phase == Phase.FLY and plane.time > 0.3:
				_most(worst, where, "stick", held.distance_to(RiderView.ON_STICK * Vector3(-1.0 if hand == 0 else 1.0, 1.0, 1.0)), note)
			if plane.phase == Phase.CHUTE and plane.time > 0.8:
				_most(worst, where, "handle", absf(held.y - RiderView.ON_HANDLE.y + RiderView.PULL_DOWN * (view.get("_pulls")[hand] as SoftValue).value), note)
		if seen.has(Phase.LAND) and not plane.is_on():
			after += 1.0 / 60.0
			if after > 3.4:
				break
	var title: String = "%s with %s" % [ride, character]
	_check(seen.size() == Phase.size(), "%s: every part of the flight came" % title)
	_check(spun == turns_over, "%s: full roll" % title)
	_check(run.state == SlopeRun.State.RIDING, "%s: still riding afterwards" % title)
	_check(worst["rider"] < RIDER_JOLT, "%s: the rider moves softly, at most %.2f m, %s" % [title, worst["rider"], where["rider"]])
	_check(worst["camera"] < CAMERA_JOLT, "%s: the camera moves softly, at most %.2f m, %s" % [title, worst["camera"], where["camera"]])
	_check(worst["turn"] < CAMERA_TURN, "%s: the camera turns softly, at most %.3f, %s" % [title, worst["turn"], where["turn"]])
	_check(worst["stick"] < 0.2, "%s: hands on the stick, %.2f m off, %s" % [title, worst["stick"], where["stick"]])
	_check(worst["handle"] < 0.35, "%s: hands on the handles, %.2f m off, %s" % [title, worst["handle"], where["handle"]])
	_check(out_of_picture == 0, "%s: out of the picture %d times" % [title, out_of_picture])
	_check(not shown.chute.visible, "%s: the parachute is gone" % title)
	_check(not (view.get("_chute_pack") as Node3D).visible, "%s: and so is its pack" % title)
	_check((view.get("_vehicle") as Node3D).position.length() < 0.6, "%s: the ride is under the feet" % title)
	_check(run.shade.z == 0.0, "%s: no shadow is left" % title)
	_check(is_equal_approx(Engine.time_scale, 1.0), "%s: the time runs as usual" % title)
	run.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://flight_save_%d.json" % OS.get_process_id()))


func _most(worst: Dictionary[String, float], where: Dictionary[String, String], what: String, value: float, note: String) -> void:
	if value > worst[what] or not where.has(what):
		worst[what] = maxf(value, worst[what])
		where[what] = note


func _check(good: bool, what: String) -> void:
	print("ok  " if good else "FAIL ", what)
	if not good:
		_failed += 1
