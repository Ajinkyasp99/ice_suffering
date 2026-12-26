extends TestCase


func _feed(quality: AutoQuality, frame: float, seconds: float) -> void:
	for i: int in roundi(seconds / frame):
		quality.measure(frame)


func test_steps_down_only_when_slow() -> void:
	var quality: AutoQuality = AutoQuality.new()
	_feed(quality, 1.0 / 60.0, 30.0)
	check_equal(quality.level, 0, "60 fps keeps full resolution")
	_feed(quality, 1.0 / 120.0, 10.0)
	check_equal(quality.level, 0, "120 fps keeps full resolution")
	_feed(quality, 1.0 / 40.0, 0.9)
	check_equal(quality.level, 0, "one bad moment changes nothing")
	_feed(quality, 1.0 / 40.0, 0.9)
	check_equal(quality.level, 1, "one step after two slow windows")
	_feed(quality, 1.0 / 20.0, 60.0)
	check_equal(quality.level, AutoQuality.SCALES.size() - 1, "stops at the lowest step")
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
	_feed(quality, 1.0 / 144.0, 10.0)
	check_equal(quality.level, 0, "144 fps on a 144 Hz screen changes nothing")
	_feed(quality, 1.0 / 72.0, 3.4)
	check_equal(quality.level, AutoQuality.FAST_FLOOR, "first a lower resolution")
	check_equal(quality.every, 1, "still on every picture")
	_feed(quality, 1.0 / 72.0, 10.0)
	check_equal(quality.every, 2, "then an even 72")
	check_equal(quality.level, 1, "with a sharper picture again, and it stays there")
	_feed(quality, 1.0 / 30.0, 10.0)
	check_equal(quality.level, AutoQuality.SCALES.size() - 1, "a slow device goes all the way down")
	check_equal(quality.every, 2, "but never below half")
	quality.free()
