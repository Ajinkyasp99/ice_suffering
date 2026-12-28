class_name UiKit
extends RefCounted
## Colours, fonts and building blocks for every screen: solid snow-white panels, navy ink, and orange buttons that
## look like the signs on the slope. Sizes are given for a phone that is 390 wide, and px() turns them into pixels
## of the interface.

const INK: Color = Color(0.055, 0.165, 0.337)
const SNOW: Color = Color(0.973, 0.988, 1.0)
const ICE: Color = Color(0.863, 0.933, 0.984)
const ORANGE: Color = Color(1.0, 0.541, 0.165)
const GOLD: Color = Color(1.0, 0.776, 0.239)
const BLUE: Color = Color(0.110, 0.400, 0.769)
const TRACK: Color = Color(0.773, 0.867, 0.941)
const MUTED: Color = Color(0.267, 0.376, 0.541)
const SKY: Color = Color(0.36, 0.78, 1.0)

const SCALE: float = 1080.0 / 390.0

static var _file: FontFile = load("res://ui/fonts/Fredoka.ttf") as FontFile
static var _fonts: Dictionary[int, Font] = {}


## Not DisplayServer.is_touchscreen_available(): that is always true here, because the mouse counts as a finger.
static func is_phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


static func px(size: float) -> int:
	return roundi(size * SCALE)


static func font(weight: int) -> Font:
	if not _fonts.has(weight):
		var made: FontVariation = FontVariation.new()
		made.base_font = _file
		made.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = made
	return _fonts[weight]


static func label(text: String, size: float, colour: Color = INK, weight: int = 600) -> Label:
	var made: Label = Label.new()
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.add_theme_font_override("font", font(weight))
	made.add_theme_font_size_override("font_size", px(size))
	made.add_theme_color_override("font_color", colour)
	return made


static func centred(text: String, size: float, colour: Color = INK, weight: int = 700) -> Label:
	var made: Label = label(text, size, colour, weight)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return made


## Text that takes the free room of a row and pushes the rest to the right.
static func wide(text: String, size: float, colour: Color = INK, weight: int = 600) -> Label:
	var made: Label = label(text, size, colour, weight)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


## Text that sits on the snow needs a dark edge.
static func outlined(text: String, size: float, colour: Color = Color.WHITE) -> Label:
	var made: Label = centred(text, size, colour, 700)
	made.add_theme_color_override("font_outline_color", INK)
	made.add_theme_constant_override("outline_size", px(size * 0.14 + 3.0))
	return made


