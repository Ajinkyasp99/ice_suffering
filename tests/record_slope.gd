extends SceneTree
## Plays the slope with a simple bot. Use with --write-movie.
## life_<kind of scene> shows a scene on the mountains, life_<kind>_<n> its n-th place.
## plane_<seconds of flight> takes the first aeroplane, with _roll it turns over in the air, and plane_ghost has a ghost beside it.
## balloon_<seconds of flight> takes the first hot air balloon, with _<phase>_<n> from n tenths of a second into that part, and balloon_ghost has a ghost beside it.
## Modes: home, gallery, or ride / fly / ice / flips / crash / tree / ghost / ghostfall / brake / sharp / avalanche / buried / hit, which take a ride and a character: tree comet ember.


class Bot extends Node:
	var run: SlopeRun
	var input: SteerInput
	var ui: GameUi
	var mode: String

	var _time: float = 0.0
	var _shown: int = -1
	var _flew: bool = false
	var _key_down: bool = false

	func _physics_process(delta: float) -> void:
		_time += delta
		if mode == "home":
			return
		if mode == "gallery":
			_gallery()
			return
		if run.state == SlopeRun.State.HOME and _time > 0.6:
			run.begin()
			# Just before the first avalanche.
			if mode == "avalanche" or mode == "buried" or mode == "hit":
				_go_to_avalanche()
			elif mode == "wonder":
				run._aurora.value = 0.4
				run.avalanche._index = 1
				_go_to(_lights_at() - 45.0)
			elif mode.begins_with("look_"):
				_go_to(_scene_at() + 35.0)
				_look_closer()
			elif mode.begins_with("route_"):
				var kind: int = Route.KINDS.find(StringName(mode.split("_")[1]))
				_go_to(Route.middle(kind, 0) - Route.HALVES[kind] - 75.0)
			elif mode.begins_with("life_"):
				_go_to(_scene_at())
			elif mode.begins_with("plane"):
				run.tuning.plane_seconds = maxf(float(mode.split("_")[1]) if mode.contains("_") else 12.0, 4.0)
				_go_to(run.planes.spot.z - 55.0)
				_catch_up()
			elif mode.begins_with("balloon"):
				run.tuning.balloon_seconds = maxf(float(mode.split("_")[1]) if mode.contains("_") else 16.0, 5.0)
				_go_to(run.balloons.spot.z - 60.0)
				_catch_up()
				_skip_to()
		if mode == "buried" and run.avalanche.left > 0.0 and run.avalanche.left < Avalanche.SECONDS - 2.0:
			run.avalanche.gap = minf(run.avalanche.gap, 0.1)
		# A crash while the avalanche is still far behind.
		if mode == "hit" and run.avalanche.left > 0.0 and run.avalanche.left < Avalanche.SECONDS - 3.0 and not run.rider.finished:
			run.rider.crash()
		if mode == "fly" and run.rider.distance > 60.0 and not _flew:
			_flew = true
			run.jets.spot = Vector3(run.rider.x, run.rider.y, run.rider.distance)
		if mode == "crash" and run.rider.distance > 120.0 and run.state == SlopeRun.State.RIDING:
			run.rider.crash()
		var goal: float = run.terrain.path_x(run.rider.distance + 30.0) + 6.0 * sin(run.rider.distance * 0.021)
		if mode == "ice" or mode == "flips":
			goal = run.terrain.path_x(run.rider.distance + 22.0)
		if run.rider.jet_left > 0.0:
			goal = run.coins.sky_x(run.rider.distance + 14.0)
		if mode == "flips" and not run.rider.grounded:
			run.flips.start(1 if int(run.rider.distance / 90.0) % 2 == 0 else -1, run.rider)
		# Holds the real S key from 7 to 11 s.
		if mode == "brake" and _key_down != (_time > 7.0 and _time < 11.0):
			_key_down = not _key_down
			var key: InputEventKey = InputEventKey.new()
			key.keycode = KEY_S
			key.physical_keycode = KEY_S
			key.pressed = _key_down
			Input.parse_input_event(key)
		if mode == "tree":
			goal = SlopeBot.next_obstacle(run.get_node("Scenery") as Scenery, run.rider)
		if run.rider.plane.is_falling():
			var end: Vector3 = run.rider.plane.forecast(run.rider)
			goal = run.rider.x + 2.0 * (run.terrain.path_x(end.y) - end.x)
		elif mode.begins_with("plane"):
			goal = run.coins.sky_x(run.rider.distance + run.rider.forward_speed * 0.4) if run.rider.plane.is_seated() else run.terrain.path_x(run.rider.distance + 12.0)
		elif mode.begins_with("balloon"):
			goal = SlopeBot.balloon_goal(run.rider, run.terrain, run.coins)
			input.lifting = run.rider.balloon.is_on() and run.coins.sky_above(run.rider, run.rider.forward_speed * 1.1) > 0.0
		input.steer = clampf((goal - run.rider.x) / 6.0, -1.0, 1.0)
		if mode.ends_with("_roll") and run.rider.plane.phase == PlaneRide.Phase.FLY and run.rider.plane.time > 2.0 and run.rider.plane.time < 5.0:
			input.steer = 1.0
		# Full turns from one side to the other.
		if mode == "sharp" and run.state == SlopeRun.State.RIDING:
			input.steer = 1.0 if fmod(_time, 3.0) < 1.5 else -1.0

	## Steps the rules without a picture until this part of the balloon ride.
	func _skip_to() -> void:
		var words: PackedStringArray = mode.split("_")
		if words.size() < 4:
			return
		var part: BalloonRide.Phase = BalloonRide.Phase[words[2].to_upper()]
		var ride: BalloonRide = run.rider.balloon
		for i: int in 60 * 60:
			if ride.phase == part and ride.time >= float(words[3]) / 10.0:
				return
			input.steer = clampf((SlopeBot.balloon_goal(run.rider, run.terrain, run.coins) - run.rider.x) / 6.0, -1.0, 1.0)
			input.lifting = ride.is_on() and run.coins.sky_above(run.rider, run.rider.forward_speed * 1.1) > 0.0
			run._physics_process(1.0 / 60.0)

	## Rides right behind the ghost, which takes a plane or a balloon of its own.
	func _catch_up() -> void:
		if run.ghost == null:
			return
		while run.ghost.place(run.rider.elapsed).z < run.rider.distance + 14.0 and run.rider.elapsed < run.ghost.seconds():
			run.rider.elapsed += 0.1
		run.remember()

	## look_<kind>_<n> is a close view, from beside the scene. With _l it shows the left mountain.
	func _look_closer() -> void:
		var eye: Camera3D = Camera3D.new()
		eye.fov = 50.0
		run.add_child(eye)
		eye.make_current()
		var kind: int = LifeLine.KINDS.find(StringName(mode.split("_")[1]))
		run.get_tree().process_frame.connect(func() -> void:
			var scene: LifeScene = run.get_node("Life")._scenes[kind]
			var side: float = -1.0 if mode.ends_with("_l") else 1.0
			var d: float = scene.distance - 11.0
			var x: float = run.terrain.path_x(d) + side * 14.0
			eye.position = Vector3(x, run.terrain.height(x, d) + 5.0, run.view_distance - d)
			eye.look_at(Vector3(scene.position.x + side * 28.0, run.terrain.height(scene.position.x + side * 27.0, scene.distance) + 1.2, run.view_distance - scene.distance - 1.0)))

	## The first place in the night where the northern lights may come.
	func _lights_at() -> float:
		var rider: SlopeRider = SlopeRider.new(run.tuning, run.terrain)
		rider.distance = 2 * SkyMood.EVERY + Wonder.FROM + 20.0
		for i: int in 3:
			run.jets.step(rider)
		while not run.wonder._is_good_place(rider):
			rider.distance += 5.0
			run.jets.step(rider)
		return rider.distance

	## The distance from which the wanted scene is seen best.
	func _scene_at() -> float:
		var words: PackedStringArray = mode.split("_")
		var round_: int = int(words[2]) if words.size() > 2 else 0
		return run.life.spot(LifeLine.KINDS.find(StringName(words[1])) + round_ * LifeLine.KINDS.size()).distance - 120.0

	func _go_to(distance: float) -> void:
		var rider: SlopeRider = run.rider
		rider.elapsed = 60.0
		rider.distance = distance
		rider.x = run.terrain.path_x(distance)
		rider.y = run.terrain.height(rider.x, distance)
		rider.start(1.0)
		rider.push()
		rider.forward_speed = 27.0
		run.remember()

	## Puts the rider on the ice, a second before the place where the first avalanche starts.
	func _go_to_avalanche() -> void:
		var scout: SlopeRider = SlopeRider.new(run.tuning, run.terrain)
		var wall: Avalanche = Avalanche.new(run.terrain)
		scout.distance = Avalanche.FIRST
		while not wall.is_on():
			scout.distance += 0.5
			wall.step(0.01, scout)
		var rider: SlopeRider = run.rider
		rider.elapsed = 100.0
		rider.distance = scout.distance - 30.0
		rider.x = run.terrain.path_x(rider.distance)
		rider.y = run.terrain.height(rider.x, rider.distance)
		rider.start(1.0)
		rider.push()
		rider.forward_speed = 30.0
		run.remember()

	## Every shop item for a third of a second.
	func _gallery() -> void:
		var catalog: Catalog = Profile.shared().catalog
		var wanted: int = int(_time * 3.0)
		if wanted == _shown or wanted >= catalog.rides.size() + catalog.characters.size():
			return
		_shown = wanted
		if wanted == 0:
			ui._open_garage(&"rides")
		elif wanted == catalog.rides.size():
			ui._open_garage(&"characters")
		ui._garage._choose(catalog.rides[wanted] if wanted < catalog.rides.size() else catalog.characters[wanted - catalog.rides.size()])


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var profile: Profile = Profile.new(SaveStore.new("user://recording_%d.json" % OS.get_process_id()))
	profile.coins = 5000
	profile.best = 420
	if args.size() > 2:
		profile.owned.append(StringName(args[1]))
		profile.levels[StringName(args[1])] = PackedInt32Array([3, 3, 3])
		profile.equipped = StringName(args[1])
		profile.owned_characters.append(StringName(args[2]))
		profile.character_id = StringName(args[2])
	Profile.use(profile)
	if args.size() > 0 and args[0].contains("ghost"):
		_add_ghost(profile, 8.0 if args[0] == "ghostfall" else 100.0 if args[0] == "plane_ghost" else 220.0 if args[0] == "balloon_ghost" else 40.0)
	Settings.path = "user://recording_settings.cfg"
	var scene: SlopeRun = (load("res://core/slope_run.tscn") as PackedScene).instantiate() as SlopeRun
	var bot: Bot = Bot.new()
	bot.run = scene
	bot.mode = args[0] if args.size() > 0 else "ride"
	bot.input = scene.get_node("SteerInput") as SteerInput
	bot.ui = scene.get_node("Overlay/Ui") as GameUi
	# After the real input, before the run.
	bot.process_physics_priority = -15
	root.add_child(scene)
	root.add_child(bot)


