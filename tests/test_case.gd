class_name TestCase
extends RefCounted
## Minimal assertions. Every method starting with "test_" runs on a fresh instance.

var failures: Array[String] = []
var checks := 0
var catalog: Catalog


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func equal(actual: Variant, expected: Variant, message := "") -> void:
	check(actual == expected, "%s esperado=%s obtenido=%s" % [message, expected, actual])


func session(starter := "tsubame", kokoro := "brasa") -> GameSession:
	return GameSession.start_new(catalog, "Noa", {"hair": "corto"}, kokoro, starter)
