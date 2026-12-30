extends TestCase
## Nothing that is drawn may jump from one picture to the next.


func test_trail_lies_exactly_where_the_ride_went() -> void:
	var trail: TrailMap = TrailMap.new(Vector4(0.0, 0.0, 1.0, 0.0))
	var distance: float = 0.0
	var worst: float = 0.0
	for tick: int in 400:
		distance += 53.7 / 60.0
		trail.add(distance, Vector4(distance * 0.05, 1.0, 1.0, 0.0))
	for row: int in range(floori(distance) - 200, floori(distance)):
		worst = maxf(worst, absf(trail.at(row).x - row * 0.05))
	check(worst < 0.02, "a straight ride draws a straight trail (off by %.3f m)" % worst)


func test_trail_reports_when_it_has_new_rows() -> void:
	var trail: TrailMap = TrailMap.new(Vector4(0.0, 0.0, 1.0, 0.0))
	check(not trail.add(0.4, Vector4.ONE), "no new row yet")
	check(trail.add(1.1, Vector4.ONE), "a new row")


func test_flip_never_snaps_when_the_rider_lands_early() -> void:
	for cut: float in [0.3, 0.6, 0.8, 0.95]:
		for way: int in [1, -1]:
			var tuning: Tuning = Tuning.new()
			var rider: SlopeRider = SlopeRider.new(tuning, SlopeTerrain.new(7))
			var flips: Flips = Flips.new(tuning)
			rider.forward_speed = 50.0
			rider.grounded = false
			rider.y += 30.0
			check(flips.start(way, rider), "flip starts")
			var before: float = 0.0
			var worst: float = 0.0
			for tick: int in 240:
				rider.grounded = flips.part >= cut or rider.grounded
				flips.step(1.0 / 60.0, rider)
				for part: float in [0.0, 0.5, 1.0]:
					var turn: float = flips.view_turn(part)
					worst = maxf(worst, absf(angle_difference(before, turn)))
					before = turn
			check(worst < deg_to_rad(16.0), "landing at %d%% turns on smoothly (biggest jump %d degrees)" % [cut * 100, rad_to_deg(worst)])
			check_equal(before, 0.0, "and ends upright")


func test_lean_is_drawn_between_the_steps() -> void:
	var run: SlopeRun = (load("res://core/slope_run.tscn") as PackedScene).instantiate() as SlopeRun
	run._enter_tree()
	run.rider.side_velocity = 0.0
	run.remember()
	run.rider.side_velocity = 10.0
	run.blend(0.25)
	check_equal(run.view_side, 2.5, "a quarter of the way")
	run.free()


func test_pushes_are_hard_at_the_start_and_half_as_often_on_skis() -> void:
	var counts: Dictionary[bool, Array] = {}
	for skis: bool in [false, true]:
		var push: PushCycle = PushCycle.new()
		var early: int = 0
		var late: int = 0
		var was: bool = false
		for tick: int in 60 * 67:
			var elapsed: float = tick * TICK
			push.step(TICK, elapsed, skis, true)
			if push.planted() and not was:
				if elapsed < PushCycle.START_SECONDS:
					early += 1
				else:
					late += 1
			was = push.planted()
		counts[skis] = [early, late]
	check(counts[false][0] >= 6, "%d pushes at the start" % counts[false][0])
	check(counts[true][0] >= 3 and counts[true][0] < counts[false][0] - 1, "%d on skis at the start" % counts[true][0])
	check(counts[false][1] >= 14 and counts[false][1] <= 20, "%d in a minute later" % counts[false][1])
	check(counts[true][1] >= 7 and counts[true][1] <= 10, "%d on skis in a minute later" % counts[true][1])


func test_a_push_is_dropped_in_the_air() -> void:
	var push: PushCycle = PushCycle.new()
	for tick: int in 40:
		push.step(TICK, tick * TICK, false, true)
	check(push.part >= 0.0, "pushing")
	push.step(TICK, 1.0, false, false)
	check(push.part < 0.0 and not push.planted(), "dropped")


