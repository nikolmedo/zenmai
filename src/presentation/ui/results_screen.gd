class_name ResultsScreen
extends UiScreen
## What a duel left: experience, ryo, levels and loot. Closes with accept or cancel.

var _next: UiButton
var _report := {}


func _build() -> void:
	set_hints([["ui_accept", "Seguir"]])
	loosen_header()


func _snapshot() -> Dictionary:
	return {"report": _report}


func _restore(state: Dictionary) -> void:
	if not state.report.is_empty():
		open(state.report)


## report comes from GameSession.finish_battle().
func open(report: Dictionary) -> void:
	prepare()
	_report = report
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var won: bool = report.won
	set_title("¡Victoria!" if won else "Esta vez no", "Se oye el tictac hasta en la vereda." if won else "Un tropiezo también se anota en el cuaderno.")
	refresh_wallet()
	var game := session()
	var stage := UiStage.make(440)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(stage)
	show_backdrop(stage)
	var families := {}
	var broken := []
	for slot in Catalog.SLOTS:
		var item := game.state.equipped_part(slot)
		families[slot] = game.catalog.parts[item.id].family
		if item.damage >= game.part_max_hp(item):
			broken.append(slot)
	stage.show_karakuri(families, Color(game.catalog.kokoros[game.state.kokoro().id].color), broken)
	stage.react("victory" if won else "idle")
	body.add_child(_levels_panel(report))
	var right := UiTheme.box(true, 16)
	right.custom_minimum_size.x = 440
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var loot := 0
	for id in report.get("parts", []):
		var data: Dictionary = game.catalog.parts[id]
		right.add_child(_prize({"icon": data.slot, "slot": data.slot, "family": data.family, "tint": UiTheme.ELEMENTS[data.element], "title": data.name, "note": UiTheme.t("%s · pieza nueva") % UiTheme.t(data.family_name)}))
		loot += 1
	for id in report.get("kokoros", []):
		var data: Dictionary = game.catalog.kokoros[id]
		right.add_child(_prize({"icon": "kokoro", "kokoro": id, "tint": Color(data.color), "title": UiTheme.t("Kokoro %s") % UiTheme.t(data.name), "note": UiTheme.t("%s · corazón nuevo") % UiTheme.t(data.temper)}))
		loot += 1
	if loot == 0:
		var hint := UiTheme.panel()
		hint.add_child(UiTheme.paragraph("Revisá tus piezas antes del próximo duelo. En la clínica las dejan como nuevas." if won
			else "Hisa te remienda gratis hasta la mitad en el taller. Después, revancha.", 21, UiTheme.SOFT))
		right.add_child(hint)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(gap)
	_next = UiButton.make("Seguir", close, true)
	_next.custom_minimum_size.y = 64
	_next.sound = ""
	right.add_child(_next)
	focus_first()


func _levels_panel(report: Dictionary) -> PanelContainer:
	var game := session()
	var panel := UiTheme.panel({"pad": Vector2(34, 28)})
	panel.custom_minimum_size.x = 470
	var column := UiTheme.box(true, 13)
	panel.add_child(column)
	for row in [["level", "Experiencia", UiTheme.t("+%s xp") % UiTheme.money(report.xp)], ["ryo", "Premio", UiTheme.t("+%s ryo") % UiTheme.money(report.ryo)]]:
		var line := UiTheme.box(false, 14)
		line.add_child(UiIcon.make(row[0], 30, UiTheme.CYAN))
		var caption := UiTheme.label(row[1], 23)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(caption)
		line.add_child(UiTheme.label(row[2], 30, UiTheme.TEXT, "heading"))
		column.add_child(line)
	column.add_child(UiTheme.rule())
	var rows := [["trainer", "Artesano", game.state.trainer, "trainer"], ["kokoro", UiTheme.t("Kokoro %s") % UiTheme.t(game.catalog.kokoros[game.state.kokoro().id].name), game.state.kokoro(), "kokoro"]]
	for slot in Catalog.SLOTS:
		rows.append([slot, game.catalog.parts[game.state.equipped_part(slot).id].name, game.state.equipped_part(slot), "part"])
	for row in rows:
		var gained: int = report.levels.get(row[0], 0)
		var item: Dictionary = row[2]
		var line := UiTheme.box(false, 12)
		line.add_child(UiIcon.make("key" if row[0] == "trainer" else row[0], 26, UiTheme.CYAN))
		var caption := UiTheme.label(row[1], 20, UiTheme.TEXT, "bold")
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.add_child(caption)
		if gained > 0:
			line.add_child(UiSeal.make("+%d" % gained, UiTheme.AMBER, 17))
		line.add_child(UiTheme.label(UiTheme.t("Nv. %d") % item.level, 21, UiTheme.CYAN, "heading"))
		column.add_child(line)
		var top: bool = item.level >= Progression.CAPS[row[3]]
		var bar := UiStatBar.make(0.0, UiTheme.AMBER if gained > 0 else UiTheme.CYAN, 8)
		column.add_child(bar)
		bar.ready.connect(bar.set_ratio.bind(1.0 if top else float(item.xp) / Progression.needed(row[3], item.level)))
	return panel


func _prize(data: Dictionary) -> UiCard:
	var card := UiCard.create("", data, func() -> void: pass)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


func _first_focus() -> Control:
	return _next
