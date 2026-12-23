class_name BattleInk
extends RefCounted
## Drawings shared by the battle interface: springs, element stamps, dimension lines and the robot blueprint.

const TEAM: Array[Color] = [Color("34508c"), Color("c6402a")]
const HEALTHY := Color("86bb74")
const WORN := Color("e8b04c")
const HURT := Color("e2674b")
const LIT := Color("ffdf9e")

static var _figure := {}


static func health(ratio: float) -> Color:
	return HURT if ratio <= 0.3 else (WORN if ratio <= 0.65 else HEALTHY)


## One unit of cuerda seen from the side: a brass spring between two seats, or its pencil outline when spent.
static func coil(on: CanvasItem, at: Vector2, tall: float, full: bool) -> void:
	var w := tall * 0.27
	const TURNS := 4
	for layer: Array in ([[0.19, UiTheme.INK], [0.1, Color("eebc62")]] if full else [[0.05, Color(UiTheme.INK, 0.3)]]):
		for i in TURNS:
			var y := tall * (-0.36 + 0.72 * i / (TURNS - 1))
			on.draw_line(at + Vector2(-w, y + tall * 0.05), at + Vector2(w, y - tall * 0.05), layer[1], maxf(tall * layer[0], 1.2), true)
	for end: float in [-0.53, 0.53]:
		var p := at + Vector2(0, end * tall)
		on.draw_line(p - Vector2(w * 1.1, 0), p + Vector2(w * 1.1, 0), UiTheme.INK if full else Color(UiTheme.INK, 0.35), 2.4 if full else 1.3)


static func coils(on: CanvasItem, at: Vector2, tall: float, full: int, total: int, gap: float) -> void:
	for i in total:
		coil(on, at + Vector2(i * gap, 0), tall, i < full)


## Hexagonal bolt-head stamp with the sign of the element.
static func element(on: CanvasItem, at: Vector2, r: float, id: String, faded := false) -> void:
	var tone: Color = UiTheme.ELEMENTS.get(id, UiTheme.INDIGO)
	if faded:
		tone = Color("a9a8b4")
	var seal := PackedVector2Array()
	for p in BattleFx.hexagon(r):
		seal.append(at + p)
	on.draw_colored_polygon(seal, tone)
	var pale := UiTheme.SHEET
	match id:
		"golpe":
			for i in 3:
				var x := (i - 1) * r * 0.36
				on.draw_line(at + Vector2(x, -r * (0.5 - absf(i - 1) * 0.16)), at + Vector2(x, r * (0.5 - absf(i - 1) * 0.16)), pale, r * 0.2)
		"corte":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.52, 0.5) * r, at + Vector2(0.1, -0.5) * r, at + Vector2(0.56, -0.56) * r, at + Vector2(0.42, -0.1) * r]), pale)
		"disparo":
			on.draw_arc(at, r * 0.42, 0, TAU, 24, pale, r * 0.13, true)
			for i in 4:
				var way := Vector2.from_angle(TAU * i / 4.0)
				on.draw_line(at + way * r * 0.26, at + way * r * 0.7, pale, r * 0.13)
		"chispa":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.18, -0.68) * r, at + Vector2(-0.4, 0.12) * r, at + Vector2(-0.04, 0.12) * r,
				at + Vector2(-0.18, 0.68) * r, at + Vector2(0.4, -0.14) * r, at + Vector2(0.04, -0.14) * r]), pale)
		_:
			on.draw_line(at - Vector2(r * 0.45, 0), at + Vector2(r * 0.45, 0), pale, r * 0.2)
			on.draw_line(at - Vector2(0, r * 0.45), at + Vector2(0, r * 0.45), pale, r * 0.2)


