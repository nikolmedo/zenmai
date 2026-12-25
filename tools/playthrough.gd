extends SceneTree
## Drives the real game scenes and saves screenshots. Parts can run in parallel:
## tools/shot.sh res://tools/playthrough.gd -- menus|walk|shops|duel|guides|yield|climb|perf|profile [es] [1600x900]

var _errors := 0
var _tag := ""


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if not args.is_empty() else "walk"
	if "es" in args:
		TranslationServer.set_locale("es")
		_tag = "_es"
	else:
		TranslationServer.set_locale("en")
	var game := root.get_node("Game")
	game.saves = SaveRepository.new("user://test_play_%s%s" % ["_".join(args), _tag]) # never the player's own saves
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	if part == "menus":
		await _shot("title")
		main.show_creation()
		await _shot("creation")
		_finish(part)
		return
	game.start_new("Noa", {"skin": "f0c8a0", "hair": "spiky", "hair_color": "3b2a24", "top_color": "2f9fa8", "bottom_color": "34405c",
		"shoes_color": "3a3a48", "top": "jacket", "hat": "none", "accessory": "backpack"}, "gale", "tsubame")
	var started := Time.get_ticks_msec()
	await main.enter_city()
	print("city_ms=", Time.get_ticks_msec() - started)
	for arg in args: # after the game has set its own window
		var sides := arg.split("x")
		if sides.size() == 2 and sides[0].is_valid_int() and sides[1].is_valid_int():
			root.mode = Window.MODE_WINDOWED
			root.size = Vector2i(int(sides[0]), int(sides[1]))
			await process_frame
	await create_timer(0.3).timeout
	await call("_" + part, game, main, main._explore)
	_finish(part)


func _walk(_game: Node, _main: Node, city: Node) -> void:
	await _shot("city")
	var from: Vector3 = city.player.global_position
	Input.action_press("move_forward")
	await create_timer(1.0).timeout
	Input.action_release("move_forward")
	_expect(city.player.global_position.distance_to(from) > 1.0, "the player does not walk")
	for point in ["plaza", "bazaar", "workshop", "stadium", "lighthouse", "shrine", "pier"]:
		var spot: Transform3D = city.city.point(point)
		spot.origin -= spot.basis.z * 3.0 # in front of whoever stands there, looking at them
		spot.basis = spot.basis.rotated(Vector3.UP, PI + 0.35)
		city.player.place(spot)
		city.companion.snap()
		await _shot(point, 20)
		_expect(city.player.global_position.distance_to(spot.origin) < 1.5, "the player does not stand at " + point)


