class_name Spectator
extends RigSkin
## Somebody who watches the ride. Waits calmly, turns to the rider, and cheers when the rider is near.

const TALL: Array[float] = [1.0, 1.05, 0.97, 1.02]
const PROPS: Dictionary[StringName, String] = {&"scout": "binoculars", &"film": "phone", &"mug": "mug", &"bell": "bell"}

## wave, both, cheer, clap, bell, film, scout or mug.
var act: StringName
var size: float
## Metres along the slope from the middle of the scene.
var home: float = 0.0
## The direction this person faces while waiting.
var base: float = 0.0

var _number: float
var _child: bool
var _joy: float = 0.0
var _yaw: float = 0.0
var _arms: Array[Limb] = []
var _legs: Array[Limb] = []
var _hands: Array[Vector3] = [Vector3(-0.30, 0.88, -0.05), Vector3(0.30, 0.88, -0.05)]
var _fingers: Array[Vector3] = [_arm(-1.0), _arm(1.0)]
var _palms: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT]
## Where hands, fingers and palms go in this picture.
var _to_hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _to_fingers: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _to_palms: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _thing: MeshInstance3D
var _hips: float
## How the hands are turned at rest, undone.
var _flat: Array[Basis] = []


func _init(title: String, act_: StringName, number: int) -> void:
	super(load("res://mountain/models/%s.res" % title) as CharacterMesh, LifeLook.plain())
	live = false
	loosen()
	act = act_
	_number = number
	_child = title == "p_kid"
	size = (0.74 if _child else TALL[number % 4]) * 1.59
	scale = Vector3.ONE * size
	for bone: StringName in bones:
		bones[bone].rotation_order = EULER_ORDER_XYZ
	_hips = bones[&"body"].position.y
	for side: String in ["l", "r"]:
		_arms.append(Limb.new(_bone("arm_" + side), _bone("fore_" + side), _bone("hand_" + side), Vector3.BACK))
		_legs.append(Limb.new(_bone("leg_" + side), _bone("shin_" + side), _bone("foot_" + side), Vector3.FORWARD))
	for a: float in [-1.0, 1.0]:
		_flat.append(_frame(_arm(a), Vector3(-a * 0.854, -0.52, 0.0)).transposed())
	if PROPS.has(act):
		_thing = LifeLook.thing(PROPS[act], LifeLook.plain())
		add_child(_thing)


func _bone(title: String) -> Node3D:
	return bones[StringName(title)]


func forget() -> void:
	_joy = 0.0


