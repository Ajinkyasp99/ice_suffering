class_name GhostView
extends Node3D
## Draws the ghost of the best run: a pale copy of its rider and ride. Each is one joined mesh, so it costs little.

## Nearer than this the ghost is gone, so that it never hides a tree. It is whole again at the second distance.
const GONE_WITHIN: float = 2.5
const WHOLE_FROM: float = 4.5
## Once it is behind the rider it would stand in front of the camera, so it leaves between these two.
const LEAVES_BEHIND: float = 3.0
const GONE_BEHIND: float = 8.0
const AHEAD: float = 200.0
## It leaves softly over this many metres before that.
const SOFT: float = 15.0
## The marker over its head comes when the ghost is this far ahead, and grows with the distance.
const MARKER_FROM: float = 8.0
const MARKER_FULL: float = 16.0
const FALL_SECONDS: float = 1.1
const LEAVE_SECONDS: float = 0.5
## Turn around the middle of the body, not around the feet.
const MIDDLE: Vector3 = Vector3(0.0, 1.25, 0.0)

@export var run: SlopeRun

static var _material: ShaderMaterial
## Ride id to mesh, and "character/kind of ride" to mesh. Built once, then used by the next rides too.
static var _rides: Dictionary[StringName, ArrayMesh] = {}
static var _people: Dictionary[String, ArrayMesh] = {}
static var _arrow: ArrayMesh

var _ride: MeshInstance3D
var _person: MeshInstance3D
var _marker: MeshInstance3D
var _sitting_at: Vector3
var _lie: float = 0.0
var _bank: float = 0.0
var _pitch: float = 0.0
var _first_frames: int = 3


func _ready() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://vfx/shaders/ghost.gdshader") as Shader
		MoodLight.add(_material)
	var track: GhostTrack = Profile.shared().ghost(Weekly.chosen, run.run_seed)
	if track == null:
		visible = false
		set_process(false)
		return
	var catalog: Catalog = Profile.shared().catalog
	# A ghost of something that is no longer in the game wears the first one.
	var ride: RideDef = catalog.find_ride(track.ride)
	var character: CharacterDef = catalog.find_character(track.character)
	_build(ride if ride != null else catalog.rides[0], character if character != null else catalog.characters[0])


func _build(ride: RideDef, character: CharacterDef) -> void:
	if not _rides.has(ride.id):
		var root: Node3D = Node3D.new()
		RideModel.build(root, ride)
		_rides[ride.id] = _mesh_of(root)
	var key: String = "%s/%s" % [character.id, ride.kind]
	if not _people.has(key):
		_people[key] = _person_mesh(character, ride.kind)
	_ride = _show_mesh(_rides[ride.id])
	_person = _show_mesh(_people[key])
	if _arrow == null:
		var root: Node3D = Node3D.new()
		ShapeKit.add(root, ShapeKit.cone(0.0, 0.8, 0.5), Color.BLACK)
		ShapeKit.merge(root)
		_arrow = _mesh_of(root)
	_marker = _show_mesh(_arrow)
	# Stays upright over the ghost through every flip.
	_marker.top_level = true
	_sitting_at = Vector3(0, 0.42, 0.25) if ride.kind == &"sled" else Vector3(0, 0.72, 0.0)


## The rider in one fixed pose: leaning forward, arms out, scarf in the wind.
static func _person_mesh(character: CharacterDef, kind: StringName) -> ArrayMesh:
	var root: Node3D = Node3D.new()
	var model: CharacterModel = CharacterModel.new(root, character, kind, false)
	var sideways: float = -1.05 if kind == &"board" else 0.0
	model.body.rotation = Vector3(-0.28, sideways, 0.0)
	model.head.rotation = Vector3(0.12, -sideways * 0.9, 0.0)
	for i: int in 2:
		model.arms[i].rotation = Vector3(-0.8, 0.0, (-1.0 if i == 0 else 1.0) * 0.75)
	for i: int in model.scarf.size():
		model.scarf[i].rotation = Vector3(0.08 * sin(i * 1.7), 0.10 * sin(i * 1.1), 0.0)
	ShapeKit.merge(root)
	return _mesh_of(root)


static func _mesh_of(root: Node3D) -> ArrayMesh:
	var made: ArrayMesh = (root.get_child(0) as MeshInstance3D).mesh as ArrayMesh
	root.free()
	return made


