class_name Walker
extends Critter
## Four legs that bend so that the paws or hooves are where they should be. Each leg is a chain of four bones that
## turn around x only, so everything is worked out from the side, in (y, z).

## The joints of one kind of leg, from the shoulder or hip down to the toes.
class Leg:
	var points: PackedVector2Array
	var long: PackedFloat32Array = []
	var angle: PackedFloat32Array = []
	## 1 when the upper joint opens backwards, -1 forwards.
	var bend: float

	func _init(joints: PackedVector2Array) -> void:
		points = joints
		for i: int in 4:
			var way: Vector2 = joints[i + 1] - joints[i]
			long.append(way.length())
			angle.append(way.angle())
		bend = signf(wrapf(angle[0] - (joints[2] - joints[0]).angle(), -PI, PI))


const CHAIN: Array[Array] = [
	[[&"f1_l", &"f2_l", &"f3_l", &"f4_l"], [&"f1_r", &"f2_r", &"f3_r", &"f4_r"]],
	[[&"h1_l", &"h2_l", &"h3_l", &"h4_l"], [&"h1_r", &"h2_r", &"h3_r", &"h4_r"]],
]

var _legs: Array[Node3D] = []


func _init(title: String, material: Material) -> void:
	super(title, material)
	for pair: Array in CHAIN:
		for side: Array in pair:
			for bone: StringName in side:
				_legs.append(bones[bone])


## "which" is 0 to 3: front left, front right, hind left, hind right. "foot" is where the third joint from the top ends,
## "hip" where the leg starts, both in the space of the body, "shin" the angle of the third bone, and "toe" of the last.
func _bend_leg(which: int, leg: Leg, hip: Vector2, foot: Vector2, shin: float, toe: float, before: float) -> void:
	var hock: Vector2 = foot - Vector2.from_angle(shin) * leg.long[2]
	var way: Vector2 = hock - hip
	var far: float = clampf(way.length(), absf(leg.long[0] - leg.long[1]) + 0.01, (leg.long[0] + leg.long[1]) * 0.99)
	var open: float = acos(clampf((leg.long[0] * leg.long[0] + far * far - leg.long[1] * leg.long[1]) / (2.0 * leg.long[0] * far), -1.0, 1.0))
	var first: float = way.angle() + leg.bend * open
	var knee: Vector2 = hip + Vector2.from_angle(first) * leg.long[0]
	var second: float = (hip + Vector2.from_angle(way.angle()) * far - knee).angle()
	# These bones turn around x only.
	var at: int = which * 4
	var turn: float = wrapf(first - leg.angle[0], -PI, PI)
	_legs[at].rotation = Vector3(turn - before, 0.0, 0.0)
	var next: float = wrapf(second - leg.angle[1], -PI, PI)
	_legs[at + 1].rotation = Vector3(next - turn, 0.0, 0.0)
	turn = wrapf(shin - leg.angle[2], -PI, PI)
	_legs[at + 2].rotation = Vector3(turn - next, 0.0, 0.0)
	_legs[at + 3].rotation = Vector3(wrapf(toe, -PI, PI) - turn, 0.0, 0.0)
