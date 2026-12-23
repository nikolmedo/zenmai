extends SceneTree
## Drives the real game scenes and saves screenshots. Parts can run in parallel:
## tools/shot.sh res://tools/playthrough.gd -- menus|walk|shops|duel [en]

var _errors := 0
var _tag := ""


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if not args.is_empty() else "walk"
	if "en" in args:
		TranslationServer.set_locale("en")
		_tag = "_en"
	else:
		TranslationServer.set_locale("es")
	var game := root.get_node("Game")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	if part == "menus":
		await _shot("title")
		main.show_creation()
		await _shot("creation")
		_finish(part)
		return
	game.start_new("Noa", {"skin": "f0c8a0", "hair": "puntas", "hair_color": "3b2a24", "top_color": "2f9fa8", "bottom_color": "34405c",
		"shoes_color": "3a3a48", "top": "campera", "hat": "ninguno", "accessory": "mochila"}, "vendaval", "tsubame")
	var started := Time.get_ticks_msec()
	await main.enter_city()
	print("city_ms=", Time.get_ticks_msec() - started)
	await create_timer(0.3).timeout
	await call("_" + part, game, main, main._explore)
	_finish(part)


func _walk(_game: Node, _main: Node, city: Node) -> void:
	await _shot("city")
	var from: Vector3 = city.player.global_position
	Input.action_press("move_forward")
	await create_timer(1.0).timeout
	Input.action_release("move_forward")
	_expect(city.player.global_position.distance_to(from) > 1.0, "el jugador no camina")
	for point in ["plaza", "bazar", "taller", "estadio", "faro", "santuario", "muelle"]:
		city.player.place(city.city.point(point))
		city.companion.snap()
		await _shot(point, 20)
		_expect(city.player.global_position.distance_to(city.city.point(point).origin) < 2.0, "el jugador no queda parado en " + point)


func _shops(game: Node, _main: Node, city: Node) -> void:
	for entry in [["shop", func(): city._open_shop("bazar")], ["boutique", func(): city._open_shop("boutique")],
			["workshop", func(): city._open(_screen("workshop"))], ["clinic", func(): city._open(_screen("clinic"))],
			["journal", func(): city._open(_screen("journal"))], ["pause", func(): city._open_pause()]]:
		entry[1].call()
		await _shot(entry[0], 25)
		_expect(root.gui_get_focus_owner() != null, "sin foco para joystick en " + entry[0])
		city._screen.emit_signal("closed")
		await create_timer(0.25).timeout
		_expect(city.player.enabled, "el jugador queda trabado tras " + entry[0])
	var saves := SaveRepository.new("user://test_play")
	_expect(saves.save("3", game.session.state) == OK and saves.load_state("3").trainer.name == "Noa", "no guarda y carga")


func _duel(_game: Node, main: Node, _city: Node) -> void:
	main.start_battle("tutorial", "primer_latido")
	await _shot("battle_intro", 90)
	await create_timer(6.0).timeout
	await _shot("battle", 5)


func _finish(part: String) -> void:
	print("PARTE ", part, _tag, " errores=", _errors)
	quit(1 if _errors else 0)


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/play_%s%s.png" % [name, _tag])
	print(name, " fps=", Performance.get_monitor(Performance.TIME_FPS), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_errors += 1
		print("FALLA ", message)


## Loaded at run time: naming UI classes here would compile them before the autoloads exist.
func _screen(id: String) -> Control:
	return load("res://src/presentation/ui/%s_screen.gd" % id).new()


## Loading another save from the pause menu must replace the world and the player.
func _reload(game: Node, main: Node, city: Node) -> void:
	city._open_pause()
	await create_timer(0.3).timeout
	game.session.state.position = [city.city.point("faro").origin.x, city.city.point("faro").origin.y, city.city.point("faro").origin.z]
	game.session.state.has_position = true
	game.session = GameSession.new(game.catalog, GameState.from_dict(game.session.state.to_dict()))
	city._screen.emit_signal("action", "loaded")
	await create_timer(6.0).timeout
	_expect(not is_instance_valid(city), "queda viva la ciudad anterior")
	_expect(is_instance_valid(main._explore) and main._explore.is_inside_tree(), "no hay ciudad nueva")
	_expect(main._explore.player.enabled, "el jugador queda trabado al cargar")
	_expect(main._explore.player.global_position.distance_to(main._explore.city.point("faro").origin) < 3.0, "no respeta la posición guardada")
	var player: Node = main._explore.player
	var settings: GDScript = load("res://src/presentation/ui/ui_settings.gd")
	settings.value("camera_speed")
	settings._values["camera_speed"] = 200
	var before: float = player.yaw
	player._look(Vector2(0.1, 0.0))
	_expect(is_equal_approx(before - player.yaw, 0.2), "la velocidad de cámara no se aplica")
	settings._values["invert_y"] = true
	var pitch: float = player._pitch
	player._look(Vector2(0.0, 0.05))
	_expect(player._pitch > pitch, "no invierte el eje vertical")


## Frame times with vsync off. Run this part alone.
func _perf(_game: Node, _main: Node, city: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for point in ["spawn", "plaza", "estadio", "ramen", "santuario"]:
		city.player.place(city.city.point(point))
		await create_timer(0.8).timeout
		var start := Time.get_ticks_usec()
		var gpu := 0.0
		for i in 120:
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		print("perf ", point, " frame_ms=%.1f gpu_ms=%.1f" % [(Time.get_ticks_usec() - start) / 120000.0, gpu / 120.0],
			" process_ms=%.1f physics_ms=%.1f" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000])
