extends TestCase
## Screens are built with prepare(): nodes added during _initialize never enter the tree.
## Focus and animation are therefore checked visually with tools/preview_ui.gd.

const SAVES := "user://test_saves_ui"


func _start(ryo := 3000) -> GameSession:
	TranslationServer.set_locale("es")
	Game.catalog = catalog
	Game.saves = SaveRepository.new(SAVES)
	Game.session = session("tsubame", "brasa")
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
				PauseScreen.new(), JournalScreen.new(), ResultsScreen.new()]:
			screen.prepare()
			check(screen.body != null and screen.has_signal("closed"), "no se arma: %s" % screen.get_script().get_global_name())
			screen.free()
		var hud := Hud.new()
		hud.prepare()
		hud.set_objective("Lo que late en el Muelle 7", "", 10.0)
		hud.free()
		var talk := DialogueBox.new()
		talk.prepare()
		talk.play([["Rin", "Hola, {nombre}"]])
		talk.free()
	TranslationServer.set_locale("es")


func test_language_change_keeps_place() -> void:
	I18n.setup()
	_start()
	var bench := WorkshopScreen.new()
	bench.prepare()
	bench.tabs.select(3)
	equal(bench._title.text, "Mesa de trabajo")
	TranslationServer.set_locale("en")
	bench.relocalize()
	equal(bench._title.text, "Workbench")
	equal(bench.tabs.current, 3)
	bench.free()
	var pause := PauseScreen.new()
	pause.prepare()
	pause.show_section("options")
	TranslationServer.set_locale("es")
	pause.relocalize()
	equal(pause.section, "options")
	equal(pause._title.text, "Pausa")
	pause.free()


func test_english_keeps_placeholders() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/i18n/en_ui.json"))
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
	hud.set_objective("Título", "Texto", 12.4)
	hud.set_prompt("Hablar")
	hud.toast("Aviso")
	equal(hud._objective_distance.text, "12 m")
	check(hud._prompt.visible, "sin indicación")
	hud.free()


func test_bazaar_buys_and_sells() -> void:
	var game := _start()
	var shop := ShopScreen.new()
	shop.open("bazar")
	shop.tabs.select(2)
	check("kamado_arm_r" in _keys(shop), "no lista la pieza")
	var price := game.price_of(catalog.parts["kamado_arm_r"].price)
	check(shop.buy("kamado_arm_r"), "no compra")
	equal(game.state.ryo, 3000 - price)
	equal(game.state.parts.size(), 6)
	var bought: int = game.state.parts[-1].uid
	shop.tabs.select(6)
	equal(_keys(shop), [bought], "solo se vende lo que sobra")
	check(shop.sell(bought), "no vende")
	check(shop._cards.is_empty() and game.state.parts.size() == 5, "sigue en venta")
	game.state.ryo = 0
	check(not shop.buy("kamado_arm_r") and shop._status.text != "", "compra sin plata o no avisa")
	shop.free()


func test_boutique_buys_and_wears() -> void:
	var game := _start()
	var shop := ShopScreen.new()
	shop.prepare()
	shop.open("boutique")
	shop.tabs.select(1)
	check(not shop.buy("hat_sombrero_paja"), "ignora el nivel")
	check(shop.buy("hat_gorra") and "hat_gorra" in game.state.clothes, "no compra ropa")
	check(shop.wear("hat_gorra"), "no se la pone")
	equal(game.state.look.hat, "gorra")
	shop.free()


func test_workshop_equips() -> void:
	var game := _start()
	var part := game.state.add_part("hanabi_head")
	var heart := game.state.add_kokoro("eco")
	var bench := WorkshopScreen.new()
	bench.prepare()
	equal(_keys(bench).size(), 2)
	bench._cards[1].pressed.emit()
	equal(game.state.equipped.head, part.uid)
	check(not bench.equip(part.uid), "equipa dos veces")
	check(bench.equip(heart.uid), "no cambia el kokoro")
	equal(game.state.kokoro_uid, heart.uid)
	bench.free()


func test_clinic_repairs() -> void:
	var game := _start()
	game.state.equipped_part("legs").damage = 20
	game.state.equipped_part("head").damage = 999
	var clinic := ClinicScreen.new()
	clinic.prepare()
	check(clinic.repair(game.state.equipped.legs), "no repara una")
	equal(game.state.equipped_part("legs").damage, 0)
	check(clinic.repair_all() and game.repair_all_cost() == 0, "no repara todo")
	check(clinic._all.disabled, "el botón sigue activo")
	clinic.free()


func test_journal_follows() -> void:
	var game := _start()
	for i in 4:
		game.advance_quest(game.state.tracked)
	var journal := JournalScreen.new()
	journal.prepare()
	var other: Array = _keys(journal).filter(func(id: String) -> bool: return id != game.state.tracked)
	check(not other.is_empty(), "faltan historias para probar")
	if not other.is_empty():
		check(journal.follow(other[0]), "no sigue la historia")
		equal(game.state.tracked, other[0])
	journal.free()


func test_creation_reports_choices() -> void:
	_start()
	var creation := CreationScreen.new()
	creation.prepare()
	var got := []
	creation.finished.connect(func(n: String, look: Dictionary, k: String, s: String) -> void: got.append_array([n, look, k, s]))
	creation.random_name()
	check(creation.name_edit.text in CreationScreen.NAMES, "nombre al azar vacío")
	creation.name_edit.text = "  Lumi "
	creation.go_to(1)
	creation.choose("rocio")
	creation.go_to(2)
	creation.choose("kamado")
	creation.finish()
	equal([got[0], got[2], got[3]], ["Lumi", "rocio", "kamado"])
	for key in ["skin", "hair", "hair_color", "top", "top_color", "bottom_color", "shoes_color", "hat", "accessory"]:
		check(got[1].has(key), "falta %s" % key)
	creation.free()


func test_pause_saves_and_loads() -> void:
	var game := _start(777)
	var pause := PauseScreen.new()
	pause.prepare()
	var ids := []
	pause.action.connect(func(id: String) -> void: ids.append(id))
	check(pause.save("3"), "no guarda")
	game.state.ryo = 1
	check(pause.load_slot("3"), "no carga")
	equal(Game.session.state.ryo, 777)
	pause.close()
	equal(ids, ["saved", "loaded", "continue"])
	pause.free()


func test_dialogue_and_results() -> void:
	_start()
	var box := DialogueBox.new()
	var ends := []
	box.finished.connect(func() -> void: ends.append(true))
	box.play([["{nombre}", "Soy {nombre}."], ["Rin", "Hola."]])
	equal(box._text.text, "Soy Noa.")
	for i in 4:
		box._next()
	equal(ends.size(), 1, "termina una vez")
	box.free()
	var results := ResultsScreen.new()
	results.open({"won": false, "xp": 10, "ryo": 0, "parts": [], "kokoros": [], "levels": {}})
	equal(results._title.text, "Esta vez no")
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
	TranslationServer.set_locale("es")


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
	screen.choose("place:faro")
	equal(game.state.goal, "faro")
	check(screen.map.route.size() > 1, "no traza el camino")
	screen.choose("place:faro")
	equal(game.state.goal, "", "elegirlo de nuevo lo quita")
	screen.free()


func test_story_answer_stands_out() -> void:
	_start()
	var box := DialogueBox.new()
	box.prepare()
	box.ask("Hola", ["Historia", "Encargo", "Nada"], ["main", "side"])
	var marked := box._options.get_children().filter(func(b: Node) -> bool: return b.has_theme_stylebox_override("normal"))
	equal(marked.size(), 2)
	box.free()
