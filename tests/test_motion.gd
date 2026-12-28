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
