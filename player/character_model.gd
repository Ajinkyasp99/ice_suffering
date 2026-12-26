class_name CharacterModel
extends RefCounted
## Builds a character from its definition and keeps the parts that the rider view animates.

const DARK: Color = Color(0.17, 0.13, 0.20)

var body: Node3D
var head: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
## The ski poles. Empty for sleds and boards.
var poles: Array[Node3D] = []
## Sitting legs point forwards and standing legs point down.
var sitting: bool = false
var tail: Array[Node3D] = []
var scarf: Array[Node3D] = []

var _look: CharacterDef


func _init(parent: Node3D, look: CharacterDef, kind: StringName) -> void:
	_look = look
	body = ShapeKit.group(parent)
	ShapeKit.add(body, ShapeKit.ball(0.62), look.coat, Vector3(0, 0.55, 0), Vector3.ZERO, Vector3(1.0, 1.12, 0.92))
	ShapeKit.add(body, ShapeKit.ball(0.40), look.belly, Vector3(0, 0.50, -0.30), Vector3.ZERO, Vector3(1.0, 1.1, 0.8))
	ShapeKit.add(body, ShapeKit.torus(0.24, 0.44), look.scarf, Vector3(0, 1.10, 0))
	sitting = kind == &"sled"
	if sitting:
		_sitting_legs()
	else:
		_standing_legs(kind == &"board")
	for side: float in [-1.0, 1.0]:
		var arm: Node3D = ShapeKit.group(body, Vector3(side * 0.50, 0.85, -0.05))
		ShapeKit.add(arm, ShapeKit.capsule(0.145, 0.70), look.coat, Vector3(0, -0.28, 0))
		ShapeKit.add(arm, ShapeKit.ball(0.17), look.scarf, Vector3(0, -0.64, 0))
		if kind == &"skis":
			var pole: Node3D = ShapeKit.group(arm, Vector3(0, -0.64, 0))
			ShapeKit.add(pole, ShapeKit.capsule(0.035, 1.5), DARK, Vector3(0, -0.08, 0.45), Vector3(PI / 2 - 0.5, 0, 0))
			poles.append(pole)
		arms.append(arm)
	scarf = _chain(Vector3(0.18, 1.12, 0.30), Vector3(0.02, 0.01, 0.30), [0.12, 0.13, 0.13, 0.12, 0.10], look.scarf, look.scarf, 0.45)
	_build_head()
	_build_tail()
	var moving: Array[Node3D] = [head]
	for part: Array[Node3D] in [arms, legs, poles, tail, scarf]:
		moving.append_array(part)
	ShapeKit.merge(body, moving)


func _sitting_legs() -> void:
	for side: float in [-1.0, 1.0]:
		var leg: Node3D = ShapeKit.group(body, Vector3(side * 0.32, 0.10, -0.08))
		legs.append(leg)
		ShapeKit.add(leg, ShapeKit.capsule(0.19, 0.95), _look.coat.darkened(0.2), Vector3(side * 0.04, 0.0, -0.42), Vector3(PI / 2 - 0.12, side * -0.12, 0))
		ShapeKit.add(leg, ShapeKit.ball(0.22), DARK, Vector3(side * 0.10, 0.0, -0.92), Vector3.ZERO, Vector3(0.9, 1.0, 1.25))


func _standing_legs(wide: bool) -> void:
	var gap: float = 0.42 if wide else 0.34
	for side: float in [-1.0, 1.0]:
		var leg: Node3D = ShapeKit.group(body, Vector3(side * gap * 0.75, 0.15, 0))
		legs.append(leg)
		ShapeKit.add(leg, ShapeKit.capsule(0.19, 0.75), _look.coat.darkened(0.2), Vector3(side * gap * 0.10, -0.27, 0), Vector3(0, 0, side * 0.16))
		ShapeKit.add(leg, ShapeKit.ball(0.22), DARK, Vector3(side * gap * 0.25, -0.63, -0.06), Vector3.ZERO, Vector3(0.9, 0.8, 1.3))


