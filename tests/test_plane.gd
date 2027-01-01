extends TestCase
## The aeroplane and the parachute: where planes wait, and every part of a flight.

const Phase = PlaneRide.Phase

var _tuning: Tuning = load("res://data/slope_tuning.tres") as Tuning


## A rider on the ice, "before" metres in front of the first plane of a slope.
func _rider(planes: PlaneLine, terrain: SlopeTerrain, speed: float, before: float = 60.0) -> SlopeRider:
	var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
	rider.distance = planes.spot.z - before
	rider.elapsed = 60.0
	rider.x = terrain.path_x(rider.distance)
	rider.y = terrain.height(rider.x, rider.distance)
	rider.forward_speed = speed
	return rider


## Rides along the ice to the plane, and then on until this phase, or gives up. Without a plane it gives up at once. "steer" gets the rider and returns the steering.
func _until(phase: Phase, rider: SlopeRider, planes: PlaneLine, steer: Callable, seen: Callable = Callable()) -> bool:
	if planes.spot.z > 1.0e8 and not rider.plane.is_on():
		return false
	for i: int in 60 * 45:
		if rider.plane.phase == phase:
			return true
		rider.steer = steer.call(rider) if rider.plane.is_on() else _to_path(rider, planes)
		rider.step(TICK)
		if planes.step(rider):
			rider.board(planes.take())
		if seen.is_valid():
			seen.call(rider)
	return false


func _to_path(rider: SlopeRider, planes: PlaneLine) -> float:
	return clampf((planes._terrain.path_x(rider.distance + 10.0) - rider.x) / 4.0, -1.0, 1.0)


## To the middle of the way, seen from where the wind and the swing would take the rider.
func _to_ice(terrain: SlopeTerrain) -> Callable:
	return func(rider: SlopeRider) -> float:
		if not rider.plane.is_falling():
			return 0.0
		var end: Vector3 = rider.plane.forecast(rider)
		return clampf((terrain.path_x(end.y) - end.x) / 3.0, -1.0, 1.0)


func test_planes_wait_at_good_places() -> void:
	var found: int = 0
	for seed_value: int in 24:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var planes: PlaneLine = PlaneLine.new(terrain)
		var jets: JetLine = JetLine.new(terrain)
		var before: float = 0.0
		while planes.spot.z < 14000.0:
			var at: float = planes.spot.z
			found += 1
			check(at >= 1400.0 and at - before >= 1400.0, "slope %d: %.0f m after the one before" % [seed_value, at - before])
			before = at
			for d: int in range(-45, 55, 5):
				var jump: Vector3 = terrain.kicker(floori((at + d) / SlopeTerrain.KICKER_CELL))
				check(jump.z <= 0.0 or at + d < jump.x or at + d > jump.x + SlopeTerrain.KICKER_LENGTH, "slope %d: no ramp %d m after the plane" % [seed_value, d])
			var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
			while jets.spot.z < at - PlaneLine.JET_WAY:
				rider.distance = jets.spot.z + 1.0
				jets.step(rider)
			check(jets.spot.z > at + PlaneLine.WHOLE, "slope %d: no jetpack during the flight" % seed_value)
			planes.take()
		if seed_value == 7:
			check(PlaneLine.new(terrain).spot.z < 2400.0, "the usual slope has one early, at %.0f m" % PlaneLine.new(terrain).spot.z)
	# Five could stand on 14 km, but not every stretch has a good place.
	check(found >= 24 * 3, "%.1f planes on 14 km" % (found / 24.0))


## Where strings of pennants and lamps hang: see track/route_view.gd.
func _strings() -> Array[float]:
	var found: Array[float] = []
	for n: int in 4:
		for i: int in 4:
			found.append(Route.middle(0, n) - 66.0 + i * 44.0)
		for i: int in 7:
			found.append(Route.middle(3, n) - 72.0 + i * 24.0)
	return found


