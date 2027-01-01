class_name RouteView
extends Node3D
## The things that belong to one kind of stretch only: fences and pennants at a race, rock walls and a rope bridge in a gorge,
## and strings of lamps. Everything is built once and moves on to the next round when the rider has passed.
## Nothing here can be hit: it stands beyond the banks or hangs high above.

const BEHIND: float = 75.0
const AHEAD: float = 420.0
const WALLS: ArrayMesh = preload("res://track/gorge.res")
const CLIFF: Shader = preload("res://vfx/shaders/cliff.gdshader")

## One MultiMesh, and where its things are: x from the edge of the valley (0 for the middle), metres along from the
## middle of the stretch, height above the ground, turn, and size.
class Row:
	var meshes: MultiMesh = MultiMesh.new()
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var spots: Array[Array] = []


@export var run: SlopeRun

var _rows: Array[Array] = [[], [], [], []]
var _groups: Array[Node3D] = []
var _next: PackedInt32Array = [0, 0, 0, 0]
var _at: PackedFloat32Array = [-1000.0, -1000.0, -1000.0, -1000.0]
var _solid: ShaderMaterial = ShaderMaterial.new()
var _cliff: ShaderMaterial = ShaderMaterial.new()
var _first_frames: int = 3


func _ready() -> void:
	_solid.shader = load("res://vfx/shaders/solid.gdshader") as Shader
	_solid.set_shader_parameter("vertex_colours", true)
	MoodLight.add(_solid)
	for kind: int in 4:
		var group: Node3D = Node3D.new()
		add_child(group)
		_groups.append(group)
	_build_race()
	_build_gorge()
	_build_lanterns()
	for kind: int in 4:
		_place(kind)
		# Drawn once, tiny, while loading.
		_groups[kind].scale = Vector3.ONE * 0.0005
		_groups[kind].position = Vector3(run.view_x, run.view_y + 1.0, 0.0)


func _build_race() -> void:
	var fence: Array[Array] = []
	var strings: Array[Array] = []
	for i: int in 13:
		for side: float in [-1.0, 1.0]:
			fence.append([side * 1.0, -72.0 + i * 12.0, 0.0, 0.0, 1.0])
	for i: int in 4:
		strings.append([0.0, -66.0 + i * 44.0, 0.0, 0.0, 1.0])
	_add(0, _fence(), _solid, fence)
	_add(0, _string([Color(1.0, 0.36, 0.26), Color(1.0, 0.80, 0.22), Color(0.22, 0.66, 0.95)], false), _solid, strings)


func _build_gorge() -> void:
	_cliff.shader = CLIFF
	_cliff.set_shader_parameter("noise_map", load("res://vfx/snow_noise.png"))
	MoodLight.add(_cliff)
	var walls: MeshInstance3D = MeshInstance3D.new()
	walls.mesh = WALLS
	walls.material_override = _cliff
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	walls.custom_aabb = AABB(Vector3(-110, -200, -170), Vector3(220, 400, 340))
	_groups[1].add_child(walls)
	_add(1, _bridge(), _solid, [[0.0, Route.BRIDGE, 21.0, 0.0, 1.0]])


func _build_lanterns() -> void:
	var strings: Array[Array] = []
	for i: int in 7:
		strings.append([0.0, -72.0 + i * 24.0, 0.0, 0.0, 1.0])
	_add(3, _string([Color(1.0, 0.86, 0.50), Color(1.0, 0.72, 0.36)], true), LifeLook.lamps(), strings)


func _add(kind: int, mesh: Mesh, material: Material, spots: Array[Array]) -> void:
	var row: Row = Row.new()
	row.spots = spots
	row.meshes.transform_format = MultiMesh.TRANSFORM_3D
	row.meshes.mesh = mesh
	row.meshes.instance_count = spots.size()
	row.node.multimesh = row.meshes
	row.node.material_override = material
	row.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	row.node.custom_aabb = AABB(Vector3(-90, -160, -170), Vector3(180, 340, 340))
	_groups[kind].add_child(row.node)
	_rows[kind].append(row)


