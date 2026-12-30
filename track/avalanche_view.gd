class_name AvalancheView
extends MultiMeshInstance3D
## The cloud of snow that chases the rider: soft puffs that boil up out of its nose, lean over it and fall behind, and
## lumps of snow that tumble in front. In the middle it stays behind the rider, and its sides run ahead, where they can
## be seen while riding. Between rock walls there is no room for that: there all of it comes from behind, from wall to
## wall. A fixed pool: nothing is created during a run.

## Puffs of the nose, of the big cloud behind it, and thin powder that blows ahead along the ground.
const NOSE: int = 190
const BODY: int = 80
const MIST: int = 50
const PUFFS: int = NOSE + BODY + MIST
const LUMPS: int = 60
## Numbers of one puff in the buffer of the MultiMesh: three rows of the place, and its look.
const STRIDE: int = 16

## Metres behind the rider where it comes into sight.
const FAR: float = 104.0
const HALF_WIDTH: float = 45.0
## How far the sides run ahead of the middle, once it is close.
const FLANK: float = 88.0
## The sides are level with FLANK this many metres from the middle. A tall screen shows less, so there it is closer.
const REACH: float = 35.0
const REACH_TALL: float = 22.0
## The sides never run further ahead of the rider than this.
const MOST_AHEAD: float = 68.0
## Snow that is level with the rider or ahead stays this far from the rider's line, and further ahead from the ice, plus
## its own size.
const CLEAR: float = 7.5
## The sides fall back when rock walls are this many metres ahead.
const SEE_WALLS: float = 150.0
## The rock faces of tools/godot/bake_gorge.gd begin this far outside of the valley, and no puff is bigger between them.
const ROCK: float = 4.8
const BIGGEST: float = 9.0
const SETTLED: float = 0.06
## The ground is measured every so many metres along the slope, from behind the rider to ahead.
const GROUND_STEP: float = 7.0
const GROUND_FROM: float = 175.0
const GROUND_COUNT: int = 42

const SHADER: Shader = preload("res://vfx/shaders/cloud.gdshader")
const PICTURE: Texture2D = preload("res://vfx/puffs.png")

@export var run: SlopeRun

var _shown: float = FAR
var _power: float = 0.0
var _flank: float = 0.0
var _middle: float = 0.0
var _reach: float = REACH
## 1 while the way ahead of the rider is kept clear, 0 when the snow rolls over a fallen rider.
var _lane: float = 1.0
var _clock: float = 0.0
## How fast the snow boils. It settles when it has come to rest.
var _churn: float = 1.0
var _material: ShaderMaterial = ShaderMaterial.new()
var _lumps: MultiMesh = MultiMesh.new()
var _lump_node: MultiMeshInstance3D = MultiMeshInstance3D.new()
## Random numbers from 0 to 1 that are drawn once.
var _dice: PackedFloat32Array = []
## For each puff: how often it starts again in a second, and where in that it began.
var _often: PackedFloat64Array = []
var _began: PackedFloat64Array = []
var _ground: PackedFloat32Array = []
## The middle and half the width of the valley, and its rock walls, at the same places.
var _valley: PackedVector3Array = []
## The number of the first measured place. All of them stay where they are, so only new ones have to be measured.
var _first_place: int = -1000000
## Metres from the rider back to that place.
var _back: float = GROUND_FROM
## Eight numbers for each puff that is in the picture: x, y, z, size, and its look.
var _puffs: PackedFloat32Array = []
var _buffer: PackedFloat32Array = []
var _first_frames: int = 3


func _ready() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 21
	for i: int in 4096:
		_dice.append(rng.randf())
	for i: int in PUFFS:
		var own: float = _roll(i, 0, 5)
		_often.append(1.0 / (lerpf(1.7, 2.9, own) if i < NOSE else lerpf(5.0, 8.0, own) if i < NOSE + BODY else lerpf(1.1, 1.9, own)))
		_began.append(_roll(i, 0, 6))
	_ground.resize(GROUND_COUNT)
	_valley.resize(GROUND_COUNT)
	_puffs.resize(PUFFS * 8)
	_buffer.resize(PUFFS * STRIDE)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = PUFFS
	_material.shader = SHADER
	_material.set_shader_parameter("puffs", PICTURE)
	MoodLight.add(_material)
	material_override = _material
	custom_aabb = AABB(Vector3(-150, -150, -200), Vector3(300, 350, 450))
	_add_lumps()
	_middle = run.view_x
	# Drawn once, tiny, while loading. Otherwise the first avalanche would stop the picture for a moment.
	for i: int in LUMPS:
		_lumps.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(run.view_x, run.view_y + 1.0, 0.0)))
	multimesh.visible_instance_count = 1
	multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(run.view_x, run.view_y + 1.0, 0.0)))
	multimesh.set_instance_custom_data(0, Color(0, 0, 1, 5))
	run.avalanche.started.connect(func() -> void:
		visible = true
		_first_frames = 0
		_shown = FAR
		_power = 0.0
		_flank = 0.0
		_lane = 1.0
		_churn = 1.0
		_middle = run.view_x)


