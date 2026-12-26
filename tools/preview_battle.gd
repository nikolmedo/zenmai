extends SceneTree
## Plays scripted duels and saves pictures in artifacts/battle_*.png.
##   tools/shot.sh res://tools/preview_battle.gd            1v1 cup fight and a 3v3
##   tools/shot.sh res://tools/preview_battle.gd -- edges   every skill, lost allies, lost player, broken arms, surrender
##   tools/shot.sh res://tools/preview_battle.gd -- arenas  one still of each stage
##   tools/shot.sh res://tools/preview_battle.gd -- stadium every framing of a cup duel, to check the score screen against its edges
##   tools/shot.sh res://tools/preview_battle.gd -- shrine  a team duel on the hardest background for red robots
##   tools/shot.sh res://tools/preview_battle.gd -- motion  one strong cut and the crowd, frame by frame
##   tools/shot.sh res://tools/preview_battle.gd -- fx      one still of each element
##   tools/shot.sh res://tools/preview_battle.gd -- spanish command menu and part choice in Spanish
##   tools/shot.sh res://tools/preview_battle.gd -- orders [es] [2880x1920]   first orders of a street, a team and every cup duel

const LOOK := {"skin": "f0c8a0", "hair": "spiky", "hair_color": "2b2f45", "top": "jacket", "top_color": "e2543b",
	"bottom_color": "34405c", "shoes_color": "f6ead2", "hat": "none", "accessory": "backpack"}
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
	TranslationServer.set_locale("en")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var args := OS.get_cmdline_user_args()
	match args[0] if args.size() > 0 else "":
		"edges":
			await _edges()
		"arenas":
			await _arenas()
		"stadium":
			await _stadium_framings()
		"fx":
			await _elements()
		"spanish":
			await _spanish()
		"shrine":
			await _duel("silents_shrine", "shrine", 5, "kamado", 8.0)
		"duel": # duel <rival> [locale]: any duel of the story, saved under the name of the rival
			if args.size() > 2:
				TranslationServer.set_locale(args[2])
			await _duel(args[1], args[1], 5, "kamado", 8.0)
		"orders":
			await _orders(args.slice(1))
		"motion":
			await _motion()
		"poses":
			await _poses(args.slice(1))
		_:
			await _duel("cup_1", "cup", 7, "tsubame")
			await _duel("silents_pier", "team", 5, "tsubame")
	print("done failures=", _failures)
	quit(1 if _failures else 0)


func _new_game(starter: String) -> void:
	_game.start_new("Haru", LOOK, "ember", starter)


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
	elif id in ["intro", "impact", "break", "fall", "victory", "defeat", "support", "change"] and _taken.get(id, 0) < (6 if id == "impact" and _game.session.catalog.rivals[_phase].team else 2):
		_taken[id] = _taken.get(id, 0) + 1
		var name := id if _taken[id] == 1 else "%s_%d" % [id, _taken[id]]
		if id == "intro":
			await create_timer(0.8).timeout
		elif id == "change":
			await create_timer(0.05).timeout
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
			await _press("ui_down") # that order costs more winding than there is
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


## Each still reports the cost of its own frame; draws and prims are exact, gpu time is noisy while others render.
func _save(name: String) -> void:
	var view := root.get_viewport_rid()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/battle_%s_%s.png" % [_tag, name])
	print(_tag, "_", name, " draws=", root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		" prims=", root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		" gpu_ms=", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(view), 0.1))


func _await_choice(scene: Node3D) -> void:
	while scene.ui == null or not scene.ui.choosing:
		await process_frame
	await process_frame


