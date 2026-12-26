class_name ShopScreen
extends PanelContainer
## Rides and characters. Choosing one shows it on the slope. Buying asks first.

signal closed
signal preview_changed(ride: RideDef, character: CharacterDef)

var _profile: Profile = Profile.shared()
var _tab: StringName = &"rides"
var _chosen: Resource
var _tabs: Dictionary[StringName, Button] = {}
var _scroll: ScrollContainer
var _grid: GridContainer
var _name: Label
var _bars: VBoxContainer
var _action: Button
var _confirm: Control


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.box(UiKit.GLASS, 44, Color(UiKit.ICE, 0.35), 26))
	var all: VBoxContainer = UiKit.column(16)
	add_child(all)
	var top: HBoxContainer = UiKit.row(14)
	all.add_child(top)
	var back: Button = UiKit.button("Back", Color(0.20, 0.32, 0.55), 38)
	back.custom_minimum_size = Vector2(170, 126)
	back.pressed.connect(close)
	top.add_child(back)
	for tab: StringName in [&"rides", &"characters"]:
		var made: Button = UiKit.button("Rides" if tab == &"rides" else "Characters", UiKit.CARD, 42)
		made.custom_minimum_size.y = 126
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		made.pressed.connect(func() -> void: open(tab))
		top.add_child(made)
		_tabs[tab] = made
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	all.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_scroll.add_child(_grid)
	var bottom: HBoxContainer = UiKit.row(20)
	all.add_child(bottom)
	var about: VBoxContainer = UiKit.column(6)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(about)
	_name = UiKit.label("", 46, Color.WHITE, 700)
	about.add_child(_name)
	_bars = UiKit.column(6)
	about.add_child(_bars)
	_action = UiKit.button("", UiKit.WARM, 44)
	_action.custom_minimum_size = Vector2(330, 150)
	_action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_action.pressed.connect(_act)
	bottom.add_child(_action)


func open(tab: StringName) -> void:
	_tab = tab
	_choose(_profile.ride() if tab == &"rides" else _profile.character())


## Leaves the shop, or closes the question if one is open.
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
		UiKit.paint(_tabs[tab], UiKit.CARD_ON if tab == _tab else UiKit.CARD)
	for old: Node in _grid.get_children():
		old.queue_free()
	for item: Resource in _items():
		var card: Button = _card(item)
		_grid.add_child(card)
		if item == _chosen:
			_reveal.call_deferred(card)
	_name.text = _chosen.get("title")
	for old: Node in _bars.get_children():
		old.queue_free()
	if _chosen is RideDef:
		var ride: RideDef = _chosen as RideDef
		_bars.add_child(_bar("Speed", ride.launch, 1.6))
		_bars.add_child(_bar("Glide", ride.glide, 1.85))
		_bars.add_child(_bar("Income", ride.income, 1.75))
	else:
		_bars.add_child(UiKit.label("Rides with any sled, board or skis", 28, UiKit.MUTED, 500))
	_fill_action()


## Scrolls to the chosen card once the new cards have their places.
func _reveal(card: Button) -> void:
	await get_tree().process_frame
	if is_instance_valid(card) and card.is_inside_tree():
		_scroll.ensure_control_visible(card)


func _card(item: Resource) -> Button:
	var card: Button = UiKit.button("", UiKit.CARD)
	card.custom_minimum_size = Vector2(150, 250)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.paint(card, UiKit.CARD_ON if item == _chosen else UiKit.CARD)
	card.pressed.connect(func() -> void: _choose(item))
	# Lets a drag that starts on a card scroll the list.
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var inside: VBoxContainer = UiKit.column(4)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(inside)
	var icon: ItemIcon = ItemIcon.new(item)
	inside.add_child(icon)
	var title: Label = UiKit.label(item.get("title"), 30, Color.WHITE, 600)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(title)
	if _uses(item):
		inside.add_child(_status("Using", UiKit.GOOD))
	elif _owns(item):
		inside.add_child(_status("Owned", UiKit.MUTED))
	else:
		var cost: int = item.get("price")
		inside.add_child(UiKit.price(cost, 32, UiKit.GOLD if _profile.coins >= cost else UiKit.MUTED))
	return card


