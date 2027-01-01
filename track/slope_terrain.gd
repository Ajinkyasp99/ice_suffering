class_name SlopeTerrain
extends RefCounted
## The shape of the snow. The same formula runs in track/snow.gdshader, so the rider always
## sits on the surface that is drawn. Any place can be evaluated without stored state.

const PHASE_COUNT: int = 8
## Radians per metre for each wave. Keep in step with snow.gdshader.
const RATES: Array[float] = [
	TAU / 236.0, TAU / 84.0, TAU / 610.0, TAU / 74.0, TAU / 540.0, TAU / 263.0, TAU / 390.0, TAU / 760.0,
]
## Half the height between a valley floor and a mountain top.
const MOUNTAIN: float = 50.0
## Above 0, the way down is steeper than the way up.
const MOUNTAIN_LEAN: float = 0.35
## The jetpack flies this far above the middle of the mountain shape, clear of every hill and jump.
const CRUISE: float = 19.0
const KICKER_CELL: float = 290.0
const KICKER_LENGTH: float = 26.0
const KICKER_HALF_WIDTH: float = 5.5

var slope_seed: int

var _offsets: PackedFloat64Array = []
## The last ramp that was asked for. Most questions in a row are about the same one.
var _jump_cell: int = 0
var _jump: Vector3 = Vector3.ZERO


func _init(seed_value: int) -> void:
	slope_seed = seed_value
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in PHASE_COUNT:
		_offsets.append(rng.randf() * TAU)
	# Start on a crest, so that every run opens with a drop.
	_offsets[0] = PI * 0.5
	_offsets[1] = PI * 0.5
	# The first mountain top is just after the start gate, with a long valley behind it.
	_offsets[7] = 1.9 - RATES[7] * 60.0


## Wave angles at a distance. Wrapped, so that the shader keeps its precision on long runs.
func phases(distance: float) -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	for i: int in PHASE_COUNT:
		result.append(_phase(i, distance))
	return result


## Asked for hundreds of times in each picture, so the waves are written out here instead of calling the functions below.
func height(x: float, distance: float) -> float:
	var wave: float = sin(RATES[2] * distance + _offsets[2])
	var climb: float = RATES[7] * distance + _offsets[7]
	var result: float = (0.72 + 0.28 * wave) * (6.4 * sin(RATES[0] * distance + _offsets[0]) + 3.6 * sin(RATES[1] * distance + _offsets[1]))
	result += MOUNTAIN * sin(climb - MOUNTAIN_LEAN * sin(climb))
	result += 0.7 * sin(x * 0.11 + RATES[3] * distance + _offsets[3])
	var off: float = absf(x - 11.0 * sin(RATES[4] * distance + _offsets[4]) - 5.5 * sin(RATES[5] * distance + _offsets[5]))
	if off < 8.6:
		result -= 0.7 * smoothstep(-0.62, -0.2, sin(RATES[6] * distance + _offsets[6])) * (1.0 - smoothstep(5.8, 8.6, off))
	elif off > Route.NARROW:
		var outside: float = off - Route.width(distance)
		if outside > 0.0:
			result += bank(outside, wave, Route.wall(distance))
	# A ramp starts at least 60 m into its cell and ends in the same one.
	var into: float = fposmod(distance, KICKER_CELL)
	if into > 60.0 and into < 210.0:
		result += _kicker_height(x, distance)
	return result


## The mountains to both sides. The valley winds with the ice. A bank goes up to a terrace, where people and animals
## are, and then on to the peaks. In a gorge there are rock walls instead.
func edge(x: float, distance: float) -> float:
	var off: float = absf(x - path_x(distance))
	if off <= Route.NARROW:
		return 0.0
	var outside: float = off - Route.width(distance)
	if outside <= 0.0:
		return 0.0
	return bank(outside, sin(_phase(2, distance)), Route.wall(distance))


