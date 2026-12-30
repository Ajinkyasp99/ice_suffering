class_name PowerView
extends Node3D
## The magnet or shield that waits on the slope, and the bubble around a rider who has the shield.

## Kept between rides. Otherwise every return to the start would prepare the shader again.
const BUBBLE_SHADER: Shader = preload("res://vfx/shaders/bubble.gdshader")

@export var run: SlopeRun

var _item: Node3D
var _magnet: Node3D
var _shield: Node3D
var _magnet_ring: Node3D
var _shield_ring: Node3D
var _bubble: MeshInstance3D
var _bubble_size: float = 0.0
var _clock: float = 0.0
## As long as core/quality.gd takes to draw its steps, because each kind of edges prepares the bubble anew.
var _first_frames: int = 14


func _ready() -> void:
	_item = ShapeKit.group(self)
	_magnet = ItemLook.add(_item, preload("res://items/models/magnet.res"))
	_shield = ItemLook.add(_item, preload("res://items/models/shield.res"))
	_magnet_ring = ItemLook.add(_item, preload("res://items/models/ring_magnet.res"))
	_shield_ring = ItemLook.add(_item, preload("res://items/models/ring_shield.res"))
	_bubble = MeshInstance3D.new()
	_bubble.mesh = ShapeKit.ball(1.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = BUBBLE_SHADER
	material.render_priority = 110
	_bubble.material_override = material
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bubble)


func _process(delta: float) -> void:
	_clock += delta
	var ahead: float = run.powers.spot.z - run.view_distance
	_item.visible = ahead > -2.0 and ahead < 300.0
	_item.position = Vector3(run.powers.spot.x, run.powers.spot.y + 0.9 + 0.2 * sin(_clock * 2.8), -ahead)
	_magnet.visible = run.powers.kind == &"magnet"
	_shield.visible = not _magnet.visible
	_magnet_ring.visible = _magnet.visible
	_shield_ring.visible = _shield.visible
	_magnet.rotation.y = 0.6 * sin(_clock * 2.0)
	_shield.rotation.y = _magnet.rotation.y
	_magnet_ring.scale = Vector3.ONE * (1.0 + 0.07 * sin(_clock * 5.0))
	_shield_ring.scale = _magnet_ring.scale
	_bubble_size = lerpf(_bubble_size, 1.0 if run.powers.shield else 0.0, 1.0 - exp(-10.0 * delta))
	# Drawn small and in the open while loading, so that the first shield does not stop the picture.
	_first_frames = maxi(0, _first_frames - 1)
	_bubble.visible = (_bubble_size > 0.02 or _first_frames > 0) and run.state != SlopeRun.State.DONE
	_bubble.position = Vector3(run.view_x, run.view_y + (1.15 if _first_frames == 0 else 3.4), 0.0)
	_bubble.scale = Vector3.ONE * maxf(0.03, _bubble_size * (1.95 + 0.05 * sin(_clock * 4.0)))
