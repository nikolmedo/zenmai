class_name ExploreScene
extends Node3D
## The open city: walking, talking, shops, quests and street duels.

signal battle_requested(rival_id: String, quest_id: String)
signal title_requested
signal reload_requested ## another save was loaded: the world must be rebuilt

const WALKERS := 32
const REACH := 3.0
## Blocks the cyclists go around, by the middle of their streets.
const RIDES: Array[Rect2] = [Rect2(72, 0, 40, 81), Rect2(51.7, -66, 60.3, 66), Rect2(-112, 0, 52, 81), Rect2(-112, -66, 52, 66)]
const LANE := 2.3

var player := Player.new()
var companion := Companion.new()
var city := CityBuilder.new()
var hud := Hud.new()
var gears := GearHunt.new()
var _stops := {} ## point id -> RickshawStop
var _veil := ColorRect.new()
var _layer := CanvasLayer.new()
var _dialogue := DialogueBox.new()
var _screen: Control
var _busy := false
var _people: Array[Npc] = []
var _hosts := {} ## point id -> Npc
var street_full := false ## everyone who fills the streets has arrived
var _refresh := 0.0
var _rng := RandomNumberGenerator.new()
var _neighbour_looks: Array[Dictionary] = []


func _ready() -> void:
	add_child(_layer)
	Toon.add_daylight(self)
	for child in get_children():
		if child is WorldEnvironment:
			city.apply_sky(child.environment)
	_rng.seed = 1111
	for row in Cast.NEIGHBOURS:
		var look := Cast.random_look(_rng)
		look.hair = row[2]
		look.top_color = row[3]
		_neighbour_looks.append(look)
	var pairs := _standing()
	var crew := WorkerThreadPool.add_group_task(func(i: int): _prepare(pairs[i]), pairs.size())
	add_child(city)
	city.build()
	WorkerThreadPool.wait_for_group_task_completion(crew)
	add_child(player)
	add_child(companion)
	_layer.add_child(hud)
	_layer.add_child(_dialogue)
	hud.setup(city.map_shapes())
	_populate()
	var state: GameState = Game.session.state
	add_child(gears)
	gears.setup(state.gears)
	gears.picked.connect(_on_gear)
	_place_stops()
	_veil.color = Color("16202e")
	_veil.modulate.a = 0.0
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_veil)
	player.place(city.point("spawn"))
	if state.has_position:
		player.place(Transform3D(Basis.IDENTITY, Vector3(state.position[0], state.position[1], state.position[2])))
	companion.setup(player)
	companion.snap()
	Game.notice.connect(func(text: String): hud.toast(text))
	resume()


## Called when entering and when coming back from a battle.
func resume() -> void:
	player.activate_camera()
	companion.refresh()
	_set_busy(false)
	Audio.music("city")
	Game.changed.emit()


func remember_position() -> void:
	var at := player.global_position
	Game.session.state.position = [at.x, at.y, at.z]
	Game.session.state.has_position = true


func say(lines: Array) -> void:
	_set_busy(true)
	_dialogue.play(lines)
	await _dialogue.finished
	_set_busy(false)


func _populate() -> void:
	for id in Cast.HOSTS:
		var host: Dictionary = Cast.HOSTS[id]
		var npc := _stand(id, host.name, Cast.look_for(host, Game.catalog))
		npc.lines = host.get("lines", [])
		_hosts[id] = npc
	for i in 12:
		var rival := "calle_%02d" % (i + 1)
		var data: Dictionary = Game.catalog.rivals[rival]
		var owner_npc := _stand("npc_%02d" % (i + 1), data.name, data.look)
		owner_npc.rival_id = rival
		owner_npc.bring(data.bots[0].families, Color(Game.catalog.kokoros[data.bots[0].kokoro].color))
	for i in Cast.NEIGHBOURS.size():
		var row: Array = Cast.NEIGHBOURS[i]
		_stand(row[0], row[1], _neighbour_looks[i]).lines = row[4]
	_fill_streets()


