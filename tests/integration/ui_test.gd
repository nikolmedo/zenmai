extends TestCase
## Screens are built with prepare(): nodes added during _initialize never enter the tree.
## Focus and animation are therefore checked visually with tools/preview_ui.gd.

const SAVES := "user://test_saves_ui"


func _start(ryo := 3000) -> GameSession:
	TranslationServer.set_locale("en")
	Game.catalog = catalog
	Game.saves = SaveRepository.new(SAVES)
	Game.session = session("tsubame", "ember")
	Game.session.state.ryo = ryo
	return Game.session


func _keys(screen: UiBrowse) -> Array:
	return screen._cards.map(func(card: UiCard) -> Variant: return card.key)


func test_every_screen_instantiates_in_both_languages() -> void:
	_start()
	I18n.setup()
	for language in I18n.LANGUAGES:
		TranslationServer.set_locale(language)
		for screen in [TitleScreen.new(), CreationScreen.new(), WorkshopScreen.new(), ShopScreen.new(), ClinicScreen.new(),
				PauseScreen.new(), JournalScreen.new(), ResultsScreen.new(), PrizeScreen.new()]:
			screen.prepare()
			check(screen.body != null and screen.has_signal("closed"), "cannot be built: %s" % screen.get_script().get_global_name())
			screen.free()
		var hud := Hud.new()
		hud.prepare()
		hud.set_objective("What Beats at Pier 7", "", 10.0)
		hud.free()
		var talk := DialogueBox.new()
		talk.prepare()
		talk.play([["Rin", "Hi, {name}"]])
		talk.free()
	TranslationServer.set_locale("en")


func test_language_change_keeps_place() -> void:
	I18n.setup()
	_start()
	var bench := WorkshopScreen.new()
	bench.prepare()
	bench.tabs.select(3)
	equal(bench._title.text, "Workbench")
	TranslationServer.set_locale("es")
	bench.relocalize()
	equal(bench._title.text, "Mesa de trabajo")
	equal(bench.tabs.current, 3)
	bench.free()
	var pause := PauseScreen.new()
	pause.prepare()
	pause.show_section("options")
	TranslationServer.set_locale("en")
	pause.relocalize()
	equal(pause.section, "options")
	equal(pause._title.text, "Pause")
	pause.free()


func test_spanish_keeps_placeholders() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/i18n/es_ui.json"))
	var marks := RegEx.create_from_string("%[sd%]")
	for key in words:
		equal(marks.search_all(words[key]).map(func(m: RegExMatch) -> String: return m.get_string()),
			marks.search_all(key).map(func(m: RegExMatch) -> String: return m.get_string()), key)


func test_hud_contract() -> void:
	_start()
	var hud := Hud.new()
	hud.setup([{"kind": "road", "rect": Rect2(0, 0, 10, 4)}] as Array[Dictionary])
	hud.update_player(Vector3.ONE, 0.5)
	hud.set_markers([{"position": Vector3.ZERO, "kind": "main"}] as Array[Dictionary])
	hud.set_objective("Title", "Text", 12.4)
	hud.set_prompt("Talk")
	hud.toast("Notice")
	equal(hud._objective_distance.text, "12 m")
	check(hud._prompt.visible, "no hint")
	hud.free()


func test_bazaar_buys_and_sells() -> void:
	var game := _start()
	var shop := ShopScreen.new()
	shop.place = "tinker"
	shop.open("bazaar")
	shop.tabs.select(2)
	check("kamado_arm_r" in _keys(shop), "the part is not listed")
	var price := game.price_of(catalog.parts["kamado_arm_r"].price)
	check(shop.buy("kamado_arm_r"), "does not buy")
	equal(game.state.ryo, 3000 - price)
	equal(game.state.parts.size(), 6)
	var bought: int = game.state.parts[-1].uid
	shop.tabs.select(7)
	equal(_keys(shop), [bought], "only spares can be sold")
	check(shop.sell(bought), "does not sell")
	check(shop._cards.is_empty() and game.state.parts.size() == 5, "still on sale")
	game.state.ryo = 0
	check(not shop.buy("kamado_arm_r") and shop._status.text != "", "buys without money or gives no warning")
	shop.free()


func test_boutique_buys_and_wears() -> void:
	var game := _start()
	var shop := ShopScreen.new()
	shop.prepare()
	shop.place = "tailor"
	shop.open("boutique")
	shop.tabs.select(1)
	check(not shop.buy("hat_straw_hat"), "ignores the level")
	check(shop.buy("hat_cap") and "hat_cap" in game.state.clothes, "does not buy clothes")
	check(shop.wear("hat_cap"), "does not wear it")
	equal(game.state.look.hat, "cap")
	shop.free()


