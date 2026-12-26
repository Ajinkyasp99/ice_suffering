class_name UiKit
extends RefCounted
## Colours, fonts and building blocks for every screen: frosted navy glass, ice blue, one warm accent.

const NAVY: Color = Color(0.05, 0.12, 0.27)
const GLASS: Color = Color(0.07, 0.16, 0.34, 0.80)
const CARD: Color = Color(0.16, 0.30, 0.53, 0.85)
const CARD_ON: Color = Color(0.25, 0.52, 0.80, 0.95)
const ICE: Color = Color(0.62, 0.87, 1.0)
const WARM: Color = Color(1.0, 0.50, 0.20)
const GOLD: Color = Color(1.0, 0.80, 0.27)
const MUTED: Color = Color(0.68, 0.79, 0.92)
const GOOD: Color = Color(0.36, 0.85, 0.62)

static var _file: FontFile = load("res://ui/fonts/Fredoka.ttf") as FontFile
static var _fonts: Dictionary[int, Font] = {}


static func font(weight: int) -> Font:
	if not _fonts.has(weight):
		var made: FontVariation = FontVariation.new()
		made.base_font = _file
		made.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = made
	return _fonts[weight]


static func label(text: String, size: int, colour: Color = Color.WHITE, weight: int = 600) -> Label:
	var made: Label = Label.new()
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_font_override("font", font(weight))
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", colour)
	return made


## Text that sits on the snow needs a soft dark edge.
static func outlined(text: String, size: int, colour: Color = Color.WHITE) -> Label:
	var made: Label = label(text, size, colour, 700)
	made.add_theme_color_override("font_outline_color", Color(0.06, 0.18, 0.40, 0.75))
	made.add_theme_constant_override("outline_size", size / 5)
	return made


static func box(colour: Color, radius: int, border: Color = Color.TRANSPARENT, padding: int = 0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	style.corner_detail = 10
	if border.a > 0.0:
		style.border_color = border
		style.set_border_width_all(3)
	return style


static func panel(padding: int = 28) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.add_theme_stylebox_override("panel", box(GLASS, 44, Color(ICE, 0.35), padding))
	return made


static func button(text: String, colour: Color = WARM, size: int = 46) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size = Vector2(130, 130)
	made.add_theme_font_override("font", font(700))
	made.add_theme_font_size_override("font_size", size)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		made.add_theme_color_override(state, Color.WHITE)
	made.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.55))
	paint(made, colour)
	animate(made)
	return made


static func paint(target: Button, colour: Color, radius: int = 34) -> void:
	var edge: Color = Color(1, 1, 1, 0.28)
	target.add_theme_stylebox_override("normal", box(colour, radius, edge, 16))
	target.add_theme_stylebox_override("hover", box(colour.lightened(0.07), radius, edge, 16))
	target.add_theme_stylebox_override("pressed", box(colour.darkened(0.12), radius, edge, 16))
	target.add_theme_stylebox_override("disabled", box(Color(colour.lerp(NAVY, 0.55), 0.75), radius, Color(1, 1, 1, 0.12), 16))


## Buttons shrink a little while they are held.
static func animate(target: Button) -> void:
	target.resized.connect(func() -> void: target.pivot_offset = target.size * 0.5)
	target.button_down.connect(func() -> void: _scale_to(target, 0.94, 0.06))
	target.button_up.connect(func() -> void: _scale_to(target, 1.0, 0.18))


static func _scale_to(target: Control, size: float, seconds: float) -> void:
	target.create_tween().tween_property(target, "scale", Vector2.ONE * size, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func row(gap: int = 16) -> HBoxContainer:
	var made: HBoxContainer = HBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func column(gap: int = 16) -> VBoxContainer:
	var made: VBoxContainer = VBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func price(amount: int, size: int, colour: Color = Color.WHITE) -> HBoxContainer:
	var made: HBoxContainer = row(8)
	made.alignment = BoxContainer.ALIGNMENT_CENTER
	made.add_child(CoinIcon.new(size))
	made.add_child(label(number(amount), size, colour, 700))
	return made


## 12345 becomes 12,345.
static func number(amount: int) -> String:
	var digits: String = str(absi(amount))
	var result: String = ""
	for i: int in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			result += ","
		result += digits[i]
	return "-" + result if amount < 0 else result
