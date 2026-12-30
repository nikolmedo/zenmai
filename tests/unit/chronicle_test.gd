extends TestCase
## Luna: her tale, what is decided about Knot, the pages of the Register, her hints, her key and her duel.

const FOLDER := "user://test_chronicle"
const TALE := Chronicle.QUEST


## A game with the pier behind it and that many steps of Luna's tale taken.
func _game(steps := 0) -> GameSession:
	var game := session()
	game.state.quests["pier_seven"] = {"step": 0, "done": true}
	game.quests.refresh()
	for i in steps:
		game.advance_quest(TALE)
	return game


func _option(game: GameSession, key: String) -> Dictionary:
	for option: Dictionary in game.quests.step(TALE).choice.options:
		if option.get("key", "stay" if option.get("stay", false) else "") == key:
			return option
	return {}


## Answers the question about Knot and closes the tale.
func _decide(game: GameSession, key: String) -> Dictionary:
	game.remember(game.quests.step(TALE).choice, _option(game, key))
	return game.advance_quest(TALE)


func test_the_tale_opens_after_the_pier_and_asks_for_no_duel() -> void:
	var early := session()
	early.quests.refresh()
	check(not early.quests.is_active(TALE), "it starts before anybody has heard of the voiceless")
	var game := _game()
	check(game.quests.is_active(TALE), "the tale does not open")
	check(not catalog.quests[TALE].main, "it is a side story")
	equal(catalog.quests[TALE].steps.map(func(step: Dictionary) -> String: return step.point), ["luna", "luna", "mooring", "pier", "luna"])
	check(catalog.quests[TALE].steps.all(func(step: Dictionary) -> bool: return step.kind in ["talk", "find"]), "nobody has to fight")
	for step: Dictionary in catalog.quests[TALE].steps:
		check(TALE in game.quests.at_point(step.point), "nothing to do at %s" % step.point)
		game.advance_quest(TALE)


func test_clocks_wound_before_meeting_her_count() -> void:
	var game := _game(1)
	check(not game.quests.ready(TALE), "no clock is wound yet")
	for clock in 2:
		game.wind_clock(clock)
	equal(game.quests.progress(TALE), [2, 3] as Array[int])
	game.wind_clock(6)
	check(game.quests.ready(TALE), "three are enough")
	var done := _game()
	for clock in Chronicle.ENTRIES.size():
		done.wind_clock(clock)
	var first: Dictionary = done.quests.step(TALE)
	equal(done.quests.spoken(first.lines).size(), first.lines.size() - 1, "Nozomi's clocks are only spoken of once they run")
	done.state.quests["stopped_clocks"] = {"step": 0, "done": true}
	equal(done.quests.spoken(first.lines).size(), first.lines.size())
	done.advance_quest(TALE)
	check(done.quests.ready(TALE), "a player who has wound them all has to go round again")


func test_both_answers_about_knot_are_kept_and_pay_the_same() -> void:
	var paid := []
	for key: String in ["hand", "heart"]:
		var game := _game(4)
		var ryo: int = game.state.ryo
		equal(game.chronicle.choice(), "")
		var result := _decide(game, key)
		check(result.finished, "the tale goes on")
		equal(game.chronicle.choice(), key)
		equal(result.gains.gadgets, ["crescent_key"])
		check("crescent_key" in game.state.gadgets, "no keepsake")
		paid.append([game.state.ryo - ryo, result.gains.xp])
		game.remember({"note": Chronicle.KNOT}, {"key": "other"})
		equal(game.chronicle.choice(), key, "the first answer stands")
	equal(paid[0], paid[1], "one of the answers is punished")


func test_it_can_be_thought_over() -> void:
	var game := _game(4)
	var options: Array = game.quests.step(TALE).choice.options
	check(options.back().get("stay", false), "closing the question takes the last answer, which must decide nothing")
	game.remember(game.quests.step(TALE).choice, options.back())
	equal(game.chronicle.choice(), "")
	check(game.quests.is_active(TALE), "it was settled without an answer")


func test_everybody_has_something_to_say_before_and_after() -> void:
	for id: String in ["luna", "mooring"]:
		var host: Dictionary = Cast.HOSTS[id]
		check(JournalScreen.PLACES.has(id), "%s is not on the map" % id)
		check(CityLayout.POSTS.has(id), "%s stands nowhere" % id)
		var open := Cast.lines_of(host)
		check(open.size() >= 2, "%s has little to say" % id)
		for key: String in ["hand", "heart"]:
			var later := Cast.lines_of(host, key)
			check(later.size() > open.size(), "%s says nothing about what became of Knot" % id)
			check(open.all(func(line: String) -> bool: return line in later), "%s forgets the rest" % id)
	for id: String in Cast.HOSTS:
		equal(Cast.lines_of(Cast.HOSTS[id]), Cast.HOSTS[id].get("lines", []))
	check(Cast.KNOT_HEARTS.has("") and Cast.KNOT_HEARTS.has("hand") and Cast.KNOT_HEARTS.has("heart"), "a heart without a colour")


