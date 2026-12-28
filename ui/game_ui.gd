class_name GameUi
extends Control
## Puts the screens together, places them for phone or laptop, and moves between them.

const EASE_SECONDS: float = 0.22
const FADE: Color = Color(0.86, 0.95, 1.0)

@export var run: SlopeRun
@export var rider_view: RiderView
@export var camera: SlopeCamera
@export var input: SteerInput

var _profile: Profile = Profile.shared()
var _wide: bool = false
var _safe: Control
var _launch_area: Control
var _home: HomeScreen
var _shop: ShopScreen
var _result: ResultScreen
var _hud: RideHud
var _wallet: PanelContainer
var _wallet_text: Label
var _title: Label
var _hint: Label
var _pause: Control
var _fade: ColorRect
var _shown_coins: float
var _screen: Control
var _drag_from: float = 0.0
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
		if _screen == _shop:
			_shop.close()
		else:
			toggle_pause())
	_arrange()
	_show(_home)
	RideHud.warm_up(self)
	_keep_web_copy_fresh()
	# While the scene is swapped nothing is drawn, so the empty picture has to look like the fade.
	RenderingServer.set_default_clear_color(FADE)
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.25)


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
	_hint.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.005)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode in [KEY_SPACE, KEY_ENTER] and _screen == _result:
		_restart()


## Android can report one press of Back twice, so a second one right after the first is ignored.
func go_back() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_back < 350:
		return
	_last_back = now
	Trace.write("back, state=%d" % run.state)
	if run.state == SlopeRun.State.RIDING:
		toggle_pause()
	elif _screen == _shop:
		_shop.close()
	elif run.state == SlopeRun.State.DONE:
		_restart()
	elif run.state == SlopeRun.State.HOME:
		get_tree().quit()


func toggle_pause() -> void:
	if run.state != SlopeRun.State.RIDING:
		return
	get_tree().paused = not get_tree().paused
	_pause.visible = get_tree().paused
	Trace.write("paused=%s distance=%.1f" % [get_tree().paused, run.rider.distance])


func _build() -> void:
	_launch_area = Control.new()
	_launch_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_launch_area.gui_input.connect(_on_launch_input)
	add_child(_launch_area)
	_safe = Control.new()
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe)

	_title = UiKit.outlined("ICE SUFFERING", 104)
	_hint = UiKit.outlined("Tap to start", 60)
	for line: Label in [_title, _hint]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_safe.add_child(line)
	_wallet = PanelContainer.new()
	_wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wallet.add_theme_stylebox_override("panel", UiKit.box(UiKit.GLASS, 36, Color(UiKit.ICE, 0.35), 16))
	var money: HBoxContainer = UiKit.row(12)
	money.add_child(CoinIcon.new(50))
	_wallet_text = UiKit.label("0", 48, Color.WHITE, 700)
	money.add_child(_wallet_text)
	_wallet.add_child(money)
	_safe.add_child(_wallet)

	_home = HomeScreen.new()
	_home.shop_pressed.connect(_open_shop)
	_shop = ShopScreen.new()
	_shop.closed.connect(func() -> void: _show(_home))
	_shop.preview_changed.connect(rider_view.show_items)
	_result = ResultScreen.new()
	_result.again.connect(_restart)
	_hud = RideHud.new()
	_hud.run = run
	_hud.input = input
	_hud.pause_pressed.connect(toggle_pause)
	for part: Control in [_hud, _home, _shop, _result]:
		part.visible = false
		_safe.add_child(part)
	_build_pause()
	_fade = ColorRect.new()
	_fade.color = Color(FADE, 1.0)
	# "modulate", because the engine skips things that it makes invisible. A clear colour would still be drawn,
	# over the whole screen and in every picture.
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


func _build_pause() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.08, 0.20, 0.55)
	shade.visible = false
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_pause = shade
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var card: PanelContainer = UiKit.panel(44)
	centre.add_child(card)
	var inside: VBoxContainer = UiKit.column(24)
	card.add_child(inside)
	var title: Label = UiKit.label("Paused", 66, Color.WHITE, 700)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(title)
	var resume: Button = UiKit.button("Resume")
	resume.pressed.connect(toggle_pause)
	var stop: Button = UiKit.button("Back to start", Color(0.20, 0.32, 0.55))
	stop.pressed.connect(func() -> void:
		run.give_up()
		_restart())
	for choice: Button in [resume, stop]:
		choice.custom_minimum_size = Vector2(480, 140)
		inside.add_child(choice)