## Round and white, so that it is snow and not one more rock.
func _add_lumps() -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.7
	ball.radial_segments = 8
	ball.rings = 4
	_lumps.transform_format = MultiMesh.TRANSFORM_3D
	_lumps.mesh = ball
	_lumps.instance_count = LUMPS
	_lump_node.multimesh = _lumps
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load("res://vfx/shaders/solid.gdshader") as Shader
	paint.set_shader_parameter("vertex_colours", true)
	paint.set_shader_parameter("tint", Color(0.96, 0.98, 1.0))
	MoodLight.add(paint)
	_lump_node.material_override = paint
	_lump_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lump_node.custom_aabb = custom_aabb
	add_child(_lump_node)


func _process(delta: float) -> void:
	if not visible:
		return
	if _first_frames > 0:
		_first_frames -= 1
		visible = _first_frames > 0
		return
	_churn = move_toward(_churn, SETTLED if run.buried else 1.0, delta / 2.2)
	_clock += delta * _churn
	_follow(delta)
	if _power <= 0.0:
		visible = false
		return
	_measure_ground()
	_material.set_shader_parameter("clock", fposmod(_clock, 600.0))
	var camera: Camera3D = get_viewport().get_camera_3d()
	_place_puffs(camera.position, -camera.basis.z)
	_place_lumps()


## How near, how strong and how wide the cloud is now.
func _follow(delta: float) -> void:
	var wall: Avalanche = run.avalanche
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_reach = lerpf(REACH_TALL, REACH, smoothstep(0.6, 1.2, screen.x / maxf(screen.y, 1.0)))
	_middle = lerpf(_middle, run.view_x, 1.0 - exp(-1.5 * delta))
	_lane = move_toward(_lane, 0.0 if run.rider.has_crashed else 1.0, delta / 0.8)
	if run.buried:
		# It rolls over the rider and comes to rest.
		_shown = lerpf(_shown, -16.0, 1.0 - exp(-2.2 * delta))
		_flank = lerpf(_flank, 0.0, 1.0 - exp(-3.0 * delta))
		return
	if wall.is_fright():
		_shown = lerpf(FAR, wall.gap, smoothstep(0.0, 0.42, wall.fright_part()))
	elif wall.is_on():
		_shown = lerpf(_shown, wall.gap, 1.0 - exp(-(9.0 if run.rider.has_crashed else 3.0) * delta))
	else:
		_shown += delta * 26.0
	_power = move_toward(_power, 1.0 if wall.is_on() else 0.0, delta / (0.7 if wall.is_on() else 3.2))
	var wide: float = FLANK * _power * float(not wall.is_fright()) * (1.0 - _walls_near())
	_flank = lerpf(_flank, wide, 1.0 - exp(-(0.9 if wide > _flank else 1.6) * delta))


## 1 when rock walls stand beside the rider or soon will.
func _walls_near() -> float:
	var most: float = 0.0
	for i: int in 9:
		most = maxf(most, Route.wall(run.view_distance - 10.0 + i * (SEE_WALLS + 10.0) / 8.0))
	return smoothstep(0.0, 0.3, most)


## The height of the snow in the middle of the slope, from behind the rider to ahead.
func _measure_ground() -> void:
	var first: int = floori((run.view_distance - GROUND_FROM) / GROUND_STEP)
	_back = run.view_distance - first * GROUND_STEP
	var moved: int = first - _first_place
	if moved == 0:
		return
	_first_place = first
	var kept: int = GROUND_COUNT - moved if moved > 0 and moved < GROUND_COUNT else 0
	for i: int in kept:
		_valley[i] = _valley[i + moved]
		_ground[i] = _ground[i + moved]
	for i: int in range(kept, GROUND_COUNT):
		var at: float = (first + i) * GROUND_STEP
		_valley[i] = Vector3(run.terrain.path_x(at), Route.width(at), Route.wall(at))
		_ground[i] = run.terrain.height(_valley[i].x, at)


func _valley_at(z: float) -> Vector3:
	var at: float = clampf((_back - z) / GROUND_STEP, 0.0, GROUND_COUNT - 1.001)
	var i: int = int(at)
	return _valley[i].lerp(_valley[i + 1], at - i)


