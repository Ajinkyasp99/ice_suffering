extends TestCase
## Rush, power-ups, close calls, avalanches, the sky, goals, gifts, the slope of the week and settings.

const PATH: String = "user://test_features.json"

var _tuning: Tuning = load("res://data/slope_tuning.tres") as Tuning


func _clean() -> SaveStore:
	for suffix: String in ["", ".new", ".backup"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)
	return SaveStore.new(PATH)


func test_rush_fills_runs_and_ends() -> void:
	var rider: SlopeRider = SlopeRider.new(_tuning, SlopeTerrain.new(3))
	var rush: Rush = Rush.new()
	rush.add(0.6)
	check(not rush.is_on(), "not full yet")
	rush.add(0.6)
	check(rush.is_on() and rush.count == 1 and rush.fill == 0.0, "a full meter starts it")
	rush.add(0.9)
	check_equal(rush.fill, 0.0, "nothing is added while it runs")
	var plain: float = rider.cruise()
	var hardest: float = 0.0
	for i: int in 60 * 3:
		var before: float = rider.extra_speed
		rush.step(TICK, rider)
		hardest = maxf(hardest, (rider.extra_speed - before) / TICK)
	check_near(rider.cruise(), plain + Rush.SPEED, 0.01, "faster while it runs")
	check(hardest < 10.0, "speed comes softly (%.1f m/s each second)" % hardest)
	for i: int in 60 * 8:
		rush.step(TICK, rider)
	check(not rush.is_on() and rider.extra_speed == 0.0, "over, and the extra speed is gone")


func test_rush_never_breaks_the_speed_cap() -> void:
	var rider: SlopeRider = SlopeRider.new(_tuning, SlopeTerrain.new(3))
	rider.start(1.6 * 1.45)
	rider.extra_speed = Rush.SPEED
	for i: int in 60 * 130:
		rider.step(TICK)
		if rider.forward_speed > _tuning.speed_cap:
			check(false, "%.1f m/s" % rider.forward_speed)
			return
	check(true, "under the cap")


func test_close_calls_are_near_misses_only() -> void:
	for layout: ObstacleLayout in ObstacleLayout.solids():
		var item: Vector4 = Vector4(5.0, 0.0, 100.0, layout.radius)
		var edge: float = 5.0 + layout.radius + ObstacleLayout.RIDER_HALF_WIDTH
		check(layout.touches(item, edge - 0.05, 0.0), "%s: touching" % layout.title)
		check(layout.gap(item, edge + 0.5, 0.0) < ObstacleLayout.CLOSE and not layout.touches(item, edge + 0.5, 0.0), "%s: half a metre away is close" % layout.title)
		check(layout.gap(item, edge + 1.2, 0.0) > ObstacleLayout.CLOSE, "%s: further away is not" % layout.title)
		check_equal(layout.gap(item, 5.0, 50.0), INF, "%s: flying over is not" % layout.title)
		item.w = 0.0
		check_equal(layout.gap(item, 5.0, 0.0), INF, "%s: one that is gone is not" % layout.title)


func test_powers_are_taken_and_run_out() -> void:
	for seed_value: int in 5:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		var powers: Powers = Powers.new(terrain)
		var kinds: Dictionary[StringName, int] = {}
		powers.taken.connect(func(kind: StringName) -> void: kinds[kind] = kinds.get(kind, 0) + 1)
		for i: int in 12:
			rider.x = powers.spot.x
			rider.y = powers.spot.y
			rider.distance = powers.spot.z + 0.5
			powers.step(TICK, rider)
		check_equal(kinds.size(), 2, "seed %d: both kinds come (%s)" % [seed_value, kinds])
		rider.x = powers.spot.x + 12.0
		rider.distance = powers.spot.z + 0.5
		var had: int = kinds[&"magnet"] + kinds[&"shield"]
		powers.step(TICK, rider)
		check_equal(kinds[&"magnet"] + kinds[&"shield"], had, "one that is far to the side is missed")