func _show_mesh(mesh: ArrayMesh) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _process(delta: float) -> void:
	# Drawn a few times, tiny, while loading. Otherwise the first time would stop the picture for a moment.
	if _first_frames > 0:
		_first_frames -= 1
		position = Vector3(run.view_x, run.view_y + 1.0, 0.0)
		scale = Vector3.ONE * 0.001
		_marker.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), position)
		return
	_marker.visible = false
	var track: GhostTrack = run.ghost
	if track == null or run.state != SlopeRun.State.RIDING:
		# After a fall of the player there is no race any more.
		var left: float = move_toward(scale.x, 0.0, delta / LEAVE_SECONDS)
		visible = left > 0.02 and run.state == SlopeRun.State.DONE
		if visible:
			scale = Vector3.ONE * left
		return
	var at: float = run.view_elapsed
	var here: Vector3 = track.place(at)
	var gap: float = here.z - run.view_distance
	var after: float = at - track.seconds()
	var size: float = _size(Vector3(here.x - run.view_x, here.y - run.view_y, gap).length(), gap)
	if after > 0.0:
		size *= 1.0 - smoothstep(0.0, LEAVE_SECONDS, after - (FALL_SECONDS if track.crashed else 0.0))
	visible = size > 0.02
	if not visible:
		return
	var flying: bool = track.flying(at)
	# Between two saved places a landing is rounded off, so keep it out of the snow.
	var ground: float = run.terrain.height(here.x, here.z)
	var stride: Vector3 = track.stride(at)
	_bank = lerpf(_bank, clampf(stride.x / GhostTrack.STEP / run.tuning.side_speed, -1.0, 1.0), 1.0 - exp(-10.0 * delta))
	_pitch = lerpf(_pitch, atan(stride.y / maxf(stride.z, 0.5)) if after <= 0.0 else 0.0, 1.0 - exp(-14.0 * delta))
	_lie = move_toward(_lie, 1.0 if flying else 0.0, delta / 0.5)
	basis = Basis.from_euler(Vector3(_pitch, -_bank * 0.6, -_bank * 0.5))
	# A ride can end high in the air or in the middle of a flip. The ghost then comes down and turns upright.
	var down: float = smoothstep(0.0, FALL_SECONDS * 0.6, after)
	position = Vector3(here.x, lerpf(maxf(here.y, ground), ground, down) + 0.05, -gap)
	var mark: float = size * smoothstep(MARKER_FROM, MARKER_FULL, gap) * (1.0 + maxf(0.0, gap - MARKER_FULL) * 0.03)
	_marker.visible = mark > 0.02
	if _marker.visible:
		_marker.transform = Transform3D(Basis.from_scale(Vector3.ONE * mark), position + Vector3(0.0, 3.3 + 0.7 * mark + 0.15 * sin(at * 5.0), 0.0))
	var flip: float = wrapf(track.turn(at), -PI, PI) * (1.0 - down)
	if flip != 0.0:
		var before: Basis = basis
		basis = Basis.from_euler(Vector3(_pitch + flip, -_bank * 0.6, -_bank * 0.5))
		position += before * MIDDLE - basis * MIDDLE
	basis = basis.scaled_local(Vector3.ONE * size)
	_pose(after if track.crashed else 0.0)


func _size(away: float, gap: float) -> float:
	return smoothstep(GONE_WITHIN, WHOLE_FROM, away) * smoothstep(-GONE_BEHIND, -LEAVES_BEHIND, gap) * (1.0 - smoothstep(AHEAD - SOFT, AHEAD, gap))


## Lies flat while flying, and tumbles off the ride at the end.
func _pose(after: float) -> void:
	var lie: float = smoothstep(0.0, 1.0, _lie)
	_ride.visible = lie < 0.97
	_ride.scale = Vector3.ONE * maxf(1.0 - lie, 0.02)
	_ride.position = Vector3(0.0, -2.2, 1.6) * lie
	var fall: float = clampf(after / FALL_SECONDS, 0.0, 1.0)
	var turned: Basis = Basis.from_euler(Vector3(-1.2 * lie - TAU * smoothstep(0.0, 1.0, fall), 0.0, 0.0))
	var middle: Vector3 = Vector3(0.0, 0.8, 0.0)
	_person.basis = turned
	_person.position = _sitting_at + middle - turned * middle + Vector3(2.6 * fall, 3.0 * sin(fall * PI), 0.0)
	_ride.rotation = Vector3(0.9 * lie, 0.8 * fall, 1.25 * fall)
