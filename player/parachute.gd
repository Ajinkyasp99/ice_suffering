class_name Parachute
extends Node3D
## The parachute, a wing of nine cells that the wind fills, with its lines, straps and handles. Its place is the root of
## the rider. Two draws. tools/bake_plane.sh makes the shapes.

## The cloth hangs this far above the root of the rider.
const HANG: float = 7.3
const CLOTH: ArrayMesh = preload("res://items/models/chute.res")
const LINES: ArrayMesh = preload("res://items/models/chute_lines.res")
## Kept between rides. Otherwise every return to the start would prepare the shaders again.
const CLOTH_SHADER: Shader = preload("res://vfx/shaders/canopy.gdshader")
const LINES_SHADER: Shader = preload("res://vfx/shaders/rigging.gdshader")

## Where the hands of the rider were, in the space of the rider.
var hands: Array[Vector3] = [Vector3(-0.78, 2.16, 0.02), Vector3(0.78, 2.16, 0.02)]

var _cloth: ShaderMaterial = ShaderMaterial.new()
var _lines: ShaderMaterial = ShaderMaterial.new()
var _wing: MeshInstance3D
var _clock: float = 0.0


func _init() -> void:
	_cloth.shader = CLOTH_SHADER
	_lines.shader = LINES_SHADER
	MoodLight.add(_cloth)
	MoodLight.add(_lines)
	_wing = ItemLook.add(self, CLOTH, _cloth)
	var lines: MeshInstance3D = ItemLook.add(self, LINES, _lines)
	# The shader puts the corners in their places, so the size of the shape says nothing.
	_wing.custom_aabb = AABB(Vector3(-7, -2, -4), Vector3(14, 14, 10))
	lines.custom_aabb = AABB(Vector3(-7, -2, -4), Vector3(14, 14, 12))


## "open" goes from 0 packed to 1 full, "pull" is how far each hand pulls, and "limp" is 1 when it lies on the snow.
func fly(root: Transform3D, delta: float, open: float, pull: Vector2, limp: float = 0.0) -> void:
	_clock += delta
	transform = root
	var full: float = clampf(open, 0.0, 1.0)
	var wide: float = lerpf(0.09, 1.0, smoothstep(0.25, 1.0, full)) * maxf(open, 1.0)
	var deep: float = lerpf(0.30, 1.0, smoothstep(0.05, 0.6, full))
	var far: float = lerpf(0.72, 1.0, smoothstep(0.0, 0.35, full))
	# While it opens, the cloth streams up and back, and is narrow and long.
	var tall: float = 1.0 + 0.35 * (1.0 - smoothstep(0.2, 0.9, full))
	var lean: float = 0.07 * (pull.x - pull.y)
	_wing.transform = Transform3D(Basis.from_euler(Vector3(0.03 * sin(_clock * 2.3) * full, lean, lean)).scaled_local(Vector3(wide, tall, deep)),
		Vector3(0.0, HANG * (far - tall), lerpf(1.9, 0.0, smoothstep(0.0, 0.5, full))))
	# The slider starts at the cloth and comes down the lines as the wing opens. That is what slows the opening.
	var down: float = smoothstep(0.35, 1.0, full)
	var pin: Vector3 = _wing.transform * Vector3(0.0, HANG, 0.63) + Vector3(0.0, 0.45 * full, 0.0)
	var drogue: Vector3 = pin + Vector3(0.35 * sin(_clock * 2.1), lerpf(2.2, 0.55, full) + 0.18 * sin(_clock * 3.3) - 2.0 * limp, lerpf(2.0, 2.9, full))
	_cloth.set_shader_parameter("open", full)
	for material: ShaderMaterial in [_cloth, _lines]:
		material.set_shader_parameter("limp", limp)
		material.set_shader_parameter("brake", pull)
	_lines.set_shader_parameter("wing", Projection(_wing.transform))
	_lines.set_shader_parameter("hands", PackedVector3Array([hands[0], hands[1], drogue]))
	_lines.set_shader_parameter("slider", Vector2(lerpf(HANG * 0.80, 3.30, down), lerpf(0.5, 1.0, down)))
