extends TestCase


func _game(level := 1, ryo := 0) -> GameSession:
	var game := session()
	game.state.trainer.level = level
	game.state.ryo = ryo
	return game


func test_a_gadget_is_bought_once_and_at_its_level() -> void:
	var game := _game(3, 5000)
	check(not game.buy_gadget("riveted_plates"), "sold before its level")
	check(not game.buy_gadget("twelfth_key"), "a prize was on sale")
	check(game.buy_gadget("fine_oil"), "does not sell")
	equal(game.state.ryo, 5000 - game.price_of(catalog.gadgets.fine_oil.price))
	check(not game.buy_gadget("fine_oil"), "sold twice")
	check(not game.carry("twelfth_key"), "carries what it does not own")
	check(game.carry("fine_oil") and game.state.gadget == "fine_oil", "does not carry it")
	check(game.carry("") and game.state.gadget == "", "cannot be taken off")


func test_every_gadget_changes_the_fighter() -> void:
	var game := _game()
	var plain := Fighter.new(catalog, game.loadout(), 0)
	for id: String in catalog.gadgets:
		var with := Fighter.new(catalog, game.loadout().merged({"gadget": id}, true), 0)
		for mod: String in catalog.gadgets[id].mods:
			match mod:
				"speed": check(with.speed() > plain.speed(), id)
				"evasion": check(with.evasion() > plain.evasion(), id)
				"armor": check(with.parts.torso.max_hp > plain.parts.torso.max_hp, id)
				"winding": equal(with.winding, plain.winding + 1, id)
				"first_wind": check(with.modifier(mod) > 0.0 and with.modifier(mod) < 1.0, id) # see chronicle_test
				_: check(mod in ["power", "accuracy"] and with.modifier(mod) > plain.modifier(mod), id)


func test_armor_of_a_gadget_counts_the_same_everywhere() -> void:
	var game := _game()
	var before := game.part_max_hp(game.state.equipped_part("torso"))
	game.state.gadgets.append("tempered_shell")
	game.carry("tempered_shell")
	var full := game.part_max_hp(game.state.equipped_part("torso"))
	check(full > before, "the shell adds nothing")
	equal(Fighter.new(catalog, game.loadout(), 0).parts.torso.max_hp, full)


func test_saves_keep_the_gadget_and_old_ones_load() -> void:
	var game := _game()
	game.state.gadgets.append("fine_oil")
	game.carry("fine_oil")
	var raw: Dictionary = JSON.parse_string(JSON.stringify(game.state.to_dict()))
	equal(GameState.from_dict(raw).gadget, "fine_oil")
	raw.erase("gadget")
	raw.erase("gadgets")
	raw.clothes = ["top_jacket"]
	var old := GameSession.new(catalog, GameState.from_dict(raw))
	equal(old.state.gadget, "")
	check("shoes_color_f6ead2" in old.state.clothes, "an old save misses the plain clothes")


func test_a_story_finished_long_ago_still_pays_its_gadget() -> void:
	var game := _game()
	var original: Dictionary = catalog.quests.first_beat.reward
	catalog.quests.first_beat.reward = original.merged({"gadgets": ["cats_bell"], "parts": ["kamado_head"]}, true)
	game.state.quests.first_beat = {"step": 2, "done": true}
	var raw := game.state.to_dict()
	for i in 2:
		var old := GameSession.new(catalog, GameState.from_dict(raw))
		equal(old.state.gadgets.count("cats_bell"), 1)
		equal(old.state.parts.size(), 5, "only gadgets are owed")
		raw = old.state.to_dict()
	catalog.quests.first_beat.reward = original
	raw.quests.first_beat.done = false
	raw.gadgets = []
	equal(GameSession.new(catalog, GameState.from_dict(raw)).state.gadgets, [], "paid before the end")


func test_tuning_costs_ryo_and_stops_with_the_artisan() -> void:
	var game := _game(5, 9999)
	var part := game.state.equipped_part("torso")
	var cost := game.tune_cost(part)
	check(game.tune_part(part.uid), "does not tune")
	equal(game.state.ryo, 9999 - cost)
	check(game.tune_cost(part) > cost, "each level should cost more")
	game.tune_part(part.uid)
	equal(part.level, 3)
	check(not game.tune_part(part.uid), "tunes beyond what the artisan knows")
	game.state.trainer.level = Progression.CAPS.trainer
	equal(game.tune_limit(), Progression.CAPS.part)
	game.state.ryo = 0
	check(not game.tune_part(part.uid), "tunes for free")


func test_shops_never_list_nor_take_a_legend() -> void:
	var game := _game(30, 99999)
	for part: Dictionary in catalog.parts_in_shops():
		check(part.tier < Catalog.LEGEND and part.family != "silent", part.id)
		check(game.buy_part(part.id), part.id)
	for part: Dictionary in catalog.parts.values().filter(func(p: Dictionary) -> bool: return p.tier >= Catalog.LEGEND):
		check(not game.buy_part(part.id), "%s was on sale" % part.id)
		check(not game.sell_part(game.state.add_part(part.id).uid), "%s could be sold" % part.id)