func _spanish() -> void:
	_tag = "spanish"
	_shots = false
	TranslationServer.set_locale("es")
	_new_game("kamado")
	_game.session.state.kokoro().level = 10
	var scene := _make_scene(4.0)
	scene.start("street_01", 3)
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
	scene.queue_free()
	await process_frame
	for item: Array in [["cup_1", "spanish_cup"], ["silents_pier", "spanish_team"]]:
		_tag = item[1]
		_shots = false
		_new_game("tsubame")
		var next := _make_scene(4.0)
		next.start(item[0], 7)
		await _await_choice(next)
		await create_timer(0.8).timeout
		await _save("command")
		await _press("ui_accept")
		await create_timer(0.6).timeout
		await _save("choice")
		next.queue_free()
		await process_frame


func _orders(args: PackedStringArray) -> void:
	_shots = false
	var suffix := ""
	for arg in args:
		var sides := arg.split("x")
		if sides.size() == 2 and sides[0].is_valid_int():
			root.mode = Window.MODE_WINDOWED
			root.size = Vector2i(int(sides[0]), int(sides[1]))
			await process_frame
		elif arg == "es":
			TranslationServer.set_locale("es")
		suffix += "_" + arg
	for rival: String in ["street_09", "silents_shrine", "cup_1", "cup_2", "cup_3", "cup_4", "cup_5"]:
		_phase = "orders " + rival
		_tag = "orders_" + rival
		_new_game("tsubame")
		var scene := _make_scene(4.0)
		scene.start(rival, 7)
		await _await_choice(scene)
		await create_timer(1.2).timeout
		await _save("command" + suffix)
		scene.queue_free()
		await process_frame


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
	const FAMILIES: Array[String] = ["tsubame", "kamado", "hanabi", "shirasagi", "komainu", "kitsune", "namazu", "silent", "zenith"]
	var played := 0
	var rounds := 0
	for kokoro: String in _game.catalog.kokoros:
		_phase = "skills " + kokoro
		var scene := _stage("cats", [_bot(kokoro, FAMILIES[rounds % FAMILIES.size()]), _bot("rock"), _bot("echo")], [_bot("rock", "kamado"), _bot("rock", "komainu"), _bot("rock", "kamado")])
		rounds += 1
		var actor: Fighter = scene.battle.fighters[0]
		for id: String in ["arm_r", "arm_l", "head", "skill_0", "skill_1", "skill_2", "wind"]:
			for fighter: Fighter in scene.battle.fighters:
				fighter.winding = 5
				for slot in Catalog.SLOTS:
					fighter.parts[slot].hp = maxi(fighter.parts[slot].max_hp / 2, 1)
			actor.winding = 6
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
				if battler.winding != battler.fighter.winding:
					_check(false, "%s %s: shown winding differs" % [kokoro, id])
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
	var battle: Battle = _game.session.create_battle("cats", 4)
	for id: int in dead:
		battle.fighters[id].parts.torso.hp = 0
	var scene := _make_scene(40.0)
	scene.autopilot = 0 not in dead
	var reports := []
	scene.finished.connect(func(report: Dictionary) -> void: reports.append(report))
	scene.begin("cats", battle, 4)
	while reports.is_empty():
		await process_frame
	await create_timer(0.2).timeout
	_check(reports.size() == 1 and battle.is_over(), "%s: finished once, winner %d" % [title, battle.winner()])
	scene.queue_free()
	await process_frame


func _broken_arms() -> void:
	_phase = "broken arms"
	_new_game("tsubame")
	var battle: Battle = _game.session.create_battle("street_01", 4)
	var me := battle.fighters[0]
	for slot in ["arm_r", "arm_l", "head"]:
		me.parts[slot].hp = 0
	me.winding = 0
	me.next_time = 0.0
	var scene := _make_scene(20.0)
	scene.begin("street_01", battle, 4)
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
	scene.start("street_02", 9)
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
	scene.start("street_01", 9)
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

