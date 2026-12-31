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
var goals: Goals
var gift: DailyGift
## The best distance on the slope of one week.
var week: int = 0
var week_best: int = 0
var catalog: Catalog = load("res://data/catalog.tres") as Catalog

var _store: SaveStore
## The longest recorded run of the usual slope (false) and of the slope of the week (true), read when first needed.
var _ghosts: Dictionary[bool, GhostTrack] = {}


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


## The best thing to buy now: the best new ride that the money is enough for, or else the cheapest upgrade.
## Has a title and a cost, or is empty when nothing can be bought.
func suggestion() -> Dictionary:
	for i: int in range(catalog.rides.size() - 1, 0, -1):
		var target: RideDef = catalog.rides[i]
		if not owned.has(target.id) and target.price <= coins and target.price > ride().price:
			return {"title": target.title, "cost": target.price}
	var best_kind: StringName = &""
	for kind: StringName in Upgrades.KINDS:
		if level(kind) < Upgrades.MAX_LEVEL and upgrade_cost(kind) <= coins and (best_kind.is_empty() or level(kind) < level(best_kind)):
			best_kind = kind
	return {} if best_kind.is_empty() else {"title": "%s %d" % [Upgrades.TITLES[best_kind], level(best_kind) + 1], "cost": upgrade_cost(best_kind)}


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


## Adds the money from a run. Returns true for a new best distance. The slope of the week has a best of its own.
func finish_run(distance: int, earned: int, weekly: bool = false) -> bool:
	coins += maxi(0, earned)
	runs += 1
	var is_best: bool = distance > (best_of_week() if weekly else best)
	if weekly:
		week_best = maxi(best_of_week(), distance)
		week = Weekly.number()
	else:
		best = maxi(best, distance)
	_commit()
	return is_best


## Call before finish_run, which saves. Pays for goals that are done and returns them.
func reach_goals(stats: Dictionary) -> Array[Goals.Goal]:
	var done: Array[Goals.Goal] = goals.finish_run(stats)
	for goal: Goals.Goal in done:
		coins += goal.pay()
	return done


func best_of_week(now: int = Weekly.number()) -> int:
	return week_best if week == now else 0


## The recorded run that rides along on this slope, or null. A ghost of another week, or of hills that an update has
## changed since, does not count.
func ghost(weekly: bool, slope_seed: int) -> GhostTrack:
	if not _ghosts.has(weekly):
		_ghosts[weekly] = GhostTrack.from_save(_ghost_store(weekly).read())
	var found: GhostTrack = _ghosts[weekly]
	return found if found != null and found.slope_seed == slope_seed and found.shape == GhostTrack.shape_of(slope_seed) else null


## Keeps the ride as the new ghost when it went further than the old one. In a file of its own, away from the money.
func keep_ghost(track: GhostTrack, weekly: bool) -> bool:
	var old: GhostTrack = ghost(weekly, track.slope_seed)
	if track.distance <= 0 or old != null and old.distance >= track.distance:
		return false
	_ghosts[weekly] = track
	if not _ghost_store(weekly).write(track.to_save()):
		push_warning("The ghost could not be written")
	return true


func _ghost_store(weekly: bool) -> SaveStore:
	return _store.beside("_ghost_week" if weekly else "_ghost")


## Returns the coins, or 0 when today's gift is already open.
func open_gift(day: int = DailyGift.today()) -> int:
	var found: int = gift.open(day)
	if found > 0:
		coins += found
		_commit()
	return found


func _commit() -> void:
	var saved_levels: Dictionary = {}
	for id: StringName in levels:
		saved_levels[String(id)] = Array(levels[id])
	if not _store.write({
		"coins": coins, "best": best, "runs": runs, "equipped": String(equipped),
		"owned": owned.map(func(id: StringName) -> String: return String(id)), "levels": saved_levels,
		"character": String(character_id),
		"characters": owned_characters.map(func(id: StringName) -> String: return String(id)),
		"goals": goals.save(), "gift": {"opened": gift.opened, "day": gift.last_day},
		"week": week, "week_best": week_best,
	}):
		push_warning("The save could not be written")
	changed.emit()


## Reads a save without trusting it: unknown rides and impossible numbers are dropped.
func _apply(data: Dictionary) -> void:
	coins = maxi(0, _whole(data.get("coins", 0)))
	best = maxi(0, _whole(data.get("best", 0)))
	runs = maxi(0, _whole(data.get("runs", 0)))
	week = maxi(0, _whole(data.get("week", 0)))
	week_best = maxi(0, _whole(data.get("week_best", 0)))
	goals = Goals.new(data.get("goals"))
	gift = DailyGift.new()
	if data.get("gift") is Dictionary:
		var saved_gift: Dictionary = data["gift"]
		gift.opened = maxi(0, _whole(saved_gift.get("opened", 0)))
		gift.last_day = maxi(0, _whole(saved_gift.get("day", 0)))
	owned = _known(data.get("owned", []), catalog.rides[0].id, func(id: StringName) -> bool: return catalog.find_ride(id) != null)
	owned_characters = _known(data.get("characters", []), catalog.characters[0].id, func(id: StringName) -> bool: return catalog.find_character(id) != null)
	var saved_levels: Dictionary = data["levels"] if data.get("levels") is Dictionary else {}
	for id: StringName in owned:
		var row: Array = saved_levels[String(id)] if saved_levels.get(String(id)) is Array else []
		var clean: PackedInt32Array = PackedInt32Array([0, 0, 0])
		for i: int in mini(3, row.size()):
			clean[i] = clampi(_whole(row[i]), 0, Upgrades.MAX_LEVEL)
		levels[id] = clean
	var wanted: StringName = StringName(str(data.get("equipped", "")))
	equipped = wanted if owned.has(wanted) else owned[0]
	var worn: StringName = StringName(str(data.get("character", "")))
	character_id = worn if owned_characters.has(worn) else owned_characters[0]


func _whole(value: Variant) -> int:
	return int(value) if value is float or value is int else 0


## The free item first, then every saved item that still exists, without repeats.
func _known(saved: Variant, free: StringName, exists: Callable) -> Array[StringName]:
	var result: Array[StringName] = [free]
	for entry: Variant in saved as Array if saved is Array else []:
		var id: StringName = StringName(str(entry))
		if exists.call(id) and not result.has(id):
			result.append(id)
	return result
