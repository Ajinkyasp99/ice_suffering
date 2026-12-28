class_name Earnings
extends RefCounted
## Money for a run: coins picked up, distance, airtime and stunts, all multiplied by the ride's income.


static func for_coins(coins: int, income: float) -> int:
	return roundi(coins * income)


static func for_distance(tuning: Tuning, distance: float, income: float) -> int:
	return roundi(distance / 100.0 * tuning.coins_per_100_m * income)


static func for_air(tuning: Tuning, seconds: float, income: float) -> int:
	return roundi(seconds * tuning.coins_per_air_second * income)


static func for_flips(tuning: Tuning, flips: int, income: float) -> int:
	return roundi(flips * tuning.coins_per_flip * income)


static func for_close_calls(tuning: Tuning, close_calls: int, income: float) -> int:
	return roundi(close_calls * tuning.coins_per_close_call * income)


static func for_escapes(tuning: Tuning, escapes: int, income: float) -> int:
	return roundi(escapes * tuning.coins_per_escape * income)


static func total(tuning: Tuning, distance: float, coins: int, air_seconds: float, income: float, close_calls: int = 0, escapes: int = 0) -> int:
	return for_coins(coins, income) + for_distance(tuning, distance, income) + for_air(tuning, air_seconds, income) + for_close_calls(tuning, close_calls, income) + for_escapes(tuning, escapes, income)
