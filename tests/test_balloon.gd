extends TestCase
## The hot air balloon: where the small ones wait, and every part of a ride with the big one.

const Phase = BalloonRide.Phase

var _tuning: Tuning = load("res://data/slope_tuning.tres") as Tuning


## A rider on the ice, just before the first small balloon of a slope.
func _rider(balloons: BalloonLine, terrain: SlopeTerrain, speed: float, before: float = 30.0) -> SlopeRider:
	var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
	rider.distance = balloons.spot.z - before
	rider.elapsed = 60.0
	rider.x = terrain.path_x(rider.distance)
	rider.y = terrain.height(rider.x, rider.distance)
	rider.forward_speed = speed
	return rider


## Rides through the small balloon and on until this phase, or gives up. "steer" gets the rider and sets the input.
func _until(phase: Phase, rider: SlopeRider, balloons: BalloonLine, steer: Callable, seen: Callable = Callable(), most: float = 60.0) -> bool:
	if balloons.spot.z > 1.0e8 and rider.balloon.phase == Phase.NONE:
		return false
	var from: float = rider.distance
	for i: int in roundi(60.0 * most):
		if rider.balloon.phase == phase:
			return true
		if rider.balloon.phase == Phase.NONE:
			rider.steer = _to(rider, balloons._terrain.path_x(rider.distance + 10.0))
		else:
			steer.call(rider)
		rider.step(TICK)
		if balloons.step(rider):
			rider.call_balloon()
		if seen.is_valid():
			seen.call(rider)
		if rider.balloon.phase == Phase.NONE and rider.distance > from + 60.0:
			return false
	return false


func _to(rider: SlopeRider, x: float) -> float:
	return clampf((x - rider.x) / 4.0, -1.0, 1.0)


func _plays(terrain: SlopeTerrain) -> Callable:
	return func(rider: SlopeRider) -> void:
		rider.steer = _to(rider, rider.balloon.x if rider.balloon.phase == Phase.REACH else terrain.path_x(rider.distance + 12.0))


func _hands_off(rider: SlopeRider) -> void:
	rider.steer = 0.0


func test_small_balloons_wait_at_good_places() -> void:
	var found: int = 0
	var firsts: PackedStringArray = []
	for seed_value: int in 24:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var balloons: BalloonLine = BalloonLine.new(terrain)
		var places: PackedStringArray = []
		var last: float = -1.0e6
		var planes: PlaneLine = PlaneLine.new(terrain)
		var waits: PackedFloat32Array = []
		while waits.is_empty() or waits[-1] < 16000.0:
			waits.append(planes.take().z)
		while balloons.spot.z < 14000.0:
			var at: float = balloons.spot.z
			places.append("%.0f" % at)
			found += 1
			check(at - last > BalloonLine.WHOLE, "slope %d: %.0f m after the one before" % [seed_value, at - last])
			last = at
			check(BalloonRide.over_the_path(terrain, at + 125.0, at + 400.0).is_empty(), "slope %d: nothing hangs over the ladder at %.0f" % [seed_value, at])
			for i: int in 8:
				var jet: float = JetLine.along(terrain, i)
				check(jet < at - 380.0 or jet > at + 350.0, "slope %d: no jetpack at %.0f during %.0f" % [seed_value, jet, at])
				var snow: float = Avalanche.start(terrain, i)
				check(snow < at - 900.0 or snow > at + 1100.0, "slope %d: no avalanche at %.0f during %.0f" % [seed_value, snow, at])
			for plane: float in waits:
				check(plane < at - 800.0 or plane > at + 450.0, "slope %d: no plane at %.0f during %.0f" % [seed_value, plane, at])
			balloons._next()
		firsts.append("%d: %s" % [seed_value, " ".join(places)])
	print("     balloons ", " | ".join(firsts))
	var tuning: Tuning = _tuning
	check_near(BalloonLine.USUAL, tuning.balloon_seconds * tuning.balloon_speed, 0.1, "the places know how long a flight is")
	check(found >= 24 * 2, "%.1f balloons on 14 km" % (found / 24.0))
	check(BalloonLine.new(SlopeTerrain.new(7)).spot.z < 6000.0, "the usual slope has one that players reach")


