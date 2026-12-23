extends SceneTree
## Plays scripted duels and saves pictures in artifacts/battle_*.png.
##   tools/shot.sh res://tools/preview_battle.gd            1v1 cup fight and a 3v3
##   tools/shot.sh res://tools/preview_battle.gd -- edges   every skill, lost allies, lost player, broken arms, surrender
##   tools/shot.sh res://tools/preview_battle.gd -- arenas  one still of each stage
##   tools/shot.sh res://tools/preview_battle.gd -- shrine  a team duel on the hardest background for red robots
##   tools/shot.sh res://tools/preview_battle.gd -- motion  one strong cut and the crowd, frame by frame
##   tools/shot.sh res://tools/preview_battle.gd -- fx      one still of each element
##   tools/shot.sh res://tools/preview_battle.gd -- english command menu and part choice in English

const LOOK := {"skin": "f0c8a0", "hair": "puntas", "hair_color": "2b2f45", "top": "campera", "top_color": "e2543b",
	"bottom_color": "34405c", "shoes_color": "f6ead2", "hat": "ninguno", "accessory": "mochila"}
const LIMIT := 120.0

var _game: Node
var _scene: Node3D
var _tag := ""
var _taken := {}
var _phase := "boot"
var _shots := true
var _failures := 0


func _initialize() -> void:
	_run()
	await create_timer(LIMIT).timeout
	printerr("TIMEOUT in phase: ", _phase)
	quit(1)


func _run() -> void:
	await process_frame
	_game = root.get_node("Game")
	TranslationServer.set_locale("es")
	var args := OS.get_cmdline_user_args()
	match args[0] if args.size() > 0 else "":
		"edges":
			await _edges()
		"arenas":
			await _arenas()
		"fx":
			await _elements()
		"english":
			await _english()
		"shrine":
			await _duel("silentes_santuario", "shrine", 5, "kamado", 8.0)
		"motion":
			await _motion()
		_:
			await _duel("copa_1", "cup", 7, "tsubame")
			await _duel("silentes_muelle", "team", 5, "tsubame")
	print("done failures=", _failures)
	quit(1 if _failures else 0)


func _new_game(starter: String) -> void:
	_game.start_new("Haru", LOOK, "brasa", starter)


func _make_scene(pace: float) -> Node3D:
	_scene = load("res://src/presentation/battle/battle_scene.gd").new()
	_scene.pace = pace
	root.add_child(_scene)
	_scene.moment.connect(_on_moment)
	return _scene


func _duel(rival: String, tag: String, seed_value: int, starter: String, pace := 3.4) -> void:
	_phase = rival
	_tag = tag
	_taken.clear()
	_new_game(starter)
	# A stronger robot shortens the film.
	for slot in Catalog.SLOTS:
		_game.session.state.equipped_part(slot).level = 10
	_game.session.state.kokoro().level = 14
	var scene := _make_scene(pace)
	var reports := []
	scene.finished.connect(func(report: Dictionary) -> void: reports.append(report))
	scene.start(rival, seed_value)
	while reports.is_empty():
		await process_frame
	print(rival, " won=", reports[0].won, " xp=", reports[0].xp, " player turns=", _taken.get("turns", 0))
	scene.queue_free()
	await process_frame


func _on_moment(id: String) -> void:
	if not _shots:
		return
	if id == "command":
		_taken.turns = _taken.get("turns", 0) + 1
		_drive(_taken.turns)
	elif id in ["intro", "impact", "break", "fall", "victory", "defeat", "support"] and _taken.get(id, 0) < 2:
		_taken[id] = _taken.get(id, 0) + 1
		var name := id if _taken[id] == 1 else id + "_2"
		if id == "intro":
			await create_timer(0.8).timeout
		await _save(name)


## Sends real input actions, so the focus flow is part of the test.
func _drive(turn: int) -> void:
	await create_timer(0.3).timeout
	if turn == 1:
		await _save("command")
		# Into the target or part choice, back out, and in again.
		await _press("ui_accept")
		await create_timer(0.3).timeout
		await _press("ui_cancel")
	elif turn == 2:
		await _press("ui_down")
		await _press("ui_down")
	await _press("ui_accept")
	await create_timer(0.35).timeout
	if turn == 1 and _tag == "team":
		await _save("targets")
		await _press("ui_accept")
		await create_timer(0.35).timeout
	if turn == 1:
		await _press("ui_left")
		await create_timer(0.35).timeout
		await _save("parts")
	var tries := 0
	while is_instance_valid(_scene) and _scene.ui.choosing:
		tries += 1
		if tries % 4 == 0:
			await _press("ui_down") # that order costs more cuerda than there is
		await _press("ui_accept")
		await create_timer(0.2).timeout


