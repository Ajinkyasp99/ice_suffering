class_name GarageScreen
extends PanelContainer
## Rides, riders and upgrades in one place. Choosing something shows it on the slope. Buying asks first.

signal closed
signal preview_changed(ride: RideDef, character: CharacterDef)

const ABOUT: Dictionary[StringName, String] = {
	&"launch": "Go faster", &"glide": "Keep boosts", &"income": "Earn more",
}

var _profile: Profile = Profile.shared()
var _tab: StringName = &"rides"
var _chosen: Resource
var _tabs: Dictionary[StringName, Button] = {}
var _scroll: ScrollContainer
var _grid: GridContainer
var _below: VBoxContainer
var _confirm: Control
var _wide: bool = false


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.box(UiKit.SNOW, 26, 14))
	var all: VBoxContainer = UiKit.column(12)
	add_child(all)
	var tabs: PanelContainer = UiKit.panel(UiKit.ICE, 15, 4)
	all.add_child(tabs)
	var line: HBoxContainer = UiKit.row(6)
	tabs.add_child(line)
	for tab: StringName in [&"rides", &"characters"]:
		var made: Button = UiKit.button("Rides" if tab == &"rides" else "Riders", UiKit.ICE, 17, 44)
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		made.pressed.connect(func() -> void: open(tab))
		line.add_child(made)
		_tabs[tab] = made
	_scroll = ScrollContainer.new()
	all.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", UiKit.px(9))
	_grid.add_theme_constant_override("v_separation", UiKit.px(9))
	_scroll.add_child(_grid)
	_below = UiKit.column(6)
	_below.alignment = BoxContainer.ALIGNMENT_CENTER
	_below.custom_minimum_size.y = UiKit.px(176)
	all.add_child(_below)
	arrange(false)


## A phone shows one row of cards that slides sideways. Beside the rider on a laptop there is room for a grid.
func arrange(wide: bool) -> void:
	_wide = wide
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if wide else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if wide else ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size.y = UiKit.px(128)
	if _chosen != null:
		_refresh()


func open(tab: StringName) -> void:
	_tab = tab
	_choose(_profile.ride() if tab == &"rides" else _profile.character())


## Leaves the garage, or closes the question if one is open.
func close() -> void:
	if _confirm != null:
		_close_confirm()
		return
	preview_changed.emit(_profile.ride(), _profile.character())
	closed.emit()


func _items() -> Array:
	return _profile.catalog.rides if _tab == &"rides" else _profile.catalog.characters


func _owns(item: Resource) -> bool:
	return _profile.owned.has(item.get("id")) or _profile.owned_characters.has(item.get("id"))


func _uses(item: Resource) -> bool:
	return item == _profile.ride() or item == _profile.character()


func _choose(item: Resource) -> void:
	_chosen = item
	if item is RideDef:
		preview_changed.emit(item as RideDef, _profile.character())
	else:
		preview_changed.emit(_profile.ride(), item as CharacterDef)
	_refresh()


func _refresh() -> void:
	for tab: StringName in _tabs:
		UiKit.paint(_tabs[tab], UiKit.INK if tab == _tab else UiKit.ICE, 12)
	for old: Node in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	_grid.columns = 3 if _wide else _items().size()
	for item: Resource in _items():
		var card: Button = _card(item)
		_grid.add_child(card)
		if item == _chosen:
			_reveal.call_deferred(card)
	for old: Node in _below.get_children():
		_below.remove_child(old)
		old.queue_free()
	if _uses(_chosen):
		if _chosen is RideDef:
			for kind: StringName in Upgrades.KINDS:
				_below.add_child(_upgrade(kind))
		else:
			_below.add_child(UiKit.centred("%s is ready to ride" % _chosen.get("title"), 20))
			_below.add_child(UiKit.centred("Riders look different and ride the same", 15, UiKit.MUTED, 500))
	else:
		_describe()


## Scrolls to the chosen card once the new cards have their places.
func _reveal(card: Button) -> void:
	await get_tree().process_frame
	if is_instance_valid(card) and card.is_inside_tree():
		_scroll.ensure_control_visible(card)


func _card(item: Resource) -> Button:
	var card: Button = UiKit.button("", UiKit.ICE, 14, 124)
	card.custom_minimum_size.x = UiKit.px(112)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.paint(card, UiKit.ICE, 16, UiKit.INK if item == _chosen else Color.TRANSPARENT)
	card.pressed.connect(func() -> void: _choose(item))
	# Lets a drag that starts on a card scroll the list.
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var inside: VBoxContainer = UiKit.column(2)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(inside)
	var icon: ItemIcon = ItemIcon.new(item)
	icon.custom_minimum_size = Vector2(UiKit.px(64), UiKit.px(56))
	inside.add_child(icon)
	inside.add_child(UiKit.centred(item.get("title"), 14, UiKit.INK, 600))
	if _uses(item):
		inside.add_child(UiKit.centred("In use", 14, UiKit.BLUE))
	elif _owns(item):
		inside.add_child(UiKit.centred("Yours", 14, UiKit.MUTED))
	else:
		var cost: int = item.get("price")
		inside.add_child(UiKit.price(cost, 14, UiKit.INK if _profile.coins >= cost else UiKit.MUTED))
	return card


