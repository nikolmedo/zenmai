class_name UiBlueprint
extends Control
## Technical sheet of the player's karakuri: a color plate with callouts, three line elevations drawn from the
## real model, the kokoro and one card per part. Left and right walk the parts; the opening key closes it.

signal closed

const PAPER := Color("123a5e")
const INK := Color("d6f1ff")
const FAINT := Color(0.84, 0.95, 1.0, 0.45)
const SHEET := Vector2(1540, 844)
const VIEWS := [["Front", 0.0], ["Side", 90.0], ["Rear", 180.0]]
const SPREAD := 1.12 ## meters between elevations
const TALL := 1.36 ## meters the color plate shows, more for a robot that would not fit
const EYE := 0.56 / TALL ## height of the lens as a share of what it shows, so the feet always stand on the turntable
const HERO := Rect2(34, 118, 470, 700)
const PLANS := Rect2(524, 118, 700, 392)
const SIDE := Rect2(1244, 118, 262, 392)
const CARDS := Rect2(524, 552, 982, 266)
## Label of each part around the color plate, in 0-1 of it, and the side its line leaves from.
const LABELS := {"head": [Vector2(1.0, 0.04), -1], "torso": [Vector2(0.0, 0.16), 1], "arm_r": [Vector2(0.0, 0.80), 1],
	"arm_l": [Vector2(1.0, 0.70), -1], "legs": [Vector2(1.0, 0.92), -1]}

## Paints every surface with its direction and depth; LINES turns the jumps between them into strokes.
const RELIEF := "shader_type spatial; render_mode unshaded, cull_disabled;
varying float deep;
void vertex() { deep = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
void fragment() { ALBEDO = vec3(NORMAL.xy * 0.5 + 0.5, fract(-deep * 0.5)); }"
const LINES := "shader_type canvas_item;
uniform vec4 ink : source_color;
uniform vec4 wash : source_color;
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * 1.1;
	vec4 a = texture(TEXTURE, UV + vec2(-px.x, -px.y)) - texture(TEXTURE, UV + px);
	vec4 b = texture(TEXTURE, UV + vec2(px.x, -px.y)) - texture(TEXTURE, UV + vec2(-px.x, px.y));
	float crease = smoothstep(0.16, 0.42, length(a.rgb) + length(b.rgb));
	float rim = smoothstep(0.2, 0.7, abs(a.a) + abs(b.a));
	vec4 here = texture(TEXTURE, UV);
	float light = 0.55 + 0.45 * here.g;
	COLOR = mix(vec4(wash.rgb * light, wash.a * here.a), ink, max(rim, crease * 0.8));
}"

var _session: GameSession
var _parts := {} ## slot -> {item, data, hp, max}
var _page: Control
var _hero: SubViewport
var _camera: Camera3D
var _robot: Node3D
var _plans: SubViewport
var _cards := {}
var _lit := "head"
var _width := 0.0 ## meters, measured on the model
var _depth := 0.0
var _height := 0.0


static func make(session: GameSession) -> UiBlueprint:
	var node := UiBlueprint.new()
	node._session = session
	node._assemble()
	return node


