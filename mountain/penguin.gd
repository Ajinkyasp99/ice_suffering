class_name Penguin
extends Critter
## Waddles, slides on its belly, and beats its flippers in a panic.

var chick: bool


func _init(number_: int, chick_: bool) -> void:
	super("chick" if chick_ else "penguin", LifeLook.plain())
	number = number_
	chick = chick_
	size = (1.9 if chick else 2.2) * (0.94 + 0.13 * fposmod(number * 0.618, 1.0))
	scale = Vector3.ONE * size


func beat(fast: float) -> float:
	return (3.2 if chick else 2.4) * pow(fast, 0.7)


func animate(_delta: float, clock: float, look: float, _tip: float) -> void:
	var slide: float = now.slide
	var scared: float = fright()
	var glance: float = clampf(look, -1.0, 1.0) * alert * (1.0 - 0.6 * smoothstep(0.0, 0.3, fear) * (1.0 - smoothstep(1.8, 2.4, fear)))
	var scare: float = scared * (1.0 - slide * 0.7)
	var tall: float = alert * (1.0 - scared)
	# The steps that carry it, and small ones on the spot.
	var f: float = rounds * TAU + now.gone / size / (0.24 if chick else 0.36) * PI + number * 2.4
	var pace: float = smoothstep(0.03, 0.3, busy)
	var s: float = sin(f)
	var up: float = 1.0 - slide
	var body: Node3D = bones[&"body"]
	body.position = Vector3(0.035 * s * up, _rest[&"body"].y + 0.020 * absf(cos(f)) * up + slide * 0.085, slide * 0.25)
	body.rotation = Vector3(-0.06 * up - 1.42 * slide + slide * 0.04 * sin(clock * 7.0 + number) + (tall + scare) * 0.10 * up,
		-0.14 * s * up, 0.155 * s * up + 0.05 * slide * sin(clock * 5.0 + number))
	var flap: float = sin(f * 2.0 + 1.0) * 0.10 * up + slide * 0.5 * sin(clock * 8.0 + number)
	for i: int in 2:
		var a: float = -1.0 if i == 0 else 1.0
		var w: float = s * a
		var foot: Node3D = bones[&"foot_l" if i == 0 else &"foot_r"]
		# The foot on the high side swings forward, the other one stays where it is on the snow.
		var at: Vector2 = foot(fposmod(f / TAU + (0.5 if i == 0 else 0.0) + 0.25, 1.0), 0.54)
		var rest: Vector3 = _rest[&"foot_l" if i == 0 else &"foot_r"]
		foot.position = rest + Vector3(0.0, lerpf(maxf(0.0, -cos(f) * a), sin(PI * maxf(0.0, at.y)), pace) * 0.052 * up, at.x * stride * 0.27 * up)
		# The body sways above the feet, and does not take them with it.
		foot.position = foot.position.lerp(body.transform.affine_inverse() * (_rest[&"body"] + foot.position), up * pace)
		foot.rotation = Vector3(slide * -1.1 + slide * 0.5 * sin(clock * 9.0 + i * 3.0), 0.0, -0.155 * s * up)
		var out: float = (0.10 if chick else -0.40) + 0.10 * w + flap * up + slide * 0.35 + scare * (1.05 + 0.55 * sin(clock * 21.0 + number * 2.0)) + tall * 0.28
		bones[&"flip_l" if i == 0 else &"flip_r"].rotation = Vector3((0.10 + 0.25 * maxf(0.0, w)) * up + slide * (0.35 + flap * a), 0.0, a * out)
	var head: Node3D = bones[&"head"]
	head.position = _rest[&"head"] + Vector3(0.0, 0.030 * tall * up, 0.0)
	head.rotation = Vector3(0.05 * up + 1.12 * slide + scare * 0.16 * up, glance * up + 0.10 * s * up, -0.12 * s * up)
	if bones.has(&"jaw"):
		bones[&"jaw"].rotation.x = -(0.16 * tall + scare * (0.34 + 0.16 * sin(clock * 15.0 + number)))
	bones[&"eyes"].scale = Vector3.ONE * (1.0 + 0.30 * maxf(tall, scare))
