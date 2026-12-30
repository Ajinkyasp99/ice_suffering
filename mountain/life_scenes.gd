class_name LifeScenes
extends RefCounted
## What is in each kind of scene, and what the animals do when the rider comes. Places are drawn up from
## 34 m on, which LifeScene.out() turns into the real ones on the terrace. Whoever runs away stays up there.

const LEFT: float = -1.0
const RIGHT: float = 1.0

## A walk along two straight lines with a half circle at each end, always equally fast.
class Oval:
	var _middle: Vector2
	var _radius: float
	## Half of a straight line.
	var _half: float
	var _speed: float
	var _from: float
	var _round: float

	func _init(x: float, d: float, half: Vector2, speed: float, from: float) -> void:
		_middle = Vector2(x, d)
		_radius = half.x
		_half = half.y - half.x
		_speed = speed
		_from = from
		_round = 4.0 * _half + TAU * _radius

	func walk(now: Critter.Moment, clock: float) -> void:
		var gone: float = fposmod(clock * _speed + _from, _round)
		# The second half is the first one, seen from the other side.
		var back: bool = gone >= _round * 0.5
		if back:
			gone -= _round * 0.5
		var a: float = clampf((gone - _half) / _radius, 0.0, PI)
		var straight: float = minf(gone, _half) - maxf(0.0, gone - _half - PI * _radius)
		var at: Vector2 = Vector2(cos(a), sin(a)) * _radius + Vector2(0.0, straight)
		if back:
			at = -at
		now.x = _middle.x + at.x
		now.d = _middle.y + at.y
		now.turn = a + (PI if back else 0.0)


## A flight along the mountain: it turns round on the spot, runs only the way it looks, gets tired and stops.
class Bolt:
	const TICK: float = 1.0 / 30.0
	## Seconds until it stands again. The fright is over then, see Critter.is_running().
	const STOPS: float = 6.4

	var _speed: float
	var _ease: float
	var _most: float
	var _to: float
	var _curve: float
	var _from: float = NAN
	## Across, along and direction, at each tick.
	var _steps: PackedVector3Array = []

	## Gets as fast as "speed" within about "ease" seconds, and would be exhausted after "most" metres. "to" is where it
	## runs, and "curve" how much that changes with each metre.
	func _init(speed: float, ease: float, most: float, to: float, curve: float = 0.0) -> void:
		_speed = speed
		_ease = ease
		_most = most
		_to = to
		_curve = curve

	## Adds the flight to where the animal was, which looked along now.turn.
	func run(now: Critter.Moment, fear: float) -> void:
		if fear <= 0.0:
			return
		if _from != now.turn:
			_from = now.turn
			_find()
		var q: float = minf(fear / TICK, _steps.size() - 1.001)
		var i: int = floori(q)
		var at: Vector3 = _steps[i].lerp(_steps[i + 1], q - i)
		now.x += at.x
		now.d += at.y
		now.turn = at.z

	func _find() -> void:
		var way: float = wrapf(_to - _from, -PI, PI)
		var turning: float = 0.25 + 0.2 * absf(way)
		var at: Vector2 = Vector2.ZERO
		var gone: float = 0.0
		_steps.clear()
		var count: int = ceili(STOPS / TICK) + 1
		for i: int in count + 1:
			var time: float = i * TICK
			var part: float = smoothstep(0.0, turning, time)
			var turn: float = _from + way * part + _curve * gone
			_steps.append(Vector3(at.x, at.y, turn))
			var fast: float = _speed * (1.0 - exp(-time / _ease)) * maxf(0.0, 1.0 - gone / _most)
			fast *= maxf(0.0, cos(way * (1.0 - part))) * (1.0 - smoothstep(STOPS - 2.0, STOPS, time + TICK))
			gone += fast * TICK
			at += Vector2(-sin(turn), cos(turn)) * fast * TICK


static func make(kind: StringName) -> LifeScene:
	var scene: LifeScene = LifeScene.new()
	scene.kind = kind
	match kind:
		&"crowd": _crowd(scene)
		&"camp": _camp(scene)
		&"penguins": _penguins(scene)
		&"reindeer": _reindeer(scene)
		&"bears": _bears(scene)
		&"leopards": _leopards(scene)
		&"cabins": _cabins(scene)
		&"home": scene.add_house("cabin2", 39.0, 0.0, 1.2)
	return scene