## The street fills up while the player already walks: groups and onlookers first, then pedestrians.
func _fill_streets() -> void:
	for ring: Vector3 in city.rings:
		await _gather_around(ring)
	await _start_rides()
	for seat in city.seats:
		if _rng.randf() < (0.75 if seat.at.origin.x > 78.0 else 0.55):
			await _extra(seat.at, seat.pose, false)
	for spot in city.meetings:
		var size := 2 + _rng.randi() % 2
		var from := _rng.randf() * TAU
		for i in size:
			var out := Vector3(cos(from + TAU * i / size), 0, sin(from + TAU * i / size))
			await _extra(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), spot + out * 0.72), "talk" if i == 0 else "idle", i == 1)
	var routes := city.routes()
	for i in WALKERS if not routes.is_empty() else 0:
		var walker := await _newcomer(i % 2 == 0, routes[i % routes.size()])
		if walker == null:
			return
	street_full = true


## Two robots training and people watching them.
func _gather_around(ring: Vector3) -> void:
	await _start_sparring(ring)
	for i in 16:
		var a := TAU * (i + 0.5) / 16
		# The north and south sides of the ring stay open for whoever duels.
		if absf(cos(a)) < 0.4:
			continue
		var out := Vector3(cos(a), 0, sin(a))
		var at := ring + out * _rng.randf_range(9.7, 10.4)
		await _extra(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at), ["idle", "cheer", "talk", "idle"][i % 4], i % 4 == 0)


func _start_rides() -> void:
	for i in RIDES.size() * 2:
		var block := RIDES[i % RIDES.size()].grow(-LANE)
		var a := block.position
		var b := block.end
		var loop := PackedVector3Array([Vector3(a.x, 0.02, a.y), Vector3(b.x, 0.02, a.y), Vector3(b.x, 0.02, b.y), Vector3(a.x, 0.02, b.y)])
		var look := Cast.random_look(_rng)
		var paint: Color = [Color("2f9fa8"), Color("e2543b"), Color("f6ead2"), Color("34508c")][_rng.randi() % 4]
		await _aside(Cyclist.prepare.bind(look, paint))
		if not is_inside_tree():
			return
		var rider := Cyclist.new()
		add_child(rider)
		rider.setup(look, loop, paint)
		rider.start_at(_rng.randf() * 180.0)


func _extra(at: Transform3D, pose: String, with_robot: bool) -> void:
	var person := await _newcomer(with_robot)
	if person == null:
		return
	person.global_transform = at
	person.model.play(pose)


## Somebody new in the street. Meshes come from a worker thread, so no frame waits. Null once the scene is gone.
func _newcomer(with_robot: bool, route := PackedVector3Array()) -> Npc:
	var look := Cast.random_look(_rng)
	var families := Cast.random_robot(_rng, Game.catalog) if with_robot else {}
	await _prepare_aside(look, families)
	if not is_inside_tree():
		return null
	var person := Npc.new()
	add_child(person)
	person.setup("", look)
	person.sight = 48.0
	if not route.is_empty():
		person.stroll(route, _rng.randi() % route.size())
	if with_robot:
		person.bring(families, _any_tint())
	await Engine.get_main_loop().process_frame
	return person if is_inside_tree() else null


func _start_sparring(ring: Vector3) -> void:
	var families: Array[Dictionary] = [Cast.random_robot(_rng, Game.catalog), Cast.random_robot(_rng, Game.catalog)]
	for one in families:
		await _prepare_aside(HumanModel.DEFAULT_LOOK, one)
	if not is_inside_tree():
		return
	var match_ := Sparring.new()
	add_child(match_)
	match_.position = ring + Vector3.UP * 0.05
	match_.setup(families, [_any_tint(), _any_tint()])


func _any_tint() -> Color:
	var kokoros: Array = Game.catalog.kokoros.values()
	return Color(kokoros[_rng.randi() % kokoros.size()].color)


func _prepare_aside(look: Dictionary, families: Dictionary) -> void:
	await _aside(_prepare.bind([look, families]))


## Runs slow work on another thread while the game goes on.
func _aside(work: Callable) -> void:
	var task := WorkerThreadPool.add_task(work)
	while not WorkerThreadPool.is_task_completed(task):
		await Engine.get_main_loop().process_frame
	WorkerThreadPool.wait_for_task_completion(task)


static func _prepare(pair: Array) -> void:
	HumanModel.prepare(pair[0])
	if not pair[1].is_empty():
		KarakuriModel.prepare(pair[1])