func test_a_push_moves_without_jumps() -> void:
	var push: PushCycle = PushCycle.new()
	var before: PushCycle.Pose = push.pose()
	var worst: float = 0.0
	for tick: int in 600:
		push.step(TICK, tick * TICK, false, true)
		var now: PushCycle.Pose = push.pose()
		worst = maxf(worst, now.hand.distance_to(before.hand))
		before = now
	check(worst < 0.1, "biggest step of a hand %.2f m" % worst)


func test_asking_for_speed_pushes_again_and_again() -> void:
	var push: PushCycle = PushCycle.new()
	var pushes: int = 0
	var was: bool = false
	for tick: int in 60 * 6:
		push.step(TICK, 30.0 + tick * TICK, true, true, true)
		if push.planted() and not was:
			pushes += 1
		was = push.planted()
	check(pushes >= 7, "%d pushes in 6 s, even on skis" % pushes)


func test_a_sharp_turn_puts_a_hand_down_and_a_soft_one_does_not() -> void:
	var moments: RiderMoments = RiderMoments.new()
	for tick: int in 60:
		moments.step(TICK, 0.5, true, false)
	check(moments.drag < 0.01, "a soft turn")
	var worst: float = 0.0
	for tick: int in 60:
		var before: float = moments.drag
		moments.step(TICK, -0.8, true, false)
		worst = maxf(worst, moments.drag - before)
	check(moments.drag > 0.95 and moments.side < 0.0, "left hand down")
	check(worst < 0.2, "it comes down softly (%.2f in a tick)" % worst)
	moments.step(TICK, 0.9, true, false)
	check(moments.side < 0.0, "the hand does not jump to the other side")
	for tick: int in 90:
		moments.step(TICK, 0.9, true, false)
	check(moments.drag > 0.95 and moments.side > 0.0, "then the right one")
	for tick: int in 60:
		moments.step(TICK, 0.9, false, false)
	check(moments.drag < 0.01, "up in the air")


func test_breath_is_quicker_after_pushing() -> void:
	var breaths: Array[int] = []
	for pushing: bool in [false, true]:
		var moments: RiderMoments = RiderMoments.new()
		var count: int = 0
		for tick: int in 60 * 10:
			count += int(moments.step(TICK, 0.0, true, pushing))
		breaths.append(count)
	check(breaths[0] >= 6 and breaths[0] <= 9, "%d breaths in 10 s" % breaths[0])
	check(breaths[1] >= 2 * breaths[0], "%d after pushing" % breaths[1])


func test_frost_and_shaking_are_rare_and_end() -> void:
	var moments: RiderMoments = RiderMoments.new()
	check(not moments.land(RiderMoments.ROUGH_IMPACT - 1.0, 1.0) and not moments.snow_on(0), "a normal landing does nothing")
	check(moments.land(RiderMoments.ROUGH_IMPACT, RiderMoments.BIG_AIR), "a very big one frosts")
	var most: float = 0.0
	var lots: int = 0
	for lot: int in RiderMoments.SNOW_LOTS:
		lots += int(moments.snow_on(lot))
	check_equal(lots, RiderMoments.SNOW_LOTS, "snow on the fur")
	for tick: int in 60 * 3:
		moments.step(TICK, 0.0, true, false)
		most = maxf(most, moments.shake())
	check(most > 0.99 and moments.shake() == 0.0, "one shake")
	check(not moments.snow_on(RiderMoments.SNOW_LOTS - 1), "and the snow is off")
	check(not moments.land(40.0, 5.0) and not moments.snow_on(0), "not again so soon")


func test_a_push_that_is_broken_off_fades_out() -> void:
	for ticks: int in [30, 36, 44, 52]:
		var push: PushCycle = PushCycle.new()
		for tick: int in ticks:
			push.step(TICK, tick * TICK, false, true)
		var before: Vector3 = push.pose().hand
		var worst: float = 0.0
		for tick: int in 60:
			push.step(TICK, 1.0, false, false)
			worst = maxf(worst, push.pose().hand.distance_to(before))
			before = push.pose().hand
		check(worst < 0.15, "the hand drifts back (%.2f m in a tick after %d)" % [worst, ticks])
		check(before.distance_to(PushCycle.new().pose().hand) < 0.01, "and ends in the glide")