func test_a_whole_ride() -> void:
	var catches: PackedFloat32Array = []
	var ways: PackedFloat32Array = []
	for seed_value: int in 12:
		for speed: float in [16.0, 28.0, 42.0]:
			var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
			var balloons: BalloonLine = BalloonLine.new(terrain)
			var rider: SlopeRider = _rider(balloons, terrain, speed)
			var name: String = "slope %d at %d m/s" % [seed_value, speed]
			var order: Array = []
			var from: float = balloons.spot.z
			var seen: Dictionary = {"jerk": 0.0, "under": 0.0, "low": INF, "catch": 0.0, "y": rider.y, "x": rider.x, "climb": 0.0, "bend": 0.0, "touch": INF}
			rider.balloon.changed.connect(func(phase: Phase) -> void:
				order.append(phase)
				if phase == Phase.CLIMB:
					seen["catch"] = rider.distance - from)
			var look: Callable = func(on: SlopeRider) -> void:
				var here: BalloonRide = on.balloon
				seen["under"] = maxf(seen["under"], terrain.height(on.x, on.distance) - on.y)
				if here.is_on() and here.phase != Phase.JUMP:
					if on.y > terrain.height(on.x, on.distance) + 0.01:
						seen["jerk"] = maxf(seen["jerk"], absf(on.y - (seen["y"] as float) - (seen["climb"] as float)))
					var along: float = on.distance + here.ahead
					for thing: Vector3 in BalloonRide.over_the_path(terrain, along - 8.0, along + 8.0):
						var at: float = clampf(along, thing.x, thing.y)
						seen["touch"] = minf(seen["touch"], minf(here.floor_y(on), on.y) + maxf(0.0, absf(along - at) - 2.0) * 0.9 - terrain.height(terrain.path_x(at), at) - thing.z)
				seen["climb"] = on.y - (seen["y"] as float)
				seen["y"] = on.y
				seen["low"] = minf(seen["low"], here.floor_y(on) - terrain.height(here.x, on.distance + here.ahead)) if here.is_on() and here.phase != Phase.JUMP else seen["low"]
			check(_until(Phase.LAND, rider, balloons, _plays(terrain), look), name + ": lands")
			check_equal(order, [Phase.CALL, Phase.REACH, Phase.CLIMB, Phase.FLY, Phase.DOWN, Phase.JUMP, Phase.LAND], name)
			check(rider.balloon.is_good_landing, name + ": on the ice, %.1f m beside" % (rider.x - terrain.path_x(rider.distance)))
			check(rider.grounded and seen["under"] < 0.6, "%s: never under the snow, %.2f" % [name, seen["under"]])
			check(seen["jerk"] < 0.18, "%s: no jolt, %.2f m" % [name, seen["jerk"]])
			check(seen["low"] > 1.0, "%s: the basket stays off the snow, %.1f m" % [name, seen["low"]])
			check(seen["touch"] > 0.0, "%s: over all that hangs there, %.1f m" % [name, seen["touch"]])
			catches.append(seen["catch"])
			ways.append(rider.distance - from)
			for i: int in 120:
				rider.steer = _to(rider, terrain.path_x(rider.distance + 10.0))
				rider.step(TICK)
			check(not rider.balloon.is_safe() and rider.forward_speed > 20.0, name + ": rides on")
	catches.sort()
	ways.sort()
	print("     caught after %.0f to %.0f m, landed after %.0f to %.0f m" % [catches[0], catches[-1], ways[0], ways[-1]])
	check(ways[-1] < 1500.0, "down again after %.0f m" % ways[-1])
	check(catches[-1] < BalloonLine.LOW_UNTIL + 50.0, "caught while nothing hangs over the path: %.0f m" % catches[-1])


## The owner found the first version slow and low: climbing in was like braking.
func test_the_ride_is_as_fast_as_the_slope_and_high() -> void:
	for seed_value: int in 8:
		for speed: float in [26.0, 34.0]:
			var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
			var balloons: BalloonLine = BalloonLine.new(terrain)
			var rider: SlopeRider = _rider(balloons, terrain, speed)
			var name: String = "slope %d at %d m/s" % [seed_value, speed]
			var seen: Dictionary = {"way": 0.0, "high": 0.0, "ticks": 0, "least": INF, "down": 0.0}
			_until(Phase.LAND, rider, balloons, _plays(terrain), func(on: SlopeRider) -> void:
				if on.balloon.is_on() and (on.balloon.phase != Phase.CLIMB or on.balloon.time > 1.5):
					seen["least"] = minf(seen["least"], on.forward_speed)
				if on.balloon.phase == Phase.DOWN:
					seen["down"] += TICK
				if on.balloon.phase == Phase.FLY:
					seen["ticks"] += 1
					seen["way"] += on.forward_speed
					seen["high"] += on.y - terrain.height(on.x, on.distance))
			var ticks: float = maxf(seen["ticks"], 1.0)
			check(seen["way"] / ticks > 1.2 * _tuning.cruise_speed_late, "%s: flies at %.0f m/s" % [name, seen["way"] / ticks])
			check(seen["least"] > 0.9 * _tuning.cruise_speed_late, "%s: never slower than %.0f m/s" % [name, seen["least"]])
			check(seen["high"] / ticks > 28.0, "%s: %.0f m up on average" % [name, seen["high"] / ticks])
			check(seen["down"] < 13.5, "%s: %.1f s on the way down" % [name, seen["down"]])


