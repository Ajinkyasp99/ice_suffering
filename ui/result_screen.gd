class_name ResultScreen
extends PanelContainer
## Distance and money after a run, counted up line by line.

signal again

var _button: Button


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.box(UiKit.GLASS, 44, Color(UiKit.ICE, 0.35), 44))


func show_run(summary: Dictionary) -> void:
	for old: Node in get_children():
		old.queue_free()
	var all: VBoxContainer = UiKit.column(18)
	all.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(all)
	var title: String = "Wipeout!" if summary["crashed"] else "New best!" if summary["new_best"] else "Nice ride!"
	all.add_child(_centred(title, 66, UiKit.GOLD if summary["new_best"] else UiKit.ICE))
	all.add_child(_centred("%s m" % UiKit.number(summary["distance"]), 128, Color.WHITE))
	all.add_child(_centred("Your first distance" if summary["old_best"] == 0 else "%s %s m" % ["Before" if summary["new_best"] else "Best", UiKit.number(summary["old_best"])], 36, UiKit.MUTED))
	var tween: Tween = create_tween()
	tween.tween_interval(0.15)
	for line: Array in [["Coins", "coins"], ["Distance", "distance_money"], ["Air time  %.1f s" % summary["air_seconds"], "air_money"], ["Flips  x%d" % summary["flips"], "flip_money"]]:
		_count(all, tween, line[0], summary[line[1]], 40, 0.2)
	_count(all, tween, "You earned", summary["total"], 62, 0.45)
	_button = UiKit.button("Back to start", UiKit.WARM, 54)
	_button.custom_minimum_size = Vector2(460, 150)
	_button.pressed.connect(func() -> void:
		_button.disabled = true
		again.emit())
	all.add_child(_button)


func _count(parent: Control, tween: Tween, text: String, amount: int, size_: int, seconds: float) -> void:
	var line: HBoxContainer = UiKit.row(14)
	var title: Label = UiKit.label(text, size_, UiKit.MUTED if size_ < 50 else Color.WHITE, 600)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	line.add_child(CoinIcon.new(size_))
	var value: Label = UiKit.label("0", size_, UiKit.GOLD, 700)
	value.custom_minimum_size.x = 190.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(value)
	parent.add_child(line)
	tween.tween_method(func(part: float) -> void: value.text = UiKit.number(roundi(amount * part)), 0.0, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _centred(text: String, size_: int, colour: Color) -> Label:
	var made: Label = UiKit.label(text, size_, colour, 700)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return made