func test_the_register_fills_as_the_clocks_run() -> void:
	equal(Chronicle.ENTRIES.size(), StreetClocks.SPOTS.size(), "one entry for each clock")
	var game := _game()
	game.wind_clock(3)
	check(not game.chronicle.met(), "nobody has met her")
	equal(game.chronicle.entry(3), {}, "and nobody has told of the Register")
	equal(_page(game).card.title, "???")
	game.advance_quest(TALE)
	check(game.chronicle.met(), "she is not remembered")
	equal(game.chronicle.entry(3), Chronicle.ENTRIES[3])
	equal(game.chronicle.entry(99), {})
	equal(_page(game).card.title, "The 11:11 Register")
	check(not game.chronicle.knows_knot(), "Knot has not been mentioned")
	game.advance_quest(TALE)
	check(game.chronicle.knows_knot(), "Knot has been mentioned")


func _page(game: GameSession) -> Dictionary:
	return Discoveries.entries(game).filter(func(row: Dictionary) -> bool: return row.key == "register")[0]


func test_one_hint_a_tide_and_never_the_same() -> void:
	var stranger := _game()
	equal(stranger.chronicle.hint(), {}, "a hint from somebody unknown")
	var game := _game(1)
	var said := []
	for tide in Chronicle.HINTS.size() + 3:
		game.state.play_seconds = tide * Tides.SPAN + 1.0
		var first := game.chronicle.hint()
		equal(game.chronicle.hint(), first, "asking twice changes it")
		var row := game.chronicle.take_hint()
		equal(row, first)
		if not row.is_empty():
			check(row.id not in said, "%s again" % row.id)
			said.append(row.id)
		equal(game.chronicle.take_hint(), {}, "two in one tide")
	check(said.size() > 3, "hardly a hint")
	check("clocks" not in said, "the tale is asking for clocks already")


func test_a_hint_is_about_something_unfinished() -> void:
	var game := _game(2)
	check(game.chronicle.pending("clocks"), "clocks are still stopped")
	check(game.chronicle.pending("fish"), "nothing was fished")
	check(not game.chronicle.pending("riddle"), "there is no riddle in hand")
	check(not game.chronicle.pending("posters"), "she speaks of posters nobody has seen")
	game.state.posters.append(0)
	check(game.chronicle.pending("posters"), "one poster is a start")
	game.state.fish["any"] = {}
	check(not game.chronicle.pending("fish"), "fishing has begun")
	for clock in Chronicle.ENTRIES.size():
		game.wind_clock(clock)
	check(not game.chronicle.pending("clocks"), "they all run")
	for row in Chronicle.HINTS:
		check(String(row.say).length() <= 140, "too long: %s" % row.say)


func test_all_of_it_is_saved_and_old_saves_load() -> void:
	var game := _game(1)
	var row := game.chronicle.take_hint()
	for clock in 3:
		game.wind_clock(clock)
	for i in 3:
		game.advance_quest(TALE)
	_decide(game, "heart")
	game.carry("crescent_key")
	var repo := SaveRepository.new(FOLDER)
	equal(repo.save("save_1", game.state), OK)
	var back := GameSession.new(catalog, repo.load_state("save_1"))
	equal(back.chronicle.choice(), "heart")
	check(back.quests.is_done(TALE), "the tale is open again")
	check(back.chronicle.met() and back.chronicle.heard(row.id), "she has forgotten")
	equal(back.chronicle.hint(), {}, "a second hint in the same tide after loading")
	equal(back.state.gadgets, game.state.gadgets)
	equal(back.loadout().gadget, "crescent_key")
	equal(back.chronicle.entry(2), Chronicle.ENTRIES[2])
	# A save from before Luna knows neither her tale nor her notes, and may have finished everything else.
	var old := session().state.to_dict()
	old.erase("notes")
	old.quests = {"pier_seven": {"step": 0, "done": true}, "final": {"step": 0, "done": true}}
	old.clocks = [0, 1, 2, 3, 4, 5, 6, 7]
	var older := GameSession.new(catalog, GameState.from_dict(old))
	older.quests.refresh()
	check(older.quests.is_active(TALE), "an old save never meets her")
	check(not older.quests.is_active("minute_after"), "the duel comes before the tale")
	equal(older.chronicle.choice(), "")
	for i in 4:
		older.advance_quest(TALE)
	_decide(older, "hand")
	check(older.quests.is_active("minute_after"), "the duel is never offered")


