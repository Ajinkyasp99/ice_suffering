class_name SnowView
extends MeshInstance3D
## Draws the slope around the rider as one fixed grid. The shader gives it its shape,
## and a small texture holds the carved trail, one row per metre.

const CELL: float = 2.0
const AHEAD: int = 190
const BEHIND: int = 14
const HALF_COLUMNS: int = 48
const TRAIL_ROWS: int = 256

## Kept between rides. Otherwise every return to the start would prepare the shader again.
const SHADER: Shader = preload("res://vfx/shaders/snow.gdshader")

@export var run: SlopeRun

var _material: ShaderMaterial = ShaderMaterial.new()
var _trail: Image = Image.create_empty(TRAIL_ROWS, 1, false, Image.FORMAT_RGBAH)
var _trail_texture: ImageTexture
var _trail_row: int = 0
var _trail_from: Vector4 = Vector4.ZERO


func _ready() -> void:
	mesh = _grid()
	# Empty rows still need a width, because the shader divides by it.
	_trail.fill(Color(run.rider.x, 0.0, 1.0, 0.0))
	_trail_from = Vector4(run.rider.x, 0.0, 1.0, 0.0)
	custom_aabb = AABB(Vector3(-120, -120, -420), Vector3(240, 240, 480))
	_trail_texture = ImageTexture.create_from_image(_trail)
	_material.shader = SHADER
	_material.set_shader_parameter("noise_map", load("res://vfx/snow_noise.png"))
	_material.set_shader_parameter("trail_map", _trail_texture)
	# After the scenery, so that snow behind trees is not painted.
	_material.render_priority = 50
	material_override = _material


func _physics_process(_delta: float) -> void:
	var rider: SlopeRider = run.rider
	var turn: float = absf(rider.side_velocity) / run.tuning.side_speed
	var ice: float = run.terrain.ice(rider.x, rider.distance)
	var now: Vector4 = Vector4(rider.x, clampf(1.0 - (rider.y - run.terrain.height(rider.x, rider.distance)) / 0.5, 0.0, 1.0), 0.95 + 0.7 * turn, ice)
	var row: int = floori(rider.distance)
	var steps: int = row - _trail_row
	if steps <= 0:
		return
	for i: int in range(1, steps + 1):
		var spot: Vector4 = _trail_from.lerp(now, float(i) / steps)
		_trail.set_pixel(posmod(_trail_row + i, TRAIL_ROWS), 0, Color(spot.x, spot.y, spot.z, spot.w))
	_trail_row = row
	_trail_from = now
	_trail_texture.update(_trail)


func _process(_delta: float) -> void:
	# The grid moves in whole cells against the snow, so hills do not shimmer.
	position.z = fposmod(run.view_distance, CELL)
	_material.set_shader_parameter("phases", run.terrain.phases(run.view_distance))
	_material.set_shader_parameter("travelled", fposmod(run.view_distance, 256.0))
	var cell: int = floori((run.view_distance - 30.0) / SlopeTerrain.KICKER_CELL)
	var jumps: PackedVector3Array = []
	for i: int in 2:
		var jump: Vector3 = run.terrain.kicker(cell + i)
		jumps.append(Vector3(jump.x - run.view_distance, jump.y, jump.z))
	_material.set_shader_parameter("jumps", jumps)
	var ground: float = run.terrain.height(run.view_x, run.view_distance)
	_material.set_shader_parameter("fallen", run.fallen)
	_material.set_shader_parameter("fallen_spots", run.fallen_spots)
	_material.set_shader_parameter("rider", Vector4(run.view_x, run.view_y, ground, float(run.rider.grounded)))


func _grid() -> ArrayMesh:
	var points: PackedVector3Array = []
	var faces: PackedInt32Array = []
	var columns: int = HALF_COLUMNS * 2 + 1
	for row: int in AHEAD + BEHIND + 1:
		for column: int in columns:
			points.append(Vector3((column - HALF_COLUMNS) * CELL, 0, (BEHIND - row) * CELL))
	for row: int in AHEAD + BEHIND:
		for column: int in columns - 1:
			var a: int = row * columns + column
			faces.append_array([a, a + columns, a + 1, a + 1, a + columns, a + columns + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = faces
	var result: ArrayMesh = ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
