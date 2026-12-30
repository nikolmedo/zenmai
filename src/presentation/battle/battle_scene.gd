class_name BattleScene
extends Node3D
## Plays a duel: asks for choices, plays back the events of the domain and hands the result to the session.

signal finished(report: Dictionary)
signal moment(id: String) ## hooks for tools and tests: intro, command, parts, change, impact, break, fall, support, victory, defeat
signal _ticked

const HUMAN := "res://src/presentation/actors/human_model.gd"
const FAST := 2.6
const RIVAL_SKILL := 0.55
const ALLY_SKILL := 0.75
const ELBOW := 0.9 ## metres around the line of sight of a close-up that nobody else may stand in
const BREAK_WORDS := {"head": "Head broken!", "arm_r": "Arm broken!", "arm_l": "Arm broken!", "legs": "Legs broken!", "torso": "Torso broken!"}

var battle: Battle
var battlers: Array[Battler] = []
var ui: BattleUi
var fx := BattleFx.new()
var camera := BattleCamera.new()
var arena := BattleArena.new()
var pace := 1.0 ## base speed; previews raise it
var fast := false
var autopilot := false ## fighter 0 is played by the AI as well

var _rival_id := ""
var _rival := {}
var _people: Array[Node3D] = []
var _shades := MultiMesh.new() ## contact shade under every body, fighters first
var _rings: Array[TeamRing] = [] ## one per battler, in the colour of its team
var _playing: Array[Battler] = [] ## who acts and who receives it, while an action is on stage
var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _freeze := 0.0
var _skip := false
var _closed := false


func start(rival_id: String, seed: int) -> void:
	begin(rival_id, Game.session.create_battle(rival_id, seed), seed)


## Entry point for a battle that was already built.
func begin(rival_id: String, prepared: Battle, seed := 1) -> void:
	battle = prepared
	_rng.seed = seed
	build_stage(rival_id)
	Audio.music(_theme())
	await _intro()
	while not battle.is_over():
		if battle.by_rounds:
			await _round()
		else:
			await _turn(battle.next_actor())
	await _outro()
	if not _closed:
		_closed = true
		finished.emit(Game.session.finish_battle(_rival_id, battle))


func _theme() -> String:
	if _rival_id in ["cup_5", "aya", "kagami_true"]:
		return "final"
	return "boss" if _rival_id in ["cup_4", "lighthouse", "silents_shrine", "collector", "recruiters", "ume_true", "cup_encore",
			"hisa_true", "rin_true", "dorobo_true", "seiran_true", "last_shift"] else "battle"


# --- Stage ---

func build_stage(rival_id: String) -> void:
	_rival_id = rival_id
	_rival = Game.catalog.rivals[rival_id]
	add_child(arena)
	arena.build(BattleArena.kind_for(rival_id))
	add_child(camera)
	camera.current = true
	add_child(fx)
	fx.view = camera
	for team in 2:
		var side := 1.0 if team == 0 else -1.0
		var members := battle.fighters.filter(func(f: Fighter) -> bool: return f.team == team)
		for i in members.size():
			var x: float = [0.0, -1.75, 1.75][i]
			var battler := Battler.make(members[i], Vector3(x * side, 0, side * 1.75 + absf(x) * -0.3), Vector3(0, 0, -side))
			add_child(battler)
			battlers.append(battler)
			_rings.append(TeamRing.make(team))
			add_child(_rings[-1])
	_add_person(Game.session.state.look, Vector3(-2.3, 0, 4.3), Vector3.FORWARD)
	_add_person(_rival.look, Vector3(1.5, 0, -4.4), Vector3.BACK)
	if _rival.team:
		var x := 2.5
		for id: String in Game.catalog.allies:
			_add_person(Game.catalog.allies[id].look, Vector3(x, 0, 4.6), Vector3.FORWARD)
			x += 1.0
	_make_shades()
	ui = BattleUi.new()
	ui.compact_ribbon = BattleArena.kind_for(rival_id) == "stadium"
	add_child(ui)
	ui.setup(battlers, camera)
	ui.looked.connect(_on_looked)
	_update_score()


