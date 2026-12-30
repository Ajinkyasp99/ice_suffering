extends TestCase

var _tuning: Tuning = load("res://data/slope_tuning.tres") as Tuning


func _rider(seed_value: int, speed: float = 0.0) -> SlopeRider:
	var rider: SlopeRider = SlopeRider.new(_tuning, SlopeTerrain.new(seed_value))
	rider.forward_speed = speed
	return rider


## Steps at a fixed speed, for tests about hills and steering only.
func _hold(rider: SlopeRider, speed: float, delta: float = TICK) -> void:
	rider.forward_speed = speed
	rider.step(delta)


func test_same_seed_same_slope() -> void:
	var a: SlopeTerrain = SlopeTerrain.new(5)
	var b: SlopeTerrain = SlopeTerrain.new(5)
	for i: int in 200:
		check_equal(a.height(i % 30 - 15.0, i * 37.0), b.height(i % 30 - 15.0, i * 37.0), "height %d" % i)


## height() has the waves written out for speed. It must stay the sum of the parts that the rest of the game asks for.
func test_height_is_the_sum_of_its_parts() -> void:
	var worst: float = 0.0
	for seed_value: int in [1, 5]:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		for i: int in 6000:
			var s: float = i * 3.7
			var x: float = terrain.path_x(s) + (i * 7 % 160) - 80.0
			var bump: float = terrain._kicker_height(x, s)
			var swell: float = 0.72 + 0.28 * sin(terrain._phase(2, s))
			var hills: float = swell * (6.4 * sin(terrain._phase(0, s)) + 3.6 * sin(terrain._phase(1, s))) + 0.7 * sin(x * 0.11 + terrain._phase(3, s))
			var sum: float = terrain.mountain(s) + hills + terrain.edge(x, s) - 0.7 * terrain.ice(x, s) + bump
			worst = maxf(worst, absf(terrain.height(x, s) - sum))
	check(worst < 0.0001, "height and its parts differ by %.6f m" % worst)


func test_ground_has_no_steps_except_jump_lips() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(5)
	var worst: float = 0.0
	for i: int in 40000:
		var s: float = i * 0.25
		var jump: Vector3 = terrain.kicker(floori(s / SlopeTerrain.KICKER_CELL))
		if s > jump.x + SlopeTerrain.KICKER_LENGTH - 1.0 and s < jump.x + SlopeTerrain.KICKER_LENGTH * 1.12 + 1.0:
			continue
		worst = maxf(worst, absf(terrain.height(terrain.path_x(s) + 3.0, s + 0.25) - terrain.height(terrain.path_x(s) + 3.0, s)))
	check(worst < 0.25, "largest step in 25 cm is %.3f m" % worst)


func test_never_below_the_snow() -> void:
	for delta: float in [TICK, 0.05, 0.25]:
		var terrain: SlopeTerrain = SlopeTerrain.new(9)
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		for i: int in roundi(120.0 / delta):
			rider.steer = sin(i * 0.03)
			_hold(rider, 64.0, delta)
			if rider.y < terrain.height(rider.x, rider.distance) - 0.001:
				check(false, "under the snow at %.0f m with step %.3f" % [rider.distance, delta])
				return
		check(true, "stayed above")


func test_airtime_share_and_length() -> void:
	for speed: float in [23.0, 27.0, 32.0]:
		var air: float = 0.0
		var longest: Array[float] = [0.0]
		var jumps: Array[int] = [0]
		for seed_value: int in 10:
			var rider: SlopeRider = _rider(seed_value)
			var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
			rider.landed.connect(func(_impact: float, seconds: float) -> void:
				longest[0] = maxf(longest[0], seconds)
				jumps[0] += 1 if seconds > 0.5 else 0)
			for i: int in 60 * 60:
				rider.steer = clampf((terrain.path_x(rider.distance + 25.0) - rider.x) / 6.0, -1.0, 1.0)
				_hold(rider, speed)
			air += rider.total_air_seconds
		print("     airtime at %.0f m/s: %.0f%% of the run, %.1f real jumps a minute, longest %.1f s" % [speed, air / 6.0, jumps[0] / 10.0, longest[0]])
		check(air / 600.0 > 0.1 and air / 600.0 < 0.6, "airborne %.0f%% of the time at %.0f m/s" % [air / 6.0, speed])
		check(longest[0] < 6.0, "longest flight %.1f s at %.0f m/s" % [longest[0], speed])