func test_shield_saves_once() -> void:
	var powers: Powers = Powers.new(SlopeTerrain.new(1))
	var rider: SlopeRider = SlopeRider.new(_tuning, SlopeTerrain.new(1))
	check(not powers.take_hit(), "no shield, no help")
	powers.give(&"shield")
	check(powers.take_hit(), "saved")
	check(powers.take_hit(), "and safe for a moment")
	for i: int in 70:
		powers.step(TICK, rider)
	check(not powers.take_hit(), "then it is gone")


func test_magnet_pulls_coins_from_the_side() -> void:
	var got: Array[int] = [0, 0]
	for with: int in 2:
		var terrain: SlopeTerrain = SlopeTerrain.new(4)
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		var coins: CoinLine = CoinLine.new(terrain)
		coins.magnet = with == 1
		while rider.distance < 3000.0:
			rider.x = clampf(terrain.path_x(rider.distance) + 6.0, -22.0, 22.0)
			rider.y = terrain.height(rider.x, rider.distance)
			rider.distance += 0.8
			coins.step(rider)
		got[with] = coins.taken
	check(got[1] > got[0] * 3, "%d coins with it and %d without" % [got[1], got[0]])


func test_double_coins() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(4)
	var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
	var coins: CoinLine = CoinLine.new(terrain)
	var events: Array[int] = [0]
	coins.collected.connect(func(_slot: int) -> void: events[0] += 1)
	coins.worth = 2
	while rider.distance < 1000.0:
		rider.x = terrain.path_x(rider.distance)
		rider.y = terrain.height(rider.x, rider.distance)
		rider.distance += 0.8
		coins.step(rider)
	check(events[0] > 0 and coins.taken == events[0] * 2, "%d coins count as %d" % [events[0], coins.taken])


## Rides along the ice to the next avalanche, and returns the rider and the wall just after it started.
func _meet_avalanche(seed_value: int) -> Array:
	var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
	var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
	var wall: Avalanche = Avalanche.new(terrain)
	rider.distance = wall.next_start() - 5.0
	for i: int in 60 * 60:
		if wall.is_on():
			break
		rider.distance += 30.0 * TICK
		rider.x = terrain.path_x(rider.distance)
		wall.step(TICK, rider)
	return [rider, wall, terrain]


func test_avalanche_catches_only_the_slow() -> void:
	for extra: float in [0.0, 6.0]:
		var met: Array = _meet_avalanche(2)
		var rider: SlopeRider = met[0]
		var wall: Avalanche = met[1]
		var seen: Array[String] = []
		wall.escaped.connect(func() -> void: seen.append("escaped"))
		wall.caught.connect(func() -> void: seen.append("caught"))
		for i: int in roundi((Avalanche.FRIGHT + Avalanche.SECONDS + 4.0) / TICK):
			rider.forward_speed = rider.plain_cruise() * (1.0 + rider.hurry) + extra
			wall.step(TICK, rider)
		check_equal(seen, ["caught" if extra == 0.0 else "escaped"] as Array[String], "%.0f m/s above the cruising speed" % extra)


## However the rider rides, the wall moves on down the slope, and never hangs at one distance as if tied to the rider.
func test_avalanche_moves_on_its_own() -> void:
	for extra: float in [3.0, 6.0, 12.0]:
		var met: Array = _meet_avalanche(2)
		var rider: SlopeRider = met[0]
		var wall: Avalanche = met[1]
		var least: float = INF
		var most: float = -INF
		var slowest: float = INF
		for i: int in roundi((Avalanche.FRIGHT + Avalanche.SECONDS - 1.0) / TICK):
			rider.forward_speed = rider.plain_cruise() * (1.0 + rider.hurry) + extra
			rider.distance += rider.forward_speed * TICK
			var before: float = rider.distance - rider.forward_speed * TICK - wall.gap
			wall.step(TICK, rider)
			slowest = minf(slowest, (rider.distance - wall.gap - before) / TICK)
			if i > 15.0 / TICK:
				least = minf(least, wall.gap)
				most = maxf(most, wall.gap)
		check(wall.is_on(), "%.0f m/s above cruising: still there" % extra)
		check(slowest > 10.0, "%.0f m/s above cruising: always moves down, slowest %.1f m/s" % [extra, slowest])
		check(most - least > 8.0, "%.0f m/s above cruising: comes closer and falls back, %.1f to %.1f m" % [extra, least, most])
		check(most < 100.0, "%.0f m/s above cruising: stays a threat, %.1f m" % [extra, most])