func test_a_whole_flight() -> void:
	for seed_value: int in 10:
		for speed: float in [24.0, 40.0]:
			var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
			var planes: PlaneLine = PlaneLine.new(terrain)
			var rider: SlopeRider = _rider(planes, terrain, speed)
			var name: String = "slope %d at %d m/s" % [seed_value, speed]
			var seen: Dictionary = {"low": INF, "arch": INF, "bridge": INF, "strings": INF, "high": 0.0, "jerk": 0.0, "climb": 0.0, "y": rider.y, "under": 0.0, "order": [], "side": 0.0, "paid": 0.0, "flew": false}
			rider.plane.changed.connect(func(phase: Phase) -> void: (seen["order"] as Array).append(phase))
			var strings: Array[float] = _strings()
			var look: Callable = func(on: SlopeRider) -> void:
				var above: float = on.y - terrain.height(on.x, on.distance)
				seen["under"] = maxf(seen["under"], -above)
				# The plane passes below an arch or over it, and above the bridge, with room for the fin and the skis.
				var arch: float = Scenery.near_arch(terrain, on.distance)
				if on.plane.is_on() and absf(arch) < 3.0:
					var ice: float = on.y - terrain.height(terrain.path_x(on.distance + arch), on.distance + arch)
					seen["arch"] = minf(seen["arch"], maxf(27.8 - ice - 4.0, ice - BalloonRide.ARCH_TOP))
				if on.plane.is_on():
					for at: float in strings:
						if absf(on.distance - at) < 0.4:
							# The lowest lamp hangs 14.2 m above the ice, and the fin reaches 4 m above the skis.
							var high: float = on.y - terrain.height(terrain.path_x(at), at)
							seen["strings"] = minf(seen["strings"], maxf(14.2 - high - 4.0, high - 15.5))
				if on.plane.is_on() and absf(Route.near_bridge(on.distance)) < 8.0:
					seen["bridge"] = minf(seen["bridge"], above - 23.0)
				if on.plane.phase == Phase.FLY and on.plane.time > 5.0:
					seen["low"] = minf(seen["low"], above)
					seen["high"] = maxf(seen["high"], above)
				if on.plane.phase == Phase.FLY and on.plane.time > 0.1 and above > 0.3:
					seen["jerk"] = maxf(seen["jerk"], absf(on.climb - (seen["climb"] as float)))
				if on.plane.is_on() and not seen["flew"]:
					seen["flew"] = true
					seen["paid"] = on.total_air_seconds
				if on.plane.is_on():
					seen["side"] = maxf(seen["side"], absf(terrain.off_middle(on.x, on.distance)))
				seen["climb"] = on.climb
			var board: float = planes.spot.z
			check(_until(Phase.LAND, rider, planes, _to_ice(terrain), look), "%s: comes down again" % name)
			check_equal(seen["order"], [Phase.BOARD, Phase.ROLL, Phase.FLY, Phase.JUMP, Phase.CHUTE, Phase.LAND], name)
			check(seen["under"] < 0.01, "%s: never in the snow (%.2f m)" % [name, seen["under"]])
			check(seen["arch"] > 1.0 and seen["bridge"] > 1.0, "%s: %.1f m from an arch, %.1f m above the bridge" % [name, seen["arch"], seen["bridge"]])
			check(seen["strings"] > 0.0, "%s: %.1f m from the strings of lamps" % [name, seen["strings"]])
			check(seen["low"] > 0.5 and seen["high"] < 62.0, "%s: %.0f to %.0f m above the snow" % [name, seen["low"], seen["high"]])
			check(seen["jerk"] < 1.6, "%s: no jerk (%.2f m/s in a tick)" % [name, seen["jerk"]])
			check(seen["side"] < 17.0, "%s: %.1f m from the middle" % [name, seen["side"]])
			check(rider.plane.is_good_landing, "%s: steering puts it on the ice" % name)
			check(rider.distance - board < PlaneLine.WHOLE + 60.0, "%s: %.0f m in all" % [name, rider.distance - board])
			check(rider.total_air_seconds == seen["paid"], "%s: the flight pays nothing for airtime" % name)
			check(rider.grounded and not rider.is_flying() and rider.plane.is_safe(), "%s: on the snow and safe" % name)
			for i: int in 60 * 3:
				rider.steer = 0.0
				rider.step(TICK)
			check(rider.plane.phase == Phase.NONE and not rider.plane.is_safe(), "%s: the usual rules again" % name)
			check(rider.forward_speed > 24.0, "%s: goes on at %.0f m/s" % [name, rider.forward_speed])


