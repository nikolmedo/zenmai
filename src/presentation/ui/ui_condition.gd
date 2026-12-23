class_name UiCondition
extends Control
## Karakuri condition: a small figure with each part coloured by its remaining armor.

var _health := {"head": 1.0, "torso": 1.0, "arm_r": 1.0, "arm_l": 1.0, "legs": 1.0}
var _kokoro := ""
var _color := UiTheme.SEAL


func read(game: GameSession) -> void:
	for slot in Catalog.SLOTS:
		var item := game.state.equipped_part(slot)
		_health[slot] = clampf(1.0 - float(item.damage) / game.part_max_hp(item), 0.0, 1.0)
	var data: Dictionary = game.catalog.kokoros[game.state.kokoro().id]
	_kokoro = UiTheme.t("%s · Nv. %d") % [UiTheme.t(data.name), game.state.kokoro().level]
	_color = Color(data.color)
	queue_redraw()


func _draw() -> void:
	draw_style_box(UiNotch.make({"notch": 9.0, "drop": Vector2(3, 4)}), Rect2(Vector2.ZERO, size))
	# The figure faces the player, so its right arm is on the left side.
	var at := Vector2(58, 64)
	_part("legs", [-20, 22, -3, 22, -4, 48, -24, 48], at)
	_part("legs", [3, 22, 20, 22, 24, 48, 4, 48], at)
	_part("arm_r", [-42, -12, -27, -12, -30, 24, -44, 24], at)
	_part("arm_l", [27, -12, 42, -12, 44, 24, 30, 24], at)
	_part("torso", [-23, -14, 23, -14, 18, 19, -18, 19], at)
	_part("head", [-15, -48, 15, -48, 20, -34, 12, -18, -12, -18, -20, -34], at)
	draw_circle(at + Vector2(0, 1), 8.0, UiTheme.INK)
	draw_circle(at + Vector2(0, 1), 6.2, _color)
	var broken := 0
	var hurt := 0
	for slot in _health:
		broken += 1 if _health[slot] <= 0.0 else 0
		hurt += 1 if _health[slot] <= 0.5 else 0
	var bold := UiTheme.bold_font()
	draw_string(UiTheme.heading_font(), Vector2(116, 42), _kokoro, HORIZONTAL_ALIGNMENT_LEFT, size.x - 128, 20, UiTheme.INDIGO)
	var note := "En forma"
	var ink := UiTheme.GOOD
	if _health.torso <= 0.0:
		note = "No puede pelear"
		ink = UiTheme.SEAL_TEXT
	elif broken > 0:
		note = "1 pieza rota" if broken == 1 else UiTheme.t("%d piezas rotas") % broken
		ink = UiTheme.SEAL_TEXT
	elif hurt > 0:
		note = "Necesita taller"
		ink = Color("80560f")
	draw_string(bold, Vector2(116, 70), UiTheme.t(note), HORIZONTAL_ALIGNMENT_LEFT, size.x - 128, 18, ink)
	var total := 0.0
	for slot in _health:
		total += _health[slot] / 5.0
	var bar := Rect2(116, 86, size.x - 138, 12)
	draw_rect(bar, UiTheme.AGED)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * total, bar.size.y)), UiStatBar.health_color(total))
	draw_rect(bar, UiTheme.INK, false, 1.6)


func _part(slot: String, flat: Array, at: Vector2) -> void:
	var points := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		points.append(at + Vector2(flat[i], flat[i + 1]))
	var gone: bool = _health[slot] <= 0.0
	draw_colored_polygon(points, UiTheme.SHEET if gone else UiStatBar.health_color(_health[slot]))
	points.append(points[0])
	if gone:
		for i in points.size() - 1:
			draw_dashed_line(points[i], points[i + 1], UiTheme.SEAL_TEXT, 2.0, 4.0)
	else:
		draw_polyline(points, UiTheme.INK, 2.0, true)
