class_name UiDetail
extends PanelContainer
## Right-hand sheet describing the focused item, with deltas against what is in use.

const KINDS := {"attack": "Daño", "guard": "Protección", "focus": "Puntería", "repair": "Reparación", "drain": "Drenaje"}
const MODS := {"power": "Potencia", "armor": "Armadura", "speed": "Velocidad", "accuracy": "Precisión"}

var _column: BoxContainer


static func make(width := 430.0) -> UiDetail:
	var node := UiDetail.new()
	node.custom_minimum_size.x = width
	node.add_theme_stylebox_override("panel", UiNotch.make({"fill": UiTheme.SHEET, "notch": 14.0, "bolts": true, "pad": Vector2(28, 22), "drop": Vector2(4, 5)}))
	# The scroll keeps long sheets from stretching the page.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	node.add_child(scroll)
	node._column = UiTheme.box(true, 9)
	node._column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node._column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(node._column)
	return node


func clear() -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()


## Empties the sheet and returns its column so a screen can write its own content.
func blank() -> BoxContainer:
	clear()
	return _column


## Summary of a starter karakuri: five parts of one family.
func show_starter(session: GameSession, family: String, note: String) -> void:
	clear()
	var parts: Dictionary = session.catalog.parts
	var torso: Dictionary = parts[family + "_torso"]
	_heading(torso.family_name, UiTheme.t("Elemento: %s") % UiTheme.t(UiTheme.ELEMENT_NAMES[torso.element]).to_lower(), torso.element)
	_column.add_child(UiTheme.paragraph(note, 19, UiTheme.SOFT))
	_column.add_child(UiTheme.rule())
	var armor := 0
	for slot in Catalog.SLOTS:
		armor += session.part_max_hp({"id": "%s_%s" % [family, slot], "level": 1})
	for bar in [["Armadura", armor, 460.0], ["Velocidad", parts[family + "_legs"].speed, 18.0], ["Esquive", parts[family + "_legs"].evasion, 22.0]]:
		var row := UiTheme.box(false, 12)
		var title := UiTheme.label(bar[0], 20)
		title.custom_minimum_size.x = 104
		row.add_child(title)
		row.add_child(UiStatBar.make(bar[1] / bar[2], UiTheme.INDIGO, 14))
		var number := UiTheme.label(str(int(bar[1])), 21, UiTheme.INK, "heading")
		number.custom_minimum_size.x = 44
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		_column.add_child(row)
	_column.add_child(UiTheme.rule())
	for slot in ["head", "arm_r", "arm_l"]:
		var action: Dictionary = parts["%s_%s" % [family, slot]].action
		var row := UiTheme.box(false, 10)
		row.add_child(UiIcon.make(slot, 24, UiTheme.ELEMENTS.get(action.element, UiTheme.INDIGO)))
		row.add_child(_wide(UiTheme.label(action.name, 20, UiTheme.INK, "bold")))
		row.add_child(UiTheme.label("%s %d" % [UiTheme.t(KINDS[action.kind]), _power(action, 1)], 18, UiTheme.SOFT))
		_column.add_child(row)
	_spacer()
	_column.add_child(UiWheel.make(torso.element))


func show_note(title: String, text: String) -> void:
	clear()
	_column.add_child(UiTheme.label(title, 28, UiTheme.INDIGO, "heading"))
	_column.add_child(UiTheme.paragraph(text, 20, UiTheme.SOFT))


