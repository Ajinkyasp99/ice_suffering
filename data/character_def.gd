class_name CharacterDef
extends Resource
## One character. Built from shapes, so the look is a set of colours and parts.

@export var id: StringName
@export var title: String
@export var price: int
@export var fur: Color
@export var belly: Color
@export var coat: Color
@export var scarf: Color
## &"fox", &"penguin", &"bear", &"panda", &"bunny", &"reindeer", &"owl", &"snowman", &"robot", &"yeti" or &"dragon".
@export var species: StringName
