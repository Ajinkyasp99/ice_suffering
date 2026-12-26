class_name Catalog
extends Resource
## Everything the shop sells, in shop order. The first ride and character are free.

@export var rides: Array[RideDef]
@export var characters: Array[CharacterDef]


func find_ride(id: StringName) -> RideDef:
	for ride: RideDef in rides:
		if ride.id == id:
			return ride
	return null


func find_character(id: StringName) -> CharacterDef:
	for character: CharacterDef in characters:
		if character.id == id:
			return character
	return null
