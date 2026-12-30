class_name SlopeRun
extends Node3D
## One visit to the slope: home, ride, finish. Steps the rules at a fixed rate and exposes
## smoothed values for drawing. The snow scrolls past the rider, so nothing moves far from the origin.

signal state_changed
signal boosted
signal finished(summary: Dictionary)
signal snow_burst(place: Vector3)
## A new sign has come into range.
signal board_ahead(board: TrailSigns.Board)
## The rider is just in front of a sign.
signal sign_reached(kind: StringName)
## Took off from the lip of a ramp.
signal ramp_jumped
signal hopped
## The ice sticks went into the ice.
signal stick_planted
## The rider breathed out, here.
signal breathed(mouth: Vector3)
## Snow flew off the fur, here.
signal shed(place: Vector3)
## Landed from a very long jump.
signal big_landing
## Passed something solid with less than a metre to spare. Counts all of this run.
signal close_call(count: int)
## Went past the best distance for the first time.
signal best_beaten
## A goal was reached in the middle of a run. It is paid at the end.
signal goal_reached(goal: Goals.Goal)

enum State { HOME, RIDING, DONE }

const SIGN_RANGE: float = 400.0

@export var tuning: Tuning
@export var run_seed: int = 7

var state: State = State.HOME
var terrain: SlopeTerrain
var rider: SlopeRider
var coins: CoinLine
var jets: JetLine
var flips: Flips
var rush: Rush = Rush.new()
var powers: Powers
var avalanche: Avalanche
var mood: SkyMood = SkyMood.new()
## The recorded run that rides along, or null.
var ghost: GhostTrack
var close_calls: int = 0
## The avalanche ended this run.
var buried: bool = false
## The distance to beat on this slope.
var best: int = 0
## Signs that are still ahead.
var boards: Array[TrailSigns.Board] = []
var slow: SlowTime = SlowTime.new()
var previous_distance: float = 0.0
var crash_speed: float = 0.0
## How far a fall has started, 0 to 1, and where the rider (x, metres ahead) and the empty ride lie. For shadows.
var fallen: float = 0.0
var fallen_spots: Vector4 = Vector4.ZERO
## Where the ice sticks are in the ice right now, for the powder. Set by the rider view.
var stick_hits: PackedVector3Array = []
## Where a hand drags on the ice right now, for the powder. Set by the rider view.
var hand_hits: PackedVector3Array = []
## Set while a menu other than home is open, so that a press does not start a run.
var locked: bool = false

## Values between the last two physics ticks. Views read these in _process.
var view_distance: float = 0.0
var view_x: float = 0.0
var view_y: float = 0.0
## Sideways speed, for leaning into turns.
var view_side: float = 0.0
## Seconds since the start of the ride. Stands still at home, in a pause and after a fall.
var view_elapsed: float = 0.0
## 0 when slow, 1 at the speed cap.
var pace: float = 0.0

var _previous_x: float = 0.0
var _previous_y: float = 0.0
var _previous_side: float = 0.0
var _previous_elapsed: float = 0.0
## This ride, which may become the next ghost.
var _track: GhostTrack
var _signs: TrailSigns
var _signs_to: float = 0.0
var _trace_wait: float = 0.0
var _best_beaten: bool = false
var _goals_seen: Array[Goals.Goal] = []
var _goal_wait: float = 0.0

@onready var _input: SteerInput = $SteerInput


## Runs before the children's _ready, so views can connect to these objects.
func _enter_tree() -> void:
	process_priority = -10
	process_physics_priority = -10
	Settings.ready()
	if Weekly.chosen:
		run_seed = Weekly.slope_seed()
	best = Profile.shared().best_of_week() if Weekly.chosen else Profile.shared().best
	terrain = SlopeTerrain.new(run_seed)
	rider = SlopeRider.new(tuning, terrain)
	coins = CoinLine.new(terrain)
	jets = JetLine.new(terrain)
	flips = Flips.new(tuning)
	flips.show = not Settings.calm
	powers = Powers.new(terrain)
	avalanche = Avalanche.new(terrain)
	_signs = TrailSigns.new(terrain)
	_find_signs()
	_previous_x = rider.x
	_previous_y = rider.y
	view_x = rider.x
	view_y = rider.y


