class_name SkyMood
extends RefCounted
## Day, evening, night with an aurora, and storm. The light changes with the distance, so far feels far.

const EVERY: float = 1500.0
## The change from one to the next is spread over this many metres.
const BLEND: float = 260.0
const NAMES: Array[String] = ["Day", "Evening", "Night", "Storm"]
## Every colour on the screen is multiplied by this.
const TINTS: Array[Color] = [Color(1, 1, 1), Color(1.0, 0.82, 0.78), Color(0.40, 0.50, 0.82), Color(0.74, 0.80, 0.86)]

var tint: Color = Color.WHITE
## 0 to 1.
var night: float = 0.0
var storm: float = 0.0
## How strong the northern lights are, 0 to 1.
var aurora: float = 0.0


static func index_at(distance: float) -> int:
	return posmod(floori(distance / EVERY), TINTS.size())


static func at(distance: float) -> SkyMood:
	var mood: SkyMood = SkyMood.new()
	var now: int = index_at(distance)
	# The change starts at the border, so the first stretch is a full day.
	var part: float = 1.0 if distance < EVERY else smoothstep(0.0, BLEND, fposmod(distance, EVERY))
	var before: int = posmod(now - 1, TINTS.size())
	mood.tint = TINTS[before].lerp(TINTS[now], part)
	mood.night = _share(2, before, now, part)
	mood.storm = _share(3, before, now, part)
	return mood


static func _share(which: int, before: int, now: int, part: float) -> float:
	return lerpf(float(before == which), float(now == which), part)
