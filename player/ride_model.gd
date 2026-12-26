class_name RideModel
extends RefCounted
## Builds a sled, a board or a pair of skis in the colours of its definition.


static func build(parent: Node3D, ride: RideDef) -> void:
	match ride.kind:
		&"board":
			_board(parent, ride)
		&"skis":
			_skis(parent, ride)
		_:
			_sled(parent, ride)
	ShapeKit.merge(parent)


static func _sled(parent: Node3D, ride: RideDef) -> void:
	for x: float in [-0.42, 0.0, 0.42]:
		ShapeKit.add(parent, ShapeKit.box(Vector3(0.38, 0.09, 2.3)), ride.main_colour.lightened(0.1 if x == 0.0 else 0.0), Vector3(x, 0.32, 0.0))
	for z: float in [-0.7, 0.7]:
		ShapeKit.add(parent, ShapeKit.box(Vector3(1.3, 0.12, 0.16)), ride.second_colour, Vector3(0, 0.23, z))
	for x: float in [-0.62, 0.62]:
		ShapeKit.add(parent, ShapeKit.capsule(0.075, 2.5), ride.second_colour, Vector3(x, 0.1, 0.05), Vector3(PI / 2, 0, 0))
		ShapeKit.add(parent, ShapeKit.capsule(0.075, 0.85), ride.second_colour, Vector3(x, 0.38, -1.36), Vector3(-0.75, 0, 0))
	ShapeKit.add(parent, ShapeKit.capsule(0.08, 1.35), ride.second_colour, Vector3(0, 0.66, -1.62), Vector3(0, 0, PI / 2))


static func _board(parent: Node3D, ride: RideDef) -> void:
	ShapeKit.add(parent, ShapeKit.box(Vector3(0.80, 0.09, 1.9)), ride.main_colour, Vector3(0, 0.12, 0))
	for side: float in [-1.0, 1.0]:
		var tip: Node3D = ShapeKit.group(parent, Vector3(0, 0.12, side * 0.95), Vector3(side * -0.32, 0, 0))
		ShapeKit.add(tip, ShapeKit.cone(0.40, 0.09, 0.40), ride.main_colour, Vector3(0, 0, side * 0.12), Vector3.ZERO, Vector3(1, 1, 1.25))
		ShapeKit.add(tip, ShapeKit.cone(0.22, 0.10, 0.22), ride.second_colour, Vector3(0, 0.01, side * 0.16), Vector3.ZERO, Vector3(1, 1, 1.25))
		ShapeKit.add(parent, ShapeKit.box(Vector3(0.62, 0.10, 0.26)), Color(0.16, 0.16, 0.24), Vector3(0, 0.20, side * 0.42))
	ShapeKit.add(parent, ShapeKit.box(Vector3(0.16, 0.10, 1.9)), ride.second_colour, Vector3(0, 0.125, 0))


static func _skis(parent: Node3D, ride: RideDef) -> void:
	for x: float in [-0.34, 0.34]:
		ShapeKit.add(parent, ShapeKit.box(Vector3(0.26, 0.07, 2.7)), ride.main_colour, Vector3(x, 0.10, 0))
		ShapeKit.add(parent, ShapeKit.box(Vector3(0.09, 0.08, 2.7)), ride.second_colour, Vector3(x, 0.105, 0))
		var tip: Node3D = ShapeKit.group(parent, Vector3(x, 0.10, -1.33), Vector3(0.45, 0, 0))
		ShapeKit.add(tip, ShapeKit.box(Vector3(0.26, 0.07, 0.34)), ride.second_colour, Vector3(0, 0, -0.16))
		ShapeKit.add(tip, ShapeKit.cone(0.13, 0.07, 0.13), ride.second_colour, Vector3(0, 0, -0.33))
		ShapeKit.add(parent, ShapeKit.box(Vector3(0.28, 0.12, 0.5)), Color(0.16, 0.16, 0.24), Vector3(x, 0.18, 0.05))
