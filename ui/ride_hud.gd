class_name RideHud
extends Control
## Shown while riding. Everything that is read during a ride is at the top: coins, distance, speed and one meter
## that shows what matters now. The slope itself stays free.

signal pause_pressed

## From this far before the best distance, a tag counts down.
const BEST_NEAR: float = 500.0
## The ghost has a tag up to this many metres away. New numbers come a few times a second, so that they can be read.
const GHOST_NEAR: float = 300.0
const GHOST_EVERY: float = 0.2
const DISTANCE_SIZE: float = 38.0
const NOTE_SIZE: float = 30.0
const LOUD_SIZE: float = 64.0
const SMALL_SIZE: float = 17.0

@export var run: SlopeRun
@export var input: SteerInput

static var _warm: bool = false

var _distance: Label
var _note: Label
var _loud: Label
var _under: Label
var _coins: Label
var _speed: Label
var _meter: Meter
var _meter_text: Label
var _best_tag: PanelContainer
var _best_text: Label
var _ghost_tag: PanelContainer
var _ghost_text: Label
var _ghost_wait: float = 0.0
var _magnet: PanelContainer
var _magnet_text: Label
var _shield: PanelContainer
var _glow: TextureRect
var _debug: Label
var _shown_speed: float = 0.0
var _note_left: float = 0.0
var _loud_left: float = 0.0
var _coin_bounce: float = 0.0
var _brake_taught: bool = false
var _numbers: Dictionary[Label, int] = {}
var _flip_taught: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_glow()
	var ring: TouchRing = TouchRing.new()
	ring.input = input
	add_child(ring)
	_build_top()
	_build_tags()
	_note = _line(NOTE_SIZE, UiKit.GOLD, 212)
	_loud = _line(LOUD_SIZE, UiKit.GOLD, 200)
	_under = _line(22, Color.WHITE, 276)
	_debug = UiKit.outlined("", 10)
	_debug.position = Vector2(0, UiKit.px(44))
	_debug.visible = Trace.enabled()
	add_child(_debug)
	_connect()


## Draws every letter of the ride display once, almost invisibly, while the start screen is up.
## Drawing a big outlined letter for the first time takes long enough to be felt in the first seconds of a ride.
static func warm_up(parent: Control) -> void:
	if _warm:
		return
	_warm = true
	var letters: String = "0123456789.,!+/ mkhsSwipe up or down to flipPull down to slow downJetpackPlaneBalloonParachuteAvalanche behindRush"
	var box: Control = Control.new()
	box.modulate.a = 0.012
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for size_: float in [DISTANCE_SIZE, NOTE_SIZE, SMALL_SIZE]:
		box.add_child(UiKit.outlined(letters, size_))
	box.add_child(UiKit.outlined("Avalanche!New best!", LOUD_SIZE))
	box.add_child(UiKit.outlined("Stay on the iceGo further", 22))
	box.add_child(UiKit.label("0123456789 Best in mMagnetShield1 hitsGhost ahead behind Last beside you", 16, Color.WHITE))
	parent.add_child(box)
	parent.get_tree().create_timer(0.3).timeout.connect(box.queue_free)


## A laptop shows the rider higher up, so the messages move up too.
func arrange(wide: bool) -> void:
	for part: Array in [[_note, 212, 138], [_loud, 200, 126], [_under, 276, 198]]:
		var line: Label = part[0]
		var height: float = line.size.y
		line.offset_top = UiKit.px(part[2] if wide else part[1])
		line.offset_bottom = line.offset_top + height


func _build_glow() -> void:
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.76, 1.0])
	fade.colors = PackedColorArray([Color(UiKit.GOLD, 0.0), Color(UiKit.GOLD, 0.0), Color(1.0, 0.82, 0.30, 0.85)])
	var picture: GradientTexture2D = GradientTexture2D.new()
	picture.gradient = fade
	picture.width = 128
	picture.height = 128
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.08, 0.5)
	_glow = TextureRect.new()
	_glow.texture = picture
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.modulate.a = 0.0
	add_child(_glow)


func _build_top() -> void:
	var top: VBoxContainer = UiKit.column(2)
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.offset_left = -UiKit.px(100)
	top.offset_right = UiKit.px(100)
	add_child(top)
	_distance = UiKit.outlined("0 m", DISTANCE_SIZE)
	_speed = UiKit.outlined("", SMALL_SIZE)
	_meter = Meter.new(17, UiKit.GOLD, UiKit.INK, 1, 3)
	_meter_text = UiKit.outlined("Rush", SMALL_SIZE)
	for part: Control in [_distance, _speed, _meter, _meter_text]:
		top.add_child(part)
	var money: HBoxContainer = UiKit.row(6)
	money.add_child(CoinIcon.new(UiKit.px(26)))
	_coins = UiKit.outlined("0", 21)
	money.add_child(_coins)
	money.position = Vector2(0, UiKit.px(4))
	add_child(money)
	var pause: Button = UiKit.icon_button(&"pause", "Pause")
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause.offset_left = -UiKit.px(44)
	pause.offset_bottom = UiKit.px(44)
	pause.pressed.connect(func() -> void: pause_pressed.emit())
	add_child(pause)


