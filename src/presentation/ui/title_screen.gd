class_name TitleScreen
extends UiScreen
## Elevation drawing of Shiokaze with the stopped lighthouse clock, plus the main menu.

signal new_game
signal load_requested(slot: String)
signal quit_requested

var _menu: VBoxContainer
var _section: VBoxContainer
var _tagline: Control
var _gap: Control
var _return_to := ""
var _time := 0.0


func _build() -> void:
	UiSettings.apply()
	var left := UiTheme.box(true, 14)
	left.custom_minimum_size.x = 560
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(left)
	var logo := UiTheme.label("KARAKURI", 118, UiTheme.INK, "heading")
	logo.add_theme_constant_override("line_spacing", 0)
	left.add_child(logo)
	var line := UiTheme.box(false, 14)
	line.add_child(UiIcon.make("key", 46, UiTheme.SEAL))
	line.add_child(UiTheme.label("Corazón de Cuerda", 38, UiTheme.SEAL_TEXT, "heading"))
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
		button.custom_minimum_size = Vector2(440, 58)
		_menu.add_child(button)
	var language := UiSections.language()
	language.custom_minimum_size.x = 440
	_menu.add_child(language)
	set_hints([["ui_accept", "Elegir"]])


func _open(section: String) -> void:
	_return_to = section
	for child in _section.get_children():
		_section.remove_child(child)
		child.queue_free()
	_section.add_child(UiTheme.label("Cargar partida" if section == "load" else "Opciones", 30, UiTheme.INDIGO, "heading"))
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


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var top := Color("8fcfd8")
	var low := Color("f9ecd0")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h * 0.8), Vector2(0, h * 0.8)]), PackedColorArray([top, top, low, low]))
	var tower := Vector2(w - minf(w * 0.24, 480.0), h * 0.8)
	var clock := tower + Vector2(0, -h * 0.47)
	# A great gear rises behind the tower like a sun.
	var gear := UiIcon.gear_points(clock, h * 0.37, h * 0.325, 22, _time * 0.03)
	draw_colored_polygon(gear, Color("f58f6c"))
	draw_circle(clock, h * 0.275, Color("f7ab88"))
	for i in 11:
		var way := Vector2.from_angle(_time * 0.03 + i * TAU / 11.0)
		draw_line(clock + way * h * 0.17, clock + way * h * 0.275, Color("f58f6c"), 9.0, true)
	for cloud in [[0.06, 0.13, 0.8, 5.0], [0.47, 0.2, 1.25, 8.0], [0.9, 0.36, 1.0, 6.0], [0.7, 0.07, 0.6, 3.0]]:
		_cloud(Vector2(fposmod(w * cloud[0] + _time * cloud[3] + 260.0, w + 520.0) - 260.0, h * cloud[1]), h * 0.055 * cloud[2])
	_town(Color("7f9fc4"), h * 0.80, h * 0.10, 62.0, 7)
	_town(UiTheme.INDIGO, h * 0.82, h * 0.065, 84.0, 3)
	# Rock, tower and the clock stopped at 11:11.
	draw_colored_polygon(PackedVector2Array([tower + Vector2(-250, 60), tower + Vector2(-170, -14), tower + Vector2(-60, -34), tower + Vector2(90, -30), tower + Vector2(190, 4), tower + Vector2(270, 60)]), Color("4a6a5a"))
	var foot := h * 0.105
	var neck := h * 0.07
	var tall := h * 0.59
	_quad(tower, foot, neck, 0.0, tall, UiTheme.SHEET)
	for band in [[0.05, 0.16], [0.36, 0.47]]:
		_quad(tower, foot, neck, tall * band[0], tall * band[1], UiTheme.SEAL, tall)
	draw_colored_polygon(PackedVector2Array([tower + Vector2(foot * 0.35, 0), tower + Vector2(foot, 0), tower + Vector2(neck, -tall), tower + Vector2(neck * 0.35, -tall)]), Color(UiTheme.INDIGO, 0.2))
	var deck := tower + Vector2(0, -tall)
	draw_rect(Rect2(deck + Vector2(-neck * 1.45, -10), Vector2(neck * 2.9, 14)), UiTheme.INK)
	draw_rect(Rect2(deck + Vector2(-neck * 0.72, -10 - h * 0.075), Vector2(neck * 1.44, h * 0.075)), Color("ffe08a"))
	for i in 4:
		var x := lerpf(-neck * 0.72, neck * 0.72, i / 3.0)
		draw_line(deck + Vector2(x, -10), deck + Vector2(x, -10 - h * 0.075), UiTheme.INK, 4.0)
	var roof := deck + Vector2(0, -10 - h * 0.075)
	draw_colored_polygon(PackedVector2Array([roof + Vector2(-neck * 1.15, 4), roof + Vector2(-neck * 0.3, -h * 0.045), roof + Vector2(0, -h * 0.085), roof + Vector2(neck * 0.3, -h * 0.045), roof + Vector2(neck * 1.15, 4)]), UiTheme.INDIGO)
	draw_circle(clock, h * 0.115, UiTheme.INK)
	draw_circle(clock, h * 0.107, UiTheme.BRASS)
	draw_circle(clock, h * 0.092, UiTheme.SHEET)
	for i in 12:
		var way := Vector2.from_angle(i * TAU / 12.0)
		draw_line(clock + way * h * 0.074, clock + way * h * 0.086, UiTheme.INK, 5.0 if i % 3 == 0 else 2.5, true)
	var hour := Vector2.from_angle(TAU * (11.0 + 11.0 / 60.0) / 12.0 - PI * 0.5)
	var minute := Vector2.from_angle(TAU * 11.0 / 60.0 - PI * 0.5)
	draw_line(clock - hour * h * 0.012, clock + hour * h * 0.048, UiTheme.INK, 8.0, true)
	draw_line(clock - minute * h * 0.016, clock + minute * h * 0.072, UiTheme.INK, 5.0, true)
	draw_circle(clock, h * 0.011, UiTheme.SEAL)
	for row in 5:
		_waves(h * 0.83 + row * h * 0.043, 54.0 + row * 9.0, row, [Color("6fc0c4"), Color("4fb0b6"), UiTheme.SEA, Color("2a8896"), Color("2b6f8a")][row])
	# Paper wash behind the menu keeps the lettering readable.
	var wash := Color(UiTheme.PAPER, 0.93)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w * 0.36, 0), Vector2(w * 0.36, h), Vector2(0, h)]), PackedColorArray([wash, wash, wash, wash]))
	draw_polygon(PackedVector2Array([Vector2(w * 0.36, 0), Vector2(w * 0.56, 0), Vector2(w * 0.56, h), Vector2(w * 0.36, h)]), PackedColorArray([wash, Color(wash, 0.0), Color(wash, 0.0), wash]))
	UiScreen.draw_grid(self, size)
	# The lighthouse as an elevation drawing.
	var ink := Color(UiTheme.INK, 0.75)
	UiScreen.draw_dimension(self, tower + Vector2(-foot - 70, 0), Vector2(tower.x - foot - 70, roof.y - h * 0.085), "38 m", UiTheme.INK)
	var tag := clock + Vector2(h * 0.2, -h * 0.2)
	draw_line(clock + Vector2(h * 0.08, -h * 0.08), tag, ink, 1.6, true)
	draw_rect(Rect2(tag + Vector2(0, -28), Vector2(134, 28)), Color(UiTheme.SHEET, 0.92))
	draw_rect(Rect2(tag + Vector2(0, -28), Vector2(134, 28)), UiTheme.INK, false, 1.6)
	draw_string(UiTheme.heading_font(), tag + Vector2(9, -8), UiTheme.t("11:11, detenido"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiTheme.INK)


func _quad(base: Vector2, foot: float, neck: float, from: float, to: float, color: Color, tall := 0.0) -> void:
	var total := tall if tall > 0.0 else to
	var a := lerpf(foot, neck, from / total)
	var b := lerpf(foot, neck, to / total)
	var points := PackedVector2Array([base + Vector2(-a, -from), base + Vector2(-b, -to), base + Vector2(b, -to), base + Vector2(a, -from)])
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, UiTheme.INK, 3.0, true)