func test_avalanche_rolls_over_a_fallen_rider() -> void:
	var met: Array = _meet_avalanche(2)
	var rider: SlopeRider = met[0]
	var wall: Avalanche = met[1]
	var seen: Array[String] = []
	wall.escaped.connect(func() -> void: seen.append("escaped"))
	wall.caught.connect(func() -> void: seen.append("caught"))
	for i: int in roundi((Avalanche.FRIGHT + 3.0) / TICK):
		rider.forward_speed = rider.plain_cruise() * (1.0 + rider.hurry) + 6.0
		wall.step(TICK, rider)
	rider.crash()
	rider.forward_speed = 0.0
	var before: float = wall.gap
	check(before > 25.0, "it is still far behind, %.0f m" % before)
	var ticks: int = 0
	while wall.is_on() and ticks < 600:
		wall.step(TICK, rider)
		check(wall.gap < before, "it comes closer all the time")
		before = wall.gap
		ticks += 1
	check_equal(seen, ["caught"] as Array[String], "it reaches the rider")
	check(ticks * TICK < 2.5, "soon, after %.1f s" % (ticks * TICK))


func test_avalanche_stays_between_the_rock_walls() -> void:
	var middle: float = Route.middle(1, 1)
	for ahead: float in [-Route.HALVES[1], 0.0, Route.HALVES[1]]:
		var width: float = Route.width(middle + ahead)
		check_near(Route.wall(middle + ahead), 1.0, 0.001, "rock walls stand here")
		for size: float in [0.2, 4.0, AvalancheView.BIGGEST]:
			var before: float = -INF
			for i: int in 41:
				var off: float = AvalancheView.squeeze((i - 20) * 3.0, size, width, 1.0)
				check(absf(off) + size <= width + AvalancheView.ROCK + 0.001, "a puff of %.1f m is not in the rock, %.1f m" % [size, off])
				check(off >= before - 0.001, "from wall to wall, in the same order")
				before = off
	check_near(AvalancheView.squeeze(40.0, 9.0, Route.OPEN, 0.0), 40.0, 0.001, "wide in the open valley")


func test_avalanche_starts_where_it_can_be_seen() -> void:
	for seed_value: int in 12:
		var met: Array = _meet_avalanche(seed_value)
		var rider: SlopeRider = met[0]
		var wall: Avalanche = met[1]
		var terrain: SlopeTerrain = met[2]
		check(wall.is_on(), "slope %d has an avalanche" % seed_value)
		check(rider.distance < Avalanche.FIRST + Avalanche.SPREAD + 250.0, "slope %d: it does not wait long, %.0f m" % [seed_value, rider.distance])
		check(terrain.mountain(rider.distance) < terrain.mountain(rider.distance - 40.0), "slope %d: it comes down a hill" % seed_value)
		for cell: int in 40:
			var jump: Vector3 = terrain.kicker(cell)
			var ahead: float = jump.x - rider.distance
			check(jump.z <= 0.0 or ahead < -SlopeTerrain.KICKER_LENGTH or ahead > 90.0, "slope %d: no ramp %.0f m ahead" % [seed_value, ahead])


