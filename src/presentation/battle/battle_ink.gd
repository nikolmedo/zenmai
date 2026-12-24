class_name BattleInk
extends RefCounted
## Drawings shared by the battle interface: springs, element stamps and the robot hologram.

const TEAM: Array[Color] = [Color("6cc2ff"), Color("ff7f66")]
const HEALTHY := UiTheme.GOOD
const WORN := Color("ffd24d")
const HURT := UiTheme.DANGER

static var _figure := {}


static func health(ratio: float) -> Color:
	return HURT if ratio <= 0.3 else (WORN if ratio <= 0.65 else HEALTHY)


## One unit of winding seen from the side: a brass spring between two seats, or its faint outline when spent.
static func coil(on: CanvasItem, at: Vector2, tall: float, full: bool) -> void:
	var w := tall * 0.27
	const TURNS := 4
	for layer: Array in ([[0.14, Color("ffcf70")]] if full else [[0.05, Color(UiTheme.TEXT, 0.3)]]):
		for i in TURNS:
			var y := tall * (-0.36 + 0.72 * i / (TURNS - 1))
			on.draw_line(at + Vector2(-w, y + tall * 0.05), at + Vector2(w, y - tall * 0.05), layer[1], maxf(tall * layer[0], 1.2), true)
	for end: float in [-0.53, 0.53]:
		var p := at + Vector2(0, end * tall)
		on.draw_line(p - Vector2(w * 1.1, 0), p + Vector2(w * 1.1, 0), Color("ffe3a6") if full else Color(UiTheme.TEXT, 0.35), 2.0 if full else 1.3)


static func coils(on: CanvasItem, at: Vector2, tall: float, full: int, total: int, gap: float) -> void:
	for i in total:
		coil(on, at + Vector2(i * gap, 0), tall, i < full)


## Hexagonal bolt-head stamp with the sign of the element.
static func element(on: CanvasItem, at: Vector2, r: float, id: String, faded := false) -> void:
	var tone: Color = UiTheme.ELEMENTS.get(id, UiTheme.CYAN)
	if faded:
		tone = Color("5a6b7a")
	var seal := PackedVector2Array()
	for p in BattleFx.hexagon(r):
		seal.append(at + p)
	on.draw_colored_polygon(seal, tone)
	var pale := UiTheme.DEEP
	match id:
		"strike":
			for i in 3:
				var x := (i - 1) * r * 0.36
				on.draw_line(at + Vector2(x, -r * (0.5 - absf(i - 1) * 0.16)), at + Vector2(x, r * (0.5 - absf(i - 1) * 0.16)), pale, r * 0.2)
		"slash":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.52, 0.5) * r, at + Vector2(0.1, -0.5) * r, at + Vector2(0.56, -0.56) * r, at + Vector2(0.42, -0.1) * r]), pale)
		"shot":
			on.draw_arc(at, r * 0.42, 0, TAU, 24, pale, r * 0.13, true)
			for i in 4:
				var way := Vector2.from_angle(TAU * i / 4.0)
				on.draw_line(at + way * r * 0.26, at + way * r * 0.7, pale, r * 0.13)
		"spark":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.18, -0.68) * r, at + Vector2(-0.4, 0.12) * r, at + Vector2(-0.04, 0.12) * r,
				at + Vector2(-0.18, 0.68) * r, at + Vector2(0.4, -0.14) * r, at + Vector2(0.04, -0.14) * r]), pale)
		_:
			on.draw_line(at - Vector2(r * 0.45, 0), at + Vector2(r * 0.45, 0), pale, r * 0.2)
			on.draw_line(at - Vector2(0, r * 0.45), at + Vector2(0, r * 0.45), pale, r * 0.2)


static func text(on: CanvasItem, at: Vector2, words: String, size: int, tone := UiTheme.TEXT, align := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null, limit := -1.0) -> void:
	var face := font if font else UiTheme.bold_font()
	while limit > 0.0 and words.length() > 2 and face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > limit:
		words = words.trim_suffix("…").left(-1) + "…"
	var wide := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var shift := 0.0 if align == HORIZONTAL_ALIGNMENT_LEFT else (wide if align == HORIZONTAL_ALIGNMENT_RIGHT else wide * 0.5)
	on.draw_string(face, Vector2(at.x - shift, at.y + (face.get_ascent(size) - face.get_descent(size)) * 0.5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tone)


## Words before a name that say nothing without it.
const TITLES := ["Mrs.", "Grandma", "Sister", "Master", "Foreman"]


## First name when the full one does not fit, or the name after a title. Numbered labels such as "Vector 2" stay whole.
static func short_name(label: String, limit: float, size: int) -> String:
	var full := I18n.text(label)
	if UiTheme.bold_font().get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= limit:
		return full
	var last := full.get_slice(" ", full.get_slice_count(" ") - 1)
	if last.is_valid_int():
		return full
	return last if label.get_slice(" ", 0) in TITLES else full.get_slice(" ", 0)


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


## `ratios` holds the health of each slot; `lit` is filled in amber.
static func draw_figure(on: CanvasItem, origin: Vector2, scale: float, ratios: Dictionary, lit := "", glass := UiTheme.CYAN) -> void:
	for slot: String in figure():
		var ratio: float = ratios.get(slot, 1.0)
		var tone := UiTheme.AMBER if slot == lit else (health(ratio) if ratio > 0.0 else Color(UiTheme.DANGER, 0.55))
		for shape: PackedVector2Array in figure()[slot]:
			var points := PackedVector2Array()
			for p in shape:
				points.append(origin + p * scale)
			on.draw_colored_polygon(points, Color(tone, 0.5 if slot == lit else (0.34 if ratio > 0.0 else 0.08)))
			points.append(points[0])
			on.draw_polyline(points, tone, 3.5 if slot == lit else maxf(1.3, scale * 0.8), true)
			if ratio <= 0.0:
				var middle := Vector2.ZERO
				for p in shape:
					middle += (origin + p * scale) / shape.size()
				for way: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
					on.draw_line(middle - way * 6.0 * scale, middle + way * 6.0 * scale, UiTheme.DANGER, maxf(1.6, scale * 1.2), true)
	on.draw_rect(Rect2(origin + Vector2(38, 21) * scale, Vector2(24, 5) * scale), glass.lightened(0.4))
	var core := PackedVector2Array()
	for p in BattleFx.hexagon(7.0 * scale):
		core.append(origin + Vector2(50, 57) * scale + p)
	on.draw_colored_polygon(core, glass)