## How high the mountain is this far outside of the valley. "wave" makes the terrace higher and lower along the way.
static func bank(outside: float, wave: float, wall: float) -> float:
	var up: float = outside - 2.0
	var terrace: float = (4.3 + 0.7 * wave) * smoothstep(0.0, 4.5, up) + 0.12 * maxf(0.0, up - 4.0)
	var result: float = lerpf(terrace, 0.035 * outside * minf(outside, 30.0), smoothstep(16.0, 38.0, up))
	if wall > 0.0:
		result = lerpf(result, 2.4 * smoothstep(0.0, 6.0, up) + 34.0 * smoothstep(17.0, 31.0, up) + 0.5 * maxf(0.0, up - 22.0), wall)
	return result


## Metres to the right of the middle of the valley.
func off_middle(x: float, distance: float) -> float:
	return x - path_x(distance)


## The long climbs and deep valleys under the smaller hills.
func mountain(distance: float) -> float:
	var angle: float = _phase(7, distance)
	return MOUNTAIN * sin(angle - MOUNTAIN_LEAN * sin(angle))


## The land without the short hills, ramps and ice. The aeroplane and the parachute follow it. "height" is never more than
## 14 m above it between the banks.
func lie(distance: float) -> float:
	return mountain(distance) + (0.72 + 0.28 * sin(_phase(2, distance))) * 6.4 * sin(_phase(0, distance))


func lie_slope(distance: float) -> float:
	return lie(distance + 0.5) - lie(distance - 0.5)


## Flying height of the jetpack.
func cruise(distance: float) -> float:
	return mountain(distance) + CRUISE


## The distance of the n-th place where a wave reaches the given angle.
func when(wave: int, angle: float, n: int) -> float:
	return (fposmod(angle - _offsets[wave], TAU) + TAU * n) / RATES[wave]


## Rise per metre going forward.
func slope_forward(x: float, distance: float) -> float:
	return (height(x, distance + 0.5) - height(x, distance - 0.5))


## Rise per metre going right.
func slope_side(x: float, distance: float) -> float:
	return (height(x + 0.5, distance) - height(x - 0.5, distance))


## Centre of the blue ice ribbon, which marks the fast line.
func path_x(distance: float) -> float:
	return 11.0 * sin(RATES[4] * distance + _offsets[4]) + 5.5 * sin(RATES[5] * distance + _offsets[5])


## 0 on snow, 1 on ice.
func ice(x: float, distance: float) -> float:
	var present: float = smoothstep(-0.62, -0.2, sin(_phase(6, distance)))
	return present * (1.0 - smoothstep(5.8, 8.6, absf(x - path_x(distance))))


## Start distance, x, and lip height of the jump in a cell. Height is 0 if the cell has none.
func kicker(cell: int) -> Vector3:
	if cell < 1:
		return Vector3.ZERO
	if cell != _jump_cell:
		var start: float = cell * KICKER_CELL + 60.0 + 120.0 * roll(cell, 1)
		_jump = Vector3(start, path_x(start + KICKER_LENGTH), 3.4 + 2.2 * roll(cell, 2))
		_jump_cell = cell
	return _jump


## A repeatable random number from 0 to 1 for any index.
func roll(index: int, salt: int) -> float:
	return float(posmod(hash(Vector3i(index, salt, slope_seed)), 100003)) / 100003.0


func _kicker_height(x: float, distance: float) -> float:
	var jump: Vector3 = kicker(floori(distance / KICKER_CELL))
	var along: float = (distance - jump.x) / KICKER_LENGTH
	if jump.z <= 0.0 or along <= 0.0 or along >= 1.12:
		return 0.0
	var profile: float = along * along if along < 1.0 else 1.0 - (along - 1.0) / 0.12
	return jump.z * profile * (1.0 - smoothstep(KICKER_HALF_WIDTH - 1.5, KICKER_HALF_WIDTH + 1.0, absf(x - jump.y)))


func _phase(index: int, distance: float) -> float:
	return fposmod(RATES[index] * distance + _offsets[index], TAU)
