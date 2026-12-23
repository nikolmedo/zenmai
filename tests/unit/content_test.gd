extends TestCase


func test_every_family_has_every_slot() -> void:
	for family in ["tsubame", "kamado", "hanabi", "shirasagi", "komainu", "kitsune", "namazu", "silent"]:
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


func _check_reward(reward: Dictionary, owner: String) -> void:
	for id in reward.get("parts", []):
		check(catalog.parts.has(id), "%s part %s" % [owner, id])
	for id in reward.get("kokoros", []):
		check(catalog.kokoros.has(id), "%s kokoro %s" % [owner, id])
	for id in reward.get("clothes", []):
		check(catalog.clothes.has(id), "%s clothes %s" % [owner, id])
