class_name AirEffects
extends Node3D
## Falling snow, sky and speed lines.

const FLAKES: int = 260
const STORM_FLAKES: int = 420

## Kept between rides. Otherwise every return to the start would prepare the shader again.
const SKY_SHADER: Shader = preload("res://vfx/shaders/sky.gdshader")
const FLAKES_SHADER: Shader = preload("res://vfx/shaders/flakes.gdshader")

@export var run: SlopeRun
@export var speed_lines: SpeedLines

var _flakes: ShaderMaterial = ShaderMaterial.new()
var _lines: float = 0.0
var _kick: float = 0.0
## 1 up in the air with the plane.
var _high: float = 0.0
var _snowfall: MultiMesh


func _ready() -> void:
	_add_sky()
	_add_flakes()
	run.boosted.connect(func() -> void: _kick = 1.0)


func _process(delta: float) -> void:
	_kick = move_toward(_kick, 0.0, delta / 1.3)
	# High up the snow below seems slow, so the air has to show the speed. The balloon is calmer than the plane.
	var aloft: float = 0.5 if run.rider.balloon.in_basket() else 1.0
	_high = lerpf(_high, aloft * float(run.rider.plane.phase == PlaneRide.Phase.FLY or run.rider.plane.is_falling() or run.rider.balloon.in_basket()), 1.0 - exp(-2.0 * delta))
	var wanted: float = clampf((0.15 + run.pace * 1.1 + _kick + 0.25 * run.rider.on_ice + 0.35 * float(run.rider.is_flying()) + 0.4 * float(run.rush.is_on())) * float(run.state == SlopeRun.State.RIDING), 0.0, 1.0) * aloft
	_lines = lerpf(_lines, wanted, 1.0 - exp(-5.0 * delta))
	speed_lines.amount = _lines * (0.3 if Settings.calm else 1.0)
	_snowfall.visible_instance_count = FLAKES + roundi(STORM_FLAKES * run.mood.storm)
	_flakes.set_shader_parameter("travelled", fposmod(run.view_distance * 0.75, 64.0))
	_flakes.set_shader_parameter("side", fposmod(run.view_x, 44.0))
	_flakes.set_shader_parameter("rush", 0.04 + 0.18 * run.pace + 0.22 * _high * (0.3 if Settings.calm else 1.0))
	position = Vector3(run.view_x, 0.0, 0.0)


func _add_sky() -> void:
	var dome: SphereMesh = SphereMesh.new()
	dome.radius = 460.0
	dome.height = 920.0
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SKY_SHADER
	MoodLight.add(material)
	# Last of the solid things, so that hidden sky costs nothing.
	material.render_priority = 100
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = dome
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _add_flakes() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.13, 0.13)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad
	multimesh.instance_count = FLAKES + STORM_FLAKES
	multimesh.visible_instance_count = FLAKES
	_snowfall = multimesh
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in FLAKES + STORM_FLAKES:
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf() * 44.0, rng.randf() * 26.0, rng.randf() * 64.0)))
	_flakes.shader = FLAKES_SHADER
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = _flakes
	node.top_level = true
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-100, -100, -100), Vector3(200, 200, 200))
	add_child(node)