## The owner found the first version slow and low: a fast rider was faster on the snow than in the plane.
func test_the_flight_is_faster_than_the_ride_and_high() -> void:
	var highs: float = 0.0
	for seed_value: int in 10:
		for speed: float in [24.0, 34.0, 42.0]:
			var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
			var planes: PlaneLine = PlaneLine.new(terrain)
			var rider: SlopeRider = _rider(planes, terrain, speed)
			var name: String = "slope %d at %d m/s" % [seed_value, speed]
			var seen: Dictionary = {"way": 0.0, "high": 0.0, "ticks": 0, "roll": INF, "chute": INF}
			_until(Phase.LAND, rider, planes, _to_ice(terrain), func(on: SlopeRider) -> void:
				if on.plane.phase == Phase.ROLL:
					seen["roll"] = minf(seen["roll"], on.forward_speed)
				if on.plane.phase == Phase.CHUTE:
					seen["chute"] = minf(seen["chute"], on.forward_speed)
				if on.plane.phase == Phase.FLY:
					seen["ticks"] += 1
					seen["way"] += on.forward_speed
					seen["high"] += on.y - terrain.height(on.x, on.distance))
			var ticks: float = maxf(seen["ticks"], 1.0)
			check(seen["way"] / ticks > 1.35 * _tuning.speed_cap, "%s: flies at %.0f m/s" % [name, seen["way"] / ticks])
			check(seen["roll"] > speed - 5.0, "%s: the run on the ground does not hold it up, %.0f m/s" % [name, seen["roll"]])
			check(seen["chute"] > 0.85 * _tuning.cruise_speed_late, "%s: %.0f m/s under the parachute" % [name, seen["chute"]])
			check(seen["high"] / ticks > 24.0, "%s: %.0f m up on average" % [name, seen["high"] / ticks])
			highs += seen["high"] / ticks / 30.0
	check(highs > 32.0, "%.0f m up on average" % highs)


func test_the_sky_coins_are_on_the_way() -> void:
	for seed_value: int in 6:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var planes: PlaneLine = PlaneLine.new(terrain)
		var coins: CoinLine = CoinLine.new(terrain)
		var rider: SlopeRider = _rider(planes, terrain, 28.0)
		var before: int = 0
		for i: int in 60 * 25:
			var next: Vector3 = coins.next_in_sky(rider.distance + rider.forward_speed * 0.4)
			# The plane follows the bends by itself.
			rider.steer = clampf((next.x - terrain.path_x(next.z) - terrain.off_middle(rider.x, rider.distance)) / 4.0, -1.0, 1.0) if rider.plane.is_on() else _to_path(rider, planes)
			rider.step(TICK)
			if planes.step(rider):
				rider.board(planes.take())
				coins.fill_plane_sky(rider)
			if rider.plane.phase == Phase.ROLL:
				before = coins.taken
			coins.step(rider)
			if rider.plane.phase == Phase.JUMP:
				break
		check(coins.taken - before >= 32, "slope %d: %d of %d sky coins" % [seed_value, coins.taken - before, CoinLine.SKY])