func _add_person(look: Dictionary, at: Vector3, facing: Vector3) -> void:
	var person := Battler.load_actor(HUMAN)
	add_child(person)
	person.position += at
	person.rotation.y = atan2(-facing.x, -facing.z)
	if person.has_method("build"):
		person.call("build", look.merged({"watch": true}, true))
	_people.append(person)


func _pose_person(index: int, anim: String) -> void:
	if _people[index].has_method("play"):
		_people[index].call("play", anim)


func _update_score(message := "") -> void:
	var names := ["", ""]
	var ratios := [0.0, 0.0]
	for team in 2:
		var group := battlers.filter(func(b: Battler) -> bool: return b.fighter.team == team)
		names[team] = I18n.text(group[0].fighter.label)
		for b: Battler in group:
			ratios[team] += b.ratio() / group.size()
	arena.set_score(names, ratios, message if message != "" else I18n.text(_rival.title))


## The dark pool under each body's feet, which the toon shadow alone does not give.
func _make_shades() -> void:
	var k := CityMesh.new()
	k.contact(Vector3.ZERO, 1.0, 0.85)
	_shades.transform_format = MultiMesh.TRANSFORM_3D
	_shades.mesh = k.shadow.to_mesh(CityMaterials.shade())
	_shades.instance_count = battlers.size() + _people.size()
	var node := MultiMeshInstance3D.new()
	node.multimesh = _shades
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-10, -1, -10), Vector3(20, 2, 20))
	add_child(node)
	_place_shades()


## It follows a lunge but stays on the floor.
func _place_shades() -> void:
	for i in _shades.instance_count:
		var fighter := i < battlers.size()
		var body: Node3D = battlers[i] if fighter else _people[i - battlers.size()]
		var at := Vector3(body.position.x, 0.012, body.position.z)
		_shades.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.62 if fighter else 0.5)), at))
	for i in _rings.size():
		var fallen := battlers[i].fallen
		var strength := 0.3 if fallen else 1.0
		if battlers[i] in _playing and not fallen:
			strength = 1.6 + 0.4 * sin(_clock * 9.0)
		_rings[i].follow(battlers[i], strength)


# --- Time ---

func _process(delta: float) -> void:
	var speed := pace * (FAST if fast else 1.0)
	var frozen := _freeze > 0.0
	_freeze -= delta * speed
	var step := 0.0 if frozen else delta * speed
	_clock += step
	for battler in battlers:
		battler.set_pace(speed, frozen)
	fx.tick(step)
	arena.tick(step)
	_place_shades()
	camera.tick(delta * speed)
	if ui:
		ui.overlay.tick(step)
	_ticked.emit()


func _wait(seconds: float) -> void:
	var goal := _clock + seconds
	while _clock < goal:
		await _ticked


## Moves a fighter along a small arc.
func _travel(who: Battler, to: Vector3, seconds: float, hop := 0.0) -> void:
	var from := who.position
	var began := _clock
	while _clock < began + seconds:
		await _ticked
		var t := smoothstep(0.0, 1.0, minf((_clock - began) / seconds, 1.0))
		who.position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * hop
	who.position = to


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("tab_right"):
		fast = not fast
		ui.set_fast(fast)
		Audio.play("move")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_skip = true


# --- Flow ---