func test_hills_launch_at_any_frame_rate() -> void:
	for rate: float in [30.0, 60.0, 120.0]:
		var rider: SlopeRider = _rider(3)
		var launches: Array[int] = [0]
		rider.landed.connect(func(_impact: float, seconds: float) -> void: launches[0] += 1 if seconds > 0.4 else 0)
		for i: int in roundi(60.0 * rate):
			_hold(rider, 48.0, 1.0 / rate)
		check(launches[0] >= 8, "%d real jumps in a minute at %.0f steps a second" % [launches[0], rate])


func test_steering_is_quick_and_smooth() -> void:
	# Slow enough to stay on the snow, since steering in the air is softer on purpose.
	var rider: SlopeRider = _rider(2)
	rider.steer = 1.0
	var previous: float = 0.0
	var biggest: float = 0.0
	for i: int in 15:
		_hold(rider, 24.0)
		biggest = maxf(biggest, absf(rider.side_velocity - previous))
		previous = rider.side_velocity
	check(rider.side_velocity > 0.5 * _tuning.side_speed, "half of full side speed in 0.25 s (got %.1f)" % rider.side_velocity)
	check(biggest < 4.0, "no sudden sideways jerk (%.2f m/s in a tick)" % biggest)


func test_cannot_leave_the_slope() -> void:
	for side: float in [-1.0, 1.0]:
		var rider: SlopeRider = _rider(2)
		var furthest: float = 0.0
		for i: int in 60 * 60:
			rider.steer = side
			_hold(rider, 64.0)
			furthest = maxf(furthest, absf(rider.x - rider._terrain.path_x(rider.distance)) - Route.width(rider.distance))
		check(furthest < 3.6, "furthest beyond the edge of the valley: %.1f m" % furthest)


func test_dive_lands_sooner() -> void:
	var times: Array[float] = []
	for dive: bool in [false, true]:
		var rider: SlopeRider = _rider(2)
		# One step on the snow first, so that the hop adds to the climb of the hill, as in a ride.
		_hold(rider, 42.0)
		rider.hop()
		rider.diving = dive
		while not rider.grounded and rider.air_seconds < 10.0:
			_hold(rider, 42.0)
		times.append(rider.air_seconds)
	check(times[1] < times[0] * 0.75, "dive %.2f s, normal %.2f s" % [times[1], times[0]])


func test_speed_never_drops_below_the_start() -> void:
	for seed_value: int in 5:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		rider.start(1.0)
		var slowest: float = INF
		var hardest_loss: float = 0.0
		var before: float = 0.0
		for i: int in 60 * 120:
			rider.steer = clampf((terrain.path_x(rider.distance + 20.0) + 14.0 * sin(i * 0.004) - rider.x) / 5.0, -1.0, 1.0)
			before = rider.forward_speed
			rider.step(TICK)
			if i > roundi((_tuning.start_seconds + 0.5) / TICK):
				slowest = minf(slowest, rider.forward_speed)
				hardest_loss = maxf(hardest_loss, (before - rider.forward_speed) / TICK)
		check(slowest >= _tuning.cruise_speed - 0.5, "seed %d: slowest %.1f m/s over two minutes" % [seed_value, slowest])
		check(hardest_loss < 14.0, "seed %d: extra speed fades softly (%.1f m/s each second)" % [seed_value, hardest_loss])
		check(rider.forward_speed > _tuning.cruise_speed_late - 1.0, "seed %d: %.1f m/s at the end" % [seed_value, rider.forward_speed])


