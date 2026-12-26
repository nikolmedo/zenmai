class_name UiDetail
extends PanelContainer
## Right-hand panel describing the focused item, with deltas against what is in use.

const KINDS := {"attack": "Damage", "guard": "Protection", "focus": "Aim", "repair": "Repairs", "drain": "Drained"}
const MODS := {"power": "Power", "armor": "Armor", "speed": "Speed", "accuracy": "Accuracy", "evasion": "Evasion", "winding": "Winding"}

const TOPS := {"Armor": 260.0, "Speed": 20.0, "Evasion": 25.0, "Accuracy": 100.0, "Winding": 6.0} ## full bar

var _column: BoxContainer
var _footer: BoxContainer ## stays in view when the rest scrolls


static func make(width := 430.0) -> UiDetail:
	var node := UiDetail.new()
	node.custom_minimum_size.x = width
	node.add_theme_stylebox_override("panel", UiNotch.make({"notch": 18.0, "brackets": true, "pad": Vector2(24, 18)}))
	# The scroll keeps long sheets from stretching the page.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sheet := UiTheme.box(true, 8)
	node.add_child(sheet)
	sheet.add_child(scroll)
	node._footer = UiTheme.box(true, 8)
	sheet.add_child(node._footer)
	node._column = UiTheme.box(true, 7)
	node._column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node._column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(node._column)
	return node


func clear() -> void:
	for box: BoxContainer in [_column, _footer]:
		for child in box.get_children():
			box.remove_child(child)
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
	_heading(torso.family_name, UiTheme.t("Element: %s") % UiTheme.t(UiTheme.ELEMENT_NAMES[torso.element]).to_lower(), torso.element)
	_column.add_child(UiTheme.paragraph(note, 19, UiTheme.SOFT))
	_column.add_child(UiTheme.rule())
	var armor := 0
	for slot in Catalog.SLOTS:
		armor += session.part_max_hp({"id": "%s_%s" % [family, slot], "level": 1})
	for bar in [["Armor", armor, 460.0], ["Speed", parts[family + "_legs"].speed, 18.0], ["Evasion", parts[family + "_legs"].evasion, 22.0]]:
		var row := UiTheme.box(false, 12)
		var title := UiTheme.label(bar[0], 20)
		title.custom_minimum_size.x = 104
		row.add_child(title)
		row.add_child(UiStatBar.make(bar[1] / bar[2], UiTheme.CYAN, 11))
		var number := UiTheme.label(str(int(bar[1])), 21, UiTheme.TEXT, "heading")
		number.custom_minimum_size.x = 44
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		_column.add_child(row)
	_column.add_child(UiTheme.rule())
	for slot in ["head", "arm_r", "arm_l"]:
		var action: Dictionary = parts["%s_%s" % [family, slot]].action
		var row := UiTheme.box(false, 10)
		row.add_child(UiIcon.make(slot, 24, UiTheme.ELEMENTS.get(action.element, UiTheme.CYAN)))
		row.add_child(_wide(UiTheme.label(action.name, 20, UiTheme.TEXT, "bold")))
		row.add_child(UiTheme.label("%s %d" % [UiTheme.t(KINDS[action.kind]), _power(parts["%s_%s" % [family, slot]], 1)], 18, UiTheme.SOFT))
		_column.add_child(row)
	_spacer()
	_column.add_child(UiWheel.make(torso.element))


func show_note(title: String, text: String) -> void:
	clear()
	_column.add_child(UiTheme.label(title, 28, UiTheme.TEXT, "heading"))
	_column.add_child(UiTheme.paragraph(text, 20, UiTheme.SOFT))


