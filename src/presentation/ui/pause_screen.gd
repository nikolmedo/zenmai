class_name PauseScreen
extends UiScreen
## Pause menu. Saves and loads by itself through Game, then reports with action(id):
## "continue", "saved", "loaded" (Game.session is new: rebuild the world), "quit" (back to the title), "desktop".

signal action(id: String)

var section := ""
var _menu: VBoxContainer
var _panel: PanelContainer
var _content: VBoxContainer


func _build() -> void:
	set_title("Pause", "The city can wait. It isn't going anywhere.")
	_menu = UiTheme.box(true, 13) as VBoxContainer
	_menu.custom_minimum_size.x = 340
	body.add_child(_menu)
	for row in [["continue", "Continue"], ["save", "Save"], ["load", "Load"], ["controls", "Controls"], ["options", "Options"], ["exit", "Exit"]]:
		var button := UiButton.make(row[1], _pick.bind(row[0]), row[0] == "continue")
		button.name = row[0]
		button.custom_minimum_size.y = 60
		_menu.add_child(button)
	loosen_header()
	_panel = UiTheme.panel({"pad": Vector2(36, 28)})
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_panel)
	_content = UiTheme.box(true, 16) as VBoxContainer
	_panel.add_child(_content)
	show_section("")


func _snapshot() -> Dictionary:
	return {"section": section}


func _restore(state: Dictionary) -> void:
	show_section(state.section)


func _pick(id: String) -> void:
	if id == "continue":
		close()
	else:
		show_section(id)


func close() -> void:
	action.emit("continue")
	super()


func show_section(id: String) -> void:
	section = id
	for button in _menu.get_children():
		if button.name == id and id != "":
			for state in ["normal", "hover"]:
				button.add_theme_stylebox_override(state, UiNotch.make({"fill": UiTheme.TEXT, "pad": Vector2(22, 9)}))
		else:
			for state in ["normal", "hover"]:
				button.remove_theme_stylebox_override(state)
		for ink in ["font_color", "font_hover_color", "font_focus_color"]:
			if button.name == id and id != "":
				button.add_theme_color_override(ink, UiTheme.DEEP)
			else:
				button.remove_theme_color_override(ink)
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	set_hints([["ui_accept", "Select"], ["ui_cancel", "Keep playing" if id == "" else "Back"]])
	if id == "":
		_home()
		return
	_content.add_child(UiTheme.label({"save": "Save game", "load": "Load game", "controls": "Controls", "options": "Options", "exit": "Exit"}[id], 32, UiTheme.TEXT, "heading"))
	match id:
		"save":
			_content.add_child(UiSections.slots(true, _save_asked))
		"load":
			_content.add_child(UiSections.slots(false, _load_asked))
		"controls":
			_content.add_child(UiSections.controls())
		"options":
			_content.add_child(UiSections.options())
		"exit":
			_content.add_child(UiTheme.paragraph("Anything you haven't saved will be lost.", 21, UiTheme.SOFT))
			var column := UiTheme.box(true, 14)
			column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			_content.add_child(column)
			for row in [["save", "Save first", show_section.bind("save")], ["quit", "Go to title", action.emit.bind("quit")], ["desktop", "Quit game", action.emit.bind("desktop")]]:
				var button := UiButton.make(row[1], row[2])
				button.custom_minimum_size = Vector2(340, 58)
				column.add_child(button)
	focus_first()


func _home() -> void:
	var game := session()
	if game == null:
		return
	var row := UiTheme.box(false, 30)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(row)
	var stage := UiStage.make(420)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(stage)
	stage.show_human(game.state.look)
	var words := UiTheme.box(true, 12)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	var who := UiTheme.label("", 36, UiTheme.TEXT, "heading")
	who.text = game.state.trainer.name # never translated
	words.add_child(who)
	words.add_child(UiTheme.label(UiTheme.t("%s played") % UiSections.played(game.state.play_seconds), 20, UiTheme.SOFT))
	words.add_child(UiTheme.rule())
	if game.state.tracked != "" and game.quests.is_active(game.state.tracked):
		words.add_child(UiTheme.label("Right now", 20, UiTheme.AMBER, "bold"))
		var quest := UiTheme.paragraph(game.catalog.quests[game.state.tracked].name, 27, UiTheme.TEXT)
		quest.add_theme_font_override("font", UiTheme.heading_font())
		words.add_child(quest)
		words.add_child(UiTheme.paragraph(game.quests.step(game.state.tracked).objective, 20))
		words.add_child(UiTheme.rule())
	words.add_child(UiTheme.paragraph(UiTheme.t("%d parts and %d kokoros in the workshop") % [game.state.parts.size(), game.state.kokoros.size()], 20, UiTheme.SOFT))


func _save_asked(slot: String, info: Dictionary) -> void:
	if info.is_empty():
		save(slot)
	else:
		confirm(UiTheme.t("Slot %s holds %s's game, level %d. Overwrite it?") % [slot, info.name, info.level], "Save here", save.bind(slot))


func save(slot: String) -> bool:
	if not Game.save_slot(slot):
		say("Couldn't save. Check that there's space on the disk.")
		return false
	show_section("save")
	for card in _content.get_child(1).get_children():
		if card.key == slot and is_inside_tree():
			card.grab_focus()
	say("Saved. You can breathe.", true)
	UiFx.stamp(_panel, "Saved")
	action.emit("saved")
	return true


func _load_asked(slot: String, _info: Dictionary) -> void:
	confirm("Load this game? Anything you haven't saved will be lost.", "Load", load_slot.bind(slot))


func load_slot(slot: String) -> bool:
	if not Game.load_slot(slot):
		say("That save couldn't be opened.")
		return false
	action.emit("loaded")
	return true


func _first_focus() -> Control:
	if section != "":
		var holder: Control = _content.get_child(_content.get_child_count() - 1)
		for child in holder.get_children():
			if child is Control and child.focus_mode == Control.FOCUS_ALL:
				return child
		return _menu.get_node(section)
	return _menu.get_child(0)


func _cancel() -> void:
	if section == "":
		close()
		return
	var from := section
	UiFx.play("cancel")
	show_section("")
	_menu.get_node(from).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	# On a gamepad the pause button is not the cancel button; it always resumes.
	if is_visible_in_tree() and _confirm == null and event.is_action_pressed("pause") and not event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	super(event)
