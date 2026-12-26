class_name HomeScreen
extends PanelContainer
## The sheet on the home screen: shop buttons and the three upgrades of the current ride.

signal shop_pressed(tab: StringName)

const ABOUT: Dictionary[StringName, String] = {
	&"launch": "Go faster", &"glide": "Keep boosts", &"income": "Earn more",
}

var _profile: Profile = Profile.shared()
var _title: Label
var _cards: Dictionary[StringName, Button] = {}
var _ride_button: Button
var _character_button: Button


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.box(UiKit.GLASS, 44, Color(UiKit.ICE, 0.35), 26))
	var all: VBoxContainer = UiKit.column(18)
	add_child(all)
	var shop: HBoxContainer = UiKit.row(18)
	all.add_child(shop)
	_ride_button = _shop_button("Rides", &"rides")
	_character_button = _shop_button("Characters", &"characters")
	shop.add_child(_ride_button)
	shop.add_child(_character_button)
	_title = UiKit.label("", 36, UiKit.ICE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(_title)
	var cards: HBoxContainer = UiKit.row(16)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(cards)
	for kind: StringName in Upgrades.KINDS:
		var card: Button = UiKit.button("", UiKit.CARD)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(200, 290)
		card.pressed.connect(func() -> void: _buy(kind))
		cards.add_child(card)
		_cards[kind] = card
	_profile.changed.connect(refresh)
	refresh()


func refresh() -> void:
	_title.text = "%s upgrades" % _profile.ride().title
	_badge(_ride_button, _profile.catalog.rides.any(func(ride: RideDef) -> bool: return not _profile.owned.has(ride.id) and ride.price <= _profile.coins))
	_badge(_character_button, _profile.catalog.characters.any(func(who: CharacterDef) -> bool: return not _profile.owned_characters.has(who.id) and who.price <= _profile.coins))
	for kind: StringName in _cards:
		_fill(_cards[kind], kind)


func _shop_button(text: String, tab: StringName) -> Button:
	var made: Button = UiKit.button(text, Color(0.20, 0.50, 0.86), 44)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.pressed.connect(func() -> void: shop_pressed.emit(tab))
	return made


## A dot on the button when something in that shop is affordable.
func _badge(target: Button, on: bool) -> void:
	var dot: Panel = target.get_node_or_null("Dot") as Panel
	if dot == null:
		dot = Panel.new()
		dot.name = "Dot"
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARM, 18, Color.WHITE))
		dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		dot.offset_left = -34
		dot.offset_top = -8
		dot.offset_right = 2
		dot.offset_bottom = 28
		target.add_child(dot)
	dot.visible = on


func _fill(card: Button, kind: StringName) -> void:
	for old: Node in card.get_children():
		old.free()
	var level: int = _profile.level(kind)
	var full: bool = level >= Upgrades.MAX_LEVEL
	var affordable: bool = not full and _profile.coins >= _profile.upgrade_cost(kind)
	UiKit.paint(card, UiKit.CARD_ON if affordable else UiKit.CARD)
	var inside: VBoxContainer = UiKit.column(8)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(inside)
	inside.add_child(_centred(Upgrades.TITLES[kind], 42, Color.WHITE))
	inside.add_child(_centred(ABOUT[kind], 27, UiKit.MUTED))
	var pips: HBoxContainer = UiKit.row(5)
	pips.custom_minimum_size.y = 26
	for i: int in Upgrades.MAX_LEVEL:
		var pip: Panel = Panel.new()
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.add_theme_stylebox_override("panel", UiKit.box(UiKit.ICE if i < level else Color(0, 0.05, 0.15, 0.45), 6))
		pips.add_child(pip)
	inside.add_child(pips)
	var tag: PanelContainer = PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel", UiKit.box(UiKit.WARM if affordable else Color(0, 0.05, 0.15, 0.40), 24, Color.TRANSPARENT, 12))
	tag.add_child(_centred("MAX", 40, UiKit.GOLD) if full else UiKit.price(_profile.upgrade_cost(kind), 40, Color.WHITE if affordable else UiKit.MUTED))
	inside.add_child(tag)


func _centred(text: String, size_: int, colour: Color) -> Label:
	var made: Label = UiKit.label(text, size_, colour, 700)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return made


func _buy(kind: StringName) -> void:
	if _profile.buy_upgrade(kind):
		Trace.write("upgrade %s to %d, coins %d" % [kind, _profile.level(kind), _profile.coins])
	else:
		var card: Button = _cards[kind]
		var shake: Tween = card.create_tween()
		for angle: float in [0.03, -0.03, 0.015, 0.0]:
			shake.tween_property(card, "rotation", angle, 0.05)