func _intro() -> void:
	var foe := battlers.filter(func(b: Battler) -> bool: return b.fighter.team == 1)[0] as Battler
	# Establishing sweep over the stage, then the rival framed beside their robot.
	camera.frame(Vector3(5.6, 3.6, 8.2), Vector3(0, 3.0, -3.0), 54, true)
	camera.frame(Vector3(3.4, 2.6, 7.4), Vector3(0, 2.2, -3.0), 50, false, 1.2)
	await _wait(1.5)
	camera.frame(Vector3(2.3, 1.3, 1.5), Vector3(0.55, 0.3, -3.0), 48, true)
	camera.frame(Vector3(2.1, 1.2, 1.2), Vector3(0.55, 0.3, -3.0), 46, false, 0.8)
	_pose_person(1, "talk")
	Audio.play("talk")
	ui.introduce(_rival, Game.session.challenge_for(_rival_id), Game.session.greeting(_rival_id))
	moment.emit("intro")
	_skip = false
	var limit := _clock + 4.5
	while _clock < limit and not _skip:
		await _ticked
	_pose_person(1, "idle")
	ui.stamp(I18n.text("FULL WIND!"))
	Audio.play("heavy_hit")
	camera.frame(Vector3(4.6, 1.5, 0.6), Vector3(0, 0.45, 0), 40, true)
	camera.frame(Vector3(4.2, 1.3, -0.4), Vector3(0, 0.45, 0), 40, false, 1.0)
	foe.play("victory")
	battlers[0].play("victory")
	await _wait(1.25)
	foe.play("idle")
	battlers[0].play("idle")
	ui.drop_banner()
	ui.show_hud(true)


func _sync() -> void:
	for battler in battlers:
		battler.sync()
		ui.refresh(battler)
		fx.set_dome(battler, battler.fighter.alive() and "guard" in battler.marks)


## A round of a team duel: every order first, then the blows one by one.
func _round() -> void:
	var turns := battle.begin_round()
	_sync()
	for battler in battlers:
		battler.play("idle")
	ui.open_round(turns)
	ui.stamp(I18n.text("ROUND %d") % battle.round_number)
	Audio.play("move")
	camera.frame(Vector3(3.6, 3.3, 5.6), Vector3(0, 0.35, -0.3), 50, battle.round_number > 1)
	await _wait(0.8)
	ui.drop_banner()
	# Friends say what they will do, for the player to plan with it. The rivals decide last and keep it to themselves.
	for turn in turns:
		if turn.actor.team == 0 and (turn.actor.id != 0 or autopilot):
			battle.give(turn, BattleAI.order(battle, turn, _rng, ALLY_SKILL))
			ui.note_order(turn, battle)
	for turn in turns:
		if turn.actor.id == 0 and not autopilot:
			_frame_command(battlers[0])
			await _wait(0.2)
			moment.emit("command")
			var choice := await ui.choose(battle, turn.actor, _foes_of(turn.actor), _rival.street, turn.extra)
			if choice.has("surrender"):
				await _give_up(battlers[0])
				return
			battle.give(turn, choice)
			ui.note_order(turn, battle)
	for turn in turns:
		if turn.actor.team == 1:
			battle.give(turn, BattleAI.order(battle, turn, _rng, RIVAL_SKILL))
	battle.close_orders()
	await _wait(0.45)
	ui.close_round()
	while not battle.is_over():
		var turn := battle.next_order()
		if turn.is_empty():
			return
		_sync()
		battlers[turn.actor.id].play("idle")
		var line: Array[Fighter] = [turn.actor]
		for next in battle.pending():
			line.append(next.actor)
		ui.show_order(line)
		await _wait(0.12)
		await play_events(battle.carry_out(turn))
		_update_score()


## The domain has no surrender: giving up the torso ends the duel by its own rules.
func _give_up(who: Battler) -> void:
	who.fighter.parts.torso.hp = 0
	await _fall(who)


func _turn(actor: Fighter) -> void:
	_sync()
	var who := battlers[actor.id]
	who.play("idle")
	ui.show_order(battle.forecast(TurnRibbon.COUNT))
	var choice := {}
	if actor.id == 0 and not autopilot:
		_frame_command(who)
		await _wait(0.2)
		moment.emit("command")
		choice = await ui.choose(battle, actor, _foes_of(actor), _rival.street)
		if choice.has("surrender"):
			await _give_up(who)
			return
	else:
		await _wait(0.12)
		choice = BattleAI.choose(battle, actor, _rng, ALLY_SKILL if actor.team == 0 else RIVAL_SKILL)
	var events := battle.perform(actor, choice.action, choice.target, choice.slot)
	if events.is_empty():
		# An illegal choice does not spend the turn; winding is always legal.
		events = battle.perform(actor, "wind")
	await play_events(events)
	_update_score()


