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
func rate(rival: String, trainer_level: int, family: String, rounds: int, vigor := -1.0, part_level := 0) -> float:
	var wins := 0
	if vigor > 0.0:
		catalog.rivals[rival].vigor = vigor
	for i in rounds:
		var game := session("tsubame", Catalog.STARTER_KOKOROS[i % 3])
		game.state.kokoro().level = mini(15, trainer_level)
		for slot in Catalog.SLOTS:
			game.equip(game.state.add_part("%s_%s" % [family, slot], part_level if part_level > 0 else clampi(trainer_level / 2, 1, 8)).uid)
		var battle := game.create_battle(rival, i + 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		fight(battle, rng)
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
	for id: String in catalog.street_rivals():
		var level: int = catalog.rivals[id].bots[0].level
		var tier := Catalog.shop_tier(level)
		var rates: Array = SHOP_SETS[tier].map(func(family): return rate(id, level, family, 18))
		print("  %s level %d: %s" % [id, level, rates.map(func(r): return "%d %%" % (r * 100))])
		check(rates.max() >= 0.6, "%s is too hard" % id)
		if tier == 1:
			check(rates.min() >= 0.4, "%s punishes a starter" % id)


## A whole robot out of the alleys against street rivals of the player's level: last when it is found, one more of the
## first tier halfway up, and a match for the best shop sets of the same level at the top.
func test_a_stray_is_worth_the_trouble() -> void:
	# part level -> trainer level that can tune that far, and the street rivals of that age
	var ages := {1: [1, ["street_01", "street_02", "street_03"]], 5: [8, ["street_08", "street_09", "street_10"]], 10: [18, ["street_10", "street_11", "street_12"]]}
	for level: int in ages:
		var trainer: int = ages[level][0]
		var rivals: Array = ages[level][1]
		var before := rivals.map(func(id: String) -> int: return catalog.rivals[id].bots[0].level)
		for id: String in rivals:
			catalog.rivals[id].bots[0].level = trainer
		var found := {}
		for family: String in ["nora"] + SHOP_SETS[1] + SHOP_SETS[3]:
			found[family] = 0.0
			for id: String in rivals:
				found[family] += rate(id, trainer, family, 30, -1.0, level) / rivals.size()
		for i in rivals.size():
			catalog.rivals[rivals[i]].bots[0].level = before[i]
		print("  parts at %d: %s" % [level, ", ".join(found.keys().map(func(family: String) -> String: return "%s %d %%" % [family, found[family] * 100]))])
		var first: Array = SHOP_SETS[1].map(func(family: String) -> float: return found[family])
		var third: Array = SHOP_SETS[3].map(func(family: String) -> float: return found[family])
		match level:
			1: check(found.nora < first.min() and found.nora >= 0.5, "a stray just found wins %.2f" % found.nora)
			5: check(found.nora >= first.min() - 0.05 and found.nora < third.min(), "a stray halfway up wins %.2f" % found.nora)
			10: check(found.nora >= first.max() + 0.1 and found.nora >= third.min() - 0.15, "a finished stray wins %.2f" % found.nora)
