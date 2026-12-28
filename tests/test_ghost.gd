extends TestCase
## The ghost of the best run: recording, playing back, saving, and which run is kept.

const PATH: String = "user://test_ghost.json"

var _tuning: Tuning = load("res://data/slope_tuning.tres") as Tuning


func _clean() -> SaveStore:
	for part: String in ["", "_ghost", "_ghost_week"]:
		for suffix: String in ["", ".new", ".backup"]:
			var path: String = PATH.get_basename() + part + ".json" + suffix
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
	return SaveStore.new(PATH)


## Rides for some seconds. "seen" gets the place after every step.
func _ride(seconds: float, power: float = 1.0, slope: int = 7, seen: Array[Vector3] = []) -> GhostTrack:
	var rider: SlopeRider = SlopeRider.new(_tuning, SlopeTerrain.new(slope))
	var flips: Flips = Flips.new(_tuning)
	var track: GhostTrack = GhostTrack.new(slope, &"timber", &"pip")
	rider.start(power)
	track.record(rider, 0.0)
	for i: int in roundi(seconds * 60.0):
		rider.steer = sin(i * 0.02)
		rider.step(TICK)
		flips.step(TICK, rider)
		track.record(rider, flips.view_turn(1.0))
		seen.append(Vector3(rider.x, rider.y, rider.distance))
	track.finish(rider, 0.0)
	return track


func test_the_ghost_is_where_the_run_was() -> void:
	var seen: Array[Vector3] = []
	var track: GhostTrack = _ride(40.0, 1.3, 7, seen)
	var worst: float = 0.0
	var height: float = 0.0
	for i: int in seen.size():
		var off: Vector3 = track.place((i + 1) * TICK) - seen[i]
		worst = maxf(worst, maxf(absf(off.x), absf(off.z)))
		height += absf(off.y) / seen.size()
	check(worst < 0.05, "at most %.3f m away on the slope" % worst)
	# Ten places a second round off a hard landing, so only the average counts here.
	check(height < 0.05, "%.3f m too high or low on average" % height)
	check_equal(track.distance, int(seen[-1].z), "its distance")
	check_near(track.seconds(), 40.0, 0.11, "its time")
	check_near(track.stride(20.0).z / GhostTrack.STEP, (track.place(20.1).z - track.place(20.0).z) / 0.1, 0.5, "its speed")
	check(track.stride(500.0) == Vector3.ZERO, "stands still at the end")


func test_the_ghost_moves_smoothly() -> void:
	var track: GhostTrack = _ride(30.0)
	var hardest: float = 0.0
	for i: int in range(60 * 5, 60 * 29):
		var before: float = track.place((i - 1) * TICK).z
		var now: float = track.place(i * TICK).z
		var after: float = track.place((i + 1) * TICK).z
		hardest = maxf(hardest, absf(after - 2.0 * now + before))
	check(hardest < 0.05, "from one picture to the next the step changes by %.3f m" % hardest)


func test_before_the_start_and_after_the_end() -> void:
	var track: GhostTrack = _ride(5.0)
	check_equal(track.place(-1.0), track.place(0.0), "waits at the start")
	check_equal(track.place(500.0), track.place(track.seconds()), "stays at the end")
	var empty: GhostTrack = GhostTrack.new(7, &"timber", &"pip")
	check(empty.place(3.0) == Vector3.ZERO and empty.seconds() == 0.0, "an empty one does no harm")


func test_flips_turn_the_short_way() -> void:
	var rider: SlopeRider = SlopeRider.new(_tuning, SlopeTerrain.new(7))
	var track: GhostTrack = GhostTrack.new(7, &"timber", &"pip")
	for i: int in 121:
		rider.elapsed = i * TICK
		track.record(rider, TAU * i / 60.0 if i <= 60 else 0.0)
	var most: float = 0.0
	for i: int in 119:
		most = maxf(most, absf(angle_difference(track.turn(i * TICK), track.turn((i + 1) * TICK))))
	check(most < 0.3, "never jumps (%.2f rad)" % most)
	check_near(absf(angle_difference(track.turn(0.5), PI)), 0.0, 0.1, "upside down in the middle")


func test_a_ghost_survives_saving() -> void:
	var track: GhostTrack = _ride(20.0)
	track.crashed = true
	var again: GhostTrack = GhostTrack.from_save(JSON.parse_string(JSON.stringify(track.to_save())) as Dictionary)
	check(again != null, "can be read")
	if again == null:
		return
	check(again.distance == track.distance and again.slope_seed == 7 and again.ride == &"timber" and again.character == &"pip" and again.crashed, "what it was")
	var worst: float = 0.0
	for i: int in 200:
		worst = maxf(worst, again.place(i * 0.1).distance_to(track.place(i * 0.1)))
	check(worst < 0.02, "where it was (%.3f m)" % worst)


