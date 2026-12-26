extends TestCase


func _duel(seed_value := 7) -> Battle:
	return session().create_battle("street_01", seed_value)


func test_faster_fighter_goes_first() -> void:
	var battle := Battle.new(catalog, [session("kamado", "dew").loadout()], [session("tsubame", "gale").loadout()], 1)
	equal(battle.next_actor().team, 1)


func test_actions_cost_winding_and_wind_restores() -> void:
	var battle := _duel()
	var actor := battle.next_actor()
	var foe := battle.living(1 - actor.team)[0]
	actor.winding = 3
	battle.perform(actor, "arm_l", foe)
	equal(actor.winding, 0)
	equal(battle.perform(actor, "arm_l", foe).size(), 0, "cannot act without winding")
	battle.perform(actor, "wind")
	equal(actor.winding, 3)


func test_broken_part_cannot_act_and_torso_ends_duel() -> void:
	var battle := _duel()
	var me := battle.fighters[0]
	me.parts.arm_r.hp = 0
	check(not battle.actions(me)[0].usable, "broken arm is usable")
	battle.fighters[1].parts.torso.hp = 1
	me.winding = 6
	for i in 30:
		if battle.is_over():
			break
		me.winding = 6
		battle.perform(me, "arm_l", battle.fighters[1], "torso")
	equal(battle.winner(), 0)


func test_element_wheel() -> void:
	equal(Battle.element_factor("strike", "shot"), 1.35)
	equal(Battle.element_factor("shot", "strike"), 0.75)
	equal(Battle.element_factor("spark", "strike"), 1.0)


func test_guard_reduces_damage_until_next_turn() -> void:
	var battle := _duel()
	var me := battle.fighters[0]
	var foe := battle.fighters[1]
	var action := battle.actions(foe)[0]
	var open := battle.expected_hit(foe, me, action)
	me.guard = 0.5
	check(is_equal_approx(battle.expected_hit(foe, me, action), open * 0.5), "guard")


func test_rejects_illegal_targets() -> void:
	var battle := _duel()
	equal(battle.perform(battle.fighters[0], "arm_l", battle.fighters[0]).size(), 0)
	equal(battle.perform(battle.fighters[0], "arm_l", null).size(), 0)
	equal(battle.perform(battle.fighters[0], "made_up", battle.fighters[1]).size(), 0)


func test_every_skill_resolves() -> void:
	for id in catalog.kokoros:
		var loadout := session().loadout().duplicate(true)
		loadout.kokoro = {"id": id, "level": 15}
		for i in 3:
			var battle := Battle.new(catalog, [loadout], [session("kamado", "dew").loadout()], 3)
			battle.fighters[0].winding = 6
			var events := battle.perform(battle.fighters[0], "skill_%d" % i, battle.fighters[1])
			check(events.size() > 0, "%s skill %d" % [id, i])


func test_same_seed_same_battle() -> void:
	var logs := []
	for i in 2:
		var battle := _duel(99)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var log := ""
		for turn in 20:
			if battle.is_over():
				break
			var actor := battle.next_actor()
			var pick := BattleAI.choose(battle, actor, rng)
			log += str(battle.perform(actor, pick.action, pick.target, pick.slot).size())
		logs.append(log)
	equal(logs[0], logs[1])


func test_arms_cover_the_torso_and_breaking_pays() -> void:
	var battle := _duel()
	var me := battle.fighters[0]
	var foe := battle.fighters[1]
	var action := battle.actions(me)[0]
	action.accuracy = 70.0
	var covered := battle.hit_chance(me, foe, action, "torso")
	check(battle.hit_chance(me, foe, action, "arm_r") > covered, "an arm is easier to hit than a covered torso")
	foe.parts.arm_r.hp = 0
	check(battle.hit_chance(me, foe, action, "torso") > covered, "without an arm the torso is exposed")
	foe.parts.legs.hp = 1
	var before := foe.next_time
	for i in 20:
		if not foe.works("legs"):
			break
		me.winding = 5
		battle.perform(me, "arm_l", foe, "legs")
	check(foe.next_time > before, "breaking a part delays the rival")
	check(battle.break_effect(foe, "legs") == "Already broken", "part already broken")


func test_disarmed_robot_can_still_ram() -> void:
	var battle := _duel()
	var me := battle.fighters[0]
	for slot in ["arm_r", "arm_l", "head"]:
		me.parts[slot].hp = 0
	me.winding = 0
	check(not battle.perform(me, "ram", battle.fighters[1]).is_empty(), "rams when unarmed")


