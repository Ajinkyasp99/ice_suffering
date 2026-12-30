class_name Deer
extends Walker
## A reindeer: grazes, lifts its head, and gallops away.

static var _front: Leg = Leg.new([Vector2(0.900, -0.420), Vector2(0.690, -0.330), Vector2(0.405, -0.375), Vector2(0.125, -0.365), Vector2(0, -0.410)])
static var _hind: Leg = Leg.new([Vector2(0.960, 0.500), Vector2(0.720, 0.360), Vector2(0.490, 0.625), Vector2(0.125, 0.560), Vector2(0, 0.515)])


func _init(title: String, number_: int) -> void:
	super(title, LifeLook.plain())
	number = number_
	size = 1.18 if title == "calf" else 1.74 + 0.16 * fposmod(number * 0.618, 1.0)
	scale = Vector3.ONE * size


func beat(fast: float) -> float:
	return 1.05 * sqrt(fast)


func animate(_delta: float, clock: float, look: float, _tip: float) -> void:
	var go: float = smoothstep(1.2, 4.0, speed)
	# Its feet leave the snow as soon as it moves or turns.
	var steps: float = smoothstep(0.05, 0.7, busy)
	var scared: float = fright()
	# No head turns all the way round.
	var glance: float = clampf(look, -1.2, 1.2) * float(absf(look) < 2.4) * alert * (1.0 - 0.75 * go)
	var graze: float = (1.0 - alert) * (1.0 - go)
	var f: float = fposmod(rounds + number * 0.37, 1.0)
	var wave: float = sin(f * TAU * 2.0 + 0.6)
	# Highest when all hooves are in the air, and the nose is up while the hind legs push.
	var bob: float = 0.115 * sin(f * TAU + 1.7) * go
	var pitch: float = 0.165 * sin(f * TAU + 0.45) * go
	bones[&"body"].position = Vector3(0.0, _rest[&"body"].y + bob - 0.012, 0.0)
	bones[&"body"].rotation = Vector3(pitch, 0.02 * sin(f * TAU) * go, 0.018 * sin(f * TAU + 1.0) * go)
	var hold: float = lerpf(0.62, 0.32, go)
	var half: float = stride * hold * 0.5
	for which: int in 4:
		var front: bool = which < 2
		var left: bool = which % 2 == 0
		var leg: Leg = _front if front else _hind
		var off: float = (0.54 if left else 0.40) if front else (0.0 if left else 0.88)
		var q: float = fposmod(f + off, 1.0)
		var at: Vector2 = foot(q, hold)
		var z: float = at.x * half
		var u: float = at.y
		var lift: float = 0.0
		var fold: float = 0.0
		var flick: float
		if u < 0.0:
			flick = smoothstep(0.75, 1.0, q / hold) * 0.55 * go
		else:
			lift = sin(PI * pow(u, 0.80)) * steps
			fold = sin(PI * pow(u, 0.72)) * steps
			flick = (1.0 - smoothstep(0.35, 0.95, u)) * 0.55 * go + 0.75 * fold
		var up: float = lerpf(0.45, 1.0, go)
		var lean: float = up * fold * (1.15 if front else 0.70) + z * (0.32 if front else 0.42)
		var paw: Vector2 = leg.points[3] + Vector2(up * lift * (0.24 if front else 0.20) + flick * 0.05 * float(u < 0.0), z)
		var hip: Vector2 = leg.points[0] + Vector2(bob - 0.012 - pitch * leg.points[0].y, 0.0)
		_bend_leg(which, leg, hip, paw, leg.angle[2] + lean, up * flick * (1.25 if front else 1.15), pitch)
	var near: float = 1.0 - go
	var neck: Vector3 = Vector3(0.10 * go - 0.045 * wave * go + near * (0.05 + 0.05 * sin(clock * 0.6 + number)), glance * 0.35, 0.0)
	neck.x += 0.42 * alert * (1.0 - 0.65 * go) - pitch * 0.8 - graze * (1.42 + 0.05 * sin(clock * 1.1 + number))
	bones[&"neck"].rotation = neck
	var head: Vector3 = Vector3(-0.10 * go + 0.03 * wave * go - 0.34 * alert * (1.0 - 0.65 * go), glance * 0.45, 0.03 * sin(clock * 1.3 + number))
	head.x += graze * (0.30 + 0.10 * sin(clock * 5.0 + number) * maxf(0.0, sin(clock * 0.8)))
	bones[&"head"].rotation = head
	var flap: float = pow(maxf(0.0, sin(clock * 1.9 + number * 5.0)), 12.0)
	for side: float in [-1.0, 1.0]:
		var ear: Vector3 = Vector3(0.0, -side * 0.25 * go + (0.5 * flap if side < 0.0 else 0.0), side * 0.10 * wave * go)
		ear.y += side * (0.75 * alert * (1.0 - scared) - 0.85 * scared)
		ear.z += side * (0.40 * alert * (1.0 - scared) - 0.10 * scared)
		bones[&"ear_l" if side < 0.0 else &"ear_r"].rotation = ear
	bones[&"tail"].rotation = Vector3(-0.25 * go + 0.1 * wave * go - 1.5 * scared, 0.3 * sin(clock * 9.0 + number) * flap, 0.0)