func _build_tags() -> void:
	_best_tag = UiKit.tag(&"flag", "")
	_best_text = _text_of(_best_tag)
	_magnet = UiKit.tag(&"magnet", "")
	_magnet_text = _text_of(_magnet)
	_shield = UiKit.tag(&"shield", "Shield")
	_ghost_tag = UiKit.tag(&"ghost", "")
	_ghost_text = _text_of(_ghost_tag)
	var race: VBoxContainer = UiKit.column(8)
	race.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for tag: PanelContainer in [_ghost_tag, _best_tag]:
		tag.size_flags_horizontal = Control.SIZE_SHRINK_END
		race.add_child(tag)
	_put_right(race, 132)
	var powers: VBoxContainer = UiKit.column(8)
	powers.alignment = BoxContainer.ALIGNMENT_BEGIN
	for tag: PanelContainer in [_magnet, _shield]:
		tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		powers.add_child(tag)
	# Under the coins. Lower down, a rider at the side of the screen would be behind them.
	powers.position = Vector2(0.0, UiKit.px(132))
	add_child(powers)
	for tag: PanelContainer in [_ghost_tag, _best_tag, _magnet, _shield]:
		tag.visible = false


func _text_of(tag: PanelContainer) -> Label:
	return tag.get_child(0).get_child(1) as Label


## Holds something at the right edge. It grows to the left.
func _put_right(target: Control, offset: float) -> void:
	target.anchor_left = 1.0
	target.anchor_right = 1.0
	target.offset_left = 0.0
	target.offset_right = 0.0
	target.offset_top = UiKit.px(offset)
	target.offset_bottom = UiKit.px(offset)
	target.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(target)


func _line(size_: float, colour: Color, top: float) -> Label:
	var made: Label = UiKit.outlined("", size_, colour)
	made.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	made.offset_top = UiKit.px(top)
	made.modulate.a = 0.0
	add_child(made)
	return made


func _connect() -> void:
	run.coins.collected.connect(func(_slot: int) -> void: _coin_bounce = 1.0)
	# Words only where they help: a danger, a new best, and how to play in the very first run. Everything else shows by
	# itself, and the owner wants the picture free.
	run.avalanche.started.connect(func() -> void:
		# An older note, like how to brake, must not come back after it.
		_note_left = 0.0
		_shout("Avalanche!", "Stay on the ice"))
	run.best_beaten.connect(func() -> void:
		if not run.wonder.is_on():
			_shout("New best!", "Go further"))
	run.ramp_jumped.connect(func() -> void:
		if Profile.shared().runs < 1 and not _flip_taught:
			_flip_taught = true
			_say("Swipe up or down to flip" if UiKit.is_phone() else "Up or Down to flip"))
	run.rider.landed.connect(func(_impact: float, seconds: float) -> void:
		if run.avalanche.is_fright() or run.wonder.is_on() or run.avalanche.is_on():
			return
		if seconds > 0.4 and not _brake_taught and _note_left < 0.4 and Profile.shared().runs < 1:
			_brake_taught = true
			_say("Pull down to slow down" if UiKit.is_phone() else "Hold S or Down to slow down"))


func _process(delta: float) -> void:
	_shown_speed = lerpf(_shown_speed, run.rider.forward_speed, 1.0 - exp(-8.0 * delta))
	if _is_new(_distance, int(run.view_distance)):
		_distance.text = "%s m" % UiKit.number(int(run.view_distance))
	if _is_new(_speed, roundi(_shown_speed * 3.6)):
		_speed.text = "%d km/h" % roundi(_shown_speed * 3.6)
	if _is_new(_coins, run.coins.taken):
		_coins.text = str(run.coins.taken)
	if _coin_bounce > 0.0:
		_coin_bounce = move_toward(_coin_bounce, 0.0, delta / 0.2)
		_coins.pivot_offset = _coins.size * 0.5
		_coins.scale = Vector2.ONE * (1.0 + 0.35 * _coin_bounce)
	_show_meter()
	var to_best: float = run.best - run.view_distance
	_best_tag.visible = run.best > 60 and to_best > 0.0 and to_best < BEST_NEAR
	if _best_tag.visible and _is_new(_best_text, ceili(to_best / 10.0)):
		_best_text.text = "Best in %d m" % (ceili(to_best / 10.0) * 10)
	_show_ghost(delta)
	_magnet.visible = run.powers.magnet_left > 0.0
	if _magnet.visible and _is_new(_magnet_text, ceili(run.powers.magnet_left)):
		_magnet_text.text = "Magnet %d s" % ceili(run.powers.magnet_left)
	_shield.visible = run.powers.shield
	# A small message waits until a big one is gone.
	if _loud_left <= 0.0:
		_note_left = maxf(0.0, _note_left - delta)
	_loud_left = maxf(0.0, _loud_left - delta)
	_note.modulate.a = smoothstep(0.0, 0.3, _note_left) * float(_loud_left <= 0.0)
	_loud.modulate.a = smoothstep(0.0, 0.3, _loud_left)
	_under.modulate.a = _loud.modulate.a
	_glow.modulate.a = move_toward(_glow.modulate.a, 1.0 if run.rush.is_on() else 0.0, delta / 0.35)
	_glow.position = -global_position
	_glow.size = get_viewport_rect().size
	if _debug.visible:
		_debug.text = "%d fps  %d%%" % [Engine.get_frames_per_second(), roundi(get_viewport().scaling_3d_scale * 100.0)]


