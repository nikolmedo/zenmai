extends SceneTree
## Renders every UI screen with a mid-game session and saves artifacts/ui_*.png.
## tools/shot.sh res://tools/preview_ui.gd -- [filter] [es] [pad] [found] [1280x720]. With es the shots are ui_es_*.png.
## The argument neighbours talks to every unnamed neighbour in the real street: artifacts/ui_neighbour_*.png.
## The argument title_art renders assets/ui/title.webp again from the real city and robot.
## Screens are loaded by path: this script compiles before the autoloads exist.

const UI := "res://src/presentation/ui/"

var game: Node
var filter := ""
var spanish := false
var found := false ## the gadgets screens show what is found around the tides, not what the story and the shops give
var pad := false ## shows gamepad glyphs
var suffix := ""
var wanted := Vector2i.ZERO


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("x")
		if parts.size() == 2 and parts[0].is_valid_int():
			wanted = Vector2i(int(parts[0]), int(parts[1]))
			suffix = "_" + arg
		elif arg == "found":
			found = true
		elif arg == "es":
			spanish = true
		elif arg == "pad":
			pad = true
		else:
			filter = arg
	await process_frame
	if wanted != Vector2i.ZERO:
		root.mode = Window.MODE_WINDOWED
		root.size = wanted
		await process_frame
	TranslationServer.set_locale("es" if spanish else "en")
	if filter == "title_art":
		await _title_art()
		quit()
		return
	game = root.get_node("Game")
	game.saves = load("res://src/infrastructure/save_repository.gd").new("user://preview_saves")
	_mid_game()
	if filter == "neighbours":
		await _neighbours()
		quit()
		return
	for shot in _shots():
		if filter == "" or filter in shot[0]:
			await _shoot(shot[0], shot[1])
	quit()


func _mid_game() -> void:
	var look := {"skin": "e8b48c", "hair": "spiky", "hair_color": "3b2a24", "top_color": "e2543b", "bottom_color": "34405c",
		"shoes_color": "f6ead2", "top": "jacket", "hat": "none", "accessory": "backpack"}
	game.start_new("Maximiliana Az", look, "ember", "tsubame")
	var state: Object = game.session.state
	state.trainer.level = 5
	state.trainer.xp = 230
	state.ryo = 300
	for id in ["kamado_arm_r", "hanabi_arm_r", "hanabi_head", "kamado_legs", "kamado_arm_r"]:
		state.add_part(id, 2)
	state.add_kokoro("echo")
	state.clothes.append("hat_cap")
	var damage := {"head": 9, "torso": 38, "arm_r": 0, "arm_l": 999, "legs": 31}
	for slot in damage:
		var item: Dictionary = state.equipped_part(slot)
		item.level = 3
		item.xp = 70
		item.damage = mini(damage[slot], game.session.part_max_hp(item))
	state.kokoro().level = 6
	state.kokoro().xp = 120
	for i in 5:
		game.session.advance_quest(state.tracked)
	state.play_seconds = 9780.0
	game.saves.save("auto", state)
	game.saves.save("2", state)


func _screen(file: String) -> Control:
	return load(UI + file + ".gd").new()


