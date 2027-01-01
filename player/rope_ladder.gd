class_name RopeLadder
extends MeshInstance3D
## A rope ladder that really hangs and swings: a chain of heavy points under the rim of the basket. The shader bends one
## straight model along them. Heights are kept above the lie of the land, because the slope itself falls away.

## As in vfx/shaders/rope_ladder.gdshader and tools/balloon/shapes.mjs.
const COUNT: int = 14
const LADDER: float = BalloonRide.LADDER
const SHADER: Shader = preload("res://vfx/shaders/rope_ladder.gdshader")
const MODEL: ArrayMesh = preload("res://items/models/balloon_ladder.res")
## Seconds of one small step of the chain, how many of them one picture may take, and how often each pulls it together.
const STEP: float = 0.008
const MOST_STEPS: int = 5
const ROUNDS: int = 7

## Metres that hang out of the basket.
var hangs: float = 0.0

var _run: SlopeRun
var _look: ShaderMaterial = ShaderMaterial.new()
var _points: PackedVector3Array = []
## Where each point was one small step before. That is its speed.
var _before: PackedVector3Array = []
var _live: bool = false
var _twist: float = 0.0
var _twist_speed: float = 0.0


func _init(run: SlopeRun) -> void:
	_run = run
	mesh = MODEL
	_look.shader = SHADER
	MoodLight.add(_look)
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-90, -90, -420), Vector3(180, 220, 480))
	_points.resize(COUNT)
	_before.resize(COUNT)


## A place on it, this many metres below the rim. Below its end it goes on straight.
func at(depth: float) -> Vector3:
	if hangs < 0.05:
		return position + _points[0] - Vector3(0.0, depth, 0.0)
	var u: float = maxf(0.0, depth) / hangs * (COUNT - 1)
	var i: int = mini(int(u), COUNT - 2)
	var f: float = u - i
	var b: Vector3 = _points[i]
	var c: Vector3 = _points[i + 1]
	if f > 1.0:
		return position + c + (c - b) * (f - 1.0)
	return position + b.cubic_interpolate(c, _points[maxi(0, i - 1)], _points[mini(COUNT - 1, i + 2)], f)


## Along its rungs, to the right.
func across(depth: float) -> Vector3:
	var turned: float = _twist * clampf(depth / LADDER, 0.0, 1.0)
	return Vector3(cos(turned), 0.0, sin(turned))


## "top" is the rim, "out" how much of it hangs, 0 to 1, and "pulled" whether hands haul it in instead of a roll falling.
## "hand" is the depth where the rider holds on, or below 0. "flow" is how fast the air goes to the side with the
## balloon, and how fast the snow goes by.
func step(delta: float, top: Vector3, out: float, pulled: bool, hand: float, flow: Vector2) -> void:
	position = Vector3(0.0, _run.terrain.lie(_run.view_distance), 0.0)
	var from: Vector3 = _points[0]
	var to: Vector3 = top - position
	var wanted: float = LADDER * out
	if not _live or out < 0.004:
		for i: int in COUNT:
			_points[i] = to - Vector3(0.0, wanted * i / (COUNT - 1), 0.0)
			_before[i] = _points[i]
		_live = out >= 0.004
		from = to
	# Rolling out is not a swing: the points slide down along the ladder without getting any speed.
	var ratio: float = wanted / hangs if hangs > 0.05 else 1.0
	if absf(ratio - 1.0) > 0.0001 and ratio < 4.0:
		for i: int in range(1, COUNT):
			var slid: Vector3 = _points[0] + (_points[i] - _points[0]) * ratio
			_before[i] += slid - _points[i]
			_points[i] = slid
	hangs = wanted
	visible = hangs > 0.06
	if visible:
		_swing(delta, from, to, hand, flow, out < 0.995 and not pulled)
		_draw_it(LADDER - wanted if pulled else 0.0, out < 0.995 and not pulled)


