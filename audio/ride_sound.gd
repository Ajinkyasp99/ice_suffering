class_name RideSound
extends Node
## Turns what happens on the slope into sound: wind and music that grow with the speed, and one sound for each event.

@export var run: SlopeRun

var _box: SoundBox
var _plane: PlaneView
var _balloon: BalloonView


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = SoundBox.of(self)
	_plane = run.get_node(^"Plane") as PlaneView
	_balloon = run.get_node(^"Balloon") as BalloonView
	var rider: SlopeRider = run.rider
	run.coins.collected.connect(func(_slot: int) -> void: _box.coin())
	run.stick_planted.connect(func() -> void: _box.play("land", randf_range(1.9, 2.3), 0.16))
	run.hopped.connect(func() -> void: _box.play("hop", randf_range(0.95, 1.05), 0.7))
	run.flips.started.connect(func(way: int) -> void: _box.play("flip", 1.0 if way > 0 else 1.15, 0.8))
	run.flips.scored.connect(func(_way: int, chain: int) -> void: _box.play("goal", 1.0 + 0.12 * (chain - 1), 0.45))
	rider.landed.connect(func(impact: float, seconds: float) -> void:
		if seconds > 0.25:
			_box.play("land", randf_range(0.9, 1.1), clampf(impact / 14.0, 0.2, 1.0))
			if impact > 9.0:
				Settings.vibrate(25))
	rider.crashed.connect(func() -> void:
		_box.play("crash")
		Settings.vibrate(120))
	rider.jet_started.connect(func() -> void: _box.play("power", 0.8))
	rider.plane.changed.connect(_on_plane_changed)
	rider.balloon.changed.connect(_on_balloon_changed)
	rider.plane.rolled.connect(func(_way: float) -> void:
		_box.play("flip", 0.6, 0.9)
		Settings.vibrate(18))
	run.boosted.connect(func() -> void: _box.play("jump", 1.2, 0.8))
	run.ramp_jumped.connect(func() -> void: _box.play("jump", 0.9, 0.9))
	run.close_call.connect(func(_count: int) -> void:
		_box.play("close", randf_range(0.95, 1.15))
		Settings.vibrate(18))
	run.rush.started.connect(func() -> void: _box.play("rush"))
	run.powers.taken.connect(func(_kind: StringName) -> void: _box.play("power"))
	run.powers.shield_broken.connect(func() -> void:
		_box.play("shield")
		Settings.vibrate(60))
	run.wonder.started.connect(func() -> void: _box.play("best", 0.75, 0.6))
	run.avalanche.escaped.connect(func() -> void: _box.play("goal"))
	run.best_beaten.connect(func() -> void: _box.play("best"))


func _on_plane_changed(phase: PlaneRide.Phase) -> void:
	match phase:
		PlaneRide.Phase.BOARD:
			_box.play("hop", 0.85, 0.7)
			_box.play("power", 0.8)
		PlaneRide.Phase.JUMP:
			_box.play("flip", 0.8, 0.9)
		PlaneRide.Phase.CHUTE:
			_box.play("chute")
			Settings.vibrate(40)


func _on_balloon_changed(phase: BalloonRide.Phase) -> void:
	match phase:
		BalloonRide.Phase.CALL:
			_box.play("power", 0.9)
			_box.play("flip", 0.7, 0.8)
		BalloonRide.Phase.CLIMB:
			_box.play("hop", 0.8, 0.8)
			Settings.vibrate(18)
		BalloonRide.Phase.JUMP:
			_box.play("flip", 0.8, 0.9)


func _process(_delta: float) -> void:
	var rider: SlopeRider = run.rider
	var riding: bool = run.state == SlopeRun.State.RIDING and not get_tree().paused
	var flying: bool = rider.jet_left > 0.0
	# A balloon goes with the wind, so in the basket it is quieter.
	_box.wanted["wind"] = (0.10 + 0.75 * run.pace * (0.4 if rider.balloon.in_basket() else 1.0)) * float(riding)
	_box.wanted["burner"] = 0.8 * _balloon.burn * _balloon.near * float(riding)
	_box.pitch["wind"] = 0.8 + 0.6 * run.pace
	_box.wanted["ice"] = 0.55 * rider.on_ice * (0.35 + 0.65 * absf(rider.side_velocity) / run.tuning.side_speed) * float(riding and rider.grounded)
	_box.wanted["jet"] = 0.6 * float(riding and flying)
	_box.wanted["plane"] = 0.6 * _plane.near * smoothstep(0.05, 0.4, _plane.model.power) * float(riding)
	_box.pitch["plane"] = lerpf(0.4, 1.0, _plane.model.power)
	_box.wanted["rumble"] = lerpf(1.0, 0.45, clampf(run.avalanche.gap / Avalanche.START_GAP, 0.0, 1.0)) * float((riding or rider.has_crashed) and run.avalanche.is_on())
	_box.wanted["music_base"] = 0.55 if riding else 0.45
	_box.wanted["music_drums"] = 0.6 * smoothstep(0.15, 0.4, run.pace) * float(riding)
	_box.wanted["music_lead"] = float(riding) * maxf(0.7 * float(run.rush.is_on() or rider.is_flying() or run.avalanche.is_on()), 0.4 * smoothstep(0.62, 0.85, run.pace))