## One row per family: right arm, left arm and head, each caught while the action happens.
func _poses(only: Array) -> void:
	_tag = "poses"
	_shots = false
	const FAMILIES: Array[String] = ["tsubame", "kamado", "hanabi", "shirasagi", "komainu", "kitsune", "namazu", "silent", "zenith"]
	var families: Array = only if not only.is_empty() else FAMILIES
	const CELL := Vector2i(533, 300)
	var sheet: Image
	for row in families.size():
		_phase = "poses " + families[row]
		if row % 4 == 0:
			sheet = Image.create(CELL.x * 3, CELL.y * mini(4, families.size() - row), false, Image.FORMAT_RGBA8)
		var column := 0
		for id: String in ["arm_r", "arm_l", "head"]:
			var scene := _stage("cup_1", [_bot("dawn" if families[row] == "zenith" else "bell", families[row])], [_bot("rock", "kamado")])
			scene.pace = 1.0
			var actor: Fighter = scene.battle.fighters[0]
			actor.winding = 6
			for slot in Catalog.SLOTS:
				actor.parts[slot].hp = maxi(actor.parts[slot].max_hp / 2, 1)
			await create_timer(0.3).timeout
			var events: Array[Dictionary] = scene.battle.perform(actor, id, scene.battle.living(1)[0], "torso")
			if not events.is_empty():
				var done := [false]
				scene.moment.connect(func(what: String) -> void:
					if done[0] or what not in ["impact", "support", "break"]:
						return
					done[0] = true
					await RenderingServer.frame_post_draw
					var shot := root.get_texture().get_image()
					shot.convert(Image.FORMAT_RGBA8)
					shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
					sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(column * CELL.x, (row % 4) * CELL.y)))
				await scene.play_events(events)
			print(families[row], " ", id, " ", events[0].action.get("element", "") if not events.is_empty() else "none")
			scene.queue_free()
			await process_frame
			column += 1
		if row % 4 == 3 or row == families.size() - 1:
			sheet.save_png("res://artifacts/battle_poses_%s.png" % ("_".join(only) if not only.is_empty() else str(row / 4)))
	await _muzzles()


## Side view of every ranged arm as it fires: the tracer has to leave the barrel.
func _muzzles() -> void:
	const CELL := Vector2i(533, 300)
	var sheet := Image.create(CELL.x * 3, CELL.y * 3, false, Image.FORMAT_RGBA8)
	var arms := [["hanabi", "arm_r"], ["hanabi", "arm_l"], ["kitsune", "arm_r"], ["kitsune", "arm_l"], ["namazu", "arm_r"], ["silent", "arm_r"], ["silent", "arm_l"], ["zenith", "arm_r"]]
	for i in arms.size():
		var scene := _stage("cup_1", [_bot("bell", arms[i][0])], [_bot("rock", "kamado")])
		var me: Node3D = scene.battlers[0]
		var foe: Node3D = scene.battlers[1]
		var way: Vector3 = (foe.home - me.home).normalized()
		scene.pace = 1.0
		me.set_pace(1.0, false)
		scene.camera.frame(me.home + Vector3(2.0, 1.1, -0.5), me.home + Vector3(0, 0.6, -0.5), 40, true)
		await create_timer(0.3).timeout
		me.use_arm(arms[i][1])
		me.play("ranged")
		await create_timer(0.4).timeout
		scene.fx.tracers(me.muzzle(arms[i][1], way), foe.spot("torso"), 0.6)
		await create_timer(0.12).timeout
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i((i % 3) * CELL.x, (i / 3) * CELL.y))
		scene.queue_free()
		await process_frame
	sheet.save_png("res://artifacts/battle_poses_muzzle.png")

func _arenas() -> void:
	_tag = "arena"
	_shots = false
	for item: Array in [["cup_1", "stadium"], ["silents_pier", "dock"], ["silents_shrine", "shrine"], ["lighthouse", "lighthouse"], ["street_03", "plaza"]]:
		_phase = item[1]
		_new_game("tsubame")
		var scene := _make_scene(1.0)
		scene.battle = _game.session.create_battle(item[0], 1)
		scene.build_stage(item[0])
		scene.camera.frame(Vector3(4.4, 2.3, 6.4), Vector3(-0.4, 1.3, -2.0), 52, true)
		await create_timer(0.7).timeout
		await _save(item[1])
		scene.queue_free()
		await process_frame