func test_obstacles_always_leave_a_way() -> void:
	for seed_value: int in 6:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var items: Array[Vector4] = []
		for layout: ObstacleLayout in ObstacleLayout.solids():
			var n: int = 0
			while layout.along(terrain, n) < 8000.0:
				items.append(layout.spot(terrain, n))
				n += 1
		items.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z < b.z)
		var from: int = 0
		var narrowest: float = INF
		for row: int in 800:
			# The widest free lane between the banks, over 24 m of the way.
			var at: float = row * 10.0
			var middle: float = terrain.path_x(at + 12.0)
			var edge: float = Route.width(at + 12.0)
			while from < items.size() and items[from].z < at:
				from += 1
			var walls: Array[Vector2] = [Vector2(-99.0, middle - edge), Vector2(middle + edge, 99.0)]
			var i: int = from
			while i < items.size() and items[i].z < at + 24.0:
				walls.append(Vector2(items[i].x - items[i].w, items[i].x + items[i].w))
				i += 1
			walls.sort()
			var right: float = middle - edge
			var widest: float = 0.0
			for wall: Vector2 in walls:
				widest = maxf(widest, wall.x - right)
				right = maxf(right, wall.y)
			narrowest = minf(narrowest, widest)
		check(narrowest > 6.0, "seed %d: narrowest way is %.1f m" % [seed_value, narrowest])


func test_start_is_gentle_and_speed_upgrades_help() -> void:
	var last: float = 0.0
	for power: float in [1.0, 1.2, 1.5]:
		var rider: SlopeRider = _rider(1)
		rider.start(power)
		check(rider.forward_speed <= 5.0, "rolls off at %.1f m/s" % rider.forward_speed)
		var before: float = rider.forward_speed
		var hardest: float = 0.0
		for i: int in roundi(_tuning.start_seconds / TICK):
			rider.step(TICK)
			hardest = maxf(hardest, rider.forward_speed - before)
			before = rider.forward_speed
		check(hardest / TICK < 24.0, "no push: at most %.1f m/s each second" % (hardest / TICK))
		check(rider.forward_speed > last + 1.0, "power %.1f reaches %.1f m/s" % [power, rider.forward_speed])
		last = rider.forward_speed


func test_coins_are_reachable_and_counted_once() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
	var coins: CoinLine = CoinLine.new(terrain)
	var events: Array[int] = [0]
	coins.collected.connect(func(_slot: int) -> void: events[0] += 1)
	while rider.distance < 6000.0:
		rider.steer = clampf((terrain.path_x(rider.distance + 20.0) - rider.x) / 5.0, -1.0, 1.0)
		_hold(rider, 45.0, 0.1)
		coins.step(rider)
	check_equal(events[0], coins.taken, "one event for each coin")
	check(coins.taken > 120, "%d coins in 6 km" % coins.taken)


func test_touch_steering() -> void:
	var input: SteerInput = SteerInput.new()
	input.tuning = _tuning
	input.press(0, Vector2(500, 900))
	input.drag(0, Vector2(575, 900), 1000.0)
	_settle(input)
	check_near(input.steer, SteerInput.shape(75.0 / (_tuning.steer_reach * 1000.0)), 0.01, "part of the reach")
	check(input.steer > 0.2 and input.steer < 0.45, "a small movement is a small turn (%.2f)" % input.steer)
	input.drag(0, Vector2(900, 900), 1000.0)
	_settle(input)
	check_near(input.steer, 1.0, 0.01, "clamped")
	input.drag(0, Vector2(900 - _tuning.steer_reach * 1000.0, 900), 1000.0)
	_settle(input)
	check_near(input.steer, 0.0, 0.01, "turning back reacts at once")
	input.drag(1, Vector2(0, 900), 1000.0)
	_settle(input)
	check_near(input.steer, 0.0, 0.01, "second finger ignored")
	input.release(0)
	_settle(input)
	check_equal(input.steer, 0.0, "fully straight 0.2 s after letting go")
	input.free()


func _settle(input: SteerInput) -> void:
	for i: int in 12:
		input._physics_process(TICK)


func test_a_thumb_that_steers_in_a_curve_does_not_flip() -> void:
	var input: SteerInput = SteerInput.new()
	input.tuning = _tuning
	var tricks: Array[int] = [0]
	input.hop_pressed.connect(func() -> void: tricks[0] += 1)
	input.dive_pressed.connect(func() -> void: tricks[0] += 1)
	input.press(0, Vector2(500, 900))
	for i: int in 240:
		var swing: float = sin(i * TAU / 80.0)
		input._process(TICK)
		input.drag(0, Vector2(500 + 220 * swing, 900 + 150 * swing * swing), 1000.0)
	check_equal(tricks[0], 0, "hops and dives while only steering")
	input.free()


