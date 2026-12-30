class_name CoinView
extends MultiMeshInstance3D
## Draws the coins. They spin in the shader. A collected coin flies into the rider, shrinks and is gone.

const POP_SECONDS: float = 0.16
## Places are kept relative to an anchor, which moves after this many metres.
const REANCHOR: float = 4000.0

## Kept between rides. Otherwise every return to the start would prepare the shader again.
const SHADER: Shader = preload("res://vfx/shaders/coin.gdshader")

@export var run: SlopeRun

var _anchor: float = 0.0
var _pops: Dictionary[int, float] = {}
var _material: ShaderMaterial = ShaderMaterial.new()
## 1 while the camera looks at a frightened rider. Coins near the camera then make room.
var _clear: float = 0.0


func _ready() -> void:
	var kit: MeshKit = MeshKit.new()
	kit.coin()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = kit.done()
	multimesh.instance_count = CoinLine.COUNT + CoinLine.SKY
	_material.shader = SHADER
	MoodLight.add(_material)
	material_override = _material
	custom_aabb = AABB(Vector3(-60, -120, -700.0 - REANCHOR), Vector3(120, 240, 800.0 + REANCHOR))
	run.coins.collected.connect(func(slot: int) -> void: _pops[slot] = 0.0)
	for slot: int in CoinLine.COUNT + CoinLine.SKY:
		_write(slot, run.coins.spots[slot].w)
	run.coins.sky_filled.connect(func() -> void:
		for slot: int in range(CoinLine.COUNT, CoinLine.COUNT + CoinLine.SKY):
			_pops.erase(slot)
			_write(slot, 1.0))


func _physics_process(_delta: float) -> void:
	if run.state != SlopeRun.State.RIDING:
		return
	var refilled: int = run.coins.step(run.rider)
	if refilled >= 0:
		for i: int in CoinLine.GROUP:
			_pops.erase(refilled + i)
			_write(refilled + i, 1.0)


func _process(delta: float) -> void:
	if run.view_distance - _anchor > REANCHOR:
		_anchor = run.view_distance
		for slot: int in CoinLine.COUNT + CoinLine.SKY:
			_write(slot, run.coins.spots[slot].w)
	position.z = run.view_distance - _anchor
	var clear: float = move_toward(_clear, float(run.avalanche.is_fright() and not Settings.calm), delta * 5.0)
	if clear != _clear:
		_clear = clear
		_material.set_shader_parameter("clear", clear)
	for slot: int in _pops.keys():
		_pops[slot] += delta
		var part: float = _pops[slot] / POP_SECONDS
		if part >= 1.0:
			_pops.erase(slot)
			_write(slot, 0.0)
		else:
			var spot: Vector4 = run.coins.spots[slot]
			var from: Vector3 = Vector3(spot.x, spot.y + 0.15, _anchor - spot.z)
			var rider: Vector3 = Vector3(run.view_x, run.view_y + 1.1, _anchor - run.view_distance)
			_put(slot, from.lerp(rider, part * (2.0 - part)), 1.0 - 0.85 * part)


func _write(slot: int, size: float) -> void:
	var spot: Vector4 = run.coins.spots[slot]
	_put(slot, Vector3(spot.x, spot.y + 0.15, _anchor - spot.z), size)


func _put(slot: int, where: Vector3, size: float) -> void:
	multimesh.set_instance_transform(slot, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), where))
