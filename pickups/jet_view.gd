class_name JetView
extends Node3D
## The jetpack that waits on the ice: it floats and turns inside a golden ring.

@export var run: SlopeRun

var _pack: JetPack
var _ring: Node3D
var _clock: float = 0.0


func _ready() -> void:
	_pack = JetPack.new()
	add_child(_pack)
	_pack.scale = Vector3.ONE * 2.1
	_ring = ShapeKit.group(self)
	ShapeKit.add(_ring, ShapeKit.torus(1.75, 2.05), Color(1.0, 0.80, 0.25), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	for i: int in 6:
		var a: float = TAU * i / 6.0
		ShapeKit.add(_ring, ShapeKit.ball(0.20), Color(1.0, 0.96, 0.75), Vector3(sin(a), cos(a), 0) * 1.9)
	ShapeKit.merge(_ring)


func _process(delta: float) -> void:
	_clock += delta
	var spot: Vector3 = run.jets.spot
	var ahead: float = spot.z - run.view_distance
	visible = ahead > -2.0 and ahead < 330.0
	position = Vector3(spot.x, spot.y + 1.0 + 0.25 * sin(_clock * 2.6), -ahead)
	_pack.rotation.y = _clock * 2.2
	_ring.rotation.z = _clock * 0.9
	_ring.scale = Vector3.ONE * (1.0 + 0.06 * sin(_clock * 5.0))
