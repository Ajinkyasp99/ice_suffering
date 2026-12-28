class_name HomeScreen
extends VBoxContainer
## The start: what to do next, one big button to ride, and the ways to the garage and the goals.

signal ride_pressed
signal garage_pressed
signal goals_pressed
signal usual_slope_pressed

var _profile: Profile = Profile.shared()
var _best: PanelContainer
var _goal: Button
var _garage: Button
var _goals: Button


func _ready() -> void:
	add_theme_constant_override("separation", UiKit.px(12))
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var best: int = _profile.best_of_week() if Weekly.chosen else _profile.best
	_best = UiKit.tag(&"flag", "Best %s m" % UiKit.number(best) if best > 0 else "Your first ride")
	_best.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_best)
	_goal = UiKit.button("", UiKit.SNOW, 18, 74)
	_goal.pressed.connect(func() -> void: goals_pressed.emit())
	add_child(_goal)
	var ride: Button = UiKit.sign_button("Ride", 92, 40)
	ride.pressed.connect(func() -> void: ride_pressed.emit())
	add_child(ride)
	var ways: HBoxContainer = UiKit.row(12)
	add_child(ways)
	_garage = UiKit.plain_button("Garage", &"sled")
	_garage.pressed.connect(func() -> void: garage_pressed.emit())
	ways.add_child(_garage)
	_goals = UiKit.plain_button("Goals", &"flag")
	_goals.pressed.connect(func() -> void: goals_pressed.emit())
	ways.add_child(_goals)
	if Weekly.chosen:
		var usual: Button = UiKit.plain_button("Back to the usual slope", &"mountain", 50)
		usual.pressed.connect(func() -> void: usual_slope_pressed.emit())
		add_child(usual)
	_profile.changed.connect(refresh)
	refresh()


func refresh() -> void:
	for old: Node in _goal.get_children():
		old.queue_free()
	var card: GoalCard = GoalCard.new(_profile.goals.nearest())
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal.add_child(card)
	UiKit.badge(_garage, not _profile.suggestion().is_empty())
	UiKit.badge(_goals, _profile.gift.is_ready())