## True when a label has to show another number than before. Building texts in every picture costs more than all the
## rest here.
func _is_new(label: Label, number: int) -> bool:
	if _numbers.get(label, -1) == number:
		return false
	_numbers[label] = number
	return true


## How far the ghost is away. It has no tag any more when its ride is over.
func _show_ghost(delta: float) -> void:
	_ghost_wait -= delta
	if _ghost_wait > 0.0:
		return
	_ghost_wait = GHOST_EVERY
	var gap: float = run.ghost_gap()
	_ghost_tag.visible = not run.ghost_over() and absf(gap) <= GHOST_NEAR
	if not _ghost_tag.visible:
		return
	# Until the best is beaten once, an old save only has a ghost of a shorter ride.
	var title: String = "Ghost" if run.ghost.distance >= run.best else "Last ghost"
	var metres: int = roundi(absf(gap))
	_ghost_text.text = "%s beside you" % title if metres == 0 else "%s %d m %s" % [title, metres, "ahead" if gap > 0.0 else "behind"]


## One meter for the thing that matters most at the moment.
func _show_meter() -> void:
	if run.rider.jet_left > 0.0:
		_set_meter(run.rider.jet_left / run.tuning.jet_seconds, UiKit.SKY, "Jetpack %d s" % ceili(run.rider.jet_left))
	elif run.rider.plane.is_on():
		_show_flight(run.rider.plane)
	elif run.rider.balloon.is_on():
		_show_balloon(run.rider.balloon)
	elif run.avalanche.is_on():
		_set_meter(minf(run.avalanche.gap / Avalanche.START_GAP, 1.0), UiKit.SNOW, "Avalanche %d m behind" % maxi(0, roundi(run.avalanche.gap)))
	elif run.rush.is_on():
		_set_meter(run.rush.left / Rush.SECONDS, UiKit.ORANGE, "Rush %d s" % ceili(run.rush.left))
	else:
		_set_meter(run.rush.fill, UiKit.GOLD, "Rush")


## Seconds that are left in the plane, then metres down to the snow.
func _show_flight(plane: PlaneRide) -> void:
	if plane.is_falling():
		var high: float = maxf(0.0, run.view_y - run.terrain.height(run.view_x, run.view_distance))
		_set_meter(high / (run.tuning.plane_height + 4.0), UiKit.SNOW, "Parachute %d m" % ceili(high))
	elif plane.phase == PlaneRide.Phase.FLY:
		_set_meter(1.0 - plane.time / plane.fly_seconds, UiKit.SKY, "Plane %d s" % ceili(plane.fly_seconds - plane.time))
	else:
		_set_meter(1.0, UiKit.SKY, "Plane")


## Seconds that are left in the basket.
func _show_balloon(balloon: BalloonRide) -> void:
	if balloon.phase == BalloonRide.Phase.FLY:
		_set_meter(1.0 - balloon.time / balloon.fly_seconds, UiKit.SKY, "Balloon %d s" % ceili(balloon.fly_seconds - balloon.time))
	else:
		_set_meter(1.0 if balloon.phase == BalloonRide.Phase.CLIMB else 0.0, UiKit.SKY, "Balloon")


func _set_meter(part: float, colour: Color, text: String) -> void:
	_meter.value = part
	_meter.colour = colour
	_meter_text.text = text


func _say(text: String) -> void:
	_note.text = text
	_note_left = 1.3
	_pop(_note)


## For the few big moments.
func _shout(text: String, under: String) -> void:
	_loud.text = text
	_under.text = under
	_loud_left = 1.7
	_pop(_loud)


func _pop(line: Label) -> void:
	line.pivot_offset = line.size * 0.5
	line.scale = Vector2.ONE * 1.3
	line.create_tween().tween_property(line, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
