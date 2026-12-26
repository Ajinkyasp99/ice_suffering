class_name JetPack
extends Node3D
## The jetpack model, on the slope as a pickup or on the rider's back. The flames only show in flight.

var burning: bool = false

var _flames: Array[Node3D] = []
var _clock: float = 0.0
var _power: float = 0.0


func _ready() -> void:
	var red: Color = Color(0.95, 0.27, 0.24)
	var pale: Color = Color(0.95, 0.97, 1.0)
	var dark: Color = Color(0.17, 0.19, 0.28)
	ShapeKit.add(self, ShapeKit.box(Vector3(0.34, 0.55, 0.22)), dark)
	for side: float in [-1.0, 1.0]:
		ShapeKit.add(self, ShapeKit.capsule(0.21, 0.95), red, Vector3(side * 0.27, 0.02, 0.05))
		ShapeKit.add(self, ShapeKit.cone(0.215, 0.14, 0.215), pale, Vector3(side * 0.27, 0.10, 0.05))
		ShapeKit.add(self, ShapeKit.cone(0.20, 0.20, 0.12), dark, Vector3(side * 0.27, -0.52, 0.05))
		ShapeKit.add(self, ShapeKit.box(Vector3(0.05, 0.34, 0.34)), pale, Vector3(side * 0.50, -0.22, 0.08), Vector3(0, 0, side * 0.35))
		var flame: Node3D = ShapeKit.group(self, Vector3(side * 0.27, -0.60, 0.05))
		ShapeKit.add(flame, ShapeKit.cone(0.0, 1.1, 0.20), Color(1.0, 0.45, 0.12), Vector3(0, -0.55, 0))
		ShapeKit.add(flame, ShapeKit.cone(0.0, 0.65, 0.12), Color(1.0, 0.92, 0.45), Vector3(0, -0.30, 0.09))
		flame.visible = false
		_flames.append(flame)
	ShapeKit.merge(self, _flames)


func _process(delta: float) -> void:
	_clock += delta
	_power = move_toward(_power, 1.0 if burning else 0.0, delta / 0.25)
	for i: int in 2:
		_flames[i].visible = _power > 0.02
		var flicker: float = 0.85 + 0.25 * sin(_clock * 47.0 + i * 2.0) + 0.15 * sin(_clock * 83.0 + i)
		_flames[i].scale = Vector3(0.8 + 0.3 * flicker, 1.25 * flicker, 0.8 + 0.3 * flicker) * maxf(_power, 0.02)