## The line that must stay in sight: the rider's own, and further ahead the ice.
func _line_at(z: float, ice: float) -> float:
	return lerpf(run.view_x, ice, smoothstep(0.0, 45.0, -z))


## Between rock walls, brings something of this size to a place between them. "off" and the result are metres from the
## middle of the valley, "tight" is 0 in the open and 1 between the walls.
static func squeeze(off: float, size: float, width: float, tight: float) -> float:
	var room: float = maxf(0.0, width + ROCK - size)
	return lerpf(off, clampf(off * room / HALF_WIDTH, -room, room), tight)


## "valley" is what _valley_at() says for the same z.
func _ground_at(x: float, z: float, valley: Vector3) -> float:
	var at: float = clampf((_back - z) / GROUND_STEP, 0.0, GROUND_COUNT - 1.001)
	var i: int = int(at)
	var outside: float = absf(x - valley.x) - valley.y
	return lerpf(_ground[i], _ground[i + 1], at - i) + (SlopeTerrain.bank(outside, 0.0, valley.z) if outside > 0.0 else 0.0)


## How far behind the rider the nose of the snow is here.
func _edge(x: float) -> float:
	var side: float = minf(absf(x - _middle) / _reach, 1.3)
	return maxf(_shown - _flank * side * sqrt(side), minf(_shown, -MOST_AHEAD)) + 2.6 * sin(x * 0.19 + _clock * 0.7) + 1.7 * sin(x * 0.43 - _clock * 1.1)


func _roll(i: int, turn: int, salt: int) -> float:
	return _dice[(i * 7 + turn * 131 + salt * 1031) & 4095]


func _place_puffs(eye: Vector3, ahead: Vector3) -> void:
	var tall: float = lerpf(0.35, 1.0, _power)
	var big: float = lerpf(0.6, 1.0, _power)
	var there: float = smoothstep(0.0, 0.25, _power)
	var keys: PackedInt64Array = []
	for i: int in PUFFS:
		var kind: int = 0 if i < NOSE else 1 if i < NOSE + BODY else 2
		var age: float = _clock * _often[i] + _began[i]
		var turn: int = int(age)
		var part: float = age - turn
		# The same numbers as from _roll().
		var dice: int = i * 7 + turn * 131
		var a: float = _dice[(dice + 1031) & 4095]
		var b: float = _dice[(dice + 2062) & 4095]
		var c: float = _dice[(dice + 3093) & 4095]
		var d: float = _dice[(dice + 4124) & 4095]
		var x: float = _middle + (fmod(i * 0.618034 + a * 0.06, 1.0) * 2.0 - 1.0) * HALF_WIDTH
		var z: float = _edge(x)
		var size: float
		var lift: float
		var show: float
		var mist: float = 0.0
		if kind == 0:
			# Rolls forward to the nose, leans over it, and only then is left behind.
			z += lerpf(20.0 * (0.5 + c), -2.0, smoothstep(0.0, 0.62, part)) + 12.0 * smoothstep(0.62, 1.0, part) * (0.5 + c)
			size = lerpf(2.4, 10.4, pow(part, 0.65)) * (0.7 + 0.6 * d) * big
		elif kind == 1:
			# The big cloud rolls forward too.
			z += 17.0 + 42.0 * (1.0 - part) * (0.5 + 0.6 * c) + 9.0 * d
			size = lerpf(11.0, 21.0, part) * (0.75 + 0.5 * d) * big
		else:
			z -= 13.0 * part * (0.5 + c)
			size = lerpf(1.6, 5.2, part) * (0.7 + 0.6 * d)
		# Most of it is behind the camera while riding. Asked once before the hard work, with room to be brought sideways.
		if (z - eye.z) * ahead.z + absf(ahead.x) * (absf(x - eye.x) + HALF_WIDTH) < -size - 4.0:
			continue
		var valley: Vector3 = _valley_at(z)
		var tight: float = smoothstep(0.0, 0.3, valley.z)
		size = lerpf(size, minf(size, BIGGEST), tight)
		x = valley.x + squeeze(x - valley.x, size, valley.y, tight)
		if (x - eye.x) * ahead.x + (z - eye.z) * ahead.z < -size - 4.0:
			continue
		if kind == 2:
			lift = 0.7 + 1.5 * part
			show = 0.42 * smoothstep(0.0, 0.2, part) * (1.0 - smoothstep(0.4, 1.0, part))
			mist = 0.8
		else:
			var side: float = absf(x - _middle) / HALF_WIDTH
			var crest: float = (1.0 - 0.45 * side * sqrt(side)) * (0.78 + 0.34 * sin(x * 0.13 + _clock * 0.35) * sin(x * 0.05 - _clock * 0.2 + 2.0)) * tall
			# Swells that run forward through the snow.
			crest *= 1.0 + 0.24 * sin(z * 0.10 + _clock * 2.4 + x * 0.05)
			if kind == 0:
				lift = (1.0 - (1.0 - part) * (1.0 - part)) * 25.0 * crest * (0.25 + 0.75 * b)
				show = smoothstep(0.0, 0.14, part) * (1.0 - smoothstep(0.68, 1.0, part))
				mist = 0.25 * (1.0 - smoothstep(0.0, 0.3, part))
			else:
				lift = (10.0 + 36.0 * b * (0.4 + 0.6 * part)) * crest
				show = 0.96 * smoothstep(0.0, 0.2, part) * (1.0 - smoothstep(0.7, 1.0, part))
		var line: float = _line_at(z, valley.x)
		var beside: float = smoothstep(18.0, 6.0, z) * _lane
		var least: float = (CLEAR + size) * beside
		if absf(x - line) < least:
			x = lerpf(line + (-least if x < line else least), x, tight)
			# Between rock walls it cannot make way to the side.
			show *= 1.0 - tight * beside
		var y: float = _ground_at(x, z, valley) + lift + size * 0.22
		var n: int = i * 8
		_puffs[n] = x
		_puffs[n + 1] = y
		_puffs[n + 2] = z
		_puffs[n + 3] = size
		_puffs[n + 4] = a * TAU + (-1.0 if b < 0.5 else 1.0) * part * (0.5 if kind == 1 else 1.0)
		_puffs[n + 5] = floorf(c * 3.999) + mist * 0.9
		_puffs[n + 6] = show * there
		_puffs[n + 7] = lift + size * 0.22
		# The furthest first, so that they cover each other in the right order.
		keys.append((int(eye.distance_squared_to(Vector3(x, y, z)) * 16.0) << 10) | i)
	keys.sort()
	var count: int = keys.size()
	for slot: int in count:
		var n: int = (keys[count - 1 - slot] & 1023) * 8
		var to: int = slot * STRIDE
		var size: float = _puffs[n + 3]
		_buffer[to] = size
		_buffer[to + 3] = _puffs[n]
		_buffer[to + 5] = size
		_buffer[to + 7] = _puffs[n + 1]
		_buffer[to + 10] = size
		_buffer[to + 11] = _puffs[n + 2]
		_buffer[to + 12] = _puffs[n + 4]
		_buffer[to + 13] = _puffs[n + 5]
		_buffer[to + 14] = _puffs[n + 6]
		_buffer[to + 15] = _puffs[n + 7]
	multimesh.buffer = _buffer
	multimesh.visible_instance_count = count


