class_name Upgrades
extends RefCounted
## Costs and effects of the three upgrades that every ride has.

const KINDS: Array[StringName] = [&"launch", &"glide", &"income"]
const TITLES: Dictionary[StringName, String] = {&"launch": "Speed", &"glide": "Glide", &"income": "Income"}
const MAX_LEVEL: int = 10
const GAIN: Dictionary[StringName, float] = {&"launch": 0.045, &"glide": 0.085, &"income": 0.12}
const FIRST_COST: float = 60.0
const COST_GROWTH: float = 1.42


## Price of the next level. Better rides cost more to upgrade.
static func cost(ride: RideDef, level: int) -> int:
	var tier: float = 1.0 + ride.price / 4000.0
	return roundi(FIRST_COST * tier * pow(COST_GROWTH, level) / 5.0) * 5


## The ride's own strength combined with its upgrade level.
static func strength(ride: RideDef, kind: StringName, level: int) -> float:
	var base: float = ride.launch if kind == &"launch" else ride.glide if kind == &"glide" else ride.income
	return base * (1.0 + GAIN[kind] * level)