func test_the_forecast_is_where_the_rider_lands() -> void:
	for seed_value: int in 8:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var planes: PlaneLine = PlaneLine.new(terrain)
		var rider: SlopeRider = _rider(planes, terrain, 30.0)
		var none: Callable = func(_on: SlopeRider) -> float: return 0.0
		_until(Phase.CHUTE, rider, planes, none)
		var early: Vector3 = rider.plane.forecast(rider)
		var late: Array[Vector3] = [Vector3.ZERO]
		_until(Phase.LAND, rider, planes, none, func(on: SlopeRider) -> void:
			if on.plane.phase == Phase.CHUTE and (late[0] == Vector3.ZERO or on.y - terrain.height(on.x, on.distance) > 4.0):
				late[0] = on.plane.forecast(on))
		# The first guess, from high up, is a little rough. The one close to the snow is what the player aims with.
		check_near(early.x, rider.x, 3.0, "slope %d: sideways from high up" % seed_value)
		check_near(early.y, rider.distance, 12.0, "slope %d: along the way from high up" % seed_value)
		check_near(late[0].x, rider.x, 1.0, "slope %d: sideways" % seed_value)
		check_near(late[0].y, rider.distance, 4.5, "slope %d: along the way" % seed_value)
		check_equal(late[0].z > 0.5, rider.plane.is_good_landing, "slope %d: good or not" % seed_value)


func test_wind_needs_steering_and_deep_snow_is_slow() -> void:
	var away: int = 0
	for seed_value: int in 8:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var planes: PlaneLine = PlaneLine.new(terrain)
		var rider: SlopeRider = _rider(planes, terrain, 30.0)
		_until(Phase.LAND, rider, planes, func(on: SlopeRider) -> float: return on.plane.wind if on.plane.is_falling() else 0.0)
		check(absf(terrain.off_middle(rider.x, rider.distance)) < Route.width(rider.distance), "slope %d: lands inside the valley" % seed_value)
		if not rider.plane.is_good_landing:
			away += 1
			for i: int in 60:
				rider.step(TICK)
			check(rider.forward_speed < 12.0 and not rider.has_crashed, "slope %d: slow, but goes on" % seed_value)
	check(away >= 6, "steering with the wind misses the ice (%d of 8)" % away)


func test_steering_hard_rolls_the_plane_once() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	for way: float in [-1.0, 1.0]:
		for kind: String in ["hold", "short", "late", "both"]:
			var planes: PlaneLine = PlaneLine.new(terrain)
			var rider: SlopeRider = _rider(planes, terrain, 30.0)
			var ways: Array[float] = []
			rider.plane.rolled.connect(func(to: float) -> void: ways.append(to))
			_until(Phase.JUMP, rider, planes, func(on: SlopeRider) -> float:
				var t: float = on.plane.time if on.plane.phase == Phase.FLY else 0.0
				match kind:
					"hold": return way if t > 1.0 else 0.0
					"short": return way * signf(sin(t * 6.0))
					"late": return way if t > 9.0 else 0.0
				return way if t > 3.0 and t < 5.0 else -way if t > 5.5 and t < 8.0 else 0.0)
			var expected: Array[float] = []
			match kind:
				"hold": expected = [way]
				"both": expected = [way, -way]
			check_equal(ways, expected, "%s to %d" % [kind, way])


func test_jumping_out_early() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	for ask: float in [1.0, 4.0]:
		var planes: PlaneLine = PlaneLine.new(terrain)
		var rider: SlopeRider = _rider(planes, terrain, 30.0)
		var out: Array[float] = []
		var level: Array[bool] = []
		var last: Array[float] = [0.0, 0.0]
		rider.plane.changed.connect(func(phase: Phase) -> void:
			if phase == Phase.JUMP:
				out.append(last[0])
				level.append(last[1] <= 0.0 or last[1] > PlaneRide.SPIN_SECONDS - 0.05))
		_until(Phase.JUMP, rider, planes, func(on: SlopeRider) -> float:
			last[0] = on.plane.time
			last[1] = on.plane.spin
			if on.plane.phase == Phase.FLY and on.plane.time > ask:
				on.plane.ask_jump()
			# The roll starts just before the question.
			return 1.0 if ask > 2.0 and on.plane.phase == Phase.FLY and on.plane.time > 2.8 and on.plane.time < 3.9 else 0.0)
		check(out.size() == 1 and out[0] >= PlaneRide.JUMP_AFTER and out[0] < 5.6, "asked after %.1f s, out after %.1f s" % [ask, out[0]])
		check(level[0], "never in the middle of a roll")