func test_draining_arm_only_steals_when_the_blow_lands() -> void:
	var seen := {}
	for seed_value in 60:
		var game := session()
		game.equip(game.state.add_part("kitsune_arm_l").uid)
		var battle := game.create_battle("street_01", seed_value)
		var me := battle.fighters[0]
		var foe := battle.fighters[1]
		me.parts.head.hp = 0
		me.winding = 4
		foe.winding = 4
		var missed := battle.perform(me, "arm_l", foe, "legs").any(func(e): return e.type == "miss")
		seen[missed] = true
		equal(foe.winding, 4 if missed else 2, "seed %d" % seed_value)
	equal(seen.size(), 2, "needs a hit and a miss to prove it")


func test_a_mark_waits_for_the_blow_that_lands() -> void:
	var seen := {}
	for seed_value in 60:
		var battle := _duel(seed_value)
		var me := battle.fighters[0]
		var foe := battle.fighters[1]
		me.parts.head.hp = 0
		me.winding = 6
		foe.mark = 0.4
		var missed := battle.perform(me, "arm_r", foe, "head").any(func(e): return e.type == "miss")
		seen[missed] = true
		equal(foe.mark, 0.4 if missed else 0.0, "seed %d" % seed_value)
	equal(seen.size(), 2, "needs a hit and a miss to prove it")


func test_working_arms_take_part_of_a_kokoro_strike() -> void:
	var loadout := session().loadout().duplicate(true)
	loadout.kokoro = {"id": "ember", "level": 5}
	var battle := Battle.new(catalog, [loadout], [session("kamado", "dew").loadout()], 3)
	var me := battle.fighters[0]
	var foe := battle.fighters[1]
	var strike: Dictionary = battle.actions(me).filter(func(a): return a.kind == "strike")[0]
	var blow: Dictionary = battle.actions(me).filter(func(a): return a.kind == "attack")[0]
	var open := battle.expected_hit(me, foe, strike, "arm_r")
	check(is_equal_approx(battle.expected_hit(me, foe, strike, "torso"), open * 0.5), "two arms take half")
	check(is_equal_approx(battle.expected_hit(me, foe, blow, "torso"), battle.expected_hit(me, foe, blow, "arm_r")), "a part's blow is only harder to land")
	foe.parts.arm_r.hp = 0
	check(is_equal_approx(battle.expected_hit(me, foe, strike, "torso"), open * 0.75), "one arm takes a quarter")
	foe.parts.arm_l.hp = 0
	check(is_equal_approx(battle.expected_hit(me, foe, strike, "torso"), open), "no arms, no cover")


func test_feats_are_judged_from_the_duel() -> void:
	var battle := _duel()
	var me := battle.fighters[0]
	var foe := battle.fighters[1]
	check(not battle.meets({"kind": "intact"}), "a duel that is not won meets nothing")
	for slot in ["arm_r", "torso"]:
		foe.parts[slot].hp = 1
		for i in 40:
			if not foe.works(slot):
				break
			me.winding = 6
			battle.perform(me, "arm_r", foe, slot)
	equal(battle.winner(), 0)
	check(battle.meets({"kind": "breaks", "value": 1}), "one part was broken")
	check(not battle.meets({"kind": "breaks", "value": 2}), "only one part was broken")
	check(not battle.meets({"kind": "gentle"}), "an arm was broken")
	check(battle.meets({"kind": "intact"}), "nothing of mine broke")
	check(battle.meets({"kind": "team"}), "nobody fell")
	check(battle.meets({"kind": "turns", "value": battle.turns[me.id]}), "took exactly that many turns")
	check(not battle.meets({"kind": "turns", "value": battle.turns[me.id] - 1}), "one turn too many")
	check(not battle.meets({}), "no feat, nothing to meet")


func test_ai_winds_up_instead_of_guarding_forever() -> void:
	var battle := _duel()
	var rng := RandomNumberGenerator.new()
	for fighter in battle.fighters:
		fighter.winding = 0
		for slot in Catalog.SLOTS:
			fighter.parts[slot].hp = maxi(1, fighter.parts[slot].max_hp / 3)
	var actor := battle.next_actor()
	actor.winding = 1
	equal(BattleAI.choose(battle, actor, rng, 1.0).action, "wind")


func _team_duel(seed_value := 7) -> Battle:
	return session().create_battle("cats", seed_value)


## One round where everybody winds up, but for the orders given here: fighter id -> {action, target, slot}.
func _round(battle: Battle, orders := {}) -> void:
	for turn in battle.begin_round():
		battle.give(turn, orders.get(turn.actor.id, {"action": "wind", "target": null, "slot": "torso"}))
	battle.close_orders()