func test_a_push_never_stops_in_the_middle() -> void:
	var push: PushCycle = PushCycle.new()
	push.part = 0.38
	var planted: Vector3 = push.pose().tip
	push.part = 0.39
	check(push.pose().tip.z > planted.z, "the sweep goes on from the plant")
	push.part = 0.69
	var sweeping: Vector3 = push.pose().hand
	push.part = 0.71
	check(push.pose().hand.distance_to(sweeping) > 0.0, "the hand does not wait")
	for step: int in 100:
		push.part = step / 100.0
		check(push.pose().tip.y >= 0.0, "the spike never goes through the ice")


func test_an_arm_reaches_its_place_and_the_elbow_never_jumps() -> void:
	var root: Node3D = Node3D.new()
	var model: CharacterModel = CharacterModel.new(root, Profile.shared().catalog.characters[0], &"board")
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var shoulder: Vector3 = model.arms[i].upper.position
		var before: Vector3 = Vector3.INF
		var worst: float = 0.0
		var off: float = 0.0
		# Every direction except straight up along the ear, in small steps.
		for step: int in 2000:
			var turn: float = step * 0.02
			var high: float = lerpf(-1.2, 0.9, step / 2000.0)
			var place: Vector3 = shoulder + Vector3(sin(turn) * cos(high), sin(high), -cos(turn) * cos(high)) * 0.62
			model.reach(i, place)
			off = maxf(off, model.grip(i, Transform3D.IDENTITY).distance_to(place))
			var elbow: Vector3 = model.arms[i].upper.transform * model.arms[i].lower.position
			if before != Vector3.INF:
				worst = maxf(worst, elbow.distance_to(before))
			before = elbow
		check(worst < 0.05, "arm %d: the elbow moves %.3f m for 0.012 m of the hand" % [i, worst])
		check(off < 0.03, "arm %d: the hand is %.3f m from its place" % [i, off])
	root.free()


func test_feet_stay_on_the_ride_when_the_body_moves() -> void:
	for kind: StringName in [&"sled", &"board", &"skis"]:
		var root: Node3D = Node3D.new()
		var model: CharacterModel = CharacterModel.new(root, Profile.shared().catalog.characters[0], kind)
		var worst: float = 0.0
		for step: int in 200:
			var place: Transform3D = Transform3D(Basis.IDENTITY, model.seat.body + Vector3(0, -0.12 * absf(sin(step * 0.1)), 0))
			model.body.rotation = Vector3(-0.3 + 0.2 * sin(step * 0.07), model.seat.sideways, 0.25 * sin(step * 0.05))
			for i: int in 2:
				model.step_on(i, model.to_body(place) * model.seat.feet[i], model.seat.knees)
				worst = maxf(worst, (place * model.body.transform * model.legs[i].foot()).distance_to(model.seat.feet[i].origin))
		check(worst < 0.04, "%s: a foot is %.3f m off the ride" % [kind, worst])
		root.free()


func test_a_tail_swings_the_same_at_any_frame_rate() -> void:
	var ends: Dictionary[int, Vector3] = {}
	for rate: int in [30, 60, 144]:
		var root: Node3D = Node3D.new()
		var links: Array[Node3D] = []
		var ways: Array[Vector3] = []
		for i: int in 4:
			links.append(ShapeKit.group(root if i == 0 else links[i - 1], Vector3.ZERO if i == 0 else Vector3(0, 0, 0.3)))
			ways.append(Vector3(0, 0, 0.3))
		var tail: Dangle = Dangle.new(links, ways, 120.0, 15.0, 0.40)
		var before: Vector3 = Vector3.INF
		var worst: float = 0.0
		for step: int in rate * 3:
			var clock: float = float(step) / rate
			root.position.x = 4.0 * sin(clock * 2.0)
			tail.step(1.0 / rate, root.transform, Vector3(0, -3, 9), Vector3.ZERO, Vector3.ZERO, 3.0, clock * 6.0)
			var tip: Vector3 = links[0].transform * links[1].transform * links[2].transform * links[3].transform * ways[3]
			if before != Vector3.INF:
				worst = maxf(worst, tip.distance_to(before) * rate)
			before = tip
		check(worst < 6.0, "%d pictures a second: the tip moves %.1f m/s at most" % [rate, worst])
		ends[rate] = before
		root.free()
	check(ends[30].distance_to(ends[144]) < 0.15, "30 and 144 pictures a second end %.2f m apart" % ends[30].distance_to(ends[144]))


