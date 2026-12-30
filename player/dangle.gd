class_name Dangle
extends RefCounted
## A tail, a scarf or an ear that trails behind the movement. Every link has a tip with weight, on a soft spring.
## Worked out around the body, so that the tips only feel how the body changes its speed.

## The longest step that the springs are worked out in.
const STEP: float = 1.0 / 120.0
## How much of a change of speed the tips feel. All of it would whip them about on every landing.
const WEIGHT: float = 0.30
## A change of speed above this, in m/s from one picture to the next, feels like this one.
const HARDEST: float = 5.0
## Wind from the travel itself, for each m/s.
const DRAG: float = 0.7

var _stiffness: float
var _damping: float
## The furthest that one link turns away from its place, in radians.
var _limit: float
var _links: Array[Node3D]
## From each link to its far end.
var _ways: Array[Vector3]
## Where the tips are, where they belonged in the last picture (both from the body, along the axes of the world),
## and how fast they move.
var _tips: PackedVector3Array = []
var _homes: PackedVector3Array = []
var _speeds: PackedVector3Array = []
var _anchor: Vector3
var _anchor_speed: Vector3
var _pictures: int = 0


func _init(links: Array[Node3D], ends: Array[Vector3], stiffness: float, damping: float, limit: float) -> void:
	_links = links
	_ways = ends
	_stiffness = stiffness
	_damping = damping
	_limit = limit
	_tips.resize(links.size())
	_homes.resize(links.size())
	_speeds.resize(links.size())


## "base" is the place in the world of what the first link hangs from. "push" is wind and weight, in m/s2.
## "first" turns the whole chain, and "curl" every link after that a little further.
func step(delta: float, base: Transform3D, push: Vector3, first: Vector3 = Vector3.ZERO, curl: Vector3 = Vector3.ZERO, flutter: float = 0.0, clock: float = 0.0) -> void:
	if _links.is_empty() or delta <= 0.0:
		return
	var root: Vector3 = base * _links[0].position
	var speed_now: Vector3 = (root - _anchor) / delta
	# The first pictures and a jump to another place say nothing about speed.
	if _pictures < 2 or root.distance_to(_anchor) > 3.0:
		speed_now = Vector3.ZERO
		_anchor_speed = Vector3.ZERO
	var jolt: Vector3 = (speed_now - _anchor_speed).limit_length(HARDEST) * WEIGHT
	_anchor = root
	_anchor_speed = speed_now
	push -= speed_now * DRAG
	var steps: int = clampi(ceili(delta / STEP), 1, 12)
	var part: float = delta / steps
	var kept: float = exp(-_damping * part)
	var held: Transform3D = Transform3D(base.basis, base.origin - root)
	for i: int in _links.size():
		var link: Node3D = _links[i]
		var bend: Quaternion = Quaternion.from_euler(first if i == 0 else curl)
		var above: Basis = held.basis.orthonormalized() * Basis(bend)
		var start: Vector3 = held * link.position
		var long: float = _ways[i].length()
		var wanted: Vector3 = start + above * _ways[i]
		if _pictures == 0:
			_tips[i] = wanted
			_homes[i] = wanted
		var wave: Vector3 = above * Vector3(sin(clock - i * 0.9), 0.6 * sin(clock * 0.73 - i * 1.1), 0.0) * flutter
		var tip: Vector3 = _tips[i]
		var speed: Vector3 = _speeds[i] - jolt
		for n: int in steps:
			speed = (speed + ((_homes[i].lerp(wanted, (n + 1.0) / steps) - tip) * _stiffness + push + wave) * part) * kept
			tip += speed * part
		# Keep the length, and do not bend further than the limit.
		var way: Vector3 = (above.transposed() * (tip - start)).normalized()
		var home: Vector3 = _ways[i] / long
		var off: float = home.angle_to(way)
		if off > _limit:
			way = home.slerp(way, _limit / off)
		_tips[i] = start + above * way * long
		_homes[i] = wanted
		_speeds[i] = speed
		link.quaternion = bend * Quaternion(home, way)
		held = held * link.transform
	_pictures += 1
