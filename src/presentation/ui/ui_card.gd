class_name UiCard
extends UiButton
## Item on a list. `create` makes a wide row; with data.tile it is a grid card led by a picture of the item.

const TILE := Vector2(164, 178)
const BIG_TILE := Vector2(254, 214) ## for short lists, two across

var key: Variant ## uid or id, used to restore focus after a rebuild


## data: icon, tint, title, note, family?, slot?, garment?, kokoro?, tile?, big?, deltas? ([[icon, change, less_is_better]]), level?, count?, health? (0-1), tag?, tag_color?, chosen?, price?, affordable?, locked?, lack?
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
	if data.has("garment") and data.garment.value != "ninguno":
		return UiShot.garment(data.garment, data.look)
	if data.has("kokoro"):
		return UiShot.kokoro(data.kokoro, data.tint)
	if data.has("robot"):
		var families := {}
		for slot in Catalog.SLOTS:
			families[slot] = data.robot
		return UiShot.robot(families, data.tint)
	return UiPlate.make(data.get("icon", "gear"), data.get("tint", UiTheme.CYAN), side)


func _fill_tile(data: Dictionary, locked: bool) -> void:
	var big: bool = data.get("big", false)
	custom_minimum_size = BIG_TILE if big else TILE
	var column := UiTheme.box(true, 1)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 11
	column.offset_right = -11
	column.offset_top = 7
	column.offset_bottom = -7
	add_child(column)
	var title := UiTheme.paragraph(data.title, 18 if big else 15, UiTheme.SOFT if locked else UiTheme.TEXT)
	title.add_theme_font_override("font", UiTheme.bold_font())
	title.add_theme_constant_override("line_spacing", -3)
	title.max_lines_visible = 2
	column.add_child(title)
	if data.get("note", "") != "":
		column.add_child(_line(data.note, 14 if big else 13, UiTheme.SOFT))
	var art := picture(data, 96 if big else 66)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if locked:
		art.modulate = Color(1, 1, 1, 0.45)
	column.add_child(art)
	if not data.get("deltas", []).is_empty():
		_changes(art, data.deltas, big)
	if data.has("health"):
		var gauge := UiStatBar.make(data.health, UiStatBar.health_color(data.health), 6)
		column.add_child(gauge)
	var foot := UiTheme.box(false, 6)
	foot.custom_minimum_size.y = 22
	column.add_child(foot)
	if data.has("level"):
		foot.add_child(UiTheme.label(UiTheme.t("Nv. %d") % data.level, 15, UiTheme.CYAN, "heading"))
	elif data.has("count"):
		foot.add_child(UiTheme.label(UiTheme.t("Tenés %d") % data.count, 13, UiTheme.SOFT, "bold"))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	if data.get("tag", "") != "":
		var tag := UiSeal.make(data.tag, data.get("tag_color", UiTheme.AMBER), 13)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(tag)
	if data.has("price"):
		foot.add_child(_price(data, locked, 17))


## Coloured arrows over the picture: what would be won or lost by wearing the part.
func _changes(over: Control, deltas: Array, big: bool) -> void:
	var stack := UiTheme.box(true, 3)
	over.add_child(stack)
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	for delta: Array in deltas:
		var tone := UiTheme.GOOD if (delta[1] > 0) != delta[2] else UiTheme.DANGER
		var plate := UiTheme.chip({"fill": Color(UiTheme.DEEP, 0.82), "line": Color(tone, 0.7), "notch": 5.0, "pad": Vector2(6, 0)})
		plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var row := UiTheme.box(false, 4)
		row.add_child(UiIcon.make(delta[0], 17 if big else 14, UiTheme.TEXT))
		row.add_child(UiTheme.label(("▲ %d" if delta[1] > 0 else "▼ %d") % absi(delta[1]), 17 if big else 14, tone, "heading"))
		plate.add_child(row)
		stack.add_child(plate)


func _fill_row(data: Dictionary, locked: bool) -> void:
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
	words.add_child(_line(data.title, 21, UiTheme.SOFT if locked else UiTheme.TEXT, "bold"))
	if data.get("note", "") != "":
		words.add_child(_line(data.note, 17, UiTheme.SOFT))
	if data.get("tag", "") != "":
		var seal := UiSeal.make(data.tag, data.get("tag_color", UiTheme.AMBER), 15)
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(seal)
	if data.has("level"):
		row.add_child(UiTheme.label(UiTheme.t("Nv. %d") % data.level, 19, UiTheme.CYAN, "heading"))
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
