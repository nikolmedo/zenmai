extends TestCase


func test_new_game() -> void:
	var game := session("hanabi", "dew")
	equal(game.state.trainer.name, "Noa")
	equal(game.state.equipped_part("legs").id, "hanabi_legs")
	equal(game.state.tracked, "first_beat")
	equal(GameSession.clean_name("   "), "Haru")


func test_shop_charges_and_respects_tier() -> void:
	var game := session()
	game.state.ryo = 5000
	check(not game.buy_part("namazu_head"), "shop level ignored")
	check(not game.buy_part("silent_head"), "silent part on sale")
	check(game.buy_part("kamado_arm_r"), "does not buy")
	equal(game.state.ryo, 5000 - catalog.parts["kamado_arm_r"].price)
	game.state.ryo = 0
	check(not game.buy_part("kamado_arm_r"), "buys without money")


func test_equip_and_sell() -> void:
	var game := session()
	var item := game.state.add_part("kamado_arm_r")
	var old: int = game.state.equipped.arm_r
	check(not game.sell_part(old), "sells an equipped part")
	check(game.equip(item.uid), "does not equip")
	check(game.sell_part(old), "does not sell")
	check(game.state.part(old).is_empty(), "still in the inventory")


func test_clothes() -> void:
	var game := session()
	game.state.ryo = 1000
	check(not game.wear("hat_cap"), "wears clothes it does not own")
	check(game.buy_clothes("hat_cap") and game.wear("hat_cap"), "does not wear it")
	equal(game.state.look.hat, "cap")
	check(not game.buy_clothes("hat_cap"), "buys twice")


func test_repairs() -> void:
	var game := session()
	var torso := game.state.equipped_part("torso")
	torso.damage = game.part_max_hp(torso)
	check(not game.can_fight(), "fights while broken")
	game.state.ryo = 0
	check(not game.repair_all(), "repairs without money")
	check(game.grandma_repair() and game.can_fight(), "grandma does not help")
	game.state.ryo = 500
	check(game.repair_all(), "does not repair")
	equal(torso.damage, 0)


func test_levels() -> void:
	var item := {"level": 1, "xp": 0}
	equal(Progression.gain(item, "part", 45 + 90 + 5), 2)
	equal(item, {"level": 3, "xp": 5})
	Progression.gain(item, "part", 999999)
	equal(item, {"level": 10, "xp": 0})


func test_quest_gates() -> void:
	var game := session()
	check(not game.quests.is_active("high_tide"), "chapter out of order")
	game.advance_quest("first_beat")
	var result := game.advance_quest("first_beat")
	check(result.finished, "never ends")
	equal(game.state.tracked, "high_tide")
	equal(game.quests.at_point("plaza"), ["high_tide"] as Array[String])


func test_track_only_active_quests() -> void:
	var game := session()
	check(not game.track_quest("final"), "follows a locked quest")
	check(not game.track_quest("missing"), "follows an unknown quest")
	equal(game.state.tracked, "first_beat")
	for id in ["first_beat", "first_beat", "high_tide"]:
		game.advance_quest(id)
	check(game.track_quest("perfect_broth") or not game.quests.is_active("perfect_broth"), "does not follow an active quest")
	check(game.track_quest("high_tide"), "does not follow the main quest")
	equal(game.state.tracked, "high_tide")


func test_street_winner_keeps_a_broken_part_once() -> void:
	var game := session("tsubame")
	var battle := game.create_battle("street_03", 1)
	var foe := battle.fighters[1]
	foe.parts.arm_r.hp = 0
	foe.parts.torso.hp = 0
	equal(game.finish_battle("street_03", battle).get("spoil", ""), "hanabi_arm_r")
	equal(game.finish_battle("street_03", battle).get("spoil", ""), "", "does not repeat")


func test_loose_gears_pay_once_and_every_tenth_gives_a_part() -> void:
	var game := session()
	var ryo: int = game.state.ryo
	for i in 10:
		var prize := game.collect_gear(i)
		equal(prize.part != "", i == 9)
	equal(game.state.ryo, ryo + 10 * GameSession.GEAR_RYO)
	equal(game.collect_gear(3).size(), 0, "already collected")


