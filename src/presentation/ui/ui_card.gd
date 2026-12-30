class_name UiCard
extends UiButton
## Item on a list. `create` makes a wide row; with data.tile it is a grid card led by a picture of the item.

const TILE := Vector2(166, 208)

var key: Variant ## uid or id, used to restore focus after a rebuild


## data: icon, tint, title, note, family?, slot?, garment?, kokoro?, tile?, story?, deltas? ([[icon, change, less_is_better]]), level?, count?, health? (0-1), tag?, tag_color?, chosen?, price?, affordable?, locked?, lack?
static func create(item_key: Variant, data: Dictionary, action: Callable) -> UiCard:
	var card := UiCard.new()
	card.key = item_key
	card.sound = ""
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.pressed.connect(action)
	var locked: bool = data.get("locked", false)
	var chosen: bool = data.get("tag", "") != "" and data.get("tag_color", UiTheme.AMBER) == UiTheme.AMBER
	for state in ["normal", "hover", "pressed"]:
		var fill := UiTheme.RAISED.lightened(0.08) if state == "hover" else UiTheme.RAISED
		if chosen:
			fill = fill.lerp(Color(UiTheme.AMBER, fill.a), 0.24)
		card.add_theme_stylebox_override(state, UiNotch.make({"fill": Color(fill, 0.45) if locked else fill, "width": 2.0 if chosen else 1.3,
			"line": UiTheme.AMBER if chosen else (Color(UiTheme.TEXT, 0.16) if locked else UiTheme.LINE), "notch": 12.0}))
	card.add_theme_stylebox_override("focus", UiTheme.ring(12.0))
	if data.get("tile", false):
		card._fill_tile(data, locked)
	else:
		card._fill_row(data, locked)
	return card


## Picture of the part when the item is one, or its icon.
static func picture(data: Dictionary, side: float) -> Control:
	if data.has("family"):
		return UiShot.part(data.family, data.slot, data.tint)
	if data.has("garment") and data.garment.value != "none":
		return UiShot.garment(data.garment, data.look)
	if data.has("kokoro"):
		return UiShot.kokoro(data.kokoro, data.tint)
	if data.has("robot"):
		var families := {}
		for slot in Catalog.SLOTS:
			families[slot] = data.robot
		return UiShot.robot(families, data.tint)
	return UiPlate.make(data.get("icon", "gear"), data.get("tint", UiTheme.CYAN), side)


## Name, a picture as large as the card allows, what it would change and one marker of its state.
func _fill_tile(data: Dictionary, locked: bool) -> void:
	custom_minimum_size = TILE
	var column := UiTheme.box(true, 1)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 9
	column.offset_right = -9
	column.offset_top = 6
	column.offset_bottom = -6
	add_child(column)
	var title := UiTheme.paragraph(data.title, 15, UiTheme.SOFT if locked else UiTheme.TEXT)
	title.add_theme_font_override("font", UiTheme.bold_font())
	title.add_theme_constant_override("line_spacing", -3)
	title.max_lines_visible = 2
	column.add_child(title)
	if data.get("note", "") != "":
		if data.has("family"): # a part also carries its changes and its gauge
			column.add_child(_line(data.note, 13, UiTheme.SOFT))
		else:
			var note := UiTheme.paragraph(str(data.note).replace(", ", "\n"), 13, UiTheme.SOFT) # what a gadget adds, one to a line
			note.add_theme_constant_override("line_spacing", -3)
			column.add_child(note)
	var art := picture(data, 76)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if locked:
		art.modulate = Color(1, 1, 1, 0.45)
	column.add_child(art)
	if not data.get("deltas", []).is_empty():
		column.add_child(_changes(data.deltas))
	if data.has("health"):
		var gauge := UiStatBar.make(data.health, UiStatBar.health_color(data.health), 5)
		column.add_child(gauge)
		var air := Control.new() # keeps the seal and the amber band off the gauge
		air.custom_minimum_size.y = 4
		column.add_child(air)
	column.add_child(_foot(data, locked))


