class_name TestCase
extends RefCounted
## Base class for rule tests. Every method that starts with "test_" is run once.

const TICK: float = 1.0 / 60.0

var failures: PackedStringArray = []
var checks: int = 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func check_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	check(absf(actual - expected) <= tolerance, "%s: got %.4f, wanted %.4f +/- %.4f" % [message, actual, expected, tolerance])


func check_equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s: got %s, wanted %s" % [message, actual, expected])