func test_posters_scraps_and_clocks_pay_once() -> void:
	var game := session()
	var ryo: int = game.state.ryo
	for i in 4:
		equal(game.take_poster(i).part != "", i == 3)
	equal(game.take_poster(0).size(), 0, "already taken")
	equal(game.state.ryo, ryo + 4 * GameSession.POSTER_RYO)
	var parts: int = game.state.parts.size()
	equal(game.open_scrap(0), GameSession.SCRAP[0])
	equal(game.open_scrap(0), "", "already empty")
	equal(game.state.parts.size(), parts + 1)
	equal(game.state.parts[-1].level, 1)
	equal(game.wind_clock(2).ryo, GameSession.CLOCK_RYO)
	equal(game.wind_clock(2).size(), 0, "already running")
	var back := GameState.from_dict(game.state.to_dict())
	equal([back.posters.size(), back.scraps, back.clocks], [4, [0], [2]])
	var old := game.state.to_dict()
	for key in ["posters", "scraps", "clocks"]:
		old.erase(key)
	equal(GameState.from_dict(old).posters, [], "a save from before the posters")


func test_late_delivery_goes_back_to_the_pickup() -> void:
	var game := session()
	game.state.quests.flying_ramen = {"step": 1, "done": false}
	equal(game.quests.place("flying_ramen"), "ramen")
	game.quests.start_delivery("flying_ramen")
	equal(game.quests.place("flying_ramen"), "stadium")
	check(not game.quests.tick(25.0), "still in time")
	check(game.quests.tick(2.0), "time is up")
	equal(game.quests.place("flying_ramen"), "ramen")


func test_map_destination_and_autosave_are_kept() -> void:
	var game := GameSession.start_new(catalog, "Noa", {}, "gale", "tsubame")
	equal(game.state.autosave, GameState.Autosave.ASK, "nobody has chosen yet")
	game.head_for("lighthouse")
	game.state.autosave = GameState.Autosave.ON
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(game.state.to_dict())))
	equal(copy.goal, "lighthouse")
	equal(copy.autosave, GameState.Autosave.ON)
	game.track_quest(game.state.tracked)
	equal(game.state.goal, "", "following a story replaces the destination")
	var old: Dictionary = game.state.to_dict()
	old.erase("autosave")
	old.erase("goal")
	equal(GameState.from_dict(old).autosave, GameState.Autosave.ASK, "an old save asks again")


func test_street_guide_goes_around_and_over_the_bridge() -> void:
	var guide := StreetGuide.new()
	guide.setup([{"kind": "road", "rect": Rect2(-40, -40, 80, 80)}, {"kind": "park", "rect": Rect2(-40, -40, 80, 80)},
		{"kind": "building", "rect": Rect2(-20, -4, 40, 8)}])
	var way := guide.path(Vector2(0, -20), Vector2(0, 20))
	check(way.size() > 2, "there is no way")
	for point in way:
		check(not Rect2(-19, -3, 38, 6).has_point(point), "goes through the building")
	guide = StreetGuide.new()
	guide.setup([{"kind": "park", "rect": Rect2(-40, -40, 80, 80)}], [[Vector2(-40, 0), Vector2(20, 0)]])
	way = guide.path(Vector2(-20, -20), Vector2(-20, 20))
	check(Array(way).any(func(p: Vector2) -> bool: return p.x > 20.0), "the way crosses an invisible limit")
	guide = StreetGuide.new()
	guide.setup([{"kind": "park", "rect": Rect2(-40, -40, 80, 80)}, {"kind": "water", "rect": Rect2(-4, -40, 8, 80)}, {"kind": "road", "rect": Rect2(-6, 20, 12, 6)}])
	way = guide.path(Vector2(-20, -20), Vector2(20, -20))
	check(Array(way).any(func(p: Vector2) -> bool: return absf(p.x) < 3.0 and p.y > 19.0 and p.y < 27.0), "does not use the bridge")


func _win(game: GameSession, rival: String) -> Dictionary:
	var battle := game.create_battle(rival, 1)
	for foe in battle.living(1):
		foe.parts.torso.hp = 0
	return game.finish_battle(rival, battle)


