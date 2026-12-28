class_name GoalsScreen
extends Sheet
## Three goals, the gift of the day and the slope of the week.

signal weekly_pressed

var _profile: Profile = Profile.shared()
var _list: VBoxContainer
var _money: Label
var _days: HBoxContainer
var _open: Button
var _week: Label
var _week_button: Button


func _init() -> void:
	super("Goals")


func _ready() -> void:
	var purse: HBoxContainer = UiKit.price(0, 20)
	_money = purse.get_child(1) as Label
	top.add_child(purse)
	top.move_child(purse, 1)
	_list = UiKit.column(11)
	all.add_child(_list)
	heading("Daily gift")
	_days = UiKit.row(5)
	all.add_child(_days)
	_open = UiKit.button("Open today's gift", UiKit.ORANGE, 20)
	UiKit.paint(_open, UiKit.ORANGE, 14, UiKit.INK)
	_open.pressed.connect(_open_gift)
	all.add_child(_open)
	var card: PanelContainer = UiKit.panel(UiKit.INK, 18, 16)
	all.add_child(card)
	var inside: VBoxContainer = UiKit.column(9)
	card.add_child(inside)
	inside.add_child(UiKit.label("Slope of the week", 22, Color.WHITE, 700))
	_week = UiKit.label("", 16, Color.WHITE, 500)
	_week.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inside.add_child(_week)
	_week_button = UiKit.button("", UiKit.GOLD, 18, 50)
	UiKit.paint(_week_button, UiKit.GOLD, 14)
	_week_button.pressed.connect(func() -> void: weekly_pressed.emit())
	inside.add_child(_week_button)
	refresh()


func refresh() -> void:
	_money.text = UiKit.number(_profile.coins)
	for old: Node in _list.get_children() + _days.get_children():
		old.queue_free()
	for goal: Goals.Goal in _profile.goals.active:
		_list.add_child(GoalCard.new(goal))
	var ready: bool = _profile.gift.is_ready()
	var place: int = _profile.gift.place()
	# On the day of the seventh gift, the row still shows all seven opened.
	var opened: int = DailyGift.GIFTS.size() if place == 0 and not ready and _profile.gift.opened > 0 else place
	for i: int in DailyGift.GIFTS.size():
		_days.add_child(_day(i, i < opened, i == opened and ready))
	_open.disabled = not ready
	_open.text = "Open today's gift" if ready else "Next gift tomorrow"
	UiKit.paint(_open, UiKit.ORANGE, 14, UiKit.INK)
	var best: int = _profile.best_of_week()
	var left: int = Weekly.days_left()
	_week.text = "The same trees, ramps and coins for everyone. %s %s" % [
		"Changes tomorrow." if left == 1 else "Changes in %d days." % left,
		"Your best here is %s m." % UiKit.number(best) if best > 0 else "You have not tried it yet."]
	_week_button.text = "Back to the usual slope" if Weekly.chosen else "Ride this slope"


func _day(i: int, opened: bool, now: bool) -> PanelContainer:
	var card: PanelContainer = UiKit.panel(UiKit.BLUE if opened else UiKit.ORANGE if now else UiKit.SNOW, 12, 0)
	card.custom_minimum_size.y = UiKit.px(78)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ink: Color = Color.WHITE if opened else UiKit.INK
	var inside: VBoxContainer = UiKit.column(4)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(inside)
	inside.add_child(UiKit.centred("Day %d" % (i + 1), 13, ink, 600))
	inside.add_child(Glyph.new(&"check" if opened else &"gift", 20, ink))
	inside.add_child(UiKit.centred(str(DailyGift.GIFTS[i]), 14, ink))
	return card


func _open_gift() -> void:
	var found: int = _profile.open_gift()
	if found <= 0:
		return
	Trace.write("gift %d, coins %d" % [found, _profile.coins])
	SoundBox.of(self).play("gift")
	refresh()
