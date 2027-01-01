class_name SlopeBot
extends RefCounted
## Plays whole runs without a scene. Skill runs from 0 to 1: a better player looks further ahead
## and wobbles less. Each attempt makes different mistakes.

const LIMIT_SECONDS: float = 400.0


static func play(profile: Profile, seed_value: int, skill: float, attempt: int = 0) -> Dictionary:
	var tuning: Tuning = load("res://data/slope_tuning.tres") as Tuning
	var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
	var rider: SlopeRider = SlopeRider.new(tuning, terrain)
	var coins: CoinLine = CoinLine.new(terrain)
	var jets: JetLine = JetLine.new(terrain)
	var planes: PlaneLine = PlaneLine.new(terrain)
	var balloons: BalloonLine = BalloonLine.new(terrain)
	var rush: Rush = Rush.new()
	var powers: Powers = Powers.new(terrain)
	var avalanche: Avalanche = Avalanche.new(terrain)
	var close: int = 0
	var chases: Array[int] = [0]
	var caught: Array[bool] = [false]
	var balloon_rides: Array[int] = [0]
	rider.balloon.changed.connect(func(phase: BalloonRide.Phase) -> void:
		if phase == BalloonRide.Phase.FLY:
			balloon_rides[0] += 1
			coins.fill_balloon_sky(rider))
	avalanche.started.connect(func() -> void: chases[0] += 1)
	avalanche.caught.connect(func() -> void:
		caught[0] = true
		rider.crash())
	var layouts: Array[ObstacleLayout] = ObstacleLayout.solids()
	var reached: Array[int] = [0, 0, 0, 0]
	# Obstacles between the rider and 160 m ahead, with the layout of each.
	var near: Array[Vector4] = []
	var near_kind: Array[ObstacleLayout] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(seed_value, attempt, roundi(skill * 100.0)))
	var flights: int = 0
	var pads: int = 1
	var ticks: int = 0
	var goal: float = 0.0
	var wobble: float = 0.0
	rider.glide = profile.strength(&"glide")
	rider.start(profile.strength(&"launch"))
	while not rider.finished and ticks < roundi(LIMIT_SECONDS * 60.0):
		for k: int in layouts.size():
			while layouts[k].along(terrain, reached[k]) < rider.distance + 160.0:
				var item: Vector4 = layouts[k].spot(terrain, reached[k])
				if absf(item.x) - item.w < 28.0 and not planes.blocks(item.x, item.z) and not balloons.blocks(item.x, item.z):
					near.append(item)
					near_kind.append(layouts[k])
				reached[k] += 1
		if ticks % 40 == 0:
			wobble = rng.randfn(0.0, lerpf(3.2, 1.0, skill))
		if ticks % 5 == 0:
			goal = _choose(rider, terrain, coins, near, lerpf(0.55, 1.7, skill)) + wobble
		rider.steer = avalanche.guide(rider) if avalanche.is_fright() else clampf((goal - rider.x) / 5.0, -1.0, 1.0)
		rider.rising = rider.balloon.is_on() and coins.sky_above(rider, rider.forward_speed * 1.1) > 0.0
		rider.step(1.0 / 60.0)
		if balloons.step(rider):
			rider.call_balloon()
		if planes.step(rider) and not rider.is_taken():
			flights += 1
			rider.board(planes.take())
			coins.fill_plane_sky(rider)
		if jets.step(rider) and not rider.is_taken():
			flights += 1
			rider.start_jet()
			coins.fill_sky(rider.distance, maxf(rider.forward_speed, tuning.jet_speed), tuning.jet_seconds)
		rush.step(1.0 / 60.0, rider)
		powers.step(1.0 / 60.0, rider)
		avalanche.step(1.0 / 60.0, rider)
		coins.magnet = powers.magnet_left > 0.0
		coins.worth = 2 if rush.is_on() else 1
		coins.step(rider)
		for i: int in range(near.size() - 1, -1, -1):
			if near[i].z - near_kind[i].front() < rider.distance:
				var gap: float = near_kind[i].gap(near[i], rider.x, rider.y)
				if gap < 0.0:
					if not avalanche.is_safe() and not rider.plane.is_safe() and not rider.balloon.is_safe() and not powers.take_hit():
						rider.crash()
				elif gap < ObstacleLayout.CLOSE and not rider.is_flying():
					close += 1
					rush.add(Rush.CLOSE_CALL)
				near.remove_at(i)
				near_kind.remove_at(i)
		# Pads sit on the ice once a cell, as in track/scenery.gd.
		var pad: float = ObstacleLayout.FIRST + pads * SlopeTerrain.KICKER_CELL
		if rider.distance > pad:
			if absf(rider.x - terrain.path_x(pad)) < 3.4 and rider.y < terrain.height(rider.x, pad) + 3.0 and not rider.is_flying():
				rider.boost()
			pads += 1
		ticks += 1
	return {
		"distance": rider.distance, "seconds": ticks / 60.0, "coins": coins.taken, "flights": flights, "balloons": balloon_rides[0], "air": rider.total_air_seconds,
		"crashed": rider.has_crashed, "close": close, "rushes": rush.count, "chases": chases[0], "escapes": avalanche.escapes, "caught": caught[0], "flips": 0,
		"earned": Earnings.total(tuning, rider.distance, coins.taken, rider.total_air_seconds, profile.strength(&"income"), close, avalanche.escapes),
	}