func _press(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/battle_%s_%s.png" % [_tag, name])


func _await_choice(scene: Node3D) -> void:
	while scene.ui == null or not scene.ui.choosing:
		await process_frame
	await process_frame


func _english() -> void:
	_tag = "english"
	_shots = false
	TranslationServer.set_locale("en")
	_new_game("kamado")
	_game.session.state.kokoro().level = 10
	var scene := _make_scene(4.0)
	scene.start("calle_01", 3)
	await create_timer(0.6).timeout
	await _save("intro")
	await _await_choice(scene)
	await create_timer(0.5).timeout
	await _save("command")
	await _press("ui_accept")
	await create_timer(0.5).timeout
	await _save("parts")
	_shots = true
	_taken = {"turns": 1}
	_drive(3)
	while not _taken.has("victory") and not _taken.has("defeat"):
		await process_frame
	await create_timer(0.3).timeout


# --- Edge cases ---

func _edges() -> void:
	_shots = false
	await _every_skill()
	await _lost("dead allies", [1, 2])
	await _lost("dead player", [0])
	await _broken_arms()
	await _surrender()
	await _back_and_fast()


func _check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		_failures += 1


func _bot(kokoro: String, family := "tsubame", level := 12) -> Dictionary:
	var families := {}
	for slot in Catalog.SLOTS:
		families[slot] = family
	return GameSession.bot_loadout({"families": families, "kokoro": kokoro}, "Vector", level)


func _stage(rival: String, mine: Array, theirs: Array) -> Node3D:
	_new_game("tsubame")
	var scene := _make_scene(40.0)
	scene.battle = Battle.new(_game.catalog, mine, theirs, 3)
	scene.build_stage(rival)
	return scene


## Performs each action of each kokoro and family through the real playback.
func _every_skill() -> void:
	const FAMILIES: Array[String] = ["tsubame", "kamado", "hanabi", "shirasagi", "komainu", "kitsune", "namazu", "silente"]
	var played := 0
	var rounds := 0
	for kokoro: String in _game.catalog.kokoros:
		_phase = "skills " + kokoro
		var scene := _stage("gatos", [_bot(kokoro, FAMILIES[rounds % 8]), _bot("roca"), _bot("eco")], [_bot("roca", "kamado"), _bot("roca", "komainu"), _bot("roca", "kamado")])
		rounds += 1
		var actor: Fighter = scene.battle.fighters[0]
		for id: String in ["arm_r", "arm_l", "head", "skill_0", "skill_1", "skill_2", "wind"]:
			for fighter: Fighter in scene.battle.fighters:
				fighter.cuerda = 5
				for slot in Catalog.SLOTS:
					fighter.parts[slot].hp = maxi(fighter.parts[slot].max_hp / 2, 1)
			actor.cuerda = 6
			actor.parts.legs.hp = 0
			for battler: Node3D in scene.battlers:
				battler.fallen = false
				battler.sync()
			var events: Array[Dictionary] = scene.battle.perform(actor, id, scene.battle.living(1)[0], "arm_r")
			if events.is_empty():
				_check(false, "%s %s returned no events" % [kokoro, id])
				continue
			await scene.play_events(events)
			for battler: Node3D in scene.battlers:
				if battler.cuerda != battler.fighter.cuerda:
					_check(false, "%s %s: shown cuerda differs" % [kokoro, id])
				for slot in Catalog.SLOTS:
					if battler.hp[slot] != battler.fighter.parts[slot].hp:
						_check(false, "%s %s: shown hp differs in %s" % [kokoro, id, slot])
			played += 1
		scene.queue_free()
		await process_frame
	_check(played == rounds * 7, "every action plays (%d)" % played)


func _lost(title: String, dead: Array) -> void:
	_phase = title
	_new_game("tsubame")
	var battle: Battle = _game.session.create_battle("gatos", 4)
	for id: int in dead:
		battle.fighters[id].parts.torso.hp = 0
	var scene := _make_scene(40.0)
	scene.autopilot = 0 not in dead
	var reports := []
	scene.finished.connect(func(report: Dictionary) -> void: reports.append(report))
	scene.begin("gatos", battle, 4)
	while reports.is_empty():
		await process_frame
	await create_timer(0.2).timeout
	_check(reports.size() == 1 and battle.is_over(), "%s: finished once, winner %d" % [title, battle.winner()])
	scene.queue_free()
	await process_frame


func _broken_arms() -> void:
	_phase = "broken arms"
	_new_game("tsubame")
	var battle: Battle = _game.session.create_battle("calle_01", 4)
	var me := battle.fighters[0]
	for slot in ["arm_r", "arm_l", "head"]:
		me.parts[slot].hp = 0
	me.cuerda = 0
	me.next_time = 0.0
	var scene := _make_scene(20.0)
	scene.begin("calle_01", battle, 4)
	await _await_choice(scene)
	var focus: Variant = root.gui_get_focus_owner()
	_check(focus != null and focus.action.id == "ram", "an unarmed robot can still ram and it has focus")
	await _press("ui_accept")
	await create_timer(0.5).timeout
	await _press("ui_accept")
	await create_timer(1.0).timeout
	_check(me.next_time > 0.0, "ramming spent the turn")
	scene.queue_free()
	await process_frame


func _surrender() -> void:
	_phase = "surrender"
	_new_game("tsubame")
	var scene := _make_scene(20.0)
	var reports := []
	scene.finished.connect(func(report: Dictionary) -> void: reports.append(report))
	scene.start("calle_02", 9)
	await _await_choice(scene)
	await _press("ui_up")
	var focus: Variant = root.gui_get_focus_owner()
	_check(focus != null and focus.action.id == "surrender", "surrender is offered in the street")
	await _press("ui_accept")
	await _press("ui_down")
	await _press("ui_accept")
	while reports.is_empty():
		await process_frame
	_check(not reports[0].won, "surrender counts as a defeat")
	scene.queue_free()
	await process_frame


func _back_and_fast() -> void:
	_phase = "back and fast"
	_new_game("tsubame")
	var scene := _make_scene(20.0)
	scene.start("calle_01", 9)
	await _await_choice(scene)
	await _press("ui_down")
	var focus: Variant = root.gui_get_focus_owner()
	var before: String = focus.action.id
	await _press("ui_accept")
	await _press("ui_cancel")
	focus = root.gui_get_focus_owner()
	_check(focus is Button and focus.get("action") != null and focus.action.id == before, "cancel returns to the same action")
	await _press("tab_right")
	_check(scene.fast, "tab_right turns fast pace on")
	await _press("tab_right")
	_check(not scene.fast, "tab_right turns it off")
	scene.queue_free()
	await process_frame


# --- Stills ---

func _arenas() -> void:
	_tag = "arena"
	_shots = false
	for item: Array in [["copa_1", "stadium"], ["silentes_muelle", "dock"], ["silentes_santuario", "shrine"], ["faro", "lighthouse"], ["calle_03", "plaza"]]:
		_phase = item[1]
		_new_game("tsubame")
		var scene := _make_scene(1.0)
		scene.battle = _game.session.create_battle(item[0], 1)
		scene.build_stage(item[0])
		scene.camera.frame(Vector3(4.4, 2.3, 6.4), Vector3(-0.4, 1.3, -2.0), 52, true)
		await create_timer(0.7).timeout
		print(item[1], " draws=", root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), " fps=", Engine.get_frames_per_second())
		await _save(item[1])
		scene.queue_free()
		await process_frame


