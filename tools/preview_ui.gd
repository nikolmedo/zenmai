extends SceneTree
## Renders every UI screen with a mid-game session and saves artifacts/ui_*.png.
## tools/shot.sh res://tools/preview_ui.gd -- [filter] [en] [1280x720]. With en the shots are ui_en_*.png.
## The argument title_art renders assets/ui/title.webp again from the real city and robot.
## Screens are loaded by path: this script compiles before the autoloads exist.

const UI := "res://src/presentation/ui/"

var game: Node
var filter := ""
var english := false
var suffix := ""
var wanted := Vector2i.ZERO


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("x")
		if parts.size() == 2 and parts[0].is_valid_int():
			wanted = Vector2i(int(parts[0]), int(parts[1]))
			suffix = "_" + arg
		elif arg == "en":
			english = true
		else:
			filter = arg
	await process_frame
	if wanted != Vector2i.ZERO:
		root.mode = Window.MODE_WINDOWED
		root.size = wanted
		await process_frame
	if filter == "title_art":
		await _title_art()
		quit()
		return
	TranslationServer.set_locale("en" if english else "es")
	game = root.get_node("Game")
	game.saves = load("res://src/infrastructure/save_repository.gd").new("user://preview_saves")
	_mid_game()
	for shot in _shots():
		if filter == "" or filter in shot[0]:
			await _shoot(shot[0], shot[1])
	quit()


func _mid_game() -> void:
	var look := {"skin": "e8b48c", "hair": "puntas", "hair_color": "3b2a24", "top_color": "e2543b", "bottom_color": "34405c",
		"shoes_color": "f6ead2", "top": "campera", "hat": "ninguno", "accessory": "mochila"}
	game.start_new("Maximiliana Az", look, "brasa", "tsubame")
	var state: Object = game.session.state
	state.trainer.level = 5
	state.trainer.xp = 230
	state.ryo = 300
	for id in ["kamado_arm_r", "hanabi_arm_r", "hanabi_head", "kamado_legs", "kamado_arm_r"]:
		state.add_part(id, 2)
	state.add_kokoro("eco")
	state.clothes.append("hat_gorra")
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
		["shop_piezas", func() -> Control: return _shop("bazar", 2)],
		["shop_kokoros", func() -> Control: return _shop("bazar", 5)],
		["shop_vender", func() -> Control: return _shop("bazar", 6)],
		["boutique", func() -> Control: return _shop("boutique", 1)],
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
		["title_options", func() -> Control: return _screen("title_screen")],
		["title_load", func() -> Control: return _screen("title_screen")],
		["confirm_sell", func() -> Control: return _shop("bazar", 6)],
		["stamp_save", func() -> Control: return _screen("pause_screen")],
		["confirm_save", func() -> Control: return _screen("pause_screen")],
		["dialogue_full", func() -> Control: return _screen("dialogue_box")],
		["hud_city", func() -> Control: return _screen("hud")],
		["shop_scrolled", func() -> Control: return _long_shop()],
	]


func _shop(kind: String, tab: int) -> Control:
	var screen := _screen("shop_screen")
	screen.open(kind)
	screen.tabs.select(tab)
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
		"blueprint":
			await _press("workshop")
		"workshop_kokoro":
			screen.tabs.select(5)
			await process_frame
		"shop_piezas":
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
			screen.play([["Rin", "¡Llegaste, {nombre}! Corrí siete cuadras para contarte algo y ahora no me sale el aire. Es sobre el Muelle 7."]])
		"dialogue_ask":
			screen.ask("¿Te animás a un duelo ahora? Tengo tres minutos entre entregas.", ["Dale, vamos", "Primero reparo", "Ahora no"])
		"dialogue_full":
			screen.play([["Rin", "¡Llegaste, {nombre}! Corrí siete cuadras para contarte algo y ahora no me sale el aire. Es sobre el Muelle 7."]])
			await create_timer(4.0).timeout
		"title_options":
			screen._open("options")
		"title_load":
			screen._open("load")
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
		"results":
			screen.open({"won": true, "xp": 132, "ryo": 210, "parts": ["kamado_head"], "kokoros": ["roca"],
				"levels": {"trainer": 1, "kokoro": 0, "head": 1, "torso": 0, "arm_r": 2, "arm_l": 0, "legs": 1}})
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://artifacts/ui_%s%s%s.png" % ["en_" if english else "", title, suffix])
	print(title, " ", image.get_size())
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
	for family in ["shirasagi", "komainu", "kitsune", "namazu", "silente"]:
		game.session.state.add_part(family + "_arm_r", 3)
	var screen := _screen("workshop_screen")
	screen.prepare()
	screen.tabs.select(2)
	return screen


func _long_shop() -> Control:
	for i in 6:
		game.session.state.add_part("hanabi_arm_r", 2)
	return _shop("bazar", 6)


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
	hud.set_markers([{"position": Vector3(120, 0, -60), "kind": "main"}, {"position": Vector3(20, 0, 14), "kind": "bazar"},
		{"position": Vector3(-14, 0, -20), "kind": "clinica"}, {"position": Vector3(26, 0, -22), "kind": "duel"}])
	hud.set_prompt("Hablar con Nao")
	hud.set_objective("Lo que late en el Muelle 7", "Investigá el Muelle 7 con Rin y Tobi", 134.0)
	hud.toast("Partida guardada")
	hud.toast("Nueva historia: El gato mensajero")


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
	var robot: Node3D = load("res://src/presentation/actors/karakuri_model.gd").new()
	world.add_child(robot)
	robot.build({"head": "tsubame", "torso": "tsubame", "arm_r": "kamado", "arm_l": "tsubame", "legs": "hanabi"}, Color("ff7a4d"))
	robot.play("idle")
	var ahead := -camera.global_basis.z
	ahead.y = 0
	ahead = ahead.normalized()
	robot.position = Vector3(eye.x, 0, eye.z) + ahead * 2.15 + ahead.cross(Vector3.UP) * 0.74
	robot.look_at(Vector3(eye.x, 0, eye.z) - ahead.cross(Vector3.UP) * 1.2)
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
