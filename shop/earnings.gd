class_name Earnings
extends RefCounted
## Money for a run: coins picked up, distance and airtime, all multiplied by the ride's income.


static func for_coins(coins: int, income: float) -> int:
	return roundi(coins * income)


static func for_distance(tuning: Tuning, distance: float, income: float) -> int:
	return roundi(distance / 100.0 * tuning.coins_per_100_m * income)


static func for_air(tuning: Tuning, seconds: float, income: float) -> int:
	return roundi(seconds * tuning.coins_per_air_second * income)


static func for_flips(tuning: Tuning, flips: int, income: float) -> int:
	return roundi(flips * tuning.coins_per_flip * income)


static func total(tuning: Tuning, distance: float, coins: int, air_seconds: float, income: float) -> int:
	return for_coins(coins, income) + for_distance(tuning, distance, income) + for_air(tuning, air_seconds, income)
