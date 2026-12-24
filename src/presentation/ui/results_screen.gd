class_name ResultsScreen
extends UiScreen
## What a duel left: experience, ryo, levels and loot. Closes with accept or cancel.

var _next: UiButton
var _report := {}


func _build() -> void:
	set_hints([["ui_accept", "Carry on"]])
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
	set_title("Victory!" if won else "Not this time", "You can hear the ticking from the sidewalk." if won else "A stumble goes in the notebook too.")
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
		right.add_child(_prize({"icon": data.slot, "slot": data.slot, "family": data.family, "tint": UiTheme.ELEMENTS[data.element], "title": data.name, "note": UiTheme.t("%s · new part") % UiTheme.t(data.family_name)}))
		loot += 1
	for id in report.get("kokoros", []):
		var data: Dictionary = game.catalog.kokoros[id]
		right.add_child(_prize({"icon": "kokoro", "kokoro": id, "tint": Color(data.color), "title": UiTheme.t("%s kokoro") % UiTheme.t(data.name), "note": UiTheme.t("%s · new heart") % UiTheme.t(data.temper)}))
		loot += 1
	if loot == 0:
		var hint := UiTheme.panel()
		hint.add_child(UiTheme.paragraph("Check your parts before the next duel. The clinic makes them good as new." if won
			else tip_text(report.get("tip", {})), 21, UiTheme.SOFT))
		right.add_child(hint)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(gap)
	_next = UiButton.make("Carry on", close, true)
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
	for row in [["level", "Experience", UiTheme.t("+%s xp") % UiTheme.money(report.xp)], ["ryo", "Prize", UiTheme.t("+%s ryo") % UiTheme.money(report.ryo)]]:
		var line := UiTheme.box(false, 14)
		line.add_child(UiIcon.make(row[0], 30, UiTheme.CYAN))
		var caption := UiTheme.label(row[1], 23)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(caption)
		line.add_child(UiTheme.label(row[2], 30, UiTheme.TEXT, "heading"))
		column.add_child(line)
	for bonus in _bonuses(report):
		var line := UiTheme.box(false, 14)
		line.add_child(UiIcon.make("check" if bonus[2] else "flag", 26, UiTheme.GOOD if bonus[2] else UiTheme.SOFT))
		var caption := UiTheme.paragraph(bonus[0], 19, UiTheme.TEXT if bonus[2] else UiTheme.SOFT)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(caption)
		line.add_child(UiTheme.label(bonus[1], 22, UiTheme.AMBER if bonus[2] else UiTheme.SOFT, "heading"))
		column.add_child(line)
	column.add_child(UiTheme.rule())
	var rows := [["trainer", "Artisan", game.state.trainer, "trainer"], ["kokoro", UiTheme.t("%s kokoro") % UiTheme.t(game.catalog.kokoros[game.state.kokoro().id].name), game.state.kokoro(), "kokoro"]]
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
		line.add_child(UiTheme.label(UiTheme.t("Lv. %d") % item.level, 21, UiTheme.CYAN, "heading"))
		column.add_child(line)
		var top: bool = item.level >= Progression.CAPS[row[3]]
		var bar := UiStatBar.make(0.0, UiTheme.AMBER if gained > 0 else UiTheme.CYAN, 8)
		column.add_child(bar)
		bar.ready.connect(bar.set_ratio.bind(1.0 if top else float(item.xp) / Progression.needed(row[3], item.level)))
	return panel


## Extras already counted in the prize: [caption, amount, earned].
func _bonuses(report: Dictionary) -> Array:
	var list := []
	if report.get("first", false):
		list.append([UiTheme.t("First win over this rival"), "+%d %%" % roundi(GameSession.FIRST_WIN_BONUS * 100), true])
	var challenge: Dictionary = report.get("challenge", {})
	if not challenge.is_empty():
		var met: bool = challenge.met
		list.append([UiTheme.t("Challenge: %s") % BattleUi.challenge_text(challenge), "+%d %%" % roundi(GameSession.CHALLENGE_BONUS * 100) if met else "—", met])
	return list


## What to try after a defeat, from GameSession's tip.
static func tip_text(tip: Dictionary) -> String:
	var patch := UiTheme.t("Hisa patches you up to half for free at the workshop. Then, a rematch.")
	match tip.get("kind", ""):
		"repair":
			return UiTheme.t("You went in with damaged parts. Hisa patches you up to half for free, and the clinic does the rest.")
		"element":
			return UiTheme.t("%s armor gives way to %s attacks. Look for one at the bazaar or among your spare parts.") % [UiTheme.t(tip.family), UiTheme.t(UiTheme.ELEMENT_NAMES[tip.element])] + " " + patch
		"level":
			return UiTheme.t("That rival fights at level %d. A few street duels will close the gap.") % tip.level + " " + patch
		"aim":
			return UiTheme.t("Every working arm covers the torso. Break the arms first, or the legs to steal turns.") + " " + patch
	return patch


func _prize(data: Dictionary) -> UiCard:
	var card := UiCard.create("", data, func() -> void: pass)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


func _first_focus() -> Control:
	return _next