func test_a_soft_value_starts_slowly_and_never_swings_past() -> void:
	for rate: int in [30, 60, 144]:
		var soft: SoftValue = SoftValue.new()
		var first: float = soft.follow(1.0, 16.0, 1.0 / rate)
		check(first < 0.12, "%d pictures a second: the first step is %.2f" % [rate, first])
		var most: float = 0.0
		for tick: int in rate / 2:
			most = maxf(most, soft.follow(1.0, 16.0, 1.0 / rate))
		check(most <= 1.0001 and soft.value > 0.98, "%d pictures a second: it arrives (%.3f)" % [rate, soft.value])


## Runs through a whole avalanche and gives every value of the fright at every step: [seconds, fright, wall is on].
func _live_through_an_avalanche(seen: Callable) -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(2)
	var rider: SlopeRider = SlopeRider.new(load("res://data/slope_tuning.tres") as Tuning, terrain)
	var wall: Avalanche = Avalanche.new(terrain)
	var fright: Fright = Fright.new()
	rider.distance = wall.next_start() - 5.0
	while not wall.is_on():
		rider.distance += 0.5
		rider.x = terrain.path_x(rider.distance)
		wall.step(TICK, rider)
	var time: float = 0.0
	while time < Avalanche.FRIGHT + Avalanche.SECONDS + 6.0:
		rider.forward_speed = rider.plain_cruise() * (1.0 + rider.hurry) + 6.0
		wall.step(TICK, rider)
		fright.step(TICK, wall)
		time += TICK
		seen.call(time, fright, wall)


func test_the_fright_goes_in_the_right_order() -> void:
	var first: Dictionary[String, float] = {}
	var over: Array[float] = []
	_live_through_an_avalanche(func(time: float, fright: Fright, wall: Avalanche) -> void:
		var values: Dictionary[String, float] = {"hear": fright.hear, "look": fright.look, "panic": fright.panic, "grab": fright.grab, "worn": fright.worn, "hurry": 0.0 if wall.is_fright() else 1.0}
		for name: String in values:
			if values[name] > 0.5 and not first.has(name):
				first[name] = time
		if not wall.is_on():
			over.assign([fright.look, fright.fear, fright.panic, fright.grab, fright.worn, fright.pair]))
	var order: Array[String] = ["hear", "look", "panic", "grab", "worn", "hurry"]
	for i: int in order.size() - 1:
		check(first.has(order[i]) and first.has(order[i + 1]) and first[order[i]] < first[order[i + 1]], "%s comes before %s: %s" % [order[i], order[i + 1], first])
	check_equal(over, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0] as Array[float], "everything is as before when it is over")


func test_the_fright_moves_without_jumps() -> void:
	var before: Array[float] = []
	var most: Array[float] = [0.0]
	_live_through_an_avalanche(func(_time: float, fright: Fright, _wall: Avalanche) -> void:
		var now: Array[float] = [fright.hear, fright.look, fright.fear, fright.panic, fright.grab, fright.worn, fright.pair]
		for i: int in before.size():
			most[0] = maxf(most[0], absf(now[i] - before[i]))
		before.assign(now))
	# About a tenth of a second of real time for the quickest move, which happens in slow motion.
	check(most[0] < 0.17, "the biggest step in one frame is %.3f" % most[0])


func test_the_goggles_stay_on_during_the_whole_chase() -> void:
	var off: Array[int] = [0]
	_live_through_an_avalanche(func(_time: float, fright: Fright, wall: Avalanche) -> void:
		if wall.is_on() and not wall.is_fright() and fright.worn < 1.0:
			off[0] += 1)
	check_equal(off[0], 0, "frames of the chase without goggles")