## Everyone who stands somewhere, as [look, families], to build their meshes while the city goes up.
func _standing() -> Array:
	var pairs: Array = [[Game.session.state.look, {}]]
	for id in Cast.HOSTS:
		pairs.append([Cast.look_for(Cast.HOSTS[id], Game.catalog), {}])
	for i in 12:
		var data: Dictionary = Game.catalog.rivals["calle_%02d" % (i + 1)]
		pairs.append([data.look, data.bots[0].families])
	for look in _neighbour_looks:
		pairs.append([look, {}])
	return pairs


func _stand(point: String, display_name: String, look: Dictionary) -> Npc:
	var npc := Npc.new()
	add_child(npc)
	npc.global_transform = city.point(point)
	npc.setup(display_name, look)
	_people.append(npc)
	return npc


func _process(delta: float) -> void:
	if _busy:
		return
	Game.session.state.play_seconds += delta
	hud.update_player(player.global_position, player.yaw)
	gears.update(delta, player.global_position + Vector3.UP * 0.9)
	if Game.session.quests.tick(delta):
		Audio.play("miss")
		hud.toast(tr("Se te acabó el tiempo. Volvé a buscar el encargo."))
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.15
		_update_guides()
	if Input.is_action_just_pressed("interact"):
		_interact()
	elif Input.is_action_just_pressed("pause"):
		_open_pause()
	elif Input.is_action_just_pressed("journal"):
		_open(JournalScreen.new())
	elif Input.is_action_just_pressed("workshop"):
		_open(WorkshopScreen.new())


func _update_guides() -> void:
	var quests: QuestLog = Game.session.quests
	var markers: Array[Dictionary] = []
	for id in Cast.SHOPS:
		markers.append({"position": city.point(id).origin, "kind": id})
	for id in quests.active():
		markers.append({"position": city.point(quests.place(id)).origin, "kind": "main" if Game.catalog.quests[id].main else "side"})
	hud.set_markers(markers)
	var tracked: String = Game.session.state.tracked
	if quests.is_active(tracked):
		var step := quests.step(tracked)
		var text := tr(step.objective)
		if not quests.level_met(tracked):
			text = tr("Llegá a nivel %d de artesano: buscá duelos en la calle") % step.min_level
		elif quests.delivery.get("id", "") == tracked:
			text = "%s: %d s" % [text, ceili(quests.delivery.left)]
		elif step.kind == "deliver":
			text = tr(step.pickup)
		elif step.kind == "find" and not quests.found_enough(tracked):
			text = "%s (%d/%d)" % [text, Game.session.state.gears.size(), step.gears]
		hud.set_objective(tr(Game.catalog.quests[tracked].name), text, player.global_position.distance_to(city.point(quests.place(tracked)).origin))
	else:
		hud.set_objective("Shiokaze", tr("Recorré la ciudad a tu ritmo"), 0.0)
	var target := _nearest()
	hud.set_prompt(target.get("prompt", ""))


## Closest thing to interact with: {point} for places and hosts, {npc} for street people.
func _nearest() -> Dictionary:
	var best := {}
	var distance := REACH
	for npc in _people:
		var away := player.global_position.distance_to(npc.global_position)
		if away < distance:
			distance = away
			var point: Variant = _hosts.find_key(npc)
			best = {"npc": npc, "prompt": tr("Hablar con %s") % tr(npc.npc_name)}
			if npc.rival_id != "":
				best.prompt = tr("Desafiar a %s (nivel %d)") % [tr(npc.npc_name), _street_level(npc.rival_id)]
			if point != null:
				best.point = point
	if best.is_empty():
		for id in Game.session.quests.active():
			var point: String = Game.session.quests.place(id)
			if not _hosts.has(point) and player.global_position.distance_to(city.point(point).origin) < REACH + 1.5:
				return {"point": point, "prompt": tr("Investigar")}
		for id: String in _stops:
			if player.global_position.distance_to(_stops[id].global_position) < REACH:
				_remember_stop(id)
				return {"stop": id, "prompt": tr("Tomar el rickshaw a cuerda")}
	return best