## The player does nothing, or always the wrong thing.
func test_everybody_gets_the_ladder() -> void:
	for seed_value: int in 10:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var inputs: Dictionary[String, Callable] = {
			"no hands": _hands_off,
			"away from it": func(rider: SlopeRider) -> void: rider.steer = signf(rider.x - rider.balloon.x),
			"always left": func(rider: SlopeRider) -> void: rider.steer = -1.0,
			"jumping": func(rider: SlopeRider) -> void:
				rider.steer = 0.0
				rider.hop(),
			"braking": func(rider: SlopeRider) -> void:
				rider.steer = 0.0
				rider.braking = not rider.balloon.is_on(),
			"sprinting": func(rider: SlopeRider) -> void:
				rider.steer = 0.0
				rider.sprinting = true,
		}
		for title: String in inputs:
			var balloons: BalloonLine = BalloonLine.new(terrain)
			var rider: SlopeRider = _rider(balloons, terrain, 26.0)
			var called: Array[float] = [0.0]
			var count: Callable = func(on: SlopeRider) -> void: called[0] += TICK if on.balloon.is_called() else 0.0
			check(_until(Phase.CLIMB, rider, balloons, inputs[title], count), "slope %d, %s: gets the ladder" % [seed_value, title])
			check(called[0] < 17.0, "slope %d, %s: after %.1f s" % [seed_value, title, called[0]])
			check(_until(Phase.LAND, rider, balloons, inputs[title]), "slope %d, %s: comes down" % [seed_value, title])


func test_burner() -> void:
	for seed_value: int in 6:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var tops: Dictionary[bool, float] = {}
		for burns: bool in [true, false]:
			var balloons: BalloonLine = BalloonLine.new(terrain)
			var rider: SlopeRider = _rider(balloons, terrain, 28.0)
			var play: Callable = func(on: SlopeRider) -> void:
				_plays(terrain).call(on)
				on.rising = burns
			check(_until(Phase.FLY, rider, balloons, play), "slope %d: flies" % seed_value)
			var range_: Array[float] = [INF, 0.0]
			check(_until(Phase.DOWN, rider, balloons, play, func(on: SlopeRider) -> void:
				if on.balloon.time > 6.0:
					range_[0] = minf(range_[0], on.balloon.over)
					range_[1] = maxf(range_[1], on.balloon.over)), "slope %d: comes down" % seed_value)
			tops[burns] = range_[1]
			if not burns:
				check(range_[0] > BalloonRide.FLOOR - 4.0, "slope %d: the pilot keeps it up, %.1f m" % [seed_value, range_[0]])
			else:
				check(range_[1] < 60.0, "slope %d: and not too high, %.1f m" % [seed_value, range_[1]])
				check(range_[1] > 32.0, "slope %d: the burner lifts, %.1f m" % [seed_value, range_[1]])


func test_steering_in_the_air_and_letting_go_early() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	for way: float in [-1.0, 1.0]:
		var balloons: BalloonLine = BalloonLine.new(terrain)
		var rider: SlopeRider = _rider(balloons, terrain, 28.0)
		check(_until(Phase.FLY, rider, balloons, _plays(terrain)), "flies")
		for i: int in 60 * 4:
			rider.steer = way
			rider.step(TICK)
		var off: float = rider.x - terrain.path_x(rider.distance)
		check(off * way > 9.0 and off * way < 24.0, "the wind takes it there, %.1f m" % off)
		rider.balloon.ask_jump()
		check(_until(Phase.DOWN, rider, balloons, _plays(terrain)), "comes down")
		check(rider.balloon.time < 0.1 and rider.balloon.hang == 0.0, "a push up in the basket does not count as letting go")
		while not rider.balloon.may_let_go():
			_plays(terrain).call(rider)
			rider.step(TICK)
		var high: float = rider.y - terrain.height(rider.x, rider.distance)
		rider.balloon.ask_jump()
		rider.step(TICK)
		check_equal(rider.balloon.phase, Phase.JUMP, "lets go at once, %.1f m up" % high)
		check(_until(Phase.LAND, rider, balloons, _plays(terrain)) and rider.balloon.is_good_landing, "and lands well")


