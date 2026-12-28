extends SceneTree
## Plays the slope with a simple bot. Use with --write-movie.
## Modes: home, gallery, or ride / fly / ice / flips / crash / tree, which take a ride and a character: tree comet ember.


class Bot extends Node:
	var run: SlopeRun
	var input: SteerInput
	var ui: GameUi
	var mode: String

	var _time: float = 0.0
	var _shown: int = -1
	var _flew: bool = false

	func _physics_process(delta: float) -> void:
		_time += delta
		if mode == "home":
			return
		if mode == "gallery":
			_gallery()
			return
		if run.state == SlopeRun.State.HOME and _time > 0.6:
			run.begin()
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
		if mode == "tree":
			goal = SlopeBot.next_obstacle(run.get_node("Scenery") as Scenery, run.rider)
		input.steer = clampf((goal - run.rider.x) / 6.0, -1.0, 1.0)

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
