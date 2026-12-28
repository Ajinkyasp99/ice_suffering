class_name SignView
extends Node3D
## Draws the sign boards that are near. A few nodes are reused, so nothing is created during a run.

const POOL: int = 7
## Drawn at half of the model size, so that signs never block the view.
const SIZE: float = 0.5

@export var run: SlopeRun

var _meshes: Dictionary[StringName, ArrayMesh] = {}
var _nodes: Array[MeshInstance3D] = []
var _distances: PackedFloat32Array = []
var _next: int = 0


func _ready() -> void:
	for kind: StringName in [&"jump", &"left", &"right", &"drop"]:
		_meshes[kind] = MeshKit.sign_board(kind)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://vfx/shaders/solid.gdshader") as Shader
	material.set_shader_parameter("vertex_colours", true)
	MoodLight.add(material)
	for i: int in POOL:
		var node: MeshInstance3D = MeshInstance3D.new()
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.scale = Vector3.ONE * SIZE
		node.visible = false
		add_child(node)
		_nodes.append(node)
		_distances.append(-1000.0)
	run.board_ahead.connect(_place)
	for board: TrailSigns.Board in run.boards:
		_place(board)


func _place(board: TrailSigns.Board) -> void:
	var node: MeshInstance3D = _nodes[_next]
	node.mesh = _meshes[board.kind]
	node.position = Vector3(board.x, run.terrain.height(board.x, board.distance), 0.0)
	# Turned a little towards the ice.
	node.rotation.y = -0.2 * signf(board.x - run.terrain.path_x(board.distance))
	_distances[_next] = board.distance
	_next = (_next + 1) % POOL


func _process(_delta: float) -> void:
	for i: int in POOL:
		var ahead: float = _distances[i] - run.view_distance
		_nodes[i].position.z = -ahead
		_nodes[i].visible = ahead > -20.0 and ahead < 380.0