## reference is the equipped item to compare with; pass {} to hide deltas.
func show_part(session: GameSession, item: Dictionary, reference: Dictionary, call := "", footer := "", can := true) -> void:
	clear()
	var data: Dictionary = session.catalog.parts[item.id]
	_heading(data.name, "%s · %s" % [UiTheme.t(data.family_name), UiTheme.t(UiTheme.SLOT_NAMES[data.slot])], data.element)
	_column.add_child(_picture(UiShot.part(data.family, data.slot, UiTheme.ELEMENTS[data.element])))
	# Found parts say what is special about them in the place of what every part of their slot says.
	if data.has("growth"):
		_column.add_child(UiTheme.label(UiTheme.t("Grows fast: +%d %% per level") % roundi(data.growth * 100.0), 18, UiTheme.GOOD, "bold"))
	else:
		_column.add_child(UiTheme.paragraph(data.desc, 17, UiTheme.SOFT))
	_column.add_child(UiTheme.rule())
	var other: Dictionary = session.catalog.parts[reference.id] if not reference.is_empty() else {}
	var grid := _grid()
	var full := session.part_max_hp(item)
	_stat(grid, "Armor", full, session.part_max_hp(reference) if other else null)
	if data.has("speed"):
		_stat(grid, "Speed", data.speed, other.get("speed"))
		_stat(grid, "Evasion", data.evasion, other.get("evasion"), " %")
	if data.has("action"):
		var action: Dictionary = data.action
		var row := UiTheme.box(false, 10)
		row.add_child(UiIcon.make(action.element if action.element else "key", 24, UiTheme.ELEMENTS.get(action.element, UiTheme.CYAN)))
		row.add_child(UiTheme.label(action.name, 22, UiTheme.TEXT, "bold"))
		_column.add_child(row)
		grid = _grid()
		var theirs: Dictionary = other.get("action", {})
		var same: bool = theirs.get("kind", "") == action.kind
		_stat(grid, KINDS[action.kind], _power(data, item.level), _power(other, reference.level) if same else null)
		if action.accuracy > 0:
			_stat(grid, "Accuracy", action.accuracy, theirs.accuracy if same else null, " %")
		_stat(grid, "Winding", action.cost, theirs.get("cost"), "", true)
	_level(item, "part")
	if item.get("damage", 0) > 0:
		var left := maxi(full - int(item.damage), 0)
		var text := "Broken: can't use its action until repaired" if left == 0 and data.has("action") else ("Broken" if left == 0 else UiTheme.t("%d of %d left") % [left, full])
		_column.add_child(UiTheme.label(text, 18, UiTheme.DANGER if left == 0 else UiTheme.TEXT, "bold"))
		_column.add_child(UiStatBar.make(float(left) / full, UiStatBar.health_color(float(left) / full), 12))
	_spacer()
	if item.get("damage", 0) <= 0: # damaged parts use that room for their state
		_column.add_child(UiWheel.make(data.element))
	_call(call, footer, can)


func show_kokoro(session: GameSession, item: Dictionary, call := "", footer := "", can := true) -> void:
	clear()
	var data: Dictionary = session.catalog.kokoros[item.id]
	_heading(UiTheme.t("%s kokoro") % UiTheme.t(data.name), UiTheme.t("Temper: %s") % UiTheme.t(data.temper).to_lower(), "", Color(data.color), "kokoro", UiShot.kokoro(item.id, Color(data.color)))
	_column.add_child(UiTheme.paragraph("«%s»" % UiTheme.t(data.desc), 19, UiTheme.SOFT))
	_column.add_child(UiTheme.rule())
	_mods(data.mods)
	_level(item, "kokoro")
	_column.add_child(UiTheme.rule())
	for skill in data.skills:
		var open: bool = item.level >= skill.level
		var row := UiTheme.box(false, 10)
		row.add_child(UiIcon.make("check" if open else "lock", 20, UiTheme.GOOD if open else UiTheme.SOFT))
		row.add_child(_wide(UiTheme.label(skill.name, 20, UiTheme.TEXT if open else UiTheme.SOFT, "bold")))
		row.add_child(UiTheme.label(UiTheme.t("Winding %d") % skill.cost if open else UiTheme.t("Level %d") % skill.level, 18, UiTheme.SOFT))
		_column.add_child(row)
		_column.add_child(UiTheme.paragraph(skill.desc, 18, UiTheme.SOFT))
	_spacer()
	_call(call, footer, can)