## Broken lumps of snow that jump and tumble in the nose.
func _place_lumps() -> void:
	for i: int in LUMPS:
		var age: float = _clock / lerpf(0.7, 1.35, _roll(i, 0, 7)) + _roll(i, 0, 8)
		var turn: int = int(age)
		var part: float = age - turn
		var x: float = _middle + (fmod(i * 0.618034, 1.0) * 2.0 - 1.0) * 40.0 + (_roll(i, turn, 1) - 0.5) * 3.0 * part
		var z: float = _edge(x) + 2.5 - lerpf(4.0, 10.0, _roll(i, turn, 3)) * part * (1.6 - part)
		var size: float = lerpf(0.14, 0.75, pow(_roll(i, 0, 9), 2.2)) * smoothstep(0.0, 0.12, part) * (1.0 - smoothstep(0.88, 1.0, part)) * _power
		var valley: Vector3 = _valley_at(z)
		x = valley.x + squeeze(x - valley.x, size, valley.y, smoothstep(0.0, 0.3, valley.z))
		# Nothing that looks like something to steer around.
		if z < 10.0 and absf(x - _line_at(z, valley.x)) < CLEAR:
			size = 0.0
		var high: float = lerpf(0.4, 2.6, _roll(i, turn, 2) * _roll(i, turn, 2))
		var place: Vector3 = Vector3(x, _ground_at(x, z, valley) + 4.0 * high * part * (1.0 - part) + size * 0.4, z)
		var spin: Basis = Basis.from_euler(Vector3(-_clock * (3.0 + 5.0 * _roll(i, 0, 1)), i, _clock * 2.0 * (_roll(i, 0, 2) - 0.5)))
		_lumps.set_instance_transform(i, Transform3D(spin.scaled(Vector3.ONE * maxf(size, 0.001)), place))