## "eye" is the rider's head in the space of the scene. "wish" goes from 0, waiting, to 1, the rider is here.
func watch(delta: float, clock: float, eye: Vector3, wish: float) -> void:
	clock += _number * 1.7
	_joy = lerpf(_joy, wish, 1.0 - exp(-5.0 * delta))
	var e: float = _joy
	var sit: bool = act == &"mug"
	# Turns to the rider: the feet a little, the chest more, the head most.
	var to: Vector3 = eye - position
	var off: float = clampf(wrapf(atan2(-to.x, -to.z) - base, -PI, PI), -1.9, 1.9)
	_yaw = lerpf(_yaw, off, 1.0 - exp(-6.0 * delta))
	var feet: float = 0.0 if sit else _yaw * 0.55
	var rest: float = _yaw - feet
	rotation.y = base + feet
	var sway: float = sin(clock * 0.9)
	var breath: float = sin(clock * 1.7)
	var jumping: float = e if act == &"cheer" or (act == &"both" and _child) else 0.0
	var beat: float = clock * (9.5 if _child else 7.6)
	var up_hop: float = jumping * maxf(0.0, sin(beat)) * (0.20 if _child else 0.15)
	var crouch: float = jumping * maxf(0.0, -sin(beat)) * 0.085
	var body: Node3D = bones[&"body"]
	var chest: Node3D = bones[&"chest"]
	body.position = Vector3(0.0, 0.50, 0.02) if sit else Vector3(0.022 * sway * (1.0 - jumping), _hips - 0.018 - crouch + up_hop + 0.004 * breath, 0.0)
	body.rotation = Vector3(0.08 if sit else -0.02 - crouch * 1.2, rest * 0.25, -0.03 * sway * (1.0 - jumping))
	chest.rotation = Vector3((-0.12 if sit else -0.03) - crouch + 0.012 * breath, rest * 0.35, 0.035 * sway + e * 0.04 * sin(beat * 0.5))
	_choose(e, beat, sway, breath)
	var trunk: Transform3D = body.transform * chest.transform
	var back: Transform3D = trunk.affine_inverse()
	var soft: float = 1.0 - exp(-14.0 * delta)
	for i: int in 2:
		var a: float = -1.0 if i == 0 else 1.0
		_hands[i] = _hands[i].lerp(_to_hands[i], soft)
		_fingers[i] = _fingers[i].lerp(_to_fingers[i], soft)
		_palms[i] = _palms[i].lerp(_to_palms[i], soft)
		var target: Vector3 = back * _hands[i]
		var turn: Basis = back.basis * _frame(_fingers[i].normalized(), _palms[i]) * _flat[i]
		_arms[i].reach(target, CharacterModel._elbow(target - _arms[i].upper.position, a), turn, 0.92)
	var low: Transform3D = body.transform.affine_inverse()
	for i: int in 2:
		var a: float = -1.0 if i == 0 else 1.0
		var foot: Vector3 = Vector3(a * 0.15, 0.12, -0.50 + 0.05 * a) if sit else Vector3(a * 0.128, 0.10 + up_hop * 0.92, 0.012)
		_legs[i].reach(low * foot, Vector3(a * 0.10, 0.5 if sit else 0.0, -1.0), low.basis * Basis.from_euler(Vector3(up_hop * -2.2, a * -0.18, 0.0), EULER_ORDER_XYZ), 1.0)
	var down: float = atan2(to.y - 1.62 * size, Vector2(to.x, to.z).length())
	var head: Node3D = bones[&"head"]
	head.rotation = Vector3(clampf(down, -0.45, 0.35) + 0.04 - jumping * 0.05, rest * 0.40, 0.05 * sin(clock * 0.7 + 1.0) + e * 0.05 * sin(beat * 0.5))
	bones[&"eyes"].scale.y = 0.12 if fposmod(clock * 0.27, 1.0) < 0.035 else 1.0
	if _thing != null:
		_hold(trunk, trunk * head.transform, beat, e)
	show_pose()