## Portrait puts the sheet at the bottom. Landscape puts it on the right.
func _arrange() -> void:
	var window: Window = get_window()
	_wide = window.size.x > window.size.y
	var wanted: Vector2i = Vector2i(1920, 1080) if _wide else Vector2i(1080, 1920)
	if window.content_scale_size != wanted:
		window.content_scale_size = wanted
	_place.call_deferred()


func _place() -> void:
	var full: Vector2 = get_viewport_rect().size
	var scale_: float = full.x / maxf(1.0, get_window().size.x)
	var cut: Rect2i = DisplayServer.get_display_safe_area() if OS.has_feature("mobile") else Rect2i(Vector2i.ZERO, get_window().size)
	var margin: float = 32.0
	var top: float = maxf(margin, cut.position.y * scale_ + 12.0)
	var bottom: float = maxf(margin, (get_window().size.y - cut.end.y) * scale_ + 12.0)
	_safe.position = Vector2(margin, top)
	_safe.size = Vector2(full.x - margin * 2.0, full.y - top - bottom)
	var room: Vector2 = _safe.size
	var sheet: Rect2
	if _wide:
		var width: float = minf(840.0, room.x * 0.46)
		sheet = Rect2(room.x - width, 0.0, width, room.y)
		_put(_home, Rect2(room.x - width, room.y - 620.0, width, 620.0))
		_put(_shop, sheet)
		_put(_title, Rect2(0, 20, room.x - width - 30.0, 130))
		_put(_hint, Rect2(0, room.y - 110.0, room.x - width - 30.0, 80))
		_put(_result, Rect2(room.x * 0.5 - 460.0, room.y * 0.5 - 450.0, 920, 900))
	else:
		_put(_home, Rect2(0, room.y - 600.0, room.x, 600.0))
		_put(_shop, Rect2(0, room.y * 0.44, room.x, room.y * 0.56))
		_put(_title, Rect2(0, 110, room.x, 130))
		_put(_hint, Rect2(0, room.y - 700.0, room.x, 80))
		_put(_result, Rect2(20, room.y * 0.5 - 500.0, room.x - 40.0, 1000))
		_wallet.position = Vector2(0, 0)
	_aim_camera()
	_put(_hud, Rect2(Vector2.ZERO, room))


## Keeps the rider in the free part of the screen, beside or above the open sheet.
func _aim_camera() -> void:
	if _wide:
		camera.home_shift = Vector2(2.3, -0.1)
		_wallet.position = Vector2(0.0 if _screen == _shop else _safe.size.x - 330.0, 10.0)
	else:
		camera.home_shift = Vector2(0.0, -1.95 if _screen == _shop else -1.0)
	camera.home_back = 1.6 if _screen == _shop and not _wide else 0.0


func _put(target: Control, where: Rect2) -> void:
	target.set_anchors_preset(Control.PRESET_TOP_LEFT)
	target.position = where.position
	target.size = where.size


## Slides one screen in and hides the others.
func _show(screen: Control) -> void:
	_screen = screen
	var at_home: bool = screen == _home
	run.locked = not at_home
	_aim_camera()
	rider_view.turn_offset = 0.0
	_title.visible = at_home
	_hint.visible = at_home
	_wallet.visible = screen != null and screen != _hud
	_hud.visible = screen == _hud
	for sheet: Control in [_home, _shop, _result]:
		sheet.visible = sheet == screen
	if screen == null or screen == _hud:
		return
	screen.modulate.a = 0.0
	screen.pivot_offset = screen.size * 0.5
	screen.scale = Vector2.ONE * 0.95
	var tween: Tween = screen.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(screen, "modulate:a", 1.0, EASE_SECONDS)
	tween.tween_property(screen, "scale", Vector2.ONE, EASE_SECONDS)


func _open_shop(tab: StringName) -> void:
	_show(_shop)
	_shop.open(tab)


## On home, tap anywhere to start. In the shop, drag to turn the rider.
func _on_launch_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var pressed: bool = (event as InputEventMouseButton).pressed
		_drag_from = (event as InputEventMouseButton).position.x
		if pressed:
			run.begin()
	elif event is InputEventMouseMotion and _screen == _shop and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		rider_view.turn_offset += (event as InputEventMouseMotion).relative.x * 0.011


func _on_state() -> void:
	match run.state:
		SlopeRun.State.RIDING:
			_launch_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_show(_hud)


func _on_finished(summary: Dictionary) -> void:
	# Leave time to watch the wipeout.
	await get_tree().create_timer(1.9 if summary["crashed"] else 0.5).timeout
	if _leaving:
		return
	_shown_coins = _profile.coins - summary["total"]
	_show(_result)
	_result.show_run(summary)


## Back to the start gate with a short white fade.
func _restart() -> void:
	if _leaving:
		return
	_leaving = true
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.16)
	tween.tween_callback(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())
