class_name UiCard
extends UiButton
## Row for an item: icon plate, name, small line, gauge, and price or status at the right.

var key: Variant ## uid or id, used to restore focus after a rebuild


## data: icon, tint, title, note, level?, health? (0-1), tag?, tag_color?, price?, affordable?, locked?, swatch?
static func create(item_key: Variant, data: Dictionary, action: Callable) -> UiCard:
	var card := UiCard.new()
	card.key = item_key
	card.sound = ""
	card.custom_minimum_size = Vector2(300, 88)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.pressed.connect(action)
	var locked: bool = data.get("locked", false)
	for state in ["normal", "hover", "pressed"]:
		card.add_theme_stylebox_override(state, UiNotch.make({
			"fill": UiTheme.AGED if state == "pressed" else (Color("eee2c8") if locked else (Color.WHITE if state == "hover" else UiTheme.SHEET)),
			"line": Color(UiTheme.INK, 0.45 if locked else 1.0), "drop": Vector2(2, 3)}))
	var row := UiTheme.box(false, 16)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -18
	card.add_child(row)
	var plate := UiPlate.make(data.get("icon", "gear"), data.get("tint", UiTheme.INDIGO), 60)
	row.add_child(plate)
	var words := UiTheme.box(true, 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	var title := UiTheme.label(data.title, 22, UiTheme.INK, "bold")
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(title)
	if data.get("note", "") != "":
		var note := UiTheme.label(data.note, 18, UiTheme.SOFT)
		note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(note)
	if data.has("health"):
		words.add_child(UiStatBar.make(data.health, UiStatBar.health_color(data.health), 9, false))
	var side := UiTheme.box(true, 4)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(side)
	if data.get("tag", "") != "":
		var seal := UiSeal.make(data.tag, data.get("tag_color", UiTheme.SEAL), 16)
		seal.size_flags_horizontal = Control.SIZE_SHRINK_END
		side.add_child(seal)
	if data.has("level"):
		var level := UiTheme.label(UiTheme.t("Nv. %d") % data.level, 20, UiTheme.INDIGO, "heading")
		level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		side.add_child(level)
	if data.has("price"):
		var can: bool = data.get("affordable", true) and not locked
		var ink := UiTheme.INK if can else UiTheme.SEAL_TEXT
		var line := UiTheme.box(false, 7)
		line.alignment = BoxContainer.ALIGNMENT_END
		line.add_child(UiIcon.make("lock" if locked else "ryo", 22, ink))
		line.add_child(UiTheme.label(UiTheme.money(data.price), 23, ink, "heading"))
		side.add_child(line)
		if not can and data.get("lack", "") != "":
			var lack := UiTheme.label(data.lack, 16, UiTheme.SEAL_TEXT)
			lack.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			side.add_child(lack)
	return card
