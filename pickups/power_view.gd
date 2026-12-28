class_name PowerView
extends Node3D
## The magnet or shield that waits on the slope, and the bubble around a rider who has the shield.

const RED: Color = Color(0.95, 0.27, 0.24)
const BLUE: Color = Color(0.20, 0.52, 0.95)
const PALE: Color = Color(0.95, 0.97, 1.0)
## Kept between rides. Otherwise every return to the start would prepare the shader again.
const BUBBLE_SHADER: Shader = preload("res://vfx/shaders/bubble.gdshader")

@export var run: SlopeRun

var _item: Node3D
var _magnet: Node3D
var _shield: Node3D
var _ring: Node3D
var _bubble: MeshInstance3D
var _bubble_size: float = 0.0
var _clock: float = 0.0
## As long as core/quality.gd takes to draw its steps, because each kind of edges prepares the bubble anew.
var _first_frames: int = 14


func _ready() -> void:
	_item = ShapeKit.group(self)
	_ring = ShapeKit.group(_item)
	ShapeKit.add(_ring, ShapeKit.torus(1.30, 1.50), PALE, Vector3.ZERO, Vector3(PI / 2, 0, 0))
	ShapeKit.merge(_ring)
	_magnet = ShapeKit.group(_item)
	for i: int in 9:
		var a: float = PI * i / 8.0
		ShapeKit.add(_magnet, ShapeKit.ball(0.25), RED, Vector3(cos(a) * 0.55, sin(a) * 0.55 - 0.05, 0))
	for side: float in [-1.0, 1.0]:
		ShapeKit.add(_magnet, ShapeKit.cone(0.25, 0.45, 0.25), RED, Vector3(side * 0.55, -0.25, 0))
		ShapeKit.add(_magnet, ShapeKit.cone(0.26, 0.30, 0.26), PALE, Vector3(side * 0.55, -0.60, 0))
	ShapeKit.merge(_magnet)
	_shield = ShapeKit.group(_item)
	for part: Array in [[1.0, PALE, 0.0], [0.80, BLUE, 0.06]]:
		var size: float = part[0]
		var depth: float = 0.22 + (part[2] as float)
		ShapeKit.add(_shield, ShapeKit.box(Vector3(1.30 * size, 0.85 * size, depth)), part[1], Vector3(0, 0.28, 0))
		ShapeKit.add(_shield, ShapeKit.cone(0.92 * size, 0.95 * size), part[1], Vector3(0, -0.13 - 0.46 * size, 0), Vector3(PI, PI / 4, 0), Vector3(1.0, 1.0, depth / (1.30 * size)))
	ShapeKit.merge(_shield)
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
	_magnet.rotation.y = 0.6 * sin(_clock * 2.0)
	_shield.rotation.y = _magnet.rotation.y
	_ring.scale = Vector3.ONE * (1.0 + 0.07 * sin(_clock * 5.0))
	_bubble_size = lerpf(_bubble_size, 1.0 if run.powers.shield else 0.0, 1.0 - exp(-10.0 * delta))
	# Drawn small and in the open while loading, so that the first shield does not stop the picture.
	_first_frames = maxi(0, _first_frames - 1)
	_bubble.visible = (_bubble_size > 0.02 or _first_frames > 0) and run.state != SlopeRun.State.DONE
	_bubble.position = Vector3(run.view_x, run.view_y + (1.15 if _first_frames == 0 else 3.4), 0.0)
	_bubble.scale = Vector3.ONE * maxf(0.03, _bubble_size * (1.95 + 0.05 * sin(_clock * 4.0)))