func test_a_quick_pull_down_dives() -> void:
	var input: SteerInput = SteerInput.new()
	input.tuning = _tuning
	var dives: Array[int] = [0]
	input.dive_pressed.connect(func() -> void: dives[0] += 1)
	input.press(0, Vector2(500, 900))
	for i: int in 12:
		input._process(TICK)
		input.drag(0, Vector2(500, 900 + i * 22), 1000.0)
	check_equal(dives[0], 1, "dives from one pull")
	input.free()


func test_brake_slows_down_softly_and_speed_comes_back() -> void:
	for seed_value: int in 5:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		rider.start(1.0)
		_ride(rider, terrain, 10.0)
		var fast: float = rider.forward_speed
		rider.braking = true
		rider.diving = true
		var hardest: float = _ride(rider, terrain, 6.0)
		check(rider.forward_speed < _tuning.brake_speed + 3.0, "seed %d: brakes from %.1f to %.1f m/s" % [seed_value, fast, rider.forward_speed])
		check(rider.forward_speed >= _tuning.brake_speed - 0.01, "seed %d: never stops" % seed_value)
		check(hardest <= _tuning.brake_push * TICK + 0.01, "seed %d: no jolt (%.2f m/s in a tick)" % [seed_value, hardest])
		rider.braking = false
		rider.diving = false
		_ride(rider, terrain, 5.0)
		check(rider.forward_speed >= _tuning.cruise_speed - 0.5, "seed %d: back to %.1f m/s" % [seed_value, rider.forward_speed])


func test_brake_works_from_the_start_and_not_in_the_air() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(2)
	var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
	rider.start(1.0)
	rider.braking = true
	_ride(rider, terrain, 5.0)
	check(rider.forward_speed > _tuning.roll_speed and rider.forward_speed < _tuning.brake_speed + 3.0, "held from the start: %.1f m/s" % rider.forward_speed)
	rider = _rider(2, 25.0)
	rider.step(TICK)
	rider.hop()
	rider.braking = true
	var before: float = rider.forward_speed
	for i: int in 10:
		rider.step(TICK)
	check(not rider.grounded and before - rider.forward_speed < 1.0, "no brake in the air")


func test_pushing_goes_faster_softly_and_fades_back() -> void:
	for seed_value: int in 5:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		var other: SlopeRider = SlopeRider.new(_tuning, terrain)
		rider.start(1.0)
		other.start(1.0)
		_ride(rider, terrain, 12.0)
		_ride(other, terrain, 12.0)
		rider.sprinting = true
		var gained: float = 0.0
		var hardest: float = 0.0
		for i: int in roundi(5.0 / TICK):
			var before: float = rider.effort
			_ride(rider, terrain, TICK)
			_ride(other, terrain, TICK)
			hardest = maxf(hardest, rider.effort - before)
		gained = rider.distance - other.distance
		check(gained > 13.0, "seed %d: %.0f m further after 5 s of pushing" % [seed_value, gained])
		check(hardest <= _tuning.push_gain * TICK + 0.001, "seed %d: no jolt" % seed_value)
		rider.sprinting = false
		_ride(rider, terrain, 6.0)
		check_near(rider.effort, 0.0, 0.001, "seed %d: the extra speed is gone again" % seed_value)


func test_a_short_press_gives_one_push_and_the_brake_ends_it() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(2)
	var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
	rider.start(1.0)
	_ride(rider, terrain, 12.0)
	rider.push()
	var most: float = 0.0
	for i: int in roundi(4.0 / TICK):
		_ride(rider, terrain, TICK)
		most = maxf(most, rider.effort)
	check(most > 2.0 and most <= _tuning.push_speed, "one press adds %.1f m/s" % most)
	check(not rider.is_pushing() and rider.effort < 0.001, "and it fades")
	rider.sprinting = true
	_ride(rider, terrain, 2.0)
	rider.braking = true
	_ride(rider, terrain, 0.1)
	check_near(rider.effort, 0.0, 0.001, "the brake wins")