func _foes_of(actor: Fighter) -> Array[Battler]:
	return battlers.filter(func(b: Battler) -> bool: return b.fighter.team != actor.team and b.fighter.alive())


func _outro() -> void:
	var won := battle.winner() == 0
	ui.show_hud(false)
	ui.drop_banner()
	var heroes := battlers.filter(func(b: Battler) -> bool: return b.fighter.team == battle.winner() and b.fighter.alive())
	var star := heroes[0] as Battler
	for battler: Battler in heroes:
		fx.set_dome(battler, false)
		battler.play("victory")
	_pose_person(0 if won else 1, "cheer")
	Audio.music("")
	Audio.play("victory" if won else "defeat")
	_update_score(I18n.text("%s WINS") % I18n.text(star.fighter.label).to_upper())
	var front := star.global_position + star.forward() * 2.7
	camera.frame(front + Vector3(0.9, 0.55, 0), star.global_position + Vector3(0, 0.6, 0), 42, true)
	camera.frame(front + Vector3(0.3, 0.75, 0) - star.forward() * 0.3, star.global_position + Vector3(0, 0.5, 0), 42, false, 0.9)
	await _wait(0.35)
	ui.stamp(I18n.text("VICTORY" if won else "DEFEAT"), UiTheme.AMBER if won else UiTheme.DANGER)
	if won:
		for i in 3:
			fx.confetti(star.global_position + Vector3((i - 1) * 1.1, 2.4, 0), i * 0.15)
	await _wait(0.4)
	moment.emit("victory" if won else "defeat")
	await _wait(1.7)
	ui.drop_banner()


# --- Camera ---

func _frame_command(who: Battler) -> void:
	if battle.by_rounds:
		# Three a side: turn towards the menu so the ally on that side stays clear of it.
		camera.frame(who.home + Vector3(-0.1, 1.9, 4.1), who.home + Vector3(-1.05, 0.45, -2.4), 48, false, 5.0)
		return
	if BattleArena.kind_for(_rival_id) == "stadium":
		# Raised and wider: the whole score screen that hangs over the rival is part of the picture.
		camera.frame(who.home + Vector3(0.75, 1.5, 3.1), who.home + Vector3(0.15, 1.05, -2.4), 52, false, 5.0)
		return
	camera.frame(who.home + Vector3(0.75, 1.5, 3.1), who.home + Vector3(0.15, 0.55, -2.4), 44, false, 5.0)


func _on_looked(target: Battler, slot: String) -> void:
	if target == null:
		_frame_command(battlers[0])
		return
	moment.emit("parts")
	# The strip of parts covers the bottom, so the target sits high. Three a side need a wider view.
	var side := target.forward().cross(Vector3.UP)
	camera.frame(target.home + target.forward() * (3.5 if battlers.size() > 2 else 3.0) + Vector3.UP * 0.95 + side * 0.35, target.home + Vector3.UP * 0.36 + side * 0.05, 42 if battlers.size() > 2 else 38, false, 6.0)


## Side of the axis with fewer robots in the way.
func _side_of(who: Battler) -> Vector3:
	return Vector3.LEFT if who.home.x < -0.5 else Vector3.RIGHT


## The usual side unless somebody who has nothing to do with the blow stands in the picture there and not on the other.
## `place` gives, for a side, where the camera would stand measured from `look`.
func _clear_side(who: Battler, look: Vector3, place: Callable) -> Vector3:
	var side := _side_of(who)
	if battlers.size() == 2:
		return side
	return side if _room(look + place.call(side), look, [who]) >= minf(_room(look + place.call(-side), look, [who]), ELBOW) else -side