func test_damaged_ghosts_are_refused() -> void:
	var good: Dictionary = _ride(5.0).to_save()
	for change: Array in [["places", 5], ["places", ""], ["places", "%%%"], ["places", "AAAA"], ["distance", "far"], ["distance", -4], ["seed", null], ["shape", "round"], ["ride", 3], ["character", []]]:
		var bad: Dictionary = good.duplicate()
		bad[change[0]] = change[1]
		check(GhostTrack.from_save(bad) == null, "%s = %s" % change)
	check(GhostTrack.from_save({}) == null, "nothing at all")
	# Whole numbers, but places that no ride can reach.
	var far: Dictionary = good.duplicate()
	far["places"] = Marshalls.raw_to_base64(PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 2000000000, 0, 0]).to_byte_array())
	check(GhostTrack.from_save(far) == null, "impossible places")


func test_the_longest_run_is_kept() -> void:
	var store: SaveStore = _clean()
	store.write({"best": 3000, "coins": 12})
	var profile: Profile = Profile.new(store)
	check(profile.ghost(false, 7) == null, "an old save has none")
	check(profile.keep_ghost(_ride(20.0), false), "the first ride makes one, although the best is further")
	check(not profile.keep_ghost(_ride(10.0), false), "a shorter one does not replace it")
	var long: GhostTrack = _ride(25.0)
	check(profile.keep_ghost(long, false), "a longer one does")
	var again: Profile = Profile.new(SaveStore.new(PATH))
	check(again.ghost(false, 7) != null and again.ghost(false, 7).distance == long.distance, "and is there after a restart")
	check(again.best == 3000 and again.coins == 12, "the money save is untouched")


func test_each_slope_has_its_own_ghost() -> void:
	var profile: Profile = Profile.new(_clean())
	profile.keep_ghost(_ride(20.0), false)
	check(profile.ghost(true, 1001) == null, "none on the slope of the week yet")
	profile.keep_ghost(_ride(20.0, 1.0, 1001), true)
	check(profile.ghost(true, 1001) != null and profile.ghost(false, 7) != null, "one each")
	check(profile.ghost(true, 1002) == null, "last week's ghost does not ride this week")
	check(profile.keep_ghost(_ride(5.0, 1.0, 1002), true), "a short ride in a new week replaces it")
	check(profile.ghost(true, 1002) != null, "and rides")


func test_a_ghost_of_other_hills_is_dropped() -> void:
	check(GhostTrack.shape_of(7) == GhostTrack.shape_of(7) and GhostTrack.shape_of(7) != GhostTrack.shape_of(8), "each slope has its own shape")
	var profile: Profile = Profile.new(_clean())
	var old: GhostTrack = _ride(20.0)
	# As if an update had made the mountains higher since then.
	old.shape += 1
	profile.keep_ghost(old, false)
	var again: Profile = Profile.new(SaveStore.new(PATH))
	check(again.ghost(false, 7) == null, "it would fly through the new ones")
	check(again.keep_ghost(_ride(5.0), false) and again.ghost(false, 7) != null, "and the next ride replaces it, however short")


func test_a_damaged_file_means_no_ghost() -> void:
	var profile: Profile = Profile.new(_clean())
	profile.keep_ghost(_ride(5.0), false)
	for suffix: String in ["", ".new", ".backup"]:
		var file: FileAccess = FileAccess.open("user://test_ghost_ghost.json" + suffix, FileAccess.WRITE)
		file.store_string("junk")
		file.close()
	var again: Profile = Profile.new(SaveStore.new(PATH))
	check(again.ghost(false, 7) == null, "no ghost")
	check(again.keep_ghost(_ride(5.0), false), "and a new one can be kept")


func test_a_very_long_ride_stops_recording() -> void:
	var rider: SlopeRider = SlopeRider.new(_tuning, SlopeTerrain.new(7))
	var track: GhostTrack = GhostTrack.new(7, &"timber", &"pip")
	for i: int in GhostTrack.MOST + 50:
		rider.elapsed = i * GhostTrack.STEP
		rider.distance = i * 5.0
		track.record(rider, 0.0)
	track.finish(rider, 0.0)
	check(track.distance < rider.distance, "ends where the recording ends")
	check_near(track.place(INF).z, track.distance, 1.0, "with its last place there")
	check(GhostTrack.from_save(track.to_save()) != null, "and can be saved")


func test_the_ghost_can_be_turned_off() -> void:
	Settings.path = "user://test_settings_ghost.cfg"
	Settings.ready()
	check(Settings.ghost, "on at first")
	Settings.ghost = false
	Settings.save()
	Settings.path = "user://test_settings_ghost.cfg"
	Settings.ghost = true
	Settings.ready()
	check(not Settings.ghost, "off is kept")
	DirAccess.remove_absolute("user://test_settings_ghost.cfg")
	Settings.path = "user://test_settings_ghost.cfg"
	Settings.ready()