func _process(_delta: float) -> void:
	if _first_frames > 0:
		_first_frames -= 1
		return
	for kind: int in 4:
		var group: Node3D = _groups[kind]
		if _at[kind] < run.view_distance - Route.HALVES[kind] - Route.BLEND - BEHIND:
			_next[kind] += 1
			_place(kind)
		group.scale = Vector3.ONE
		group.position = Vector3(0.0, 0.0, run.view_distance - _at[kind])
		group.visible = _at[kind] - Route.HALVES[kind] - Route.BLEND < run.view_distance + AHEAD
	if _groups[1].visible:
		_cliff.set_shader_parameter("phases", run.terrain.phases(run.view_distance))
		var number: int = _next[1] + posmod(run.terrain.slope_seed, 50)
		_cliff.set_shader_parameter("number", float(number))
		_cliff.set_shader_parameter("turned", 1.0 if number % 2 == 0 else -1.0)


func _place(kind: int) -> void:
	var middle: float = Route.middle(kind, _next[kind])
	var terrain: SlopeTerrain = run.terrain
	_at[kind] = middle
	for row: Row in _rows[kind]:
		for i: int in row.spots.size():
			var spot: Array = row.spots[i]
			var d: float = middle + (spot[1] as float)
			var out: float = spot[0]
			var x: float = terrain.path_x(d)
			var turn: float = -atan(terrain.path_x(d + 1.0) - x)
			var y: float
			if out == 0.0:
				# Level with the middle, so that it always hangs high enough.
				y = terrain.height(x, d)
			else:
				x += out + signf(out) * Route.width(d)
				y = terrain.height(x, d)
			var basis_: Basis = Basis(Vector3.UP, turn + (spot[3] as float))
			if out != 0.0 and spot[4] == 1.0:
				# A fence follows the slope.
				basis_ = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, atan(terrain.slope_forward(x, d)))
			row.meshes.set_instance_transform(i, Transform3D(basis_.scaled(Vector3.ONE * (spot[4] as float)), Vector3(x, y + (spot[2] as float), middle - d)))


## Twelve metres of fence with a red net and a white edge.
static func _fence() -> ArrayMesh:
	var kit: MeshKit = MeshKit.new()
	for i: int in 4:
		var z: float = -6.0 + i * 4.0
		kit.ring(Vector3(0, -1.2, z), Vector3(0, 1.5, z), 0.07, 0.07, 5, Color(0.93, 0.95, 1.0))
	for way: float in [-1.0, 1.0]:
		var inside: Vector3 = Vector3(-way, 0.7, 0)
		for part: Array in [[0.15, 1.05, Color(0.92, 0.24, 0.20)], [1.05, 1.28, Color(0.96, 0.97, 1.0)]]:
			var a: Vector3 = Vector3(way * 0.03, part[0] as float, -6.4)
			var b: Vector3 = Vector3(way * 0.03, part[1] as float, -6.4)
			var c: Vector3 = a + Vector3(0, 0, 12.8)
			var d: Vector3 = b + Vector3(0, 0, 12.8)
			kit.face(a, b, c, inside, part[2] as Color)
			kit.face(b, d, c, inside, part[2] as Color)
	return kit.done()