static func _crowd(scene: LifeScene) -> void:
	var near: LifeScene.Rock = scene.add_rock(40.5, -14.0, 1.12, -1.25, 0.6)
	for who: Array in [["p_teal", &"both", 1, -1.0, 2.7], ["p_red", &"cheer", 0, -1.35, 1.0], ["p_navy", &"bell", 2, -1.5, -0.9], ["p_skier", &"both", 3, -1.0, -2.6], ["p_mustard", &"film", 4, 0.6, 0.2], ["p_violet", &"clap", 5, 0.7, 2.1]]:
		scene.add_person(who[0] as String, who[1] as StringName, who[2] as int, 40.5 + (who[3] as float), -14.0 + (who[4] as float), 1.2, near)
	scene.add_banner(0, 5.2, 1.0, 4.7, 42.0, -14.0, -PI / 2 + 0.42, near)
	for d: float in [-5.0, -0.4]:
		scene.add_prop(LifeLook.thing("rail", LifeLook.plain()), 35.2, d, PI / 2, 1.5, 0.0)
	scene.add_person("p_kid", &"cheer", 1, 36.4, -3.5, 1.3)
	scene.add_person("p_red", &"wave", 3, 36.7, -1.6, 1.3)
	scene.add_person("p_scout", &"clap", 6, 36.8, 0.6, 1.3)
	var far: LifeScene.Rock = scene.add_rock(-42.5, 18.0, 1.55, 1.35, 1.6)
	for who: Array in [["p_navy", &"both", 5, 1.9, 2.6], ["p_violet", &"both", 2, 2.3, 0.6], ["p_teal", &"cheer", 4, 2.0, -1.5], ["p_kid", &"both", 7, 2.4, -3.2]]:
		scene.add_person(who[0] as String, who[1] as StringName, who[2] as int, -42.5 + (who[3] as float), 18.0 + (who[4] as float), -1.2, far)
	scene.add_banner(1, 5.8, 1.1, 4.9, -43.1, 17.7, PI / 2 - 0.42, far)


static func _camp(scene: LifeScene) -> void:
	scene.add_prop(LifeLook.thing("tent", LifeLook.lamps()), 43.6, 3.6, 2.0, 1.62, 3.0, 0.0, true)
	scene.add_prop(LifeLook.thing("tent2", LifeLook.lamps()), 42.6, -4.6, 1.35, 1.5, 2.8, 0.0, true)
	scene.add_fire(38.6, 0.0)
	scene.add_prop(LifeLook.thing("log", LifeLook.plain()), 40.5, 0.2, -1.45, 1.4, 1.2)
	scene.add_prop(LifeLook.thing("skis", LifeLook.plain()), 38.0, 6.4, 1.2, 1.45, 0.0)
	scene.add_prop(LifeLook.thing("skis", LifeLook.plain()), 38.9, 7.2, 1.7, 1.4, 0.0)
	scene.add_banner(2, 8.4, 0.9, 4.4, 41.4, -0.4, -PI / 2)
	scene.add_person("p_scout", &"scout", 1, 36.6, -5.0, 1.0)
	scene.add_person("p_mustard", &"mug", 2, 40.35, 0.5, 1.45)
	scene.add_person("p_kid", &"cheer", 3, 36.8, 3.2, 1.2)
	scene.add_person("p_violet", &"both", 6, 37.6, 4.7, 1.2)
	scene.add_person("p_navy", &"wave", 4, 39.6, -3.1, 1.2)


