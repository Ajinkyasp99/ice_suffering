class_name GameUi
extends Control
## Puts the screens together, places them for phone or laptop, and moves between them.

const EASE_SECONDS: float = 0.22
const FADE: Color = Color(0.86, 0.95, 1.0)
## Width of the column beside the rider on a laptop, for a window that is 1280 wide.
const COLUMN: float = 400.0
const GARAGE_HEIGHT: float = 412.0
const LOGO: Texture2D = preload("res://ui/logo.svg")

@export var run: SlopeRun
@export var rider_view: RiderView
@export var camera: SlopeCamera
@export var input: SteerInput
@export var quality: AutoQuality

## The next visit to the slope starts by itself, because the player asked for a ride.
static var _ride_at_once: bool = false
## The next visit opens the garage.
static var _garage_at_once: bool = false

var _profile: Profile = Profile.shared()
var _wide: bool = false
var _safe: Control
var _launch_area: Control
var _bar: HBoxContainer
var _home: HomeScreen
var _garage: GarageScreen
var _goals: GoalsScreen
var _settings: SettingsScreen
var _result: ResultScreen
var _hud: RideHud
var _wallet_text: Label
var _to_settings: Button
var _to_home: Button
var _close_garage: Button
var _logo: TextureRect
var _keys: PanelContainer
var _pause: Control
var _fade: ColorRect
var _shown_coins: float
var _screen: Control
var _bottom: float = 0.0
var _leaving: bool = false
var _last_back: int = -1000


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shown_coins = _profile.coins
	_build()
	get_window().size_changed.connect(_arrange)
	run.state_changed.connect(_on_state)
	run.finished.connect(_on_finished)
	input.pause_pressed.connect(func() -> void:
		if not _close_screen():
			toggle_pause())
	_arrange()
	_show(_home)
	RideHud.warm_up(self)
	_keep_web_copy_fresh()
	# While the scene is swapped nothing is drawn, so the empty picture has to look like the fade.
	RenderingServer.set_default_clear_color(FADE)
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.25)
	if _ride_at_once:
		run.begin.call_deferred()
	elif _garage_at_once:
		_open_garage.call_deferred(&"rides")
	_ride_at_once = false
	_garage_at_once = false


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if is_node_ready() and run.state == SlopeRun.State.RIDING and not get_tree().paused:
				toggle_pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()


## An installed web copy runs from its cache. When a newer version has been downloaded, switch to it
## here on the home screen, never during a run.
func _keep_web_copy_fresh() -> void:
	if not OS.has_feature("web"):
		return
	var update: Callable = func() -> void:
		if run.state == SlopeRun.State.HOME and _screen == _home:
			JavaScriptBridge.pwa_update()
	if JavaScriptBridge.pwa_needs_update():
		update.call()
	JavaScriptBridge.pwa_update_available.connect(update)


func _process(delta: float) -> void:
	_shown_coins = lerpf(_shown_coins, _profile.coins, 1.0 - exp(-9.0 * delta))
	_wallet_text.text = UiKit.number(roundi(_shown_coins))


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode in [KEY_SPACE, KEY_ENTER] and _screen == _result:
		_restart(true)


## Android can report one press of Back twice, so a second one right after the first is ignored.
func go_back() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_back < 350:
		return
	_last_back = now
	Trace.write("back, state=%d" % run.state)
	if run.state == SlopeRun.State.RIDING:
		toggle_pause()
	elif not _close_screen() and run.state == SlopeRun.State.HOME:
		get_tree().quit()


func toggle_pause() -> void:
	if run.state != SlopeRun.State.RIDING:
		return
	get_tree().paused = not get_tree().paused
	_pause.visible = get_tree().paused
	Trace.write("paused=%s distance=%.1f" % [get_tree().paused, run.rider.distance])


## Leaves the open menu. Returns false when there is none.
func _close_screen() -> bool:
	if _screen == _garage:
		_garage.close()
	elif _screen == _goals or _screen == _settings:
		_show(_home)
	elif _screen == _result:
		_restart()
	else:
		return false
	return true


