extends TestCase
## Walks every quest to the end through the public use cases.


func _win(game: GameSession, rival: String, seed_value: int) -> bool:
	var battle := game.create_battle(rival, seed_value)
	for foe in battle.living(1):
		foe.parts.torso.hp = 0
	return game.finish_battle(rival, battle).won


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
				check(_win(game, step.rival, guard), step.rival)
			if step.kind == "beat":
				for rival: String in step.rivals:
					if not game.quests.ready(id):
						check(_win(game, rival, guard), rival)
			if step.kind == "find":
				for number in int(step.get("gears", 0)):
					game.collect_gear(number)
				for number in int(step.get("posters", 0)):
					game.take_poster(number)
				for number in int(step.get("scraps", 0)):
					game.open_scrap(number)
				for number in int(step.get("clocks", 0)):
					game.wind_clock(number)
			if step.kind in ["find", "beat"]:
				check(game.quests.ready(id), "%s cannot be handed in" % id)
			if step.kind == "deliver":
				equal(game.quests.place(id), step.from, id)
				game.quests.start_delivery(id)
				equal(game.quests.place(id), step.point, id)
			game.advance_quest(id)
	for id in catalog.quests:
		check(game.quests.is_done(id), "%s not finished" % id)
	check(game.state.kokoros.any(func(k): return k.id == "bell"), "the final kokoro is missing")


func test_defeat_keeps_quest_and_gives_some_xp() -> void:
	var game := session()
	var battle := game.create_battle("tutorial", 1)
	battle.fighters[0].parts.torso.hp = 0
	var report := game.finish_battle("tutorial", battle)
	check(not report.won and report.xp > 0 and report.ryo == 0, str(report))
	check(not game.can_fight(), "damage does not persist")
	equal(game.quests.step("first_beat").rival, "tutorial")


func test_team_battle_brings_both_friends() -> void:
	var battle := session().create_battle("silents_pier", 1)
	equal(battle.living(0).size(), 3)
	equal(battle.living(1).size(), 3)
	equal(battle.fighters[1].label, "Rin Kurose")