func test_push_up_and_hold_goes_faster_unless_it_was_a_flip() -> void:
	for flip: bool in [false, true]:
		var input: SteerInput = SteerInput.new()
		input.tuning = _tuning
		if flip:
			input.hop_pressed.connect(input.flick_was_a_flip)
		input.press(0, Vector2(500, 900))
		for i: int in 12:
			input._process(TICK)
			input.drag(0, Vector2(500, 900 - i * 22), 1000.0)
		for i: int in 60:
			input._process(TICK)
		input.drag(0, Vector2(505, 658), 1000.0)
		_settle(input)
		check_equal(input.sprinting, not flip, "faster while holding, flip %s" % flip)
		input.release(0)
		_settle(input)
		check(not input.sprinting, "letting go ends it")
		input.free()


## Follows the path. Returns the most speed lost in one step.
func _ride(rider: SlopeRider, terrain: SlopeTerrain, seconds: float) -> float:
	var hardest: float = 0.0
	for i: int in roundi(seconds / TICK):
		rider.steer = clampf((terrain.path_x(rider.distance + 20.0) - rider.x) / 5.0, -1.0, 1.0)
		var before: float = rider.forward_speed
		rider.step(TICK)
		hardest = maxf(hardest, before - rider.forward_speed)
	return hardest


func test_pull_down_and_hold_brakes_unless_it_was_a_flip() -> void:
	for flip: bool in [false, true]:
		var input: SteerInput = SteerInput.new()
		input.tuning = _tuning
		if flip:
			input.dive_pressed.connect(input.pull_was_a_flip)
		input.press(0, Vector2(500, 900))
		for i: int in 12:
			input._process(TICK)
			input.drag(0, Vector2(500, 900 + i * 22), 1000.0)
		_settle(input)
		check(input.diving, "the pull dives")
		check_equal(input.braking, not flip, "brake while holding, flip %s" % flip)
		input.release(0)
		_settle(input)
		check(not input.braking, "letting go ends it")
		input.free()


func test_steering_feels_the_same_on_snow_ice_and_air() -> void:
	var slowest: float = maxf(_tuning.ice_steer_response, maxf(_tuning.air_steer_response, _tuning.jet_steer_response))
	check(slowest < _tuning.steer_response * 1.6, "no surface is much slower than another")


func test_the_rider_stays_on_screen_where_the_player_steers() -> void:
	for half: float in [4.5, 7.0, 16.0]:
		var room: float = SlopeCamera.room(half)
		for way: float in [1.0, -1.0]:
			var x: float = 0.0
			var camera: float = 0.0
			for i: int in 60:
				var to: float = x + way * _tuning.side_speed * TICK
				camera = SlopeCamera.follow(camera, x, to, room)
				x = to
				check(absf(x - camera) <= room + 0.001, "never further out than the room")
			check((x - camera) * way > room * 0.8, "a long turn ends well off the middle (%.2f of %.2f m)" % [absf(x - camera), room])
			var held: float = x - camera
			for i: int in 300:
				camera = SlopeCamera.follow(camera, x, x, room)
			check_near(x - camera, held, 0.001, "and stays there after letting go")
			var resting: float = camera
			camera = SlopeCamera.follow(camera, x, x - way * room * 0.5, room)
			check_near(camera, resting, 0.001, "turning back moves the rider, not the camera")


func test_a_phone_keeps_the_rider_away_from_the_screen_edge() -> void:
	for half: float in [4.5, 7.0, 16.0]:
		check(SlopeCamera.room(half) / half <= 0.4, "well inside the screen (%.2f at %.1f m)" % [SlopeCamera.room(half) / half, half])


func test_the_camera_starts_to_follow_softly() -> void:
	var room: float = SlopeCamera.room(6.0)
	var x: float = 0.0
	var camera: float = 0.0
	var before: float = 0.0
	var worst: float = 0.0
	for i: int in 90:
		var to: float = x + 12.0 * TICK
		var now: float = SlopeCamera.follow(camera, x, to, room)
		worst = maxf(worst, absf((now - camera) - before))
		before = now - camera
		camera = now
		x = to
	check(worst < 12.0 * TICK * 0.35, "no jolt when the camera sets off (%.3f m in a tick)" % worst)


func test_flick_up_hops_once() -> void:
	var input: SteerInput = SteerInput.new()
	input.tuning = _tuning
	var hops: Array[int] = [0]
	input.hop_pressed.connect(func() -> void: hops[0] += 1)
	input.press(0, Vector2(500, 900))
	for i: int in 30:
		input._process(0.004)
		input.drag(0, Vector2(500, 900 - i * 12), 1000.0)
	check_equal(hops[0], 1, "hops from one flick")
	input.free()


