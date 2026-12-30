class_name JetPack
extends Node3D
## The jetpack model, on the slope as a pickup or on the rider's back. The flames only show in flight.

const PACK: ArrayMesh = preload("res://items/models/jet.res")
const FLAME: ArrayMesh = preload("res://items/models/flame.res")
## The mouth of the right turbine.
const MOUTH: Vector3 = Vector3(0.36, -0.45, 0.12)
const FLAME_SIZE: float = 0.85

var burning: bool = false

var _flames: Array[Node3D] = []
var _clock: float = 0.0
var _power: float = 0.0


func _ready() -> void:
	ItemLook.add(self, PACK)
	for side: float in [-1.0, 1.0]:
		var flame: Node3D = ItemLook.add(self, FLAME)
		flame.position = MOUTH * Vector3(side, 1.0, 1.0)
		flame.visible = false
		_flames.append(flame)


func _process(delta: float) -> void:
	_clock += delta
	_power = move_toward(_power, 1.0 if burning else 0.0, delta / 0.25)
	for i: int in 2:
		_flames[i].visible = _power > 0.02
		var flicker: float = 0.85 + 0.25 * sin(_clock * 47.0 + i * 2.0) + 0.15 * sin(_clock * 83.0 + i)
		_flames[i].scale = Vector3(0.8 + 0.3 * flicker, 1.25 * flicker, 0.8 + 0.3 * flicker) * maxf(_power, 0.02) * FLAME_SIZE