func _shots() -> Array:
	return [
		["shop_parts", func() -> Control: return _shop("bazaar", 2)],
		["shop_kokoros", func() -> Control: return _shop("bazaar", 5)],
		["shop_gadgets", func() -> Control: return _gadgets(true)],
		["workshop_gadgets", func() -> Control: return _gadgets(false)],
		["workshop_tune", func() -> Control: return _screen("workshop_screen")],
		["boutique_legs", func() -> Control: return _shop("boutique", 3)],
		["results_prizes", func() -> Control: return _screen("results_screen")],
		["prize_legend", func() -> Control: return _screen("prize_screen")],
		["prize_clothes", func() -> Control: return _screen("prize_screen")],
		["results_legend", func() -> Control: return _screen("results_screen")],
		["journal_legend", func() -> Control: return _screen("journal_screen")],
		["journal_prizes", func() -> Control: return _screen("journal_screen")],
		["shop_sell", func() -> Control: return _shop("bazaar", 7)],
		["boutique", func() -> Control: return _shop("boutique", 2)],
		["stock_bazaar", func() -> Control: return _shop("bazaar", 2)],
		["stock_tinker", func() -> Control: return _shop("bazaar", 2, "tinker")],
		["stock_salvage", func() -> Control: return _shop("bazaar", 2, "salvage")],
		["stock_boutique", func() -> Control: return _shop("boutique", 0)],
		["stock_tailor", func() -> Control: return _shop("boutique", 1, "tailor")],
		["stock_dyer", func() -> Control: return _shop("boutique", 0, "dyer")],
		["workshop", func() -> Control: return _screen("workshop_screen")],
		["workshop_kokoro", func() -> Control: return _screen("workshop_screen")],
		["blueprint", func() -> Control: return _screen("workshop_screen")],
		["workshop_many", func() -> Control: return _full_workshop()],
		["clinic", func() -> Control: return _screen("clinic_screen")],
		["title", func() -> Control: return _screen("title_screen")],
		["creation_1", func() -> Control: return _screen("creation_screen")],
		["creation_2", func() -> Control: return _screen("creation_screen")],
		["creation_3", func() -> Control: return _screen("creation_screen")],
		["pause", func() -> Control: return _screen("pause_screen")],
		["pause_save", func() -> Control: return _screen("pause_screen")],
		["pause_options", func() -> Control: return _screen("pause_screen")],
		["pause_controls", func() -> Control: return _screen("pause_screen")],
		["journal", func() -> Control: return _screen("journal_screen")],
		["dialogue", func() -> Control: return _screen("dialogue_box")],
		["dialogue_ask", func() -> Control: return _screen("dialogue_box")],
		["hud", func() -> Control: return _screen("hud")],
		["results", func() -> Control: return _screen("results_screen")],
		["results_lost", func() -> Control: return _screen("results_screen")],
		["title_options", func() -> Control: return _screen("title_screen")],
		["title_load", func() -> Control: return _screen("title_screen")],
		["title_update_loading", func() -> Control: return _screen("title_screen")],
		["title_update_ready", func() -> Control: return _screen("title_screen")],
		["title_update_later", func() -> Control: return _screen("title_screen")],
		["title_update_busy", func() -> Control: return _screen("title_screen")],
		["title_update_by_hand", func() -> Control: return _screen("title_screen")],
		["title_update_cut", func() -> Control: return _screen("title_screen")],
		["confirm_sell", func() -> Control: return _shop("bazaar", 7)],
		["stamp_save", func() -> Control: return _screen("pause_screen")],
		["confirm_save", func() -> Control: return _screen("pause_screen")],
		["dialogue_full", func() -> Control: return _screen("dialogue_box")],
		["hud_city", func() -> Control: return _screen("hud")],
		["hud_long", func() -> Control: return _screen("hud")],
		["dialogue_swap", func() -> Control: return _screen("dialogue_box")],
		["dialogue_aya", func() -> Control: return _screen("dialogue_box")],
		["dialogue_hamada", func() -> Control: return _screen("dialogue_box")],
		["dialogue_note", func() -> Control: return _screen("dialogue_box")],
		["shop_scrolled", func() -> Control: return _long_shop()],
		["legend_head", func() -> Control: return _legend(0)],
		["legend_arm", func() -> Control: return _legend(2)],
		["legend_kokoro", func() -> Control: return _legend(5)],
		["legend_blueprint", func() -> Control: return _legend(0)],
		["stray_arm", func() -> Control: return _stray(false)],
		["stray_tune", func() -> Control: return _stray(true)],
	]


func _shop(kind: String, tab: int, place := "") -> Control:
	var screen := _screen("shop_screen")
	screen.place = place
	screen.open(kind)
	screen.tabs.select(tab)
	return screen


## A part from the alleys: beside the one in use, or in use and ready to be tuned.
func _stray(used: bool) -> Control:
	var state: Object = game.session.state
	var item: Dictionary = state.add_part("nora_arm_r", 7 if used else 1)
	state.trainer.level = 16
	state.ryo = 2400
	if used:
		game.session.equip(item.uid)
	var screen := _screen("workshop_screen")
	screen.prepare()
	screen.tabs.select(2)
	return screen


