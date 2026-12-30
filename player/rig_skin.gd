class_name RigSkin
extends MeshInstance3D
## Bends a sculpted character with plain nodes: each bone is a Node3D that can be turned, moved or given children.

var bones: Dictionary[StringName, Node3D] = {}
## From each bone to its far end.
var ends: Dictionary[StringName, Vector3] = {}
## Set to false for a figure that keeps one pose. Call show_pose() once.
var live: bool = true

var _order: Array[Node3D] = []
var _parents: PackedInt32Array
var _to_bone: Array[Transform3D] = []
var _now: Array[Transform3D] = []
var _skeleton: RID
## Joints that are not in the scene tree.
var _loose: Array[Node3D] = []


func _init(from: CharacterMesh, material: Material) -> void:
	mesh = from.mesh
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The engine only knows the size at rest, and arms and tails reach further.
	custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	skeleton = NodePath("")
	_parents = from.parents
	for i: int in from.bones.size():
		var up: int = _parents[i]
		var node: Node3D = ShapeKit.group(self if up < 0 else _order[up], from.places[i] - (Vector3.ZERO if up < 0 else from.places[up]))
		_order.append(node)
		_to_bone.append(Transform3D(Basis.IDENTITY, -from.places[i]))
		_now.append(Transform3D.IDENTITY)
		bones[from.bones[i]] = node
		ends[from.bones[i]] = from.ends[i]
	_skeleton = RenderingServer.skeleton_create()
	RenderingServer.skeleton_allocate_data(_skeleton, _order.size())


func _ready() -> void:
	RenderingServer.instance_attach_skeleton(get_instance(), _skeleton)
	show_pose()


## Children run after their parents, so the pose of this picture is already set.
func _process(_delta: float) -> void:
	if live:
		show_pose()


func show_pose() -> void:
	for i: int in _order.size():
		var up: int = _parents[i]
		_now[i] = _order[i].transform if up < 0 else _now[up] * _order[i].transform
		RenderingServer.skeleton_bone_set_transform(_skeleton, i, _now[i] * _to_bone[i])


## Takes the joints out of the scene tree, for a figure that carries nothing. The engine then no longer goes through all
## of them each time the figure moves. Set "live" to false, too.
func loosen() -> void:
	for i: int in _order.size():
		if _parents[i] < 0:
			remove_child(_order[i])
			_loose.append(_order[i])


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if _skeleton.is_valid():
		RenderingServer.free_rid(_skeleton)
	for joint: Node3D in _loose:
		joint.free()
