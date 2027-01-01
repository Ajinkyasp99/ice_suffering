class_name GhostTrack
extends RefCounted
## The way of one ride: where the rider was, ten times a second. Records a ride, and tells where the ghost of it is
## after the same time. Pure rules with no nodes.

## Seconds between two saved places.
const STEP: float = 0.1
## Places that fit, which is 20 minutes. A longer ride keeps its first part.
const MOST: int = 12000
## Raise this when the speeds change, so that ghosts recorded at the old speeds are dropped.
const PACE: int = 2
## Values of one place: x, y, distance, turn of a flip, and how it flies: see Flight.
const SIZE: int = 5
## With nothing, flat in the air, in the aeroplane, under the parachute, or in the basket of the balloon.
enum Flight { NONE, FLAT, PLANE, CHUTE, BALLOON }

## Saved as whole centimetres, and thousandths for the turn.
const SCALES: Array[float] = [100.0, 100.0, 100.0, 1000.0, 1.0]
## No ride gets further than this from one place to the next, or this far to the side or up. Others are damaged saves.
const FURTHEST: float = 12.0
const WIDEST: float = 80.0
const HIGHEST: float = 300.0

## The slope that it belongs to.
var slope_seed: int
## The shape of the hills when it was recorded. An update that changes them would send the ghost through the snow.
var shape: int
var ride: StringName
var character: StringName
## How far the recording goes, in whole metres.
var distance: int = 0
## The ride ended with a fall.
var crashed: bool = false

var _places: PackedFloat32Array = []
var _count: int = 0


func _init(slope_seed_: int, ride_: StringName, character_: StringName) -> void:
	slope_seed = slope_seed_
	shape = shape_of(slope_seed_)
	ride = ride_
	character = character_


## A number that changes when anything about the hills, ramps or ice of a slope does.
static func shape_of(slope_seed_: int) -> int:
	var terrain: SlopeTerrain = SlopeTerrain.new(slope_seed_)
	var heights: PackedInt32Array = [PACE]
	for i: int in 24:
		var jump: Vector3 = terrain.kicker(i + 1)
		var along: float = 53.0 * i
		heights.append(roundi(terrain.height(terrain.path_x(along) + i - 12.0, along) * 100.0))
		heights.append(roundi(terrain.height(jump.y, jump.x + SlopeTerrain.KICKER_LENGTH - 1.0) * 100.0))
	return hash(heights)


## Call after every step of the rider. "turn" is the angle of a flip.
func record(rider: SlopeRider, turn_: float) -> void:
	# All the room at once, so that nothing grows during a ride.
	if _places.is_empty():
		_places.resize(MOST * SIZE)
	if _count < MOST and rider.elapsed >= _count * STEP - 0.001:
		_put(rider, turn_)


## Adds the last place and gives back the room that was not needed.
func finish(rider: SlopeRider, turn_: float) -> void:
	if _count > 0 and _count < MOST and rider.elapsed > (_count - 1) * STEP + 0.001:
		_put(rider, turn_)
	_places.resize(_count * SIZE)
	distance = int(_places[-SIZE + 2]) if _count > 0 else 0


## Seconds from the start to the end.
func seconds() -> float:
	return maxi(0, _count - 1) * STEP


## x, y and distance after this time.
func place(at: float) -> Vector3:
	if _count == 0:
		return Vector3.ZERO
	if at >= seconds():
		return _spot(_count - 1)
	var from: int = _index(at)
	var part: float = clampf(at / STEP - from, 0.0, 1.0)
	var here: Vector3 = _spot(from)
	var next: Vector3 = _spot(from + 1)
	# At both ends the line goes on straight. Without that the ghost would slow down there.
	var before: Vector3 = _spot(from - 1) if from > 0 else here * 2.0 - next
	var after: Vector3 = _spot(from + 2) if from + 2 < _count else next * 2.0 - here
	return here.cubic_interpolate(next, before, after, part)


## How far it goes from one saved place to the next at this time: x, y and distance.
func stride(at: float) -> Vector3:
	var from: int = _index(at) if _count > 0 else 0
	return _spot(from + 1) - _spot(from) if _count > 0 else Vector3.ZERO


## The angle of a flip after this time, in radians.
func turn(at: float) -> float:
	if _count == 0:
		return 0.0
	var from: int = _index(at)
	var next: int = mini(from + 1, _count - 1)
	return lerp_angle(_places[from * SIZE + 3], _places[next * SIZE + 3], clampf(at / STEP - from, 0.0, 1.0))


func flight(at: float) -> Flight:
	return clampi(roundi(_places[_index(at) * SIZE + 4]), 0, Flight.BALLOON) as Flight if _count > 0 else Flight.NONE


func to_save() -> Dictionary:
	var whole: PackedInt32Array = []
	whole.resize(_count * SIZE)
	for i: int in whole.size():
		whole[i] = roundi(_places[i] * SCALES[i % SIZE])
	return {
		"seed": slope_seed, "shape": shape, "ride": String(ride), "character": String(character), "distance": distance,
		"crashed": crashed, "places": Marshalls.raw_to_base64(whole.to_byte_array()),
	}


## Reads a save without trusting it. Returns null when it is not a ride that can have happened.
static func from_save(data: Dictionary) -> GhostTrack:
	for key: String in ["seed", "shape", "distance"]:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	for key: String in ["ride", "character", "places"]:
		if not data.get(key) is String:
			return null
	var text: String = data["places"]
	if text.is_empty() or text.length() % 4 != 0:
		return null
	var bytes: PackedByteArray = Marshalls.base64_to_raw(text)
	if bytes.is_empty() or bytes.size() % (SIZE * 4) != 0 or bytes.size() > MOST * SIZE * 4:
		return null
	var whole: PackedInt32Array = bytes.to_int32_array()
	var track: GhostTrack = GhostTrack.new(int(data["seed"]), StringName(data["ride"] as String), StringName(data["character"] as String))
	track._count = whole.size() / SIZE
	track._places.resize(whole.size())
	for i: int in whole.size():
		track._places[i] = whole[i] / SCALES[i % SIZE]
	for i: int in track._count:
		var here: Vector3 = track._spot(i)
		var moved: float = here.z - track._spot(i - 1).z
		if absf(here.x) > WIDEST or absf(here.y) > HIGHEST or moved < 0.0 or moved > FURTHEST:
			return null
	track.shape = int(data["shape"])
	track.distance = int(data["distance"])
	track.crashed = data.get("crashed") is bool and data["crashed"]
	return track if absf(track._spot(track._count - 1).z - track.distance) < 2.0 else null


func _put(rider: SlopeRider, turn_: float) -> void:
	var at: int = _count * SIZE
	_places[at] = rider.x
	_places[at + 1] = rider.y
	_places[at + 2] = rider.distance
	_places[at + 3] = turn_
	var plane: PlaneRide = rider.plane
	_places[at + 4] = Flight.BALLOON if rider.balloon.in_basket() else Flight.CHUTE if plane.phase == PlaneRide.Phase.CHUTE else Flight.PLANE if plane.is_seated() else Flight.FLAT if rider.jet_left > 0.0 or plane.phase == PlaneRide.Phase.JUMP else Flight.NONE
	_count += 1


## The last place before this time.
func _index(at: float) -> int:
	return floori(clampf(at / STEP, 0.0, _count - 1))


func _spot(i: int) -> Vector3:
	var at: int = clampi(i, 0, _count - 1) * SIZE
	return Vector3(_places[at], _places[at + 1], _places[at + 2])
