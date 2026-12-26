class_name RideDef
extends Resource
## One sled, board or pair of skis.

@export var id: StringName
@export var title: String
## &"sled", &"board" or &"skis".
@export var kind: StringName
@export var price: int
@export var launch: float = 1.0
@export var glide: float = 1.0
@export var income: float = 1.0
@export var main_colour: Color
@export var second_colour: Color