## reference is the equipped item to compare with; pass {} to hide deltas.
func show_part(session: GameSession, item: Dictionary, reference: Dictionary, call := "", footer := "", can := true) -> void:
	clear()
	var data: Dictionary = session.catalog.parts[item.id]
	_heading(data.name, "%s · %s" % [UiTheme.t(data.family_name), UiTheme.t(UiTheme.SLOT_NAMES[data.slot])], data.element)
	_column.add_child(UiTheme.paragraph(data.desc, 18, UiTheme.SOFT))
	_column.add_child(UiTheme.rule())
	var other: Dictionary = session.catalog.parts[reference.id] if not reference.is_empty() else {}
	var grid := _grid()
	var full := session.part_max_hp(item)
	_stat(grid, "Armadura", full, session.part_max_hp(reference) if other else null)
	if data.has("speed"):
		_stat(grid, "Velocidad", data.speed, other.get("speed"))
		_stat(grid, "Esquive", data.evasion, other.get("evasion"), " %")
	if data.has("action"):
		var action: Dictionary = data.action
		var row := UiTheme.box(false, 10)
		row.add_child(UiIcon.make(action.element if action.element else "key", 24, UiTheme.ELEMENTS.get(action.element, UiTheme.INDIGO)))
		row.add_child(UiTheme.label(action.name, 22, UiTheme.INK, "bold"))
		_column.add_child(row)
		grid = _grid()
		var theirs: Dictionary = other.get("action", {})
		var same: bool = theirs.get("kind", "") == action.kind
		_stat(grid, KINDS[action.kind], _power(action, item.level), _power(theirs, reference.level) if same else null)
		if action.accuracy > 0:
			_stat(grid, "Precisión", action.accuracy, theirs.accuracy if same else null, " %")
		_stat(grid, "Cuerda", action.cost, theirs.get("cost"), "", true)
	_level(item, "part")
	if item.get("damage", 0) > 0:
		var left := maxi(full - int(item.damage), 0)
		var text := "Rota: sin reparar no puede usar su acción" if left == 0 and data.has("action") else ("Rota" if left == 0 else UiTheme.t("Le queda %d de %d") % [left, full])
		_column.add_child(UiTheme.label(text, 18, UiTheme.SEAL_TEXT if left == 0 else UiTheme.INK, "bold"))
		_column.add_child(UiStatBar.make(float(left) / full, UiStatBar.health_color(float(left) / full), 12))
	_spacer()
	_column.add_child(UiWheel.make(data.element))
	_call(call, footer, can)


func show_kokoro(session: GameSession, item: Dictionary, call := "", footer := "", can := true) -> void:
	clear()
	var data: Dictionary = session.catalog.kokoros[item.id]
	_heading(UiTheme.t("Kokoro %s") % UiTheme.t(data.name), UiTheme.t("Carácter: %s") % UiTheme.t(data.temper).to_lower(), "", Color(data.color))
	_column.add_child(UiTheme.paragraph("«%s»" % UiTheme.t(data.desc), 19, UiTheme.SOFT))
	_column.add_child(UiTheme.rule())
	var grid := _grid()
	for mod in data.mods:
		var amount: float = data.mods[mod]
		grid.add_child(_wide(UiTheme.label(MODS.get(mod, mod), 20)))
		grid.add_child(UiTheme.label("%+d %%" % roundi(amount * 100.0), 21, UiTheme.GOOD if amount > 0 else UiTheme.SEAL_TEXT, "heading"))
		grid.add_child(Control.new())
	_level(item, "kokoro")
	_column.add_child(UiTheme.rule())
	for skill in data.skills:
		var open: bool = item.level >= skill.level
		var row := UiTheme.box(false, 10)
		row.add_child(UiIcon.make("check" if open else "lock", 20, UiTheme.GOOD if open else UiTheme.SOFT))
		row.add_child(_wide(UiTheme.label(skill.name, 20, UiTheme.INK if open else UiTheme.SOFT, "bold")))
		row.add_child(UiTheme.label(UiTheme.t("Cuerda %d") % skill.cost if open else UiTheme.t("Nivel %d") % skill.level, 18, UiTheme.SOFT))
		_column.add_child(row)
		_column.add_child(UiTheme.paragraph(skill.desc, 18, UiTheme.SOFT))
	_spacer()
	_call(call, footer, can)


