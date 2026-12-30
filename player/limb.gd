class_name Limb
extends RefCounted
## An arm or a leg with a joint in the middle. It is told where the hand or foot should be, and bends to get there.

## The share of its full length that a limb stretches at most, so that the joint never snaps straight.
const STRETCH: float = 0.985

var upper: Node3D
var lower: Node3D
## The hand or the foot.
var end: Node3D

var _upper_length: float
var _lower_length: float
var _rest: Basis


## "bend" is roughly where the elbow or knee points at rest.
func _init(upper_: Node3D, lower_: Node3D, end_: Node3D, bend: Vector3) -> void:
	upper = upper_
	lower = lower_
	end = end_
	_upper_length = lower.position.length()
	_lower_length = end.position.length()
	_rest = _frame(lower.position.normalized(), bend)


func length() -> float:
	return _upper_length + _lower_length


## Where the hand or foot is now, in the space of the body.
func foot() -> Vector3:
	return upper.transform * lower.transform * end.position


## Reaches for a place, given like everything here in the space of the body. The joint points towards "bend".
func reach(target: Vector3, bend: Vector3, turn: Basis = Basis.IDENTITY, turn_share: float = 0.0) -> void:
	var way: Vector3 = target - upper.position
	var far: float = clampf(way.length(), absf(_upper_length - _lower_length) + 0.02, length() * STRETCH)
	way = way.normalized() if way.length() > 0.001 else Vector3.DOWN
	var share: float = clampf((_upper_length * _upper_length + far * far - _lower_length * _lower_length) / (2.0 * _upper_length * far), -1.0, 1.0)
	var out: Vector3 = _across(way, bend)
	var joint: Vector3 = (way * share + out * sqrt(1.0 - share * share)) * _upper_length
	var first: Basis = _frame(joint.normalized(), out) * _rest.transposed()
	var second: Basis = _frame((way * far - joint).normalized(), out) * _rest.transposed()
	upper.basis = first
	lower.basis = first.transposed() * second
	# The hand follows the arm. A foot keeps the turn that it is given.
	end.basis = Basis(Quaternion.IDENTITY.slerp((second.transposed() * turn).get_rotation_quaternion(), turn_share))


## The part of "bend" that is square to "way".
static func _across(way: Vector3, bend: Vector3) -> Vector3:
	var out: Vector3 = bend - way * bend.dot(way)
	return out.normalized() if out.length() > 0.001 else way.cross(Vector3.RIGHT).normalized()


static func _frame(way: Vector3, bend: Vector3) -> Basis:
	var out: Vector3 = _across(way, bend)
	return Basis(way, out, way.cross(out))