func _cloud(at: Vector2, r: float) -> void:
	for pass_index in 2:
		var color := UiTheme.INK if pass_index == 0 else Color("fffaf0")
		var grow := 2.5 if pass_index == 0 else 0.0
		for puff in [[-1.9, 0.1, 0.7], [-0.9, -0.35, 1.0], [0.3, -0.6, 1.25], [1.5, -0.2, 0.95], [2.3, 0.15, 0.65]]:
			draw_circle(at + Vector2(puff[0], puff[1]) * r, puff[2] * r + grow, color)
		draw_rect(Rect2(at + Vector2(-2.4 * r - grow, 0.1 * r), Vector2(5.1 * r + grow * 2, 0.7 * r + grow)), color)


func _town(color: Color, ground: float, height: float, step: float, salt: int) -> void:
	var x := -20.0
	var i := 0
	while x < size.x + 40.0:
		var tall := height * (0.55 + 0.45 * absf(sin(i * 2.17 + salt)))
		var wide := step * (0.8 + 0.3 * absf(cos(i * 1.31 + salt)))
		draw_colored_polygon(PackedVector2Array([Vector2(x, ground + 40), Vector2(x, ground - tall), Vector2(x - 8, ground - tall), Vector2(x + wide * 0.5, ground - tall - height * 0.3),
			Vector2(x + wide + 8, ground - tall), Vector2(x + wide, ground - tall), Vector2(x + wide, ground + 40)]), color)
		if (i + salt) % 2 == 0:
			draw_rect(Rect2(x + wide * 0.38, ground - tall * 0.7, 12, 15), Color("ffe3a0", 0.9))
		x += wide + 3.0
		i += 1


## Flat bands of sea with short engraved strokes.
func _waves(y: float, step: float, row: int, color: Color) -> void:
	draw_rect(Rect2(0, y, size.x, size.y - y), color)
	draw_line(Vector2(0, y), Vector2(size.x, y), Color(UiTheme.SHEET, 0.7), 2.0)
	var x := fposmod(_time * (7.0 + row * 4.0) * (1 if row % 2 == 0 else -1), step * 3.0) - step * 3.0
	while x < size.x:
		draw_line(Vector2(x, y + 13), Vector2(x + step * 1.3, y + 13), Color(UiTheme.SHEET, 0.55), 2.0)
		draw_line(Vector2(x + step * 1.7, y + 23), Vector2(x + step * 2.3, y + 23), Color(UiTheme.SHEET, 0.35), 2.0)
		x += step * 3.0