func test_the_forecast_is_where_the_rider_lands() -> void:
	for seed_value: int in 8:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var balloons: BalloonLine = BalloonLine.new(terrain)
		var rider: SlopeRider = _rider(balloons, terrain, 28.0)
		check(_until(Phase.JUMP, rider, balloons, _plays(terrain)), "jumps")
		var told: Vector3 = rider.balloon.forecast(rider)
		check(_until(Phase.LAND, rider, balloons, _hands_off), "lands")
		check(Vector2(rider.x - told.x, rider.distance - told.y).length() < 3.0, "slope %d: forecast %.1f, %.1f and landed %.1f, %.1f" % [seed_value, told.x, told.y, rider.x, rider.distance])


func test_nothing_else_begins_meanwhile() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var balloons: BalloonLine = BalloonLine.new(terrain)
	var rider: SlopeRider = _rider(balloons, terrain, 28.0)
	check(_until(Phase.REACH, rider, balloons, _hands_off), "the ladder is down")
	check(rider.is_taken() and not rider.is_flying(), "the rider still rides, but a flight has begun")
	var time: float = rider.balloon.time
	rider.call_balloon()
	check_equal(rider.balloon.time, time, "a second one does not come")
	check(balloons.blocks(terrain.path_x(rider.distance + 20.0), rider.distance + 20.0), "no trees while looking up")
	check(not balloons.blocks(terrain.path_x(rider.distance) + 20.0, rider.distance + 20.0), "but beside the way")


func test_coins_in_the_sky_can_be_reached() -> void:
	var shares: PackedFloat32Array = []
	for seed_value: int in 8:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var balloons: BalloonLine = BalloonLine.new(terrain)
		var rider: SlopeRider = _rider(balloons, terrain, 28.0)
		var coins: CoinLine = CoinLine.new(terrain)
		check(_until(Phase.FLY, rider, balloons, _plays(terrain)), "flies")
		coins.fill_balloon_sky(rider)
		coins.taken = 0
		check(_until(Phase.DOWN, rider, balloons, func(on: SlopeRider) -> void:
			var next: Vector3 = coins.next_in_sky(on.distance + on.forward_speed * 1.1)
			on.steer = _to(on, SlopeBot.balloon_goal(on, terrain, coins))
			on.rising = coins.sky_above(on, on.forward_speed * 1.1) > 0.0, func(on: SlopeRider) -> void: coins.step(on)), "comes down")
		shares.append(coins.taken / float(CoinLine.SKY))
		check(shares[-1] > 0.5, "slope %d: a player who tries gets most, %.0f %%" % [seed_value, shares[-1] * 100.0])
	print("     sky coins ", shares)


func test_no_plane_stands_below_the_ladder() -> void:
	var flights: int = 0
	var most: float = 0.0
	for seed_value: int in range(1, 31):
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var at: float = BalloonLine.new(terrain).spot.z
		if at > 1.0e8:
			continue
		var planes: PlaneLine = PlaneLine.new(terrain)
		while planes.spot.z < at:
			planes.take()
		for start: float in [265.0, 290.0, 315.0]:
			var usual: float = at + start + BalloonLine.USUAL
			var free: float = BalloonRide.best_shift(terrain, usual, BalloonLine.SPEED, planes.spot.z)
			var end: float = usual + free * BalloonLine.SPEED
			flights += 1
			most = maxf(most, absf(free))
			check(planes.spot.z < end + BalloonRide.PLANE_FROM + 1.0 or planes.spot.z > end + BalloonRide.PLANE_UNTIL - 1.0, "slope %d: a plane %.0f m after the end of the flight" % [seed_value, planes.spot.z - end])
	check(flights > 60, "%d flights" % flights)
	check(most <= BalloonRide.LONGEST, "the flight changes by at most %.1f s" % most)