func _gadgets(shop: bool) -> Control:
	var state: Object = game.session.state
	var owned := ["fine_oil", "riveted_plates", "cats_bell", "annotated_page", "shrine_whetstone", "fathers_screw", "twelfth_key"]
	if found:
		owned = ["riveted_plates", "sea_glass_eye", "barnacle_plate", "eel_skin_grip", "pinhole_shutter", "buried_ratchet", "tide_bell"]
	for id: String in owned:
		if id not in state.gadgets:
			state.gadgets.append(id)
	game.session.carry("riveted_plates")
	if shop:
		return _shop("bazaar", 6)
	var screen := _screen("workshop_screen")
	screen.prepare()
	screen.tabs.select(6)
	return screen


func _shoot(title: String, build: Callable) -> void:
	# The last city render stands in for the game behind the glass.
	var backdrop := TextureRect.new()
	var city_shot := Image.load_from_file("res://artifacts/city_plaza.png")
	if city_shot:
		backdrop.texture = ImageTexture.create_from_image(city_shot)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	var screen: Control = build.call()
	root.add_child(screen)
	await process_frame
	match title:
		"workshop":
			screen.tabs.select(2)
			await process_frame
			screen._cards[1].grab_focus()
		"blueprint", "legend_blueprint":
			await _press("workshop")
		"workshop_tune":
			game.session.state.trainer.level = 12
			screen.refresh()
		"shop_gadgets":
			screen._cards[2].grab_focus()
		"stray_arm":
			screen._cards[-1].grab_focus()
		"workshop_gadgets":
			screen._cards[6].grab_focus()
		"boutique_legs":
			screen._cards[6].grab_focus()
		"results_prizes":
			screen.open({"won": true, "xp": 260, "ryo": 900, "parts": ["namazu_head"], "kokoros": [], "gadgets": ["cats_bell"], "clothes": ["top_color_3a3a48"], "levels": {"trainer": 1},
				"arrivals": game.catalog.arrivals(3, 4)})
		"prize_legend":
			game.session.state.trainer.level = 20
			screen.open(game.catalog.quests.first_light, {"ryo": 1500, "xp": 600, "levels": 1, "parts": ["zenith_arm_r"], "kokoros": [], "gadgets": [], "clothes": [], "arrivals": []})
		"prize_clothes":
			screen.open(game.catalog.quests.messenger_cat, {"ryo": 300, "xp": 90, "levels": 1, "parts": [], "kokoros": [], "gadgets": ["cats_bell"], "clothes": ["accessory_scarf"], "arrivals": game.catalog.arrivals(3, 4)})
		"results_legend":
			game.session.state.trainer.level = 20
			screen.open({"won": true, "xp": 600, "ryo": 1500, "parts": ["zenith_torso", "zenith_arm_r"], "kokoros": ["dawn"], "levels": {}})
		"journal_legend":
			game.session.state.trainer.level = 20
			var story: Dictionary = game.catalog.quests[game.session.state.tracked]
			story.reward = {"ryo": 1500, "xp": 600, "parts": ["zenith_head"], "kokoros": ["dawn"]}
			screen.rebuild()
		"journal_prizes":
			var quest: Dictionary = game.catalog.quests[game.session.state.tracked]
			quest.reward = quest.reward.merged({"gadgets": ["shrine_whetstone"], "parts": ["komainu_arm_r"], "clothes": ["hat_straw_hat"]}, true)
			screen.rebuild()
		"workshop_kokoro":
			screen.tabs.select(5)
			await process_frame
		"shop_parts":
			screen._cards[2].grab_focus()
		"boutique":
			screen._cards[3].grab_focus()
		"creation_2":
			screen.go_to(1)
		"creation_3":
			screen.go_to(2)
		"pause_save":
			screen.show_section("save")
		"pause_controls":
			screen.show_section("controls")
		"pause_options":
			screen.show_section("options")
		"dialogue":
			screen.play([["Rin", "You made it, {name}! I ran seven blocks to tell you something and now I can't catch my breath. It's about Pier 7."]])
		"dialogue_ask":
			screen.ask("Up for a duel right now? I've got three minutes between deliveries.", ["You're on!", "Repair first", "Not now"], [], "Rin")
		"dialogue_swap":
			screen.play([["Rin", "Ready?"], ["Tobi", "Not before lunch."]])
			await create_timer(1.0).timeout
			screen._next()
			screen._next()
		"dialogue_aya":
			screen.play([["Aya", "Tick. Hisa? No. Younger. I know that way of breathing."]])
			await create_timer(3.0).timeout
		"dialogue_hamada":
			screen.play([["Mrs. Hamada", "Mmm. Yes. This is the one. It tastes like someone waiting for you at home."]])
			await create_timer(3.0).timeout
		"dialogue_note":
			screen.play([["", "Your karakuri's torso is broken. Grandma Hisa patches it up for free at Three Chimes."]])
			await create_timer(3.0).timeout
		"dialogue_full":
			screen.play([["Rin", "You made it, {name}! I ran seven blocks to tell you something and now I can't catch my breath. It's about Pier 7."]])
			await create_timer(4.0).timeout
		"title_options":
			screen._open("options")
		"title_load":
			screen._open("load")
		"title_update_loading", "title_update_ready", "title_update_later", "title_update_busy", "title_update_by_hand", "title_update_cut":
			var updates := root.get_node("Updates")
			updates.installed = "0.4.0"
			updates.version = "0.5.0"
			updates.progress = 0.43
			updates.asked = title.ends_with("later")
			updates.state = {"loading": 1, "ready": 2, "later": 2, "busy": 3, "by_hand": 4, "cut": 5}[title.trim_prefix("title_update_")]
			updates.changed.emit()
		"confirm_sell":
			await _press("ui_accept")
		"confirm_save":
			screen.show_section("save")
			await process_frame
			await _press("ui_down")
			await _press("ui_accept")
		"stamp_save":
			screen.show_section("save")
			await process_frame
			screen.save("1")
		"shop_scrolled":
			for i in 12:
				await _press("ui_down")
		"hud_city":
			_fill_hud(screen)
			var city: Node3D = load("res://src/presentation/world/city_builder.gd").new()
			backdrop.add_child(city)
			city.build()
			screen.setup(city.map_shapes())
			screen.update_player(city.point("plaza").origin, 0.7)
		"hud":
			_fill_hud(screen)
		"hud_long":
			_fill_hud(screen)
			screen.set_objective("The Second Chime of the Morning", "Talk to Grandma Hisa at Three Chimes before the noon bell rings", 134.0)
		"results":
			screen.open({"won": true, "xp": 132, "ryo": 210, "parts": ["kamado_head"], "kokoros": ["rock"],
				"levels": {"trainer": 1, "kokoro": 0, "head": 1, "torso": 0, "arm_r": 2, "arm_l": 0, "legs": 1},
				"first": true, "challenge": {"kind": "breaks", "value": 2, "met": false}})
		"results_lost":
			screen.open({"won": false, "xp": 33, "ryo": 0, "parts": [], "kokoros": [], "levels": {"trainer": 0, "kokoro": 0},
				"tip": {"kind": "element", "element": "strike", "family": "Salvo"}, "challenge": {"kind": "intact", "met": false}})
	var views: Array[RID] = [root.get_viewport_rid()]
	for view in root.find_children("*", "SubViewport", true, false):
		views.append(view.get_viewport_rid())
	for view in views:
		RenderingServer.viewport_set_measure_render_time(view, true)
	if pad:
		var press := InputEventJoypadButton.new()
		press.button_index = JOY_BUTTON_LEFT_STICK
		Input.parse_input_event(press)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://artifacts/ui_%s%s%s%s.png" % ["es_" if spanish else "", "pad_" if pad else "", title, suffix])
	var gpu := 0.0
	for view in views:
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
	print("%s %s draws=%d prims=%d gpu=%.2f" % [title, image.get_size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), gpu])
	screen.free()
	backdrop.free()


