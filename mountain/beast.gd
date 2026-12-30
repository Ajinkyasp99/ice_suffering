class_name Beast
extends Walker
## Polar bears and snow leopards: they walk, run, sit, lie, crouch, and bears stand up on their hind legs to look.

const TAIL: Array[StringName] = [&"tail_0", &"tail_1", &"tail_2", &"tail_3", &"tail_4", &"tail_5", &"tail_6", &"tail_7"]

## The measures of one kind.
class Build:
	var front: Leg
	var hind: Leg
	var mid: float
	## The length of a calm step.
	var stride: float
	var lift: float

	func _init(front_: PackedVector2Array, hind_: PackedVector2Array, mid_: float, stride_: float, lift_: float) -> void:
		front = Leg.new(front_)
		hind = Leg.new(hind_)
		mid = mid_
		stride = stride_
		lift = lift_


## Where the body and the paws are in one pose.
class Stance:
	var lean: float
	var y: float
	var z: float
	var roll: float
	var side: float
	var nod: float
	var neck: float
	## For each leg: height and place of the paw, the tilt of the bone above it, and of the toes.
	var paws: PackedFloat32Array = []

	func _init() -> void:
		paws.resize(16)


static var _bear: Build = Build.new(
	[Vector2(0.980, -0.480), Vector2(0.640, -0.360), Vector2(0.200, -0.460), Vector2(0.085, -0.480), Vector2(0.050, -0.640)],
	[Vector2(0.960, 0.620), Vector2(0.600, 0.420), Vector2(0.220, 0.640), Vector2(0.085, 0.560), Vector2(0.050, 0.390)], 0.98, 1.30, 0.15)
static var _leopard: Build = Build.new(
	[Vector2(0.500, -0.340), Vector2(0.335, -0.270), Vector2(0.115, -0.325), Vector2(0.045, -0.335), Vector2(0.026, -0.405)],
	[Vector2(0.500, 0.420), Vector2(0.340, 0.300), Vector2(0.155, 0.470), Vector2(0.045, 0.420), Vector2(0.026, 0.345)], 0.50, 0.80, 0.085)

var cat: bool

var _build: Build
var _yaw: float = 0.0
var _tip: float = 0.0
var _a: Stance = Stance.new()
var _b: Stance = Stance.new()


func _init(title: String, number_: int, size_: float) -> void:
	cat = title == "leopard"
	super(title, LifeLook.spotted() if cat else LifeLook.plain())
	number = number_
	size = size_ * 1.12
	scale = Vector3.ONE * size
	_build = _leopard if cat else _bear
	bones[&"neck"].rotation_order = EULER_ORDER_YXZ
	bones[&"head"].rotation_order = EULER_ORDER_YXZ


func beat(fast: float) -> float:
	return 1.15 * pow(fast, 0.65) if cat else 0.75 * pow(fast, 0.68)