static func box(colour: Color, radius: float, padding: float = 0.0, border: Color = Color.TRANSPARENT, border_width: float = 4.0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(px(radius))
	style.set_content_margin_all(px(padding))
	style.corner_detail = 10
	if border.a > 0.0:
		style.border_color = border
		style.set_border_width_all(px(border_width))
	return style


static func panel(colour: Color = SNOW, radius: float = 16.0, padding: float = 14.0) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.add_theme_stylebox_override("panel", box(colour, radius, padding))
	return made


static func button(text: String, colour: Color = ORANGE, size: float = 18.0, height: float = 54.0) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size = Vector2(px(44), px(height))
	made.add_theme_font_override("font", font(700))
	made.add_theme_font_size_override("font_size", px(size))
	paint(made, colour)
	animate(made)
	made.pressed.connect(func() -> void: SoundBox.of(made).play("click", 1.0, 0.6))
	return made


## A button with things inside it instead of a text. Returns the button, and the row to fill is its first child.
static func filled(colour: Color, height: float, padding: float = 14.0, radius: float = 16.0) -> Button:
	var made: Button = button("", colour, 18.0, height)
	paint(made, colour, radius)
	var inside: HBoxContainer = row(9)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inside.offset_left = px(padding)
	inside.offset_right = -px(padding)
	made.add_child(inside)
	return made


static func inside(target: Button) -> HBoxContainer:
	return target.get_child(0) as HBoxContainer


## The main button of a screen: an orange trail sign with three arrows.
static func sign_button(text: String, height: float, size: float) -> Button:
	var made: Button = filled(ORANGE, height, 22.0)
	paint(made, ORANGE, 16.0, INK)
	inside(made).add_child(wide(text, size, INK, 700))
	inside(made).add_child(Glyph.new(&"chevrons", height * 0.42))
	return made


static func icon_button(icon: StringName, title: String) -> Button:
	var made: Button = filled(SNOW, 44.0, 0.0, 14.0)
	made.custom_minimum_size = Vector2.ONE * px(44)
	made.tooltip_text = title
	made.size_flags_horizontal = Control.SIZE_SHRINK_END
	inside(made).add_child(Glyph.new(icon, 24.0))
	return made


static func plain_button(text: String, icon: StringName, height: float = 60.0) -> Button:
	var made: Button = filled(SNOW, height)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside(made).add_child(Glyph.new(icon, 26.0))
	inside(made).add_child(label(text, 20))
	return made


static func paint(target: Button, colour: Color, radius: float = 16.0, border: Color = Color.TRANSPARENT) -> void:
	var ink: Color = SNOW if colour.get_luminance() < 0.35 else INK
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		target.add_theme_color_override(state, ink)
	target.add_theme_color_override("font_disabled_color", MUTED)
	target.add_theme_stylebox_override("normal", box(colour, radius, 0.0, border))
	target.add_theme_stylebox_override("hover", box(colour.lightened(0.10), radius, 0.0, border))
	target.add_theme_stylebox_override("pressed", box(colour.darkened(0.08), radius, 0.0, border))
	target.add_theme_stylebox_override("disabled", box(TRACK, radius))


## Buttons shrink a little while they are held.
static func animate(target: Button) -> void:
	target.resized.connect(func() -> void: target.pivot_offset = target.size * 0.5)
	target.button_down.connect(func() -> void: _scale_to(target, 0.96, 0.06))
	target.button_up.connect(func() -> void: _scale_to(target, 1.0, 0.18))


static func _scale_to(target: Control, size: float, seconds: float) -> void:
	target.create_tween().tween_property(target, "scale", Vector2.ONE * size, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func row(gap: float = 9.0) -> HBoxContainer:
	var made: HBoxContainer = HBoxContainer.new()
	made.add_theme_constant_override("separation", px(gap))
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func column(gap: float = 9.0) -> VBoxContainer:
	var made: VBoxContainer = VBoxContainer.new()
	made.add_theme_constant_override("separation", px(gap))
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func price(amount: int, size: float, colour: Color = INK) -> HBoxContainer:
	var made: HBoxContainer = row(5)
	made.alignment = BoxContainer.ALIGNMENT_CENTER
	made.add_child(CoinIcon.new(px(size * 1.05)))
	made.add_child(label(number(amount), size, colour, 700))
	return made


## A dark, rounded tag with an icon.
static func tag(icon: StringName, text: String, size: float = 16.0) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = box(INK, 12)
	style.content_margin_left = px(12)
	style.content_margin_right = px(14)
	style.content_margin_top = px(5)
	style.content_margin_bottom = px(6)
	made.add_theme_stylebox_override("panel", style)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line: HBoxContainer = row(8)
	line.add_child(Glyph.new(icon, size * 1.15, GOLD))
	line.add_child(label(text, size, Color.WHITE))
	made.add_child(line)
	return made


## A panel that rises from the lower edge of a phone: square at the bottom, with room for the edge of the screen.
static func stand_on_edge(target: PanelContainer, bottom: float) -> void:
	var style: StyleBoxFlat = target.get_theme_stylebox("panel") as StyleBoxFlat
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	style.content_margin_bottom = bottom


static func stand_free(target: PanelContainer) -> void:
	var style: StyleBoxFlat = target.get_theme_stylebox("panel") as StyleBoxFlat
	style.set_corner_radius_all(style.corner_radius_top_left)
	style.content_margin_bottom = style.content_margin_top


## A dot on a button that has something new.
static func badge(target: Button, on: bool) -> void:
	var dot: Panel = target.get_node_or_null("Dot") as Panel
	if dot == null:
		dot = Panel.new()
		dot.name = "Dot"
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", box(ORANGE, 8, 0.0, SNOW, 2.0))
		dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		dot.offset_left = -px(13)
		dot.offset_top = -px(4)
		dot.offset_right = px(4)
		dot.offset_bottom = px(13)
		target.add_child(dot)
	dot.visible = on


## 12345 becomes 12,345.
static func number(amount: int) -> String:
	var digits: String = str(absi(amount))
	var result: String = ""
	for i: int in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			result += ","
		result += digits[i]
	return "-" + result if amount < 0 else result