func test_first_street_win_pays_more_and_the_feat_changes() -> void:
	var game := session()
	var reward: Dictionary = catalog.rivals.street_01.reward
	equal(game.greeting("street_01"), catalog.rivals.street_01.intro)
	equal(game.challenge_for("street_01").kind, "breaks")
	var first := _win(game, "street_01")
	check(first.first and not first.challenge.met, "first win without the feat: %s" % first)
	equal(first.xp, roundi(reward.xp * (1.0 + GameSession.FIRST_WIN_BONUS)))
	equal(game.greeting("street_01"), catalog.rivals.street_01.rematch)
	equal(game.challenge_for("street_01").kind, "intact")
	var second := _win(game, "street_01")
	check(not second.first and second.challenge.met, "rematch won unharmed: %s" % second)
	equal(second.xp, roundi(reward.xp * (1.0 + 0.08 + GameSession.CHALLENGE_BONUS)))
	equal(game.challenge_for("street_01"), {"kind": "turns", "value": int(catalog.rivals.street_01.pace)}, "a quick win is measured against that rival")


func test_story_duels_carry_their_own_feat() -> void:
	var game := session()
	equal(game.challenge_for("tutorial").kind, "breaks")
	check(game.challenge_for("cup_5").is_empty(), "a story that has not started sets no feat")
	check(_win(game, "tutorial").has("challenge"), "the report carries the feat")


func test_a_defeat_says_what_to_try() -> void:
	var beats := {"strike": "kamado", "shot": "hanabi", "slash": "tsubame"}
	var kinds := []
	for setup in ["hurt", "wrong arm", "low level", "ready"]:
		var game := session()
		var battle := game.create_battle("street_12", 1)
		var weak: Variant = Battle.BEATS.find_key(battle.fighters[1].element())
		if setup == "hurt":
			game.state.equipped_part("legs").damage = game.part_max_hp(game.state.equipped_part("legs")) / 2
		if setup in ["low level", "ready"] and weak != null:
			game.equip(game.state.add_part("%s_arm_r" % beats[weak]).uid)
		if setup == "ready":
			game.state.trainer.level = 20
		battle = game.create_battle("street_12", 1)
		battle.fighters[0].parts.torso.hp = 0
		kinds.append(game.finish_battle("street_12", battle).tip.kind)
	equal(kinds[0], "repair")
	check(kinds[1] in ["element", "level"], kinds[1])
	equal(kinds[2], "level")
	equal(kinds[3], "aim")


func test_an_old_save_meets_the_new_stories() -> void:
	var game := session()
	for id in ["first_beat", "high_tide", "pier_seven", "round_two", "quarterfinal"]:
		game.state.quests[id] = {"step": 0, "done": true}
	check(not game.quests.is_active("margin_notes"), "nothing started them yet")
	var loaded := GameSession.new(catalog, game.state)
	check(loaded.quests.is_active("margin_notes") and loaded.quests.is_active("forty_years"), "stories added later do not start")
	check(not loaded.quests.is_active("every_hand"), "a story starts before its time")


func test_duels_owed_lead_to_the_rival_and_count_from_any_time() -> void:
	var game := session()
	game.state.quests["missing_photo"] = {"step": 2, "done": false}
	equal(game.quests.place("missing_photo"), "npc_10")
	check("missing_photo" in game.quests.at_point("clinic"), "whoever asked for the duel is not waiting")
	check(not game.quests.ready("missing_photo"), "ready without the duel")
	_win(game, "street_10")
	check(game.quests.ready("missing_photo"), "the duel does not count")
	equal(game.quests.place("missing_photo"), "clinic")
	game.state.quests["margin_notes"] = {"step": 1, "done": false}
	var count := game.quests.progress("margin_notes")
	equal([count[0], count[1]], [1, 3], "a duel won earlier counts")


func test_lines_wait_for_their_story() -> void:
	var game := session()
	var lines := [["A", "always"], ["B", "later", "loose_gears"]]
	equal(game.quests.spoken(lines), [["A", "always"]])
	game.state.quests["loose_gears"] = {"step": 0, "done": true}
	equal(game.quests.spoken(lines), [["A", "always"], ["B", "later"]])