func test_jetpack_flies_clear_of_the_snow_and_collects() -> void:
	for seed_value: int in 8:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		var coins: CoinLine = CoinLine.new(terrain)
		rider.forward_speed = 30.0
		rider.distance = 300.0 + seed_value * 130.0
		rider.x = terrain.path_x(rider.distance)
		rider.y = terrain.height(rider.x, rider.distance)
		rider.start_jet()
		coins.fill_sky(rider.distance, _tuning.jet_speed, _tuning.jet_seconds)
		var lowest: float = INF
		var seconds: float = 0.0
		var steepest: float = 0.0
		var last_climb: float = 0.0
		while rider.jet_left > 0.0:
			rider.steer = clampf((coins.sky_x(rider.distance + 14.0) - rider.x) / 4.0, -1.0, 1.0)
			rider.step(TICK)
			coins.step(rider)
			seconds += TICK
			steepest = maxf(steepest, absf(rider.climb - last_climb))
			last_climb = rider.climb
			if seconds > 1.6:
				lowest = minf(lowest, rider.y - terrain.height(rider.x, rider.distance))
		check_near(seconds, _tuning.jet_seconds, 0.05, "flight length")
		check(lowest > 2.5, "seed %d: at least %.1f m above the snow" % [seed_value, lowest])
		check(coins.taken >= 38, "seed %d: %d of %d sky coins" % [seed_value, coins.taken, CoinLine.SKY])
		check(steepest < 4.0, "no jerk (%.1f m/s in a tick)" % steepest)
		for i: int in 60 * 6:
			rider.step(TICK)
		check(rider.grounded or rider.air_seconds < 3.0, "comes back down")


func test_jetpacks_are_rare() -> void:
	for seed_value: int in 6:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		var jets: JetLine = JetLine.new(terrain)
		check(jets.spot.z >= 900.0 and jets.spot.z <= 1300.0, "first jetpack at %.0f m" % jets.spot.z)
		for i: int in 5:
			var before: float = jets.spot.z
			rider.distance = before + 1.0
			jets.step(rider)
			check(jets.spot.z - before >= 2200.0, "%.0f m between two jetpacks" % (jets.spot.z - before))


func test_flips_score_once_and_need_room() -> void:
	var rider: SlopeRider = _rider(2, 45.0)
	var flips: Flips = Flips.new(_tuning)
	check(not flips.start(1, rider), "no flip on the snow")
	rider.y += 14.0
	rider.climb = 6.0
	rider.grounded = false
	check(flips.start(1, rider), "flip in the air")
	check(not flips.start(-1, rider), "one at a time")
	for i: int in 60:
		_hold(rider, 45.0)
		flips.step(TICK, rider)
	check_equal(flips.count, 1, "one flip scored")
	var low: SlopeRider = _rider(2, 45.0)
	low.y += 0.3
	low.grounded = false
	check(not flips.start(1, low), "no flip just above the snow")


func test_big_jumps_flip_both_ways_by_themselves() -> void:
	var rider: SlopeRider = _rider(4)
	var flips: Flips = Flips.new(_tuning)
	var ways: Dictionary[int, int] = {1: 0, -1: 0}
	flips.started.connect(func(way: int) -> void: ways[way] += 1)
	for i: int in 60 * 60:
		_hold(rider, 50.0)
		flips.step(TICK, rider)
	check(ways[1] > 1 and ways[-1] > 1, "%d back flips and %d front flips in a minute" % [ways[1], ways[-1]])
	check_equal(flips.count, 0, "flips for show earn nothing")


func test_signs() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var signs: TrailSigns = TrailSigns.new(terrain)
	var all: Array[TrailSigns.Board] = signs.between(0.0, 6000.0)
	var seen: Dictionary[StringName, int] = {}
	for board: TrailSigns.Board in all:
		seen[board.kind] = seen.get(board.kind, 0) + 1
		check(terrain.ice(board.x, board.distance) < 0.01, "sign at %.0f m stands beside the ice" % board.distance)
	check_equal(seen.size(), 4, "kinds of sign: %s" % seen)
	check_equal(seen[&"jump"], 20, "one sign for each ramp")
	var pieces: int = 0
	for i: int in 60:
		pieces += signs.between(i * 100.0, (i + 1) * 100.0).size()
	check_equal(pieces, all.size(), "the same signs in short stretches")