## Colonies on two snowy rocks, a marching line, and a slide. They freeze, stare, and then panic.
static func _penguins(scene: LifeScene) -> void:
	var dice: RandomNumberGenerator = _dice(12)
	var number: int = 0
	for colony: Array in [[RIGHT, 0.0, 1.4, 1.7, 7], [LEFT, 9.0, 1.25, 1.5, 4]]:
		var side: float = colony[0]
		var middle: float = colony[1]
		var count: int = colony[4]
		var rock: LifeScene.Rock = scene.add_rock(side * 41.0, middle, colony[2] as float, side * -1.35, colony[3] as float)
		for i: int in count:
			var x: float = side * 41.0 - side * (1.5 - (i % 3) * 1.25) + dice.randf_range(-0.2, 0.2)
			var d: float = middle + (floorf(i / 3.0) - (count / 3.0 - 1.0) * 0.5) * 2.4 + dice.randf_range(-0.4, 0.4)
			var turn: float = side * dice.randf_range(0.95, 1.45)
			var back: float = dice.randf_range(0.8, 1.5)
			var away: float = -side * dice.randf_range(1.2, 2.0)
			var slips: bool = i % 4 == 1
			var line: LifeScene.Line = scene.add_line(rock, x, d, x + side * back, d + 0.4)
			scene.add_critter(Penguin.new(number, i % 5 == 3), d, func(now: Critter.Moment, clock: float, _seen: float, fear: float, hop: float) -> void:
				var m: float = smoothstep(0.0, 1.2, fear)
				now.x = x + side * back * m
				now.d = d + 0.4 * m
				now.y = line.at(m)
				now.lift = hop * 0.28
				now.turn = Critter.spin(turn, away, m * 0.6 if slips else smoothstep(0.0, 0.35, fear) * (1.0 - smoothstep(1.6, 2.2, fear)) * 0.75)
				now.gone = 0.10 * sin(clock * 0.9 + i) + fear * 0.35
				now.slide = smoothstep(0.35, 0.65, fear) * (1.0 - smoothstep(2.2, 2.7, fear)) if slips else 0.0, dice.randf(), rock)
			number += 1
	for i: int in 5:
		var path: Oval = Oval.new(39.3, 20.0, Vector2(2.0, 8.0), 1.25, i * 1.9)
		var speed: float = dice.randf_range(2.6, 3.6)
		var bend: float = 0.95 + dice.randf_range(-0.4, 0.4)
		var dives: bool = i % 2 == 0
		var bolt: Bolt = Bolt.new(speed, 0.3, 12.0, -PI / 2 + bend)
		scene.add_critter(Penguin.new(number, i == 3), 18.0, func(now: Critter.Moment, clock: float, _seen: float, fear: float, hop: float) -> void:
			path.walk(now, clock)
			bolt.run(now, fear)
			now.lift = hop * 0.3
			now.slide = smoothstep(0.5, 0.8, fear) if dives else 0.0, dice.randf())
		number += 1
	# Down the bank on the belly, and up again on foot.
	for i: int in 3:
		var row: float = -13.0 + i * 2.7
		var high: float = -48.0 - i
		const LOW: float = -36.8
		var bolt: Bolt = Bolt.new(2.8, 0.3, 12.0, PI / 2)
		scene.add_critter(Penguin.new(number, false), row, func(now: Critter.Moment, clock: float, _seen: float, fear: float, hop: float) -> void:
			var part: float = fposmod(clock / 17.0 + i * 0.27, 1.0)
			if part < 0.20:
				var u: float = part / 0.20
				now.x = lerpf(high, LOW, smoothstep(0.0, 1.0, u))
				now.d = row
				now.turn = -PI / 2
				now.slide = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.90, 1.0, u))
			else:
				var u: float = (part - 0.20) / 0.80
				now.x = lerpf(LOW, high, u)
				now.d = row + sin(u * PI) * 1.2
				now.turn = lerpf(-PI / 2, PI / 2, smoothstep(0.0, 0.05, u)) + smoothstep(0.95, 1.0, u) * PI
			var from: float = now.x
			bolt.run(now, fear)
			if fear > 0.0:
				now.x = maxf(minf(from, -45.0), now.x)
			now.lift = hop * 0.3
			now.slide *= 1.0 - smoothstep(0.0, 0.4, fear), dice.randf())
		number += 1


## Both herds graze. The heads go up, and then they gallop away along the mountain.
static func _reindeer(scene: LifeScene) -> void:
	var dice: RandomNumberGenerator = _dice(8)
	var number: int = 0
	for one: Array in [
		["deer", LEFT, 36.9, -9.0, 0.9], ["deer_pale", LEFT, 40.4, -5.0, -0.8], ["calf", LEFT, 37.5, -2.4, -1.6], ["deer", LEFT, 41.5, 1.0, 0.4], ["deer_pale", LEFT, 37.9, 4.0, -2.3],
		["deer", RIGHT, 36.6, -7.0, 0.6], ["deer_pale", RIGHT, 40.3, -3.0, 2.2], ["calf", RIGHT, 37.1, -0.8, 1.3], ["deer", RIGHT, 42.3, 2.0, 0.9], ["deer", RIGHT, 38.3, 6.0, 2.5]]:
		var side: float = one[1]
		var x: float = side * (one[2] as float)
		var d: float = one[3]
		var turn: float = one[4]
		var speed: float = dice.randf_range(12.5, 15.0)
		var bend: float = side * dice.randf_range(0.0, 0.05)
		var bolt: Bolt = Bolt.new(speed, 0.6, 85.0, -bend, -side * 0.0008)
		scene.add_critter(Deer.new(one[0] as String, number), d, func(now: Critter.Moment, _clock: float, _seen: float, fear: float, hop: float) -> void:
			now.x = x
			now.d = d
			now.turn = turn
			now.lift = hop * 0.45
			bolt.run(now, fear), dice.randf())
		number += 1