static func text(on: CanvasItem, at: Vector2, words: String, size: int, tone := UiTheme.INK, align := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null, limit := -1.0) -> void:
	var face := font if font else UiTheme.bold_font()
	while limit > 0.0 and words.length() > 2 and face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > limit:
		words = words.trim_suffix("…").left(-1) + "…"
	var wide := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var shift := 0.0 if align == HORIZONTAL_ALIGNMENT_LEFT else (wide if align == HORIZONTAL_ALIGNMENT_RIGHT else wide * 0.5)
	on.draw_string(face, Vector2(at.x - shift, at.y + (face.get_ascent(size) - face.get_descent(size)) * 0.5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tone)


## First name when the full one does not fit. Numbered labels such as "Vector 2" stay whole.
static func short_name(label: String, limit: float, size: int) -> String:
	var full := I18n.text(label)
	if UiTheme.bold_font().get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= limit:
		return full
	return full if full.get_slice(" ", full.get_slice_count(" ") - 1).is_valid_int() else full.get_slice(" ", 0)


static func graph(on: CanvasItem, rect: Rect2, step := 20.0) -> void:
	var fine := Color(UiTheme.INDIGO, 0.07)
	var bold := Color(UiTheme.INDIGO, 0.15)
	for i in range(1, int(rect.size.x / step)):
		on.draw_line(rect.position + Vector2(i * step, 0), rect.position + Vector2(i * step, rect.size.y), bold if i % 5 == 0 else fine, 1.0)
	for i in range(1, int(rect.size.y / step)):
		on.draw_line(rect.position + Vector2(0, i * step), rect.position + Vector2(rect.size.x, i * step), bold if i % 5 == 0 else fine, 1.0)


## Drafting dimension: thin line with slanted end ticks.
static func dimension(on: CanvasItem, from: Vector2, to: Vector2, tone := UiTheme.INK, tick := 7.0) -> void:
	var way := (to - from).normalized()
	var slant := (way + way.orthogonal()).normalized() * tick
	on.draw_line(from - way * tick, to + way * tick, tone, 1.5, true)
	for p: Vector2 in [from, to]:
		on.draw_line(p - slant, p + slant, tone, 2.5, true)
		on.draw_line(p - way.orthogonal() * tick, p + way.orthogonal() * tick, Color(tone, 0.6), 1.2, true)


## Front elevation of a robot in a 100 x 140 box: slot -> polygons. The viewer sees its right arm on the left.
static func figure() -> Dictionary:
	if _figure.is_empty():
		var shoulder := PackedVector2Array([Vector2(31, 45), Vector2(20, 43), Vector2(10, 51), Vector2(10, 63), Vector2(24, 65), Vector2(31, 58)])
		var fore := PackedVector2Array([Vector2(13, 68), Vector2(23, 68), Vector2(26, 76), Vector2(24, 95), Vector2(20, 104), Vector2(11, 104), Vector2(6, 95), Vector2(7, 76)])
		var thigh := PackedVector2Array([Vector2(37, 91), Vector2(48, 91), Vector2(47, 106), Vector2(36, 106)])
		var boot := PackedVector2Array([Vector2(35, 109), Vector2(47, 109), Vector2(48, 128), Vector2(50, 138), Vector2(26, 138), Vector2(28, 129), Vector2(33, 124)])
		_figure = {
			"legs": [thigh, _flip(thigh), boot, _flip(boot)],
			"torso": [PackedVector2Array([Vector2(39, 78), Vector2(61, 78), Vector2(63, 88), Vector2(56, 94), Vector2(44, 94), Vector2(37, 88)]),
				PackedVector2Array([Vector2(38, 42), Vector2(62, 42), Vector2(70, 50), Vector2(66, 70), Vector2(60, 77), Vector2(40, 77), Vector2(34, 70), Vector2(30, 50)])],
			"arm_r": [shoulder, fore],
			"arm_l": [_flip(shoulder), _flip(fore)],
			"head": [PackedVector2Array([Vector2(39, 8), Vector2(61, 8), Vector2(68, 17), Vector2(68, 29), Vector2(60, 39), Vector2(40, 39), Vector2(32, 29), Vector2(32, 17)])],
		}
	return _figure


static func _flip(shape: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in shape:
		out.append(Vector2(100 - p.x, p.y))
	return out


## `ratios` holds the health of each slot; `lit` gets a thick contour.
static func draw_figure(on: CanvasItem, origin: Vector2, scale: float, ratios: Dictionary, lit := "", glass := UiTheme.SEA) -> void:
	for slot: String in figure():
		var ratio: float = ratios.get(slot, 1.0)
		for shape: PackedVector2Array in figure()[slot]:
			var points := PackedVector2Array()
			for p in shape:
				points.append(origin + p * scale)
			on.draw_colored_polygon(points, health(ratio) if ratio > 0.0 else Color("b4b2c0"))
			var middle := Vector2.ZERO
			for p in points:
				middle += p / points.size()
			points.append(points[0])
			on.draw_polyline(points, UiTheme.SEAL_TEXT if slot == lit else UiTheme.INK, 5.0 if slot == lit else maxf(1.5, scale * 0.85), true)
			if ratio <= 0.0:
				for way: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
					on.draw_line(middle - way * 6.0 * scale, middle + way * 6.0 * scale, UiTheme.SEAL_TEXT, maxf(1.8, scale * 1.4), true)
	on.draw_rect(Rect2(origin + Vector2(37, 20) * scale, Vector2(26, 7) * scale), UiTheme.INK)
	on.draw_rect(Rect2(origin + Vector2(40, 22) * scale, Vector2(20, 3) * scale), glass.lightened(0.3))
	for ring: Array in [[8.0, UiTheme.INK], [6.0, glass]]:
		var core := PackedVector2Array()
		for p in BattleFx.hexagon(ring[0] * scale):
			core.append(origin + Vector2(50, 59) * scale + p)
		on.draw_colored_polygon(core, ring[1])
	if scale > 1.5:
		# Panel lines and hinge pins, only legible at drawing size.
		var pencil := Color(UiTheme.INK, 0.45)
		for item: Array in [[37, 47, 63, 47], [44, 82, 56, 82], [44, 86, 56, 86], [10, 80, 23, 80], [77, 80, 90, 80], [10, 90, 22, 90], [78, 90, 90, 90], [35, 116, 47, 116], [53, 116, 65, 116], [44, 32, 56, 32], [46, 35, 54, 35]]:
			on.draw_line(origin + Vector2(item[0], item[1]) * scale, origin + Vector2(item[2], item[3]) * scale, pencil, 1.5, true)
		for pin: Vector2 in [Vector2(18, 54), Vector2(82, 54), Vector2(41, 99), Vector2(59, 99)]:
			on.draw_arc(origin + pin * scale, 3.4 * scale, 0, TAU, 20, pencil, 1.5, true)