func test_mountains_are_high() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var low: float = INF
	var high: float = -INF
	for i: int in 800:
		low = minf(low, terrain.mountain(i))
		high = maxf(high, terrain.mountain(i))
	check(high - low > 95.0, "%.0f m from valley to top" % (high - low))
	var down: float = 0.0
	var up: float = 0.0
	for i: int in 800:
		var rise: float = terrain.mountain(i + 1.0) - terrain.mountain(i)
		down = minf(down, rise)
		up = maxf(up, rise)
	check(rad_to_deg(atan(-down)) > 27.0, "%.0f degrees on the way down" % rad_to_deg(atan(-down)))
	check(rad_to_deg(atan(up)) > 13.0, "%.0f degrees on the way up" % rad_to_deg(atan(up)))


func test_the_drawn_mountains_match_the_rules() -> void:
	var code: String = FileAccess.get_file_as_string("res://vfx/shaders/land.gdshaderinc")
	check(code.contains("%.1f * sin(climb - %.2f * sin(climb));" % [SlopeTerrain.MOUNTAIN, SlopeTerrain.MOUNTAIN_LEAN]), "same height and lean in the shader")


func test_slow_motion_eases_and_rests() -> void:
	var slow: SlowTime = SlowTime.new()
	check(slow.ask(0.5, 0.5), "first moment")
	check(not slow.ask(0.5, 0.5), "a second one has to wait")
	var least: float = 1.0
	for i: int in 180:
		var before: float = slow.scale
		least = minf(least, slow.step(TICK))
		check(absf(slow.scale - before) < 0.09, "smooth change")
	check_near(least, 0.5, 0.01, "slowest")
	check_near(slow.scale, 1.0, 0.001, "back to normal")


func test_trees_and_stones_are_as_solid_as_they_look() -> void:
	# The same shapes as in track/scenery.gd.
	var meshes: Array[ArrayMesh] = [NatureKit.spruce(3, 7.4, 2.5, 11, 8), NatureKit.spruce(8, 8.4, 2.4, 12, 7), NatureKit.stones(1, Vector3(1.9, 1.9, 1.7)), NatureKit.stones(6, Vector3(2.1, 2.3, 1.9))]
	for i: int in 4:
		var box: AABB = meshes[i].get_aabb()
		var kind: ObstacleLayout = ObstacleLayout.solids()[i]
		var title: String = kind.title
		for size: float in [0.8, 1.25, 2.1]:
			var spot: Vector4 = Vector4(5.0, 3.0, 100.0, kind.radius * size)
			var drawn: float = box.size.x * 0.5 * size
			check(kind.touches(spot, 5.0, 3.0), "%s: middle" % title)
			check(kind.touches(spot, 5.0 + drawn * 0.75, 3.0), "%s at size %.1f: edge of what is drawn" % [title, size])
			check(not kind.touches(spot, 5.0 + drawn * 1.1 + 0.8, 3.0), "%s: beside it" % title)
			check(not kind.touches(spot, 5.0, 3.0 + box.end.y * size), "%s: flying over it" % title)


func test_every_coin_the_rider_touches_is_taken() -> void:
	var taken: int = 0
	var missed: int = 0
	for seed_value: int in 6:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		var coins: CoinLine = CoinLine.new(terrain)
		while rider.distance < 5000.0:
			var before: float = rider.distance
			rider.steer = clampf((terrain.path_x(rider.distance + 20.0) - rider.x) / 5.0, -1.0, 1.0)
			_hold(rider, 45.0)
			coins.step(rider)
			# Nothing may be left where the rider has just passed through.
			for spot: Vector4 in coins.spots:
				if spot.w > 0.0 and spot.z > before and spot.z <= rider.distance and absf(spot.x - rider.x) < 2.5 and rider.y - spot.y < 8.0 and spot.y - rider.y < 3.5:
					missed += 1
		taken += coins.taken
	check(taken > 1500, "%d coins taken" % taken)
	check_equal(missed, 0, "coins left behind, with %d taken" % taken)