func _assemble() -> void:
	theme = UiTheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var state := _session.state
	for slot in Catalog.SLOTS:
		var item: Dictionary = state.equipped_part(slot)
		var full := _session.part_max_hp(item)
		_parts[slot] = {"item": item, "data": _session.catalog.parts[item.id], "max": full, "hp": maxi(full - int(item.damage), 0)}
	_page = Control.new()
	_page.size = SHEET
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_page.draw.connect(_draw_page)
	_hero = _viewport(HERO.size * 1.4)
	_robot = _model()
	_robot.rotation_degrees.y = -20.0
	_hero.add_child(_robot)
	_camera = _lens(_hero, TALL, 0.0)
	_print(_hero, HERO)
	_plans = _viewport(PLANS.size * 2.0)
	for i in VIEWS.size():
		var model := _model()
		model.position.x = (1 - i) * SPREAD # the camera looks toward +Z, so X runs to the left
		model.rotation_degrees.y = VIEWS[i][1]
		_plans.add_child(model)
		_flatten(model)
	_lens(_plans, SPREAD * 3.0 * PLANS.size.y / PLANS.size.x, 0.0)
	var plan := _print(_plans, PLANS)
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = LINES
	paint.set_shader_parameter("ink", INK)
	paint.set_shader_parameter("wash", Color(0.42, 0.7, 0.92, 0.3))
	plan.material = paint
	var marks := Control.new() # above both prints
	marks.size = SHEET
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.draw.connect(_draw_marks.bind(marks))
	_page.add_child(marks)
	_add_side()
	_add_cards(marks)
	var hints := UiTheme.box(false, 22)
	for hint: Array in [["ui_left", "Previous part"], ["ui_right", "Next part"], ["ui_cancel", "Back"]]:
		var row := UiTheme.box(false, 8)
		row.add_child(UiGlyph.make(hint[0]))
		row.add_child(UiTheme.label(hint[1], 17, INK, "bold"))
		if hint[0] == "ui_cancel":
			row.mouse_filter = Control.MOUSE_FILTER_STOP
			row.gui_input.connect(func(event: InputEvent) -> void:
				if event is InputEventMouseButton and event.pressed:
					closed.emit())
		hints.add_child(row)
	_page.add_child(hints)
	hints.position = Vector2(1060, 50)


func _ready() -> void:
	resized.connect(_fit)
	_fit()
	_measure()
	# Joints settle on the first frame; the prints are taken after it and never again.
	for frame in 3:
		await get_tree().process_frame
	_hero.render_target_update_mode = SubViewport.UPDATE_ONCE
	_plans.render_target_update_mode = SubViewport.UPDATE_ONCE
	_page.get_child(2).queue_redraw()


func _fit() -> void:
	var zoom := minf((size.x - 40.0) / SHEET.x, (size.y - 32.0) / SHEET.y)
	_page.scale = Vector2.ONE * zoom
	_page.position = (size - SHEET * zoom) * 0.5
	queue_redraw()


# --- Prints of the model ---

func _model() -> Node3D:
	var families := {}
	for slot: String in _parts:
		families[slot] = _parts[slot].data.family
	var node: Node3D = load(UiPhotoLab.KARAKURI).new()
	node.call("build", families, Color(_session.catalog.kokoros[_session.state.kokoro().id].color))
	for slot: String in _parts:
		if _parts[slot].hp == 0:
			node.call("set_broken", slot, true)
	node.call("snap", "idle", 0.0)
	node.process_mode = Node.PROCESS_MODE_DISABLED
	return node


func _viewport(area: Vector2) -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(area)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	UiPhotoLab.light(view)
	add_child(view)
	return view


func _lens(view: SubViewport, tall: float, lift: float) -> Camera3D:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = tall
	camera.position = Vector3(0, 0.56 + lift, -6)
	camera.rotation.y = PI
	camera.far = 14.0
	view.add_child(camera)
	return camera


