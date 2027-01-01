class_name SnowSpray
extends MultiMeshInstance3D
## Fine ice powder thrown off both sides of the ride, by the sticks, by turns and by landings. A fixed pool of soft
## grains that is reused. Each grain is written once, and the shader lets it fly.

const COUNT: int = 640
## Grains each second from a hand that drags on the ice.
const HAND_RATE: float = 300.0
## How far from the middle the powder comes off each kind of ride.
const EDGES: Dictionary[StringName, float] = {&"sled": 0.66, &"skis": 0.40, &"board": 0.45}

@export var run: SlopeRun

var _material: ShaderMaterial
var _hand_owed: float = 0.0
var _next: int = 0
var _owed: float = 0.0
## Seconds and metres until the last picture.
var _clock: float = 0.0
var _travelled: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	multimesh.instance_count = COUNT
	multimesh.custom_aabb = custom_aabb
	_material = (multimesh.mesh as QuadMesh).material as ShaderMaterial
	MoodLight.add(_material)
	for i: int in COUNT:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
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
	var plane: PlaneRide = rider.plane
	if (plane.phase == PlaneRide.Phase.ROLL or plane.phase == PlaneRide.Phase.BOARD) and run.view_y - run.terrain.height(run.view_x, run.view_distance) < 0.4:
		# The skis of the plane plough, and the propeller blows loose snow back.
		_owed += delta * (480.0 if plane.phase == PlaneRide.Phase.ROLL else 200.0)
		while _owed >= 1.0:
			_owed -= 1.0
			var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
			var x: float = run.view_x + side * _rng.randf_range(1.1, 1.5)
			var z: float = _rng.randf_range(-1.6, 1.0)
			_grain(Vector3(x, run.terrain.height(x, run.view_distance - z) + 0.08, z), Vector3(side * _rng.randf_range(0.8, 4.5), _rng.randf_range(0.6, 3.4), _rng.randf_range(4.0, 12.0)), _rng.randf_range(0.25, 0.65))
	if rider.jet_left > 0.0:
		# Puffs of steam under the jetpack.
		_owed += delta * 90.0
		while _owed >= 1.0:
			_owed -= 1.0
			_throw(signf(_rng.randf() - 0.5), 0.35, Vector3(run.view_x, run.view_y + 0.2, 0.9))
	_clock += delta
	_travelled = run.view_distance
	_material.set_shader_parameter("clock", _clock)
	_material.set_shader_parameter("travelled", _travelled)


## A burst to one side, for landings, crashes and the jetpack.
func _throw(side: float, power: float, place: Vector3 = Vector3(run.view_x, run.view_y, 0.0)) -> void:
	var spot: Vector3 = place + Vector3(side * 0.7, 0.1, _rng.randf_range(-0.6, 1.2))
	_grain(spot, Vector3(side * _rng.randf_range(1.0, 6.0), _rng.randf_range(1.0, 5.0), _rng.randf_range(-2.0, 2.0)) * power, _rng.randf_range(0.4, 0.85))


## Two soft puffs from the mouth. They rise and stream back past both sides of the head, where the camera sees them.
func _breathe(mouth: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		var speed: Vector3 = Vector3(side * _rng.randf_range(0.8, 1.4), _rng.randf_range(0.5, 1.0), _rng.randf_range(2.0, 3.0))
		_put(mouth + Vector3(side * 0.18, 0.0, 0.0), speed, _rng.randf_range(0.7, 0.9), _rng.randf_range(0.34, 0.44), -0.4, 0.03, Color(0.88, 0.92, 0.98, 0.85))


## Powder flies up into the camera.
func _hit_camera() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var spot: Vector3 = Vector3(run.view_x, run.view_y + 0.2, 0.0)
	var toward: Vector3 = (camera.global_position - spot).normalized()
	for n: int in 70:
		_grain(spot, toward * _rng.randf_range(8.0, 15.0) + Vector3(_rng.randf_range(-2.5, 2.5), _rng.randf_range(0.0, 3.0), _rng.randf_range(-2.0, 2.0)), _rng.randf_range(0.25, 0.5), 0.0)


## Most grains are small bright sparks of ice, some are large faint mist.
func _grain(place: Vector3, speed: Vector3, seconds: float, carry: float = 0.3) -> void:
	if _rng.randf() < 0.35:
		_put(place, speed, seconds, _rng.randf_range(0.6, 1.2), 7.0, carry, Color(1.0, 1.0, 1.0, 0.5))
	else:
		_put(place, speed, seconds, _rng.randf_range(0.11, 0.25), 7.0, carry, Color.WHITE)


## "weight" pulls it down, and "carry" is how much of the rider's speed carries it back.
func _put(place: Vector3, speed: Vector3, seconds: float, size: float, weight: float, carry: float, colour: Color) -> void:
	multimesh.set_instance_transform(_next, Transform3D(speed, Vector3(_clock, seconds, size), Vector3(weight, carry, _travelled), place))
	multimesh.set_instance_color(_next, colour)
	_next = (_next + 1) % COUNT