## Two tall poles on the banks with a string between them, high over the valley: pennants, or lamps that shine.
static func _string(colours: Array[Color], lamps: bool) -> ArrayMesh:
	const HALF: float = 26.0
	const HIGH: float = 19.0
	const SAG: float = 4.0
	const PIECES: int = 22
	var kit: MeshKit = MeshKit.new()
	var wood: Color = Color(0.34, 0.24, 0.17, 0.0)
	for side: float in [-1.0, 1.0]:
		kit.ring(Vector3(side * HALF, -3.0, 0), Vector3(side * HALF, HIGH + 0.6, 0), 0.24, 0.15, 6, wood)
	var line: PackedVector3Array = []
	for i: int in PIECES + 1:
		var part: float = i * 2.0 / PIECES - 1.0
		line.append(Vector3(part * HALF, HIGH - SAG * (1.0 - part * part), 0.0))
	for i: int in PIECES:
		for way: Vector3 in [Vector3(0, 0, 0.05), Vector3(0, 0, -0.05)]:
			var up: Vector3 = Vector3(0, 0.05, 0)
			kit.face(line[i] - up, line[i] + up, line[i + 1] + up, line[i] - way, wood)
			kit.face(line[i] - up, line[i + 1] + up, line[i + 1] - up, line[i] - way, wood)
		var middle: Vector3 = line[i].lerp(line[i + 1], 0.5)
		var colour: Color = colours[i % colours.size()]
		if lamps:
			# Above 0.95 in alpha it is a lamp for life.gdshader.
			colour.a = 1.0
			kit.ring(middle - Vector3(0, 0.75, 0), middle - Vector3(0, 0.38, 0), 0.0, 0.32, 6, colour)
			kit.ring(middle - Vector3(0, 0.38, 0), middle, 0.32, 0.0, 6, colour)
		else:
			for way: float in [-0.5, 0.5]:
				kit.face(line[i], line[i + 1], middle - Vector3(0, 1.5, 0), middle + Vector3(0, 0, way), colour)
	return kit.done()


## A hanging bridge of planks and ropes from wall to wall.
static func _bridge() -> ArrayMesh:
	const HALF: float = 29.0
	const PLANKS: int = 48
	var kit: MeshKit = MeshKit.new()
	var wood: Color = Color(0.50, 0.35, 0.23)
	var rope: Color = Color(0.72, 0.60, 0.42)
	var last: Vector3 = Vector3.ZERO
	for i: int in PLANKS + 1:
		var part: float = i * 2.0 / PLANKS - 1.0
		var at: Vector3 = Vector3(part * HALF, 4.5 * part * part, 0.0)
		var tone: Color = wood.lightened(0.10 * (i % 3)).darkened(0.06 * (i % 2))
		for way: float in [-1.0, 1.0]:
			var up: Vector3 = Vector3(0, way * 0.07, 0)
			var a: Vector3 = at + up + Vector3(-0.5, 0, -1.1)
			var b: Vector3 = at + up + Vector3(0.5, 0, -1.1)
			var c: Vector3 = at + up + Vector3(-0.5, 0, 1.1)
			var d: Vector3 = at + up + Vector3(0.5, 0, 1.1)
			kit.face(a, b, c, at, tone, 0.9)
			kit.face(b, d, c, at, tone, 0.9)
			var front: Vector3 = Vector3(0, 0, way * 1.1)
			kit.face(at + front + Vector3(-0.5, -0.07, 0), at + front + Vector3(0.5, -0.07, 0), at + front + Vector3(0, 0.10, 0), at, tone)
		if i > 0:
			for side: float in [-1.15, 1.15]:
				for high: float in [0.0, 1.3]:
					_rope(kit, last + Vector3(0, high, side), at + Vector3(0, high, side), rope)
				if i % 2 == 0:
					_rope(kit, at + Vector3(0, 0, side), at + Vector3(0.04, 1.3, side), rope)
		last = at
	return kit.done()


static func _rope(kit: MeshKit, from: Vector3, to: Vector3, colour: Color) -> void:
	var up: Vector3 = (to - from).normalized().cross(Vector3.BACK) * 0.055
	for way: float in [-1.0, 1.0]:
		var inside: Vector3 = (from + to) * 0.5 - Vector3(0, 0, way)
		kit.face(from - up, from + up, to + up, inside, colour)
		kit.face(from - up, to + up, to - up, inside, colour)