func _stand(into: Stance, pose: StringName, clock: float) -> void:
	var u: float = _build.mid
	# On its feet it steps as soon as the body moves, and gallops when that is fast, whatever the pose is called.
	var walk: bool = pose == &"run" or pose == &"walk" or pose == &"stand" or pose == &"crouch"
	var go: float = smoothstep(1.3, 2.8, speed) if walk else 0.0
	var steps: float = smoothstep(0.05, 0.5, busy)
	var calm: float = steps * (1.0 - go)
	var f: float = fposmod(rounds + number * 0.37, 1.0)
	var w: float = TAU * f
	var breath: float = sin(clock * 1.6 + number)
	var lean: float = 0.0
	var y: float = u * (1.0 + 0.006 * breath)
	var z: float = 0.0
	into.roll = 0.0
	into.side = 0.0
	into.nod = 0.0
	into.neck = -0.10 if pose == &"run" or pose == &"walk" else -0.22 if pose == &"crouch" else 0.10
	if pose == &"sit" or pose == &"rear":
		# The hips go to a place near the ground, and the body leans back from there.
		var low: float = u * 0.86
		var back: float = 0.86
		lean = 1.24 + 0.03 * sin(clock * 2.2)
		if pose == &"sit":
			lean = 0.78 if cat else 0.74
			low = 0.175 if cat else 0.40
			back = 0.62
		var hip: Vector2 = _build.hind.points[0]
		y = low - ((hip.x - u) * cos(lean) - hip.y * sin(lean))
		z = hip.y * back - ((hip.x - u) * sin(lean) + hip.y * cos(lean))
	elif pose == &"lie":
		y = u - (0.292 if cat else 0.44) + 0.003 * breath
		lean = 0.05
	elif pose == &"crouch":
		y = u * 0.70 + 0.004 * breath
		lean = -0.07
		z = u * 0.14
	if walk:
		y += u * (go * (0.095 * sin(w + 1.7) - 0.02) + calm * (0.016 * sin(w * 2.0 + 0.7) - 0.025))
		lean += go * 0.19 * sin(w + 0.45)
		into.roll = calm * 0.035 * sin(w)
		into.side = calm * u * 0.02 * sin(w)
		into.nod = calm * 0.05 * sin(w * 2.0) - go * 0.11 * sin(w + 0.45)
	into.lean = lean
	into.y = y
	into.z = z
	var c: float = cos(lean)
	var s: float = sin(lean)
	var hold: float = lerpf(0.62, 0.34, go)
	var half: float = stride * hold * 0.5
	# How much the paws tilt, which is less in small steps.
	var wide: float = clampf(stride / _build.stride, -1.0, 1.0)
	for which: int in 4:
		var front: bool = which < 2
		var left: bool = which % 2 == 0
		var leg: Leg = _build.front if front else _build.hind
		var fy: float = leg.points[3].x
		var fz: float = leg.points[3].y
		var tilt: float = 0.0
		var toe: float = 0.0
		var from: Vector2 = leg.points[0]
		var sy: float = y + (from.x - u) * c - from.y * s
		var sz: float = z + (from.x - u) * s + from.y * c
		if walk:
			var off: float = lerpf(0.25 if left else 0.75, 0.52 if left else 0.40, go) if front else (0.0 if left else lerpf(0.5, 0.88, go))
			var q: float = fposmod(f + off, 1.0)
			var at: Vector2 = foot(q, hold)
			fz += at.x * half
			if at.y < 0.0:
				var v: float = q / hold
				tilt = lerpf(-0.18, 0.26, v) * wide
				toe = smoothstep(0.80, 1.0, v) * 0.50 * steps
				fy += toe * u * 0.09
			else:
				var v: float = at.y
				var up: float = sin(PI * pow(v, 0.85)) * steps
				fy += up * _build.lift * (1.0 + 0.8 * go) + (1.0 - smoothstep(0.0, 0.4, v)) * u * 0.045 * steps
				tilt = lerpf(0.26, -0.18, v) * wide + up * (0.85 if front else 0.45)
				toe = (1.0 - smoothstep(0.3, 0.9, v)) * 0.50 * steps + up * 0.55
		elif pose == &"sit":
			fz = sz - u * (0.02 if front else 0.36 if cat else 0.42)
			tilt = -0.05 if front else wrapf(-PI / 2 - 0.12 - leg.angle[2], -PI, PI)
		elif pose == &"rear":
			if front:
				var a: float = 0.0 if left else 1.0
				fy = sy - u * (0.50 - 0.05 * sin(clock * 3.0 + a * 2.0))
				fz = sz - u * (0.30 + 0.05 * sin(clock * 2.6 + a))
				tilt = -0.55
				toe = -0.5
			else:
				fz = sz - u * 0.10
				tilt = -0.25
		elif pose == &"lie":
			fz = from.y - u * ((0.78 if left else 0.66) if front else 0.30)
			tilt = wrapf(-PI / 2 - (0.15 if front else 0.12) - leg.angle[2], -PI, PI)
		into.paws[which * 4] = fy
		into.paws[which * 4 + 1] = fz
		into.paws[which * 4 + 2] = tilt
		into.paws[which * 4 + 3] = toe


