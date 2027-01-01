class_name BalloonModel
extends Node3D
## The hot air balloon. The cloth, the cables and the flames lean by themselves, so the basket hangs under them like a
## weight. The floor of the basket is y = 0, and the ladder hangs behind it, at +z. tools/bake_balloon.sh makes the shapes.
## Pure looks, it does not know the ride.

## As in tools/balloon/shapes.mjs: the frame of the burner, round which the cloth leans, and the mouth of the cloth.
const FRAME: Vector3 = Vector3(0.0, 3.35, 0.0)
const MOUTH: Vector3 = Vector3(0.0, 5.55, 0.0)
## Half the basket, the handle of the burner, and the middle of the cloth.
const BASKET: Vector3 = Vector3(1.32, 0.0, 1.17)
const HANDLE: Vector3 = Vector3(0.30, 2.62, 0.02)
const MIDDLE: Vector3 = Vector3(0.0, 15.0, 0.0)
const WIDEST: float = 7.6
## Kept between rides. Otherwise every return to the start would prepare the shaders again.
const CLOTH_SHADER: Shader = preload("res://vfx/shaders/balloon.gdshader")
const BASKET_SHADER: Shader = preload("res://vfx/shaders/basket.gdshader")
const FLAME_SHADER: Shader = preload("res://vfx/shaders/flame.gdshader")
const BAG: ArrayMesh = preload("res://items/models/balloon_bag.res")
const GEAR: ArrayMesh = preload("res://items/models/balloon_gear.res")
const FLAME: ArrayMesh = preload("res://items/models/balloon_flame.res")

## Tiny while everything is drawn for the first time, and 1 after that.
var shown_size: float = 1.0

var _size: float
var _cloth: ShaderMaterial = ShaderMaterial.new()
var _gear: ShaderMaterial = ShaderMaterial.new()
var _fire: ShaderMaterial = ShaderMaterial.new()
## Everything that leans with the cloth.
var _top: Node3D
var _flames: MeshInstance3D


func _init(size: float = 1.0) -> void:
	_cloth.shader = CLOTH_SHADER
	_gear.shader = BASKET_SHADER
	_fire.shader = FLAME_SHADER
	for material: ShaderMaterial in [_cloth, _gear, _fire]:
		MoodLight.add(material)
	_cloth.set_shader_parameter("size", size)
	_size = size
	ItemLook.add(self, GEAR, _gear).custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 8, 6))
	_top = Node3D.new()
	_top.position = FRAME
	add_child(_top)
	ItemLook.add(_top, BAG, _cloth).position = MOUTH - FRAME
	_flames = ItemLook.add(_top, FLAME, _fire)
	_flames.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 7, 4))


## Puts the floor of the basket here. "lean" is that of the cloth against the basket, and "burn" the flame, 0 to 1.
func stand(place: Vector3, turn: Basis, lean: Basis, burn: float) -> void:
	transform = Transform3D(turn.scaled_local(Vector3.ONE * _size * shown_size), place)
	_top.basis = lean
	_gear.set_shader_parameter("sway", Transform3D(lean, FRAME - lean * FRAME))
	_flames.visible = burn > 0.02
	for material: ShaderMaterial in [_cloth, _gear, _fire]:
		material.set_shader_parameter("burn", burn)


## A balloon that nobody rides dissolves when the rider passes it.
func wait(waits: bool) -> void:
	_cloth.set_shader_parameter("waits", waits)
	_gear.set_shader_parameter("waits", waits)
