class_name AutoQuality
extends Node
## Keeps the movement smooth. First lowers the 3D resolution until the game keeps up with the screen,
## which can show 60, 120 or 144 pictures a second. If a fast screen is still too fast, the game draws
## on every second picture instead: an even rhythm looks better than one that jumps.
## The interface stays sharp and the rules never change.

signal changed(scale: float)

const SCALES: Array[float] = [1.0, 0.85, 0.72, 0.6, 0.5]
## The lowest step worth using for more than 60 pictures a second.
const FAST_FLOOR: int = 2
const FAST_RATE: float = 90.0
## The browser is still busy preparing the game in its first seconds, which says nothing about the picture.
const FIRST_WARM_UP_SECONDS: float = 3.0
const WARM_UP_SECONDS: float = 0.6
const WINDOW_SECONDS: float = 0.8
## This share of late frames, in two windows in a row, is too much.
const LATE_SHARE: float = 0.08
const FILE: String = "user://smoothness.cfg"
## A pause this long is a tab switch or a loading hitch, not slow drawing.
const PAUSE_SECONDS: float = 0.25
## Browsers show only a few pictures a second in a window that is covered by another one.
const WEB_PAUSE_SECONDS: float = 0.12
## After this long, try a better picture again.
const REMEMBER_SECONDS: int = 24 * 3600

## How often one visit tries to get from half back to every picture.
const TRIES: int = 2

## What suited this device last time, so that a new ride does not have to find it again.
static var _known: Vector2i = Vector2i(-1, 1)
static var _tries: int = 0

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
var _last: int = 0
var _rate_age: float = 0.0


func _ready() -> void:
	if _known.x < 0:
		_known = _load()
		_wait = FIRST_WARM_UP_SECONDS
	elif _known.y > 1 and _tries < TRIES:
		# Back at the start: the computer may have been busy with something else before.
		_tries += 1
		_known = Vector2i(FAST_FLOOR, 1)
	level = _known.x
	every = _known.y
	rate = _screen_rate()
	_use()


func _process(_delta: float) -> void:
	# Real time, because slow motion and smoothing change delta.
	var now: int = Time.get_ticks_usec()
	var frame: float = (now - _last) / 1000000.0
	_last = now
	# Only the ride and the start screen count. Nothing moves fast behind the results.
	var run: SlopeRun = get_parent() as SlopeRun
	if run != null and run.state == SlopeRun.State.DONE:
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
	if measure(frame):
		_known = Vector2i(level, every)
		_use()
		_save()
		changed.emit(SCALES[level])


## Returns true when the picture has to change.
func measure(frame_seconds: float) -> bool:
	if frame_seconds > pause:
		return false
	_seconds += frame_seconds
	_frames += 1
	_late += int(frame_seconds > every / rate * 1.4)
	if _seconds < WINDOW_SECONDS:
		return false
	var too_slow: bool = _late > _frames * LATE_SHARE
	_seconds = 0.0
	_frames = 0
	_late = 0
	_late_windows = _late_windows + 1 if too_slow else 0
	if _late_windows < 2:
		return false
	_late_windows = 0
	if rate / every > FAST_RATE and level >= FAST_FLOOR:
		# Twice the time for each picture, so it can be sharper again.
		every *= 2
		level = 1
		return true
	if level == SCALES.size() - 1:
		return false
	level += 1
	return true


func _use() -> void:
	get_viewport().scaling_3d_scale = SCALES[level]
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.pacer && window.pacer.every(%d)" % every, true)
	else:
		Engine.max_fps = 0 if every == 1 else roundi(rate / every)
	Trace.write("picture %d%%, every %d of %d Hz" % [roundi(SCALES[level] * 100.0), every, roundi(rate)])


## On the web, tools/web/pacer.js measures the screen.
func _screen_rate() -> float:
	var found: float = DisplayServer.screen_get_refresh_rate()
	if OS.has_feature("web"):
		found = float(str(JavaScriptBridge.eval("window.pacer ? window.pacer.rate() : 60", true)))
	return clampf(found, 60.0, 165.0) if found > 0.0 else 60.0


func _load() -> Vector2i:
	var file: ConfigFile = ConfigFile.new()
	if file.load(FILE) != OK or absf(Time.get_unix_time_from_system() - float(file.get_value("picture", "time", 0.0))) > REMEMBER_SECONDS:
		return Vector2i(0, 1)
	return Vector2i(clampi(int(file.get_value("picture", "level", 0)), 0, SCALES.size() - 1), clampi(int(file.get_value("picture", "every", 1)), 1, 2))


func _save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("picture", "level", level)
	file.set_value("picture", "every", every)
	file.set_value("picture", "time", Time.get_unix_time_from_system())
	file.save(FILE)
