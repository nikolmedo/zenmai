extends TestCase


func test_every_family_has_every_slot() -> void:
	for family in ["tsubame", "kamado", "hanabi", "shirasagi", "komainu", "kitsune", "namazu", "silent", "zenith"]:
		for slot in Catalog.SLOTS:
			var part: Dictionary = catalog.parts.get("%s_%s" % [family, slot], {})
			check(not part.is_empty(), "%s_%s" % [family, slot])
			if slot in ["head", "arm_r", "arm_l"]:
				check(part.has("action"), "%s has no action" % part.id)


func test_references_exist() -> void:
	for id in catalog.rivals:
		var rival: Dictionary = catalog.rivals[id]
		equal(rival.bots.size(), 3 if rival.team else 1, id)
		for bot in rival.bots:
			check(catalog.kokoros.has(bot.kokoro), bot.kokoro)
			for slot in Catalog.SLOTS:
				check(catalog.parts.has("%s_%s" % [bot.families[slot], slot]), "%s %s" % [id, slot])
		_check_reward(rival.reward, id)
	for id in catalog.quests:
		_check_reward(catalog.quests[id].reward, id)
		for other in catalog.quests[id].requires:
			check(catalog.quests.has(other), other)
		for step in catalog.quests[id].steps:
			check(step.kind != "battle" or catalog.rivals.has(step.rival), id)


func test_cup_rounds_are_one_on_one() -> void:
	for id in catalog.rivals:
		check(not id.begins_with("cup_") or not catalog.rivals[id].team, id)


## The set and the heart earned after the credits: better than anything else, piece by piece, and never for sale.
func test_the_legendary_set_stands_above_the_rest() -> void:
	for part: Dictionary in catalog.parts.values():
		if part.family == "zenith":
			continue
		var best: Dictionary = catalog.parts["zenith_" + part.slot]
		for key in ["armor", "speed", "evasion"]:
			check(best.get(key, 0) > part.get(key, 0) or not part.has(key), "%s matches the legend in %s" % [part.id, key])
		if part.has("action") and part.action.kind in ["attack", best.action.kind]:
			check(_worth(best.action) > _worth(part.action), "%s hits like the legend" % part.id)
	for kokoro: Dictionary in catalog.kokoros.values():
		for key: String in kokoro.mods:
			if key in ["power", "armor", "speed"] and kokoro.id != "dawn":
				check(catalog.kokoros.dawn.mods[key] > kokoro.mods[key], "%s matches Dawn in %s" % [kokoro.id, key])
	for level in [1, 8, Progression.CAPS.trainer]:
		check(catalog.parts_for_sale(level).all(func(p: Dictionary) -> bool: return p.family != "zenith"), "the legend is for sale")
		check(catalog.kokoros_for_sale(level).all(func(k: Dictionary) -> bool: return k.id != "dawn"), "Dawn is for sale")


func _worth(action: Dictionary) -> float:
	return float(action.power * action.hits) * (action.accuracy / 100.0 if action.kind == "attack" else 1.0)


## One story opens the next, each leaves one piece, and together they leave the whole set.
func test_the_legendary_set_comes_one_piece_at_a_time() -> void:
	var before := "final"
	var pieces := {}
	for id in ["someone_else", "longest_day", "hour_hand", "first_light", "keyhole", "noon"]:
		equal(catalog.quests[id].requires, [before], id)
		before = id
		var parts: Array = catalog.quests[id].reward.get("parts", [])
		equal(parts.size(), 0 if id == "someone_else" else 1, id)
		for part: String in parts:
			pieces[part] = true
	equal(catalog.quests.someone_else.reward.kokoros, ["dawn"])
	for slot in Catalog.SLOTS:
		check(pieces.has("zenith_" + slot), "nobody gives the legendary %s" % slot)


func _check_reward(reward: Dictionary, owner: String) -> void:
	for id in reward.get("parts", []):
		check(catalog.parts.has(id), "%s part %s" % [owner, id])
	for id in reward.get("kokoros", []):
		check(catalog.kokoros.has(id), "%s kokoro %s" % [owner, id])
	for id in reward.get("gadgets", []):
		check(catalog.gadgets.has(id), "%s gadget %s" % [owner, id])
	for id in reward.get("clothes", []):
		check(catalog.clothes.has(id), "%s clothes %s" % [owner, id])


func test_every_rival_has_a_face_and_something_to_say() -> void:
	for id in catalog.rivals:
		var rival: Dictionary = catalog.rivals[id]
		check(rival.get("look", {}).has("hair"), "%s has no look" % id)
		for key in ["intro", "defeat", "victory"]:
			check(rival.get(key, "") != "", "%s has no %s line" % [id, key])
		check(rival.has("rematch") == rival.street, "%s: a rematch line is for street duels" % id)
		check(not rival.street or int(rival.get("pace", 0)) >= 4, "%s: no pace for its quick-win feat" % id)


func test_quest_steps_can_be_played() -> void:
	var points: Array = JournalScreen.PLACES.keys()
	for id in catalog.quests:
		var quest: Dictionary = catalog.quests[id]
		check(not quest.steps.is_empty(), id)
		for step: Dictionary in quest.steps:
			check(step.kind in ["talk", "battle", "find", "beat", "deliver"], "%s: unknown step %s" % [id, step.kind])
			check(step.get("point", "") in points, "%s: nowhere called %s" % [id, step.get("point", "")])
			check(step.get("objective", "") != "", "%s: a step without objective" % id)
			match step.kind:
				"deliver":
					check(step.get("from", "") in points and step.from != step.point, "%s: parcel from %s" % [id, step.get("from", "")])
					check(step.get("seconds", 0) > 0 and step.has("pickup") and not step.get("hurry", []).is_empty(), "%s: parcel details" % id)
				"find":
					check(int(step.gears) <= GearHunt.SPOTS.size() and not step.get("waiting", []).is_empty(), "%s: gears" % id)
				"beat":
					check(step.rivals.all(func(rival: String) -> bool: return catalog.rivals.has(rival) and catalog.rivals[rival].street), "%s: duels owed are street duels" % id)
					check(int(step.get("count", 1)) <= step.rivals.size() and not step.get("waiting", []).is_empty(), "%s: duels owed" % id)
			if step.has("challenge"):
				check(step.kind == "battle" and step.challenge.kind in ["breaks", "intact", "turns", "team", "gentle"], "%s: feat %s" % [id, step.challenge])
				check(step.challenge.kind != "team" or catalog.rivals[step.rival].team, "%s: a team feat needs a team duel" % id)
				check(step.challenge.kind not in ["breaks", "turns"] or int(step.challenge.get("value", 0)) > 0, "%s: feat without a number" % id)
			for scene in ["lines", "waiting", "hurry"]:
				for line: Array in step.get(scene, []):
					check(line.size() == 2 or (line.size() == 3 and catalog.quests.has(line[2])), "%s: line %s" % [id, line])
			if step.has("choice"):
				check(step.choice.options.size() >= 2 and step.choice.options.all(func(option: Dictionary) -> bool: return not option.lines.is_empty()), "%s: choice" % id)
