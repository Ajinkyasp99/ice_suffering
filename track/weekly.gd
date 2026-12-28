class_name Weekly
extends RefCounted
## The slope of the week: the same for everyone from Monday to Sunday, in world time.

const FIRST_SEED: int = 1000
const DAY: int = 86400

## Set while the player rides it instead of the usual slope.
static var chosen: bool = false


## Counts weeks. The world clock started on a Thursday.
static func number(unix: float = Time.get_unix_time_from_system()) -> int:
	return floori((unix / DAY + 3.0) / 7.0)


static func slope_seed(unix: float = Time.get_unix_time_from_system()) -> int:
	return FIRST_SEED + number(unix)


## Whole days until a new slope comes, 1 to 7.
static func days_left(unix: float = Time.get_unix_time_from_system()) -> int:
	return 7 - posmod(floori(unix / DAY) + 3, 7)