func _swing(delta: float, from: Vector3, to: Vector3, hand: float, flow: Vector2, falls: bool) -> void:
	var points: PackedVector3Array = _points
	var before: PackedVector3Array = _before
	var rest: float = hangs / (COUNT - 1)
	if falls:
		# The falling roll pulls it straight down.
		var pull: float = 1.0 - exp(-14.0 * delta)
		for i: int in range(1, COUNT):
			var moved: Vector3 = (Vector3(to.x, to.y - rest * i, to.z + 0.02) - points[i]) * pull
			points[i] += moved
			before[i] += moved
	# Which points the rider holds, and so how little the others can move them.
	var light: PackedFloat32Array = []
	for i: int in COUNT:
		light.append(0.0 if i == 0 else 1.0 if hand < 0.0 else 1.0 - 0.96 * clampf(1.0 - absf(hand / maxf(hangs, 0.1) * (COUNT - 1) - i), 0.0, 1.0))
	var floors: PackedFloat32Array = _floors()
	var steps: int = clampi(ceili(delta / STEP), 1, MOST_STEPS)
	var h: float = delta / steps
	var kept: float = exp(-(1.7 if hand < 0.0 else 2.6) * h)
	# The air goes with the balloon, so only a change of its way makes the ladder swing.
	var fall: Vector3 = Vector3(flow.x * h * (1.0 - kept), -9.8 * h * h, 0.0)
	var side_of_basket: float = to.y - BalloonRide.RIM - 0.15
	for n: int in steps:
		for i: int in range(1, COUNT):
			var here: Vector3 = points[i]
			points[i] = here + (here - before[i]) * kept + fall
			before[i] = here
		points[0] = from.lerp(to, (n + 1.0) / steps)
		before[0] = points[0]
		for r: int in ROUNDS:
			var a: Vector3 = points[0]
			for i: int in COUNT - 1:
				var b: Vector3 = points[i + 1]
				var way: Vector3 = b - a
				var far: float = maxf(way.length(), 0.000001)
				way *= (far - rest) / far / (light[i] + light[i + 1])
				points[i] = a + way * light[i]
				a = b - way * light[i + 1]
				points[i + 1] = a
		for i: int in range(1, COUNT):
			var p: Vector3 = points[i]
			# The basket is in the way, and so is the snow, which drags the end back.
			if p.y > side_of_basket and p.z < to.z:
				points[i].z = to.z
				before[i].z = (before[i].z + to.z) * 0.5
			if p.y < floors[i]:
				points[i].y = floors[i]
				before[i].y = floors[i]
				before[i].z = points[i].z - minf(flow.y, 5.0) * h * 0.55
	_points = points
	_before = before
	_twist_speed += (-_twist * 5.0 - _twist_speed * 0.9 + (points[COUNT - 1].x - points[COUNT >> 1].x) * 3.0) * delta
	_twist = clampf(_twist + _twist_speed * delta, -0.5, 0.5) * (exp(-3.0 * delta) if hand >= 0.0 else 1.0)


## Height of the snow under the lower half, only when its end is close to the snow.
func _floors() -> PackedFloat32Array:
	var found: PackedFloat32Array = []
	found.resize(COUNT)
	found.fill(-1000.0)
	for i: int in range(COUNT - 1, COUNT >> 1, -1):
		var p: Vector3 = _points[i]
		var snow: float = _run.terrain.height(p.x, _run.view_distance - p.z) - position.y + 0.06
		if p.y > snow + 1.5:
			break
		found[i] = snow
	return found


func _draw_it(hauled: float, rolled: bool) -> void:
	_look.set_shader_parameter("points", _points)
	_look.set_shader_parameter("hangs", hangs)
	_look.set_shader_parameter("hauled", hauled)
	_look.set_shader_parameter("twist", _twist)
	_look.set_shader_parameter("roll", Vector2(sqrt(1.0 - hangs / LADDER) * 0.9 + 0.2 if rolled else 0.0, -hangs * 5.0))