func _ready() -> void:
	_input.hop_pressed.connect(func() -> void:
		if state != State.RIDING:
			return
		if rider.hop():
			hopped.emit()
			Trace.write("hop")
		elif flips.start(1, rider) or flips.direction != 0:
			_input.flick_was_a_flip())
	_input.push_pressed.connect(func() -> void:
		if state != State.RIDING:
			return
		if rider.grounded:
			rider.push()
			Trace.write("push")
		else:
			flips.start(1, rider))
	_input.dive_pressed.connect(func() -> void:
		if state == State.RIDING and (flips.start(-1, rider) or flips.direction != 0):
			_input.pull_was_a_flip())
	flips.started.connect(func(way: int) -> void: Trace.write("flip %s" % ("back" if way > 0 else "front")))
	rider.launched.connect(_on_left_ground)
	rider.landed.connect(func(_impact: float, seconds: float) -> void:
		if seconds > 0.5:
			Trace.write("landed after %.1f s at %.0f m" % [seconds, rider.distance]))
	rider.crashed.connect(_on_crashed)
	flips.scored.connect(func(_way: int, _chain: int) -> void: rush.add(Rush.FLIP))
	rush.started.connect(func() -> void: Trace.write("rush at %.0f m" % rider.distance))
	powers.taken.connect(func(kind: StringName) -> void: Trace.write("%s at %.0f m" % [kind, rider.distance]))
	avalanche.started.connect(func() -> void: Trace.write("avalanche at %.0f m" % rider.distance))
	avalanche.escaped.connect(func() -> void: Trace.write("escaped at %.0f m" % rider.distance))
	avalanche.caught.connect(func() -> void:
		buried = true
		Trace.write("buried at %.0f m" % rider.distance)
		rider.crash())
	_show_mood(0.0)
	print("BOOT_OK Godot %s | %s | %s" % [
		Engine.get_version_info()["string"],
		RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name(),
	])
	_to_trace(Profile.shared())


func _to_trace(profile: Profile) -> void:
	Trace.write("home coins=%d best=%d runs=%d ride=%s character=%s launch=%d" % [profile.coins, profile.best, profile.runs, profile.equipped, profile.character_id, profile.level(&"launch")])


func begin() -> void:
	if state != State.HOME or locked:
		return
	var profile: Profile = Profile.shared()
	rider.glide = profile.strength(&"glide")
	rider.start(profile.strength(&"launch"))
	flips.show = not Settings.calm
	ghost = profile.ghost(Weekly.chosen, run_seed) if Settings.ghost else null
	_track = GhostTrack.new(run_seed, profile.equipped, profile.character_id)
	_track.record(rider, 0.0)
	Trace.write("start")
	if ghost != null:
		Trace.write("ghost of %d m, %.0f s" % [ghost.distance, ghost.seconds()])
	_enter(State.RIDING)


## Leaves a run early. The money earned so far is kept.
func give_up() -> void:
	if state == State.RIDING:
		_finish()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if state == State.HOME and key.pressed and not key.echo and key.physical_keycode in [KEY_SPACE, KEY_ENTER]:
		begin()
		# The same press must not also make a hop.
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	remember()
	if state == State.RIDING:
		rider.steer = _input.steer
		rider.diving = _input.diving
		rider.braking = _input.braking
		rider.sprinting = _input.sprinting
		rider.step(delta)
		flips.step(delta, rider)
		_track.record(rider, flips.view_turn(1.0))
		rush.step(delta, rider)
		powers.step(delta, rider)
		avalanche.step(delta, rider)
		if rider.finished:
			return
		coins.magnet = powers.magnet_left > 0.0
		coins.worth = 2 if rush.is_on() else 1
		if not _best_beaten and best > 60 and rider.distance > best:
			_best_beaten = true
			best_beaten.emit()
		_watch_goals(delta)
		if jets.step(rider):
			rider.start_jet()
			coins.fill_sky(rider.distance, maxf(rider.forward_speed, tuning.jet_speed), tuning.jet_seconds)
			Trace.write("jetpack at %.0f m" % rider.distance)
		_pass_signs()
		_trace_state(delta)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	Engine.time_scale = slow.step(delta / Engine.time_scale)
	blend(Engine.get_physics_interpolation_fraction())
	var fast: float = clampf(inverse_lerp(tuning.fov_low_speed, tuning.speed_cap, rider.forward_speed), 0.0, 1.0)
	pace = fast if state == State.RIDING else 0.0
	_show_mood(view_distance)


## Keeps the values of the last step, which drawing blends with the new ones.
func remember() -> void:
	previous_distance = rider.distance
	_previous_x = rider.x
	_previous_y = rider.y
	_previous_side = rider.side_velocity
	_previous_elapsed = rider.elapsed


## Sets everything that is drawn to a moment between the last two steps, 0 to 1.
func blend(part: float) -> void:
	view_distance = lerpf(previous_distance, rider.distance, part)
	view_x = lerpf(_previous_x, rider.x, part)
	view_y = lerpf(_previous_y, rider.y, part)
	view_side = lerpf(_previous_side, rider.side_velocity, part)
	view_elapsed = lerpf(_previous_elapsed, rider.elapsed, part)


## Metres that the ghost is ahead. Below 0 when it is behind.
func ghost_gap() -> float:
	return ghost.place(view_elapsed).z - view_distance if ghost != null else 0.0


## The ghost has come to the place where its ride ended.
func ghost_over() -> bool:
	return ghost == null or view_elapsed > ghost.seconds()


func count_close_call() -> void:
	if state != State.RIDING or rider.jet_left > 0.0:
		return
	close_calls += 1
	rush.add(Rush.CLOSE_CALL)
	close_call.emit(close_calls)
	Trace.write("close call at %.0f m" % rider.distance)