func test_climbing_in_from_the_air() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	for high: float in [4.0, 12.0, 40.0]:
		var planes: PlaneLine = PlaneLine.new(terrain)
		var at: Vector3 = planes.spot
		var rider: SlopeRider = _rider(planes, terrain, 30.0, 30.0)
		rider.grounded = false
		rider.y += high
		rider.climb = terrain.slope_forward(rider.x, rider.distance) * rider.forward_speed
		var most: float = 0.0
		for i: int in 60 * 3:
			var before: float = rider.y
			rider.step(TICK)
			if planes.step(rider):
				rider.board(planes.take())
			most = maxf(most, absf(rider.y - before))
		check_equal(rider.plane.is_on(), high < 20.0, "%.0f m above the plane" % high)
		check(most < 1.2, "without a jump in the picture (%.2f m)" % most)
		check_equal(planes.spot.z > at.z, true, "the next one waits further on")


func test_the_wings_have_room() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var planes: PlaneLine = PlaneLine.new(terrain)
	var at: Vector3 = planes.spot
	check(planes.blocks(at.x + 5.0, at.z + 40.0) and not planes.blocks(at.x + 5.0, at.z - 60.0), "no trees beside the run")
	var clear: int = 0
	for layout: ObstacleLayout in ObstacleLayout.solids():
		for n: int in 900:
			var spot: Vector4 = layout.spot(terrain, n)
			if absf(spot.z - at.z - 60.0) < 60.0 and not planes.blocks(spot.x, spot.z):
				check(absf(terrain.off_middle(spot.x, spot.z)) > 13.9, "%s %.1f m from the middle" % [layout.title, terrain.off_middle(spot.x, spot.z)])
				clear += 1
	check(clear > 5, "%d things beside it" % clear)


func test_an_avalanche_waits_for_the_landing() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
	var snow: Avalanche = Avalanche.new(terrain)
	rider.forward_speed = 30.0
	rider.board(Vector3(0.0, 0.0, 10.0))
	rider.distance = snow.next_start() + 100.0
	snow.step(TICK, rider)
	check(not snow.is_on() and snow.next_start() < Avalanche.FIRST + 500.0, "still to come")
	rider.distance = snow.next_start() + Avalanche.LATEST + 1.0
	snow.step(TICK, rider)
	check(not snow.is_on() and snow.next_start() > Avalanche.EVERY, "too late for this one")
	snow.left = 10.0
	snow.step(TICK, rider)
	check(not snow.is_on() and snow.escapes == 1, "climbing in is a way out")


func test_the_ghost_knows_how_it_flies() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var planes: PlaneLine = PlaneLine.new(terrain)
	var rider: SlopeRider = _rider(planes, terrain, 30.0)
	rider.elapsed = 0.0
	var track: GhostTrack = GhostTrack.new(7, &"timber", &"pip")
	var at: Dictionary = {}
	_until(Phase.LAND, rider, planes, _to_ice(terrain), func(on: SlopeRider) -> void:
		track.record(on, 0.0)
		if on.plane.time > 0.5 and on.plane.time < 0.52:
			at[on.plane.phase] = on.elapsed)
	track.finish(rider, 0.0)
	var again: GhostTrack = GhostTrack.from_save(JSON.parse_string(JSON.stringify(track.to_save())) as Dictionary)
	check(again != null, "the save is read again")
	if again == null:
		return
	check_equal(again.flight(0.5), GhostTrack.Flight.NONE, "on the snow")
	check_equal(again.flight(at[Phase.FLY]), GhostTrack.Flight.PLANE, "in the plane")
	check_equal(again.flight(at[Phase.JUMP]), GhostTrack.Flight.FLAT, "falling")
	check_equal(again.flight(at[Phase.CHUTE]), GhostTrack.Flight.CHUTE, "under the parachute")