func test_what_is_found_is_never_for_sale_but_sells_and_tunes() -> void:
	var game := _game(30, 99999)
	for slot in Catalog.SLOTS:
		var id := "nora_" + slot
		check(not catalog.parts_in_shops().any(func(p: Dictionary) -> bool: return p.id == id), "%s is on a shelf" % id)
		check(not game.buy_part(id), "%s was sold" % id)
		var item := game.state.add_part(id)
		var paid := game.state.ryo
		while game.tune_part(item.uid):
			pass
		paid -= game.state.ryo
		equal(item.level, Progression.CAPS.part, id)
		check(paid > catalog.parts[id].price * 2 and paid > game.sell_value(item) * 2, "%s is tuned for a profit" % id)
		var dear: Dictionary = game.state.add_part("shirasagi_" + slot)
		var full := 0
		for level in range(1, Progression.CAPS.part):
			full += game.tune_cost({"id": dear.id, "level": level})
		check(paid < full * 0.5, "%s costs %d to finish, a second tier part %d" % [id, paid, full])
		check(game.sell_part(item.uid), "%s cannot be sold" % id)
	var rng := RandomNumberGenerator.new()
	for i in 200:
		check("nora" not in Cast.random_robot(rng, catalog).values(), "somebody walks about with a stray part")


func test_growth_counts_the_same_everywhere() -> void:
	var game := _game(30, 0)
	for level: int in [1, 5, 10]:
		for slot in Catalog.SLOTS:
			game.equip(game.state.add_part("nora_" + slot, level).uid)
		var battle := Battle.new(catalog, [game.loadout()], [game.loadout()], 1)
		var fighter: Fighter = battle.fighters[0]
		for slot in Catalog.SLOTS:
			equal(fighter.parts[slot].max_hp, game.part_max_hp(game.state.equipped_part(slot)), "%s at %d" % [slot, level])
		for action in battle.actions(fighter):
			if action.id == "head":
				equal(action.power, Catalog.power(catalog.parts.nora_head, level), "the panel and the duel disagree")
			elif action.id == "arm_r":
				var mod: float = 1.0 + fighter.modifier("power")
				var hit := battle.expected_hit(fighter, battle.fighters[1], action, "head") / mod
				check(absf(hit - Catalog.power(catalog.parts.nora_arm_r, level)) <= 0.5, "the panel says another damage: %.1f" % hit)


func test_plain_parts_grow_as_ever() -> void:
	for part: Dictionary in catalog.parts.values().filter(func(p: Dictionary) -> bool: return not p.has("growth")):
		for level in range(1, Progression.CAPS.part + 1):
			equal(Catalog.factor(part, level), 1.0 + 0.05 * (level - 1), part.id)
	var game := _game()
	for level: int in [1, 10]:
		game.equip(game.state.add_part("kamado_head", level).uid)
		var battle := Battle.new(catalog, [game.loadout()], [game.loadout()], 1)
		var head: Array = battle.actions(battle.fighters[0]).filter(func(action: Dictionary) -> bool: return action.id == "head")
		equal(head[0].power, catalog.parts.kamado_head.action.power, "a plain head changed")


func test_every_few_levels_bring_something_new() -> void:
	for level in range(2, 18):
		check(not catalog.arrivals(level - 1, level).is_empty(), "nothing new at level %d" % level)
	equal(catalog.arrivals(5, 5), [])
	for tier in 3:
		var level: int = Catalog.SHOP_LEVELS[tier]
		equal(Catalog.shop_tier(level), tier + 1)
		check(level == 1 or Catalog.shop_tier(level - 1) == tier, "tier %d opens early" % tier)


func test_a_story_hands_over_its_prizes_and_says_so() -> void:
	var game := _game(3)
	var original: Dictionary = catalog.quests.first_beat.reward
	catalog.quests.first_beat.reward = original.merged({"parts": ["kamado_head"], "gadgets": ["cats_bell"], "clothes": ["hat_cap", "top_jacket"], "xp": 400}, true)
	game.advance_quest("first_beat")
	var gains: Dictionary = game.advance_quest("first_beat").gains
	catalog.quests.first_beat.reward = original
	equal(gains.gadgets, ["cats_bell"])
	equal(gains.clothes, ["hat_cap"], "what was already owned is not news")
	equal(gains.levels, 1)
	check(not gains.arrivals.is_empty(), "the shops opened a tier in silence")
	check("cats_bell" in game.state.gadgets, "the gadget never arrived")
	equal(game.state.parts[-1].level, 2, "a prize comes tuned")
	equal(Prizes.names(catalog, gains).size(), 3)


func test_the_panel_says_what_a_head_does() -> void:
	var game := _game(30, 0)
	for head: Dictionary in catalog.parts.values().filter(func(p: Dictionary) -> bool: return p.slot == "head"):
		for level: int in [1, 6, 10]:
			game.equip(game.state.add_part(head.id, level).uid)
			var battle := Battle.new(catalog, [game.loadout()], [game.loadout()], 1)
			var action: Dictionary = battle.actions(battle.fighters[0]).filter(func(a: Dictionary) -> bool: return a.id == "head")[0]
			equal(action.power, Catalog.power(head, level), "%s at %d" % [head.id, level])
			if not head.has("growth"):
				equal(action.power, int(head.action.power), "%s at %d does not grow" % [head.id, level])
