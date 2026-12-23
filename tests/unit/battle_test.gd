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