## One gets up on its hind legs to look, cubs run behind their mother, and one gallops off.
static func _bears(scene: LifeScene) -> void:
	var rock: LifeScene.Rock = scene.add_rock(41.0, 5.0, 1.45, -1.3, 1.5)
	var sits: LifeScene.Line = scene.add_line(rock, 39.5, 4.0, 39.5, 4.0)
	scene.add_critter(Beast.new("bear", 1, 1.62), 4.0, func(now: Critter.Moment, _clock: float, seen: float, _fear: float, _hop: float) -> void:
		now.x = 39.5
		now.d = 4.0
		now.y = sits.at(0.0)
		now.turn = 1.05
		now.from = &"sit"
		now.to = &"rear"
		now.part = smoothstep(0.25, 1.0, seen), 0.0, rock)
	var hides: LifeScene.Line = scene.add_line(rock, 39.1, 7.6, 41.5, 5.6)
	scene.add_critter(Beast.new("cub", 2, 0.92), 7.6, func(now: Critter.Moment, _clock: float, _seen: float, fear: float, hop: float) -> void:
		var m: float = smoothstep(0.1, 1.1, fear)
		now.x = lerpf(39.1, 41.5, m)
		now.d = lerpf(7.6, 5.6, m)
		now.y = hides.at(m)
		now.lift = hop * 0.3
		now.turn = Critter.spin(1.2, -0.8 - PI / 2, smoothstep(0.0, 0.3, fear) * (1.0 - smoothstep(1.0, 1.5, fear)))
		now.from = &"sit"
		now.to = &"crouch" if fear > 1.05 else &"run"
		now.part = smoothstep(0.0, 0.25, fear), 0.2, rock)
	var family: Vector2 = Vector2(2.2, 9.0)
	var path: Oval = Oval.new(-40.1, -1.0, family, 1.55, 7.0)
	scene.add_critter(Beast.new("bear", 3, 1.70), 0.0, func(now: Critter.Moment, clock: float, seen: float, fear: float, _hop: float) -> void:
		path.walk(now, clock)
		now.turn = Critter.spin(now.turn, -1.0, smoothstep(0.2, 1.1, seen))
		now.from = &"walk"
		now.to = &"stand"
		now.part = smoothstep(0.0, 0.3, seen)
		if fear > 0.0:
			now.from = &"stand"
			now.to = &"rear"
			now.part = smoothstep(0.1, 0.9, fear))
	for cub: Array in [[4, 3.2, 0.88, 1.0], [5, 1.1, 0.82, -1.0]]:
		var own: Oval = Oval.new(-40.1, -1.0, family, 1.55, cub[1] as float)
		var beside: float = cub[3]
		var mother: Critter.Moment = Critter.Moment.new()
		scene.add_critter(Beast.new("cub", cub[0] as int, cub[2] as float), 0.0, func(now: Critter.Moment, clock: float, seen: float, fear: float, hop: float) -> void:
			own.walk(now, clock)
			path.walk(mother, clock)
			var way: Vector2 = Vector2(mother.x - 2.6 - now.x, mother.d + beside * 0.9 - now.d)
			var m: float = smoothstep(0.0, 1.3, fear)
			now.x += way.x * m
			now.d += way.y * m
			now.lift = hop * 0.3
			now.turn = Critter.spin(Critter.spin(now.turn, atan2(-way.x, way.y), smoothstep(0.0, 0.3, fear)), -1.0, smoothstep(1.2, 1.8, fear))
			now.from = &"run" if fear > 0.0 else &"walk"
			now.to = &"crouch" if fear > 1.1 else &"stand"
			now.part = smoothstep(1.1, 1.5, fear) if fear > 0.0 else smoothstep(0.0, 0.3, seen), beside * 0.15)
	var lone: Oval = Oval.new(40.0, 24.0, Vector2(2.2, 6.0), 1.4, 4.0)
	var leaves: Bolt = Bolt.new(9.0, 0.4, 40.0, -0.10)
	scene.add_critter(Beast.new("bear", 6, 1.6), 24.0, func(now: Critter.Moment, clock: float, seen: float, fear: float, _hop: float) -> void:
		lone.walk(now, clock)
		_flee(now, seen, fear, leaves, &"stand"))