func animate(delta: float, clock: float, look: float, tip: float) -> void:
	clock += number * 2.1
	var k: float = now.part if now.to != now.from else 0.0
	_stand(_a, now.from, clock)
	var b: Stance = _a
	if k > 0.0:
		_stand(_b, now.to, clock)
		b = _b
	var lean: float = lerpf(_a.lean, b.lean, k)
	var y: float = lerpf(_a.y, b.y, k)
	var z: float = lerpf(_a.z, b.z, k)
	bones[&"body"].position = Vector3(lerpf(_a.side, b.side, k), y, z)
	bones[&"body"].rotation = Vector3(lean, 0.0, lerpf(_a.roll, b.roll, k))
	var c: float = cos(lean)
	var s: float = sin(lean)
	for which: int in 4:
		var leg: Leg = _build.front if which < 2 else _build.hind
		var i: int = which * 4
		var dy: float = lerpf(_a.paws[i], b.paws[i], k) - y
		var dz: float = lerpf(_a.paws[i + 1], b.paws[i + 1], k) - z
		_bend_leg(which, leg, leg.points[0] - Vector2(_build.mid, 0.0), Vector2(dy * c + dz * s, -dy * s + dz * c),
			leg.angle[2] + lerpf(_a.paws[i + 2], b.paws[i + 2], k) - lean, lerpf(_a.paws[i + 3], b.paws[i + 3], k) - lean, 0.0)
	# The head stays level and follows the rider, quickly when scared.
	var scared: float = fright() * (1.0 if cat else 0.7)
	var turning: float = alert * (0.35 if now.from == &"run" or now.to == &"run" else 1.0) * float(absf(look) < 2.4)
	var soft: float = 1.0 - exp(-(4.0 + 8.0 * alert) * delta)
	_yaw = lerpf(_yaw, clampf(look * turning, -1.5, 1.5), soft)
	_tip = lerpf(_tip, clampf(tip * alert, -0.5, 0.4), soft)
	var nod: float = lerpf(_a.nod, b.nod, k)
	var low: float = lerpf(_a.neck, b.neck, k)
	bones[&"neck"].rotation = Vector3(-lean * 0.52 + nod + low + _tip * 0.4 + alert * 0.12 * (1.0 - scared), _yaw * 0.42, 0.0)
	bones[&"head"].rotation = Vector3(-lean * 0.48 - nod * 0.8 - low * 0.8 + _tip * 0.6, _yaw * 0.55 + scared * 0.025 * sin(clock * 38.0), 0.05 * sin(clock * 0.6))
	bones[&"eyes"].scale = Vector3.ONE * (1.0 + 0.22 * alert)
	for side: float in [-1.0, 1.0]:
		bones[&"ear_l" if side < 0.0 else &"ear_r"].rotation = Vector3(0.95 * scared - 0.15 * alert * (1.0 - scared), 0.0, side * -0.45 * scared)
	if cat:
		for i: int in TAIL.size():
			var sway: float = sin(clock * (1.5 + 5.0 * scared) - i * 0.55) * (1.0 + 0.9 * scared)
			var bend: Vector2 = _tail(now.from, i, lean, sway).lerp(_tail(now.to, i, lean, sway), k)
			bones[TAIL[i]].rotation = Vector3(bend.x, bend.y, 0.0)



static func _tail(pose: StringName, i: int, lean: float, sway: float) -> Vector2:
	match pose:
		&"lie":
			return Vector2(0.35 if i == 0 else 0.34 if i < 4 else -0.14 - 0.10 * (i - 4), 0.09 * sway)
		&"sit":
			return Vector2(0.10 - lean * 0.05 if i == 0 else -0.16 if i == 1 or i > 5 else 0.0, 0.33 + 0.05 * sway)
		&"run":
			return Vector2(0.35 if i == 0 else -0.06 + 0.10 * sway, 0.03 * sway)
	return Vector2((0.45 if pose == &"crouch" else 0.95) if i == 0 else 0.10 if i < 3 else -0.26, 0.07 * sway)
