class_name SnowView
extends MeshInstance3D
## Draws the slope around the rider as one fixed grid. The shader gives it its shape,
## and a small texture holds the carved trail, one row per metre.

const CELL: float = 2.0
const BEHIND: float = 28.0
## Behind the camera the rows are further apart. They only show when the rider looks back at an avalanche.
const FAR_BEHIND: float = 124.0
const BEHIND_ROW: float = 4.0
## Rows get further apart where they are too small to see: until this many metres ahead, this far apart.
const ROWS: Array[Vector2] = [Vector2(160.0, 2.0), Vector2(256.0, 4.0), Vector2(384.0, 8.0)]
const HALF_COLUMNS: int = 48

## Kept between rides. Otherwise every return to the start would prepare the shader again.
const SHADER: Shader = preload("res://vfx/shaders/snow.gdshader")

@export var run: SlopeRun

var _material: ShaderMaterial = ShaderMaterial.new()
var _trail: TrailMap
var _trail_texture: ImageTexture


func _ready() -> void:
	mesh = _grid()
	_trail = TrailMap.new(Vector4(run.rider.x, 0.0, 1.0, 0.0))
	custom_aabb = AABB(Vector3(-120, -160, -420), Vector3(240, 340, 580))
	_trail_texture = ImageTexture.create_from_image(_trail.image)
	_material.shader = SHADER
	MoodLight.add(_material)
	_material.set_shader_parameter("noise_map", load("res://vfx/snow_noise.png"))
	_material.set_shader_parameter("trail_map", _trail_texture)
	# After the scenery, so that snow behind trees is not painted.
	_material.render_priority = 50
	material_override = _material


func _physics_process(_delta: float) -> void:
	var rider: SlopeRider = run.rider
	var turn: float = absf(rider.side_velocity) / run.tuning.side_speed
	var ice: float = run.terrain.ice(rider.x, rider.distance)
	# The skis of the plane are further apart.
	var wide: float = 1.5 if rider.plane.phase == PlaneRide.Phase.ROLL else 0.95 + 0.7 * turn
	var now: Vector4 = Vector4(rider.x, clampf(1.0 - (rider.y - run.terrain.height(rider.x, rider.distance)) / 0.5, 0.0, 1.0), wide, ice)
	if _trail.add(rider.distance, now):
		_trail_texture.update(_trail.image)


func _process(_delta: float) -> void:
	# The grid moves in whole steps of its widest rows against the snow, so hills do not shimmer.
	position.z = fposmod(run.view_distance, ROWS[-1].y)
	_material.set_shader_parameter("phases", run.terrain.phases(run.view_distance))
	_material.set_shader_parameter("travelled", fposmod(run.view_distance, 256.0))
	var cell: int = floori((run.view_distance - 30.0) / SlopeTerrain.KICKER_CELL)
	var jumps: PackedVector3Array = []
	for i: int in 2:
		var jump: Vector3 = run.terrain.kicker(cell + i)
		jumps.append(Vector3(jump.x - run.view_distance, jump.y, jump.z))
	_material.set_shader_parameter("jumps", jumps)
	_material.set_shader_parameter("route", Route.near(run.view_distance))
	var ground: float = run.terrain.height(run.view_x, run.view_distance)
	_material.set_shader_parameter("fallen", run.fallen)
	_material.set_shader_parameter("fallen_spots", run.fallen_spots)
	var plane: PlaneRide = run.rider.plane
	# In the plane and in the basket the rider has no shadow of their own, and in the leap a soft one.
	var lift: float = 900.0 if plane.is_seated() or run.rider.balloon.in_basket() else 2.0 if plane.phase == PlaneRide.Phase.BOARD else 0.0
	_material.set_shader_parameter("rider", Vector4(run.view_x, run.view_y + lift, ground, float(run.rider.grounded)))
	_material.set_shader_parameter("shade", run.shade)
	_material.set_shader_parameter("shape", run.shape)


func _grid() -> ArrayMesh:
	var points: PackedVector3Array = []
	var faces: PackedInt32Array = []
	var columns: int = HALF_COLUMNS * 2 + 1
	var lines: PackedFloat32Array = [-FAR_BEHIND]
	while lines[-1] < -BEHIND:
		lines.append(lines[-1] + BEHIND_ROW)
	for part: Vector2 in ROWS:
		while lines[-1] < part.x:
			lines.append(lines[-1] + part.y)
	for ahead: float in lines:
		for column: int in columns:
			points.append(Vector3((column - HALF_COLUMNS) * CELL, 0, -ahead))
	for row: int in lines.size() - 1:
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
