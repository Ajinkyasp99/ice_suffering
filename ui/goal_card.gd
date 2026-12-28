class_name GoalCard
extends PanelContainer
## One goal: what to do, what it pays and how far it is.


func _init(goal: Goals.Goal) -> void:
	add_theme_stylebox_override("panel", UiKit.box(UiKit.SNOW, 16, 13))
	var all: VBoxContainer = UiKit.column(8)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(all)
	var top: HBoxContainer = UiKit.row(8)
	all.add_child(top)
	top.add_child(UiKit.wide(goal.text(), 17))
	top.add_child(UiKit.price(goal.pay(), 17))
	var bottom: HBoxContainer = UiKit.row(10)
	all.add_child(bottom)
	var bar: Meter = Meter.new(10)
	bar.value = goal.part()
	bottom.add_child(bar)
	bottom.add_child(UiKit.label(goal.progress(), 14, UiKit.MUTED))
