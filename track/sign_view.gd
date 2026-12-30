class_name SignView
extends Node3D
## Draws the sign boards that are near. A few nodes are reused, so nothing is created during a run.

const POOL: int = 7
const BOARDS: Dictionary[StringName, ArrayMesh] = {
	&"jump": preload("res://items/models/sign_jump.res"),
	&"left": preload("res://items/models/sign_left.res"),
	&"right": preload("res://items/models/sign_right.res"),
	&"drop": preload("res://items/models/sign_drop.res"),
}

@export var run: SlopeRun

var _nodes: Array[MeshInstance3D] = []
var _distances: PackedFloat32Array = []
var _next: int = 0


func _ready() -> void:
	for i: int in POOL:
		var node: MeshInstance3D = ItemLook.add(self, BOARDS[&"jump"], ItemLook.scenery())
		node.visible = false
		_nodes.append(node)
		_distances.append(-1000.0)
	run.board_ahead.connect(_place)
	for board: TrailSigns.Board in run.boards:
		_place(board)


func _place(board: TrailSigns.Board) -> void:
	var node: MeshInstance3D = _nodes[_next]
	node.mesh = BOARDS[board.kind]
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
