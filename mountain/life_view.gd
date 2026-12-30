class_name LifeView
extends Node3D
## The people, animals and houses on the mountains. Each kind of scene is built once, and moves on to its next place
## when the rider has passed. Nothing is created or freed during a run.

## Scenes are drawn from this far ahead until this far behind, where a look back at an avalanche still shows them.
const AHEAD: float = 250.0
const BEHIND: float = 75.0
const HOMES: int = 1
## Things of a scene that are set down at its next place in one picture.
const AT_ONCE: int = 3
const SHADES: int = 40

@export var run: SlopeRun

## Kept between rides. To build them all again on every return to the start would stop the picture for a moment.
static var _kept: Array[LifeScene] = []

## Scenes of the line, by kind, and the huts.
var _scenes: Array[LifeScene] = []
var _next: PackedInt32Array = []
var _homes: Array[LifeScene] = []
var _next_home: PackedInt32Array = []
var _dust: LifeDust = LifeDust.new()
var _shades: MultiMesh
var _shade_count: int = 0
var _first_frames: int = 3
var _clock: float = 0.0
## The scene that is on its way to its next place.
var _moving: LifeScene


func _ready() -> void:
	add_child(_dust)
	_add_shades()
	for n: int in LifeLine.KINDS.size():
		_scenes.append(_add(LifeLine.KINDS[n]))
		_next.append(n)
	for n: int in HOMES:
		_homes.append(_add(&"home"))
		_next_home.append(n)


## The scenes leave before this node goes.
func _exit_tree() -> void:
	for scene: LifeScene in _scenes + _homes:
		remove_child(scene)
		scene.dust = null
		_kept.append(scene)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		for scene: LifeScene in _kept:
			scene.queue_free()
		_kept.clear()


func _add(kind: StringName) -> LifeScene:
	for old: LifeScene in _kept:
		if old.kind == kind:
			_kept.erase(old)
			old.dust = _dust
			old.distance = -INF
			old.visible = false
			add_child(old)
			return old
	var scene: LifeScene = LifeScenes.make(kind)
	add_child(scene)
	scene.dust = _dust
	# Drawn once, tiny, while loading. Otherwise the first of them would stop the picture for a moment.
	scene.place(run.terrain, 0.0, 1.0)
	scene.step(0.0, 0.0, 0.0, 20.0, Vector3.ZERO)
	scene.scale = Vector3.ONE * 0.001
	scene.position = Vector3(run.view_x, run.view_y + 1.0, 0.0)
	# The scene moves its figures itself.
	for critter: Critter in scene.critters:
		critter.set_process(false)
	for person: Spectator in scene.people:
		person.set_process(false)
	return scene


func _add_shades() -> void:
	var node: MultiMeshInstance3D = LifeLook.shades(SHADES)
	_shades = node.multimesh
	_shades.visible_instance_count = 1
	_shades.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(run.view_x, run.view_y + 1.0, 0.0)))
	node.custom_aabb = AABB(Vector3(-110, -150, -230), Vector3(220, 340, 320))
	add_child(node)


## Somebody is waving at the rider.
func greets() -> bool:
	for scene: LifeScene in _scenes:
		if scene.visible and scene.greets(run.view_distance):
			return true
	return false


func _process(delta: float) -> void:
	if _first_frames > 0:
		_first_frames -= 1
		return
	_clock += delta
	_move_on()
	_shade_count = 0
	for scene: LifeScene in _scenes:
		_show(scene, delta)
	for scene: LifeScene in _homes:
		_show(scene, delta)
	_shades.visible_instance_count = _shade_count
	_dust.step(delta, run.view_distance)


## Moves a scene that the rider has passed to its next place, only one at a time and a few things in each picture.
func _move_on() -> void:
	if _moving != null:
		# Before the start there is time, and the first scenes have to be there soon.
		for i: int in AT_ONCE if run.state == SlopeRun.State.RIDING else 100:
			if _moving.is_placed():
				_moving = null
				return
			_moving.place_more()
		return
	for k: int in _scenes.size():
		if _keep(_scenes[k], _next, k, _scenes.size(), run.life.spot):
			return
	for k: int in HOMES:
		if _keep(_homes[k], _next_home, k, HOMES, run.life.home):
			return


func _keep(scene: LifeScene, next: PackedInt32Array, k: int, count: int, find: Callable) -> bool:
	if scene.scale.y == 1.0 and scene.distance > run.view_distance - BEHIND - 30.0:
		return false
	var spot: LifeLine.Spot = find.call(next[k])
	next[k] += count
	# Moving takes a few pictures, so it never goes to a place that is already behind the rider.
	while spot.distance < run.view_distance - BEHIND:
		spot = find.call(next[k])
		next[k] += count
	scene.move_to(run.terrain, spot.distance, spot.side)
	scene.visible = false
	_moving = scene
	return true


func _show(scene: LifeScene, delta: float) -> void:
	var far: float = scene.distance - run.view_distance
	if scene.scale.y != 1.0 or not scene.is_placed():
		# Still waits for its first place, tiny, or is on its way to the next one.
		return
	scene.visible = far < AHEAD and far > -BEHIND
	if not scene.visible:
		return
	scene.position.z = run.view_distance - scene.distance
	var eye: Vector3 = Vector3(run.view_x, run.view_y + 2.2, scene.distance - run.view_distance)
	scene.step(delta, _clock, run.view_distance, run.rider.forward_speed, eye, get_viewport().get_camera_3d())
	_shade_count = scene.shades(_shades, _shade_count, SHADES, run.view_distance)
