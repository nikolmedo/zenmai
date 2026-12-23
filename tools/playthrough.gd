extends SceneTree
## Drives the real game scenes: title, creation, city, shop, duel, save and load. Saves screenshots.

var _errors := 0


func _initialize() -> void:
	await process_frame
	var game := root.get_node("Game")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _shot("play_title")
	main.show_creation()
	await _shot("play_creation")
	game.start_new("Noa", {"skin": "f0c8a0", "hair": "puntas", "hair_color": "3b2a24", "top_color": "2f9fa8", "bottom_color": "34405c",
		"shoes_color": "3a3a48", "top": "campera", "hat": "ninguno", "accessory": "mochila"}, "vendaval", "tsubame")
	main.enter_city()
	var city: Node = main._explore
	await _shot("play_city")
	for point in ["plaza", "bazar", "taller", "estadio", "faro", "santuario", "muelle"]:
		city.player.place(city.city.point(point))
		city.companion.snap()
		await _shot("play_" + point, 14)
		_expect(city.player.global_position.distance_to(city.city.point(point).origin) < 2.0, "el jugador no queda parado en " + point)
	city.player.place(city.city.point("bazar"))
	city._open_shop("bazar")
	await _shot("play_shop")
	city._screen.emit_signal("closed")
	await create_timer(0.3).timeout
	city.remember_position()
	_expect(game.save_slot("3"), "no guarda")
	_expect(game.saves.load_state("3").trainer.name == "Noa", "no carga")
	main.start_battle("tutorial", "primer_latido")
	await _shot("play_battle", 90)
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	print("fps=", fps, " errores=", _errors)
	quit(1 if _errors else 0)


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/%s.png" % name)
	print(name, " fps=", Performance.get_monitor(Performance.TIME_FPS), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_errors += 1
		print("FALLA ", message)
