class_name ObstacleLayout
extends RefCounted
## Where one kind of tree, stone or crystal stands and when it is hit. Pure rules with no nodes,
## shared by the scenery and by the test bot.

## Half the width of the ride and rider, added to every obstacle.
const RIDER_HALF_WIDTH: float = 0.5
const FIRST: float = 70.0
## Obstacles start to close in on the ice here, and stop getting closer here.
const EASY_UNTIL: float = 350.0
const HARDEST_FROM: float = 4500.0
## Passing this close, in metres, is a close call.
const CLOSE: float = 1.0

var title: String
var spacing: float
var near_x: float
var far_x: float
var scale_min: float
var scale_max: float
## Keeps the random numbers of each kind apart.
var salt: int
## 0 for the sides only. Otherwise one in this many stands on the slope.
var on_slope: int
## Half the drawn width at scale 1, or 0 if the rider can pass through.
var radius: float
## Trees get narrower towards the top.
var pointed: bool = false
## Height at scale 1. A rider above the top flies over it.
var top: float = 0.0


## Everything that is solid.
static func solids() -> Array[ObstacleLayout]:
	return [
		_solid("tree", 20, 5.2, 29.0, 58.0, 1.0, 2.1, 6, 2.0, 6.5),
		_solid("tree", 30, 10.5, 30.0, 44.0, 0.8, 1.6, 0, 2.0, 6.5),
		_solid("stone", 40, 17.0, 28.0, 46.0, 0.8, 1.7, 3, 2.2, 2.4),
		_solid("crystal", 60, 31.0, 28.0, 42.0, 0.8, 1.9, 4, 2.1, 6.4),
	]


static func _solid(title_: String, salt_: int, spacing_: float, near: float, far: float, small: float, large: float, on_slope_: int, radius_: float, top_: float) -> ObstacleLayout:
	var made: ObstacleLayout = ObstacleLayout.new()
	made.title = title_
	made.salt = salt_
	made.spacing = spacing_
	made.near_x = near
	made.far_x = far
	made.scale_min = small
	made.scale_max = large
	made.on_slope = on_slope_
	made.radius = radius_
	made.top = top_
	made.pointed = title_ == "tree"
	return made


## Size of the n-th item. Those on the slope stay small enough to get around.
func size(terrain: SlopeTerrain, n: int) -> float:
	var result: float = lerpf(scale_min, scale_max, terrain.roll(n, salt + 4))
	return minf(result, 1.25) if stands_on_slope(terrain, n) else result


func along(terrain: SlopeTerrain, n: int) -> float:
	return FIRST + (n + 0.7 * terrain.roll(n, salt)) * spacing


func stands_on_slope(terrain: SlopeTerrain, n: int) -> bool:
	return on_slope > 0 and n % on_slope == 0 and along(terrain, n) > 260.0


## x, y, distance, and half the drawn width.
func spot(terrain: SlopeTerrain, n: int) -> Vector4:
	var at: float = along(terrain, n)
	var side: float = 1.0 if terrain.roll(n, salt + 1) > 0.5 else -1.0
	var x: float = side * lerpf(near_x, far_x, terrain.roll(n, salt + 2))
	if stands_on_slope(terrain, n):
		var hard: float = smoothstep(EASY_UNTIL, HARDEST_FROM, at)
		var closest: float = 11.0
		# Ramps, their landings and the ground in front of them stay clear.
		var jump: Vector3 = terrain.kicker(floori(at / SlopeTerrain.KICKER_CELL))
		var before: Vector3 = terrain.kicker(floori(at / SlopeTerrain.KICKER_CELL) - 1)
		if not _near_ramp(at, jump) and not _near_ramp(at, before):
			closest = lerpf(11.0, 2.5, hard)
		var gap: float = lerpf(closest, lerpf(22.0, 14.0, hard), terrain.roll(n, salt + 3))
		var centre: float = terrain.path_x(at)
		x = centre + side * gap
		if absf(x) > SlopeTerrain.HALF_WIDTH - 2.0:
			x = centre - side * gap
	return Vector4(x, terrain.height(x, at), at, radius * size(terrain, n))


## True when a rider at this place touches the item.
func touches(item: Vector4, x: float, y: float) -> bool:
	return gap(item, x, y) < 0.0


## Free metres between a rider at this place and the item. INF when the rider is above it or it is gone.
func gap(item: Vector4, x: float, y: float) -> float:
	var high: float = top * item.w / radius
	var above: float = maxf(0.0, y - item.y)
	if item.w <= 0.0 or above > high:
		return INF
	var width: float = item.w * (1.0 - above / high) if pointed else item.w
	return absf(x - item.x) - width - RIDER_HALF_WIDTH


## How far before its middle an item is hit.
func front() -> float:
	return radius * scale_min * 0.5


func _near_ramp(at: float, jump: Vector3) -> bool:
	return jump.z > 0.0 and at > jump.x - 35.0 and at < jump.x + 130.0
