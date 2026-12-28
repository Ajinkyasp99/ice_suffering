class_name BirdFlock
extends MultiMeshInstance3D
## Snow geese that join the rider during a jetpack flight, in a V around them, and then fly off.

const COUNT: int = 11

## Kept between rides. Otherwise every return to the start would prepare the shader again.
const SHADER: Shader = preload("res://vfx/shaders/bird.gdshader")

@export var run: SlopeRun

## 0 far away, 1 beside the rider.
var _near: float = 0.0
var _leaving: float = 0.0
var _clock: float = 0.0
var _first_frames: int = 3
var _places: PackedVector3Array = []


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = MeshKit.bird()
	multimesh.instance_count = COUNT
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	MoodLight.add(material)
	material_override = material
	custom_aabb = AABB(Vector3(-150, -150, -150), Vector3(300, 300, 300))
	_places.resize(COUNT)
	for i: int in COUNT:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(run.view_x, run.view_y, 0.0)))
	run.rider.jet_started.connect(func() -> void:
		visible = true
		_first_frames = 0
		_leaving = 0.0
		if _near <= 0.0:
			for i: int in COUNT:
				_places[i] = _home(i) + _entry(i)
		)


func _process(delta: float) -> void:
	if not visible:
		return
	if _first_frames > 0:
		_first_frames -= 1
		visible = _first_frames > 0
		return
	_clock += delta
	var flying: bool = run.rider.jet_left > 0.6
	_near = move_toward(_near, 1.0 if flying else 0.0, delta / (1.5 if flying else 2.2))
	_leaving = 0.0 if flying else _leaving + delta
	for i: int in COUNT:
		var part: float = smoothstep(0.0, 1.0, _near)
		var away: Vector3 = _entry(i) if _leaving <= 0.0 else Vector3(signf(_home_x(i) + 0.01) * 26.0, 16.0, -46.0)
		var goal: Vector3 = _home(i) + away * (1.0 - part)
		var before: Vector3 = _places[i]
		# Birds further out answer the rider's turns later, so the flock flows.
		_places[i] = before.lerp(goal, 1.0 - exp(-delta * (6.5 - 0.35 * i)))
		var side: float = (_places[i].x - before.x) / maxf(delta, 0.001)
		var bank: float = clampf(-side * 0.035, -0.7, 0.7)
		var facing: Basis = Basis.from_euler(Vector3(0.06 * sin(_clock * 1.7 + i), clampf(-side * 0.02, -0.5, 0.5), bank)).scaled(Vector3.ONE * 1.9)
		multimesh.set_instance_transform(i, Transform3D(facing, _places[i]))
	if _near <= 0.0 and not flying:
		visible = false


func _home_x(i: int) -> float:
	var rank: int = (i + 1) / 2
	return (rank * 2.5 + 1.6) * (-1.0 if i % 2 == 0 else 1.0) if rank > 0 else 0.0


## Place in the V. The leader flies ahead of the rider and the arms open towards the camera.
func _home(i: int) -> Vector3:
	var rank: int = (i + 1) / 2
	var bob: float = 0.45 * sin(_clock * 1.9 + i * 1.3)
	return Vector3(run.view_x + _home_x(i), run.view_y + 5.4 - 0.35 * rank + bob, -18.0 + rank * 2.6)


func _entry(i: int) -> Vector3:
	return Vector3(signf(_home_x(i) + 0.01) * 34.0, 9.0 + i, 14.0)
