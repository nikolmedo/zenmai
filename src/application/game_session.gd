class_name GameSession
extends RefCounted
## Use cases of the game. The presentation talks to this class and never edits GameState directly.

const GEAR_RYO := 30
const GEAR_PRIZES := {10: "shirasagi_head", 20: "kitsune_arm_r", 30: "namazu_torso"}

var catalog: Catalog
var state: GameState
var quests: QuestLog


func _init(content: Catalog, loaded: GameState = null) -> void:
	catalog = content
	state = loaded if loaded else GameState.new()
	quests = QuestLog.new(catalog, state)


static func start_new(content: Catalog, name: String, look: Dictionary, kokoro_id: String, starter: String) -> GameSession:
	assert(kokoro_id in Catalog.STARTER_KOKOROS and starter in Catalog.STARTERS)
	var session := GameSession.new(content)
	var state := session.state
	state.trainer.name = clean_name(name)
	state.look = look.duplicate()
	for slot in Catalog.SLOTS:
		state.equipped[slot] = state.add_part("%s_%s" % [starter, slot]).uid
	state.kokoro_uid = state.add_kokoro(kokoro_id).uid
	for id in content.clothes:
		if content.clothes[id].price == 0:
			state.clothes.append(id)
	session.quests.refresh()
	return session


static func clean_name(name: String) -> String:
	var clean := name.strip_edges().left(14)
	return clean if clean != "" else "Haru"


# --- Karakuri ---

func loadout() -> Dictionary:
	var items := {}
	for slot in Catalog.SLOTS:
		items[slot] = state.equipped_part(slot)
	return {"label": state.trainer.name, "parts": items, "kokoro": state.kokoro()}


func equip(uid: int) -> bool:
	var item := state.part(uid)
	if item.is_empty():
		return false
	state.equipped[catalog.parts[item.id].slot] = uid
	return true


func equip_kokoro(uid: int) -> bool:
	if not state.kokoros.any(func(k): return k.uid == uid):
		return false
	state.kokoro_uid = uid
	return true


func part_max_hp(item: Dictionary) -> int:
	return Fighter.max_hp(catalog, item, state.kokoro())


func can_fight() -> bool:
	var torso := state.equipped_part("torso")
	return int(torso.damage) < part_max_hp(torso)


# --- Shops ---

func discount() -> float:
	return minf(0.005 * (state.trainer.level - 1), 0.15)


func price_of(base: int) -> int:
	return roundi(base * (1.0 - discount()))


func buy_part(id: String) -> bool:
	if not catalog.parts_for_sale(state.trainer.level).any(func(p): return p.id == id):
		return false
	if not _pay(price_of(catalog.parts[id].price)):
		return false
	state.add_part(id)
	return true


func buy_kokoro(id: String) -> bool:
	if not catalog.kokoros_for_sale(state.trainer.level).any(func(k): return k.id == id):
		return false
	if state.kokoros.any(func(k): return k.id == id) or not _pay(price_of(catalog.kokoros[id].price)):
		return false
	state.add_kokoro(id)
	return true


func sell_value(item: Dictionary) -> int:
	return roundi(catalog.parts[item.id].price * 0.4 * Progression.part_factor(item.level))


func sell_part(uid: int) -> bool:
	var item := state.part(uid)
	if item.is_empty() or uid in state.equipped.values():
		return false
	state.ryo += sell_value(item)
	state.parts.erase(item)
	return true


func buy_clothes(id: String) -> bool:
	var item: Dictionary = catalog.clothes[id]
	if id in state.clothes or state.trainer.level < item.level or not _pay(price_of(item.price)):
		return false
	state.clothes.append(id)
	return true


func wear(id: String) -> bool:
	if id not in state.clothes:
		return false
	var item: Dictionary = catalog.clothes[id]
	state.look[item.slot] = item.value
	return true


func _pay(amount: int) -> bool:
	if state.ryo < amount:
		return false
	state.ryo -= amount
	return true


# --- Repairs ---

func repair_cost(item: Dictionary) -> int:
	if item.damage <= 0:
		return 0
	var ratio := float(item.damage) / part_max_hp(item)
	return maxi(5, price_of(roundi(catalog.parts[item.id].price * 0.12 * ratio)))


func repair_all_cost() -> int:
	return Catalog.SLOTS.reduce(func(total, slot): return total + repair_cost(state.equipped_part(slot)), 0)


func repair(uid: int) -> bool:
	var item := state.part(uid)
	if item.is_empty() or item.damage <= 0 or not _pay(repair_cost(item)):
		return false
	item.damage = 0
	return true


func repair_all() -> bool:
	if repair_all_cost() == 0 or not _pay(repair_all_cost()):
		return false
	for slot in Catalog.SLOTS:
		state.equipped_part(slot).damage = 0
	return true


## Grandma patches every part up to half for free, so the player can never get stuck.
func grandma_repair() -> bool:
	var helped := false
	for item in state.parts:
		var allowed := part_max_hp(item) / 2
		if item.damage > allowed:
			item.damage = allowed
			helped = true
	return helped


# --- Battles ---