func _press(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await process_frame


func _full_workshop() -> Control:
	for family in ["shirasagi", "komainu", "kitsune", "namazu", "silent", "zenith"]:
		game.session.state.add_part(family + "_arm_r", 3)
	var screen := _screen("workshop_screen")
	screen.prepare()
	screen.tabs.select(2)
	return screen


## The whole legendary set worn, with its kokoro.
func _legend(tab: int) -> Control:
	var state: Object = game.session.state
	if not state.parts.any(func(item: Dictionary) -> bool: return item.id == "zenith_head"):
		for slot: String in Catalog.SLOTS:
			game.session.equip(state.add_part("zenith_" + slot, 6).uid)
		game.session.equip_kokoro(state.add_kokoro("dawn").uid)
	var screen := _screen("workshop_screen")
	screen.prepare()
	screen.tabs.select(tab)
	return screen


func _long_shop() -> Control:
	for i in 6:
		game.session.state.add_part("hanabi_arm_r", 2)
	return _shop("bazaar", 7)


func _fill_hud(hud: Control) -> void:
	var shapes: Array[Dictionary] = []
	shapes.append({"kind": "water", "rect": Rect2(-20, -90, 14, 180)})
	shapes.append({"kind": "park", "rect": Rect2(14, -40, 30, 26)})
	for i in 5:
		shapes.append({"kind": "road", "rect": Rect2(-90, -62 + i * 30, 180, 6)})
		shapes.append({"kind": "road", "rect": Rect2(-62 + i * 34, -90, 6, 180)})
		for j in 5:
			shapes.append({"kind": "building", "rect": Rect2(-52 + i * 34, -53 + j * 30, 14, 12)})
	hud.setup(shapes)
	hud.update_player(Vector3(4, 0, 3), 0.7)
	hud.set_markers([{"position": Vector3(120, 0, -60), "kind": "main"}, {"position": Vector3(20, 0, 14), "kind": "bazaar"},
		{"position": Vector3(-14, 0, -20), "kind": "clinic"}, {"position": Vector3(26, 0, -22), "kind": "duel"}])
	hud.set_prompt("Talk to Nao")
	hud.set_objective("What Beats at Pier 7", "Investigate Pier 7 with Rin and Tobi", 134.0)
	hud.toast("Game saved")
	hud.toast("New story: The Messenger Cat")


func _neighbours() -> void:
	var street: Node3D = load("res://src/presentation/explore/explore_scene.gd").new()
	root.add_child(street)
	await create_timer(2.0).timeout
	for person: Node3D in street._people.filter(func(npc: Node3D) -> bool: return npc.npc_name != "" and npc.rival_id == "" and npc not in street._hosts.values()):
		var front: Vector3 = person.global_position - person.model.global_basis.z.normalized() * 1.7
		street.player.place(Transform3D(Basis.looking_at(person.global_position - front), front + person.model.global_basis.x.normalized() * 0.9))
		person.face(front, true)
		street.say([[person.npc_name, person.lines[0]]])
		await create_timer(3.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/ui_neighbour_%s%s.png" % [person.npc_name.to_snake_case(), suffix])
		print("neighbour ", person.npc_name)
		street._dialogue._next()
		street._dialogue._next()
		await process_frame
	street.free()


## Robot on the quay with the lighthouse behind, on the right half so the menu fits on the left.
func _title_art() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(2560, 1440)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := Node3D.new()
	view.add_child(world)
	load("res://src/presentation/shaders/toon.gd").add_daylight(world)
	var builder: GDScript = load("res://src/presentation/world/city_builder.gd")
	var city: Node3D = builder.new()
	world.add_child(city)
	city.build()
	for node in world.find_children("*", "WorldEnvironment", true, false):
		builder.apply_sky(node.environment)
	var camera := Camera3D.new()
	camera.fov = 49
	camera.far = 1400
	world.add_child(camera)
	var eye := Vector3(10.5, 0.62, 83)
	camera.look_at_from_position(eye, eye + Vector3(0.965, 0.18, 0.235) * 40.0)
	camera.make_current()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://assets/ui")
	picture.save_webp("res://assets/ui/title.webp", true, 0.9)
	picture.resize(1280, 720)
	picture.save_png("res://artifacts/ui_title_art.png")
	print("title_art")
	view.free()
