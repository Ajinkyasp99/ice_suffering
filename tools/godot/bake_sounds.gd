extends SceneTree
## Makes every sound and the three music layers in audio/. All of it is computed here, so nothing is borrowed.
## Usage: godot --headless --path . --script res://tools/godot/bake_sounds.gd -- [effects|burner|music_base|music_drums|music_lead]

const RATE: int = 22050
const BPM: float = 116.0
const BARS: int = 16
## Chords as steps of the D major scale, one for each bar: D A Bm G, then Bm G D A.
const CHORDS: Array[Array] = [[0, 4, 7], [-5, -1, 2], [-3, 0, 4], [-7, -3, 0], [0, 4, 7], [-5, -1, 2], [-3, 0, 4], [-7, -3, 0], [-3, 0, 4], [-7, -3, 0], [0, 4, 7], [-5, -1, 2], [-3, 0, 4], [-7, -3, 0], [-5, -1, 2], [-5, 0, 2]]
const D4: float = 293.66

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	_rng.seed = 4
	var args: PackedStringArray = OS.get_cmdline_user_args()
	match args[0] if args.size() > 0 else "effects":
		"effects": _effects()
		"burner": _burner()
		"music_base": _music_base()
		"music_drums": _music_drums()
		"music_lead": _music_lead()
	quit()


func _effects() -> void:
	_save("coin", _mix(0.30, [_tone(1318.5, 0.28, 0.5, 18.0), _tone(2637.0, 0.22, 0.22, 24.0), _tone(3955.0, 0.12, 0.08, 40.0)]), 0.5)
	_save("click", _mix(0.07, [_tone(880.0, 0.06, 0.6, 70.0), _hiss(0.02, 0.2, 200.0, 0.6)]), 0.45)
	_save("hop", _mix(0.22, [_sweep(260.0, 620.0, 0.20, 0.6, 9.0), _hiss(0.12, 0.25, 30.0, 0.25)]), 0.5)
	_save("land", _mix(0.36, [_sweep(150.0, 52.0, 0.28, 0.9, 13.0), _hiss(0.34, 0.7, 14.0, 0.16)]), 0.7)
	_save("flip", _swish(0.42, 0.08, 0.34), 0.5)
	_save("close", _swish(0.30, 0.20, 0.62), 0.7)
	_save("jump", _mix(0.55, [_sweep(220.0, 880.0, 0.45, 0.4, 5.0), _hiss(0.5, 0.5, 6.0, 0.3)]), 0.55)
	_save("power", _run_of([0, 4, 7, 12], 0.07, 0.45), 0.55)
	_save("rush", _run_of([0, 4, 7, 12, 16, 19, 24], 0.055, 0.85), 0.7)
	_save("goal", _run_of([7, 7, 12, 16], 0.10, 0.7), 0.6)
	_save("gift", _run_of([0, 7, 4, 12, 7, 16, 24], 0.08, 0.9), 0.6)
	_save("best", _run_of([0, 4, 7, 12, 7, 12, 16, 19, 24], 0.095, 1.2), 0.65)
	_save("buy", _run_of([12, 19, 24], 0.06, 0.4), 0.55)
	var shatter: Array = [_hiss(0.5, 0.6, 9.0, 0.85)]
	for i: int in 9:
		shatter.append(_later(_tone(_rng.randf_range(1800.0, 5200.0), 0.25, 0.16, 20.0), _rng.randf() * 0.18))
	_save("shield", _mix(0.6, shatter), 0.7)
	_save("crash", _mix(0.9, [_sweep(190.0, 38.0, 0.5, 1.0, 8.0), _hiss(0.85, 0.9, 6.0, 0.22), _later(_hiss(0.3, 0.4, 12.0, 0.5), 0.12)]), 0.85)
	_save("wind", _loop_noise(3.0, 0.045, 0.35, 3), 0.5)
	_save("ice", _loop_noise(1.5, 0.75, 0.25, 9), 0.4)
	_save("rumble", _loop_noise(3.0, 0.012, 0.45, 7), 0.8)
	_save("jet", _loop_noise(1.5, 0.12, 0.2, 21), 0.55)
	_save("plane", _engine(2.0), 0.6)
	_burner()
	_save("chute", _mix(0.95, [_hiss(0.09, 1.0, 45.0, 0.55), _sweep(170.0, 60.0, 0.22, 0.8, 14.0), _later(_flutter(0.8), 0.06)]), 0.8)