## A gadget and what it changes. used is the one carried now, {} to hide the comparison.
func show_gadget(data: Dictionary, used: Dictionary, call := "", footer := "", can := true) -> void:
	clear()
	_heading(data.name, "Gadget", "", gadget_tint(data), data.id)
	_column.add_child(UiTheme.paragraph("«%s»" % UiTheme.t(data.desc), 19, UiTheme.SOFT))
	_column.add_child(UiTheme.rule())
	_mods(data.mods)
	if not used.is_empty() and used.id != data.id:
		_column.add_child(UiTheme.rule())
		_column.add_child(UiTheme.label(UiTheme.t("Instead of: %s") % UiTheme.t(used.name), 19, UiTheme.SOFT, "bold"))
		_mods(used.mods)
	_column.add_child(UiTheme.rule())
	_column.add_child(UiTheme.paragraph("A karakuri carries one gadget at a time. It never breaks.", 18, UiTheme.SOFT))
	_spacer()
	_call(call, footer, can)


## Amber for the ones no shop sells.
static func gadget_tint(data: Dictionary) -> Color:
	return UiTheme.CYAN if data.price > 0 else UiTheme.AMBER


## "Power +8 %, Speed +4 %"
static func mods_text(mods: Dictionary) -> String:
	return ", ".join(mods.keys().map(func(mod: String) -> String: return "%s %s" % [UiTheme.t(MODS.get(mod, mod)), mod_amount(mod, mods[mod])]))


## Most mods are shares; evasion adds points of chance and winding adds turns of the key.
static func mod_amount(mod: String, amount: float) -> String:
	match mod:
		"winding":
			return "%+d" % roundi(amount)
		"evasion":
			return "%+d %%" % roundi(amount)
	return "%+d %%" % roundi(amount * 100.0)


func _mods(mods: Dictionary) -> void:
	for mod: String in mods:
		var row := UiTheme.box(false, 10)
		row.add_child(_wide(UiTheme.label(MODS.get(mod, mod), 20)))
		row.add_child(UiTheme.label(mod_amount(mod, mods[mod]), 21, UiTheme.GOOD if mods[mod] > 0 else UiTheme.DANGER, "heading"))
		_column.add_child(row)


func show_clothes(item: Dictionary, look: Dictionary, owned: bool, call := "", footer := "", can := true) -> void:
	clear()
	_heading(item.name, {"top": "Top", "hat": "Hat", "accessory": "Accessory", "top_color": "Dye for your top", "bottom_color": "Dye for your trousers", "shoes_color": "Dye for your sneakers"}[item.slot], "",
		Color(item.value) if item.slot.ends_with("_color") else UiTheme.CYAN, "top_color" if item.slot.ends_with("_color") else item.slot)
	if item.value != "none":
		_column.add_child(_picture(UiShot.garment(item, look), 200))
	_column.add_child(UiTheme.rule())
	_column.add_child(UiTheme.paragraph("You're trying it on in the mirror. It's already yours." if owned else "You're trying it on in the mirror. It isn't yours yet.", 20, UiTheme.SOFT))
	_spacer()
	_call(call, footer, can)


## What the action of a part does at that level, all its hits together.
static func _power(part: Dictionary, level: int) -> int:
	return roundi(part.action.power * part.action.hits * Catalog.factor(part, level)) if part.has("action") else 0