func test_shops_show_what_is_still_to_come() -> void:
	var game := _start()
	game.state.trainer.level = 2
	var shop := ShopScreen.new()
	shop.open("bazaar")
	shop.tabs.select(0)
	check("shirasagi_head" in _keys(shop) and not shop.buy("shirasagi_head"), "a part of a later tier is hidden, or on sale")
	check("silent_head" not in _keys(shop) and "zenith_head" not in _keys(shop), "lists what no shop sells")
	shop.tabs.select(6)
	check(shop.buy("fine_oil") and not shop.buy("ground_lens"), "gadgets ignore the level")
	shop.free()


func test_each_shop_shows_and_sells_only_its_own() -> void:
	var game := _start()
	game.state.trainer.level = 20
	game.state.ryo = 100000
	var seen := {}
	for place: String in catalog.shops:
		var shop := ShopScreen.new()
		shop.place = place
		shop.open(Cast.trade(place))
		for tab in shop._tab_list().size():
			if shop._tab_list()[tab][0] == "ryo":
				continue
			shop.tabs.select(tab)
			check(not shop._cards.is_empty(), "an empty tab at %s" % place)
			for entry: Dictionary in shop._items():
				if entry.get("owned", false):
					continue
				check(not seen.has(entry.key), "%s is at %s and at %s" % [entry.key, place, seen.get(entry.key)])
				seen[entry.key] = place
		shop.free()
	var bazaar := ShopScreen.new()
	bazaar.open("bazaar")
	check(not bazaar.buy("kamado_arm_r") and bazaar.buy("tsubame_arm_r"), "sells what is at another shop, or not its own")
	bazaar.free()


func test_news_names_the_shop() -> void:
	_start()
	var text := Prizes.arrivals_text(catalog.arrivals(1, 4))
	for shop: String in ["bazaar", "tinker"]:
		check(TranslationServer.translate(Cast.SHOPS[shop]) in text, "the news of %s are missing: %s" % [shop, text])


func test_workshop_carries_and_tunes() -> void:
	var game := _start()
	game.state.trainer.level = 4
	game.state.gadgets.append("ballast")
	var bench := WorkshopScreen.new()
	bench.prepare()
	check(bench.tune(game.state.equipped.head), "does not tune")
	equal(game.state.equipped_part("head").level, 2)
	bench.tabs.select(6)
	bench._cards[0].pressed.emit()
	equal(game.state.gadget, "ballast")
	bench._cards[0].pressed.emit()
	equal(game.state.gadget, "", "a second press takes it off")
	bench.free()


func test_workshop_equips() -> void:
	var game := _start()
	var part := game.state.add_part("hanabi_head")
	var heart := game.state.add_kokoro("echo")
	var bench := WorkshopScreen.new()
	bench.prepare()
	equal(_keys(bench).size(), 2)
	bench._cards[1].pressed.emit()
	equal(game.state.equipped.head, part.uid)
	check(not bench.equip(part.uid), "equips twice")
	check(bench.equip(heart.uid), "does not swap the kokoro")
	equal(game.state.kokoro_uid, heart.uid)
	bench.free()


func test_clinic_repairs() -> void:
	var game := _start()
	game.state.equipped_part("legs").damage = 20
	game.state.equipped_part("head").damage = 999
	var clinic := ClinicScreen.new()
	clinic.prepare()
	check(clinic.repair(game.state.equipped.legs), "does not repair one")
	equal(game.state.equipped_part("legs").damage, 0)
	check(clinic.repair_all() and game.repair_all_cost() == 0, "does not repair all")
	check(clinic._all.disabled, "the button is still enabled")
	clinic.free()


func test_journal_follows() -> void:
	var game := _start()
	for i in 12:
		if game.quests.active().size() < 2:
			game.advance_quest(game.state.tracked)
	var journal := JournalScreen.new()
	journal.prepare()
	var other: Array = _keys(journal).filter(func(id: String) -> bool: return id != game.state.tracked)
	check(not other.is_empty(), "not enough stories to test")
	if not other.is_empty():
		check(journal.follow(other[0]), "does not follow the story")
		equal(game.state.tracked, other[0])
	journal.free()


func test_creation_reports_choices() -> void:
	_start()
	var creation := CreationScreen.new()
	creation.prepare()
	var got := []
	creation.finished.connect(func(n: String, look: Dictionary, k: String, s: String) -> void: got.append_array([n, look, k, s]))
	creation.random_name()
	check(creation.name_edit.text in CreationScreen.NAMES, "empty random name")
	creation.name_edit.text = "  Lumi "
	creation.go_to(1)
	creation.choose("dew")
	creation.go_to(2)
	creation.choose("kamado")
	creation.finish()
	equal([got[0], got[2], got[3]], ["Lumi", "dew", "kamado"])
	for key in ["skin", "hair", "hair_color", "top", "top_color", "bottom_color", "shoes_color", "hat", "accessory"]:
		check(got[1].has(key), "missing %s" % key)
	creation.free()


