class_name CharacterModel
extends RefCounted
## A sculpted character with the joints that the rider view moves: head, eyes, bending arms and legs, and soft
## parts that trail behind. "Ride space" is the space of the ride: x to the right, y up from the ice, z to the back.

const DARK: Color = Color(0.17, 0.13, 0.20)
## The middle of the closed hand, from its joint to its far end.
const GRIP: float = 0.75

## Where the middle of the body, the feet and the turn of the body belong on each kind of ride.
class Seat:
	var body: Vector3
	var feet: Array[Transform3D] = []
	var knees: Vector3
	var sideways: float = 0.0


var skin: RigSkin
var body: Node3D
## Turns at the neck.
var head: Node3D
var eyes: Node3D
var arms: Array[Limb] = []
var legs: Array[Limb] = []
var seat: Seat
var sitting: bool

var _tail: Dangle
var _tail_curl: Vector2 = Vector2.ZERO
var _scarves: Array[Dangle] = []
var _ears: Array[Dangle] = []

static var _paint: ShaderMaterial


## "material" replaces the usual colours, for the ghost.
func _init(parent: Node3D, look: CharacterDef, kind: StringName, material: Material = null) -> void:
	skin = RigSkin.new(load("res://player/models/%s.res" % look.id) as CharacterMesh, material if material != null else _painted())
	parent.add_child(skin)
	body = skin.bones[&"body"]
	head = skin.bones[&"head"]
	eyes = skin.bones[&"eyes"]
	for tag: String in ["l", "r"]:
		arms.append(Limb.new(_bone("arm_" + tag), _bone("fore_" + tag), _bone("hand_" + tag), Vector3.BACK))
		legs.append(Limb.new(_bone("leg_" + tag), _bone("shin_" + tag), _bone("foot_" + tag), Vector3.FORWARD))
		# Only long ears flop. On short ones nobody would see it.
		if skin.bones.has(StringName("ear_tip_" + tag)):
			_ears.append(_chain(["ear_" + tag, "ear_tip_" + tag], 190.0, 14.0, 0.45))
	_tail = _chain(["tail_0", "tail_1", "tail_2", "tail_3", "tail_4"], 120.0, 15.0, 0.40)
	if look.species == &"fox":
		_tail_curl = Vector2(-0.30, -0.17)
	elif look.species == &"dragon":
		_tail_curl = Vector2(0.10, -0.07)
	_scarves.append(_chain(["scarf_0", "scarf_1", "scarf_2", "scarf_3", "scarf_4"], 75.0, 11.0, 0.45))
	_scarves.append(_chain(["short_0", "short_1", "short_2"], 85.0, 12.0, 0.45))
	seat = seat_on(kind)
	sitting = kind == &"sled"


static func _painted() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://vfx/shaders/character.gdshader") as Shader
		MoodLight.add(_paint)
	return _paint


func _bone(name: String) -> Node3D:
	return skin.bones[StringName(name)]


## Not every character has every part. The missing ones are left out.
func _chain(names: Array[String], stiffness: float, damping: float, limit: float) -> Dangle:
	var links: Array[Node3D] = []
	var ends: Array[Vector3] = []
	for name: String in names:
		if skin.bones.has(StringName(name)):
			links.append(skin.bones[StringName(name)])
			ends.append(skin.ends[StringName(name)])
	return Dangle.new(links, ends, stiffness, damping, limit)


static func seat_on(kind: StringName) -> Seat:
	var made: Seat = Seat.new()
	match kind:
		&"sled":
			made.body = Vector3(0, 0.55, 0.28)
			made.knees = Vector3(0.45, 1.0, 0.0)
			for side: float in [-1.0, 1.0]:
				made.feet.append(Transform3D(Basis.from_euler(Vector3(0.95, side * -0.15, 0)), Vector3(side * 0.31, 0.60, -0.34)))
		&"board":
			made.body = Vector3(0, 0.81, 0)
			made.sideways = -1.05
			made.knees = Vector3(0.25, 0.0, -1.0)
			made.feet.append(Transform3D(Basis(Vector3.UP, -1.22), Vector3(-0.04, 0.44, -0.40)))
			made.feet.append(Transform3D(Basis(Vector3.UP, -1.75), Vector3(-0.04, 0.44, 0.40)))
		_:
			made.body = Vector3(0, 0.79, 0.08)
			made.knees = Vector3(0.12, 0.0, -1.0)
			for side: float in [-1.0, 1.0]:
				made.feet.append(Transform3D(Basis.IDENTITY, Vector3(side * 0.34, 0.41, 0.06)))
	return made


