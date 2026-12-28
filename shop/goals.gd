class_name Goals
extends RefCounted
## Three goals at a time. Each pays once and makes room for the next. There is always a next one, a bit harder.

## "run" goals must be reached in one run. The others add up over many runs.
const KINDS: Array[Dictionary] = [
	{"stat": "flips", "run": true, "first": 3, "more": 2, "most": 15, "text": "Do %s flips in one run"},
	{"stat": "coins", "run": true, "first": 100, "more": 50, "most": 500, "text": "Collect %s coins in one run"},
	{"stat": "distance", "run": false, "first": 5000, "more": 5000, "most": 60000, "text": "Ride %s m in total"},
	{"stat": "close", "run": false, "first": 8, "more": 6, "most": 60, "text": "Make %s close calls"},
	{"stat": "distance", "run": true, "first": 1500, "more": 500, "most": 6000, "text": "Ride %s m in one run"},
	{"stat": "rushes", "run": false, "first": 2, "more": 2, "most": 20, "text": "Start Rush %s times"},
	{"stat": "air", "run": true, "first": 15, "more": 5, "most": 60, "text": "Fly %s seconds in one run"},
	{"stat": "flips", "run": false, "first": 15, "more": 10, "most": 90, "text": "Do %s flips in total"},
]
const ACTIVE: int = 3
const FIRST_PAY: int = 100
const MORE_PAY: int = 50
const MOST_PAY: int = 600


class Goal extends RefCounted:
	## Its place in the endless list.
	var number: int
	## How far it is: the best run so far, or the sum.
	var have: int = 0

	func _init(number_: int, have_: int = 0) -> void:
		number = number_
		have = have_

	func kind() -> Dictionary:
		return KINDS[number % KINDS.size()]

	func target() -> int:
		var tier: int = number / KINDS.size()
		return mini(int(kind()["first"]) + tier * int(kind()["more"]), int(kind()["most"]))

	func pay() -> int:
		return mini(FIRST_PAY + MORE_PAY * (number / KINDS.size()), MOST_PAY)

	func text() -> String:
		return (kind()["text"] as String) % UiKit.number(target())

	## How far it would be if a run with these results ended now.
	func with_run(stats: Dictionary) -> int:
		var got: int = int(stats.get(kind()["stat"], 0))
		return maxi(have, got) if kind()["run"] else have + got

	func part() -> float:
		return clampf(float(have) / target(), 0.0, 1.0)

	func progress() -> String:
		return "Best so far: %s" % UiKit.number(have) if kind()["run"] else "%s of %s" % [UiKit.number(have), UiKit.number(target())]


var active: Array[Goal] = []

var _next: int = 0


func _init(saved: Variant = null) -> void:
	_read(saved)
	while active.size() < ACTIVE:
		active.append(_take())


## Adds the results of a run. Returns the goals that are done. New ones have already taken their places.
func finish_run(stats: Dictionary) -> Array[Goal]:
	var done: Array[Goal] = []
	for i: int in active.size():
		active[i].have = active[i].with_run(stats)
		if active[i].have >= active[i].target():
			done.append(active[i])
			active[i] = _take()
	return done


## The one that is closest to done.
func nearest() -> Goal:
	var best: Goal = active[0]
	for goal: Goal in active:
		if goal.part() > best.part():
			best = goal
	return best


func save() -> Dictionary:
	return {"next": _next, "active": active.map(func(goal: Goal) -> Array: return [goal.number, goal.have])}


func _take() -> Goal:
	_next += 1
	return Goal.new(_next - 1)


## Reads a save without trusting it.
func _read(saved: Variant) -> void:
	if not saved is Dictionary or not (saved as Dictionary).get("active") is Array:
		return
	var seen: Array[int] = []
	for entry: Variant in (saved as Dictionary)["active"]:
		if not entry is Array or (entry as Array).size() != 2 or active.size() >= ACTIVE:
			continue
		var pair: Array = entry
		if not (pair[0] is float or pair[0] is int) or not (pair[1] is float or pair[1] is int):
			continue
		var goal: Goal = Goal.new(clampi(int(pair[0]), 0, 100000), maxi(0, int(pair[1])))
		if goal.number in seen:
			continue
		goal.have = mini(goal.have, goal.target() - 1)
		seen.append(goal.number)
		active.append(goal)
	var next: Variant = (saved as Dictionary).get("next", 0)
	_next = clampi(int(next) if next is float or next is int else 0, 0, 100000)
	for number: int in seen:
		_next = maxi(_next, number + 1)