## Where the hands are while waiting, and what they do when the rider comes.
func _choose(e: float, beat: float, sway: float, breath: float) -> void:
	var s: float = sin(beat)
	var c: float = cos(beat)
	for i: int in 2:
		var a: float = -1.0 if i == 0 else 1.0
		_to_hands[i] = Vector3(a * (0.29 + 0.01 * breath), 0.885, -0.05 - 0.02 * sway * a)
		_to_fingers[i] = Vector3(a * 0.18, -1.0, -0.10)
		_to_palms[i] = Vector3(-a, -0.1, 0.1)
	match act:
		&"mug":
			_send(0, Vector3(-0.20, 0.80, -0.30), Vector3(0.2, -0.4, -1.0), Vector3(0.3, -1.0, 0.2), 1.0)
			_send(1, Vector3(0.17, 0.98, -0.34), Vector3(-0.65, 0.25, -0.7), Vector3(-0.75, 0.0, 0.55), 1.0)
			_send(0, Vector3(-0.40 - 0.12 * s, 1.58, -0.14), Vector3(-0.28 * s - 0.1, 1.0, -0.05), Vector3.FORWARD, e)
		&"wave", &"scout":
			_send(1, Vector3(0.40 + 0.14 * s, 1.80 - 0.03 * absf(s), -0.14), Vector3(0.42 * s, 1.0, -0.05), Vector3.FORWARD, e)
			if act == &"wave":
				_send(0, Vector3(-0.235, 1.03, -0.02), Vector3(0.75, -0.5, -0.4), Vector3(0.5, 0.2, 0.8), e)
			else:
				# The glasses go down before the hand waves.
				var up: float = 1.0 - smoothstep(0.35, 0.75, e)
				for i: int in 2:
					var a: float = -1.0 if i == 0 else 1.0
					_send(i, Vector3(a * 0.108, lerpf(1.26, 1.605, up), lerpf(-0.24, -0.185, up)), Vector3(a * -0.40, 0.62, -0.62), Vector3(-a, 0.0, 0.0), up if i == 1 else 0.35 + 0.65 * up)
		&"both":
			for i: int in 2:
				var a: float = -1.0 if i == 0 else 1.0
				_send(i, Vector3(a * (0.34 + 0.20 * s), 1.86 - 0.05 * absf(s), -0.10), Vector3(a * (0.1 + 0.55 * s), 1.0, 0.0), Vector3.FORWARD, e)
		&"cheer":
			var u: float = maxf(0.0, s)
			for i: int in 2:
				var a: float = -1.0 if i == 0 else 1.0
				_send(i, Vector3(a * (0.30 + 0.06 * u), 1.58 + 0.32 * u, -0.12 + 0.02 * a * c), Vector3(a * 0.14, 1.0, -0.1), Vector3.FORWARD, e)
		&"clap":
			for i: int in 2:
				var a: float = -1.0 if i == 0 else 1.0
				_send(i, Vector3(a * (0.045 + 0.13 * absf(sin(beat * 0.9))), 1.36, -0.34), Vector3(a * 0.05, 0.85, -0.5), Vector3(-a, 0.0, 0.0), e)
		&"bell":
			_send(1, Vector3(0.30 + 0.05 * s, 1.84 + 0.05 * c, -0.16), Vector3(0.25 * s, 1.0, -0.2), Vector3(-0.4, 0.0, -1.0), e)
			_send(0, Vector3(-0.36, 1.66 + 0.06 * c, -0.14), Vector3(-0.2, 1.0, 0.0), Vector3.FORWARD, e)
		&"film":
			for i: int in 2:
				var a: float = -1.0 if i == 0 else 1.0
				_send(i, Vector3(a * 0.115, 1.575, -0.37), Vector3(a * -0.25, 0.75, -0.55), Vector3(-a, 0.0, -0.2), 0.25 + 0.75 * e)


func _send(i: int, hand: Vector3, fingers: Vector3, palm: Vector3, part: float) -> void:
	_to_hands[i] = _to_hands[i].lerp(hand, part)
	_to_fingers[i] = _to_fingers[i].lerp(fingers, part)
	_to_palms[i] = _to_palms[i].lerp(palm, part)


## The thing in the hands moves with them.
func _hold(trunk: Transform3D, skull: Transform3D, beat: float, e: float) -> void:
	match act:
		&"scout":
			var up: float = 1.0 - smoothstep(0.35, 0.75, e)
			var hangs: Quaternion = (trunk.basis * Basis(Vector3.RIGHT, -1.2)).get_rotation_quaternion()
			_thing.basis = Basis(hangs.slerp(skull.basis.get_rotation_quaternion(), up))
			_thing.position = (trunk * Vector3(0.0, 0.10, -0.195)).lerp(skull * Vector3(0.0, 0.132, -0.170), up)
		&"film":
			_thing.position = (_hands[0] + _hands[1]) * 0.5 + Vector3(0.0, 0.055, -0.035)
		_:
			var arm: Limb = _arms[1]
			var mug: bool = act == &"mug"
			_thing.position = trunk * arm.upper.transform * arm.lower.transform * arm.end.transform * (_arm(1.0) * (0.075 if mug else 0.085) + Vector3(-0.045 if mug else 0.0, 0.0, 0.0))
			_thing.rotation = Vector3(0.0, 0.0, 0.0 if mug else 0.7 * sin(beat + 0.6) * e)


## The direction of an arm at rest.
static func _arm(side: float) -> Vector3:
	return Vector3(side * 0.52, -0.854, 0.0).normalized()


static func _frame(way: Vector3, bend: Vector3) -> Basis:
	return Limb._frame(way, bend)
