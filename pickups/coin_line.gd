class_name CoinLine
extends RefCounted
## Where the coins are and which ones the rider picks up. Pure rules with no nodes.
## Coins come in groups: along the ice, across the snow, and in arcs after each jump.

signal collected(slot: int)
## The coins in the sky have new places.
signal sky_filled

## Coins on the slope.
const COUNT: int = 96
## Extra coins that wait in the sky during a flight. Their slots follow the others.
const SKY: int = 40
const GROUP: int = 8
const GROUP_EVERY: float = 46.0
const SPACING: float = 4.2
const REACH_X: float = 2.8
## A coin is taken this far in front of the rider, so that it is gone before they meet.
const AHEAD: float = 1.6
## The jetpack and the plane pull coins in from all around.
const JET_REACH: float = 7.0
const JET_AHEAD: float = 9.0
## The balloon goes to its coins by itself, up, down and sideways, so it reaches less far.
const BALLOON_REACH: float = 4.4
## The middle of a rider in the basket is this far above its floor.
const BALLOON_MIDDLE: float = 2.0
## The magnet reaches across most of the slope.
const MAGNET_REACH: float = 10.0
const MAGNET_AHEAD: float = 7.0
const REACH_Y: float = 3.2
## In a jump, coins below the rider count too. From the camera they look like they are in the way.
const REACH_DOWN: float = 10.0
const BEHIND: float = 24.0

## x, y, distance, and 1 while the coin is there.
var spots: PackedVector4Array = []
var taken: int = 0
## Each coin counts this often.
var worth: int = 1
var magnet: bool = false

var _terrain: SlopeTerrain
var _next_group: int = 0
var _oldest: int = 0
var _last_distance: float = 0.0


func _init(terrain: SlopeTerrain) -> void:
	_terrain = terrain
	spots.resize(COUNT + SKY)
	for slot: int in range(0, COUNT, GROUP):
		_fill(slot)


## Call after the rider has moved. Returns the slot that was refilled, or -1.
func step(rider: SlopeRider) -> int:
	# Groups can overlap near ramps, so every coin is checked, not only the next one in the list.
	var flying: bool = rider.jet_left > 0.0 or rider.plane.phase == PlaneRide.Phase.FLY
	var reach_x: float = MAGNET_REACH if magnet else JET_REACH if flying else REACH_X
	var reach_up: float = JET_REACH if flying or magnet else REACH_Y
	var reach_down: float = JET_REACH if flying else REACH_DOWN
	var to: float = rider.distance + (JET_AHEAD if flying else MAGNET_AHEAD if magnet else AHEAD)
	var middle: float = rider.y + 1.0
	if rider.balloon.is_on():
		middle = rider.y + BALLOON_MIDDLE
		reach_x = MAGNET_REACH if magnet else BALLOON_REACH
		reach_up = JET_REACH if magnet else BALLOON_REACH
		reach_down = reach_up
		to = rider.distance + (MAGNET_AHEAD if magnet else BALLOON_REACH)
	for slot: int in COUNT + SKY:
		var spot: Vector4 = spots[slot]
		# Most coins are still far ahead.
		if spot.z > to or spot.z <= _last_distance:
			continue
		if spot.w > 0.0 and absf(spot.x - rider.x) < reach_x and spot.y - middle < reach_up and middle - spot.y < reach_down:
			spots[slot].w = 0.0
			taken += worth
			collected.emit(slot)
	_last_distance = rider.distance
	if spots[_oldest + GROUP - 1].z < rider.distance - BEHIND:
		var refilled: int = _oldest
		_fill(refilled)
		_oldest = (_oldest + GROUP) % COUNT
		return refilled
	return -1


## Lays a winding trail at flying height for a flight that starts here.
func fill_sky(from: float, speed: float, seconds: float) -> void:
	var first: float = from + speed * 1.1
	var gap: float = maxf(4.0, speed * (seconds - 1.6) / SKY)
	for i: int in SKY:
		var along: float = first + i * gap
		var across: float = _terrain.path_x(along) + 8.0 * sin(i * 0.26)
		spots[COUNT + i] = Vector4(across, _terrain.cruise(along) + 1.0, along, 1.0)
	sky_filled.emit()


## The same for a flight in the plane, which has only just begun with climbing in.
func fill_plane_sky(rider: SlopeRider) -> void:
	var line: PackedVector2Array = rider.plane.sky_line(rider, SKY)
	for i: int in SKY:
		var at: Vector2 = line[mini(i, line.size() - 1)]
		var across: float = _terrain.path_x(at.x) + 8.0 * sin(i * 0.21)
		spots[COUNT + i] = Vector4(across, _terrain.lie(at.x) + at.y + 2.6, at.x, float(i < line.size()))
	sky_filled.emit()


## The same for a flight in the balloon, when the rider has climbed in.
func fill_balloon_sky(rider: SlopeRider) -> void:
	var line: PackedVector3Array = rider.balloon.sky_line(rider, SKY)
	for i: int in SKY:
		var at: Vector3 = line[i]
		spots[COUNT + i] = Vector4(_terrain.path_x(at.x) + at.z, _terrain.lie(at.x) + at.y + BALLOON_MIDDLE, at.x, 1.0)
	sky_filled.emit()


## How far a balloon should rise for the coins this far ahead.
func sky_above(rider: SlopeRider, ahead: float) -> float:
	var next: Vector3 = next_in_sky(rider.distance + ahead)
	return next.y - _terrain.lie(next.z) - rider.balloon.over - BALLOON_MIDDLE


## The next coin in the sky: x, y and distance. The path when there is none.
func next_in_sky(along: float) -> Vector3:
	for slot: int in range(COUNT, COUNT + SKY):
		if spots[slot].z >= along and spots[slot].w > 0.0:
			return Vector3(spots[slot].x, spots[slot].y, spots[slot].z)
	return Vector3(_terrain.path_x(along), 0.0, along)


## Sideways place of the sky trail at a distance.
func sky_x(along: float) -> float:
	for slot: int in range(COUNT, COUNT + SKY):
		if spots[slot].z >= along:
			return spots[slot].x
	return _terrain.path_x(along)


func _fill(slot: int) -> void:
	var n: int = _next_group
	_next_group += 1
	var start: float = 34.0 + n * GROUP_EVERY + 8.0 * _terrain.roll(n, 70)
	var jump: Vector3 = _terrain.kicker(floori((start + 30.0) / SlopeTerrain.KICKER_CELL))
	var lip: float = jump.x + SlopeTerrain.KICKER_LENGTH
	var arc: bool = jump.z > 0.0 and absf(lip - start) < GROUP_EVERY * 0.5
	var lean: float = 0.0 if _terrain.roll(n, 71) < 0.75 else (_terrain.roll(n, 72) - 0.5) * 26.0
	for i: int in GROUP:
		var along: float = lip + 3.0 + i * SPACING if arc else start + i * SPACING
		var across: float = jump.y if arc else _terrain.path_x(along) + clampf(lean, 4.0 - Route.width(along), Route.width(along) - 4.0)
		var height: float = _terrain.height(across, along) + 1.0
		if arc:
			var t: float = i * SPACING / 44.0
			height = maxf(height, _terrain.height(jump.y, lip - 0.5) + 1.0 + 10.0 * t - 10.0 * t * t)
		spots[slot + i] = Vector4(across, height, along, 1.0)