## The film of a duel only shows some of these, and only from one side.
func _stadium_framings() -> void:
	_phase = "stadium"
	_tag = "stadium"
	_shots = false
	_new_game("tsubame")
	var opening := _make_scene(1.0)
	opening.start("cup_1", 7)
	await create_timer(0.1).timeout
	await _save("sweep_in")
	await create_timer(1.0).timeout
	await _save("sweep_in_end")
	while opening.ui == null or opening._clock < 1.8:
		await process_frame
	await _press("ui_accept")
	await create_timer(0.7).timeout
	await _save("full_wind")
	opening.queue_free()
	await process_frame
	for team in 2:
		var side: String = ["player", "rival"][team]
		var scene := _stage("cup_1", [_bot("bell")], [_bot("rock", "kamado")])
		scene.pace = 1.0
		scene.ui.show_hud(true)
		var who: Node3D = scene.battlers[team]
		var other: Node3D = scene.battlers[1 - team]
		for item: Array in [["actor", scene._frame_actor.bind(who)], ["shot", scene._frame_shot.bind(who, other)], ["impact", scene._frame_impact.bind(other, who.home)],
				["wind", scene._frame_support.bind(who, {"id": "wind"}, [])], ["support", scene._frame_support.bind(who, {"id": "head"}, [{"target": 1 - team}])]]:
			item[1].call()
			await create_timer(0.5).timeout
			await _save("%s_%s" % [side, item[0]])
		scene._sweep(who, "strike", [[{"type": "miss", "target": 1 - team}]] as Array[Array])
		await create_timer(0.7).timeout
		await _save(side + "_strike_all")
		await create_timer(2.0).timeout
		scene._frame_impact(other, who.home)
		scene.battle.fighters[1 - team].parts.torso.hp = 0
		scene._fall(other)
		await create_timer(0.9).timeout
		await _save(side + "_fells")
		await create_timer(0.6).timeout
		scene._outro()
		await create_timer(0.15).timeout
		await _save(side + "_wins")
		await create_timer(1.2).timeout
		await _save(side + "_wins_end")
		await create_timer(1.5).timeout
		scene.queue_free()
		await process_frame


func _elements() -> void:
	_tag = "fx"
	_shots = false
	var scene := _stage("cup_1", [_bot("bell", "kamado")], [_bot("rock", "shirasagi")])
	scene.pace = 1.0
	var me: Node3D = scene.battlers[0]
	var foe: Node3D = scene.battlers[1]
	scene._frame_impact(foe, me.home)
	me.position = foe.home + Vector3(0, 0, 0.92)
	for element: String in ["strike", "slash", "shot", "spark"]:
		me.play("melee")
		await create_timer(0.38).timeout
		scene.fx.impact(element, foe.spot("torso"), true, Vector3.FORWARD)
		foe.play("hit")
		await create_timer(0.12).timeout
		await _save(element)
		await create_timer(0.6).timeout
	me.position = me.home
	scene._frame_shot(me, foe)
	scene.fx.tracers(me.muzzle("arm_r", (foe.home - me.home).normalized()), foe.spot("torso"), 0.4)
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
	var scene := _stage("cup_1", [_bot("bell", "tsubame")], [_bot("rock", "kamado")])
	scene.pace = 1.0
	var me: Node3D = scene.battlers[0]
	var foe: Node3D = scene.battlers[1]
	scene._frame_impact(foe, me.home)
	me.position = foe.home + Vector3(0, 0, 0.92)
	await create_timer(0.5).timeout
	scene.fx.impact("slash", foe.spot("torso"), true, Vector3.FORWARD)
	scene.fx.speed_lines(foe.spot("torso"), 1.0, 0.3)
	# Saving is slow, so the clock is stepped by hand between stills.
	scene.set_process(false)
	for i in 6:
		await _save(str(i))
		scene.fx.tick(0.05)
		scene.arena.tick(0.05)
	scene.set_process(true)