func _build_head() -> void:
	head = ShapeKit.group(body, Vector3(0, 1.48, -0.05))
	var fur: Color = _look.fur
	var robot: bool = _look.species == &"robot"
	if robot:
		ShapeKit.add(head, ShapeKit.box(Vector3(1.08, 0.86, 0.90)), fur)
		ShapeKit.add(head, ShapeKit.box(Vector3(0.86, 0.46, 0.10)), DARK, Vector3(0, 0.02, -0.44))
	else:
		ShapeKit.add(head, ShapeKit.ball(0.56), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.12, 0.95, 1.0))
	for side: float in [-1.0, 1.0]:
		var eye: float = 0.10 if robot else 0.075
		ShapeKit.add(head, ShapeKit.ball(eye), _look.belly if robot else DARK, Vector3(side * 0.24, 0.06, -0.50 if robot else -0.52))
	match _look.species:
		&"fox":
			_snout(0.17, 0.42)
			_ears(func(ear: Node3D) -> void:
				ShapeKit.add(ear, ShapeKit.cone(0.22, 0.52), fur)
				ShapeKit.add(ear, ShapeKit.cone(0.12, 0.26), DARK, Vector3(0, 0.17, 0)), Vector3(0.34, 0.56, 0.02), 0.28)
		&"bear":
			_snout(0.24, 0.22)
			_ears(func(ear: Node3D) -> void:
				ShapeKit.add(ear, ShapeKit.ball(0.20), fur)
				ShapeKit.add(ear, ShapeKit.ball(0.12), _look.belly, Vector3(0, 0, -0.12)), Vector3(0.44, 0.42, 0), 0.0)
		&"bunny":
			ShapeKit.add(head, ShapeKit.ball(0.07), _look.belly, Vector3(0, -0.05, -0.56))
			ShapeKit.add(head, ShapeKit.ball(0.20), fur.darkened(0.04), Vector3(0, -0.17, -0.44), Vector3.ZERO, Vector3(1.4, 0.8, 0.8))
			_ears(func(ear: Node3D) -> void:
				ShapeKit.add(ear, ShapeKit.capsule(0.13, 0.95), fur, Vector3(0, 0.22, 0))
				ShapeKit.add(ear, ShapeKit.capsule(0.07, 0.68), _look.belly, Vector3(0, 0.22, -0.08)), Vector3(0.22, 0.62, 0.05), 0.16)
		&"owl":
			for side: float in [-1.0, 1.0]:
				ShapeKit.add(head, ShapeKit.ball(0.24), _look.belly, Vector3(side * 0.23, 0.06, -0.40), Vector3.ZERO, Vector3(1, 1, 0.45))
			ShapeKit.add(head, ShapeKit.cone(0.10, 0.28), Color(1.0, 0.70, 0.22), Vector3(0, -0.10, -0.62), Vector3(-PI / 2 - 0.4, 0, 0))
			_ears(func(ear: Node3D) -> void: ShapeKit.add(ear, ShapeKit.cone(0.15, 0.42), fur.darkened(0.15)), Vector3(0.42, 0.50, 0), 0.5)
		&"robot":
			ShapeKit.add(head, ShapeKit.capsule(0.04, 0.45), DARK, Vector3(0, 0.62, 0))
			ShapeKit.add(head, ShapeKit.ball(0.12), _look.scarf, Vector3(0, 0.88, 0))
			_ears(func(ear: Node3D) -> void: ShapeKit.add(ear, ShapeKit.cone(0.17, 0.16, 0.17), _look.scarf, Vector3.ZERO, Vector3(0, 0, PI / 2)), Vector3(0.60, 0.0, 0), 0.0)
		&"dragon":
			_snout(0.25, 0.30)
			_ears(func(ear: Node3D) -> void: ShapeKit.add(ear, ShapeKit.cone(0.13, 0.50), _look.belly), Vector3(0.30, 0.60, 0.12), 0.35)
			for i: int in 3:
				ShapeKit.add(head, ShapeKit.cone(0.10, 0.26), _look.scarf, Vector3(0, 0.58 - i * 0.16, 0.12 + i * 0.17), Vector3(0.6 + i * 0.4, 0, 0))


func _snout(width: float, length: float) -> void:
	ShapeKit.add(head, ShapeKit.ball(0.36), _look.belly, Vector3(0, -0.14, -0.30), Vector3.ZERO, Vector3(1.25, 0.8, 0.9))
	ShapeKit.add(head, ShapeKit.cone(width, length, width * 0.35), _look.belly, Vector3(0, -0.10, -0.55 - length * 0.3), Vector3(-PI / 2, 0, 0))
	ShapeKit.add(head, ShapeKit.ball(0.085), DARK, Vector3(0, -0.07, -0.58 - length * 0.78))


func _ears(make: Callable, place: Vector3, tilt: float) -> void:
	for side: float in [-1.0, 1.0]:
		make.call(ShapeKit.group(head, Vector3(place.x * side, place.y, place.z), Vector3(0, 0, -side * tilt)))


func _build_tail() -> void:
	var start: Vector3 = Vector3(0, 0.32, 0.50)
	match _look.species:
		&"fox":
			tail = _chain(start, Vector3(0, 0.10, 0.34), [0.17, 0.27, 0.33, 0.27, 0.15], _look.fur, _look.belly)
		&"dragon":
			tail = _chain(start, Vector3(0, 0.02, 0.34), [0.28, 0.24, 0.19, 0.14, 0.12], _look.fur, _look.scarf)
		&"owl":
			tail = _chain(start, Vector3(0, 0.0, 0.26), [0.24, 0.22, 0.16], _look.fur, _look.fur.darkened(0.15), 0.4)
		&"robot":
			ShapeKit.add(body, ShapeKit.box(Vector3(0.62, 0.62, 0.30)), _look.fur, Vector3(0, 0.62, 0.62))
			ShapeKit.add(body, ShapeKit.box(Vector3(0.40, 0.12, 0.06)), _look.belly, Vector3(0, 0.70, 0.78))
		_:
			ShapeKit.add(body, ShapeKit.ball(0.22), _look.fur, Vector3(0, 0.28, 0.58))


## A row of balls, each hanging from the one before, so that it can sway.
func _chain(start: Vector3, link: Vector3, sizes: Array[float], colour: Color, end_colour: Color, flat: float = 1.0) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var last: Node3D = body
	for i: int in sizes.size():
		last = ShapeKit.group(last, start if i == 0 else link)
		ShapeKit.add(last, ShapeKit.ball(sizes[i]), end_colour if i >= sizes.size() - 2 else colour, link * 0.5, Vector3.ZERO, Vector3(1.0, flat, 1.5))
		result.append(last)
	return result