func _print(view: SubViewport, area: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = view.get_texture()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = area.position
	node.size = area.size
	_page.add_child(node)
	return node


func _flatten(model: Node3D) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = RELIEF
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		node.material_override = paint


func _measure() -> void:
	var box := AABB()
	var first := true
	for node: MeshInstance3D in _plans.find_children("*", "MeshInstance3D", true, false):
		if absf(node.global_position.x - SPREAD) > SPREAD * 0.5: # only the front view
			continue
		var part := node.global_transform * node.get_aabb()
		box = part if first else box.merge(part)
		first = false
	_width = box.size.x
	_depth = box.size.z
	_height = box.end.y
	var tall := maxf(TALL, (_height + 0.03) / (0.5 + EYE))
	_camera.size = tall
	_camera.position.y = EYE * tall


# --- Panels ---

func _add_side() -> void:
	var state := _session.state
	var heart: Dictionary = _session.catalog.kokoros[state.kokoro().id]
	var column := UiTheme.box(true, 5)
	column.position = SIDE.position + Vector2(14, 34)
	column.size = SIDE.size - Vector2(28, 44)
	_page.add_child(column)
	var shot := UiShot.kokoro(state.kokoro().id, Color(heart.color))
	shot.custom_minimum_size = Vector2(0, 116)
	column.add_child(shot)
	var title := UiTheme.label(UiTheme.t("%s kokoro") % UiTheme.t(heart.name), 22, INK, "heading")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var temper := UiTheme.label("%s · %s" % [UiTheme.t(heart.temper), UiTheme.t("Level %d") % state.kokoro().level], 15, FAINT.lerp(INK, 0.4), "bold")
	temper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(temper)
	column.add_child(UiTheme.rule(FAINT))
	var full := 0
	var left := 0
	for slot: String in _parts:
		full += _parts[slot].max
		left += _parts[slot].hp
	var legs: Dictionary = _parts.legs.data
	for row: Array in [["Armor", full, 700.0, ""], ["Speed", legs.speed, 20.0, ""], ["Evasion", legs.evasion, 25.0, " %"], ["Condition", roundi(100.0 * left / full), 100.0, " %"]]:
		var line := UiTheme.box(false, 8)
		line.add_child(UiTheme.label(row[0], 16, INK))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(gap)
		line.add_child(UiTheme.label("%d%s" % [row[1], row[3]], 19, INK, "heading"))
		column.add_child(line)
		column.add_child(UiStatBar.make(row[1] / row[2], UiStatBar.health_color(row[1] / row[2]) if row[0] == "Condition" else INK, 6))


func _add_cards(marks: Control) -> void:
	var wide := (CARDS.size.x - 4 * 10.0) / 5.0
	for i in Catalog.SLOTS.size():
		var slot: String = Catalog.SLOTS[i]
		var fact: Dictionary = _parts[slot]
		var card := Button.new()
		card.position = CARDS.position + Vector2(i * (wide + 10.0), 0)
		card.size = Vector2(wide, CARDS.size.y)
		for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			card.add_theme_stylebox_override(state, UiNotch.make({"fill": Color(INK, 0.12 if state == "focus" else 0.05), "notch": 12.0,
				"line": UiTheme.AMBER if state == "focus" else FAINT, "width": 2.5 if state == "focus" else 1.2}))
		card.mouse_entered.connect(card.grab_focus)
		card.focus_entered.connect(func() -> void:
			_lit = slot
			UiFx.play("move")
			marks.queue_redraw())
		_page.add_child(card)
		_cards[slot] = card
		var column := UiTheme.box(true, 2)
		column.position = Vector2(12, 8)
		column.size = card.size - Vector2(24, 16)
		card.add_child(column)
		column.add_child(UiTheme.label(UiTheme.t(UiTheme.SLOT_NAMES[slot]).to_upper(), 14, UiTheme.CYAN, "heading"))
		var title := UiTheme.paragraph(fact.data.name, 16, INK)
		title.add_theme_font_override("font", UiTheme.bold_font())
		title.add_theme_constant_override("line_spacing", -3)
		title.max_lines_visible = 2
		title.custom_minimum_size.y = 40
		column.add_child(title)
		var shot := UiShot.part(fact.data.family, slot, INK)
		shot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(shot)
		var facts := [["Armor", "%d / %d" % [fact.hp, fact.max]]]
		if fact.data.has("action"):
			var action: Dictionary = fact.data.action
			facts.append([UiDetail.KINDS[action.kind], str(Catalog.power(fact.data, fact.item.level))])
			facts.append(["Winding", str(action.cost)] if action.accuracy == 0 else ["Accuracy", "%d %%" % action.accuracy])
		elif fact.data.has("speed"):
			facts.append(["Speed", str(fact.data.speed)])
			facts.append(["Evasion", "%d %%" % fact.data.evasion])
		else:
			facts.append(["Element", UiTheme.t(UiTheme.ELEMENT_NAMES[fact.data.element])])
			facts.append(["Family", UiTheme.t(fact.data.family_name)])
		for pair: Array in facts:
			var line := UiTheme.box(false, 4)
			var name_label := UiTheme.label(pair[0], 14, INK.darkened(0.15))
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(name_label)
			line.add_child(UiTheme.label(pair[1], 15, UiTheme.DANGER if pair[0] == "Armor" and fact.hp == 0 else INK, "heading"))
			column.add_child(line)
	for i in Catalog.SLOTS.size():
		var card: Button = _cards[Catalog.SLOTS[i]]
		card.focus_neighbor_left = card.get_path_to(_cards[Catalog.SLOTS[posmod(i - 1, 5)]])
		card.focus_neighbor_right = card.get_path_to(_cards[Catalog.SLOTS[(i + 1) % 5]])
		card.focus_neighbor_top = NodePath(".")
		card.focus_neighbor_bottom = NodePath(".")
		card.focus_next = card.focus_neighbor_right
		card.focus_previous = card.focus_neighbor_left


func focus_part(slot := "head") -> void:
	_cards[slot].grab_focus()


# --- Drawing ---

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER.darkened(0.25))
	var area := Rect2(_page.position, SHEET * _page.scale)
	draw_rect(area, PAPER)
	for step: Array in [[20.0, 0.045], [100.0, 0.1]]:
		var x := 0.0
		while x <= size.x:
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color(INK, step[1]), 1.0)
			x += step[0]
		var y := 0.0
		while y <= size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(INK, step[1]), 1.0)
			y += step[0]