## How far the nearest robot that is not in `cast` stands from the line of sight, seen from above.
func _room(from: Vector3, look: Vector3, cast: Array) -> float:
	var a := Vector2(from.x, from.z)
	var b := a.lerp(Vector2(look.x, look.z), 0.75)
	var room := INF
	for other in battlers:
		if other in cast or other in _playing or not other.visible:
			continue
		var at := Vector2(other.position.x, other.position.z)
		room = minf(room, at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)))
	return room


func _frame_actor(who: Battler) -> void:
	var side := _side_of(who)
	camera.frame(who.home + who.forward() * 1.75 + side * 1.05 + Vector3.UP * 0.95, who.home + Vector3.UP * 0.55, 44, true)
	camera.frame(who.home + who.forward() * 1.6 + side * 0.8 + Vector3.UP * 0.85, who.home + Vector3.UP * 0.58, 42, false, 1.6)


func _frame_impact(target: Battler, from: Vector3) -> void:
	var way := (from - target.home).normalized()
	# With six status cards on the right the target moves to the centre.
	var middle := target.home + way * (0.45 if battlers.size() == 2 else 0.05) + Vector3.UP * 0.55
	var side := _clear_side(target, middle, func(s: Vector3) -> Vector3: return s * 2.5 + way * 0.9 + Vector3.UP * 0.35)
	if battlers.size() > 2 and _room(middle + side * 2.5 + way * 0.9, middle, [target]) < ELBOW:
		# Friends on both sides: seen from between the rows, over the shoulder of whoever strikes.
		side = (side * 0.45 + way * 0.75).normalized()
	camera.frame(middle + side * 2.5 + way * 0.9 + Vector3.UP * 0.35, middle, 40, true)
	camera.frame(middle + side * 2.2 + way * 0.8 + Vector3.UP * 0.25, middle, 38, false, 1.5)


func _frame_shot(actor: Battler, target: Battler) -> void:
	var way := (target.home - actor.home).normalized()
	var look := target.home + Vector3.UP * 0.55
	var side := _clear_side(actor, look, func(s: Vector3) -> Vector3: return actor.home - look - way * 1.5 + s * 0.95 + Vector3.UP * 1.15)
	camera.frame(actor.home - way * 1.5 + side * 0.95 + Vector3.UP * 1.15, look, 44, true)


# --- Playback ---

func play_events(events: Array[Dictionary]) -> void:
	var action: Dictionary = events[0].action
	var actor := battlers[events[0].actor]
	actor.winding -= action.cost
	ui.refresh(actor)
	var target: Fighter = battle.fighters[events[0].target] if action.kind in Battle.NEEDS_TARGET else null
	ui.announce(actor.fighter, action, target, events[0].slot, events[0].changes)
	if events[0].changes:
		moment.emit("change")
	_playing = [actor]
	for event in events.slice(1):
		if event.has("target") and battlers[event.target] not in _playing:
			_playing.append(battlers[event.target])
	ui.overlay.cast = _playing.duplicate()
	if not battle.by_rounds:
		ui.overlay.cast.clear()
	_frame_actor(actor)
	if action.id.begins_with("skill"):
		Audio.play("skill")
		fx.coil(actor, actor.tint, 0.7)
		await _wait(0.6)
	else:
		await _wait(0.35)
	var rest := events.slice(1)
	if rest.any(func(e: Dictionary) -> bool: return e.type in ["damage", "miss"]):
		await _attack(actor, action, rest)
	else:
		await _support(actor, action, rest)
	ui.drop_banner()
	_playing = []
	ui.overlay.cast = []


## Groups the events of one blow: the hit plus its breaks and the damage that spills into the torso.
static func beats_of(events: Array) -> Array[Array]:
	var beats: Array[Array] = []
	var broke := -1
	for event: Dictionary in events:
		var spill: bool = event.type == "damage" and event.slot == "torso" and event.target == broke
		if beats.is_empty() or (event.type in ["damage", "miss"] and not spill):
			beats.append([])
		beats[-1].append(event)
		broke = event.target if event.type == "break" and event.slot != "torso" else -1
	return beats