## From ride space to the space of the body, for the pose of this moment. "root" is the node that holds the skin.
func to_body(root: Transform3D) -> Transform3D:
	return (root * body.transform).affine_inverse()


## The middle of a closed hand, in ride space.
func grip(i: int, root: Transform3D) -> Vector3:
	return root * body.transform * _palm(i)


func _palm(i: int) -> Vector3:
	var arm: Limb = arms[i]
	return arm.upper.transform * arm.lower.transform * arm.end.transform * (skin.ends[&"hand_l" if i == 0 else &"hand_r"] * GRIP)


## Sends a hand to a place in the space of the body. The place is where the palm ends up, not the wrist.
func reach(i: int, place: Vector3) -> void:
	var side: float = -1.0 if i == 0 else 1.0
	var arm: Limb = arms[i]
	var way: Vector3 = place - arm.upper.position
	var elbow: Vector3 = _elbow(way, side)
	# The palm is a little further than the wrist, in a direction that depends on the bend. So aim, look and correct.
	var wrist: Vector3 = place - way * 0.15
	for turn: int in 2:
		arm.reach(wrist, elbow)
		wrist += place - _palm(i)
	arm.reach(wrist, elbow)


## Elbows point out and back. For a hand that goes that way itself, "out and back" says nothing, and the elbow would
## jump from one side to the other. So the elbow turns along with the arm instead, from how it is when the arm hangs down.
static func _elbow(way: Vector3, side: float) -> Vector3:
	return Quaternion(Vector3(side * 0.35, -0.93, -0.12).normalized(), way.normalized()) * Vector3(side * 0.55, 0.12, 0.80)


## Puts a foot at a place in the space of the body.
func step_on(i: int, foot: Transform3D, knee: Vector3) -> void:
	var side: float = -1.0 if i == 0 else 1.0
	legs[i].reach(foot.origin, Vector3(side * knee.x, knee.y, knee.z), foot.basis.orthonormalized(), 1.0)


## Tail, scarf and ears trail behind whatever the body does. Call it when the pose is complete.
## "wind" is 0 to 1. "still" is 1 on the home screen, where the scarf hangs down.
func trail(delta: float, clock: float, wind: float, still: float, lift: float) -> void:
	var push: Vector3 = Vector3(0.0, -3.0, 9.0 * wind)
	var hips: Transform3D = body.global_transform
	_tail.step(delta, hips, push, Vector3(_tail_curl.x + 0.9 * lift, 0, 0), Vector3(_tail_curl.y * (1.0 - lift), 0, 0), lerpf(5.0, 3.0, wind), clock * lerpf(2.6, 6.0, wind))
	for scarf: Dangle in _scarves:
		scarf.step(delta, hips, push, Vector3(1.05 * still + 0.9 * lift - 0.08, 0, 0), Vector3(0.06 * still, 0, 0), lerpf(1.2, 7.0, wind), clock * lerpf(2.2, 11.0, wind))
	var skull: Transform3D = hips * head.transform
	for ear: Dangle in _ears:
		ear.step(delta, skull, push * 2.0)


## Closes the eyes for a moment every few seconds.
func blink(clock: float) -> void:
	var at: float = fposmod(clock, 3.7)
	var shut: float = maxf(1.0 - absf(at - 0.09) / 0.09, 1.0 - absf(at - 1.99) / 0.09 if int(clock / 3.7) % 3 == 0 else 0.0)
	eyes.scale = Vector3(1.0, 1.0 - 0.88 * clampf(shut, 0.0, 1.0), 1.0)


## One fixed pose, leaning forward with the hands out: for the ghost. "root" sets where the body sits.
func pose_still(root: Transform3D) -> void:
	skin.live = false
	body.rotation = Vector3(-0.28, seat.sideways, 0.0)
	head.rotation = Vector3(0.20, -seat.sideways * 0.9, 0.0)
	var inwards: Transform3D = to_body(root)
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		reach(i, Vector3(side * 0.74, 0.48, -0.22))
		step_on(i, inwards * seat.feet[i], seat.knees)