func _heading(title: String, note: String, element: String, tint := UiTheme.CYAN, icon := "kokoro", shot: UiShot = null) -> void:
	var row := UiTheme.box(false, 14)
	if shot:
		shot.custom_minimum_size = Vector2(92, 76)
		row.add_child(shot)
	else:
		row.add_child(UiPlate.make(element if element else icon, UiTheme.ELEMENTS.get(element, tint), 58))
	var words := UiTheme.box(true, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := UiTheme.paragraph(title, 27)
	name_label.add_theme_font_override("font", UiTheme.heading_font())
	words.add_child(name_label)
	words.add_child(UiTheme.label(note, 18, UiTheme.SOFT, "bold"))
	row.add_child(words)
	_column.add_child(row)


func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 3)
	_column.add_child(grid)
	return grid


func _wide(node: Label) -> Label:
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


## Name, bar, value and change. On the bar, green or red is what would be won or lost.
func _stat(grid: GridContainer, name_text: String, value: int, reference: Variant, unit := "", less_is_better := false) -> void:
	var caption := UiTheme.label(name_text, 18, UiTheme.SOFT)
	caption.custom_minimum_size.x = 100
	grid.add_child(caption)
	var top: float = TOPS.get(name_text, 90.0)
	var bar := UiStatBar.make(value / top, UiTheme.CYAN, 10)
	if name_text == "Winding":
		bar.segments = 6
	bar.less_is_better = less_is_better
	if reference != null:
		bar.reference = clampf(int(reference) / top, 0.0, 1.0)
	grid.add_child(bar)
	var number := UiTheme.label("%d%s" % [value, unit], 20, UiTheme.TEXT, "heading")
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.custom_minimum_size.x = 52
	grid.add_child(number)
	var delta := UiTheme.label("", 20, UiTheme.SOFT, "heading")
	delta.custom_minimum_size.x = 60
	delta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if reference != null:
		var gap := value - int(reference)
		var good := gap < 0 if less_is_better else gap > 0
		delta.text = "=" if gap == 0 else ("▲ %d" if gap > 0 else "▼ %d") % absi(gap)
		if gap != 0:
			var tone := UiTheme.GOOD if good else UiTheme.DANGER
			delta.add_theme_color_override("font_color", tone)
			delta.add_theme_stylebox_override("normal", UiNotch.make({"fill": Color(tone, 0.16), "line": Color(tone, 0.6), "notch": 5.0, "pad": Vector2(6, 0)}))
	grid.add_child(delta)


func _picture(shot: UiShot, tall := 114.0) -> Control:
	var frame := UiTheme.chip({"fill": Color(UiTheme.DEEP, 0.55), "pad": Vector2(8, 6)})
	frame.custom_minimum_size.y = tall
	shot.custom_minimum_size.y = tall - 12
	frame.add_child(shot)
	return frame


func _level(item: Dictionary, kind: String) -> void:
	var cap: int = Progression.CAPS[kind]
	var top: bool = item.level >= cap
	var need := Progression.needed(kind, item.level)
	var row := UiTheme.box(false, 10)
	row.add_child(_wide(UiTheme.label(UiTheme.t("Level %d") % item.level, 20, UiTheme.CYAN, "heading")))
	row.add_child(UiTheme.label("Max level" if top else UiTheme.t("%d / %d xp") % [item.get("xp", 0), need], 18, UiTheme.SOFT))
	_column.add_child(row)
	_column.add_child(UiStatBar.make(1.0 if top else float(item.get("xp", 0)) / need, UiTheme.CYAN, 8))


func _spacer() -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(gap)


## What happens on accept, or why it cannot happen.
func _call(call: String, footer: String, can: bool) -> void:
	if call == "" and footer == "":
		return
	_footer.add_child(UiTheme.rule())
	if footer != "":
		_footer.add_child(UiTheme.paragraph(footer, 19, UiTheme.TEXT if can else UiTheme.DANGER))
	if call != "" and can:
		var row := UiTheme.box(false, 10)
		row.add_child(UiGlyph.make("ui_accept"))
		row.add_child(UiTheme.label(call, 23, UiTheme.CYAN, "heading"))
		_footer.add_child(row)
