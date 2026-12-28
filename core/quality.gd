class_name AutoQuality
extends Node
## Keeps the movement smooth and the picture as sharp as the device allows. If drawing is too slow it takes
## one step down: first less smooth edges, then a lower 3D resolution. On a screen with 90 pictures a second or
## more it soon draws on every second picture instead: an even rhythm looks better than one that jumps.
## When steps down do not make the game faster, it goes back to the sharpest one that was as fast,
## because blur would be for nothing.
## The interface stays sharp and the rules never change.

signal changed(scale: float)

## The steps, from best to fastest: 3D resolution, and Viewport.MSAA for smooth edges.
## Phone chips smooth edges almost for free, so the app keeps that and gives up resolution.
const APP_STEPS: Array[Vector2] = [Vector2(1.0, 2), Vector2(1.0, 1), Vector2(0.85, 1), Vector2(0.72, 1), Vector2(0.6, 1)]
## In browsers it is the other way round. Measured with tools/web/cost.mjs on a laptop chip at 2560x1440:
## 27 ms with 2x edges, 18 ms without, and still 18 ms with half of the pixels.
const WEB_STEPS: Array[Vector2] = [Vector2(1.0, 2), Vector2(1.0, 1), Vector2(1.0, 0), Vector2(0.8, 0), Vector2(0.65, 0)]
## Browsers pay more for smooth edges than phone apps do, so they start here and earn the best picture.
const WEB_START: int = 1
## The lowest step worth using for more than 60 pictures a second.
const FAST_FLOOR: int = 2
const FAST_RATE: float = 90.0
## The browser is still busy preparing the game in its first seconds, which says nothing about the picture.
const FIRST_WARM_UP_SECONDS: float = 3.0
const WARM_UP_SECONDS: float = 0.6
const WINDOW_SECONDS: float = 0.8
## This share of late frames, in two windows in a row, is too much.
const LATE_SHARE: float = 0.08
## Two steps down have to make a picture at least this much faster, or going on is useless.
const GAIN: float = 0.9
const FILE: String = "user://smoothness.cfg"
## A pause this long is a tab switch or a loading hitch, not slow drawing.
const PAUSE_SECONDS: float = 0.25
## Browsers show only a few pictures a second in a window that is covered by another one.
const WEB_PAUSE_SECONDS: float = 0.12
## After this long, try a better picture again.
const REMEMBER_SECONDS: int = 24 * 3600
## A visit has to move for this long without trouble before the next one gets a better picture.
const CLEAN_SECONDS: float = 12.0

## How often one visit tries to get from half back to every picture.
const TRIES: int = 2

## What suited this device last time, so that a new ride does not have to find it again.
static var _known: Vector2i = Vector2i(-1, 1)
static var _tries: int = 0
## Steps better than this one were too slow before.
static var _best: int = 0
static var _was_clean: bool = false

var steps: Array[Vector2] = WEB_STEPS if OS.has_feature("web") else APP_STEPS
var level: int = 0
## Draw on every n-th picture of the screen.
var every: int = 1
## Pictures a second that the screen shows.
var rate: float = 60.0

var pause: float = WEB_PAUSE_SECONDS if OS.has_feature("web") else PAUSE_SECONDS

var _wait: float = WARM_UP_SECONDS
var _seconds: float = 0.0
var _frames: int = 0
var _late: int = 0
var _late_windows: int = 0
## Pictures that took exactly two beats of the screen.
var _double: int = 0
var _last: int = 0
var _rate_age: float = 0.0
## Steps that still have to be drawn once, see _prepare.
var _unseen: Array[int] = []
var _smooth_seconds: float = 0.0
## Seconds that a picture took on each step, INF where that is not known.
var _times: Array[float] = []
## Going further down does not help this device.
var _settled: bool = false
## Set by tests with ?trace&picture=2.
var _held: bool = false
## The player picked a fixed picture.
var _chosen: bool = false


func _ready() -> void:
	if _known.x < 0:
		_known = _load()
		_wait = FIRST_WARM_UP_SECONDS
		_unseen.assign(range(steps.size()))
	else:
		if _known.y > 1 and _tries < TRIES:
			# The computer may have been busy with something else before.
			_tries += 1
			_known.y = 1
		_known.x = next_start(_known.x, _best, _was_clean)
	_was_clean = false
	level = _known.x
	every = _known.y
	rate = _screen_rate()
	if OS.has_feature("web") and Trace.enabled():
		var wanted: String = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('picture') || ''", true))
		if wanted.is_valid_int():
			_held = true
			level = clampi(wanted.to_int(), 0, steps.size() - 1)
	follow_choice()


## Uses what the player picked in the settings. "Auto" finds the best picture by itself.
func follow_choice() -> void:
	match Settings.picture:
		Settings.Picture.SMOOTHER:
			_held = true
			level = steps.size() - 2
			every = 1
		Settings.Picture.SHARPER:
			_held = true
			level = 0
			every = 1
		_:
			if _chosen:
				_held = false
				level = _known.x
				every = _known.y
	_chosen = Settings.picture != Settings.Picture.AUTO
	_use()


## The step for a new ride. A ride without stutters earns a better one, unless that was too slow before.
static func next_start(last: int, best: int, clean: bool) -> int:
	return maxi(last - 1, best) if clean and last > best else last


