class_name SettingsScreen
extends Sheet
## Steering, sound, movement and picture. Every change is used and saved at once.

signal picture_changed

const PICTURES: Array[String] = ["Auto", "Smoother", "Sharper"]

var _turn: Label
var _pictures: Array[Button] = []


func _init() -> void:
	super("Settings")


func _ready() -> void:
	Settings.ready()
	heading("Steering")
	var card: PanelContainer = UiKit.panel()
	all.add_child(card)
	var inside: VBoxContainer = UiKit.column(4)
	card.add_child(inside)
	var line: HBoxContainer = UiKit.row()
	inside.add_child(line)
	line.add_child(UiKit.wide("Turn strength", 18))
	_turn = UiKit.label("", 18)
	line.add_child(_turn)
	inside.add_child(_slider())
	var ends: HBoxContainer = UiKit.row()
	inside.add_child(ends)
	ends.add_child(UiKit.wide("Calm", 14, UiKit.MUTED, 500))
	ends.add_child(UiKit.label("Quick", 14, UiKit.MUTED, 500))
	_switch("Steering ring", "Shows where straight ahead is", Settings.ring, func(on: bool) -> void: Settings.ring = on)
	_switch("Ghost", "Your best run rides beside you", Settings.ghost, func(on: bool) -> void: Settings.ghost = on)
	heading("Sound and feel")
	_switch("Music", "Builds up as you go faster", Settings.music, func(on: bool) -> void: Settings.music = on)
	_switch("Sounds", "Wind, ice, coins and landings", Settings.sound, func(on: bool) -> void: Settings.sound = on)
	_switch("Vibration", "On landings and close calls", Settings.buzz, func(on: bool) -> void:
		Settings.buzz = on
		Settings.vibrate(30))
	_switch("Less motion", "No camera shake or automatic flips", Settings.calm, func(on: bool) -> void: Settings.calm = on)
	heading("Picture")
	var choice: PanelContainer = UiKit.panel(UiKit.SNOW, 15, 4)
	all.add_child(choice)
	var row_: HBoxContainer = UiKit.row(6)
	choice.add_child(row_)
	for i: int in PICTURES.size():
		var made: Button = UiKit.button(PICTURES[i], UiKit.SNOW, 17, 46)
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		made.pressed.connect(func() -> void:
			Settings.picture = i as Settings.Picture
			Settings.save()
			_show_picture()
			picture_changed.emit())
		row_.add_child(made)
		_pictures.append(made)
	_show_picture()


func _show_picture() -> void:
	for i: int in _pictures.size():
		UiKit.paint(_pictures[i], UiKit.INK if i == int(Settings.picture) else UiKit.SNOW, 12)


func _slider() -> HSlider:
	var made: HSlider = HSlider.new()
	made.min_value = Settings.LEAST_TURN * 100.0
	made.max_value = Settings.MOST_TURN * 100.0
	made.step = 5.0
	made.value = Settings.turn * 100.0
	made.custom_minimum_size.y = UiKit.px(40)
	made.focus_mode = Control.FOCUS_NONE
	var track: StyleBoxFlat = UiKit.box(UiKit.TRACK, 5)
	track.content_margin_top = UiKit.px(5)
	track.content_margin_bottom = UiKit.px(5)
	var filled: StyleBoxFlat = UiKit.box(UiKit.BLUE, 5)
	filled.content_margin_top = UiKit.px(5)
	filled.content_margin_bottom = UiKit.px(5)
	made.add_theme_stylebox_override("slider", track)
	for state: String in ["grabber_area", "grabber_area_highlight"]:
		made.add_theme_stylebox_override(state, filled)
	var knob: Texture2D = _knob()
	for state: String in ["grabber", "grabber_highlight"]:
		made.add_theme_icon_override(state, knob)
	made.value_changed.connect(func(value: float) -> void:
		Settings.turn = value / 100.0
		_turn.text = "%d%%" % roundi(value))
	made.drag_ended.connect(func(_changed: bool) -> void: Settings.save())
	_turn.text = "%d%%" % roundi(made.value)
	return made


## A round knob, painted once.
func _knob() -> Texture2D:
	var size_: int = UiKit.px(28)
	var image: Image = Image.create_empty(size_, size_, false, Image.FORMAT_RGBA8)
	var middle: Vector2 = Vector2.ONE * (size_ - 1) * 0.5
	for y: int in size_:
		for x: int in size_:
			var out: float = Vector2(x, y).distance_to(middle)
			var colour: Color = UiKit.BLUE if out > size_ * 0.36 else Color.WHITE
			colour.a = clampf(size_ * 0.5 - out, 0.0, 1.0)
			image.set_pixel(x, y, colour)
	return ImageTexture.create_from_image(image)


func _switch(title: String, about: String, on: bool, change: Callable) -> void:
	var line: Button = UiKit.filled(UiKit.SNOW, 60)
	line.toggle_mode = true
	line.set_pressed_no_signal(on)
	# Lets a drag that starts on a row scroll the screen.
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	UiKit.paint(line, UiKit.SNOW)
	line.add_theme_stylebox_override("pressed", UiKit.box(UiKit.SNOW, 16))
	line.add_theme_stylebox_override("hover_pressed", UiKit.box(UiKit.SNOW, 16))
	var words: VBoxContainer = UiKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(UiKit.label(title, 18))
	words.add_child(UiKit.label(about, 14, UiKit.MUTED, 500))
	UiKit.inside(line).add_child(words)
	var lever: Lever = Lever.new(on)
	UiKit.inside(line).add_child(lever)
	line.toggled.connect(func(now: bool) -> void:
		lever.turn(now)
		change.call(now)
		Settings.save())
	all.add_child(line)


class Lever extends Control:
	var _part: float

	func _init(on: bool) -> void:
		_part = float(on)
		custom_minimum_size = Vector2(UiKit.px(60), UiKit.px(34))
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func turn(on: bool) -> void:
		create_tween().tween_method(func(part: float) -> void:
			_part = part
			queue_redraw(), _part, float(on), 0.14)

	func _draw() -> void:
		draw_style_box(UiKit.box(Color(0.43, 0.525, 0.66).lerp(UiKit.BLUE, _part), 17), Rect2(Vector2.ZERO, size))
		draw_circle(Vector2(lerpf(size.y * 0.5, size.x - size.y * 0.5, _part), size.y * 0.5), size.y * 0.385, Color.WHITE, true, -1.0, true)