## Where a good player steers with a balloon: to the ladder, from coin to coin, and to a landing on the ice.
static func balloon_goal(rider: SlopeRider, terrain: SlopeTerrain, coins: CoinLine) -> float:
	var ride: BalloonRide = rider.balloon
	if ride.phase == BalloonRide.Phase.REACH:
		return ride.x
	if ride.phase >= BalloonRide.Phase.DOWN and ride.is_on():
		var landing: Vector3 = ride.forecast(rider)
		return rider.x + terrain.path_x(landing.y) - landing.x
	if not ride.is_on():
		return terrain.path_x(rider.distance + 12.0)
	# The balloon follows the bends by itself, so only the place beside the path counts.
	var next: Vector3 = coins.next_in_sky(rider.distance + rider.forward_speed * 0.8)
	return terrain.path_x(rider.distance) + next.x - terrain.path_x(next.z)


## The best line for the next moments: near the ice and clear of what stands ahead.
static func _choose(rider: SlopeRider, terrain: SlopeTerrain, coins: CoinLine, near: Array[Vector4], look: float) -> float:
	if rider.plane.is_falling():
		var end: Vector3 = rider.plane.forecast(rider)
		return rider.x + terrain.path_x(end.y) - end.x
	if rider.balloon.phase == BalloonRide.Phase.REACH or rider.balloon.is_on():
		return balloon_goal(rider, terrain, coins)
	if rider.is_flying():
		return coins.sky_x(rider.distance + rider.forward_speed * 0.45)
	var path: float = terrain.path_x(rider.distance + rider.forward_speed * 0.45)
	var best: float = path
	var least: float = INF
	for step: int in 15:
		var x: float = path + (step - 7) * 2.0
		var cost: float = absf(x - path) * 0.12 + absf(x - rider.x) * 0.10
		for item: Vector4 in near:
			var time: float = (item.z - rider.distance) / maxf(rider.forward_speed, 10.0)
			if time < look and absf(x - item.x) < item.w + 1.6:
				cost += 9.0 / (0.3 + time)
		if cost < least:
			least = cost
			best = x
	return best


## The sideways position of the nearest tree or stone ahead. Used to crash on purpose.
static func next_obstacle(scenery: Scenery, rider: SlopeRider) -> float:
	var best: float = INF
	var goal: float = rider.x
	for kind: Scenery.Kind in scenery._kinds:
		if kind.layout.title.is_empty():
			continue
		for spot: Vector4 in kind.place:
			var ahead: float = spot.z - rider.distance
			# Only those that can still be reached by steering.
			if spot.w > 0.0 and absf(spot.x - rider.x) < 20.0 and ahead > absf(spot.x - rider.x) * 1.6 and ahead < best:
				best = ahead
				goal = spot.x
	return goal
