class_name Powers
extends RefCounted
## The magnet and the shield: where they wait on the slope and what the rider has now. Pure rules with no nodes.

signal taken(kind: StringName)
signal shield_broken

const FIRST: float = 420.0
const EVERY: float = 820.0
const SPREAD: float = 300.0
const REACH_X: float = 3.4
const REACH_UP: float = 3.5
## As with coins, a rider who jumps over it still gets it.
const REACH_DOWN: float = 10.0
const MAGNET_SECONDS: float = 10.0
## After the shield breaks, nothing can hit the rider for this long.
const GRACE_SECONDS: float = 1.0

## x, y and distance of the next one, and its kind: &"magnet" or &"shield".
var spot: Vector3
var kind: StringName
var magnet_left: float = 0.0
var shield: bool = false
var grace: float = 0.0

var _terrain: SlopeTerrain
var _index: int = 0


func _init(terrain: SlopeTerrain) -> void:
	_terrain = terrain
	_place()


## Call after the rider has moved.
func step(delta: float, rider: SlopeRider) -> void:
	magnet_left = maxf(0.0, magnet_left - delta)
	grace = maxf(0.0, grace - delta)
	if rider.distance < spot.z:
		return
	var near: bool = absf(rider.x - spot.x) < REACH_X and spot.y - rider.y < REACH_UP and rider.y - spot.y < REACH_DOWN
	var found: StringName = kind
	_index += 1
	_place()
	if near:
		give(found)


func give(what: StringName) -> void:
	if what == &"magnet":
		magnet_left = MAGNET_SECONDS
	else:
		shield = true
	taken.emit(what)


## True when the shield, or the moment after it broke, saves the rider.
func take_hit() -> bool:
	if grace > 0.0:
		return true
	if not shield:
		return false
	shield = false
	grace = GRACE_SECONDS
	shield_broken.emit()
	return true


func _place() -> void:
	var along: float = FIRST + _index * EVERY + SPREAD * _terrain.roll(_index, 91)
	var across: float = _terrain.path_x(along) + 5.0 * (_terrain.roll(_index, 92) - 0.5)
	spot = Vector3(across, _terrain.height(across, along) + 1.2, along)
	kind = &"magnet" if _terrain.roll(_index, 93) < 0.55 else &"shield"