func show_clothes(item: Dictionary, owned: bool, call := "", footer := "", can := true) -> void:
	clear()
	_heading(item.name, {"top": "Prenda", "hat": "Sombrero", "accessory": "Accesorio", "top_color": "Tinte para la prenda"}[item.slot], "",
		Color(item.value) if item.slot == "top_color" else UiTheme.INDIGO, item.slot)
	_column.add_child(UiTheme.rule())
	_column.add_child(UiTheme.paragraph("Te lo estás probando en el espejo. Ya es tuyo." if owned else "Te lo estás probando en el espejo. Todavía no es tuyo.", 20, UiTheme.SOFT))
	if item.level > 1 and not owned:
		_column.add_child(UiTheme.label(UiTheme.t("Desde artesano nivel %d") % item.level, 20, UiTheme.INK if can else UiTheme.SEAL_TEXT, "bold"))
	_spacer()
	_call(call, footer, can)


static func _power(action: Dictionary, level: int) -> int:
	return roundi(action.power * action.hits * Progression.part_factor(level)) if not action.is_empty() else 0


func _heading(title: String, note: String, element: String, tint := UiTheme.INDIGO, icon := "kokoro") -> void:
	var row := UiTheme.box(false, 14)
	row.add_child(UiPlate.make(element if element else icon, UiTheme.ELEMENTS.get(element, tint), 58))
	var words := UiTheme.box(true, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := UiTheme.paragraph(title, 27, UiTheme.INDIGO)
	name_label.add_theme_font_override("font", UiTheme.heading_font())
	words.add_child(name_label)
	words.add_child(UiTheme.label(note, 18, UiTheme.SOFT, "bold"))
	row.add_child(words)
	_column.add_child(row)


func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 3)
	_column.add_child(grid)
	return grid


func _wide(node: Label) -> Label:
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


func _stat(grid: GridContainer, name_text: String, value: int, reference: Variant, unit := "", less_is_better := false) -> void:
	grid.add_child(_wide(UiTheme.label(name_text, 20)))
	var number := UiTheme.label("%d%s" % [value, unit], 22, UiTheme.INK, "heading")
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.custom_minimum_size.x = 64
	grid.add_child(number)
	var delta := UiTheme.label("", 20, UiTheme.SOFT, "heading")
	delta.custom_minimum_size.x = 62
	if reference != null:
		var gap := value - int(reference)
		var good := gap < 0 if less_is_better else gap > 0
		delta.text = "=" if gap == 0 else ("▲ %d" if gap > 0 else "▼ %d") % absi(gap)
		if gap != 0:
			delta.add_theme_color_override("font_color", UiTheme.GOOD if good else UiTheme.SEAL_TEXT)
	grid.add_child(delta)


func _level(item: Dictionary, kind: String) -> void:
	var cap: int = Progression.CAPS[kind]
	var top: bool = item.level >= cap
	var need := Progression.needed(kind, item.level)
	var row := UiTheme.box(false, 10)
	row.add_child(_wide(UiTheme.label(UiTheme.t("Nivel %d") % item.level, 20, UiTheme.INDIGO, "heading")))
	row.add_child(UiTheme.label("Nivel máximo" if top else UiTheme.t("%d / %d xp") % [item.get("xp", 0), need], 18, UiTheme.SOFT))
	_column.add_child(row)
	_column.add_child(UiStatBar.make(1.0 if top else float(item.get("xp", 0)) / need, UiTheme.INDIGO, 12))


func _spacer() -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(gap)


## What happens on accept, or why it cannot happen.
func _call(call: String, footer: String, can: bool) -> void:
	if call == "" and footer == "":
		return
	_column.add_child(UiTheme.rule())
	if footer != "":
		_column.add_child(UiTheme.paragraph(footer, 19, UiTheme.INK if can else UiTheme.SEAL_TEXT))
	if call != "" and can:
		var row := UiTheme.box(false, 10)
		row.add_child(UiGlyph.make("ui_accept"))
		row.add_child(UiTheme.label(call, 23, UiTheme.SEAL_TEXT, "heading"))
		_column.add_child(row)
