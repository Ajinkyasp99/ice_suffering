class_name LifeLine
extends RefCounted
## Where the people, the animals and the houses on the mountains are. Pure rules with no nodes. Every scene stands on
## the terrace to both sides of the valley, close to the ice but out of reach of the rider. The gorge and the forest of
## track/route.gd come between them.

const KINDS: Array[StringName] = [&"crowd", &"penguins", &"camp", &"reindeer", &"bears", &"cabins", &"leopards"]
const FIRST: float = 265.0
## Where the scenes of one round are, in the order of KINDS.
const OFFSETS: Array[float] = [0.0, 190.0, 380.0, 810.0, 1010.0, 1530.0, 1725.0]
## A scene moves up to this far from its even place, to where the mountain is flat.
const SHIFT: float = 36.0
## Trees and stones keep out of this part, measured from the middle of the valley.
const INNER: float = 19.5
const OUTER: float = 55.0
## Metres before and behind the middle of a scene that stay free. The animals that run away need more.
const BEFORE: float = 56.0
const BEHIND: float = 61.0
## Where most of a scene stands.
const MIDDLE: float = 36.0
## The first scenes are found while loading.
const KNOWN: int = 32
const RUN: Dictionary[StringName, float] = {&"reindeer": 158.0, &"bears": 108.0, &"leopards": 120.0}
## An arch is as thick as this, with some room.
const ARCH_CLEAR: float = 36.0

class Spot:
	var kind: StringName
	var distance: float
	## 1 as built, -1 with left and right exchanged.
	var side: float


var _terrain: SlopeTerrain
## Kept, because finding the flat place takes a while.
var _spots: Array[Spot] = []
var _homes: Dictionary[int, Spot] = {}

## The places on the last slope, for the next ride on it.
static var _last: Array[Spot] = []
static var _last_homes: Dictionary[int, Spot] = {}
static var _last_seed: int = -1


func _init(terrain: SlopeTerrain) -> void:
	_terrain = terrain
	if terrain.slope_seed == _last_seed:
		_spots = _last
		_homes = _last_homes
	spot(KNOWN)
	_last = _spots
	_last_homes = _homes
	_last_seed = terrain.slope_seed


func spot(n: int) -> Spot:
	while _spots.size() <= n:
		_spots.append(_find(_spots.size()))
	return _spots[n]


## The n-th hut, one in each round, in the forest.
func home(n: int) -> Spot:
	if _homes.has(n):
		return _homes[n]
	var made: Spot = Spot.new()
	made.kind = &"home"
	made.side = 1.0 if _terrain.roll(n, 131) > 0.5 else -1.0
	made.distance = Route.middle(2, n)
	if _near_arch(made.distance) < ARCH_CLEAR:
		made.distance += 30.0
	_homes[n] = made
	return made


## True where a tree would stand in a scene, or hide it.
func blocks(x: float, distance: float) -> bool:
	var off: float = _terrain.off_middle(x, distance)
	if absf(off) < INNER or absf(off) > OUTER:
		return false
	var n: int = _from(distance)
	for i: int in 4:
		var at: Spot = spot(n + i)
		if distance > at.distance - BEFORE and distance < at.distance + (RUN.get(at.kind, BEHIND) as float):
			return true
	var hut: Spot = home(maxi(0, floori((distance - Route.FIRST) / Route.PERIOD)))
	# The view of it stays free as well.
	return signf(off) == hut.side and distance > hut.distance - 30.0 and distance < hut.distance + 12.0


## The first scene that may still be near this place. The next three are the only others.
func _from(distance: float) -> int:
	var round_: int = maxi(0, floori((distance - FIRST) / Route.PERIOD))
	var n: int = round_ * KINDS.size()
	for offset: float in OFFSETS:
		if offset < distance - FIRST - round_ * Route.PERIOD:
			n += 1
	return maxi(0, n - 2)


func _find(n: int) -> Spot:
	var made: Spot = Spot.new()
	made.kind = KINDS[n % KINDS.size()]
	made.side = 1.0 if n < KINDS.size() or _terrain.roll(n, 130) > 0.5 else -1.0
	var even: float = FIRST + floori(float(n) / KINDS.size()) * Route.PERIOD + OFFSETS[n % KINDS.size()]
	var least: float = INF
	for i: int in 11:
		var at: float = even + SHIFT * (i / 5.0 - 1.0)
		var cost: float = absf(at - even) * 0.002
		for along: float in [-10.0, 0.0, 10.0]:
			# Best on a gentle way up, which the rider sees from far away.
			cost += absf(_terrain.slope_forward(_terrain.path_x(at + along), at + along) - 0.04)
		cost += 10.0 * maxf(0.0, 1.0 - _near_arch(at) / ARCH_CLEAR)
		if cost < least:
			# Not behind a crest. Asked last, because it takes the longest.
			for far: float in [85.0, 55.0]:
				if not _in_sight(at, made.side, far):
					cost += 0.10
		if cost < least:
			least = cost
			made.distance = at
	return made


## True if the scene can be seen by a camera above a rider on the ice, this many metres before it.
func _in_sight(at: float, side: float, far: float) -> bool:
	var from: float = at - far
	var x: float = _terrain.path_x(from)
	var eye: Vector3 = Vector3(x, _terrain.height(x, from) + 7.4, from - 13.5)
	var there: float = _terrain.path_x(at) + side * MIDDLE
	var to: Vector3 = Vector3(there, _terrain.height(there, at) + 1.0, at)
	for i: int in range(3, 9):
		var spot_: Vector3 = eye.lerp(to, i / 9.0)
		if _terrain.height(spot_.x, spot_.z) > spot_.y:
			return false
	return true


## Metres to the nearest arch.
func _near_arch(at: float) -> float:
	var n: int = floori((at - ObstacleLayout.FIRST) / Scenery.ARCH_SPACING)
	var least: float = INF
	for i: int in range(maxi(0, n - 1), n + 2):
		least = minf(least, absf(Scenery.arch_at(_terrain, i) - at))
	return least
