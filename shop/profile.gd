class_name Profile
extends RefCounted
## The player's money, rides and upgrades. Every change is checked, then saved at once.

signal changed

static var _shared: Profile

var coins: int = 0
var best: int = 0
var runs: int = 0
var equipped: StringName
var owned: Array[StringName] = []
var character_id: StringName
var owned_characters: Array[StringName] = []
## Ride id to levels, in the order of Upgrades.KINDS.
var levels: Dictionary[StringName, PackedInt32Array] = {}
var catalog: Catalog = load("res://data/catalog.tres") as Catalog

var _store: SaveStore


static func shared() -> Profile:
	if _shared == null:
		_shared = Profile.new(SaveStore.new())
	return _shared


## Replaces the shared profile. Tests use this so that they never touch a real save.
static func use(profile: Profile) -> void:
	_shared = profile


func _init(store: SaveStore) -> void:
	_store = store
	_apply(store.read())


func ride() -> RideDef:
	return catalog.find_ride(equipped)


func character() -> CharacterDef:
	return catalog.find_character(character_id)


func level(kind: StringName, ride_id: StringName = equipped) -> int:
	return levels[ride_id][Upgrades.KINDS.find(kind)] if levels.has(ride_id) else 0


func strength(kind: StringName) -> float:
	return Upgrades.strength(ride(), kind, level(kind))


func upgrade_cost(kind: StringName) -> int:
	return Upgrades.cost(ride(), level(kind))


func buy_ride(id: StringName) -> bool:
	var target: RideDef = catalog.find_ride(id)
	if target == null or owned.has(id) or coins < target.price:
		return false
	coins -= target.price
	owned.append(id)
	levels[id] = PackedInt32Array([0, 0, 0])
	equipped = id
	_commit()
	return true


func equip(id: StringName) -> bool:
	if not owned.has(id):
		return false
	equipped = id
	_commit()
	return true


func buy_character(id: StringName) -> bool:
	var target: CharacterDef = catalog.find_character(id)
	if target == null or owned_characters.has(id) or coins < target.price:
		return false
	coins -= target.price
	owned_characters.append(id)
	character_id = id
	_commit()
	return true


func wear_character(id: StringName) -> bool:
	if not owned_characters.has(id):
		return false
	character_id = id
	_commit()
	return true


func buy_upgrade(kind: StringName) -> bool:
	var slot: int = Upgrades.KINDS.find(kind)
	if slot == -1 or level(kind) >= Upgrades.MAX_LEVEL or coins < upgrade_cost(kind):
		return false
	coins -= upgrade_cost(kind)
	levels[equipped][slot] += 1
	_commit()
	return true


## Adds the money from a run. Returns true for a new best distance.
func finish_run(distance: int, earned: int) -> bool:
	coins += maxi(0, earned)
	runs += 1
	var is_best: bool = distance > best
	best = maxi(best, distance)
	_commit()
	return is_best


func _commit() -> void:
	var saved_levels: Dictionary = {}
	for id: StringName in levels:
		saved_levels[String(id)] = Array(levels[id])
	if not _store.write({
		"coins": coins, "best": best, "runs": runs, "equipped": String(equipped),
		"owned": owned.map(func(id: StringName) -> String: return String(id)), "levels": saved_levels,
		"character": String(character_id),
		"characters": owned_characters.map(func(id: StringName) -> String: return String(id)),
	}):
		push_warning("The save could not be written")
	changed.emit()


## Reads a save without trusting it: unknown rides and impossible numbers are dropped.
func _apply(data: Dictionary) -> void:
	coins = maxi(0, int(data.get("coins", 0)))
	best = maxi(0, int(data.get("best", 0)))
	runs = maxi(0, int(data.get("runs", 0)))
	owned = _known(data.get("owned", []), catalog.rides[0].id, func(id: StringName) -> bool: return catalog.find_ride(id) != null)
	owned_characters = _known(data.get("characters", []), catalog.characters[0].id, func(id: StringName) -> bool: return catalog.find_character(id) != null)
	var saved_levels: Dictionary = data.get("levels", {})
	for id: StringName in owned:
		var row: Array = saved_levels.get(String(id), [])
		var clean: PackedInt32Array = PackedInt32Array([0, 0, 0])
		for i: int in mini(3, row.size()):
			clean[i] = clampi(int(row[i]), 0, Upgrades.MAX_LEVEL)
		levels[id] = clean
	var wanted: StringName = StringName(str(data.get("equipped", "")))
	equipped = wanted if owned.has(wanted) else owned[0]
	var worn: StringName = StringName(str(data.get("character", "")))
	character_id = worn if owned_characters.has(worn) else owned_characters[0]


## The free item first, then every saved item that still exists, without repeats.
func _known(saved: Variant, free: StringName, exists: Callable) -> Array[StringName]:
	var result: Array[StringName] = [free]
	for entry: Variant in saved as Array if saved is Array else []:
		var id: StringName = StringName(str(entry))
		if exists.call(id) and not result.has(id):
			result.append(id)
	return result
