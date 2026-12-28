class_name RideHud
extends Control
## Shown while riding: distance, coins, speed and pause. Everything else stays off the screen.

signal pause_pressed

const SIGN_TEXT: Dictionary[StringName, String] = {
	&"jump": "Jump ahead", &"left": "Turn left", &"right": "Turn right", &"drop": "Steep valley",
}

@export var run: SlopeRun
@export var input: SteerInput

static var _warm: bool = false

var _distance: Label
var _note: Label
var _coins: Label
var _speed: Label
var _speed_bar: ProgressBar
var _debug: Label
var _shown_speed: float = 0.0
var _note_left: float = 0.0
var _coin_bounce: float = 0.0
var _beaten: bool = false
var _jet: VBoxContainer
var _jet_bar: ProgressBar


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring: TouchRing = TouchRing.new()
	ring.input = input
	add_child(ring)
	_distance = UiKit.outlined("0 m", 88)
	_note = UiKit.outlined("", 56, UiKit.GOLD)
	for line: Label in [_distance, _note]:
		line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(line)
	_note.offset_top = 104
	var money: HBoxContainer = UiKit.row(12)
	money.add_child(CoinIcon.new(58))
	_coins = UiKit.outlined("0", 56)
	money.add_child(_coins)
	money.position = Vector2(0, 14)
	add_child(money)
	var pause: Button = UiKit.button("II", Color(0.10, 0.22, 0.45, 0.75), 48)
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause.offset_left = -128
	pause.offset_bottom = 128
	pause.pressed.connect(func() -> void: pause_pressed.emit())
	add_child(pause)
	var gauge: VBoxContainer = UiKit.column(4)
	gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	gauge.offset_top = -120
	gauge.offset_right = 270
	add_child(gauge)
	_speed = UiKit.outlined("", 52)
	gauge.add_child(_speed)
	_speed_bar = ProgressBar.new()
	_speed_bar.show_percentage = false
	_speed_bar.custom_minimum_size = Vector2(270, 22)
	_speed_bar.max_value = run.tuning.speed_cap
	_speed_bar.step = 0.1
	_speed_bar.add_theme_stylebox_override("background", UiKit.box(Color(0.06, 0.18, 0.40, 0.45), 11))
	_speed_bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.ICE, 11))
	gauge.add_child(_speed_bar)
	_jet = UiKit.column(4)
	_jet.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_jet.offset_left = -190
	_jet.offset_right = 190
	_jet.offset_top = 190
	var jet_title: Label = UiKit.outlined("Jetpack", 44, UiKit.GOLD)
	jet_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_jet.add_child(jet_title)
	_jet_bar = ProgressBar.new()
	_jet_bar.show_percentage = false
	_jet_bar.custom_minimum_size = Vector2(380, 26)
	_jet_bar.max_value = run.tuning.jet_seconds
	_jet_bar.step = 0.01
	_jet_bar.add_theme_stylebox_override("background", UiKit.box(Color(0.06, 0.18, 0.40, 0.45), 13))
	_jet_bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.WARM, 13))
	_jet.add_child(_jet_bar)
	_jet.visible = false
	add_child(_jet)
	_debug = UiKit.outlined("", 28)
	_debug.position = Vector2(0, 90)
	_debug.visible = Trace.enabled()
	add_child(_debug)
	run.coins.collected.connect(func(_slot: int) -> void: _coin_bounce = 1.0)
	run.boosted.connect(func() -> void: _say("Boost!"))
	run.rider.jet_started.connect(func() -> void: _say("Fly!"))
	run.sign_reached.connect(func(kind: StringName) -> void: _say(SIGN_TEXT[kind]))
	run.flips.scored.connect(func(way: int, chain: int) -> void:
		_say(("Back flip!" if way > 0 else "Front flip!") if chain == 1 else "%d flips!" % chain))
	run.ramp_jumped.connect(func() -> void:
		# Teach the flips until the player has done a few runs.
		if Profile.shared().runs < 6:
			_say("Swipe up or down to flip" if DisplayServer.is_touchscreen_available() else "Up or Down to flip"))
	run.rider.landed.connect(func(_impact: float, seconds: float) -> void:
		if seconds > 1.0 and _note_left < 0.4:
			_say("%.1f s in the air" % seconds))


## Draws every letter of the ride display once, almost invisibly, while the start screen is up.
## Drawing a big outlined letter for the first time takes long enough to be felt in the first seconds of a ride.
static func warm_up(parent: Control) -> void:
	if _warm:
		return
	_warm = true
	var letters: String = "0123456789.,!/ mkhs" + "".join(SIGN_TEXT.values()) + "Boost!Fly!Back flip!Front flips!New best!Swipe up or down to flipJetpackin the air"
	var box: Control = Control.new()
	box.modulate.a = 0.012
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for size_: int in [88, 56, 52, 44]:
		box.add_child(UiKit.outlined(letters, size_))
	parent.add_child(box)
	parent.get_tree().create_timer(0.3).timeout.connect(box.queue_free)


func _process(delta: float) -> void:
	_shown_speed = lerpf(_shown_speed, run.rider.forward_speed, 1.0 - exp(-8.0 * delta))
	_distance.text = "%s m" % UiKit.number(int(run.view_distance))
	_speed.text = "%d km/h" % roundi(_shown_speed * 2.0)
	_speed_bar.value = _shown_speed
	_coins.text = str(run.coins.taken)
	_coin_bounce = move_toward(_coin_bounce, 0.0, delta / 0.2)
	_coins.pivot_offset = _coins.size * 0.5
	_coins.scale = Vector2.ONE * (1.0 + 0.35 * _coin_bounce)
	if not _beaten and Profile.shared().best > 60 and run.state == SlopeRun.State.RIDING and run.view_distance > Profile.shared().best:
		_beaten = true
		_say("New best!")
	_jet.visible = run.rider.jet_left > 0.0
	_jet_bar.value = run.rider.jet_left
	_note_left = maxf(0.0, _note_left - delta)
	_note.modulate.a = smoothstep(0.0, 0.3, _note_left)
	if _debug.visible:
		_debug.text = "%d fps  %d%%" % [Engine.get_frames_per_second(), roundi(get_viewport().scaling_3d_scale * 100.0)]


func _say(text: String) -> void:
	_note.text = text
	_note_left = 1.3
	_note.pivot_offset = _note.size * 0.5
	_note.scale = Vector2.ONE * 1.3
	_note.create_tween().tween_property(_note, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
