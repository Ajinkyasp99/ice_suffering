class_name Route
extends RefCounted
## What the valley is like along the way: mostly open, and in between a race, a narrow gorge, a deep forest and a
## way under strings of lamps. They come in the same order again and again, between the scenes of mountain/life_line.gd. Pure rules with no
## nodes. The snow shader gets the same numbers from near().

const RACE: StringName = &"race"
const GORGE: StringName = &"gorge"
const FOREST: StringName = &"forest"
const LANTERNS: StringName = &"lanterns"

## Where the first round begins, and how long one is.
const FIRST: float = 265.0
const PERIOD: float = 1940.0
## Half the width of the open valley, from the ice to the foot of the mountains, and of the narrowest place.
const OPEN: float = 20.0
const NARROW: float = 14.0
## The valley changes from one to the next over this many metres.
const BLEND: float = 40.0

const KINDS: Array[StringName] = [RACE, GORGE, FOREST, LANTERNS]
## Middle, measured from the start of the round, half the length without the change, and how much narrower it is.
const MIDDLES: Array[float] = [0.0, 595.0, 1270.0, 1530.0]
const HALVES: Array[float] = [75.0, 85.0, 110.0, 65.0]
const TAKES: Array[float] = [0.5, 6.0, 2.0, 0.5]
## The rope bridge hangs this many metres after the middle of the gorge.
const BRIDGE: float = 20.0
## Strings hang up to this far from the middle of a race and of the lanterns.
const STRINGS: float = 76.0


## Half the width of the valley.
static func width(distance: float) -> float:
	var u: float = _round(distance)
	for i: int in 4:
		var off: float = absf(u - MIDDLES[i]) - HALVES[i]
		if off < BLEND:
			return OPEN - TAKES[i] * smoothstep(BLEND, 0.0, off)
	return OPEN


## 1 where rock walls stand on both sides, 0 where there are none.
static func wall(distance: float) -> float:
	return smoothstep(BLEND, 0.0, absf(_round(distance) - MIDDLES[1]) - HALVES[1])


## The kind of stretch at a place, or an empty name in the open valley.
static func kind_at(distance: float) -> StringName:
	var u: float = _round(distance)
	for i: int in 4:
		if absf(u - MIDDLES[i]) < HALVES[i] + BLEND * 0.5:
			return KINDS[i]
	return &""


## The middle of the n-th stretch of a kind.
static func middle(kind: int, n: int) -> float:
	return FIRST + n * PERIOD + MIDDLES[kind]


## The end of the pennants or lamps that hang over this place or begin within the next metres. 0 when there are none.
static func strings_until(distance: float, within: float) -> float:
	var end: float = 0.0
	for kind: int in [0, 3]:
		var n: int = maxi(0, ceili((distance - STRINGS - middle(kind, 0)) / PERIOD))
		if middle(kind, n) - STRINGS < distance + within:
			end = maxf(end, middle(kind, n) + STRINGS)
	return end


## Metres from here to the nearest rope bridge. Below 0 when it is behind.
static func near_bridge(distance: float) -> float:
	var n: int = maxi(0, roundi((distance - FIRST - MIDDLES[1] - BRIDGE) / PERIOD))
	return middle(1, n) + BRIDGE - distance


## For the shader, up to four stretches around a place: metres ahead, half length, how much narrower, and 1 for walls.
static func near(distance: float) -> PackedVector4Array:
	var found: PackedVector4Array = []
	var from: int = maxi(0, floori((distance - FIRST) / PERIOD) - 1)
	for n: int in range(from, from + 3):
		for i: int in 4:
			var ahead: float = middle(i, n) - distance
			if ahead > -330.0 and ahead < 600.0 and found.size() < 4:
				found.append(Vector4(ahead, HALVES[i], TAKES[i], float(i == 1)))
	while found.size() < 4:
		found.append(Vector4(-9000.0, 1.0, 0.0, 0.0))
	return found


## Metres into the round, from a little before its first stretch.
static func _round(distance: float) -> float:
	return fposmod(distance - FIRST + 150.0, PERIOD) - 150.0 if distance > FIRST - 150.0 else -150.0