func test_avalanche_waits_for_a_rider_in_the_air() -> void:
	var met: Array = _meet_avalanche(3)
	var place: float = (met[0] as SlopeRider).distance
	var terrain: SlopeTerrain = met[2]
	var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
	var wall: Avalanche = Avalanche.new(terrain)
	rider.distance = place
	rider.grounded = false
	wall.step(TICK, rider)
	check(not wall.is_on(), "not in the air")
	rider.grounded = true
	wall.step(TICK, rider)
	check(wall.is_on(), "but right after landing")


func test_the_fright_is_safe_and_then_the_rider_hurries() -> void:
	var met: Array = _meet_avalanche(2)
	var rider: SlopeRider = met[0]
	var wall: Avalanche = met[1]
	check(wall.is_fright() and wall.is_safe(), "it begins with the fright")
	var before: float = -1.0
	var ticks: int = 0
	while wall.is_fright() and ticks < 1000:
		check(wall.fright_part() > before, "the fright goes on")
		before = wall.fright_part()
		check_near(wall.gap, Avalanche.START_GAP, 0.001, "the wall keeps its distance")
		check_near(rider.hurry, 0.0, 0.001, "no hurry yet")
		wall.step(TICK, rider)
		ticks += 1
	check_near(ticks * TICK, Avalanche.FRIGHT, 0.05, "seconds of fright")
	check(wall.is_safe(), "still safe while the camera comes back")
	for i: int in 120:
		rider.forward_speed = 60.0
		wall.step(TICK, rider)
	check(not wall.is_safe(), "and then it counts")
	check_near(rider.hurry, Avalanche.HURRY, 0.001, "faster by this share")
	while wall.is_on():
		wall.step(TICK, rider)
	for i: int in 240:
		wall.step(TICK, rider)
	check_near(rider.hurry, 0.0, 0.001, "calm again after the escape")


func test_hurry_is_felt_in_the_speed() -> void:
	var speeds: Array[float] = []
	for hurry: float in [0.0, Avalanche.HURRY]:
		var rider: SlopeRider = SlopeRider.new(_tuning, SlopeTerrain.new(2))
		rider.elapsed = 200.0
		rider.hurry = hurry
		speeds.append(rider.cruise())
		rider.extra_speed = 100.0
		check_near(rider.cruise(), _tuning.speed_cap * (1.0 + hurry), 0.01, "highest speed")
	check_near(speeds[1] / speeds[0], 1.0 + Avalanche.HURRY, 0.01, "cruising speed")


func test_the_ride_finds_the_ice_in_a_fright() -> void:
	var met: Array = _meet_avalanche(5)
	var wall: Avalanche = met[1]
	var terrain: SlopeTerrain = met[2]
	var from: SlopeRider = met[0]
	for side: float in [-1.0, 1.0]:
		var rider: SlopeRider = SlopeRider.new(_tuning, terrain)
		rider.distance = from.distance
		rider.x = clampf(terrain.path_x(rider.distance) + side * 14.0, -24.0, 24.0)
		rider.y = terrain.height(rider.x, rider.distance)
		rider.start(1.0)
		rider.elapsed = 100.0
		rider.forward_speed = 32.0
		var off: float = absf(rider.x - terrain.path_x(rider.distance))
		for i: int in roundi(Avalanche.FRIGHT / TICK):
			rider.steer = wall.guide(rider)
			rider.step(TICK)
		check(absf(rider.x - terrain.path_x(rider.distance)) < minf(off, 5.0), "%.1f m from the ice, before it was %.1f" % [absf(rider.x - terrain.path_x(rider.distance)), off])


func test_avalanche_is_a_fair_threat() -> void:
	var line: String = ""
	for skill: float in [0.35, 0.7, 1.0]:
		var chases: int = 0
		var caught: int = 0
		for seed_value: int in 14:
			var run: Dictionary = SlopeBot.play(Profile.new(_clean()), seed_value, skill, 1)
			chases += run["chases"]
			caught += int(run["caught"])
		line += "  skill %.2f: caught in %d of %d" % [skill, caught, chases]
		check(caught <= chases * 0.34, "skill %.2f: %d of %d chases end the run" % [skill, caught, chases])
	print("     avalanches:", line)