func _draw_page() -> void:
	var edge := UiNotch.outline(Rect2(Vector2(8, 8), SHEET - Vector2(16, 16)), 26.0)
	edge.append(edge[0])
	_page.draw_polyline(edge, INK, 2.0, true)
	# Title block: it steps down to the rest of the sheet.
	_page.draw_polyline(PackedVector2Array([Vector2(8, 100), Vector2(600, 100), Vector2(640, 40), Vector2(SHEET.x - 8, 40)]), FAINT, 1.5, true)
	var state := _session.state
	var families := {}
	for slot: String in _parts:
		families[_parts[slot].data.family_name] = families.get(_parts[slot].data.family_name, 0) + 1
	var main: String = _parts.torso.data.family_name
	UiIcon.paint(_page, "key", Rect2(30, 30, 52, 52), UiTheme.AMBER)
	_text(Vector2(98, 42), UiTheme.t("Technical sheet").to_upper(), 16, UiTheme.CYAN)
	_text(Vector2(98, 84), ("%s · %s" % [UiTheme.t(main), UiTheme.t(_session.catalog.kokoros[state.kokoro().id].name)]).to_upper(), 40, INK)
	var build := UiTheme.t("Factory set") if families.size() == 1 else UiTheme.t("Custom build: %d families") % families.size()
	_text(Vector2(664, 78), "%s   ·   %s" % [UiTheme.t("Artisan: %s") % state.trainer.name, build], 17, INK)
	_text(Vector2(664, 31), "KK-%s-%03d" % [main.left(3).to_upper(), int(state.kokoro_uid) * 7 + 14], 15, FAINT)
	for area: Rect2 in [PLANS, SIDE]:
		var frame := UiNotch.outline(area, 12.0)
		frame.append(frame[0])
		_page.draw_polyline(frame, FAINT, 1.2, true)
	_text(CARDS.position + Vector2(0, -14), UiTheme.t("Parts breakdown").to_upper(), 16, UiTheme.CYAN)
	_text(PLANS.position + Vector2(14, 24), UiTheme.t("Views").to_upper(), 16, UiTheme.CYAN)
	_text(SIDE.position + Vector2(14, 24), UiTheme.t("Core").to_upper(), 16, UiTheme.CYAN)
	# Turntable under the color plate.
	var foot := HERO.position + Vector2(HERO.size.x * 0.5, HERO.size.y * (0.5 + EYE) - 2.0)
	for ring: Array in [[205.0, 0.5], [160.0, 0.25]]:
		_page.draw_set_transform(foot, 0.0, Vector2(1.0, 0.16))
		_page.draw_arc(Vector2.ZERO, ring[0], 0, TAU, 60, Color(INK, ring[1]), 2.0, true)
	_page.draw_set_transform(Vector2.ZERO)


