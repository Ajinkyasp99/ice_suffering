class_name Avalanche
extends RefCounted
## A rare stretch where a wall of snow chases the rider. It is a little faster than a ride that only cruises,
## so ice, hills, pads and Rush are the way out. Pure rules with no nodes.

signal started
signal escaped
signal caught

const FIRST: float = 3300.0
const EVERY: float = 4300.0
const SPREAD: float = 500.0
const SECONDS: float = 28.0
const START_GAP: float = 52.0
## The wall never falls further behind than this, so that it stays a threat.
const MOST_GAP: float = 62.0
## Faster than the plain cruising speed by this much, in m/s.
## A rider who stays on the ice loses little ground to the wall, one beside it loses much more. So the ice saves.
const PUSH: float = 2.7

## Metres between the wall and the rider.
var gap: float = START_GAP
## Seconds until the wall gives up. It chases while this is above 0.
var left: float = 0.0
var escapes: int = 0

var _terrain: SlopeTerrain
var _index: int = 0


func _init(terrain: SlopeTerrain) -> void:
	_terrain = terrain


func is_on() -> bool:
	return left > 0.0


## Where the next one starts.
func next_start() -> float:
	return FIRST + _index * EVERY + SPREAD * _terrain.roll(_index, 95)


func step(delta: float, rider: SlopeRider) -> void:
	if rider.finished:
		return
	if not is_on():
		if rider.distance >= next_start():
			_index += 1
			# In the air with a jetpack there is nothing to run from.
			if rider.jet_left <= 0.0:
				left = SECONDS
				gap = START_GAP
				started.emit()
		return
	left -= delta
	gap = minf(gap + (rider.forward_speed - rider.plain_cruise() - PUSH) * delta, MOST_GAP)
	if gap <= 0.0:
		left = 0.0
		caught.emit()
	elif left <= 0.0 or rider.jet_left > 0.0:
		left = 0.0
		escapes += 1
		escaped.emit()
