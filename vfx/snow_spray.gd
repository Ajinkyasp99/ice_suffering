class_name SnowSpray
extends MultiMeshInstance3D
## Clumps of snow thrown up by turns and landings. A fixed pool that is reused.

const COUNT: int = 110

@export var run: SlopeRun

var _place: PackedVector3Array = []
var _speed: PackedVector3Array = []
var _life: PackedFloat32Array = []
var _size: PackedFloat32Array = []
var _next: int = 0
var _owed: float = 0.0
var _last_distance: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	multimesh.instance_count = COUNT
	MoodLight.add((multimesh.mesh as SphereMesh).material as ShaderMaterial)
	_place.resize(COUNT)
	_speed.resize(COUNT)
	_life.resize(COUNT)
	_size.resize(COUNT)
	for i: int in COUNT:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	run.rider.landed.connect(func(impact: float, seconds: float) -> void:
		if seconds > 0.25:
			_burst(clampi(int(impact * 2.6), 10, 46), 1.0))
	run.snow_burst.connect(func(place: Vector3) -> void:
		for i: int in 34:
			_throw(-1.0 if i % 2 == 0 else 1.0, 1.25, place))


func _process(delta: float) -> void:
	var moved: float = run.view_distance - _last_distance
	_last_distance = run.view_distance
	var rider: SlopeRider = run.rider
	if rider.grounded and run.state == SlopeRun.State.RIDING:
		var turn: float = absf(rider.side_velocity) / run.tuning.side_speed
		_owed += delta * (10.0 + 95.0 * turn) * clampf(rider.forward_speed / 40.0, 0.0, 1.0) * (1.0 - 0.45 * rider.on_ice)
		while _owed >= 1.0:
			_owed -= 1.0
			_throw(signf(rider.side_velocity) * -1.0 if turn > 0.25 else signf(_rng.randf() - 0.5), 0.45 + 0.75 * turn)
	if rider.jet_left > 0.0:
		# Puffs of steam under the jetpack.
		_owed += delta * 30.0
		while _owed >= 1.0:
			_owed -= 1.0
			_throw(signf(_rng.randf() - 0.5), 0.35, Vector3(run.view_x, run.view_y + 0.2, 0.9))
	for i: int in COUNT:
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		_speed[i].y -= 15.0 * delta
		_place[i] += _speed[i] * delta
		# The clumps keep some of the rider's speed, so they fall behind gently.
		_place[i].z += moved * 0.42
		var size: float = _size[i] * clampf(_life[i] * 3.0, 0.0, 1.0)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), _place[i]))


func _burst(count: int, power: float) -> void:
	for i: int in count:
		_throw(-1.0 if i % 2 == 0 else 1.0, power)


func _throw(side: float, power: float, place: Vector3 = Vector3(run.view_x, run.view_y, 0.0)) -> void:
	var i: int = _next
	_next = (_next + 1) % COUNT
	_place[i] = place + Vector3(side * 0.7, 0.1, _rng.randf_range(-0.6, 1.2))
	_speed[i] = Vector3(side * _rng.randf_range(2.0, 7.5), _rng.randf_range(2.5, 7.5), _rng.randf_range(-2.0, 2.0)) * power
	_life[i] = _rng.randf_range(0.45, 0.95)
	_size[i] = _rng.randf_range(0.10, 0.34) * (0.7 + 0.5 * power)
