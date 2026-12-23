class_name JournalScreen
extends UiBrowse
## Quests in progress and finished. Pressing one makes it the followed quest.

const PLACES := {"taller": "Tres Campanadas", "bazar": "Bazar Engranaje", "boutique": "Hilo & Vapor", "clinica": "Clínica de Cuerda", "plaza": "La plaza",
	"estadio": "Estadio Marea", "muelle": "Muelle 7", "santuario": "El santuario", "faro": "El faro", "teleferico": "El teleférico", "ramen": "Ramen Hamada"}


func _uses_stage() -> bool:
	return false


func _tab_list() -> Array:
	return [["flag", "En curso"], ["check", "Terminadas"]]


func _build() -> void:
	super()
	stage.get_parent().hide()
	list.columns = 1
	detail.custom_minimum_size.x = 640
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_stretch_ratio = 1.25
	set_title("El cuaderno de Aya", "Tu mamá anotaba ideas y manchas de té. Vos, lo que falta hacer.")
	set_hints([["ui_accept", "Seguir esta historia"], ["ui_cancel", "Cerrar"]])


func _empty_text() -> String:
	return "Todavía no terminaste ninguna historia." if tabs.current == 1 else "No queda nada pendiente. Disfrutá la tarde."


func _preferred_key() -> Variant:
	return session().state.tracked


func _items() -> Array:
	var game := session()
	var result := []
	for id in game.catalog.quests:
		if not (game.quests.is_done(id) if tabs.current == 1 else game.quests.is_active(id)):
			continue
		var quest: Dictionary = game.catalog.quests[id]
		var card := {"icon": "gear" if quest.main else "book", "tint": UiTheme.AMBER if quest.main else UiTheme.CYAN, "title": quest.name,
			"note": "Terminada" if tabs.current == 1 else game.quests.step(id).objective}
		if id == game.state.tracked:
			card.tag = "Siguiendo"
		result.append({"key": id, "card": card})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return game.catalog.quests[a.key].main and not game.catalog.quests[b.key].main)
	return result


func _show_entry(entry: Dictionary) -> void:
	var game := session()
	var quest: Dictionary = game.catalog.quests[entry.key]
	var done := game.quests.is_done(entry.key)
	var column := detail.blank()
	column.add_theme_constant_override("separation", 13)
	column.add_child(UiTheme.label("Historia principal" if quest.main else "Historia de barrio", 19, UiTheme.AMBER if quest.main else UiTheme.CYAN, "bold"))
	var title := UiTheme.paragraph(quest.name, 36, UiTheme.TEXT)
	title.add_theme_font_override("font", UiTheme.heading_font())
	column.add_child(title)
	column.add_child(UiTheme.paragraph(quest.desc, 21, UiTheme.SOFT))
	column.add_child(UiTheme.rule())
	var current: int = quest.steps.size() if done else int(game.state.quests[entry.key].step)
	for i in mini(current + 1, quest.steps.size()):
		var past := i < current
		var row := UiTheme.box(false, 14)
		row.add_child(UiIcon.make("check" if past else "flag", 26, UiTheme.GOOD if past else UiTheme.CYAN))
		var words := UiTheme.paragraph(quest.steps[i].objective, 21 if past else 24, UiTheme.SOFT if past else UiTheme.TEXT)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		column.add_child(row)
	if not done:
		var step := game.quests.step(entry.key)
		if step.has("point"):
			column.add_child(UiTheme.label(UiTheme.t("Lugar: %s") % UiTheme.t(PLACES.get(step.point, "Por la ciudad")), 20, UiTheme.TEXT, "bold"))
		if not game.quests.level_met(entry.key):
			column.add_child(UiTheme.paragraph(UiTheme.t("Te conviene llegar a artesano nivel %d. Un par de duelos en la calle alcanzan.") % step.min_level, 20, UiTheme.DANGER))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	column.add_child(UiTheme.rule())
	column.add_child(UiTheme.label("Recompensa", 19, UiTheme.SOFT, "bold"))
	var reward: Dictionary = quest.get("reward", {})
	var prizes := [UiTheme.t("%s ryo") % UiTheme.money(reward.get("ryo", 0)), UiTheme.t("%d xp") % reward.get("xp", 0)]
	for group in [["parts", game.catalog.parts], ["kokoros", game.catalog.kokoros], ["clothes", game.catalog.clothes]]:
		for id in reward.get(group[0], []):
			prizes.append((UiTheme.t("Kokoro %s") if group[0] == "kokoros" else "%s") % UiTheme.t(group[1][id].name))
	column.add_child(UiTheme.paragraph("  ·  ".join(prizes), 23))


func _activate(entry: Dictionary) -> void:
	follow(entry.key)


func follow(id: String) -> bool:
	if not session().track_quest(id):
		say("Esa historia ya terminó.")
		return false
	UiFx.play("accept")
	changed()
	say("Anotado. Te marco el camino en el mapa.", true)
	return true