func test_the_light_changes_softly() -> void:
	var worst: float = 0.0
	var before: SkyMood = SkyMood.at(0.0)
	var nights: int = 0
	var storms: int = 0
	for metre: int in 12000:
		var now: SkyMood = SkyMood.at(metre)
		worst = maxf(worst, maxf(absf(now.tint.r - before.tint.r), maxf(absf(now.night - before.night), absf(now.storm - before.storm))))
		nights += int(now.night > 0.9)
		storms += int(now.storm > 0.9)
		before = now
	check(worst < 0.01, "largest change in a metre is %.4f" % worst)
	check(nights > 1500 and storms > 1500, "night for %d m and storm for %d m of 12 km" % [nights, storms])
	check_equal(SkyMood.at(0.0).tint, Color.WHITE, "a ride starts in daylight")
	check_equal(SkyMood.at(1499.0).tint, Color.WHITE, "for the whole first stretch")


func test_goals_pay_once_and_go_on() -> void:
	var profile: Profile = Profile.new(_clean())
	check_equal(profile.goals.active.size(), 3, "three at a time")
	var first: Goals.Goal = profile.goals.active[0]
	var stats: Dictionary = {"flips": first.target() - 1}
	check(profile.reach_goals(stats).is_empty(), "not done yet")
	check_equal(first.have, first.target() - 1, "the best run is remembered")
	check(profile.reach_goals({"flips": 1}).is_empty(), "single runs do not add up")
	var done: Array[Goals.Goal] = profile.reach_goals({"flips": first.target()})
	check(done.size() == 1 and done[0] == first and profile.coins == first.pay(), "paid once")
	check(profile.goals.active.size() == 3 and not first in profile.goals.active, "a new one took its place")
	profile.finish_run(10, 0)
	var again: Profile = Profile.new(SaveStore.new(PATH))
	check_equal(again.goals.save(), profile.goals.save(), "kept after a restart")


func test_goals_that_add_up() -> void:
	var goals: Goals = Goals.new()
	var total: Goals.Goal = goals.active[2]
	check(not total.kind()["run"], "the third goal adds up")
	goals.finish_run({"distance": 1200})
	goals.finish_run({"distance": 1300})
	check_equal(total.have, 2500, "two runs together")


func test_goals_never_run_out_and_stay_possible() -> void:
	var goals: Goals = Goals.new()
	var everything: Dictionary = {"flips": 9999, "coins": 9999, "distance": 999999, "close": 9999, "rushes": 9999, "air": 9999}
	for i: int in 100:
		check_equal(goals.finish_run(everything).size(), 3, "three done at once")
	for goal: Goals.Goal in goals.active:
		check(goal.target() <= int(goal.kind()["most"]) and goal.pay() <= Goals.MOST_PAY, "%s for %d" % [goal.text(), goal.pay()])


func test_damaged_goals_are_repaired() -> void:
	for saved: Variant in [null, 5, [], {}, {"active": 3}, {"active": [1, "x", [1], ["a", "b"], [2, 99999999], [2, 1], [-4, -4]], "next": "z"}]:
		var goals: Goals = Goals.new(saved)
		var numbers: Dictionary = {}
		for goal: Goals.Goal in goals.active:
			numbers[goal.number] = true
			check(goal.have >= 0 and goal.have < goal.target(), "progress makes sense for %s" % [saved])
		check_equal(numbers.size(), 3, "three different goals from %s" % [saved])