func _build() -> void:
	_launch_area = Control.new()
	_launch_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_launch_area.gui_input.connect(_on_launch_input)
	add_child(_launch_area)
	# Frost covers the whole screen, under everything that is read.
	var frost: FrostView = FrostView.new()
	add_child(frost)
	run.big_landing.connect(frost.splash)
	run.state_changed.connect(frost.clear)
	_safe = Control.new()
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe)
	_logo = TextureRect.new()
	_logo.texture = LOGO
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.add_child(_logo)
	_build_keys()

	_home = HomeScreen.new()
	_home.ride_pressed.connect(run.begin)
	_home.garage_pressed.connect(_open_garage.bind(&"rides"))
	_home.goals_pressed.connect(func() -> void:
		_goals.refresh()
		_show(_goals))
	_home.usual_slope_pressed.connect(_pick_slope.bind(false, false))
	_garage = GarageScreen.new()
	_garage.closed.connect(func() -> void: _show(_home))
	_garage.preview_changed.connect(rider_view.show_items)
	_goals = GoalsScreen.new()
	_goals.closed.connect(func() -> void: _show(_home))
	_goals.weekly_pressed.connect(func() -> void: _pick_slope(not Weekly.chosen, not Weekly.chosen))
	_settings = SettingsScreen.new()
	_settings.closed.connect(func() -> void: _show(_home))
	_settings.picture_changed.connect(quality.follow_choice)
	_result = ResultScreen.new()
	_result.again.connect(_restart.bind(true))
	_result.garage_pressed.connect(func() -> void:
		_garage_at_once = true
		_restart())
	_hud = RideHud.new()
	_hud.run = run
	_hud.input = input
	_hud.pause_pressed.connect(toggle_pause)
	for part: Control in [_hud, _home, _garage, _goals, _settings, _result]:
		part.visible = false
		_safe.add_child(part)
	_build_bar()
	_build_pause()
	_fade = ColorRect.new()
	_fade.color = Color(FADE, 1.0)
	# "modulate", because the engine skips things that it makes invisible. A clear colour would still be drawn,
	# over the whole screen and in every picture.
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


## The purse at the top left, and one button at the top right.
func _build_bar() -> void:
	_bar = UiKit.row(8)
	_safe.add_child(_bar)
	var wallet: PanelContainer = UiKit.panel(UiKit.SNOW, 14, 0)
	wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = wallet.get_theme_stylebox("panel") as StyleBoxFlat
	style.content_margin_left = UiKit.px(12)
	style.content_margin_right = UiKit.px(15)
	var money: HBoxContainer = UiKit.price(0, 20)
	_wallet_text = money.get_child(1) as Label
	wallet.add_child(money)
	_bar.add_child(wallet)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(gap)
	_to_settings = UiKit.icon_button(&"gear", "Settings")
	_to_settings.pressed.connect(func() -> void: _show(_settings))
	_close_garage = UiKit.icon_button(&"close", "Close garage")
	_close_garage.pressed.connect(func() -> void: _garage.close())
	_to_home = UiKit.icon_button(&"home", "Home")
	_to_home.pressed.connect(func() -> void: _restart())
	for choice: Button in [_to_settings, _close_garage, _to_home]:
		_bar.add_child(choice)


## The keys, for players who have a keyboard.
func _build_keys() -> void:
	_keys = UiKit.panel(UiKit.INK, 14, 9)
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.add_child(_keys)
	var line: HBoxContainer = UiKit.row(8)
	_keys.add_child(line)
	for part: Array in [[["Space"], "Ride, hop"], [["A", "D"], "Steer"], [["W"], "Faster, back flip"], [["S"], "Slow down, front flip"]]:
		for key: String in part[0]:
			var cap: PanelContainer = UiKit.panel(UiKit.SNOW, 7, 0)
			var style: StyleBoxFlat = cap.get_theme_stylebox("panel") as StyleBoxFlat
			style.content_margin_left = UiKit.px(9)
			style.content_margin_right = UiKit.px(9)
			style.content_margin_top = UiKit.px(3)
			style.content_margin_bottom = UiKit.px(3)
			cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cap.add_child(UiKit.label(key, 16))
			line.add_child(cap)
		var what: Label = UiKit.label(part[1] + "  ", 16, Color.WHITE)
		line.add_child(what)