## Level or stock on the left, price or state on the right. What is in use turns the whole line amber.
func _foot(data: Dictionary, locked: bool) -> Control:
	var chosen: bool = data.get("tag", "") != "" and data.get("tag_color", UiTheme.AMBER) == UiTheme.AMBER
	var foot := UiTheme.box(false, 6)
	foot.custom_minimum_size.y = 22
	if data.has("level"):
		foot.add_child(UiTheme.label(UiTheme.t("Lv. %d") % data.level, 15, UiTheme.DEEP if chosen else UiTheme.CYAN, "heading"))
	elif data.has("count"):
		foot.add_child(UiTheme.label(UiTheme.t("Owned: %d") % data.count, 13, UiTheme.DEEP if chosen else UiTheme.SOFT, "bold"))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	if chosen:
		foot.add_child(UiIcon.make("check", 14, UiTheme.DEEP))
		foot.add_child(UiTheme.label(UiTheme.t(data.tag).to_upper(), 14, UiTheme.DEEP, "heading"))
	elif data.get("tag", "") != "":
		var tag := UiSeal.make(data.tag, data.tag_color, 13)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(tag)
	if data.has("price"):
		foot.add_child(_price(data, locked, 17))
	if not chosen:
		return foot
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", UiNotch.make({"fill": UiTheme.AMBER, "line": UiTheme.AMBER, "notch": 6.0, "pad": Vector2(6, 0)}))
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(foot)
	return band


## Colored arrows under the picture: what would be won or lost by wearing the part.
func _changes(deltas: Array) -> Control:
	var line := UiTheme.box(false, 4)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for delta: Array in deltas:
		var tone := UiTheme.GOOD if (delta[1] > 0) != delta[2] else UiTheme.DANGER
		var plate := UiTheme.chip({"fill": Color(UiTheme.DEEP, 0.7), "line": Color(tone, 0.7), "notch": 5.0, "pad": Vector2(5, 0)})
		var row := UiTheme.box(false, 3)
		row.add_child(UiIcon.make(delta[0], 13, UiTheme.TEXT))
		row.add_child(UiTheme.label(("▲ %d" if delta[1] > 0 else "▼ %d") % absi(delta[1]), 14, tone, "heading"))
		plate.add_child(row)
		line.add_child(plate)
	return line


func _fill_row(data: Dictionary, locked: bool) -> void:
	var story: bool = data.get("story", false)
	custom_minimum_size = Vector2(300, 84)
	var row := UiTheme.box(false, 16)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -18
	add_child(row)
	var art := picture(data, 56)
	if art is UiShot:
		art.custom_minimum_size = Vector2(96, 72)
	row.add_child(art)
	var words := UiTheme.box(true, 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	var seal: UiSeal = null
	if data.get("tag", "") != "":
		seal = UiSeal.make(data.tag, data.get("tag_color", UiTheme.AMBER), 15)
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if story: # names and objectives are read whole, so they wrap and the row grows with them
		var title := UiTheme.paragraph(data.title, 21)
		title.add_theme_font_override("font", UiTheme.bold_font())
		words.add_child(title)
		var note := UiTheme.paragraph(data.note, 17, UiTheme.SOFT)
		note.max_lines_visible = 3
		words.add_child(note)
		if seal:
			seal.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			words.add_child(seal)
		words.minimum_size_changed.connect(func() -> void:
			custom_minimum_size.y = maxf(100.0, words.get_combined_minimum_size().y + 24.0), CONNECT_DEFERRED)
		custom_minimum_size.y = 100
	else:
		words.add_child(_line(data.title, 21, UiTheme.SOFT if locked else UiTheme.TEXT, "bold"))
		if data.get("note", "") != "":
			words.add_child(_line(data.note, 17, UiTheme.SOFT))
		if seal:
			row.add_child(seal)
	if data.has("level"):
		row.add_child(UiTheme.label(UiTheme.t("Lv. %d") % data.level, 19, UiTheme.CYAN, "heading"))
	if data.has("price"):
		row.add_child(_price(data, locked, 21))


static func _line(text: String, points: int, color: Color, style := "body") -> Label:
	var node := UiTheme.label(text, points, color, style)
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return node


## A red price already says it is out of reach; the detail panel gives the missing amount.
static func _price(data: Dictionary, locked: bool, points: int) -> Control:
	var can: bool = data.get("affordable", true) and not locked
	var ink := UiTheme.TEXT if can else UiTheme.DANGER
	var line := UiTheme.box(false, 5)
	line.add_child(UiIcon.make("lock" if locked else "ryo", points, ink if not can else UiTheme.CYAN))
	line.add_child(UiTheme.label(data.lack if locked else UiTheme.money(data.price), points, ink, "heading"))
	return line
