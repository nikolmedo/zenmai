extends TestCase
## Plays battles with the AI on both sides to catch stalls and unfair difficulty.

const SHOP_SETS := {1: ["tsubame", "kamado", "hanabi"], 2: ["shirasagi", "komainu"], 3: ["kitsune", "namazu"]}


## rival -> trainer level its quest asks for, so a duel added to the story is measured without being listed here
func gates() -> Dictionary:
	var found := {}
	for quest: Dictionary in catalog.quests.values():
		for step: Dictionary in quest.steps:
			if step.kind == "battle":
				found[step.rival] = int(step.get("min_level", 1))
	return found


## Win rate with gear the shop sells at that level, averaged over the available sets.
func rate(rival: String, trainer_level: int, family: String, rounds: int, vigor := -1.0) -> float:
	var wins := 0
	if vigor > 0.0:
		catalog.rivals[rival].vigor = vigor
	for i in rounds:
		var game := session("tsubame", Catalog.STARTER_KOKOROS[i % 3])
		game.state.kokoro().level = mini(15, trainer_level)
		for slot in Catalog.SLOTS:
			game.equip(game.state.add_part("%s_%s" % [family, slot], clampi(trainer_level / 2, 1, 8)).uid)
		var battle := game.create_battle(rival, i + 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var turns := 0
		while not battle.is_over() and turns < 300:
			var actor := battle.next_actor()
			var pick := BattleAI.choose(battle, actor, rng, 0.95 if actor.team == 0 else 0.55)
			battle.perform(actor, pick.action, pick.target, pick.slot)
			turns += 1
		check(battle.is_over(), "%s never ends" % rival)
		wins += 1 if battle.winner() == 0 else 0
	return float(wins) / rounds


func test_opening_is_friendly_for_every_starter() -> void:
	for family in Catalog.STARTERS:
		for rival in ["tutorial", "cup_1"]:
			var value := rate(rival, gates()[rival], family, 30)
			print("  %s against %s: %d %%" % [family, rival, value * 100])
			check(value >= 0.6, "%s against %s wins %.2f" % [family, rival, value])


func test_story_battles_are_fair() -> void:
	var levels := gates()
	check(levels.size() >= 16, "quests lost their duels")
	for rival: String in levels:
		var best := 0.0
		for family in SHOP_SETS[Catalog.shop_tier(levels[rival])]:
			best = maxf(best, rate(rival, levels[rival], family, 18))
		print("  %s: %d %%" % [rival, best * 100])
		check(best >= 0.5, "%s is too hard (%.2f)" % [rival, best])


## A duel at the level shown on screen: nobody's first robot is hopeless, and shop gear gives an edge.
func test_street_duels_are_fair() -> void:
	for n in range(1, 13):
		var id := "street_%02d" % n
		var level: int = catalog.rivals[id].bots[0].level
		var tier := Catalog.shop_tier(level)
		var rates: Array = SHOP_SETS[tier].map(func(family): return rate(id, level, family, 18))
		print("  %s level %d: %s" % [id, level, rates.map(func(r): return "%d %%" % (r * 100))])
		check(rates.max() >= 0.6, "%s is too hard" % id)
		if tier == 1:
			check(rates.min() >= 0.4, "%s punishes a starter" % id)
