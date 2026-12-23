class_name UiSections
extends RefCounted
## Blocks shared by the title and pause screens: save slots, options and the controls table.

const CONTROLS := [["move_forward", "Caminar"], ["run", "Correr"], ["jump", "Saltar"], ["interact", "Hablar / usar"], ["map", "Mapa"], ["journal", "Cuaderno"],
	["workshop", "Mesa de trabajo"], ["pause", "Pausa"], ["tab_left", "Pestaña anterior"], ["tab_right", "Pestaña siguiente"], ["ui_accept", "Aceptar"], ["ui_cancel", "Volver"]]


## Cards for the save slots. In load mode empty slots are disabled. chosen receives (slot, summary).
static func slots(saving: bool, chosen: Callable) -> VBoxContainer:
	var column := UiTheme.box(true, 12) as VBoxContainer
	for slot in SaveRepository.SLOTS:
		if saving and slot == "auto":
			continue
		var info: Dictionary = Game.saves.summary(slot)
		var card := UiCard.create(slot, {"icon": "gear" if slot == "auto" else "book", "tint": UiTheme.CYAN,
			"title": "Autoguardado" if slot == "auto" else UiTheme.t("Ranura %s") % slot, "note": describe(info),
			"tag": "" if info.is_empty() else _date(info.saved_at), "tag_color": UiTheme.CYAN, "locked": info.is_empty() and not saving}, chosen.bind(slot, info))
		if info.is_empty() and not saving:
			card.disabled = true
			card.focus_mode = Control.FOCUS_NONE
		column.add_child(card)
	return column


static func describe(info: Dictionary) -> String:
	if info.is_empty():
		return UiTheme.t("Vacía")
	return UiTheme.t("%s · nivel %d · %s ryo · %s") % [info.name, info.level, UiTheme.money(info.ryo), played(info.play_seconds)]


static func played(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	return UiTheme.t("%d min") % minutes if minutes < 60 else UiTheme.t("%d h %02d min") % [minutes / 60, minutes % 60]


## Slot with the most recent save, or "" if there is none.
static func latest_slot() -> String:
	var best := ""
	var when := ""
	for slot in SaveRepository.SLOTS:
		var info: Dictionary = Game.saves.summary(slot)
		if not info.is_empty() and (best == "" or str(info.saved_at) > when):
			best = slot
			when = str(info.saved_at)
	return best


static func _date(stamp: String) -> String:
	var parts := stamp.split(" ")
	var day := parts[0].split("-")
	if I18n.language() == "en" and day.size() == 3:
		day = PackedStringArray([day[0], day[2], day[1]])
	return "%s/%s %s" % [day[2], day[1], parts[1].left(5)] if parts.size() == 2 and day.size() == 3 else ""


static func options() -> VBoxContainer:
	var column := UiTheme.box(true, 12) as VBoxContainer
	var levels := range(0, 101, 10).map(func(v: int) -> Dictionary: return {"value": v, "label": "%d %%" % v if v > 0 else "Sin sonido"})
	for row in [["master", "Volumen general"], ["music", "Música"], ["effects", "Efectos"]]:
		if UiSettings.bus(row[0]) >= 0:
			column.add_child(_option(row[0], row[1], levels))
	column.add_child(language())
	if not OS.has_feature("mobile"):
		column.add_child(_option("fullscreen", "Pantalla", [{"value": false, "label": "Ventana"}, {"value": true, "label": "Completa"}]))
	column.add_child(_option("sharp", "Imagen", [{"value": false, "label": "Más fluida"}, {"value": true, "label": "Más nítida"}]))
	column.add_child(_option("camera_speed", "Velocidad de cámara", range(40, 201, 20).map(func(v: int) -> Dictionary: return {"value": v, "label": "%d %%" % v})))
	column.add_child(_option("invert_y", "Cámara vertical", [{"value": false, "label": "Normal"}, {"value": true, "label": "Invertida"}]))
	column.add_child(_option("text_speed", "Texto", [{"value": 0, "label": "Tranquilo"}, {"value": 1, "label": "Normal"}, {"value": 2, "label": "Rápido"}, {"value": 3, "label": "Al instante"}]))
	if Game.session:
		column.add_child(UiCycler.make("Guardado automático", [{"value": GameState.Autosave.OFF, "label": "No"}, {"value": GameState.Autosave.ON, "label": "Después de cada duelo"}],
			Game.session.state.autosave, func(v: Variant) -> void: Game.session.state.autosave = v))
	return column


## The caption is bilingual so it can be found from either language.
static func language() -> UiCycler:
	var choices := I18n.LANGUAGES.keys().map(func(code: String) -> Dictionary: return {"value": code, "label": I18n.LANGUAGES[code]})
	return UiCycler.make("Idioma / Language", choices, I18n.language(), func(code: Variant) -> void: I18n.set_language(code))


static func _option(key: String, caption: String, choices: Array) -> UiCycler:
	return UiCycler.make(caption, choices, UiSettings.value(key), func(v: Variant) -> void: UiSettings.set_value(key, v))


static func controls() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 60)
	grid.add_theme_constant_override("v_separation", 9)
	for title in ["Acción", "Teclado", "Joystick"]:
		grid.add_child(UiTheme.label(title, 21, UiTheme.CYAN, "heading"))
	for row in CONTROLS:
		var caption := UiTheme.label(row[1], 20, UiTheme.TEXT, "bold")
		caption.custom_minimum_size.x = 250
		grid.add_child(caption)
		if row[0] == "move_forward":
			grid.add_child(UiTheme.label("W A S D o flechas", 20))
			grid.add_child(UiTheme.label("Palanca izquierda", 20))
		else:
			grid.add_child(_key(row[0], false))
			grid.add_child(_key(row[0], true))
	grid.add_child(UiTheme.label("Mirar", 20, UiTheme.TEXT, "bold"))
	grid.add_child(UiTheme.label("Mouse", 20))
	grid.add_child(UiTheme.label("Palanca derecha", 20))
	return grid


static func _key(action: String, pad: bool) -> UiGlyph:
	var glyph := UiGlyph.make_fixed(action, pad)
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return glyph
