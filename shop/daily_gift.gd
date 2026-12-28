class_name DailyGift
extends RefCounted
## One gift for each day the player comes. Seven in a row of growing size, then again from the first.
## A missed day loses nothing: the next gift simply waits.

const GIFTS: Array[int] = [40, 60, 80, 100, 130, 160, 300]

## Gifts opened so far.
var opened: int = 0
## The day of the last one, counted from 1970 in the player's own time.
var last_day: int = 0


static func today() -> int:
	return floori((Time.get_unix_time_from_system() + Time.get_time_zone_from_system()["bias"] * 60.0) / 86400.0)


## A day far in the future comes from a clock that was wrong, and must not lock the gifts.
func is_ready(day: int = today()) -> bool:
	return day > last_day or last_day > day + 1


## The place in the row of the next gift, 0 to 6. On a day when it is already opened, that is tomorrow's.
func place() -> int:
	return opened % GIFTS.size()


func amount() -> int:
	return GIFTS[place()]


## Returns the coins, or 0 when today's gift is already open.
func open(day: int = today()) -> int:
	if not is_ready(day):
		return 0
	var coins: int = amount()
	opened += 1
	last_day = day
	return coins