func test_pause_saves_and_loads() -> void:
	var game := _start(777)
	var pause := PauseScreen.new()
	pause.prepare()
	var ids := []
	pause.action.connect(func(id: String) -> void: ids.append(id))
	check(pause.save("3"), "does not save")
	game.state.ryo = 1
	check(pause.load_slot("3"), "does not load")
	equal(Game.session.state.ryo, 777)
	pause.close()
	equal(ids, ["saved", "loaded", "continue"])
	pause.free()


func test_dialogue_and_results() -> void:
	_start()
	var box := DialogueBox.new()
	var ends := []
	box.finished.connect(func() -> void: ends.append(true))
	box.play([["{name}", "I am {name}."], ["Rin", "Hi."]])
	equal(box._text.text, "I am Noa.")
	for i in 4:
		box._next()
	equal(ends.size(), 1, "finishes once")
	box.free()
	var results := ResultsScreen.new()
	results.open({"won": false, "xp": 10, "ryo": 0, "parts": [], "kokoros": [], "levels": {}})
	equal(results._title.text, "Not this time")
	results.free()


func test_technical_sheet_describes_the_robot() -> void:
	I18n.setup()
	_start()
	for language in I18n.LANGUAGES:
		TranslationServer.set_locale(language)
		var sheet := UiBlueprint.make(Game.session)
		equal(sheet._cards.size(), Catalog.SLOTS.size())
		for slot in Catalog.SLOTS:
			equal(sheet._parts[slot].item.uid, Game.session.state.equipped[slot])
		sheet.free()
	TranslationServer.set_locale("en")


func test_cards_compare_with_the_equipped_part() -> void:
	_start()
	var bench := WorkshopScreen.new()
	bench.prepare()
	var used: Dictionary = Game.session.state.equipped_part("arm_r")
	equal(bench.deltas_for(used), [])
	var other := {"uid": -7, "id": "kamado_arm_r", "level": 1, "xp": 0, "damage": 0}
	var gap: int = Game.session.part_max_hp(other) - Game.session.part_max_hp(used)
	equal(bench.deltas_for(other)[0], ["shield", gap, false])
	bench.free()


func test_map_chooses_and_clears_a_destination() -> void:
	var game := _start()
	var screen := MapScreen.new()
	screen.shapes = [{"kind": "park", "rect": Rect2(-50, -50, 100, 100)}]
	screen.guide = StreetGuide.new()
	screen.guide.setup(screen.shapes)
	for id: String in JournalScreen.PLACES:
		screen.points[id] = Vector3(screen.points.size() * 6.0, 0, 20)
	screen.prepare()
	equal(screen.goal_key(), "quest:" + game.state.tracked)
	screen.choose("place:lighthouse")
	equal(game.state.goal, "lighthouse")
	check(screen.map.route.size() > 1, "does not draw the way")
	screen.choose("place:lighthouse")
	equal(game.state.goal, "", "choosing it again clears it")
	screen.free()


func test_story_answer_stands_out() -> void:
	_start()
	var box := DialogueBox.new()
	box.prepare()
	box.ask("Hi", ["Story", "Errand", "Nothing"], ["main", "side"])
	var marked := box._options.get_children().filter(func(b: Node) -> bool: return b.has_theme_stylebox_override("normal"))
	equal(marked.size(), 2)
	box.free()


func test_picture_trades_edge_samples_for_pixels() -> void:
	var window := UiSettings.picture(1600.0 * 900.0, true)
	equal([window.scale, window.msaa, window.step], [1.0, Viewport.MSAA_4X, 1.0], "a small window is drawn whole")
	equal(UiSettings.picture(2560.0 * 1440.0, true).msaa, Viewport.MSAA_2X)
	var dense := UiSettings.picture(2880.0 * 1920.0, true)
	equal([dense.scale, dense.msaa], [1.0, Viewport.MSAA_DISABLED], "a dense screen keeps every pixel")
	check(dense.step > 1.7 and dense.step < 1.8, "detail steps do not follow the pixels")
	var smooth := UiSettings.picture(2880.0 * 1920.0, false)
	check(absf(smooth.scale * smooth.scale * 2880.0 * 1920.0 - UiSettings.SMOOTH_PIXELS) < 1.0, "the smooth picture is over its pixels")
	equal([smooth.msaa, smooth.step], [Viewport.MSAA_4X, 1.0])