## The burner of the hot air balloon: a deep roar with the hiss of gas over it.
func _burner() -> void:
	var out: PackedFloat32Array = _loop_noise(2.0, 0.13, 0.12, 9)
	var gas: PackedFloat32Array = _loop_noise(2.0, 0.75, 0.10, 14)
	for i: int in out.size():
		out[i] = out[i] * 1.0 + gas[i] * 0.10
	_save("burner", out, 0.75)


## Soft chords, a round bass and slow bells. Plays all the time.
func _music_base() -> void:
	var out: PackedFloat32Array = _empty(_bar() * BARS)
	for bar: int in BARS:
		for note: int in CHORDS[bar]:
			for off: float in [0.997, 1.003]:
				_add_note(out, bar * _bar(), _note(note) * off, _bar() * 1.12, 0.085, 0.25, 0.35, 0.25)
		for beat: float in [0.0, 1.5, 2.5]:
			_add_note(out, bar * _bar() + beat * _beat(), _note(CHORDS[bar][0]) * 0.25, _beat() * 1.1, 0.30, 0.01, 0.25, 0.20)
		for step: int in 4:
			var bell: int = CHORDS[bar][[0, 2, 1, 2][step]] + (24 if step == 1 else 12)
			_add_pluck(out, bar * _bar() + step * _beat(), _note(bell), 0.10, 3.2)
	_save("music_base", out, 0.62)


## Kick, clap and hats, with a small fill every fourth bar.
func _music_drums() -> void:
	var out: PackedFloat32Array = _empty(_bar() * BARS)
	var kick: PackedFloat32Array = _sweep(150.0, 44.0, 0.26, 1.0, 12.0)
	var clap: PackedFloat32Array = _hiss(0.20, 0.55, 22.0, 0.55)
	var hat: PackedFloat32Array = _hiss(0.05, 0.22, 90.0, 0.95)
	for bar: int in BARS:
		for beat: float in [0.0, 1.0, 2.0, 2.5, 3.0]:
			_add(out, kick, bar * _bar() + beat * _beat(), 0.9 if beat != 2.5 else 0.5)
		for beat: float in [1.0, 3.0]:
			_add(out, clap, bar * _bar() + beat * _beat(), 0.7)
		for half: int in 8:
			_add(out, hat, bar * _bar() + (half + 0.5 * float(half % 2 == 1) * 0.08) * _beat() * 0.5, 1.0 if half % 2 == 1 else 0.5)
		if bar % 4 == 3:
			for i: int in 4:
				_add(out, clap, bar * _bar() + (3.0 + i * 0.25) * _beat(), 0.25 + 0.13 * i)
	_save("music_drums", out, 0.60)


## A quick, bright line for high speed and Rush.
func _music_lead() -> void:
	var out: PackedFloat32Array = _empty(_bar() * BARS)
	const STEPS: Array[int] = [0, 1, 2, 1, 3, 2, 1, 2]
	const TUNE: Array[int] = [12, -1, 16, 14, -1, 12, 11, 12, 14, -1, 11, -1, 7, -1, 9, 11, 12, -1, 16, 19, -1, 16, 14, 12, 14, -1, 12, -1, 11, 9, 7, -1]
	for bar: int in BARS:
		var chord: Array = CHORDS[bar]
		for step: int in 16:
			var pick: int = STEPS[step % 8]
			var note: int = chord[pick % 3] + 12 + (12 if pick == 3 else 0)
			_add_pluck(out, bar * _bar() + step * _beat() * 0.25, _note(note), 0.075, 11.0)
		if bar % 8 >= 4:
			for step: int in 8:
				var tune: int = TUNE[(bar % 4) * 8 + step]
				if tune >= 0:
					_add_note(out, bar * _bar() + step * _beat() * 0.5, _note(tune), _beat() * 0.55, 0.12, 0.01, 0.12, 0.45)
	_save("music_lead", out, 0.50)