func test_gifts_once_a_day() -> void:
	var profile: Profile = Profile.new(_clean())
	check_equal(profile.open_gift(20000), 40, "first gift")
	check_equal(profile.open_gift(20000), 0, "only one a day")
	check_equal(profile.open_gift(19999), 0, "not for yesterday either")
	check_equal(profile.open_gift(20005), 60, "a missed day loses nothing")
	for i: int in 5:
		profile.open_gift(20006 + i)
	check_equal(profile.coins, 870, "a full row")
	check_equal(profile.gift.place(), 0, "starts again")
	var again: Profile = Profile.new(SaveStore.new(PATH))
	check(again.coins == 870 and not again.gift.is_ready(20010) and again.gift.is_ready(20011), "kept after a restart")
	again.gift.last_day = 30000
	check(again.gift.is_ready(20011), "a clock that was wrong does not lock the gifts")


func test_the_slope_of_the_week() -> void:
	# 2026-12-28 is a Monday.
	var monday: float = 1798416000.0
	check_equal(Weekly.slope_seed(monday), Weekly.slope_seed(monday + 6.9 * Weekly.DAY), "the same until Sunday night")
	check_equal(Weekly.slope_seed(monday + 7.0 * Weekly.DAY), Weekly.slope_seed(monday) + 1, "a new one on Monday")
	check_equal(Weekly.number(monday - 1.0), Weekly.number(monday) - 1, "Sunday belongs to the old week")
	check_equal(Weekly.days_left(monday), 7, "seven days on Monday")
	check_equal(Weekly.days_left(monday + 6.5 * Weekly.DAY), 1, "one on Sunday")
	var profile: Profile = Profile.new(_clean())
	profile.finish_run(900, 0)
	check(profile.finish_run(500, 0, true), "a best of its own")
	check(not profile.finish_run(400, 0, true), "that has to be beaten")
	check(profile.best == 900 and profile.best_of_week() == 500, "both are kept")
	check_equal(profile.best_of_week(Weekly.number() + 1), 0, "and it starts again next week")


func test_settings_are_kept_and_checked() -> void:
	Settings.path = "user://test_settings.cfg"
	var file: ConfigFile = ConfigFile.new()
	file.set_value("steering", "turn", 40.0)
	file.set_value("feel", "music", "loud")
	file.set_value("picture", "choice", 77)
	file.save(Settings.path)
	Settings.ready()
	check(Settings.turn == Settings.MOST_TURN and Settings.music and Settings.picture == Settings.Picture.SHARPER, "strange values are cleaned")
	Settings.turn = 0.8
	Settings.calm = true
	Settings.save()
	Settings.path = "user://test_settings.cfg"
	Settings.turn = 1.0
	Settings.calm = false
	Settings.ready()
	check(is_equal_approx(Settings.turn, 0.8) and Settings.calm, "kept after a restart")
	DirAccess.remove_absolute("user://test_settings.cfg")
	Settings.path = "user://test_settings.cfg"
	Settings.ready()


func test_turn_strength_changes_the_finger_travel() -> void:
	Settings.path = "user://test_settings.cfg"
	Settings.ready()
	var found: Array[float] = []
	for strength: float in [0.6, 1.0, 1.4]:
		Settings.turn = strength
		var input: SteerInput = SteerInput.new()
		input.tuning = _tuning
		input.press(0, Vector2(500, 900))
		input.drag(0, Vector2(580, 900), 1000.0)
		for i: int in 12:
			input._physics_process(TICK)
		found.append(input.steer)
		input.free()
	Settings.turn = 1.0
	check(found[0] < found[1] - 0.05 and found[1] < found[2] - 0.05, "calm %.2f, normal %.2f, quick %.2f" % [found[0], found[1], found[2]])


func test_no_flips_for_show_with_less_motion() -> void:
	var rider: SlopeRider = SlopeRider.new(_tuning, SlopeTerrain.new(4))
	var flips: Flips = Flips.new(_tuning)
	flips.show = false
	var started: Array[int] = [0]
	flips.started.connect(func(_way: int) -> void: started[0] += 1)
	for i: int in 60 * 40:
		rider.forward_speed = 50.0
		rider.step(TICK)
		flips.step(TICK, rider)
	check_equal(started[0], 0, "flips by themselves")