func _build_pause() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(UiKit.INK, 0.6)
	shade.visible = false
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_pause = shade
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var card: PanelContainer = UiKit.panel(UiKit.SNOW, 26, 20)
	centre.add_child(card)
	var inside: VBoxContainer = UiKit.column(12)
	card.add_child(inside)
	inside.add_child(UiKit.centred("Paused", 34))
	var resume: Button = UiKit.sign_button("Resume", 72, 28)
	resume.pressed.connect(toggle_pause)
	var stop: Button = UiKit.button("Back to start", UiKit.ICE, 19)
	stop.pressed.connect(func() -> void:
		run.give_up()
		_restart())
	for choice: Button in [resume, stop]:
		choice.custom_minimum_size.x = UiKit.px(280)
		inside.add_child(choice)


## Portrait puts the sheets at the bottom. Landscape puts them in a column on the right.
func _arrange() -> void:
	var window: Window = get_window()
	_wide = window.size.x > window.size.y
	var wanted: Vector2i = Vector2i(UiKit.px(1280), UiKit.px(720)) if _wide else Vector2i(1080, 1920)
	if window.content_scale_size != wanted:
		window.content_scale_size = wanted
	_place.call_deferred()


func _place() -> void:
	var full: Vector2 = get_viewport_rect().size
	var scale_: float = full.x / maxf(1.0, get_window().size.x)
	var cut: Rect2i = DisplayServer.get_display_safe_area() if OS.has_feature("mobile") else Rect2i(Vector2i.ZERO, get_window().size)
	var margin: float = UiKit.px(28 if _wide else 16)
	var gap: float = UiKit.px(4)
	var left: float = maxf(margin, cut.position.x * scale_ + gap)
	var right: float = maxf(margin, (get_window().size.x - cut.end.x) * scale_ + gap)
	var top: float = maxf(margin, cut.position.y * scale_ + gap)
	_bottom = maxf(margin, (get_window().size.y - cut.end.y) * scale_ + gap)
	_safe.position = Vector2(left, top)
	_safe.size = Vector2(full.x - left - right, full.y - top - _bottom)
	var room: Vector2 = _safe.size
	_put(_bar, Rect2(0, 0, room.x, UiKit.px(44)))
	_put(_hud, Rect2(Vector2.ZERO, room))
	_hud.arrange(_wide)
	_garage.arrange(_wide)
	for sheet: Sheet in [_goals, _settings]:
		sheet.fill_screen(not _wide)
	var result_height: float = _result.get_combined_minimum_size().y
	if _wide:
		var width: float = minf(UiKit.px(COLUMN), room.x * 0.5)
		var column: Rect2 = Rect2(room.x - width, 0.0, width, room.y)
		var below_bar: float = UiKit.px(56)
		UiKit.stand_free(_garage)
		UiKit.stand_free(_result)
		_put(_home, column)
		var home_top: float = room.y - _home.get_combined_minimum_size().y - UiKit.px(14)
		var tall: float = minf(UiKit.px(250), home_top - below_bar)
		_put(_logo, Rect2(column.position.x, home_top - tall, width, tall))
		_put(_garage, Rect2(column.position.x, below_bar, width, room.y - below_bar))
		_put(_goals, column)
		_put(_settings, column)
		_put(_result, Rect2(column.position.x, maxf(below_bar, (room.y - result_height) * 0.5), width, result_height))
	else:
		UiKit.stand_on_edge(_garage, _bottom)
		UiKit.stand_on_edge(_result, _bottom)
		result_height = _result.get_combined_minimum_size().y
		var garage_height: float = UiKit.px(GARAGE_HEIGHT) - UiKit.px(14) + _bottom
		_put(_home, Rect2(Vector2.ZERO, room))
		_put(_logo, Rect2(0, UiKit.px(50), room.x, UiKit.px(146)))
		_put(_garage, Rect2(-left, room.y + _bottom - garage_height, full.x, garage_height))
		_put(_goals, Rect2(Vector2.ZERO, room))
		_put(_settings, Rect2(Vector2.ZERO, room))
		_put(_result, Rect2(-left, room.y + _bottom - result_height, full.x, result_height))
	var keys: Vector2 = _keys.get_combined_minimum_size()
	_put(_keys, Rect2(0, room.y - keys.y, keys.x, keys.y))
	_aim_camera()


