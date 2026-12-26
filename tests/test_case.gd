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
	check(actual == expected, "%s expected=%s got=%s" % [message, expected, actual])


func session(starter := "tsubame", kokoro := "ember") -> GameSession:
	return GameSession.start_new(catalog, "Noa", {"hair": "short"}, kokoro, starter)


## Fights a duel to its end with the AI on both sides, the way the scene does. Returns how many turns were played.
func fight(battle: Battle, rng: RandomNumberGenerator, mine := 0.95, theirs := 0.55, limit := 300) -> int:
	var played := 0
	while not battle.is_over() and played < limit:
		if not battle.by_rounds:
			var actor := battle.next_actor()
			var pick := BattleAI.choose(battle, actor, rng, mine if actor.team == 0 else theirs)
			battle.perform(actor, pick.action, pick.target, pick.slot)
			played += 1
			continue
		for turn in battle.begin_round():
			battle.give(turn, BattleAI.order(battle, turn, rng, mine if turn.actor.team == 0 else theirs))
		battle.close_orders()
		var turn := battle.next_order()
		while not turn.is_empty():
			battle.carry_out(turn)
			played += 1
			turn = battle.next_order()
	return played