func _street_level(rival_id: String) -> int:
	return Game.session.rival_level(rival_id, Game.catalog.rivals[rival_id].bots[0])


func _interact() -> void:
	var target := _nearest()
	if target.is_empty():
		return
	Audio.play("accept")
	if target.has("npc"):
		target.npc.face(player.global_position)
	if target.has("stop"):
		_ride(target.stop)
	elif target.has("point"):
		_visit(target.point, target.get("npc"))
	elif target.npc.rival_id != "":
		_offer_duel(target.npc)
	else:
		say([[target.npc.npc_name, target.npc.lines.pick_random()]])


func _visit(point: String, npc: Npc) -> void:
	var options: Array[String] = []
	var actions: Array[Callable] = []
	for id in Game.session.quests.at_point(point):
		options.append(tr(Game.catalog.quests[id].name))
		actions.append(_play_quest.bind(id))
	match point:
		"taller":
			options.append_array([tr("Pedir un remiendo"), tr("Usar el banco de trabajo")])
			actions.append_array([_grandma, func(): _open(WorkshopScreen.new())])
		"bazar", "boutique":
			options.append(tr("Ver la mercadería"))
			actions.append(_open_shop.bind(point))
		"clinica":
			options.append(tr("Reparar piezas"))
			actions.append(func(): _open(ClinicScreen.new()))
		_:
			if npc and not npc.lines.is_empty():
				options.append(tr("Charlar"))
				actions.append(func(): say([[npc.npc_name, npc.lines.pick_random()]]))
	if actions.size() == 1:
		actions[0].call()
	elif actions.size() > 1:
		options.append(tr("Nada, gracias"))
		_set_busy(true)
		var choice: int = await _dialogue.ask(tr("%s te escucha.") % (tr(npc.npc_name) if npc else "Shiokaze"), options)
		_set_busy(false)
		if choice >= 0 and choice < actions.size():
			actions[choice].call()


func _play_quest(id: String) -> void:
	var session: GameSession = Game.session
	var step := session.quests.step(id)
	if not session.quests.level_met(id):
		say([["", tr("Para seguir necesitás nivel %d de artesano. Los duelos en la calle y los encargos ayudan.") % step.min_level]])
		return
	if step.kind == "battle":
		if not session.can_fight():
			say([["", "Tu karakuri tiene el torso roto. La abuela Hisa lo remienda gratis en Tres Campanadas."]])
			return
		await say(step.lines)
		battle_requested.emit(step.rival, id)
		return
	if step.kind == "find" and not session.quests.found_enough(id):
		say(step.waiting)
		return
	if step.kind == "deliver" and session.quests.delivery.get("id", "") != id:
		await say(step.hurry)
		session.quests.start_delivery(id)
		session.track_quest(id)
		Game.changed.emit()
		return
	await say(step.lines)
	complete_step(id)


func _on_gear(number: int) -> void:
	var prize: Dictionary = Game.session.collect_gear(number)
	Audio.play("level_up" if prize.part != "" else "accept")
	hud.toast(tr("Engranaje suelto %d de %d  +%d ryo") % [Game.session.state.gears.size(), GearHunt.SPOTS.size(), prize.ryo])
	if prize.part != "":
		hud.toast(tr("Premio por juntarlos: %s") % tr(Game.catalog.parts[prize.part].name))
	remember_position()
	Game.save_slot("auto")
	Game.changed.emit()


## A sign beside each landmark, on the first side with room for it.
func _place_stops() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = SphereShape3D.new()
	room.shape.radius = 0.6
	room.collision_mask = 1
	for id: String in RickshawStop.STOPS:
		var spot := city.point(id)
		for side: Vector3 in [Vector3(4.2, 0, 0.5), Vector3(-4.2, 0, 0.5), Vector3(3.4, 0, -3), Vector3(-3.4, 0, -3), Vector3(5.5, 0, 2)]:
			var at := spot * side
			room.transform.origin = at + Vector3.UP * 1.0
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at + Vector3.DOWN * 0.6, 1))
			if ground and absf(ground.position.y - spot.origin.y) < 0.25 and space.intersect_shape(room, 1).is_empty():
				var stop := RickshawStop.new()
				add_child(stop)
				stop.global_transform = Transform3D(spot.basis, ground.position)
				_stops[id] = stop
				break