## They press themselves to the rock with their ears back. Two of them run away.
static func _leopards(scene: LifeScene) -> void:
	var left: LifeScene.Rock = scene.add_rock(-40.5, 0.0, 1.35, 1.25, 1.5)
	var right: LifeScene.Rock = scene.add_rock(41.0, 6.0, 1.25, -1.25, 1.3)
	var lies: LifeScene.Line = scene.add_line(left, -38.8, -1.0, -39.9, -0.4)
	scene.add_critter(Beast.new("leopard", 1, 2.5), -1.0, func(now: Critter.Moment, _clock: float, seen: float, fear: float, _hop: float) -> void:
		var m: float = smoothstep(0.1, 1.5, fear)
		now.x = -38.8 - 1.1 * m
		now.d = -1.0 + 0.6 * m
		now.y = lies.at(m)
		now.turn = Critter.spin(0.15, -0.8, smoothstep(0.1, 0.8, seen) * 0.6)
		now.from = &"lie"
		now.to = &"crouch"
		now.part = smoothstep(0.1, 0.45, seen), 0.0, left)
	var sits: LifeScene.Line = scene.add_line(left, -39.1, 3.0, -40.4, 3.6)
	scene.add_critter(Beast.new("leopard", 2, 2.35), 3.0, func(now: Critter.Moment, _clock: float, seen: float, fear: float, hop: float) -> void:
		var m: float = smoothstep(0.0, 1.4, fear)
		now.x = -39.1 - 1.3 * m
		now.d = 3.0 + 0.6 * m
		now.y = sits.at(m)
		now.lift = hop * 0.7
		now.turn = -1.1
		now.from = &"sit"
		now.to = &"crouch"
		now.part = smoothstep(0.12, 0.4, seen), 0.25, left)
	var jumps: LifeScene.Line = scene.add_line(right, 39.7, 6.5, 39.7, 6.5)
	var springs: Bolt = Bolt.new(11.0, 0.25, 45.0, -0.06)
	scene.add_critter(Beast.new("leopard", 3, 2.5), 6.5, func(now: Critter.Moment, _clock: float, seen: float, fear: float, _hop: float) -> void:
		now.x = 39.7
		now.d = 6.5
		now.turn = 1.05
		springs.run(now, fear)
		var part: float = clampf((now.d - 6.5) / 9.0, 0.0, 1.0)
		if part < 1.0:
			# A long jump off the rock, down to the snow.
			var snow: float = scene.ground_at(now.x, now.d, right)
			now.y = maxf(snow, lerpf(jumps.at(0.0), snow, part * part) + 2.7 * sin(PI * part))
		now.from = &"sit"
		now.to = &"run" if fear > 0.05 else &"crouch"
		now.part = smoothstep(0.1, 0.35, seen)
		if fear > 4.0:
			now.from = &"run"
			now.to = &"sit"
			now.part = smoothstep(Bolt.STOPS, Bolt.STOPS + 0.8, fear), 0.0, right)
	var path: Oval = Oval.new(39.1, 24.0, Vector2(1.6, 6.0), 2.0, 5.0)
	var flees: Bolt = Bolt.new(12.0, 0.4, 45.0, -0.08)
	scene.add_critter(Beast.new("leopard", 4, 2.4), 22.0, func(now: Critter.Moment, clock: float, seen: float, fear: float, hop: float) -> void:
		path.walk(now, clock)
		_flee(now, seen, fear, flees, &"crouch")
		now.lift = hop * 0.5, 0.3)


static func _cabins(scene: LifeScene) -> void:
	for house: Array in [["cabin2", 40.0, -4.0, 1.15], ["cabin", -40.5, 10.0, -1.35]]:
		scene.add_house(house[0] as String, house[1] as float, house[2] as float, house[3] as float)
	for who: Array in [["p_red", &"wave", 2, 36.4, -6.2, 1.0], ["p_kid", &"cheer", 3, 36.0, -4.2, 1.0], ["p_teal", &"wave", 5, -36.4, 7.9, -1.0], ["p_mustard", &"clap", 4, -36.8, 10.4, -1.0]]:
		scene.add_person(who[0] as String, who[1] as StringName, who[2] as int, who[3] as float, who[4] as float, who[5] as float)


## From a walk over a stop to a run along the mountain, until it is tired and stands still again.
static func _flee(now: Critter.Moment, seen: float, fear: float, bolt: Bolt, stop: StringName) -> void:
	bolt.run(now, fear)
	now.from = &"run" if fear > 0.0 else &"walk"
	now.to = stop
	now.part = maxf(1.0 - smoothstep(0.0, 0.3, fear), smoothstep(Bolt.STOPS, Bolt.STOPS + 0.8, fear)) if fear > 0.0 else smoothstep(0.0, 0.3, seen)


static func _dice(number: int) -> RandomNumberGenerator:
	var made: RandomNumberGenerator = RandomNumberGenerator.new()
	made.seed = number
	return made
