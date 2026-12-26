extends TestCase

var HIDDEN := {"gears": GearHunt.SPOTS.size(), "posters": PosterHunt.SPOTS.size(), "scraps": ScrapHunt.SPOTS.size(), "clocks": StreetClocks.SPOTS.size()}


func test_everything_hidden_in_the_town_has_its_row() -> void:
	equal(PosterHunt.NOTES.size(), PosterHunt.SPOTS.size())
	equal(PosterHunt.PRINTS.size(), PosterHunt.SPOTS.size())
	equal(GameSession.SCRAP.size(), ScrapHunt.SPOTS.size())
	for id in GameSession.SCRAP + GameSession.GEAR_PRIZES.values() + GameSession.POSTER_PRIZES.values():
		check(catalog.parts.has(id), "nothing called %s" % id)
	for prizes: Array in [[GameSession.GEAR_PRIZES, "gears"], [GameSession.POSTER_PRIZES, "posters"]]:
		check(prizes[0].keys().max() <= HIDDEN[prizes[1]], "a prize out of reach for the %s" % prizes[1])


func test_street_rivals_have_a_place() -> void:
	for id: String in catalog.street_rivals():
		var number := int(id.trim_prefix("street_"))
		check(number <= 12 or CityLayout.POSTS.has(QuestLog.spot_of(id)), "%s stands nowhere" % id)


func test_every_family_has_every_slot() -> void:
	for family in ["tsubame", "kamado", "hanabi", "shirasagi", "komainu", "kitsune", "namazu", "silent", "zenith", "nora"]:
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


## What nobody sells but the alleys give: worse than any first robot when found, as good as one halfway up, and at the
## top a match for the best of the shops, a little over it in something. Never a legend.
func test_a_stray_starts_last_and_catches_up() -> void:
	var over := 0
	for slot in Catalog.SLOTS:
		var stray: Dictionary = catalog.parts["nora_" + slot]
		check(stray.found and stray.growth > Progression.GROWTH and stray.tier == 1, stray.id)
		var first := _tier(1, slot)
		var third := _tier(3, slot)
		for key in ["armor", "blow"]:
			if key == "blow" and slot not in ["arm_r", "arm_l"]:
				continue
			var now := func(part: Dictionary, level: int) -> float: return _value(part, key) * Catalog.factor(part, level)
			var least: float = first.map(now.bind(1)).min()
			check(now.call(stray, 1) <= least * 0.8 and now.call(stray, 1) >= least * 0.65, "%s starts at %.2f of the weakest %s" % [stray.id, now.call(stray, 1) / least, key])
			var halfway: Array = first.map(now.bind(5))
			check(now.call(stray, 5) >= halfway.min() * 0.95 and now.call(stray, 5) <= halfway.max() * 1.1, "%s at 5: %s %.0f" % [stray.id, key, now.call(stray, 5)])
			var best: Array = third.map(now.bind(10))
			check(now.call(stray, 10) >= best.min() * 0.9 and now.call(stray, 10) <= best.max() * 1.15, "%s at 10: %s %.0f" % [stray.id, key, now.call(stray, 10)])
			over += 1 if now.call(stray, 10) > best.min() else 0
			for level in [1, 5, 10]:
				check(now.call(stray, level) < now.call(catalog.parts["zenith_" + slot], level), "%s matches the legend in %s at %d" % [stray.id, key, level])
		for key in ["speed", "evasion"]:
			check(not stray.has(key) or stray[key] <= first.map(func(p: Dictionary) -> float: return p[key]).max() * 0.8, "%s is quick from the start" % stray.id)
	check(over > 0, "nothing in it surprises at the top")


func _tier(tier: int, slot: String) -> Array:
	return catalog.parts.values().filter(func(p: Dictionary) -> bool: return p.tier == tier and p.slot == slot and not p.get("found", false))


## Armor, or what a blow does per turn of the spring.
func _value(part: Dictionary, key: String) -> float:
	return float(part.armor) if key == "armor" else _worth(part.action) * (part.action.accuracy / 100.0 if part.action.kind == "drain" else 1.0) / part.action.cost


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
					var kinds := Array(QuestLog.FINDS).filter(func(kind: String) -> bool: return step.has(kind))
					equal(kinds.size(), 1, "%s: one kind of thing to find" % id)
					check(int(step[kinds[0]]) <= HIDDEN[kinds[0]] and not step.get("waiting", []).is_empty(), "%s: too many %s" % [id, kinds[0]])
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


## Two shops of a trade are two reasons to walk: nothing is sold twice, and nothing on sale is left without a shop.
func test_every_shop_has_goods_of_its_own() -> void:
	var tables := {"kokoros": catalog.kokoros, "gadgets": catalog.gadgets, "clothes": catalog.clothes}
	var count := {}
	for shop: String in catalog.shops:
		check(Cast.SHOPS.has(shop), "%s is not a shop" % shop)
		var row: Dictionary = catalog.shops[shop]
		var goods := catalog.parts_in_shops().filter(func(p: Dictionary) -> bool: return p.family in row.get("families", []))
		for family: String in row.get("families", []):
			check(goods.any(func(p: Dictionary) -> bool: return p.family == family), "%s cannot sell %s" % [shop, family])
		for group: String in tables:
			for id: String in row.get(group, []):
				check(tables[group].has(id), "%s sells %s, which does not exist" % [shop, id])
				goods.append(tables[group].get(id, {"id": id, "price": 0, "level": 99}))
		for item: Dictionary in goods:
			check(item.price > 0 and not item.get("found", false), "%s sells %s, which has no price" % [shop, item.id])
			count[item.id] = count.get(item.id, 0) + 1
			equal(catalog.seller(item.id), shop)
		check(goods.any(func(item: Dictionary) -> bool: return Catalog.sale_level(item) == 1), "nothing to buy at %s on the first day" % shop)
	var priced := catalog.clothes.values().filter(func(c: Dictionary) -> bool: return c.price > 0)
	for item: Dictionary in catalog.parts_in_shops() + catalog.kokoros_in_shops() + catalog.gadgets_in_shops() + priced:
		equal(count.get(item.id, 0), 1, "%s should be in exactly one shop" % item.id)
	for id: String in Cast.SHOPS:
		equal(catalog.shops.has(id), Cast.trade(id) in ["bazaar", "boutique"], "stock of %s" % id)
