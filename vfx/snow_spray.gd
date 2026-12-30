class_name SnowSpray
extends MultiMeshInstance3D
## Fine ice powder thrown off both sides of the ride, by the sticks, by turns and by landings. A fixed pool of soft
## grains that is reused.

const COUNT: int = 640
## Grains each second from a hand that drags on the ice.
const HAND_RATE: float = 300.0
## How far from the middle the powder comes off each kind of ride.
const EDGES: Dictionary[StringName, float] = {&"sled": 0.66, &"skis": 0.40, &"board": 0.45}

@export var run: SlopeRun

var _place: PackedVector3Array = []
var _speed: PackedVector3Array = []
var _life: PackedFloat32Array = []
var _whole: PackedFloat32Array = []
var _size: PackedFloat32Array = []
var _alpha: PackedFloat32Array = []
## Downward pull, and how much of the rider's speed carries the grain back.
var _weight: PackedFloat32Array = []
var _carry: PackedFloat32Array = []
var _tint: PackedColorArray = []
var _hand_owed: float = 0.0
var _next: int = 0
var _owed: float = 0.0
var _last_distance: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	multimesh.instance_count = COUNT
	MoodLight.add((multimesh.mesh as QuadMesh).material as ShaderMaterial)
	_place.resize(COUNT)
	_speed.resize(COUNT)
	_life.resize(COUNT)
	_whole.resize(COUNT)
	_size.resize(COUNT)
	_alpha.resize(COUNT)
	_weight.resize(COUNT)
	_carry.resize(COUNT)
	_tint.resize(COUNT)
	for i: int in COUNT:
		_hide(i)
	run.rider.landed.connect(func(impact: float, seconds: float) -> void:
		if seconds > 0.25:
			for i: int in clampi(int(impact * 14.0), 40, 180):
				_throw(-1.0 if i % 2 == 0 else 1.0, 1.0))
	run.breathed.connect(_breathe)
	run.shed.connect(func(place: Vector3) -> void:
		for i: int in 22:
			_grain(place, Vector3(_rng.randf_range(-4.0, 4.0), _rng.randf_range(0.5, 3.5), _rng.randf_range(-1.0, 4.0)), _rng.randf_range(0.3, 0.7)))
	run.big_landing.connect(_hit_camera)
	run.snow_burst.connect(func(place: Vector3) -> void:
		for i: int in 150:
			_throw(-1.0 if i % 2 == 0 else 1.0, 1.25, place))


func _process(delta: float) -> void:
	var moved: float = run.view_distance - _last_distance
	_last_distance = run.view_distance
	var rider: SlopeRider = run.rider
	if rider.grounded and run.state == SlopeRun.State.RIDING and not get_tree().paused:
		var turn: float = absf(rider.side_velocity) / run.tuning.side_speed
		# The brake digs in and throws powder to both sides.
		var dig: float = rider.brake * clampf((rider.forward_speed - run.tuning.brake_speed) / 6.0, 0.0, 1.0)
		var fast: float = clampf(rider.forward_speed / 25.0, 0.0, 1.3)
		var edge: float = EDGES.get(Profile.shared().ride().kind, 0.5)
		_owed += delta * (260.0 + 420.0 * maxf(turn, dig)) * fast
		while _owed >= 1.0:
			_owed -= 1.0
			var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
			# More flies from the outer side of a turn.
			var outer: float = 1.0 + (1.2 * turn if side * rider.side_velocity < 0.0 else 0.0) + dig
			var spot: Vector3 = Vector3(run.view_x + side * edge, run.view_y + 0.08, _rng.randf_range(-0.4, 1.3))
			_grain(spot, Vector3(side * _rng.randf_range(0.5, 3.0) * outer, _rng.randf_range(0.3, 1.9) * outer, _rng.randf_range(1.5, 5.0)) * fast, _rng.randf_range(0.2, 0.55))
		for hit: Vector3 in run.stick_hits:
			for i: int in 3:
				_grain(hit, Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.6, 2.4), _rng.randf_range(0.5, 3.5)), _rng.randf_range(0.25, 0.55))
	if not run.hand_hits.is_empty() and run.state == SlopeRun.State.RIDING and not get_tree().paused:
		_hand_owed += delta * HAND_RATE
		var hand: Vector3 = run.hand_hits[0]
		var side: float = signf(hand.x - run.view_x)
		while _hand_owed >= 1.0:
			_hand_owed -= 1.0
			# A fan, up and out to the side of the hand.
			_grain(hand, Vector3(side * _rng.randf_range(0.5, 6.0), _rng.randf_range(1.0, 4.8), _rng.randf_range(1.0, 6.0)), _rng.randf_range(0.3, 0.65))
	if rider.jet_left > 0.0:
		# Puffs of steam under the jetpack.
		_owed += delta * 90.0
		while _owed >= 1.0:
			_owed -= 1.0
			_throw(signf(_rng.randf() - 0.5), 0.35, Vector3(run.view_x, run.view_y + 0.2, 0.9))
	for i: int in COUNT:
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		if _life[i] <= 0.0:
			_hide(i)
			continue
		_speed[i].y -= _weight[i] * delta
		_place[i] += _speed[i] * delta
		# The powder keeps some of the rider's speed, so it falls behind gently.
		_place[i].z += moved * _carry[i]
		var part: float = _life[i] / _whole[i]
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _size[i] * (1.8 - 0.8 * part)), _place[i]))
		multimesh.set_instance_color(i, Color(_tint[i], _alpha[i] * part))


