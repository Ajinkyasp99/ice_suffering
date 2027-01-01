class_name PlaneModel
extends Node3D
## The aeroplane: tractor configuration, so the engine and the propeller sit in the nose and pull. -z is forward.
## tools/bake_plane.sh makes the shapes. Pure looks, it does not know the ride.

## The skis touch the snow here, the root of the rider sits here, and the ride of the rider hangs here.
const SKI: Vector3 = Vector3(0.0, -1.80, -0.75)
const SEAT: Vector3 = Vector3(0.0, -0.55, 0.30)
const BELLY: Vector3 = Vector3(0.0, -1.66, -0.30)
const NOSE: Vector3 = Vector3(0.0, 0.0, -4.20)
const WING_TIP: Vector3 = Vector3(6.05, 0.05, -0.55)
const PIPE: Vector3 = Vector3(0.98, -0.62, -1.80)
## Kept between rides. Otherwise every return to the start would prepare the shaders again.
const SHADER: Shader = preload("res://vfx/shaders/plane.gdshader")
const DISC_SHADER: Shader = preload("res://vfx/shaders/propeller.gdshader")
const GLASS_SHADER: Shader = preload("res://vfx/shaders/windscreen.gdshader")
const SHEET: Texture2D = preload("res://items/plane.png")
const BODY: ArrayMesh = preload("res://items/models/plane.res")
const BLADES: ArrayMesh = preload("res://items/models/plane_blades.res")
const DISC: ArrayMesh = preload("res://items/models/plane_disc.res")
const GLASS: ArrayMesh = preload("res://items/models/plane_glass.res")

## 0 stopped, 0.3 waiting, 1 full.
var power: float = 0.34

var _paint: ShaderMaterial = ShaderMaterial.new()
var _veil: ShaderMaterial = ShaderMaterial.new()
var _blades: MeshInstance3D
var _disc: MeshInstance3D
var _turned: float = 0.0


func _init() -> void:
	_paint.shader = SHADER
	_paint.set_shader_parameter("sheet", SHEET)
	_veil.shader = DISC_SHADER
	var glass: ShaderMaterial = ShaderMaterial.new()
	glass.shader = GLASS_SHADER
	for material: ShaderMaterial in [_paint, _veil, glass]:
		MoodLight.add(material)
	ItemLook.add(self, BODY, _paint)
	ItemLook.add(self, GLASS, glass)
	_blades = ItemLook.add(self, BLADES, _paint)
	_disc = ItemLook.add(self, DISC, _veil)
	_blades.position = NOSE
	_disc.position = NOSE


## Stands with its skis on this place. A pitch above 0 lifts the nose, a roll above 0 dips the left wing.
func stand(place: Vector3, pitch: float, yaw: float, roll: float) -> void:
	basis = Basis.from_euler(Vector3(pitch, yaw, roll))
	position = place - basis * SKI


## How far the pilot moves the ailerons, the elevator and the rudder, -1 to 1.
func steer(roll: float, pitch: float, yaw: float) -> void:
	_paint.set_shader_parameter("stick", Vector3(roll * 0.42, pitch * 0.42, yaw * 0.32))


## A plane that waits dissolves when the rider passes it.
func wait(waits: bool) -> void:
	_paint.set_shader_parameter("waits", waits)


func turn(delta: float) -> void:
	_turned = fposmod(_turned + delta * lerpf(0.0, 46.0, power), TAU)
	_blades.rotation.z = -_turned
	_blades.visible = power < 0.75
	_veil.set_shader_parameter("speedy", smoothstep(0.18, 0.70, power))