func _draw_marks(on: Control) -> void:
	if not is_inside_tree():
		return
	# Elevations: captions and measures taken from the model.
	var scale := PLANS.size.x / (SPREAD * 3.0)
	var ground := PLANS.get_center().y + 0.56 * scale
	for i in VIEWS.size():
		var x := PLANS.position.x + PLANS.size.x * (i + 0.5) / 3.0
		_text(Vector2(x, PLANS.end.y - 14), UiTheme.t(VIEWS[i][0]).to_upper(), 16, INK, HORIZONTAL_ALIGNMENT_CENTER, on)
		on.draw_line(Vector2(x - 92, ground), Vector2(x + 92, ground), FAINT, 1.0)
		var half: float = (_depth if i == 1 else _width) * scale * 0.5
		if i < 2:
			_measure_line(on, Vector2(x - half, ground + 16), Vector2(x + half, ground + 16), "%d cm" % roundi((_depth if i == 1 else _width) * 100.0))
	var left := PLANS.position.x + PLANS.size.x / 3.0 - 4.0
	_measure_line(on, Vector2(left, ground - _height * scale), Vector2(left, ground), "%d cm" % roundi(_height * 100.0))
	# Callouts of the color plate.
	for slot: String in LABELS:
		var lit := slot == _lit
		var tone := UiTheme.AMBER if lit else INK
		var words: String = UiTheme.t(_parts[slot].data.name)
		var area := Vector2(clampf(UiTheme.bold_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 24.0, 110.0, 210.0), 46)
		var rect := Rect2(HERO.position + LABELS[slot][0] * (HERO.size - area), area)
		var side: int = LABELS[slot][1]
		var spot: Vector3 = _robot.call("slot_position", slot)
		if slot == "legs":
			spot += _robot.basis * Vector3(-0.12, -0.05, 0)
		var tip := HERO.position + _camera.unproject_position(spot) / Vector2(_hero.size) * HERO.size
		var start := Vector2(rect.end.x if side > 0 else rect.position.x, rect.get_center().y)
		var elbow := start + Vector2(18 * side, 0)
		if (tip.x - start.x) * side < 18.0: # straight above or below its label
			var up := tip.y < rect.position.y
			start = Vector2(clampf(tip.x, rect.position.x + 14, rect.end.x - 14), rect.position.y if up else rect.end.y)
			elbow = start + Vector2(0, -12 if up else 12)
		on.draw_polyline(PackedVector2Array([start, elbow, tip]), PAPER.darkened(0.4), 4.0, true)
		on.draw_polyline(PackedVector2Array([start, elbow, tip]), tone, 2.4 if lit else 1.5, true)
		on.draw_circle(tip, 6.0, PAPER.darkened(0.4))
		on.draw_circle(tip, 4.0, tone)
		on.draw_style_box(UiNotch.make({"fill": Color(PAPER.darkened(0.35), 0.92), "line": tone if lit else FAINT, "width": 2.0 if lit else 1.2, "notch": 8.0}), rect)
		_text(rect.position + Vector2(12, 19), UiTheme.t(UiTheme.SLOT_NAMES[slot]).to_upper(), 14, tone, HORIZONTAL_ALIGNMENT_LEFT, on)
		on.draw_string(UiTheme.bold_font(), rect.position + Vector2(12, 37), words, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 14, INK)


func _measure_line(on: Control, from: Vector2, to: Vector2, words: String) -> void:
	on.draw_line(from, to, FAINT, 1.2)
	var cross := (to - from).orthogonal().normalized() * 6.0
	for end: Vector2 in [from, to]:
		on.draw_line(end - cross, end + cross, INK, 1.6)
	var middle := (from + to) * 0.5
	var wide := UiTheme.heading_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	on.draw_rect(Rect2(middle - Vector2(wide * 0.5 + 5, 9), Vector2(wide + 10, 18)), PAPER)
	_text(middle + Vector2(0, 5), words, 14, INK, HORIZONTAL_ALIGNMENT_CENTER, on)


func _text(at: Vector2, words: String, points: int, tone: Color, align := HORIZONTAL_ALIGNMENT_LEFT, on: Control = _page) -> void:
	var font := UiTheme.heading_font()
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	on.draw_string(font, at - Vector2(wide * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 0.0, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tone)


# --- Input ---

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("workshop"):
		get_viewport().set_input_as_handled()
		UiFx.play("cancel")
		closed.emit()
	elif event.is_action_pressed("tab_left") or event.is_action_pressed("tab_right"):
		get_viewport().set_input_as_handled()
		var step := -1 if event.is_action_pressed("tab_left") else 1
		focus_part(Catalog.SLOTS[posmod(Catalog.SLOTS.find(_lit) + step, 5)])