func _elements() -> void:
	_tag = "fx"
	_shots = false
	var scene := _stage("copa_1", [_bot("campana", "kamado")], [_bot("roca", "shirasagi")])
	scene.pace = 1.0
	var me: Node3D = scene.battlers[0]
	var foe: Node3D = scene.battlers[1]
	scene._frame_impact(foe, me.home)
	me.position = foe.home + Vector3(0, 0, 0.92)
	for element: String in ["golpe", "corte", "disparo", "chispa"]:
		me.play("melee")
		await create_timer(0.38).timeout
		scene.fx.impact(element, foe.spot("torso"), true, Vector3.FORWARD)
		foe.play("hit")
		await create_timer(0.12).timeout
		await _save(element)
		await create_timer(0.6).timeout
	me.position = me.home
	scene._frame_shot(me, foe)
	scene.fx.tracers(me.spot("arm_r"), foe.spot("torso"), 0.4)
	await create_timer(0.16).timeout
	await _save("tracers")
	await create_timer(0.4).timeout
	scene.fx.shatter(foe.spot("arm_r"), [Color("f2f4fa"), Color("7cc4ea")], Vector3.FORWARD)
	foe.set_broken("arm_r", true)
	scene._frame_impact(foe, me.home)
	await create_timer(0.25).timeout
	await _save("shatter")
	scene.fx.set_dome(foe, true)
	foe.play("guard")
	await create_timer(0.8).timeout
	await _save("guard")
	scene.camera.frame(me.home + Vector3(1.35, 0.95, 1.5), me.home + Vector3(0, 0.6, 0), 42, true)
	me.play("wind")
	scene.fx.winding(me, 1.15)
	await create_timer(0.55).timeout
	await _save("wind")
	# Command view with our own guard up: the dome sits right against the lens.
	me.play("guard")
	scene.fx.set_dome(me, true)
	scene.camera.frame(me.home + Vector3(0.75, 1.15, 1.75), foe.home + Vector3(0, 0.5, 0), 46, true)
	await create_timer(0.8).timeout
	await _save("guard_near")


func _motion() -> void:
	_tag = "motion"
	_shots = false
	var scene := _stage("copa_1", [_bot("campana", "tsubame")], [_bot("roca", "kamado")])
	scene.pace = 1.0
	var me: Node3D = scene.battlers[0]
	var foe: Node3D = scene.battlers[1]
	scene._frame_impact(foe, me.home)
	me.position = foe.home + Vector3(0, 0, 0.92)
	await create_timer(0.5).timeout
	scene.fx.impact("corte", foe.spot("torso"), true, Vector3.FORWARD)
	scene.fx.speed_lines(foe.spot("torso"), 1.0, 0.3)
	# Saving is slow, so the clock is stepped by hand between stills.
	scene.set_process(false)
	for i in 6:
		await _save(str(i))
		scene.fx.tick(0.05)
		scene.arena.tick(0.05)
	scene.set_process(true)