func test_the_crescent_key_helps_the_first_time_only() -> void:
	var game := session()
	game.state.gadgets.append("crescent_key")
	var plain := game.create_battle("street_01", 7)
	game.carry("crescent_key")
	var battle := game.create_battle("street_01", 7)
	var before := plain.fighters[0]
	var me := battle.fighters[0]
	var whole := _winding(plain, before)
	check(is_equal_approx(_winding(battle, me), whole * 0.5), "the first one is not shorter")
	check(is_equal_approx(_winding(battle, me), whole), "the second one is")
	# Nothing else about the fighter changes, or it would weigh on duels.
	equal(me.speed(), before.speed())
	equal(me.parts.torso.max_hp, before.parts.torso.max_hp)


## Time that winding up takes a fighter.
func _winding(battle: Battle, actor: Fighter) -> float:
	var now := battle.time
	actor.winding = 0
	battle.perform(actor, "wind")
	equal(actor.winding, 3)
	return actor.next_time - now


func test_in_rounds_the_time_saved_is_tempo() -> void:
	var game := session()
	game.state.gadgets.append("crescent_key")
	game.carry("crescent_key")
	var battle := game.create_battle("cats", 7)
	check(battle.by_rounds, "a team fights in rounds")
	var me := battle.fighters[0]
	battle.begin_round()
	var before: float = battle._tempo.get(me.id, 0.0)
	battle._wind(me, 3, [])
	equal(battle._tempo.get(me.id, 0.0), before, "being wound by another is not winding up")
	check(not me.wound, "and does not use the key")
	battle.perform(me, "wind")
	check(is_equal_approx(battle._tempo[me.id], before + 0.5), "no tempo")
	battle.perform(me, "wind")
	check(is_equal_approx(battle._tempo[me.id], before + 0.5), "tempo twice")


func test_the_duel_waits_for_the_credits_and_the_tale() -> void:
	equal(catalog.quests["minute_after"].requires, ["final", TALE])
	var rival: Dictionary = catalog.rivals.luna_true
	check(not rival.street, "she would challenge people in the street")
	equal(Cast.look_for(Cast.HOSTS.luna, catalog), rival.look.merged({"watch": true}, true), "she dresses the same everywhere, with the watch of a robot's owner")


## She wins by emptying the key, not by hitting hardest: measured against another duel from after the credits, with a robot
## that both can be fought with.
func test_her_karakuri_steals_winding() -> void:
	var hers := _style("luna_true")
	var other := _style("rin_true")
	check(hers.stolen >= 8.0, "she steals %.1f turns of winding a duel" % hers.stolen)
	check(hers.blow < other.blow, "she hits harder than Rin: %.3f against %.3f" % [hers.blow, other.blow])
	check(hers.wound > other.wound, "she makes nobody wind more than Rin does")


## What a rival does to a player of the level they ask for: winding taken in a duel, armor taken in a turn, and the
## share of the player's turns that goes into winding up.
func _style(rival: String) -> Dictionary:
	const DUELS := 8
	var sum := {"stolen": 0.0, "blow": 0.0, "wound": 0.0}
	var turns := [0, 0]
	for run in DUELS:
		var game := session("tsubame", Catalog.STARTER_KOKOROS[run % 3])
		game.state.kokoro().level = 15
		for slot in Catalog.SLOTS:
			game.equip(game.state.add_part("namazu_" + slot, 8).uid)
		var battle := game.create_battle(rival, run + 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = run
		while not battle.is_over() and turns[0] < 2000:
			var actor := battle.next_actor()
			var foe := battle.living(1 - actor.team)[0]
			var pick := BattleAI.choose(battle, actor, rng, 0.95 if actor.team == 0 else 0.55)
			var winding := foe.winding
			var armor := foe.total_ratio()
			battle.perform(actor, pick.action, pick.target, pick.slot)
			turns[actor.team] += 1
			if actor.team == 1:
				sum.stolen += maxi(winding - foe.winding, 0)
				sum.blow += maxf(armor - foe.total_ratio(), 0.0)
			elif pick.action == "wind":
				sum.wound += 1.0
	return {"stolen": sum.stolen / DUELS, "blow": sum.blow / turns[1], "wound": sum.wound / turns[0]}