## A ride that is a little faster, with flips and a flight, to ride against.
func _add_ghost(profile: Profile, seconds: float) -> void:
	var tuning: Tuning = load("res://data/slope_tuning.tres") as Tuning
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var rider: SlopeRider = SlopeRider.new(tuning, terrain)
	var flips: Flips = Flips.new(tuning)
	var track: GhostTrack = GhostTrack.new(7, &"comet", &"waddle")
	var planes: PlaneLine = PlaneLine.new(terrain)
	var balloons: BalloonLine = BalloonLine.new(terrain)
	rider.start(1.08)
	track.record(rider, 0.0)
	for i: int in roundi(seconds * 60.0):
		rider.steer = clampf((terrain.path_x(rider.distance + 22.0) - rider.x) / 6.0, -1.0, 1.0)
		rider.step(1.0 / 60.0)
		if balloons.step(rider):
			rider.call_balloon()
		if planes.step(rider):
			rider.board(planes.take())
		if not rider.grounded and not rider.is_flying():
			flips.start(1, rider)
		if i == 60 * 11:
			rider.start_jet()
		flips.step(1.0 / 60.0, rider)
		track.record(rider, flips.view_turn(1.0))
	track.crashed = true
	track.finish(rider, 0.0)
	profile.best = track.distance
	profile.keep_ghost(track, false)
