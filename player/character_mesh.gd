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