## The stair of the cable-car station takes the player up to its gallery and back down, and the barrier before
## the cabins holds even against a jump.
## Up the steps of the clock tower to its door, and back down to the grass.
func _lighthouse_steps(city: Node) -> void:
	var tower := CityLayout.LIGHTHOUSE
	var landing := CityLandmarks.LIGHTHOUSE_RISE * 5
	Input.action_release("move_forward")
	city.player.place(Transform3D(Basis(Vector3.UP, PI), tower + Vector3(0.6, 0, CityLandmarks.LIGHTHOUSE_STEPS[5] - 2.5)))
	city.companion.snap()
	await create_timer(0.4).timeout
	await _shot("tower_foot", 4)
	Input.action_press("move_forward")
	await create_timer(3.0).timeout
	var at: Vector3 = city.player.global_position - tower
	print("tower door=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y - landing) < 0.1 and at.z > -9.2 and at.z < -8.6, "the steps of the clock tower do not reach its door")
	await _shot("tower_door", 2)
	city.player.yaw = 0.0
	await create_timer(3.0).timeout
	at = city.player.global_position - tower
	print("tower down=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y) < 0.1 and at.z < CityLandmarks.LIGHTHOUSE_STEPS[5], "the way down the steps of the clock tower is blocked")
	# Off the side of the landing: whatever ledge of the plinth that reaches, it is no trap.
	city.player.place(Transform3D(Basis(Vector3.UP, -PI / 2), tower + Vector3(0.6, landing, -8.8)))
	await create_timer(4.0).timeout
	at = city.player.global_position - tower
	print("tower ledge=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(at.y > -0.05 and Vector2(at.x, at.z).length() > 6.5, "the side of the landing leads into the clock tower")
	await _shot("tower_ledge", 2)
	city.player.yaw = atan2(-at.x, -at.z)
	await create_timer(4.0).timeout
	at = city.player.global_position - tower
	print("tower off=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y) < 0.1 and Vector2(at.x, at.z).length() > CityLandmarks.LIGHTHOUSE_FOOT, "the plinth of the clock tower holds whoever steps onto it")
	# Jumped at from the grass, the tiers of the plinth are ledges to stand on and to step back off.
	city.player.place(Transform3D(Basis(Vector3.UP, PI / 2), tower + Vector3(CityLandmarks.LIGHTHOUSE_FOOT + 1.5, 0, 0.4)))
	for hop in 6:
		Input.action_press("jump")
		await create_timer(0.3).timeout
		Input.action_release("jump")
		await create_timer(0.6).timeout
	at = city.player.global_position - tower
	print("tower tier=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(at.y > -0.05 and Vector2(at.x, at.z).length() > 6.5, "a jump at the plinth of the clock tower ends inside it")
	await _shot("tower_tier", 2)
	city.player.yaw = -PI / 2
	await create_timer(4.0).timeout
	at = city.player.global_position - tower
	print("tower back=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y) < 0.1 and at.x > CityLandmarks.LIGHTHOUSE_FOOT, "the tiers of the clock tower hold whoever jumps onto them")
	Input.action_release("move_forward")


func _climb(_game: Node, _main: Node, city: Node) -> void:
	var station := Vector3(CityLayout.CABLE[0].x, 0, CityLayout.CABLE[0].z)
	var mid := CityLandmarks.STAIR_IN + CityLandmarks.STAIR_W / 2
	city.player.place(Transform3D(Basis(Vector3.UP, PI), station + Vector3(mid, 0, CityLandmarks.STAIR_FOOT - 1.5)))
	city.companion.snap()
	await create_timer(0.4).timeout
	await _shot("climb_foot", 4)
	Input.action_press("move_forward")
	await create_timer(3.0).timeout
	await _shot("climb_half", 2)
	await create_timer(4.0).timeout
	var at: Vector3 = city.player.global_position - station
	print("climb top=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y - CityLandmarks.DECK_Y) < 0.1 and at.z > CityLandmarks.STAIR_TOP, "the stair does not reach the deck of the station")
	city.player.yaw = PI / 2
	await create_timer(4.0).timeout
	at = city.player.global_position - station
	print("climb gallery=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y - CityLandmarks.DECK_Y) < 0.1 and at.x < 6.0 and at.x > CityLandmarks.GALLERY_X + 0.3, "the gallery of the station is not where people stand")
	await _shot("climb_gallery", 2)
	for i in 3:
		Input.action_press("jump")
		await create_timer(0.1).timeout
		Input.action_release("jump")
		await create_timer(1.0).timeout
	at = city.player.global_position - station
	print("climb barrier=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(at.x > CityLandmarks.GALLERY_X + 0.3 and absf(at.y - CityLandmarks.DECK_Y) < 0.1, "the barrier before the cabins lets a jump through")
	# Every rail of the gallery, the same way: run at it and jump.
	Input.action_press("run")
	for way: float in [0.0, PI, -PI / 2]:
		city.player.place(Transform3D(Basis(Vector3.UP, way), station + Vector3(5.8, CityLandmarks.DECK_Y, 0)))
		await create_timer(1.2).timeout
		for i in 2:
			Input.action_press("jump")
			await create_timer(0.1).timeout
			Input.action_release("jump")
			await create_timer(1.0).timeout
		at = city.player.global_position - station
		print("climb rail %.1f=%.2f,%.2f,%.2f" % [way, at.x, at.y, at.z])
		_expect(absf(at.y - CityLandmarks.DECK_Y) < 0.1 and absf(at.z) < 5.2 and at.x < 7.2, "a rail of the station lets a jump through")
	Input.action_release("run")
	# Back to the head of the stair and down to the street.
	city.player.place(Transform3D(Basis(Vector3.UP, 0), station + Vector3(mid, CityLandmarks.DECK_Y, CityLandmarks.STAIR_TOP + 0.9)))
	await create_timer(7.0).timeout
	at = city.player.global_position - station
	print("climb down=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	await _lighthouse_steps(city)
	_expect(at.y < 0.3 and at.z < CityLandmarks.STAIR_FOOT, "the stair of the station does not lead back down")
	Input.action_release("move_forward")
	await _shot("climb_street", 2)


## Riders and strollers brake for the player in their way, never carry them along, and go on once the way is free.
func _yield(_game: Node, _main: Node, city: Node) -> void:
	while not city.street_full:
		await process_frame
	var rider: Cyclist
	var walkers: Array[Npc] = []
	for node in city.get_children():
		if node is Cyclist and rider == null:
			rider = node
		elif node is Npc and node._route.size() > 1 and (walkers.is_empty() or (walkers.size() == 1 and (node.partner != null) != (walkers[0].partner != null))):
			walkers.append(node)
	_expect(rider != null and walkers.size() == 2, "nobody rides or strolls")
	var length := rider._path.get_baked_length()
	var spot := rider._path.sample_baked(fposmod(rider._along + 9.0, length))
	city.player.place(Transform3D(Basis(), spot + Vector3(0, 0.1, 0)))
	city.companion.snap()
	await create_timer(0.4).timeout
	var stood: Vector3 = city.player.global_position
	await create_timer(4.0).timeout
	await _shot("yield_rider", 2)
	print("rider pace=%.2f gap=%.2f drift=%.3f" % [rider._pace, rider.global_position.distance_to(stood), city.player.global_position.distance_to(stood)])
	_expect(city.player.global_position.distance_to(stood) < 0.05, "a rider pushes the player")
	_expect(rider._pace < 0.05 and rider.global_position.distance_to(stood) > 1.2, "a rider does not stop for the player")
	# Long enough for whoever shares the loop to come round: they queue behind, never ride through.
	var behind: Cyclist
	for node in city.get_children():
		if node is Cyclist and node != rider and node._path.get_baked_length() == length and node._path.get_point_position(0) == rider._path.get_point_position(0):
			behind = node
	_expect(behind != null, "nobody else rides that loop")
	var waited := 0.0
	while behind and behind._pace > 0.05 and waited < 110.0:
		await create_timer(0.5).timeout
		waited += 0.5
	if behind:
		await _shot("yield_queue", 2)
		print("queue pace=%.2f gap=%.2f waited=%.0f" % [behind._pace, behind.global_position.distance_to(rider.global_position), waited])
		_expect(behind._pace < 0.05 and behind.global_position.distance_to(rider.global_position) > 1.7, "riders pile up behind a stopped one")
	_expect(city.player.global_position.distance_to(stood) < 0.05, "a rider pushes the player")
	# Out of its way, to whichever side its road does not run: riders set out from a different place every time.
	var aside := spot + Vector3(0, 0.1, 6.0)
	if rider._path.get_closest_point(aside).distance_to(aside) < 3.0:
		aside = spot + Vector3(6.0, 0.1, 0)
	city.player.place(Transform3D(Basis(), aside))
	await create_timer(2.5).timeout
	_expect(rider._pace > 1.5, "a rider does not set off again")
	for walker in walkers:
		city.player.place(Transform3D(Basis(), walker.position + Vector3(6, 0.1, 6)))
		var to := Vector3.ZERO
		while to.length() < 1.0: # mid-stretch, so the heading is the way they go
			await process_frame
			to = walker._route[walker._next] - walker.position
		to.y = 0.0
		var started := walker.position
		city.player.place(Transform3D(Basis(), walker.position + to.normalized() * 2.4 + Vector3(0, 0.1, 0)))
		city.companion.snap()
		await create_timer(0.4).timeout
		stood = city.player.global_position
		await create_timer(1.5).timeout
		await _shot("yield_walker_%d" % int(walker.partner != null), 2)
		print("walker go=%.2f gap=%.2f drift=%.3f robot=%.2f" % [walker._go, walker.global_position.distance_to(stood), city.player.global_position.distance_to(stood), city.companion.global_position.distance_to(walker.global_position)])
		var way: Vector3 = walker._route[walker._next] - walker.position
		way.y = 0.0
		# Either they wait, or the turn of their route already takes them clear of the player.
		_expect(walker.global_position.distance_to(stood) > 0.8 and (walker._go < 0.3 or walker._way(way.normalized()) >= Npc.REACH), "a stroller does not stop for the player")
		await create_timer(6.0).timeout
		print("walker went=%.2f drift=%.3f" % [walker.position.distance_to(started), city.player.global_position.distance_to(stood)])
		_expect(city.player.global_position.distance_to(stood) < 0.05, "a stroller pushes the player")
		_expect(walker.position.distance_to(started) > 2.0, "a stroller never walks round the player") # they stop about 1.3 m on


func _shops(game: Node, _main: Node, city: Node) -> void:
	for entry in [["shop", func(): city._open_shop("bazaar")], ["boutique", func(): city._open_shop("boutique")],
			["workshop", func(): city._open(_screen("workshop"))], ["clinic", func(): city._open(_screen("clinic"))],
			["journal", func(): city._open(_screen("journal"))], ["pause", func(): city._open_pause()]]:
		entry[1].call()
		await _shot(entry[0], 25)
		_expect(root.gui_get_focus_owner() != null, "no gamepad focus in " + entry[0])
		city._screen.emit_signal("closed")
		await create_timer(0.25).timeout
		_expect(city.player.enabled, "the player is stuck after " + entry[0])
	var saves := SaveRepository.new("user://test_play")
	_expect(saves.save("3", game.session.state) == OK and saves.load_state("3").trainer.name == "Noa", "does not save and load")


## Signs over people, the city map, the story answer and the automatic save, each used as a player would.
func _guides(game: Node, main: Node, city: Node) -> void:
	await create_timer(0.4).timeout
	await _shot("guide_start")
	for id: String in ["workshop", "bazaar", "plaza", "stadium", "lighthouse", "shrine", "pier", "cable_car", "ramen", "clinic", "boutique"]:
		var from: Vector3 = city.city.point("spawn").origin
		var to: Vector3 = city.city.point(id).origin
		var way: PackedVector2Array = city.guide.path(Vector2(from.x, from.z), Vector2(to.x, to.z))
		var blocked := 0
		for i in maxi(way.size() - 3, 0):
			var a := Vector3(way[i].x, 1.6, way[i].y)
			var b := Vector3(way[i + 1].x, 1.6, way[i + 1].y)
			var hit: Dictionary = city.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
			if not hit.is_empty():
				blocked += 1
				var owner: int = hit.collider.shape_find_owner(hit.shape)
				var solid: Shape3D = hit.collider.shape_owner_get_shape(owner, 0)
				print("  cut ", id, " at ", hit.position.round(), " solid=", solid.size.round() if solid is BoxShape3D else solid.radius if "radius" in solid else solid.get_class())
		var short: float = Vector2(to.x, to.z).distance_to(way[-2]) if way.size() > 2 else 0.0
		print("way ", id, " points=", way.size(), " cuts=", blocked, " short=%.1f" % short)
		_expect(way.size() > 1 and short < 6.0, "the map finds no way to " + id)
	var point: String = game.session.quests.place(game.session.state.tracked)
	var spot: Transform3D = city.city.point(point)
	spot.origin -= spot.basis.z * 2.4
	spot.basis = spot.basis.rotated(Vector3.UP, PI + 0.2)
	city.player.place(spot)
	city.companion.snap()
	await create_timer(0.8).timeout
	await _shot("guide_person")
	city._interact()
	await create_timer(0.5).timeout
	_expect(city._dialogue._options.has_node("story"), "the story answer does not stand out")
	await _shot("guide_answer")
	await _press("ui_cancel")
	await create_timer(0.4).timeout
	game.session.state.stops = ["plaza", "lighthouse"]
	await _press("map")
	await create_timer(0.6).timeout
	var map: Node = city._screen
	_expect(map != null, "the map key does not open it")
	if map == null:
		return
	await _shot("guide_map")
	map._rows["place:lighthouse"].grab_focus()
	map.choose("place:lighthouse")
	await create_timer(0.7).timeout
	_expect(game.session.state.goal == "lighthouse" and map.map.route.size() > 5, "does not set the destination")
	await _shot("guide_map_goal")
	map.map.toggle_zoom()
	await _shot("guide_map_all")
	map.close()
	await create_timer(0.6).timeout
	await _shot("guide_goal")
	await _press("map")
	await create_timer(0.4).timeout
	city._screen.look_at_place("place:lighthouse")
	city._screen.ride()
	await create_timer(1.6).timeout
	_expect(city.player.global_position.distance_to(city.city.point("lighthouse").origin) < 9.0, "the map rickshaw does not travel")
	city.player.place(city.city.point("lighthouse"))
	await create_timer(0.6).timeout
	_expect(game.session.state.goal == "", "arriving does not clear the destination")
	game.saves = SaveRepository.new("user://test_play_guides%s_%d" % [_tag, Time.get_ticks_msec() % 100000])
	game.autosave()
	_expect(game.saves.summary("auto").is_empty() and city._badge.stage == "", "saves without permission")
	city.offer_autosave()
	await create_timer(0.4).timeout
	await _shot("guide_ask")
	await _press("ui_accept")
	await create_timer(0.3).timeout
	_expect(city._badge.stage == "saving", "does not say it is saving")
	await _shot("guide_saving", 5)
	await create_timer(1.0).timeout
	_expect(city._badge.stage == "done", "does not say it saved")
	await _shot("guide_saved", 5)
	_expect(game.saves.summary("auto").get("name", "") == "Noa", "there is no automatic save")


func _duel(_game: Node, main: Node, _city: Node) -> void:
	main.start_battle("tutorial", "first_beat")
	await _shot("battle_intro", 90)
	await create_timer(6.0).timeout
	await _shot("battle", 5)


func _finish(part: String) -> void:
	print("PART ", part, _tag, " errors=", _errors)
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
		print("FAIL ", message)


## Loaded at run time: naming UI classes here would compile them before the autoloads exist.
func _screen(id: String) -> Control:
	return load("res://src/presentation/ui/%s_screen.gd" % id).new()


## A whole duel from start to results and back to the street, with the AI playing both sides.
func _fight(game: Node, main: Node, city: Node) -> void:
	var before: Dictionary = game.session.state.to_dict()
	main.start_battle("tutorial", "")
	var battle: Node = main._current
	battle.autopilot = true
	battle.pace = 4.0
	var reports: Array = []
	battle.finished.connect(func(report): reports.append(report))
	var limit := Time.get_ticks_msec() + 35000
	while reports.is_empty() and Time.get_ticks_msec() < limit:
		await process_frame
	_expect(reports.size() == 1, "the duel never ends")
	if reports.is_empty():
		return
	print("duel won=", reports[0].won)
	await _shot("results", 40)
	var results: Array = main.find_children("*", "ResultsScreen", true, false)
	_expect(results.size() == 1, "the results do not appear")
	for i in 40:
		if main._current == city:
			break
		var press := InputEventAction.new()
		press.action = "ui_accept"
		press.pressed = i % 2 == 0
		Input.parse_input_event(press)
		await create_timer(0.15).timeout
	_expect(main._current == city and city.is_inside_tree(), "does not return to the city")
	_expect(game.session.state.to_dict() != before, "the duel leaves no trace in the save")
	await _shot("after_duel", 30)


## Quests played in the running game by walking to each point and pressing buttons.
## Usage: story <first> <last> as positions in data/quests.json; earlier quests count as done.
func _story(game: Node, main: Node, _city: Node) -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = game.catalog.quests.keys()
	var last := int(args[2])
	for id in ids.slice(0, int(args[1])):
		if game.catalog.quests[id].main or int(args[1]) >= 8:
			while not game.session.quests.is_done(id):
				game.session.quests.refresh()
				game.session.advance_quest(id)
	game.session.quests.refresh()
	Engine.time_scale = 6.0
	for id in ids.slice(int(args[1]), last + 1):
		_expect(game.session.quests.is_active(id), "does not activate " + id)
		await _quest(game, main, id)
	Engine.time_scale = 1.0
	# The duels took the city off the stage while it was still filling: everybody comes all the same.
	await _until_full(main._explore)
	await _shot("story_%s" % args[2])


func _quest(game: Node, main: Node, id: String) -> void:
	var limit: int = Time.get_ticks_msec() + 30000 + 8000 * game.catalog.quests[id].steps.size()
	var fights := 0
	while not game.session.quests.is_done(id) and Time.get_ticks_msec() < limit:
		var city: Node = main._explore
		if main._current != city:
			if not main._current.autopilot:
				fights += 1
				if fights > 1 and fights <= 8:
					limit += 12000 # a duel lost is asked for again: the errand is not stuck yet
				main._current.autopilot = true
				main._current.pace = 5.0
			await _press("ui_accept") # results screen
		elif city._busy:
			await _press("ui_accept")
		else:
			var step: Dictionary = game.session.quests.step(id)
			if step.is_empty():
				break
			var owed: Array = step.get("rivals", []).map(func(rival: String) -> int: return int(game.catalog.rivals[rival].bots[0].level))
			_gear_up(game, step if owed.is_empty() else {"min_level": owed.max()})
			for i in int(step.get("gears", 0)):
				game.session.collect_gear(i)
			for rival: String in step.get("rivals", []):
				# One street duel per errand is played for real; the others are taken as won.
				var count: Array = game.session.quests.progress(id)
				if count[1] - count[0] > 1 and game.session.state.wins.get(rival, 0) == 0:
					game.session.state.wins[rival] = 1
			if step.kind == "beat" and not game.session.quests.ready(id) and fights == 0:
				await _owed_duel_on_the_map(game, city, id)
			city.player.place(city.city.point(game.session.quests.place(id)))
			await create_timer(0.6).timeout
			await _press("interact")
	_expect(game.session.quests.is_done(id), "%s is never completed" % id)
	print("quest ", id, " duels=", fights)


## A duel owed waits where the rival stands, away from every named place: the guide and the map have to find it.
func _owed_duel_on_the_map(game: Node, city: Node, id: String) -> void:
	game.session.track_quest(id)
	city.player.place(city.city.point("plaza"))
	await create_timer(1.2).timeout
	await _press("map")
	await create_timer(1.2).timeout
	var map: Node = city._screen
	_expect(map != null and map._rows.has("quest:" + id), "the map does not show the duel owed by " + id)
	if map != null:
		map.choose("quest:" + id)
		await create_timer(0.6).timeout
		_expect(map.map.route.size() > 1, "the map finds no way to the duel owed by " + id)
		await _shot("owed_" + id)
		map.close()
		await create_timer(1.2).timeout


## Stands in for the street duels and shopping a player does between chapters.
func _gear_up(game: Node, step: Dictionary) -> void:
	var level := maxi(int(step.get("min_level", 1)), game.session.state.trainer.level)
	if level > game.session.state.trainer.level:
		game.session.state.trainer.level = level
		game.session.state.kokoro().level = mini(15, level)
		var family: String = {1: "tsubame", 2: "shirasagi", 3: "kitsune"}[Catalog.shop_tier(level)]
		for slot in Catalog.SLOTS:
			game.session.equip(game.session.state.add_part("%s_%s" % [family, slot], clampi(level / 2, 1, 8)).uid)
	for slot in Catalog.SLOTS:
		game.session.state.equipped_part(slot).damage = 0


func _press(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame


## Steady frame times of each battle stage with vsync off. Run this part alone.
func _stages(game: Node, main: Node, _city: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	main.remove_child(main._explore)
	var seen := {}
	for id in game.catalog.rivals:
		var kind: String = load("res://src/presentation/battle/battle_arena.gd").kind_for(id)
		if kind in seen:
			continue
		seen[kind] = true
		var battle: Node = load("res://src/presentation/battle/battle_scene.gd").new()
		root.add_child(battle)
		battle.autopilot = true
		battle.start(id, 3)
		await create_timer(3.0).timeout
		var start := Time.get_ticks_usec()
		var gpu := 0.0
		for i in 150:
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		print("perf ", id, " ", kind, " frame_ms=%.1f gpu_ms=%.1f" % [(Time.get_ticks_usec() - start) / 150000.0, gpu / 150.0])
		battle.queue_free()
		await process_frame


## Loading another save from the pause menu must replace the world and the player.
func _reload(game: Node, main: Node, city: Node) -> void:
	city._open_pause()
	await create_timer(0.3).timeout
	game.session.state.position = [city.city.point("lighthouse").origin.x, city.city.point("lighthouse").origin.y, city.city.point("lighthouse").origin.z]
	game.session.state.has_position = true
	game.session = GameSession.new(game.catalog, GameState.from_dict(game.session.state.to_dict()))
	city._screen.emit_signal("action", "loaded")
	await create_timer(6.0).timeout
	_expect(not is_instance_valid(city), "the previous city is still alive")
	_expect(is_instance_valid(main._explore) and main._explore.is_inside_tree(), "there is no new city")
	_expect(main._explore.player.enabled, "the player is stuck after loading")
	_expect(main._explore.player.global_position.distance_to(main._explore.city.point("lighthouse").origin) < 3.0, "ignores the saved position")
	var player: Node = main._explore.player
	var settings: GDScript = load("res://src/presentation/ui/ui_settings.gd")
	settings.value("camera_speed")
	settings._values["camera_speed"] = 200
	var before: float = player.yaw
	player._look(Vector2(0.1, 0.0))
	_expect(is_equal_approx(before - player.yaw, 0.2), "camera speed is not applied")
	settings._values["invert_y"] = true
	var pitch: float = player._pitch
	player._look(Vector2(0.0, 0.05))
	_expect(player._pitch > pitch, "does not invert the vertical axis")


## Frame times with vsync off. Run this part alone.
## Film strips of the player and the robot moving, seen from the side, to judge the animation.
func _moves(_game: Node, _main: Node, city: Node) -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 34
	city.hud.visible = false
	for strip: Array in [["jump", [], 0.0], ["run_jump", ["move_forward", "run"], 0.7], ["land_jump", [], 0.0], ["walk", ["move_forward"], 0.7], ["run", ["move_forward", "run"], 0.7], ["stop", ["move_forward", "run"], 0.7]]:
		city.player.place(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(20, 0.1, 5.4)))
		city.companion.snap()
		city.companion.visible = false
		camera.make_current()
		await create_timer(0.4).timeout
		var ground: float = city.player.global_position.y
		for key: String in strip[1]:
			Input.action_press(key)
		await create_timer(maxf(strip[2], 0.05)).timeout
		if "jump" in strip[0]:
			Input.action_press("jump")
		if "land" in strip[0]:
			await create_timer(0.74).timeout
		Engine.time_scale = 0.4
		if strip[0] == "stop":
			for key: String in strip[1]:
				Input.action_release(key)
		var sheet := Image.create(1920, 960, false, Image.FORMAT_RGBA8)
		var peak := 0.0
		for i in 12:
			var at: Vector3 = city.player._shown
			peak = maxf(peak, at.y - ground)
			camera.look_at_from_position(Vector3(at.x - 0.6, ground + 1.3, at.z - 6.0), Vector3(at.x - 0.6, ground + 1.1, at.z))
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			frame.convert(Image.FORMAT_RGBA8)
			frame.resize(853, 480)
			sheet.blit_rect(frame, Rect2i(266, 0, 320, 480), Vector2i(i % 6 * 320, i / 6 * 480))
			await create_timer(0.055 if "jump" in strip[0] else 0.02).timeout
		Engine.time_scale = 1.0
		sheet.save_png("res://artifacts/play_moves_%s.png" % strip[0])
		print(strip[0], " height=%.2f" % peak)
		for key in ["move_forward", "run", "jump"]:
			Input.action_release(key)
	city.companion.visible = true
	camera.queue_free()


## The plaza with everybody in place, from the heights of the reference pictures.
func _crowd(_game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 60
	for view: Array in [["crowd_ring", Vector3(38, 5.5, 56), Vector3(38, 0.8, 41)], ["crowd_seats", Vector3(33, 2.2, 50), Vector3(29.4, 0.9, 56)], ["crowd_bench", Vector3(33, 1.8, 49), Vector3(28, 0.8, 47)], ["crowd_stadium", Vector3(97, 3.5, 5), Vector3(82, 1.5, -9)]]:
		city.player.place(Transform3D(Basis.IDENTITY, view[1] * Vector3(1, 0, 1) + Vector3(0, 0.1, 0)))
		camera.look_at_from_position(view[1], view[2])
		camera.make_current()
		await _shot(view[0])
	camera.queue_free()


## Everybody seated, on one sheet per kind of seat: outfits seen from the front, side and back.
func _seated(_game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 38
	var people: Array = city.get_children().filter(func(n: Node) -> bool: return n is Npc and n.model.anim in HumanModel.SEATS)
	print("sentados=", people.size())
	var standing: Array = city.get_children().filter(func(n: Node) -> bool: return n is Npc and n not in people)
	for one: Npc in people:
		for other: Npc in people + standing:
			if other != one and other.global_position.distance_to(one.global_position + one.global_basis * Vector3(0, 0, -0.15)) < 0.5:
				_expect(false, "%s encima de alguien sentado en %s" % [other.model.anim, one.global_position.round()])
	var sorts := {}
	for one: Npc in people:
		var body: HumanModel = one.model
		body.snap(body.anim, 1.0)
		var size: float = body.joints.rig.scale.y
		var hips: float = body.joints.hips.global_position.y - one.global_position.y
		_expect(absf(hips - HumanModel.SEATS[body.anim] - 0.095 * size) < 0.03, "cadera fuera del asiento: %.2f" % hips)
		var sole: float = (body.joints.shin_r.global_transform * Vector3(0, -0.42, 0)).y - one.global_position.y
		_expect(sole > -0.03 and sole < 0.12, "pies a %.2f del piso" % sole)
		sorts.get_or_add("%s_%s" % [body.anim, body.outfit], one)
	print("atuendos=", sorts.keys())
	var names := sorts.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _seat_rank(a) < _seat_rank(b))
	var sheets := ceili(names.size() / 4.0)
	for sheet in sheets:
		var page := Image.create_empty(1920, 1280, false, Image.FORMAT_RGB8)
		for i in mini(4, names.size() - sheet * 4):
			var one: Npc = sorts[names[sheet * 4 + i]]
			city.player.place(Transform3D(Basis.IDENTITY, one.global_position + Vector3(0, 0.1, 9)))
			for other: Npc in people:
				other.global_position.y += 0.0 if other == one else 200.0
			for n in 3:
				var out: Vector3 = one.global_basis * [Vector3(0.7, 0.5, -1.9), Vector3(2.0, 0.15, 0), Vector3(-0.7, 0.75, 1.9)][n]
				camera.look_at_from_position(one.global_position + Vector3(0, 0.6, 0) + out, one.global_position + Vector3(0, 0.55, 0))
				camera.make_current()
				for f in 6:
					await process_frame
				await RenderingServer.frame_post_draw
				var shot := root.get_texture().get_image()
				var side := mini(shot.get_width(), shot.get_height())
				shot = shot.get_region(Rect2i((shot.get_width() - side) / 2, 0, side, side))
				shot.convert(Image.FORMAT_RGB8)
				shot.resize(640, 640)
				page.blit_rect(shot.get_region(Rect2i(160, 0, 320, 640)), Rect2i(0, 0, 320, 640), Vector2i((i % 2) * 960 + n * 320, (i / 2) * 640))
			for other: Npc in people:
				other.global_position.y -= 0.0 if other == one else 200.0
		page.save_png("res://artifacts/play_seated_%d%s.png" % [sheet, _tag])
	camera.queue_free()


## Benches, skirts and long coats first: they are the hard ones.
func _seat_rank(sort: String) -> int:
	return int(not sort.begins_with("sit")) + 2 * int(not (sort.contains("skirt") or sort.contains("haori")))


func _until_full(city: Node) -> void:
	var limit := Time.get_ticks_msec() + 60000 # a good half minute alone, longer beside other work
	while not city.street_full and Time.get_ticks_msec() < limit:
		await process_frame
	_expect(city.street_full, "the street never filled up")
	print("people=", city.get_children().filter(func(n: Node) -> bool: return n.get("npc_name") != null).size())


## Arguments that name a place: sizes, the language and the levers of `profile` are not one.
func _points() -> Array:
	return Array(OS.get_cmdline_user_args().slice(1)).filter(func(arg: String) -> bool:
		return arg not in ["es", "shots", "census", "smooth"] and not arg.begins_with("+") and not arg.begins_with("-") and not (arg.split("x").size() == 2 and arg.split("x")[0].is_valid_int()))


## What each part of the picture costs: the same view is timed with one lever pulled at a time, in one run.
## tools/shot.sh res://tools/playthrough.gd -- profile [spawn ramen]
func _profile(_game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var suns := root.find_children("*", "DirectionalLight3D", true, false)
	var airs := root.find_children("*", "WorldEnvironment", true, false)
	var mirrors := root.find_children("*", "SubViewport", true, false)
	var drawn := {}
	for view: SubViewport in mirrors:
		drawn[view] = view.render_target_update_mode
	var props: Array[GeometryInstance3D] = []
	var props_cast := {}
	var casters: Array[GeometryInstance3D] = []
	for node: GeometryInstance3D in city.find_children("*", "GeometryInstance3D", true, false):
		var top: Node = node
		while top.get_parent() != city:
			top = top.get_parent()
		if top == city.city and String(node.name).begins_with("Caster"):
			casters.append(node)
		elif top == city.city and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			props.append(node)
			props_cast[node] = node.cast_shadow
	var msaa := root.msaa_3d
	var levers := {
		"base": func(_on: bool) -> void: pass,
		"smooth": func(on: bool) -> void: root.scaling_3d_scale = clampf(sqrt(UiSettings.SMOOTH_PIXELS / (float(root.size.x) * root.size.y)), 0.4, 1.0) if on else 1.0,
		"msaa0": func(on: bool) -> void: root.msaa_3d = Viewport.MSAA_DISABLED if on else msaa,
		"msaa4": func(on: bool) -> void: root.msaa_3d = Viewport.MSAA_4X if on else msaa,
		"noshadow": func(on: bool) -> void:
			for sun: DirectionalLight3D in suns:
				sun.shadow_enabled = not on,
		"noprops": func(on: bool) -> void:
			for node: GeometryInstance3D in props:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else props_cast[node],
		"nocaster": func(on: bool) -> void:
			for node: GeometryInstance3D in casters:
				node.visible = not on,
		"nocast": func(on: bool) -> void: _cast_off(city, on, []),
		"nohull": func(on: bool) -> void: _hull_off(city, on, 0.0),
		"nocrowd": func(on: bool) -> void: _cast_off(city, on, [city.player, city.companion]),
		"still": func(on: bool) -> void: # the control for `nocast`: people frozen, shadows kept
			for person: Node in city.get_children():
				if person != city.city and person is Node3D:
					person.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT,
		"noglow": func(on: bool) -> void:
			for air: WorldEnvironment in airs:
				air.environment.glow_enabled = not on,
		"nofog": func(on: bool) -> void:
			for air: WorldEnvironment in airs:
				air.environment.fog_enabled = not on,
		"nomirror": func(on: bool) -> void:
			for view: SubViewport in mirrors:
				view.get_parent().set_process(not on)
				view.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else drawn[view],
		"unshaded": func(on: bool) -> void: root.debug_draw = Viewport.DEBUG_DRAW_UNSHADED if on else Viewport.DEBUG_DRAW_DISABLED,
	}
	var casting := {} # triangles each family of nodes sends to the shadow maps
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not node.is_visible_in_tree():
			continue
		var faces := 0
		if node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh:
			faces = node.multimesh.mesh.get_faces().size() / 3 * node.multimesh.visible_instance_count if node.multimesh.visible_instance_count >= 0 else node.multimesh.mesh.get_faces().size() / 3 * node.multimesh.instance_count
		elif node is MeshInstance3D and node.mesh:
			faces = node.mesh.get_faces().size() / 3
		var top: Node = node # the branch of the scene it hangs from says what it is
		while top.get_parent() != null and top.get_parent() != city and top.get_parent() != city.city and top.get_parent() != root:
			top = top.get_parent()
		var script: Script = top.get_script()
		var family := (String(top.get_parent().name) + "/" + (script.resource_path.get_file().get_basename() if script else String(top.name))).rstrip("0123456789_-@")
		if top == node:
			family = String(node.name).rstrip("0123456789_-@")
		casting[family] = casting.get(family, Vector2i.ZERO) + Vector2i(faces, 1)
	var families := casting.keys()
	families.sort_custom(func(a: String, b: String) -> bool: return casting[a].x > casting[b].x)
	for family: String in families.slice(0, 14):
		print("casting ", family, " tris=", casting[family].x, " nodes=", casting[family].y)
	var kept := Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return arg.begins_with("+") or arg.begins_with("-"))
	for lever: String in kept: # `+nocast` stays pulled for the whole run; `-nohull -msaa0` names the ones to time
		if lever.begins_with("+"):
			levers[lever.substr(1)].call(true)
	var asked := _points()
	for point: String in asked if not asked.is_empty() else ["spawn", "ramen"]:
		city.player.place(city.city.point(point))
		await create_timer(0.8).timeout
		for lever: String in (levers.keys() if kept.is_empty() else Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return arg.begins_with("-")).map(func(arg: String) -> String: return arg.substr(1))) + ["base"]:
			levers[lever].call(true)
			await create_timer(0.4).timeout
			var start := Time.get_ticks_usec()
			var gpu := 0.0
			for i in 90:
				await process_frame
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
			print("profile ", point, " ", lever, " frame_ms=%.1f gpu_ms=%.1f draws=%d prims=%d" % [(Time.get_ticks_usec() - start) / 90000.0, gpu / 90.0,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
			if "shots" in OS.get_cmdline_user_args(): # the same view with and without, to tell whether the eye can
				root.get_texture().get_image().save_png("res://artifacts/prof_%s_%s.png" % [point, lever])
			levers[lever].call(false)
		if "census" in OS.get_cmdline_user_args():
			await _census(city, point)


## Hides each family of the town in turn and prints what the frame loses with it, heaviest first.
func _census(city: Node, point: String) -> void:
	var families := {}
	for branch: Node in city.city.get_children() + city.get_children():
		if branch != city.city and branch is Node3D and branch.visible:
			var script: Script = branch.get_script()
			var family := script.resource_path.get_file().get_basename() if script else String(branch.name).rstrip("0123456789_-@")
			families[family] = families.get(family, []) + [branch]
	var whole := await _cost()
	var rows: Array = []
	for family: String in families:
		for branch: Node3D in families[family]:
			branch.visible = false
		var left := await _cost()
		for branch: Node3D in families[family]:
			branch.visible = true
		rows.append([whole.x - left.x, family, whole.y - left.y, whole.z - left.z, families[family].size()])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	for row: Array in rows.slice(0, 24):
		print("census %s %s gpu_ms=%.2f prims=%d draws=%d nodes=%d" % [point, row[1], row[0], row[2], row[3], row[4]])


## Frame time on the card, triangles and draws, averaged over a short while.
func _cost() -> Vector3:
	for i in 4:
		await process_frame
	var gpu := 0.0
	for i in 30:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	return Vector3(gpu / 30.0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


## Takes the ink line off whoever stands further than `beyond` metres from the camera.
func _hull_off(city: Node, on: bool, beyond: float) -> void:
	var eye := root.get_camera_3d().global_position
	for person: Node in city.get_children():
		if not (person is Npc or person is Cyclist):
			continue
		for part: MeshInstance3D in person.find_children("*", "MeshInstance3D", true, false):
			var mat := part.get_surface_override_material(0) if part.mesh and part.mesh.get_surface_count() > 0 else null
			if on and mat is ShaderMaterial and mat.next_pass and person.global_position.distance_to(eye) > beyond:
				var bare: ShaderMaterial = mat.duplicate()
				bare.next_pass = null
				part.set_meta("inked", mat)
				part.set_surface_override_material(0, bare)
			elif not on and part.has_meta("inked"):
				part.set_surface_override_material(0, part.get_meta("inked"))
				part.remove_meta("inked")


## Takes the shadows of whoever walks or stands in the street now, but for `spared`; the street fills as the player moves.
func _cast_off(city: Node, on: bool, spared: Array) -> void:
	for person: Node in city.get_children():
		if person == city.city or person in spared or not person is Node3D:
			continue
		person.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT # or they would switch it back
		for node: GeometryInstance3D in person.find_children("*", "GeometryInstance3D", true, false):
			if on and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				node.set_meta("cast", node.cast_shadow)
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif not on and node.has_meta("cast"):
				node.cast_shadow = node.get_meta("cast")
				node.remove_meta("cast")


func _perf(_game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if "smooth" in OS.get_cmdline_user_args(): # the picture a new player gets, whatever this machine has saved
		UiSettings.value("sharp")
		UiSettings._values["sharp"] = false
		UiSettings.fit_detail()
	var asked := _points()
	for point: String in asked if not asked.is_empty() else ["spawn", "plaza", "stadium", "ramen", "shrine"]:
		city.player.place(city.city.point(point))
		await create_timer(0.8).timeout
		var start := Time.get_ticks_usec()
		var gpu := 0.0
		var worst := 0
		for i in 120:
			var before := Time.get_ticks_usec()
			await process_frame
			worst = maxi(worst, Time.get_ticks_usec() - before)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		print("perf ", point, " size=%dx%d scale=%.2f msaa=%dx" % [root.size.x, root.size.y, root.scaling_3d_scale, 1 << root.msaa_3d], " frame_ms=%.1f gpu_ms=%.1f" % [(Time.get_ticks_usec() - start) / 120000.0, gpu / 120.0],
			" worst_ms=%.1f" % (worst / 1000.0), " process_ms=%.1f physics_ms=%.1f" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000])