func _remember_stop(id: String) -> void:
	if id not in Game.session.state.stops:
		Game.session.state.stops.append(id)
		hud.toast(tr("Parada nueva: %s") % tr(RickshawStop.STOPS[id]))


func _ride(from: String) -> void:
	var known: Array = RickshawStop.STOPS.keys().filter(func(id): return id != from and id in Game.session.state.stops and _stops.has(id))
	if known.is_empty():
		say([["", "El rickshaw solo va a paradas que ya conocés. Buscá otra en la ciudad."]])
		return
	if not Game.session.quests.delivery.is_empty():
		say([["", "Con un encargo encima, el rickshaw no te lleva: se enfría en el camino."]])
		return
	var options: Array[String] = []
	for id: String in known:
		options.append(tr(RickshawStop.STOPS[id]))
	options.append(tr("Nada, gracias"))
	_set_busy(true)
	var choice: int = await _dialogue.ask(tr("¿A dónde te llevo?"), options)
	if choice >= 0 and choice < known.size():
		await create_tween().tween_property(_veil, "modulate:a", 1.0, 0.25).finished
		var goal: Node3D = _stops[known[choice]]
		player.place(goal.global_transform.translated_local(Vector3(1.5, 0.05, -1.2)))
		companion.snap()
		await get_tree().create_timer(0.25).timeout
		create_tween().tween_property(_veil, "modulate:a", 0.0, 0.35)
	_set_busy(false)


func complete_step(id: String) -> void:
	var quest: Dictionary = Game.catalog.quests[id]
	var result: Dictionary = Game.session.advance_quest(id)
	if result.finished:
		Audio.play("level_up")
		hud.toast(tr("Capítulo completo: %s  +%d ryo") % [tr(quest.name), result.reward.get("ryo", 0)])
	remember_position()
	Game.save_slot("auto")
	Game.changed.emit()


func _offer_duel(npc: Npc) -> void:
	if not Game.session.can_fight():
		say([[npc.npc_name, "Así como está, tu karakuri se desarma con un estornudo. Pasá por Tres Campanadas."]])
		return
	_set_busy(true)
	var choice: int = await _dialogue.ask("%s: «%s»" % [tr(npc.npc_name), tr(Game.catalog.rivals[npc.rival_id].intro)], [tr("¡Dale, duelo!"), tr("Ahora no")] as Array[String])
	_set_busy(false)
	if choice == 0:
		battle_requested.emit(npc.rival_id, "")


func _grandma() -> void:
	var helped: bool = Game.session.grandma_repair()
	companion.refresh()
	Game.changed.emit()
	if helped:
		Audio.play("repair")
	say([["Abuela Hisa", "Listo, remendado hasta la mitad. Lo demás es cosa de la doctora Mori." if helped else "No hace falta remendar nada. Andá, que se te enfría el día."]])


func _open_shop(kind: String) -> void:
	var shop := ShopScreen.new()
	_open(shop)
	shop.open(kind)


func _open_pause() -> void:
	remember_position()
	var pause := PauseScreen.new()
	_open(pause)
	pause.action.connect(_on_pause_action)


func _on_pause_action(id: String) -> void:
	match id:
		"quit":
			title_requested.emit()
		"loaded":
			reload_requested.emit()
		"desktop":
			get_tree().quit()


func _open(screen: Control) -> void:
	_set_busy(true)
	_screen = screen
	_layer.add_child(screen)
	screen.connect("closed", func():
		screen.queue_free()
		_screen = null
		player.refresh_look()
		companion.refresh()
		Game.changed.emit()
		_set_busy(false), CONNECT_ONE_SHOT)


func _set_busy(value: bool) -> void:
	_busy = value
	player.enabled = not value
	hud.visible = not value or _screen == null
	hud.set_talking(value)
	if value:
		hud.set_prompt("")
	# Check scripts replace the main loop: they must never take the mouse from whoever is using the computer.
	var scripted := Engine.get_main_loop().get_script() != null
	var free := value or scripted or DisplayServer.is_touchscreen_available()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED
	# The key that closed a menu must not also trigger something in the street.
	set_process(false)
	await get_tree().create_timer(0.12).timeout
	set_process(true)