func _status(text: String, colour: Color) -> Label:
	var made: Label = UiKit.label(text, 30, colour, 600)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return made


func _bar(text: String, value: float, most: float) -> HBoxContainer:
	var line: HBoxContainer = UiKit.row(12)
	var title: Label = UiKit.label(text, 28, UiKit.MUTED, 500)
	title.custom_minimum_size.x = 110
	line.add_child(title)
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.6
	bar.max_value = most
	bar.step = 0.01
	bar.value = value
	bar.custom_minimum_size.y = 20
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", UiKit.box(Color(0, 0.05, 0.15, 0.45), 10))
	bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.ICE, 10))
	line.add_child(bar)
	return line


func _fill_action() -> void:
	for old: Node in _action.get_children():
		old.free()
	_action.text = ""
	_action.disabled = false
	if _uses(_chosen):
		_action.text = "Using"
		_action.disabled = true
		UiKit.paint(_action, Color(0.20, 0.45, 0.50))
	elif _owns(_chosen):
		_action.text = "Use"
		UiKit.paint(_action, Color(0.20, 0.66, 0.52))
	else:
		var cost: int = _chosen.get("price")
		var enough: bool = _profile.coins >= cost
		_action.disabled = not enough
		UiKit.paint(_action, UiKit.WARM)
		var inside: VBoxContainer = UiKit.column(0)
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		_action.add_child(inside)
		inside.add_child(UiKit.price(cost, 44))
		inside.add_child(_status("Buy" if enough else "%s more to go" % UiKit.number(cost - _profile.coins), Color.WHITE if enough else UiKit.MUTED))


func _act() -> void:
	if _owns(_chosen):
		if _chosen is RideDef:
			_profile.equip(_chosen.get("id"))
		else:
			_profile.wear_character(_chosen.get("id"))
		Trace.write("use %s" % _chosen.get("id"))
		_choose(_chosen)
	else:
		_ask()


func _ask() -> void:
	if _confirm != null:
		return
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.06, 0.15, 0.55)
	shade.top_level = true
	shade.size = get_viewport_rect().size
	_confirm = shade
	add_child(shade)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var card: PanelContainer = UiKit.panel(44)
	card.add_theme_stylebox_override("panel", UiKit.box(Color(0.09, 0.20, 0.42, 0.98), 44, Color(UiKit.ICE, 0.5), 44))
	centre.add_child(card)
	var inside: VBoxContainer = UiKit.column(28)
	card.add_child(inside)
	var question: Label = UiKit.label("Buy %s?" % _chosen.get("title"), 54, Color.WHITE, 700)
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(question)
	inside.add_child(UiKit.price(_chosen.get("price"), 60, UiKit.GOLD))
	var answers: HBoxContainer = UiKit.row(22)
	inside.add_child(answers)
	var cancel: Button = UiKit.button("Cancel", Color(0.20, 0.32, 0.55))
	var buy: Button = UiKit.button("Buy")
	for answer: Button in [cancel, buy]:
		answer.custom_minimum_size = Vector2(300, 140)
		answers.add_child(answer)
	cancel.pressed.connect(_close_confirm)
	buy.pressed.connect(func() -> void:
		buy.disabled = true
		var id: StringName = _chosen.get("id")
		var done: bool = _profile.buy_ride(id) if _chosen is RideDef else _profile.buy_character(id)
		Trace.write("buy %s %s, coins %d" % [id, "ok" if done else "refused", _profile.coins])
		_close_confirm()
		_choose(_chosen))


func _close_confirm() -> void:
	if _confirm != null:
		_confirm.queue_free()
		_confirm = null
