class_name SoundBox
extends Node
## Plays every sound. It lives outside the scene, so the music goes on when a new ride starts.
## Web exports cannot make sound in code, so everything is a file and only volume and pitch change.

const EFFECTS: Array[String] = ["coin", "click", "hop", "land", "flip", "close", "jump", "power", "rush", "goal", "gift", "best", "buy", "shield", "crash", "chute"]
const LOOPS: Array[String] = ["wind", "ice", "rumble", "jet", "plane", "burner"]
const LAYERS: Array[String] = ["music_base", "music_drums", "music_lead"]
const VOICES: int = 10
const SILENT: float = 0.004
## Steps of the scale that a row of coins climbs.
const COIN_STEPS: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
const COIN_ROW_SECONDS: float = 0.7
const COIN_GAP_SECONDS: float = 0.045
## Volume and pitch follow the ride this often. Each change costs time in a browser.
const BEAT_SECONDS: float = 0.066

static var _shared: SoundBox

## Wanted volume of each loop and music layer, 0 to 1.
var wanted: Dictionary[String, float] = {}
var pitch: Dictionary[String, float] = {}

var _streams: Dictionary[String, AudioStream] = {}
var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _steady: Dictionary[String, AudioStreamPlayer] = {}
var _now: Dictionary[String, float] = {}
var _coin_step: int = 0
var _coin_age: float = 10.0
var _away: bool = false
var _owed: float = 0.0


static func of(node: Node) -> SoundBox:
	if not is_instance_valid(_shared):
		_shared = SoundBox.new()
		_shared.name = "SoundBox"
		node.get_tree().root.add_child.call_deferred(_shared)
	return _shared


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for title: String in EFFECTS + LOOPS + LAYERS:
		_streams[title] = load("res://audio/%s.wav" % title) as AudioStream
	for title: String in LOOPS + LAYERS:
		var wave: AudioStreamWAV = _streams[title] as AudioStreamWAV
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_begin = 0
		wave.loop_end = roundi(wave.get_length() * wave.mix_rate)
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = wave
		player.volume_linear = 0.0
		add_child(player)
		_steady[title] = player
		wanted[title] = 0.0
		pitch[title] = 1.0
		_now[title] = 0.0
	# Browsers get every sound unpacked, which takes a moment. Now, while loading, and not in the first ride.
	if OS.has_feature("web"):
		for title: String in _streams:
			AudioServer.register_stream_as_sample(_streams[title])
	for i: int in VOICES:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			_away = true
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			_away = false


func play(title: String, speed: float = 1.0, volume: float = 1.0) -> void:
	if not Settings.sound or _away or not is_inside_tree():
		return
	var voice: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[title]
	voice.pitch_scale = speed
	voice.volume_linear = volume
	voice.play()


## Coins in a row climb a scale.
func coin() -> void:
	if _coin_age < COIN_GAP_SECONDS:
		return
	_coin_step = mini(_coin_step + 1, COIN_STEPS.size() - 1) if _coin_age < COIN_ROW_SECONDS else 0
	_coin_age = 0.0
	play("coin", pow(2.0, COIN_STEPS[_coin_step] / 12.0) * 0.75, 0.55)


func _process(delta: float) -> void:
	_coin_age += delta
	_owed += delta
	if _owed < BEAT_SECONDS:
		return
	delta = _owed
	_owed = 0.0
	for title: String in _steady:
		var is_music: bool = title in LAYERS
		var allowed: bool = (Settings.music if is_music else Settings.sound) and not _away
		var goal: float = wanted[title] if allowed else 0.0
		_now[title] = move_toward(_now[title], goal, delta * (0.9 if is_music else 3.0))
		var player: AudioStreamPlayer = _steady[title]
		# The layers have to stay together, so they start as one and only their volume changes.
		if not is_music:
			if _now[title] <= SILENT and goal <= SILENT:
				if player.playing:
					player.stop()
				continue
			if not player.playing:
				player.play()
		if absf(player.volume_linear - _now[title]) > 0.015 or (_now[title] == 0.0 and player.volume_linear > 0.0):
			player.volume_linear = _now[title]
		if absf(player.pitch_scale - pitch[title]) > 0.02:
			player.pitch_scale = pitch[title]
	_keep_music_together()


func _keep_music_together() -> void:
	var on: bool = LAYERS.any(func(title: String) -> bool: return _now[title] > SILENT)
	if on == _steady[LAYERS[0]].playing:
		return
	for title: String in LAYERS:
		if on:
			_steady[title].play()
		else:
			_steady[title].stop()