## One upgrade of the ride in use. The whole row buys the next level.
func _upgrade(kind: StringName) -> Button:
	var level: int = _profile.level(kind)
	var full: bool = level >= Upgrades.MAX_LEVEL
	var cost: int = 0 if full else _profile.upgrade_cost(kind)
	var enough: bool = not full and _profile.coins >= cost
	var line: Button = UiKit.filled(UiKit.SNOW, 54, 2)
	UiKit.inside(line).add_theme_constant_override("separation", UiKit.px(12))
	var words: VBoxContainer = UiKit.column(5)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.inside(line).add_child(words)
	var top: HBoxContainer = UiKit.row()
	top.add_child(UiKit.wide(Upgrades.TITLES[kind], 17))
	top.add_child(UiKit.label(ABOUT[kind], 14, UiKit.MUTED, 500))
	words.add_child(top)
	var pips: Meter = Meter.new(8, UiKit.BLUE, UiKit.TRACK, Upgrades.MAX_LEVEL)
	pips.value = float(level) / Upgrades.MAX_LEVEL
	words.add_child(pips)
	var tag: PanelContainer = UiKit.panel(UiKit.ORANGE if enough else UiKit.ICE, 13, 0)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.custom_minimum_size = Vector2(UiKit.px(92), UiKit.px(46))
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.add_child(UiKit.centred("Full", 18) if full else UiKit.price(cost, 18, UiKit.INK if enough else UiKit.MUTED))
	UiKit.inside(line).add_child(tag)
	line.pressed.connect(func() -> void:
		if _profile.buy_upgrade(kind):
			SoundBox.of(self).play("buy")
			Trace.write("upgrade %s to %d, coins %d" % [kind, _profile.level(kind), _profile.coins])
			_refresh()
			return
		var shake: Tween = line.create_tween()
		for angle: float in [0.02, -0.02, 0.01, 0.0]:
			shake.tween_property(line, "rotation", angle, 0.05))
	return line


## Something that is not in use: what it can do, and the button to use or buy it.
func _describe() -> void:
	if _chosen is RideDef:
		var ride: RideDef = _chosen as RideDef
		var now: RideDef = _profile.ride()
		for part: Array in [["Speed", ride.launch, now.launch, 1.6], ["Glide", ride.glide, now.glide, 1.85], ["Income", ride.income, now.income, 1.75]]:
			var line: HBoxContainer = UiKit.row(10)
			var title: Label = UiKit.label(part[0], 16)
			title.custom_minimum_size.x = UiKit.px(62)
			line.add_child(title)
			var bar: Meter = Meter.new(10, UiKit.BLUE)
			bar.value = inverse_lerp(0.6, part[3], part[1])
			line.add_child(bar)
			var better: int = roundi((part[1] - part[2]) * 100.0)
			var change: Label = UiKit.label("%+d%%" % better if better != 0 else "same", 14, UiKit.MUTED if better <= 0 else UiKit.BLUE, 700)
			change.custom_minimum_size.x = UiKit.px(52)
			change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			line.add_child(change)
			_below.add_child(line)
	else:
		_below.add_child(UiKit.centred("Riders look different and ride the same", 15, UiKit.MUTED, 500))
	var act: Button
	if _owns(_chosen):
		act = UiKit.button("Use", UiKit.ORANGE, 22, 58)
		act.pressed.connect(_use)
	else:
		var cost: int = _chosen.get("price")
		var missing: int = cost - _profile.coins
		act = UiKit.filled(UiKit.ORANGE, 58)
		act.disabled = missing > 0
		if missing > 0:
			UiKit.inside(act).add_child(UiKit.price(missing, 18, UiKit.MUTED))
			UiKit.inside(act).add_child(UiKit.label("more to go", 18, UiKit.MUTED))
		else:
			UiKit.inside(act).add_child(UiKit.label("Buy", 22, UiKit.INK, 700))
			UiKit.inside(act).add_child(UiKit.price(cost, 22))
		act.pressed.connect(_ask)
	if not act.disabled:
		UiKit.paint(act, UiKit.ORANGE, 16, UiKit.INK)
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = UiKit.px(6)
	_below.add_child(gap)
	_below.add_child(act)


func _use() -> void:
	if _chosen is RideDef:
		_profile.equip(_chosen.get("id"))
	else:
		_profile.wear_character(_chosen.get("id"))
	Trace.write("use %s" % _chosen.get("id"))
	_choose(_chosen)


func _ask() -> void:
	if _confirm != null:
		return
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(UiKit.INK, 0.6)
	shade.top_level = true
	shade.size = get_viewport_rect().size
	_confirm = shade
	add_child(shade)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var card: PanelContainer = UiKit.panel(UiKit.SNOW, 26, 22)
	centre.add_child(card)
	var inside: VBoxContainer = UiKit.column(16)
	card.add_child(inside)
	inside.add_child(UiKit.centred("Buy %s?" % _chosen.get("title"), 28))
	inside.add_child(UiKit.price(_chosen.get("price"), 26))
	var answers: HBoxContainer = UiKit.row(10)
	inside.add_child(answers)
	var cancel: Button = UiKit.button("Cancel", UiKit.ICE, 19)
	var buy: Button = UiKit.button("Buy", UiKit.ORANGE, 19)
	for answer: Button in [cancel, buy]:
		answer.custom_minimum_size.x = UiKit.px(136)
		answers.add_child(answer)
	cancel.pressed.connect(_close_confirm)
	buy.pressed.connect(func() -> void:
		buy.disabled = true
		var id: StringName = _chosen.get("id")
		var done: bool = _profile.buy_ride(id) if _chosen is RideDef else _profile.buy_character(id)
		if done:
			SoundBox.of(self).play("gift")
		Trace.write("buy %s %s, coins %d" % [id, "ok" if done else "refused", _profile.coins])
		_close_confirm()
		_choose(_chosen))


func _close_confirm() -> void:
	if _confirm != null:
		_confirm.queue_free()
		_confirm = null
