class_name JetLine
extends RefCounted
## Where the jetpacks wait on the ice path. Pure rules with no nodes.

## A flight is a rare treat: about one in a normal ride.
const FIRST: float = 900.0
const EVERY: float = 2600.0
## Each one is moved forward by up to this much, so that the place is not predictable.
const SPREAD: float = 400.0
const REACH_X: float = 6.5
const REACH_Y: float = 16.0

## x, y and distance of the next jetpack.
var spot: Vector3

var _terrain: SlopeTerrain
var _index: int = 0


func _init(terrain: SlopeTerrain) -> void:
	_terrain = terrain
	_place()


## Call after the rider has moved. Returns true when the jetpack was picked up.
func step(rider: SlopeRider) -> bool:
	if rider.distance < spot.z:
		return false
	var taken: bool = absf(rider.x - spot.x) < REACH_X and absf(rider.y - spot.y) < REACH_Y
	_index += 1
	_place()
	return taken


func _place() -> void:
	var along: float = FIRST + _index * EVERY + SPREAD * _terrain.roll(_index, 81)
	var across: float = _terrain.path_x(along)
	spot = Vector3(across, _terrain.height(across, along) + 2.0, along)
