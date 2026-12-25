extends Node
## Root scene. Switches between title, creation, city and battle.

var _current: Node
var _explore: ExploreScene


func _ready() -> void:
	get_tree().auto_accept_quit = true
	show_title()


func show_title() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_drop_city()
	var title := TitleScreen.new()
	title.new_game.connect(show_creation)
	title.load_requested.connect(func(slot: String):
		if Game.load_slot(slot):
			await enter_city())
	title.quit_requested.connect(func(): get_tree().quit())
	_swap(title)
	Audio.music("title")


func show_creation() -> void:
	var creation := CreationScreen.new()
	creation.connect("closed", show_title)
	creation.finished.connect(func(player_name: String, look: Dictionary, kokoro_id: String, starter: String):
		Game.start_new(player_name, look, kokoro_id, starter)
		await enter_city()
		_prologue())
	_swap(creation)


func enter_city() -> void:
	_drop_city()
	_swap(_loading_card())
	# Two frames so the card is on screen before the city blocks the main thread.
	await get_tree().process_frame
	await get_tree().process_frame
	_explore = ExploreScene.new()
	_explore.battle_requested.connect(start_battle)
	_explore.title_requested.connect(show_title)
	_explore.reload_requested.connect(enter_city)
	# The card stays up, over the town, until whoever stands in sight of the start has taken their place.
	var cover := CanvasLayer.new()
	cover.layer = 20
	add_child(cover)
	_current.reparent(cover)
	_current = null
	_swap(_explore)
	var town := _explore
	for wait in 300:
		if not is_instance_valid(town) or town.peopled:
			break
		await get_tree().process_frame
	cover.queue_free()


func start_battle(rival_id: String, quest_id := "") -> void:
	_explore.remember_position()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	remove_child(_explore)
	var battle := BattleScene.new()
	_current = battle
	add_child(battle)
	battle.finished.connect(_battle_done.bind(rival_id, quest_id), CONNECT_ONE_SHOT)
	battle.start(rival_id, randi())


func _battle_done(report: Dictionary, rival_id: String, quest_id: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var results := ResultsScreen.new()
	layer.add_child(results)
	results.open(report)
	await results.closed
	layer.queue_free()
	_current.queue_free()
	_current = _explore
	add_child(_explore)
	_explore.resume()
	var rival: Dictionary = Game.catalog.rivals[rival_id]
	if report.won or rival.has("victory"):
		await _explore.say([[rival.name, rival.defeat if report.won else rival.victory]])
	if report.won and quest_id != "":
		await _explore.complete_step(quest_id)
	else:
		Game.autosave()
	await _explore.offer_autosave()


func _loading_card() -> Control:
	var card := ColorRect.new()
	card.color = Color("f3eddc")
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.text = tr("Winding up the city...")
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Toon.INDIGO)
	card.add_child(label)
	return card


func _prologue() -> void:
	await _explore.say([
		["", "Shiokaze, summer. Ten years ago, the Great Clock stopped at 11:11."],
		["", "That night Aya, the lighthouse clockmaker, didn't come home."],
		["", "You've lived with Grandma Hisa at the Three Chimes workshop ever since. Today, at last, you get your first karakuri."],
	])


func _swap(next: Node) -> void:
	if _current and is_instance_valid(_current):
		_current.queue_free()
	_current = next
	add_child(next)


func _drop_city() -> void:
	if _explore and is_instance_valid(_explore) and _explore != _current:
		_explore.queue_free()
	_explore = null