## Keeps the rider in the free part of the screen, beside or above the open sheet.
func _aim_camera() -> void:
	if _wide:
		camera.home_shift = Vector2(1.6, -0.1)
	else:
		camera.home_shift = Vector2(0.0, -1.95 if _screen == _garage else -1.0)
	camera.home_back = 1.6 if _screen == _garage and not _wide else 0.0
	if not _wide and _screen != _garage and _logo.size.y > 0.0:
		# The rider stands between the logo and the buttons. The small sign with the best ride may touch the sled.
		var full: float = get_viewport_rect().size.y
		var buttons: float = _safe.position.y + _safe.size.y - _home.get_combined_minimum_size().y + UiKit.px(16)
		camera.frame_home((_safe.position.y + _logo.position.y + _logo.size.y) / full, buttons / full)
	camera.result_turn = Vector2.ZERO if _screen != _result else Vector2(0.0, -15.0) if _wide else Vector2(-22.0, 0.0)
	_keys.visible = _wide and _screen == _home and not UiKit.is_phone()


func _put(target: Control, where: Rect2) -> void:
	target.set_anchors_preset(Control.PRESET_TOP_LEFT)
	target.position = where.position
	target.size = where.size


## Slides one screen in and hides the others.
func _show(screen: Control) -> void:
	_screen = screen
	run.locked = screen != _home
	_aim_camera()
	rider_view.turn_offset = 0.0
	_logo.visible = screen == _home
	_bar.visible = screen in [_home, _garage, _result]
	_to_settings.visible = screen == _home
	_close_garage.visible = screen == _garage
	_to_home.visible = screen == _result
	for sheet: Control in [_hud, _home, _garage, _goals, _settings, _result]:
		sheet.visible = sheet == screen
	if screen == _hud:
		return
	screen.modulate.a = 0.0
	screen.pivot_offset = Vector2(screen.size.x * 0.5, screen.size.y)
	screen.scale = Vector2.ONE * 0.96
	var tween: Tween = screen.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(screen, "modulate:a", 1.0, EASE_SECONDS)
	tween.tween_property(screen, "scale", Vector2.ONE, EASE_SECONDS)


func _open_garage(tab: StringName) -> void:
	_show(_garage)
	_garage.open(tab)


## On home, tap anywhere to start. In the garage, drag to turn the rider.
func _on_launch_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if (event as InputEventMouseButton).pressed:
			run.begin()
	elif event is InputEventMouseMotion and _screen == _garage and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		rider_view.turn_offset += (event as InputEventMouseMotion).relative.x * 0.011 * (0.55 if _wide else 1.0)


func _on_state() -> void:
	if run.state == SlopeRun.State.RIDING:
		_launch_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_show(_hud)


func _on_finished(summary: Dictionary) -> void:
	# Leave time to watch the wipeout.
	var wait: float = 1.9 if summary["crashed"] else 0.5
	if summary["crashed"] and run.avalanche.is_on():
		# The avalanche is still on its way to the fallen rider.
		wait = 3.0
	await get_tree().create_timer(wait).timeout
	if _leaving:
		return
	_shown_coins = _profile.coins - summary["total"]
	_result.show_run(summary)
	_place()
	_show(_result)


## The slope of the week, or the usual one.
func _pick_slope(weekly: bool, ride: bool) -> void:
	Weekly.chosen = weekly
	_restart(ride)


## Back to the start gate with a short white fade. "ride" goes straight on to the next ride.
func _restart(ride: bool = false) -> void:
	if _leaving:
		return
	_leaving = true
	_ride_at_once = ride
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.16)
	tween.tween_callback(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())
