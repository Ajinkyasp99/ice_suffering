class_name CharacterMesh
extends Resource
## One sculpted character: a single skin and the bones that move it. Made by tools/godot/bake_characters.gd.
## At rest no bone is turned, and every place is measured from the middle of the body.

@export var mesh: ArrayMesh
@export var bones: Array[StringName] = []
## Index of the bone that each bone hangs from, or -1. A parent always comes before its children.
@export var parents: PackedInt32Array = []
@export var places: PackedVector3Array = []
## From each bone to its far end.
@export var ends: PackedVector3Array = []
## How the goggles fit, see player/goggles.gd: the radius of the strap all the way round, first on the forehead and then
## over the eyes, and how far in front of the middle of the head the glasses sit in these two places.
@export var strap: PackedFloat32Array = []
@export var glasses: Vector2 = Vector2.ZERO
