class_name ResultScreen
extends PanelContainer
## Distance and money after a run, and what to do next.

signal again
signal garage_pressed

var _profile: Profile = Profile.shared()


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.box(UiKit.SNOW, 26, 18))


func show_run(summary: Dictionary) -> void:
	for old: Node in get_children():
		old.queue_free()
	var all: VBoxContainer = UiKit.column(12)
	add_child(all)
	var is_best: bool = summary["new_best"]
	var old_best: int = summary["old_best"]
	var top: HBoxContainer = UiKit.row(8)
	all.add_child(top)
	top.add_child(UiKit.wide("%s m" % UiKit.number(summary["distance"]), 44, UiKit.INK, 700))
	var missing: int = old_best - int(summary["distance"])
	var side: VBoxContainer = UiKit.column(0)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(side)
	if summary["buried"]:
		side.add_child(_right("Buried by the avalanche"))
	side.add_child(_right("Your first distance" if old_best == 0 else "New best!" if is_best else "%s m to your best" % UiKit.number(missing)))
	var bar: Meter = Meter.new(12, UiKit.GOLD if is_best else UiKit.ORANGE)
	bar.value = 1.0 if is_best or old_best == 0 else float(summary["distance"]) / old_best
	all.add_child(bar)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiKit.px(7))
	grid.add_theme_constant_override("v_separation", UiKit.px(7))
	all.add_child(grid)
	var goals: int = (summary["goals"] as Array).size()
	for part: Array in [
		["Coins", summary["coins"], true], ["Distance", summary["distance_money"], true],
		["Airtime", summary["air_money"], true], [_count(summary["flips"], "flip"), summary["flip_money"], true],
		[_count(summary["close"], "close call"), summary["close_money"], true],
		[_count(goals, "goal"), summary["goal_money"], true],
		[_count(summary["escapes"], "escape"), summary["escape_money"], int(summary["escapes"]) > 0],
	]:
		if part[2]:
			grid.add_child(_cell(part[0], part[1]))
	var total: HBoxContainer = UiKit.row(7)
	all.add_child(total)
	total.add_child(UiKit.wide("You earned", 22, UiKit.INK, 700))
	total.add_child(CoinIcon.new(UiKit.px(30)))
	var value: Label = UiKit.label("0", 32, UiKit.INK, 700)
	total.add_child(value)
	create_tween().tween_method(func(part: float) -> void: value.text = UiKit.number(roundi(int(summary["total"]) * part)), 0.0, 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	var ride: Button = UiKit.sign_button("Ride again", 76, 31)
	ride.pressed.connect(func() -> void:
		ride.disabled = true
		again.emit())
	all.add_child(ride)
	var next: Dictionary = _profile.suggestion()
	var garage: Button = UiKit.filled(UiKit.ICE, 50)
	UiKit.inside(garage).add_child(UiKit.label("Open the garage" if next.is_empty() else "Buy %s for" % next["title"], 17))
	if not next.is_empty():
		UiKit.inside(garage).add_child(UiKit.price(next["cost"], 17))
	garage.pressed.connect(func() -> void:
		garage.disabled = true
		garage_pressed.emit())
	all.add_child(garage)
	if is_best and old_best > 0 or goals > 0:
		SoundBox.of(self).play("best" if is_best else "goal")


func _right(text: String) -> Label:
	var made: Label = UiKit.label(text, 15, UiKit.MUTED)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return made


func _count(amount: int, thing: String) -> String:
	return "%d %s%s" % [amount, thing, "" if amount == 1 else "s"]


func _cell(title: String, amount: int) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = UiKit.box(UiKit.ICE, 11, 6)
	style.content_margin_left = UiKit.px(11)
	style.content_margin_right = UiKit.px(11)
	made.add_theme_stylebox_override("panel", style)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line: HBoxContainer = UiKit.row(6)
	made.add_child(line)
	line.add_child(UiKit.wide(title, 16))
	line.add_child(UiKit.label(UiKit.number(amount), 16, UiKit.INK, 700))
	return made