## What goals look at.
func stats() -> Dictionary:
	return {
		"distance": int(rider.distance), "coins": coins.taken, "flips": flips.count, "close": close_calls,
		"rushes": rush.count, "air": int(rider.total_air_seconds),
	}


func _watch_goals(delta: float) -> void:
	_goal_wait -= delta
	if _goal_wait > 0.0:
		return
	_goal_wait = 0.25
	var now: Dictionary = stats()
	for goal: Goals.Goal in Profile.shared().goals.active:
		if not goal in _goals_seen and goal.with_run(now) >= goal.target():
			_goals_seen.append(goal)
			goal_reached.emit(goal)


## The light on the whole slope.
func _show_mood(distance: float) -> void:
	mood = SkyMood.at(distance)
	MoodLight.show(mood)


func _find_signs() -> void:
	while _signs_to < rider.distance + SIGN_RANGE:
		for board: TrailSigns.Board in _signs.between(_signs_to, _signs_to + 200.0):
			boards.append(board)
			board_ahead.emit(board)
		_signs_to += 200.0


## Announces each sign just before the rider gets there.
func _pass_signs() -> void:
	_find_signs()
	if boards.is_empty() or rider.distance < boards[0].distance - 26.0:
		return
	var board: TrailSigns.Board = boards.pop_front()
	if rider.jet_left > 0.0:
		return
	sign_reached.emit(board.kind)
	Trace.write("sign %s at %.0f m" % [board.kind, board.distance])


func _on_left_ground() -> void:
	for ahead: float in [0.0, 4.0]:
		var jump: Vector3 = terrain.kicker(floori((rider.distance - ahead) / SlopeTerrain.KICKER_CELL))
		var past: float = rider.distance - jump.x - SlopeTerrain.KICKER_LENGTH
		if jump.z > 0.0 and past > -3.0 and past < 6.0 and absf(rider.x - jump.y) < SlopeTerrain.KICKER_HALF_WIDTH + 1.0 and rider.climb > 5.0:
			ramp_jumped.emit()
			Trace.write("ramp jump at %.0f m" % rider.distance)
			return


func _on_crashed() -> void:
	crash_speed = rider.forward_speed
	slow.ask(0.35, 0.4, true)
	rider.forward_speed = 0.0
	snow_burst.emit(Vector3(view_x, view_y, 0.0))
	Trace.write("crash at %.0f m" % rider.distance)
	_finish()


func _finish() -> void:
	var profile: Profile = Profile.shared()
	var income: float = profile.strength(&"income")
	var summary: Dictionary = {
		"old_best": best,
		"weekly": Weekly.chosen,
		"buried": buried,
		"crashed": rider.has_crashed,
		"distance": int(rider.distance),
		"coins": Earnings.for_coins(coins.taken, income),
		"distance_money": Earnings.for_distance(tuning, rider.distance, income),
		"air_money": Earnings.for_air(tuning, rider.total_air_seconds, income),
		"air_seconds": rider.total_air_seconds,
		"flips": flips.count,
		"flip_money": Earnings.for_flips(tuning, flips.count, income),
		"close": close_calls,
		"close_money": Earnings.for_close_calls(tuning, close_calls, income),
		"escapes": avalanche.escapes,
		"escape_money": Earnings.for_escapes(tuning, avalanche.escapes, income),
		"goal_money": 0,
		"goals": [],
	}
	var earned: int = summary["coins"] + summary["distance_money"] + summary["air_money"] + summary["flip_money"] + summary["close_money"] + summary["escape_money"]
	for goal: Goals.Goal in profile.reach_goals(stats()):
		summary["goal_money"] += goal.pay()
		(summary["goals"] as Array).append(goal.text())
	summary["total"] = earned + summary["goal_money"]
	# Saved at once, before any animation, so closing the game now loses nothing.
	summary["new_best"] = profile.finish_run(summary["distance"], earned, Weekly.chosen)
	_track.crashed = rider.has_crashed
	_track.finish(rider, flips.view_turn(1.0))
	if profile.keep_ghost(_track, Weekly.chosen):
		Trace.write("new ghost of %d m" % _track.distance)
	Trace.write("finished %s" % JSON.stringify(summary))
	_enter(State.DONE)
	finished.emit(summary)


func _enter(new_state: State) -> void:
	state = new_state
	state_changed.emit()


func _trace_state(delta: float) -> void:
	_trace_wait -= delta
	if _trace_wait <= 0.0:
		_trace_wait = 0.1
		Trace.write("state d=%.1f x=%.2f v=%.1f steer=%.2f ice=%.1f path=%.1f jet=%.1f coins=%d" % [rider.distance, rider.x, rider.forward_speed, rider.steer, rider.on_ice, coins.sky_x(rider.distance + 14.0) if rider.jet_left > 0.0 else terrain.path_x(rider.distance + 25.0), rider.jet_left, coins.taken])
