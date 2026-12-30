class_name TrailSigns
extends RefCounted
## Sign boards beside the ice: before every ramp, at every bend and at the top of every mountain.
## Pure rules with no nodes. Signs are worked out from the terrain, so nothing is stored.

## A sign this close behind another one is left out.
const GAP: float = 55.0
const BESIDE: float = 10.0


class Board extends RefCounted:
	## &"jump", &"left", &"right" or &"drop".
	var kind: StringName
	var distance: float
	var x: float


var _terrain: SlopeTerrain


func _init(terrain: SlopeTerrain) -> void:
	_terrain = terrain


## All signs from one distance up to another, in order.
func between(from: float, to: float) -> Array[Board]:
	var found: Array[Board] = []
	for cell: int in range(floori((from - 100.0) / SlopeTerrain.KICKER_CELL), ceili((to + 100.0) / SlopeTerrain.KICKER_CELL)):
		var jump: Vector3 = _terrain.kicker(cell)
		if jump.z > 0.0:
			_add(found, &"jump", jump.x - 42.0, -signf(jump.y + 0.01))
	# The path swings left and right with wave 4, and mountains follow wave 7.
	for side: float in [1.0, -1.0]:
		for n: int in _turns(4, from, to):
			_add(found, &"left" if side > 0.0 else &"right", _terrain.when(4, side * PI * 0.5, n) - 12.0, side)
	for n: int in _turns(7, from, to):
		_add(found, &"drop", _terrain.when(7, 1.9, n) - 6.0, 1.0)
	found.sort_custom(func(a: Board, b: Board) -> bool: return a.distance < b.distance)
	var kept: Array[Board] = []
	for board: Board in found:
		# Ramps matter most, so other signs give way to them.
		var crowded: bool = board.kind != &"jump" and found.any(func(other: Board) -> bool:
			return other != board and absf(other.distance - board.distance) < GAP and (other.kind == &"jump" or (other.kind == &"drop" and board.kind != &"drop")))
		if not crowded and board.distance >= from and board.distance < to:
			kept.append(board)
	return kept


func _turns(wave: int, from: float, to: float) -> Array:
	var length: float = TAU / SlopeTerrain.RATES[wave]
	return range(maxi(0, floori(from / length) - 1), ceili(to / length) + 1)


func _add(found: Array[Board], kind: StringName, distance: float, side: float) -> void:
	if distance < 40.0:
		return
	var board: Board = Board.new()
	board.kind = kind
	board.distance = distance
	board.x = _terrain.path_x(distance) + side * BESIDE
	found.append(board)
