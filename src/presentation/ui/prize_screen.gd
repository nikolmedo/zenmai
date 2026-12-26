class_name PrizeScreen
extends UiScreen
## What a finished story hands over, already tried on. Closes with accept or cancel.

var _next: UiButton
var _quest := {}
var _gains := {}


func _build() -> void:
	set_hints([["ui_accept", "Carry on"]])
	loosen_header()


func _snapshot() -> Dictionary:
	return {"quest": _quest, "gains": _gains}


func _restore(state: Dictionary) -> void:
	if not state.gains.is_empty():
		open(state.quest, state.gains)


## gains comes from GameSession.advance_quest().
func open(quest: Dictionary, gains: Dictionary) -> void:
	prepare()
	_quest = quest
	_gains = gains
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	set_title(quest.name, "Chapter complete")
	refresh_wallet()
	var stage := UiStage.make(620)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_stretch_ratio = 1.4
	body.add_child(stage)
	show_backdrop(stage)
	_try_on(stage)
	var right := UiTheme.box(true, 16)
	right.custom_minimum_size.x = 520
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var sum := UiTheme.panel()
	var lines := UiTheme.box(true, 6)
	sum.add_child(lines)
	lines.add_child(UiTheme.label("%s  ·  %s" % [UiTheme.t("+%s ryo") % UiTheme.money(gains.ryo), UiTheme.t("+%s xp") % UiTheme.money(gains.xp)], 28, UiTheme.TEXT, "heading"))
	if gains.levels > 0:
		lines.add_child(UiTheme.label(UiTheme.t("You are now a level %d artisan") % session().state.trainer.level, 21, UiTheme.CYAN, "bold"))
	lines.add_child(UiTheme.paragraph("It's waiting at the workbench." if gains.clothes.is_empty() else "Clothes go to your closet, the rest to the workbench.", 19, UiTheme.SOFT))
	right.add_child(sum)
	for card in Prizes.cards(session(), gains):
		right.add_child(card)
	var arrivals := Prizes.arrivals_text(gains.arrivals)
	if arrivals != "":
		var news := UiTheme.panel()
		news.add_child(UiTheme.paragraph(arrivals, 20, UiTheme.AMBER))
		right.add_child(news)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(gap)
	_next = UiButton.make("Carry on", close, true)
	_next.custom_minimum_size.y = 64
	_next.sound = ""
	right.add_child(_next)
	focus_first()


## The player in the new clothes when that is all there is; otherwise the karakuri with its new parts and heart.
func _try_on(stage: UiStage) -> void:
	var game := session()
	if _gains.parts.is_empty() and _gains.kokoros.is_empty() and _gains.gadgets.is_empty():
		var look := game.state.look.duplicate()
		for id: String in _gains.clothes:
			look[game.catalog.clothes[id].slot] = game.catalog.clothes[id].value
		stage.show_human(look)
		stage.react("cheer")
		return
	var families := {}
	for slot in Catalog.SLOTS:
		families[slot] = game.catalog.parts[game.state.equipped_part(slot).id].family
	for id: String in _gains.parts:
		families[game.catalog.parts[id].slot] = game.catalog.parts[id].family
	var kokoro: String = _gains.kokoros[0] if not _gains.kokoros.is_empty() else game.state.kokoro().id
	stage.show_karakuri(families, Color(game.catalog.kokoros[kokoro].color))
	stage.react("victory")


func _first_focus() -> Control:
	return _next