func _process(_delta: float) -> void:
	if not _unseen.is_empty():
		_prepare()
		return
	# Real time, because slow motion and smoothing change delta.
	var now: int = Time.get_ticks_usec()
	var frame: float = (now - _last) / 1000000.0
	_last = now
	# Only the ride and the start screen count. Nothing moves fast behind the results.
	var run: SlopeRun = get_parent() as SlopeRun
	if _held or (run != null and run.state == SlopeRun.State.DONE):
		_wait = WARM_UP_SECONDS
		return
	if _wait > 0.0:
		_wait -= minf(frame, 0.1)
		if _wait <= 0.0:
			rate = _screen_rate()
			if every > 1 and rate <= FAST_RATE:
				every = 1
				_use()
		return
	# Asked again every second: a page that loads in a hidden tab cannot know its screen yet.
	_rate_age += frame
	if _rate_age > 1.0:
		_rate_age = 0.0
		rate = _screen_rate()
	var before: int = level
	if measure(frame):
		if level > before:
			_best = maxi(_best, level)
		elif level < before:
			_best = level
		_known = Vector2i(level, every)
		_use()
		_save()
		changed.emit(steps[level].x)
	if run != null and run.state == SlopeRun.State.RIDING:
		_was_clean = _smooth_seconds > CLEAN_SECONDS


## Draws every step once while the game is still loading. The first picture of a new kind takes up to
## a third of a second, which would otherwise be a freeze in the middle of a ride.
func _prepare() -> void:
	var step: int = _unseen.pop_back()
	_draw_with(steps[step])
	if _unseen.is_empty():
		_use.call_deferred()


## Returns true when the picture has to change.
func measure(frame_seconds: float) -> bool:
	if frame_seconds > pause:
		return false
	_seconds += frame_seconds
	_frames += 1
	_late += int(frame_seconds > every / rate * 1.4)
	_double += int(absf(frame_seconds * rate / every - 2.0) < 0.35)
	if _seconds < WINDOW_SECONDS:
		return false
	var too_slow: bool = _late > _frames * LATE_SHARE
	var picture_time: float = _seconds / _frames
	var is_half: bool = _double > _frames * 0.85
	_smooth_seconds = 0.0 if too_slow else _smooth_seconds + _seconds
	_seconds = 0.0
	_frames = 0
	_late = 0
	_double = 0
	_late_windows = _late_windows + 1 if too_slow else 0
	if _late_windows < 2:
		return false
	_late_windows = 0
	if is_half and rate / every > FAST_RATE:
		# Many phones have a 120 Hz screen but give games 60. That is already even, so there is nothing to gain
		# from a softer picture.
		every *= 2
		_times.clear()
		return true
	if _times.is_empty():
		_times.resize(steps.size())
		_times.fill(INF)
	_times[level] = picture_time
	var useless: bool = level >= 2 and picture_time > _times[level - 2] * GAIN
	if rate / every > FAST_RATE and (level >= FAST_FLOOR or useless):
		# Twice the time for each picture, so it can be sharp again.
		every *= 2
		level = mini(_sharpest(), 1)
		_times.clear()
		return true
	if _settled:
		return false
	if useless or level == steps.size() - 1:
		_settled = true
		var before: int = level
		level = _sharpest()
		return level != before
	level += 1
	return true


## The best step that was about as fast as the fastest one.
func _sharpest() -> int:
	var fastest: float = _times.min()
	for step: int in _times.size():
		if _times[step] * GAIN <= fastest:
			return step
	return level


func _draw_with(step: Vector2) -> void:
	get_viewport().scaling_3d_scale = step.x
	get_viewport().msaa_3d = int(step.y) as Viewport.MSAA


func _use() -> void:
	_draw_with(steps[level])
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.pacer && window.pacer.every(%d)" % every, true)
	else:
		Engine.max_fps = 0 if every == 1 else roundi(rate / every)
	Trace.write("picture %d%%, edges %dx, every %d of %d Hz" % [roundi(steps[level].x * 100.0), 1 << int(steps[level].y), every, roundi(rate)])


## On the web, tools/web/pacer.js measures the screen.
func _screen_rate() -> float:
	var found: float = DisplayServer.screen_get_refresh_rate()
	if OS.has_feature("web"):
		found = float(str(JavaScriptBridge.eval("window.pacer ? window.pacer.rate() : 60", true)))
	return clampf(found, 60.0, 165.0) if found > 0.0 else 60.0


func _load() -> Vector2i:
	var start: int = WEB_START if OS.has_feature("web") else 0
	var file: ConfigFile = ConfigFile.new()
	if file.load(FILE) != OK or absf(Time.get_unix_time_from_system() - float(file.get_value("picture", "time", 0.0))) > REMEMBER_SECONDS:
		return Vector2i(start, 1)
	return Vector2i(clampi(int(file.get_value("picture", "step", start)), 0, steps.size() - 1), clampi(int(file.get_value("picture", "every", 1)), 1, 2))


func _save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("picture", "step", level)
	file.set_value("picture", "every", every)
	file.set_value("picture", "time", Time.get_unix_time_from_system())
	file.save(FILE)