func create_battle(rival_id: String, seed_value: int) -> Battle:
	var rival: Dictionary = catalog.rivals[rival_id]
	var mine := [loadout()]
	if rival.team:
		for ally_id in catalog.allies:
			var ally: Dictionary = catalog.allies[ally_id]
			mine.append(bot_loadout(ally.bot, ally.name, ally_level(rival)))
	var theirs := []
	for i in rival.bots.size():
		var bot: Dictionary = rival.bots[i]
		var label: String = rival.name if rival.bots.size() == 1 else "%s %d" % [bot_family_name(bot), i + 1]
		var foe := bot_loadout(bot, label, rival_level(rival_id, bot))
		foe.vigor = float(rival.get("vigor", 1.0))
		theirs.append(foe)
	return Battle.new(catalog, mine, theirs, seed_value)


func bot_family_name(bot: Dictionary) -> String:
	return catalog.parts["%s_torso" % bot.families.torso].family_name


## Street rivals train too: they gain a level each time you beat them.
func rival_level(rival_id: String, bot: Dictionary) -> int:
	return int(bot.level) + (mini(state.wins.get(rival_id, 0), 8) if catalog.rivals[rival_id].street else 0)


## Friends keep pace with the enemy so team fights stay fair.
func ally_level(rival: Dictionary) -> int:
	return rival.bots.reduce(func(best, bot): return maxi(best, bot.level), 1)


static func bot_loadout(bot: Dictionary, label: String, level: int) -> Dictionary:
	var items := {}
	for slot in Catalog.SLOTS:
		items[slot] = {"id": "%s_%s" % [bot.families[slot], slot],
			"level": clampi(1 + level / 2, 1, Progression.CAPS.part), "damage": 0}
	return {"label": label, "parts": items, "kokoro": {"id": bot.kokoro, "level": clampi(level, 1, 15)}}


## Applies damage, experience and rewards. Returns a report for the results screen.
func finish_battle(rival_id: String, battle: Battle) -> Dictionary:
	var won := battle.winner() == 0
	var me := battle.fighters[0]
	for slot in Catalog.SLOTS:
		state.equipped_part(slot).damage = me.parts[slot].max_hp - me.parts[slot].hp
	var reward: Dictionary = catalog.rivals[rival_id].reward
	var share := 1.0 if won else 0.25
	if won and catalog.rivals[rival_id].street:
		share += 0.08 * mini(state.wins.get(rival_id, 0), 8)
	var xp := roundi(reward.xp * share)
	var report := {"won": won, "xp": xp, "ryo": 0, "parts": [], "kokoros": [], "levels": {}}
	report.levels.trainer = Progression.gain(state.trainer, "trainer", xp)
	report.levels.kokoro = Progression.gain(state.kokoro(), "kokoro", xp)
	for slot in Catalog.SLOTS:
		# More armor per level must not turn into free or extra damage.
		report.levels[slot] = Progression.gain(state.equipped_part(slot), "part", roundi(xp * 0.6))
	if won:
		state.wins[rival_id] = state.wins.get(rival_id, 0) + 1
		report.ryo = roundi(reward.ryo * share)
		var spoil := _spoil(rival_id, battle)
		if spoil != "":
			report.spoil = spoil
		_grant({"ryo": report.ryo, "parts": reward.get("parts", []) + ([spoil] if spoil != "" else []), "kokoros": reward.get("kokoros", [])}, report)
	return report


## Street custom: the winner keeps one part they broke, if it is new for them. The torso is never taken.
func _spoil(rival_id: String, battle: Battle) -> String:
	if not catalog.rivals[rival_id].street:
		return ""
	var foe: Fighter = battle.fighters.filter(func(f): return f.team == 1)[0]
	for slot in ["arm_r", "arm_l", "head", "legs"]:
		var id: String = "%s_%s" % [foe.families[slot], slot]
		if not foe.works(slot) and not state.parts.any(func(p): return p.id == id):
			return id
	return ""


## Picks up a loose gear. Every tenth one also pays with a part. Returns {ryo, part}.
func collect_gear(number: int) -> Dictionary:
	if number in state.gears:
		return {}
	state.gears.append(number)
	var part: String = GEAR_PRIZES.get(state.gears.size(), "")
	state.ryo += GEAR_RYO
	if part != "":
		state.add_part(part)
	return {"ryo": GEAR_RYO, "part": part}


## Completes a quest step and pays its reward. Returns {finished, reward}.
func advance_quest(id: String) -> Dictionary:
	var result := quests.advance(id)
	if result.finished:
		_grant(result.reward, {"parts": [], "kokoros": []})
	return result


func _grant(reward: Dictionary, report: Dictionary) -> void:
	state.ryo += int(reward.get("ryo", 0))
	Progression.gain(state.trainer, "trainer", int(reward.get("xp", 0)))
	for id in reward.get("parts", []):
		state.add_part(id)
		report.parts.append(id)
	for id in reward.get("kokoros", []):
		if not state.kokoros.any(func(k): return k.id == id):
			state.add_kokoro(id)
			report.kokoros.append(id)
	for id in reward.get("clothes", []):
		if id not in state.clothes:
			state.clothes.append(id)


## Chooses the quest shown in the HUD. Only active quests can be followed.
func track_quest(id: String) -> bool:
	if not quests.is_active(id):
		return false
	state.tracked = id
	state.goal = ""
	return true


## Picks a place of the city as the destination. An empty point goes back to the followed quest.
func head_for(point: String) -> void:
	state.goal = point