func _beat() -> float:
	return 60.0 / BPM


func _bar() -> float:
	return _beat() * 4.0


func _note(steps: int) -> float:
	return D4 * pow(2.0, steps / 12.0)


func _empty(seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	out.resize(roundi(seconds * RATE))
	return out


## A bell: a sine that rings out.
func _tone(pitch: float, seconds: float, volume: float, decay: float) -> PackedFloat32Array:
	return _sweep(pitch, pitch, seconds, volume, decay)


func _sweep(from: float, to: float, seconds: float, volume: float, decay: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _empty(seconds)
	var turn: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		var part: float = float(i) / out.size()
		turn += from * pow(to / from, part) / RATE
		out[i] = sin(turn * TAU) * volume * exp(-decay * t) * minf(1.0, t * 400.0) * minf(1.0, (1.0 - part) * 12.0)
	return out


## Noise that fades. "bright" is 0 for a dull thud to 1 for a sharp hiss.
func _hiss(seconds: float, volume: float, decay: float, bright: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _empty(seconds)
	var low: float = 0.0
	for i: int in out.size():
		var white: float = _rng.randf_range(-1.0, 1.0)
		low += (white - low) * bright
		var sound: float = low if bright < 0.7 else white - low * 0.7
		out[i] = sound * volume * exp(-decay * i / RATE) * minf(1.0, i / 60.0) * minf(1.0, (out.size() - i) / 200.0) * (1.0 / sqrt(maxf(bright, 0.08)) if bright < 0.7 else 1.0)
	return out


## Air rushing past: noise that swells and gets brighter, then fades.
func _swish(seconds: float, dull: float, bright: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _empty(seconds)
	var low: float = 0.0
	var lower: float = 0.0
	for i: int in out.size():
		var part: float = float(i) / out.size()
		var swell: float = pow(sin(part * PI), 2.0)
		low += (_rng.randf_range(-1.0, 1.0) - low) * lerpf(dull, bright, swell)
		lower += (low - lower) * 0.05
		out[i] = (low - lower) * swell
	return out


## Steady noise that repeats without a seam, slowly getting louder and softer.
func _loop_noise(seconds: float, bright: float, sway: float, swells: int) -> PackedFloat32Array:
	var size: int = roundi(seconds * RATE)
	var fade: int = RATE / 4
	var raw: PackedFloat32Array = []
	raw.resize(size + fade)
	var low: float = 0.0
	var low2: float = 0.0
	for i: int in raw.size():
		low += (_rng.randf_range(-1.0, 1.0) - low) * bright
		low2 += (low - low2) * minf(1.0, bright * 2.0)
		raw[i] = low2
	var out: PackedFloat32Array = []
	out.resize(size)
	for i: int in size:
		var part: float = clampf(float(i) / fade, 0.0, 1.0)
		var joined: float = raw[i] * sqrt(part) + raw[size + i] * sqrt(1.0 - part) if i < fade else raw[i]
		out[i] = joined * (1.0 - sway * 0.5 * (1.0 + sin(TAU * swells * i / size)))
	return out


## The engine of the aeroplane at full power: two rough notes, cut by the blades of the propeller. Whole waves fit into
## it, so its end joins its start.
func _engine(seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	out.resize(roundi(seconds * RATE))
	for i: int in out.size():
		var t: float = float(i) / RATE
		var value: float = 0.0
		for n: int in range(1, 15):
			# The upper part of a rough note is softer, but not gone, or a phone would play nothing.
			var share: float = 1.0 / (n * (1.0 + n * n * 0.012))
			value += share * (sin(TAU * 74.0 * n * t) + 0.8 * sin(TAU * 111.5 * n * t + 1.0))
		out[i] = value * (0.62 + 0.38 * sin(TAU * 27.0 * t)) * (1.0 + 0.08 * sin(TAU * 1.5 * t))
	return out


## Cloth that beats in the wind, and gets quiet.
func _flutter(seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _hiss(seconds, 0.9, 4.0, 0.2)
	for i: int in out.size():
		var t: float = float(i) / RATE
		out[i] *= 0.35 + 0.65 * absf(sin(PI * (26.0 * t - 9.0 * t * t)))
	return out


## Bright notes one after another.
func _run_of(steps: Array, gap: float, seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _empty(seconds + 0.1)
	for i: int in steps.size():
		_add_pluck(out, i * gap, _note(steps[i] + 12), 0.4, 6.0, false)
	for i: int in 800:
		out[out.size() - 1 - i] *= i / 800.0
	return out


## A plucked string: some overtones that fade faster than the note.
func _add_pluck(out: PackedFloat32Array, at: float, pitch: float, volume: float, decay: float, wrap: bool = true) -> void:
	var from: int = roundi(at * RATE)
	var size: int = roundi(minf(5.0 / decay, 2.0) * RATE)
	for i: int in size:
		var spot: int = from + i
		if spot >= out.size():
			if not wrap:
				return
			spot -= out.size()
		var t: float = float(i) / RATE
		var body: float = sin(TAU * pitch * t) + 0.45 * sin(TAU * pitch * 2.0 * t) * exp(-decay * t) + 0.2 * sin(TAU * pitch * 3.0 * t) * exp(-2.0 * decay * t)
		out[spot] += body * volume * exp(-decay * t) * minf(1.0, t * 300.0) * minf(1.0, (size - i) / 200.0)


## A held note. "edge" adds overtones, from a round 0 to a reedy 1.
func _add_note(out: PackedFloat32Array, at: float, pitch: float, seconds: float, volume: float, attack: float, release: float, edge: float) -> void:
	var from: int = roundi(at * RATE)
	var size: int = roundi(seconds * RATE)
	for i: int in size:
		var t: float = float(i) / RATE
		var shape: float = minf(1.0, t / attack) * minf(1.0, (seconds - t) / release)
		var body: float = sin(TAU * pitch * t) + edge * (0.5 * sin(TAU * pitch * 2.0 * t) + 0.33 * sin(TAU * pitch * 3.0 * t) + 0.2 * sin(TAU * pitch * 4.0 * t))
		out[(from + i) % out.size()] += body * volume * shape


func _add(out: PackedFloat32Array, sound: PackedFloat32Array, at: float, volume: float) -> void:
	var from: int = roundi(at * RATE)
	for i: int in sound.size():
		out[(from + i) % out.size()] += sound[i] * volume


func _later(sound: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _empty(seconds)
	out.append_array(sound)
	return out


func _mix(seconds: float, parts: Array) -> PackedFloat32Array:
	var out: PackedFloat32Array = _empty(seconds)
	for part: PackedFloat32Array in parts:
		for i: int in mini(part.size(), out.size()):
			out[i] += part[i]
	return out


## Brings the loudest moment to the given level and writes the file.
func _save(title: String, sound: PackedFloat32Array, level: float) -> void:
	var most: float = 0.0001
	for value: float in sound:
		most = maxf(most, absf(value))
	var data: PackedByteArray = []
	data.resize(sound.size() * 2)
	for i: int in sound.size():
		data.encode_s16(i * 2, roundi(clampf(sound[i] / most * level, -1.0, 1.0) * 32000.0))
	var wave: AudioStreamWAV = AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = data
	var error: int = wave.save_to_wav("res://audio/%s.wav" % title)
	print("%s %.2f s%s" % [title, float(sound.size()) / RATE, "" if error == OK else " FAILED"])