func _attack(actor: Battler, action: Dictionary, events: Array) -> void:
	var element: String = action.get("element", "")
	var beats := beats_of(events)
	var arm: String = action.get("slot", "arm_r")
	actor.use_arm(arm)
	if action.kind == "strike_all":
		await _sweep(actor, element, beats)
		return
	var target := battlers[beats[0][0].target]
	var way := (target.home - actor.home).normalized()
	var melee := element in ["strike", "slash"]
	if melee:
		_frame_impact(target, actor.home)
		actor.play("walk")
		fx.dust(actor.position + Vector3.UP * 0.1)
		fx.speed_lines(target.spot("torso"), 0.55, 0.28)
		await _travel(actor, target.home - way * 0.92, 0.3, 0.12)
	else:
		_frame_shot(actor, target)
	for i in beats.size():
		if melee:
			actor.play("melee")
			await _wait(0.27)
			Audio.play("slash" if element == "slash" else "miss")
			await _wait(0.1)
		else:
			actor.play("ranged")
			await _wait(0.4)
			var hit: Dictionary = beats[i][0]
			var goal := target.spot(hit.get("slot", "torso")) + (Vector3.RIGHT * 0.7 if hit.type == "miss" else Vector3.ZERO)
			await _shoot(actor, target, actor.muzzle(arm, way), goal, element)
		await _land(actor, target, element, beats[i], way)
		await _wait(0.34 if i < beats.size() - 1 else 0.5)
	if melee:
		actor.play("walk")
		await _travel(actor, actor.home, 0.3, 0.1)
	actor.play("idle")


func _shoot(actor: Battler, target: Battler, muzzle: Vector3, goal: Vector3, element: String) -> void:
	if element == "spark":
		Audio.play("spark")
		_frame_impact(target, actor.home)
		for k in 3:
			fx.bolt(muzzle, goal, 0.42, 0.022, k * 0.05)
		await _wait(0.16)
		return
	Audio.play("shot")
	fx.tracers(muzzle, goal, 0.34)
	await _wait(0.12)
	_frame_impact(target, actor.home)
	await _wait(0.22)


## Kokoro finisher that reaches the whole rival team.
func _sweep(actor: Battler, element: String, beats: Array[Array]) -> void:
	var way := actor.forward()
	var line := battlers[beats[0][0].target].home.z
	var centre := Vector3(0, 0, line) - way * 1.7
	camera.frame(centre - way * 2.6 + Vector3(2.4, 2.1, 0), Vector3(0, 0.4, line), 48, true)
	camera.frame(centre - way * 2.2 + Vector3(2.0, 1.8, 0), Vector3(0, 0.4, line), 46, false, 1.4)
	actor.play("walk")
	await _travel(actor, centre, 0.42, 1.0)
	actor.play("melee")
	await _wait(0.36)
	fx.stroke(0, centre + Vector3.UP * 0.04, 3.2, Color("ffb648"), 0.7, true)
	fx.dust(centre + Vector3.UP * 0.1, 16, 3.0)
	camera.shake(0.06)
	for beat in beats:
		var target := battlers[beat[0].target]
		if element == "spark":
			fx.bolt(centre + Vector3.UP * 0.6, target.spot("torso"), 0.5, 0.022)
			Audio.play("spark")
		await _land(actor, target, element, beat, way)
		await _wait(0.1)
	await _wait(0.6)
	actor.play("walk")
	await _travel(actor, actor.home, 0.4, 0.4)
	actor.play("idle")


