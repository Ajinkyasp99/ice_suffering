extends SceneTree
## Plays the whole loop by clicking the real buttons: shop, upgrade, start, tree, results, start again.
## Usage: godot --headless --fixed-fps 60 --path . --script res://tests/play_flow.gd

const SAVE: String = "user://flow_save.json"

var _failed: int = 0


func _initialize() -> void:
	for part: String in ["", "_ghost", "_ghost_week"]:
		for ending: String in [".json", ".json.new", ".json.backup"]:
			var path: String = SAVE.get_basename() + part + ending
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var profile: Profile = Profile.new(SaveStore.new(SAVE))
	profile.coins = 3000
	Profile.use(profile)
	Settings.path = "user://flow_settings.cfg"
	Settings.ready()
	change_scene_to_file("res://core/slope_run.tscn")
	_play(profile)


func _play(profile: Profile) -> void:
	await _wait(0.8)
	_check(_run().state == SlopeRun.State.HOME, "starts on the home screen")
	var usual_size: Vector2i = root.size
	for size: Vector2i in [Vector2i(540, 960), Vector2i(540, 1200), Vector2i(1280, 720)]:
		await _check_logo(size)
	root.size = usual_size
	await _wait(0.3)
	var fade: ColorRect = _run().get_node("Overlay/Ui").get("_fade") as ColorRect
	_check(RenderingServer.get_default_clear_color().is_equal_approx(Color(fade.color, 1.0)), "the empty picture between two rides has the colour of the fade")

	await _click("Garage")
	await _click("Riders")
	await _click("Bruno")
	_check(profile.coins == 3000, "looking costs nothing")
	await _click("Buy")
	await _click("Cancel")
	_check(profile.coins == 3000 and profile.character_id == &"pip", "cancel buys nothing")
	await _click("Buy")
	await _click("Buy", true)
	_check(profile.coins == 2200 and profile.character_id == &"bruno", "character bought once and worn")
	await _click("Rides")
	await _click("Blue Drift")
	await _click("Buy")
	await _click("Buy", true)
	_check(profile.coins == 1700 and profile.equipped == &"drift", "board bought and in use")
	await _click("Aurora")
	await _click("Buy", false, false)
	_check(profile.coins == 1700, "a ride that costs too much is refused")
	await _click("Rides")
	var cost: int = profile.upgrade_cost(&"launch")
	await _click("Speed")
	_check(profile.level(&"launch") == 1 and profile.coins == 1700 - cost, "upgrade bought")
	await _click("Close garage")

	var before: int = profile.coins
	await _click("Goals")
	await _click("Open today's gift")
	await _click("Next gift tomorrow")
	_check(profile.coins == before + 40, "the gift is opened once")
	await _click("Close")
	await _click("Settings")
	await _click("Less motion")
	_check(Settings.calm, "a setting is changed")
	await _click("Less motion")
	_check(not Settings.calm, "and back")
	await _click("Close")
	before = profile.coins

	await _start()
	_check(_run().state == SlopeRun.State.RIDING, "one tap starts the ride")
	_check(_run().ghost == null, "the first ride has no ghost")
	var input: SteerInput = _run().get_node("SteerInput") as SteerInput
	input.set_physics_process(false)
	for i: int in 60 * 60:
		if _run().state != SlopeRun.State.RIDING:
			break
		var goal: float = SlopeBot.next_obstacle(_run().get_node("Scenery") as Scenery, _run().rider)
		input.steer = clampf((goal - _run().rider.x) / 3.0, -1.0, 1.0)
		await physics_frame
	_check(_run().rider.has_crashed, "hitting a tree or rock ends the run (at %.0f m)" % _run().rider.distance)
	_check(profile.runs == 1 and profile.coins > before, "money is kept after a crash (+%d)" % (profile.coins - before))
	await _wait(3.5)
	await _click("Ride again")
	await _wait(1.0)
	_check(_run().state == SlopeRun.State.RIDING and _run().rider.distance < 200.0, "a new ride starts at once")
	_check(_run().ghost != null and _run().ghost.distance == profile.best, "the first ride is the ghost of the next")
	await _wait(2.0)
	(_run().get_node("Overlay/Ui") as GameUi).toggle_pause()
	var stopped: float = _run().rider.distance
	await _wait(0.1)
	var gap: float = _run().ghost_gap()
	await _wait(0.4)
	_check(_run().ghost_gap() == gap and absf(gap) < 100.0, "the ghost waits in the pause (%.1f m)" % gap)
	_check(paused and _run().rider.distance == stopped, "pause stops the run")
	await _click("Back to start")
	await _wait(1.0)
	_check(not paused and profile.runs == 2 and _run().state == SlopeRun.State.HOME, "leaving from pause keeps the money")

	var best: int = profile.best
	await _click("Goals")
	await _click("Ride this slope")
	await _wait(1.0)
	_check(_run().state == SlopeRun.State.RIDING and _run().run_seed == Weekly.slope_seed(), "the slope of the week starts")
	_check(_run().ghost == null, "without the ghost of the usual slope")
	await _wait(1.0)
	(_run().get_node("Overlay/Ui") as GameUi).toggle_pause()
	await _click("Back to start")
	await _wait(1.0)
	_check(profile.best == best and profile.best_of_week() > 0, "it keeps its own best (%d m)" % profile.best_of_week())
	await _click("Back to the usual slope")
	await _wait(1.0)
	_check(_run().state == SlopeRun.State.HOME and _run().run_seed == 7, "back on the usual slope")

	var saved: Profile = Profile.new(SaveStore.new(SAVE))
	_check(saved.coins == profile.coins and saved.character_id == &"bruno" and saved.equipped == &"drift" and saved.level(&"launch") == 1, "all of it is saved")
	print("RESULT play_flow, %d failed" % _failed)
	quit(1 if _failed > 0 else 0)


