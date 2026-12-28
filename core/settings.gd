class_name Settings
extends RefCounted
## The player's own choices for steering, sound and picture. Kept apart from the money, so neither can damage the other.

enum Picture { AUTO, SMOOTHER, SHARPER }

const LEAST_TURN: float = 0.5
const MOST_TURN: float = 1.5

## Tests use another file, so that they never touch the player's own choices.
static var path: String = "user://settings.cfg":
	set(value):
		path = value
		_loaded = false
## How far a finger movement turns. 1 is the tuned strength.
static var turn: float = 1.0
static var ring: bool = true
## The best run rides along.
static var ghost: bool = true
static var music: bool = true
static var sound: bool = true
static var buzz: bool = true
## Less motion: no shaking camera, no tilt and no flips for show.
static var calm: bool = false
static var picture: Picture = Picture.AUTO

static var _loaded: bool = false


## Reads the file once. Values that make no sense are replaced.
static func ready() -> void:
	if _loaded:
		return
	_loaded = true
	var file: ConfigFile = ConfigFile.new()
	file.load(path)
	var saved_turn: Variant = file.get_value("steering", "turn", 1.0)
	turn = clampf(float(saved_turn), LEAST_TURN, MOST_TURN) if saved_turn is float or saved_turn is int else 1.0
	ring = _flag(file, "steering", "ring", true)
	ghost = _flag(file, "ride", "ghost", true)
	music = _flag(file, "feel", "music", true)
	sound = _flag(file, "feel", "sound", true)
	buzz = _flag(file, "feel", "buzz", true)
	calm = _flag(file, "feel", "calm", false)
	var saved_picture: Variant = file.get_value("picture", "choice", 0)
	picture = (clampi(saved_picture, 0, Picture.size() - 1) if saved_picture is int else 0) as Picture


static func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("steering", "turn", turn)
	file.set_value("steering", "ring", ring)
	file.set_value("ride", "ghost", ghost)
	file.set_value("feel", "music", music)
	file.set_value("feel", "sound", sound)
	file.set_value("feel", "buzz", buzz)
	file.set_value("feel", "calm", calm)
	file.set_value("picture", "choice", int(picture))
	if file.save(path) != OK:
		push_warning("The settings could not be saved")


static func vibrate(milliseconds: int) -> void:
	if buzz:
		Input.vibrate_handheld(milliseconds)


static func _flag(file: ConfigFile, section: String, key: String, standard: bool) -> bool:
	var value: Variant = file.get_value(section, key, standard)
	return value if value is bool else standard
