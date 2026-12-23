extends TestCase
## Walks every quest to the end through the public use cases.


func test_whole_story_completes() -> void:
	var game := session()
	var guard := 0
	while not game.quests.active().is_empty() and guard < 200:
		guard += 1
		for id in game.quests.active():
			var step := game.quests.step(id)
			game.state.trainer.level = maxi(game.state.trainer.level, step.get("min_level", 1))
			check(game.quests.level_met(id), id)
			if step.kind == "battle":
				var battle := game.create_battle(step.rival, guard)
				for foe in battle.living(1):
					foe.parts.torso.hp = 0
				check(game.finish_battle(step.rival, battle).won, step.rival)
			game.advance_quest(id)
	for id in catalog.quests:
		check(game.quests.is_done(id), "%s sin terminar" % id)
	check(game.state.kokoros.any(func(k): return k.id == "campana"), "falta el kokoro final")


func test_defeat_keeps_quest_and_gives_some_xp() -> void:
	var game := session()
	var battle := game.create_battle("tutorial", 1)
	battle.fighters[0].parts.torso.hp = 0
	var report := game.finish_battle("tutorial", battle)
	check(not report.won and report.xp > 0 and report.ryo == 0, str(report))
	check(not game.can_fight(), "sin daño persistente")
	equal(game.quests.step("primer_latido").rival, "tutorial")


func test_team_battle_brings_both_friends() -> void:
	var battle := session().create_battle("silentes_muelle", 1)
	equal(battle.living(0).size(), 3)
	equal(battle.living(1).size(), 3)
	equal(battle.fighters[1].label, "Rin Kurose")