func _land(actor: Battler, target: Battler, element: String, beat: Array, way: Vector3) -> void:
	for event: Dictionary in beat:
		match event.type:
			"miss":
				Audio.play("miss")
				ui.overlay.say(target.spot("head"), I18n.text("Miss"), 38, Color("cfe3ef"), 0.9)
				_dodge(target)
			"damage":
				_hurt(target, element, event, way)
			"break":
				await _break(target, event.slot, way)
			"defeat":
				await _fall(target)
			"winding":
				if event.amount < 0:
					fx.siphon(target.spot("torso"), actor.spot("torso"), 0.6)
				_show_winding(event)


func _hurt(target: Battler, element: String, event: Dictionary, way: Vector3) -> void:
	var strong: bool = event.factor > 1.0 or event.amount >= target.fighter.parts[event.slot].max_hp * 0.34
	target.hp[event.slot] -= event.amount
	ui.refresh(target, true)
	var at := target.spot(event.slot)
	# A part about to break gets the small impact; the debris does the rest.
	fx.impact(element, at, strong and target.hp[event.slot] > 0, way)
	if strong:
		fx.speed_lines(at, 1.0, 0.3)
	Audio.play("heavy_hit" if strong else "hit")
	var tone := Color("ffd36b") if event.factor > 1.0 else (Color("c3c9da") if event.factor < 1.0 else Color("fff6dc"))
	ui.overlay.say(at, str(event.amount), 66 if strong else 52, tone)
	if event.factor != 1.0:
		ui.overlay.say(at, I18n.text("Effective!" if event.factor > 1.0 else "Resisted"), 26, tone, 0.9, 0.05)
	if "guard" not in target.marks:
		target.play("hit")
	camera.shake(0.05 if strong else 0.022)
	_freeze = 0.1 if strong else 0.055
	_update_score()
	moment.emit("impact")
	_recoil(target, way)


func _break(target: Battler, slot: String, way: Vector3) -> void:
	target.set_broken(slot, true)
	var tones: Array = KarakuriParts.PAINT.get(target.fighter.families[slot], BattleFx.STEEL)
	fx.shatter(target.spot(slot), tones, way)
	Audio.play("break")
	ui.overlay.say(target.spot(slot), I18n.text(BREAK_WORDS[slot]), 40, Color("ff7a5c"), 1.3, 0.08)
	camera.shake(0.09)
	_freeze = 0.16
	await _wait(0.12)
	moment.emit("break")


func _recoil(target: Battler, way: Vector3) -> void:
	await _travel(target, target.home + way * 0.14, 0.07)
	await _travel(target, target.home, 0.2)


func _dodge(target: Battler) -> void:
	fx.dust(target.home + Vector3.UP * 0.08, 5, 0.9)
	await _travel(target, target.home + Vector3.RIGHT * (-0.55 if target.home.x > 0.5 else 0.55), 0.12, 0.06)
	await _travel(target, target.home, 0.2)


func _fall(target: Battler) -> void:
	fx.set_dome(target, false)
	target.hp.torso = 0
	target.set_broken("torso", true)
	target.play("defeat")
	target.fallen = true
	var side := _side_of(target)
	camera.frame(target.home + side * 3.3 + target.forward() * 1.5 + Vector3.UP * 1.5, target.home + Vector3.UP * 0.4, 42, false, 5.0)
	ui.refresh(target, true)
	await _wait(0.35)
	fx.dust(target.global_position + Vector3.UP * 0.12, 12, 1.5)
	moment.emit("fall")
	await _wait(0.7)


func _show_winding(event: Dictionary) -> void:
	var who := battlers[event.target]
	who.winding = clampi(who.winding + int(event.amount), 0, Fighter.MAX_WINDING)
	ui.refresh(who)
	if event.amount != 0:
		ui.overlay.say(who.spot("head") + Vector3.UP * 0.15, I18n.text("%+d winding") % event.amount, 34, Color("ffc65c") if event.amount > 0 else Color("b8c4f2"))