## A burst to one side, for landings, crashes and the jetpack.
func _throw(side: float, power: float, place: Vector3 = Vector3(run.view_x, run.view_y, 0.0)) -> void:
	var spot: Vector3 = place + Vector3(side * 0.7, 0.1, _rng.randf_range(-0.6, 1.2))
	_grain(spot, Vector3(side * _rng.randf_range(1.0, 6.0), _rng.randf_range(1.0, 5.0), _rng.randf_range(-2.0, 2.0)) * power, _rng.randf_range(0.4, 0.85))


## Two soft puffs from the mouth. They rise and stream back past both sides of the head, where the camera sees them.
func _breathe(mouth: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		var i: int = _next
		_grain(mouth + Vector3(side * 0.18, 0.0, 0.0), Vector3(side * _rng.randf_range(0.8, 1.4), _rng.randf_range(0.5, 1.0), _rng.randf_range(2.0, 3.0)), _rng.randf_range(0.7, 0.9))
		_size[i] = _rng.randf_range(0.34, 0.44)
		_alpha[i] = 0.85
		_weight[i] = -0.4
		_carry[i] = 0.03
		_tint[i] = Color(0.88, 0.92, 0.98)


## Powder flies up into the camera.
func _hit_camera() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var spot: Vector3 = Vector3(run.view_x, run.view_y + 0.2, 0.0)
	var toward: Vector3 = (camera.global_position - spot).normalized()
	for n: int in 70:
		var i: int = _next
		_grain(spot, toward * _rng.randf_range(8.0, 15.0) + Vector3(_rng.randf_range(-2.5, 2.5), _rng.randf_range(0.0, 3.0), _rng.randf_range(-2.0, 2.0)), _rng.randf_range(0.25, 0.5))
		_carry[i] = 0.0


## Most grains are small bright sparks of ice, some are large faint mist.
func _grain(place: Vector3, speed: Vector3, seconds: float) -> void:
	var i: int = _next
	_next = (_next + 1) % COUNT
	var mist: bool = _rng.randf() < 0.35
	_place[i] = place
	_speed[i] = speed
	_life[i] = seconds
	_whole[i] = seconds
	_size[i] = _rng.randf_range(0.6, 1.2) if mist else _rng.randf_range(0.11, 0.25)
	_alpha[i] = 0.5 if mist else 1.0
	_weight[i] = 7.0
	_carry[i] = 0.3
	_tint[i] = Color.WHITE


func _hide(i: int) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
