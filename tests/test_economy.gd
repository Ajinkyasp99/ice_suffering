extends TestCase

const PATH: String = "user://test_save.json"


func _clean() -> SaveStore:
	for suffix: String in ["", ".new", ".backup"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)
	return SaveStore.new(PATH)


func _put(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_catalog() -> void:
	var rides: Array[RideDef] = Profile.new(_clean()).catalog.rides
	check_equal(rides.size(), 10, "rides")
	var kinds: Dictionary = {}
	for i: int in rides.size():
		kinds[rides[i].kind] = kinds.get(rides[i].kind, 0) + 1
		check(i == 0 or rides[i].price > rides[i - 1].price, "%s costs more than the one before" % rides[i].title)
	check_equal(rides[0].price, 0, "first ride is free")
	check_equal(rides[9].price, 20000, "most expensive ride")
	check_equal(kinds, {&"sled": 3, &"board": 4, &"skis": 3}, "kinds")


func test_buying_a_ride() -> void:
	var profile: Profile = Profile.new(_clean())
	check(not profile.buy_ride(&"drift"), "refused without money")
	check_equal(profile.coins, 0, "never below zero")
	profile.coins = 700
	check(profile.buy_ride(&"drift"), "bought")
	check_equal(profile.coins, 200, "paid once")
	check(not profile.buy_ride(&"drift"), "second purchase refused")
	check_equal(profile.coins, 200, "not charged twice")
	check_equal(profile.equipped, &"drift", "equipped")
	check(not profile.buy_ride(&"no_such_ride"), "unknown ride refused")
	check(not profile.equip(&"aurora"), "cannot equip a locked ride")
	check(profile.equip(&"timber"), "can go back")


func test_buying_characters() -> void:
	var profile: Profile = Profile.new(_clean())
	check_equal(profile.catalog.characters.size(), 11, "characters")
	for i: int in range(1, 11):
		check(profile.catalog.characters[i].price > profile.catalog.characters[i - 1].price, "%s costs more than the one before" % profile.catalog.characters[i].title)
	check_equal(profile.character_id, &"pip", "Pip is free")
	check(not profile.buy_character(&"bruno"), "refused without money")
	profile.coins = 1000
	check(profile.buy_character(&"bruno") and profile.coins == 200, "bought and paid once")
	check(not profile.buy_character(&"bruno") and profile.coins == 200, "not charged twice")
	check(not profile.wear_character(&"ember"), "cannot wear a locked character")
	check(profile.wear_character(&"pip"), "can go back")
	profile.wear_character(&"bruno")
	check_equal(Profile.new(SaveStore.new(PATH)).character_id, &"bruno", "kept after a restart")


func test_crash_ends_the_run_and_keeps_distance() -> void:
	var tuning: Tuning = load("res://data/slope_tuning.tres") as Tuning
	var rider: SlopeRider = SlopeRider.new(tuning, SlopeTerrain.new(7))
	rider.start(1.0)
	for i: int in 120:
		rider.step(TICK)
	var crashes: Array[int] = [0]
	rider.crashed.connect(func() -> void: crashes[0] += 1)
	var reached: float = rider.distance
	rider.crash()
	rider.crash()
	for i: int in 60:
		rider.step(TICK)
	check_equal(crashes[0], 1, "one crash event")
	check(rider.finished and rider.has_crashed, "run is over")
	check_equal(rider.distance, reached, "no distance after the crash")


func test_upgrades() -> void:
	var profile: Profile = Profile.new(_clean())
	profile.coins = 1_000_000
	var before: float = profile.strength(&"glide")
	var last_cost: int = 0
	for i: int in Upgrades.MAX_LEVEL:
		var cost: int = profile.upgrade_cost(&"glide")
		check(cost > last_cost, "each level costs more")
		last_cost = cost
		var had: int = profile.coins
		check(profile.buy_upgrade(&"glide"), "level %d" % (i + 1))
		check_equal(had - profile.coins, cost, "charged the shown price")
	check(profile.strength(&"glide") > before * 1.5, "stronger")
	var full: int = profile.coins
	check(not profile.buy_upgrade(&"glide") and profile.coins == full, "stops at the top level")
	check_equal(profile.level(&"launch"), 0, "other upgrades untouched")
	profile.buy_ride(&"drift")
	check_equal(profile.level(&"glide"), 0, "each ride has its own levels")
	profile.coins = profile.upgrade_cost(&"launch") - 1
	check(not profile.buy_upgrade(&"launch"), "refused one coin short")


func test_save_survives_restart() -> void:
	var store: SaveStore = _clean()
	var profile: Profile = Profile.new(store)
	profile.finish_run(812, 900)
	profile.buy_ride(&"drift")
	profile.buy_upgrade(&"income")
	var again: Profile = Profile.new(SaveStore.new(PATH))
	check_equal(again.coins, profile.coins, "coins")
	check_equal(again.best, 812, "best")
	check_equal(again.equipped, &"drift", "equipped")
	check_equal(again.level(&"income"), 1, "upgrade")


func test_damaged_saves() -> void:
	for damage: String in ["", "{", "not json", "[]", "null", "{\"version\":1}", "{\"version\":1,\"check\":\"x\",\"body\":\"{}\"}"]:
		var profile: Profile = Profile.new(_clean())
		profile.finish_run(100, 300)
		profile.finish_run(200, 50)
		_put(PATH, damage)
		var again: Profile = Profile.new(SaveStore.new(PATH))
		check_equal(again.coins, 300, "falls back to the save before, damage '%s'" % damage)
		again.finish_run(300, 10)
		check_equal(Profile.new(SaveStore.new(PATH)).coins, 310, "saves again after damage '%s'" % damage)
	var store: SaveStore = _clean()
	_put(PATH, "junk")
	_put(PATH + ".backup", "junk")
	check_equal(Profile.new(store).coins, 0, "starts fresh when nothing is usable")


func test_strange_values_are_cleaned() -> void:
	var store: SaveStore = _clean()
	store.write({"coins": -50, "best": 10, "equipped": "aurora", "owned": ["drift", "nope", "drift"], "levels": {"drift": [99, -4]}})
	var profile: Profile = Profile.new(store)
	check_equal(profile.coins, 0, "no negative money")
	check_equal(profile.equipped, &"timber", "cannot wear a ride that is not owned")
	check_equal(profile.owned, [&"timber", &"drift"] as Array[StringName], "owned list")
	check_equal(profile.levels[&"drift"], PackedInt32Array([10, 0, 0]), "levels")


func test_values_of_the_wrong_kind_are_dropped() -> void:
	var strange: Array = [[1], {"a": 1}, "many", null, true]
	for value: Variant in strange:
		_clean().write({
			"coins": value, "best": value, "runs": value, "equipped": value, "owned": ["drift"], "character": value,
			"characters": ["bruno"], "goals": value, "gift": value, "levels": value, "week": value, "week_best": value,
		})
		var profile: Profile = Profile.new(SaveStore.new(PATH))
		check_equal([profile.coins, profile.best, profile.runs], [0, 0, 0], "numbers from %s" % [value])
		check_equal(profile.owned, [&"timber", &"drift"] as Array[StringName], "rides are kept with %s" % [value])
		check_equal(profile.owned_characters, [&"pip", &"bruno"] as Array[StringName], "characters are kept with %s" % [value])
		check_equal(profile.level(Upgrades.KINDS[0], &"drift"), 0, "levels from %s" % [value])
		_clean().write({"owned": ["drift"], "levels": {"drift": value}})
		check_equal(Profile.new(SaveStore.new(PATH)).equipped, &"timber", "row of levels from %s" % [value])
		_clean().write({"owned": ["drift"], "levels": {"drift": [value, 2, 1]}})
		check_equal(Array(Profile.new(SaveStore.new(PATH)).levels.get(&"drift", PackedInt32Array())), [0, 2, 1], "one level from %s" % [value])


func test_first_purchase_within_three_runs() -> void:
	var worst: int = 0
	var line: String = ""
	for skill: float in [0.35, 0.7, 1.0]:
		var profile: Profile = Profile.new(_clean())
		var earned: int = 0
		for i: int in 3:
			var run: Dictionary = SlopeBot.play(profile, 7, skill, i)
			earned += run["earned"]
			if i == 0:
				line += "  skill %.2f: %d m, %.0f s, %d coins, %d money" % [skill, run["distance"], run["seconds"], run["coins"], run["earned"]]
		check(earned >= profile.upgrade_cost(&"launch"), "skill %.2f earned %d in 3 runs" % [skill, earned])
		worst = maxi(worst, earned)
	print("     first run:", line)


func test_progress_from_start_to_finish() -> void:
	var profile: Profile = Profile.new(_clean())
	var spent: int = 0
	var report: String = ""
	var runs: int = 0
	var minutes: float = 0.0
	while profile.owned.size() < profile.catalog.rides.size() and runs < 600:
		var run: Dictionary = SlopeBot.play(profile, 7, 0.6, runs)
		runs += 1
		minutes += (run["seconds"] + 6.0) / 60.0
		profile.reach_goals(run)
		profile.finish_run(int(run["distance"]), run["earned"])
		# Save for the next ride, but take upgrades that cost less than a quarter of it.
		var next: RideDef = profile.catalog.rides[profile.owned.size()]
		if profile.buy_ride(next.id):
			report += "\n       %-14s after %3d runs, %3.0f min, %5d m a run" % [next.title, runs, minutes, run["distance"]]
			continue
		for kind: StringName in Upgrades.KINDS:
			if profile.level(kind) < Upgrades.MAX_LEVEL and profile.upgrade_cost(kind) < next.price * 0.2:
				var cost: int = profile.upgrade_cost(kind)
				spent += cost if profile.buy_upgrade(kind) else 0
	print("     progress:", report)
	# Runs differ a lot in length, and one long run more or less changes their number, so the time says if it goes too quickly.
	check(runs <= 220 and minutes > 100.0, "all rides after %d runs, %.0f minutes" % [runs, minutes])
