class_name TitleScreen
extends UiScreen
## Main menu over a render of Shiokaze (made by tools/preview_ui.gd -- title_art).

const ART := "res://assets/ui/title.webp"

signal new_game
signal load_requested(slot: String)
signal quit_requested

var _menu: VBoxContainer
var _section: VBoxContainer
var _tagline: Control
var _gap: Control
var _return_to := ""
var _time := 0.0
var _art: TextureRect


func _build() -> void:
	UiSettings.apply()
	_veil.hide() # the picture stays bright; the wash below only darkens the menu side
	if _art == null and ResourceLoader.exists(ART):
		_art = TextureRect.new()
		_art.texture = load(ART)
		_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -24)
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_art)
		move_child(_art, 0)
		var wash := Control.new()
		wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wash.draw.connect(_draw_wash.bind(wash))
		add_child(wash)
		move_child(wash, 1)
	var left := UiTheme.box(true, 12)
	left.custom_minimum_size.x = 560
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(left)
	var logo := UiTheme.label("KARAKURI", 108, UiTheme.TEXT, "heading")
	logo.add_theme_constant_override("line_spacing", 0)
	left.add_child(logo)
	var line := UiTheme.box(false, 14)
	line.add_child(UiIcon.make("key", 40, UiTheme.CYAN))
	line.add_child(UiTheme.label("Corazón de Cuerda", 34, UiTheme.CYAN, "heading"))
	left.add_child(line)
	_tagline = line
	_gap = Control.new()
	_gap.custom_minimum_size.y = 26
	left.add_child(_gap)
	_menu = UiTheme.box(true, 14) as VBoxContainer
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(_menu)
	_section = UiTheme.box(true, 14) as VBoxContainer
	_section.custom_minimum_size.x = 680
	_section.hide()
	left.add_child(_section)
	_fill_menu()


func _snapshot() -> Dictionary:
	return {"section": _return_to if _section.visible else ""}


func _restore(state: Dictionary) -> void:
	if state.section != "":
		_open(state.section)


func _fill_menu() -> void:
	var latest := UiSections.latest_slot()
	var rows := [["new", "Nueva partida", new_game.emit], ["options", "Opciones", _open.bind("options")], ["quit", "Salir", quit_requested.emit]]
	if latest != "":
		rows.push_front(["load", "Cargar partida", _open.bind("load")])
		rows.push_front(["continue", "Continuar", func() -> void: load_requested.emit(latest)])
	for i in rows.size():
		var button := UiButton.make(rows[i][1], rows[i][2], i == 0)
		button.name = rows[i][0]
		button.custom_minimum_size = Vector2(400, 54)
		_menu.add_child(button)
	var language := UiSections.language()
	language.custom_minimum_size.x = 400
	_menu.add_child(language)
	set_hints([["ui_accept", "Elegir"]])


func _open(section: String) -> void:
	_return_to = section
	for child in _section.get_children():
		_section.remove_child(child)
		child.queue_free()
	_section.add_child(UiTheme.label("Cargar partida" if section == "load" else "Opciones", 30, UiTheme.TEXT, "heading"))
	_section.add_child(UiSections.options() if section == "options" else UiSections.slots(false, func(slot: String, _info: Dictionary) -> void: load_requested.emit(slot)))
	_menu.hide()
	_section.show()
	_tagline.visible = section != "options" # eight rows need the room
	_gap.visible = _tagline.visible
	set_hints([["ui_accept", "Elegir"], ["ui_cancel", "Volver"]])
	focus_first()


func _first_focus() -> Control:
	if _section.visible:
		for child in _section.get_child(1).get_children():
			if child.focus_mode == Control.FOCUS_ALL:
				return child
	return _menu.get_child(0)


func _cancel() -> void:
	if not _section.visible:
		return
	UiFx.play("cancel")
	_section.hide()
	_tagline.show()
	_gap.show()
	_menu.show()
	set_hints([["ui_accept", "Elegir"]])
	_menu.get_node(_return_to).grab_focus()


## The picture breathes a little so the title does not look frozen.
func _process(delta: float) -> void:
	_time += delta
	if _art:
		var drift := Vector2(sin(_time * 0.21) * 20.0, cos(_time * 0.17) * 9.0)
		_art.offset_left = drift.x - 24.0
		_art.offset_right = drift.x + 24.0
		# Wide windows crop the picture; keep more of the sky than of the ground.
		var spare := maxf((size.x + 48.0) * 9.0 / 16.0 - size.y - 48.0, 0.0)
		_art.offset_top = drift.y - 24.0 - spare * 0.22
		_art.offset_bottom = drift.y + 24.0 + spare * 0.78


func _draw_wash(sheet: Control) -> void:
	var w := sheet.size.x
	var h := sheet.size.y
	var dark := Color(UiTheme.DEEP, 0.86)
	var none := Color(UiTheme.DEEP, 0.0)
	for band: Array in [[0.0, 0.30, dark, Color(dark, 0.74)], [0.30, 0.56, Color(dark, 0.74), none]]:
		sheet.draw_polygon(PackedVector2Array([Vector2(w * band[0], 0), Vector2(w * band[1], 0), Vector2(w * band[1], h), Vector2(w * band[0], h)]),
			PackedColorArray([band[2], band[3], band[3], band[2]]))