func _support(actor: Battler, action: Dictionary, events: Array) -> void:
	_frame_support(actor, action, events)
	if action.id == "wind":
		actor.play("wind")
		Audio.play("wind")
		fx.winding(actor, 1.15)
		await _wait(0.75)
	if events.is_empty():
		ui.overlay.say(actor.spot("head"), I18n.text("No effect"), 32, Color("cfe3ef"))
	for event: Dictionary in events:
		if not event.has("target"):
			continue
		var who := battlers[event.target]
		match event.type:
			"winding":
				if event.amount < 0:
					Audio.play("spark")
					fx.siphon(who.spot("torso"), actor.spot("torso"), 0.8)
					await _wait(0.3)
				elif action.id != "wind":
					Audio.play("wind")
					fx.coil(who, Toon.BRASS, 0.8)
				_show_winding(event)
			"repair":
				# A repaired part works again even if it was at zero.
				if who.hp[event.slot] <= 0 and event.amount > 0:
					who.set_broken(event.slot, false)
				who.hp[event.slot] += event.amount
				Audio.play("repair")
				fx.mend(who.spot(event.slot))
				ui.overlay.say(who.spot(event.slot), "+%d %s" % [event.amount, I18n.text(UiTheme.SLOT_NAMES[event.slot])], 38, Color("a9e08c"))
				ui.refresh(who)
				_update_score()
			"status":
				_show_status(who, event.status)
		await _wait(0.16)
	moment.emit("support")
	await _wait(0.75)
	if action.kind not in ["guard", "guard_self", "guard_team"]:
		actor.play("idle")


## Looks at whoever receives the action when that is not only the actor.
func _frame_support(actor: Battler, action: Dictionary, events: Array) -> void:
	if action.id == "wind":
		# Three-quarter back view, where the winding port is.
		camera.frame(actor.home - actor.forward() * 1.5 + _side_of(actor) * 1.35 + Vector3.UP * 0.95, actor.home + Vector3.UP * 0.55, 42, true)
		return
	var others: Array[Battler] = []
	for event: Dictionary in events:
		if event.has("target") and event.target != actor.fighter.id and battlers[event.target] not in others:
			others.append(battlers[event.target])
	if others.is_empty():
		return
	var spread := others.size() > 1
	var middle := Vector3(0.0 if spread else others[0].home.x, 0.5, others[0].home.z)
	camera.frame(middle + others[0].forward() * (4.4 if spread else 2.6) + Vector3(0.9, 1.0 if spread else 0.5, 0), middle, 44, true)


func _show_status(who: Battler, status: String) -> void:
	if status in StatusCard.NOTES and status not in who.marks:
		who.marks.append(status)
	ui.refresh(who)
	var head := who.spot("head")
	match status:
		"guard":
			Audio.play("guard")
			who.play("guard")
			fx.set_dome(who, true)
			ui.overlay.say(head, I18n.text("Guard"), 34, Color("bfeefa"))
		"mark":
			Audio.play("spark")
			fx.seal(who)
			ui.overlay.say(head + Vector3.UP * 0.3, I18n.text("Marked"), 34, Color("ff9b7a"), 1.0, 0.1)
		"boost":
			Audio.play("skill")
			fx.coil(who, Toon.VERMILION)
			fx.sparks(who.spot("torso"), 12, Vector3.UP, 3.0)
			ui.overlay.say(head, I18n.text("Power"), 34, Color("ffb09a"))
		"focus":
			Audio.play("skill")
			fx.stroke(0, head, 0.42, Color("63e0f2"), 0.5)
			fx.coil(who, Color("63e0f2"))
			ui.overlay.say(head, I18n.text("Aim"), 34, Color("bfeefa"))
		"haste":
			Audio.play("skill")
			for i in 3:
				fx.stroke(0, who.global_position + Vector3.UP * (0.1 + i * 0.3), 0.9, Color("b5e36a"), 0.45, true, 0.0, i * 0.08)
			fx.dust(who.global_position + Vector3.UP * 0.1, 8, 2.0)
			ui.overlay.say(head, I18n.text("Haste"), 34, Color("d6f2a4"))