## The logo may cover neither the rider's face nor the purse and the buttons.
func _check_logo(size: Vector2i) -> void:
	root.size = size
	await _wait(1.2)
	var ui: GameUi = _run().get_node("Overlay/Ui") as GameUi
	var logo: Rect2 = ui._logo.get_global_rect()
	var ears: Vector2 = ui.camera.unproject_position(Vector3(_run().view_x, _run().view_y + 2.75, 0.0))
	var column: Rect2 = ui._home.get_global_rect()
	column = column.grow_side(SIDE_TOP, ui._home.get_combined_minimum_size().y - column.size.y)
	var free: bool = logo.size.y > UiKit.px(100) and not logo.intersects(column) and not logo.intersects(ui._bar.get_global_rect())
	_check(free and not logo.has_point(ears), "the logo covers nothing at %s (logo %s, ears %s)" % [size, logo, ears])


func _run() -> SlopeRun:
	return current_scene as SlopeRun


func _wait(seconds: float) -> void:
	for i: int in ceili(seconds * 60.0):
		await process_frame


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		_failed += 1


func _start() -> void:
	_mouse(Vector2(root.get_visible_rect().size.x * 0.5, 330.0), true)
	await _wait(0.05)
	_mouse(Vector2(root.get_visible_rect().size.x * 0.5, 330.0), false)
	await _wait(0.3)


## Clicks the middle of the visible button that shows this text. "last" picks the newest one, for questions.
func _click(text: String, last: bool = false, must_work: bool = true) -> void:
	var found: Array[Button] = []
	for node: Node in current_scene.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.is_visible_in_tree() and not button.is_queued_for_deletion() and _shows(button, text):
			found.append(button)
	if found.is_empty():
		if must_work:
			_check(false, "button '%s' is on screen" % text)
		return
	var target: Button = found[-1] if last else found[0]
	var scroll: Node = target
	while scroll != null and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	if scroll != null:
		(scroll as ScrollContainer).ensure_control_visible(target)
		await _wait(0.1)
	var at: Vector2 = target.get_global_rect().get_center()
	_mouse(at, true)
	await _wait(0.05)
	_mouse(at, false)
	await _wait(0.4)


func _shows(button: Button, text: String) -> bool:
	if button.text == text or button.tooltip_text == text:
		return true
	for label: Node in button.find_children("*", "Label", true, false):
		if (label as Label).text == text:
			return true
	return false


func _mouse(at: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(event, true)