func test_only_team_duels_run_in_rounds() -> void:
	check(not _duel().by_rounds, "one on one keeps the timeline")
	var battle := _team_duel()
	check(battle.by_rounds, "three a side fight in rounds")
	var turns := battle.begin_round()
	var ids := turns.filter(func(t: Dictionary) -> bool: return not t.extra).map(func(t: Dictionary) -> int: return t.actor.id)
	ids.sort()
	equal(ids, [0, 1, 2, 3, 4, 5], "everybody has a turn")
	for i in range(1, 6):
		check(turns[i - 1].actor.speed() >= turns[i].actor.speed() - 0.5, "the fastest go first")


func test_an_order_moves_to_another_part_and_then_to_another_robot() -> void:
	var battle := _team_duel()
	var me := battle.fighters[0]
	var foe := battle.fighters[3]
	_round(battle, {0: {"action": "arm_r", "target": foe, "slot": "arm_r"}})
	var mine: Dictionary = battle.pending().filter(func(t: Dictionary) -> bool: return t.actor == me)[0]
	equal(battle.adapt(mine).changes.size(), 0, "nothing changed, nothing to adapt")
	foe.parts.arm_r.hp = 0
	equal([battle.adapt(mine).target, battle.adapt(mine).slot, battle.adapt(mine).changes], [foe, "arm_l", ["part"]], "the other arm")
	foe.parts.arm_l.hp = 0
	equal([battle.adapt(mine).target, battle.adapt(mine).slot], [foe, "torso"], "then the torso")
	foe.parts.torso.hp = 0
	battle.fighters[5].parts.torso.hp = 5
	var turned := battle.adapt(mine)
	equal([turned.target, turned.slot, turned.changes], [battle.fighters[5], "arm_r", ["target"]], "another robot, the one nearest to falling")
	var events := battle.carry_out(mine)
	equal([events[0].target, events[0].changes], [5, ["target"]], "the scene is told")


func test_an_order_that_can_no_longer_be_paid_still_does_something() -> void:
	var battle := _team_duel()
	var me := battle.fighters[0]
	_round(battle, {0: {"action": "arm_r", "target": battle.fighters[3], "slot": "torso"}})
	var mine: Dictionary = battle.pending().filter(func(t: Dictionary) -> bool: return t.actor == me)[0]
	me.parts.arm_r.hp = 0
	equal([battle.adapt(mine).action, battle.adapt(mine).changes], ["arm_l", ["action"]], "a broken arm hands over to the other one")
	me.winding = 0
	equal(battle.adapt(mine).action, "wind", "with an empty spring it winds up")
	me.parts.arm_l.hp = 0
	equal(battle.adapt(mine).action, "ram", "with no weapon left it rams")


func test_guards_go_up_before_the_blows_and_last_the_round() -> void:
	var battle := Battle.new(catalog, [session("kamado", "dew").loadout(), session().loadout()], [session("tsubame", "gale").loadout()], 1)
	var tank := battle.fighters[0]
	_round(battle, {0: {"action": "head", "target": null, "slot": "torso"}})
	equal(battle.pending()[0].actor, tank, "the slowest still guards first")
	battle.carry_out(battle.next_order())
	check(tank.guard > 0.0, "guard is up")
	battle.begin_round()
	equal(tank.guard, 0.0, "and comes down with the next round")


func test_losing_a_part_sends_the_turn_to_the_end_of_the_round() -> void:
	var battle := _team_duel()
	var foe := battle.fighters[5]
	_round(battle)
	while battle.pending()[-1].actor == foe:
		_round(battle)
	foe.parts.legs.hp = 1
	var me := battle.fighters[0]
	for i in 20:
		if not foe.works("legs"):
			break
		me.winding = 6
		battle.perform(me, "arm_r", foe, "legs")
	equal(battle.pending()[-1].actor, foe)


func test_speed_and_haste_earn_a_second_turn() -> void:
	var battle := _team_duel()
	var me := battle.fighters[0]
	battle._tempo.clear()
	battle._tempo[me.id] = 1.0
	var turns := battle.begin_round().filter(func(t: Dictionary) -> bool: return t.actor == me)
	equal(turns.map(func(t: Dictionary) -> bool: return t.extra), [false, true], "one more, at the end")
	me.winding = 4
	battle.give(turns[0], {"action": "arm_l", "target": battle.fighters[3], "slot": "torso"})
	equal(battle.spare(me), 1, "the second order counts on what the first leaves")
	check(battle.actions(me, battle.spare(me)).all(func(a: Dictionary) -> bool: return not a.usable or a.cost <= 1), "and offers no more than that")
