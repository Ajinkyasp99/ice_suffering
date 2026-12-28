extends TestCase


## Feeds frames of a device that needs pixels_ms for a full picture without smooth edges, edges_ms for
## each doubling of the edges, and fixed_ms whatever the picture looks like.
## A picture that is not ready in time waits for the next beat of the screen.
func _play(quality: AutoQuality, pixels_ms: float, edges_ms: float, fixed_ms: float, seconds: float) -> void:
	var t: float = 0.0
	while t < seconds:
		var step: Vector2 = quality.steps[quality.level]
		var beat: float = 1.0 / quality.rate
		var work: float = (fixed_ms + (pixels_ms + edges_ms * step.y) * step.x * step.x) / 1000.0
		var frame: float = beat * maxf(ceilf(work / beat), quality.every)
		quality.measure(frame)
		t += frame


func test_steps_down_only_when_slow() -> void:
	var quality: AutoQuality = AutoQuality.new()
	_play(quality, 8.0, 1.0, 4.0, 30.0)
	check_equal(quality.level, 0, "60 fps keeps the best picture")
	for i: int in 36:
		quality.measure(1.0 / 40.0)
	check_equal(quality.level, 0, "one bad moment changes nothing")
	for i: int in 36:
		quality.measure(1.0 / 40.0)
	check_equal(quality.level, 1, "one step after two slow windows")
	quality.free()


func test_a_weak_graphics_chip_gets_fewer_pixels() -> void:
	var quality: AutoQuality = AutoQuality.new()
	_play(quality, 32.0, 2.0, 2.0, 40.0)
	check_equal(quality.level, quality.steps.size() - 1, "goes down until it keeps up")
	check(quality.steps[quality.level].x >= 0.6, "and never gets very blurry")
	quality.free()


func test_no_blur_when_blur_does_not_help() -> void:
	var quality: AutoQuality = AutoQuality.new()
	_play(quality, 1.0, 0.2, 28.0, 40.0)
	check_equal(quality.level, 0, "a slow processor keeps the sharp picture")
	quality.free()
	quality = AutoQuality.new()
	quality.rate = 120.0
	_play(quality, 1.0, 0.2, 11.0, 40.0)
	check_equal(quality.level, 0, "also on a fast screen")
	check_equal(quality.every, 2, "which gets an even half rate")
	quality.free()


func test_only_the_steps_that_help_are_taken() -> void:
	# A laptop chip in a browser: smooth edges are expensive, pixels are not.
	var quality: AutoQuality = AutoQuality.new()
	quality.steps = AutoQuality.WEB_STEPS
	quality.level = AutoQuality.WEB_START
	_play(quality, 0.5, 20.0, 17.0, 40.0)
	check_equal(quality.steps[quality.level], Vector2(1.0, 0), "gives up smooth edges but not the resolution")
	quality.free()


func test_tab_switch_is_ignored() -> void:
	var quality: AutoQuality = AutoQuality.new()
	for i: int in 20:
		quality.measure(4.0)
	check_equal(quality.level, 0, "long gaps do not count as slow frames")
	quality.pause = AutoQuality.WEB_PAUSE_SECONDS
	for i: int in 100:
		quality.measure(0.13)
	check_equal(quality.level, 0, "a covered browser window is not a slow computer")
	quality.free()


func test_fast_screens_get_every_picture_or_an_even_half() -> void:
	var quality: AutoQuality = AutoQuality.new()
	quality.rate = 144.0
	_play(quality, 3.0, 0.2, 2.0, 10.0)
	check_equal(quality.level, 0, "144 fps on a 144 Hz screen changes nothing")
	_play(quality, 10.0, 0.5, 1.0, 40.0)
	check_equal(quality.every, 2, "too slow for 144, so an even 72")
	check_equal(quality.steps[quality.level].x, 1.0, "at full sharpness")
	quality.free()


func test_a_fast_screen_that_gives_60_stays_sharp() -> void:
	var quality: AutoQuality = AutoQuality.new()
	quality.rate = 120.0
	var worst: int = 0
	for i: int in 60 * 20:
		quality.measure(1.0 / 60.0)
		worst = maxi(worst, quality.level)
	check_equal(worst, 0, "never tries a softer picture")
	check_equal(quality.every, 2, "accepts the even half")
	quality.free()


func test_a_clean_ride_earns_a_better_picture() -> void:
	check_equal(AutoQuality.next_start(3, 0, true), 2, "one step up after a clean ride")
	check_equal(AutoQuality.next_start(3, 3, true), 3, "not to a step that was too slow before")
	check_equal(AutoQuality.next_start(3, 0, false), 3, "not after a ride with stutters")
	check_equal(AutoQuality.next_start(0, 0, true), 0, "the best stays the best")
