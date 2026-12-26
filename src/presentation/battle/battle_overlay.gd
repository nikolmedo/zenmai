class_name BattleOverlay
extends Control
## Everything pinned to the 3D stage: damage numbers, part notices and the aiming callipers.

var view: Camera3D
var aim := Callable() ## returns the global point being targeted; invalid hides the callipers
var cast: Array[Battler] = [] ## robots that carry their name in the colour of their team
var _notes: Array[Dictionary] = []
var _clock := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func say(at: Vector3, words: String, font_size: int, tone: Color, life := 1.0, delay := 0.0) -> void:
	# Notices born together on the same spot stack upwards.
	var row := _notes.filter(func(n: Dictionary) -> bool: return n.age < 0.6 and n.at.distance_to(at) < 0.7).size()
	if words == I18n.text("Miss"):
		font_size = 48
		tone = Color.WHITE
	_notes.append({"row": row, "at": at, "words": words, "size": font_size, "tone": tone, "life": life, "age": -delay, "drift": randf_range(-16.0, 16.0)})


func tick(delta: float) -> void:
	_clock += delta
	for note in _notes:
		note.age += delta
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n.age < n.life)
	queue_redraw()


func _draw() -> void:
	if view == null:
		return
	if aim.is_valid():
		_callipers(aim.call())
	for who in cast:
		_name(who)
	var font := UiTheme.heading_font()
	for note in _notes:
		if note.age < 0.0 or view.is_position_behind(note.at):
			continue
		var t: float = note.age / note.life
		var pop := 1.0 + 0.7 * maxf(0.0, 1.0 - note.age / 0.12)
		var fade := 1.0 - smoothstep(0.75, 1.0, t)
		var lift := 1.0 - pow(1.0 - minf(t * 1.6, 1.0), 3.0)
		var spot := view.unproject_position(note.at) + Vector2(note.drift * lift, -78.0 * lift - 58.0 * note.row)
		var wide := font.get_string_size(note.words, HORIZONTAL_ALIGNMENT_LEFT, -1, note.size).x
		var room := wide * 0.5 * pop + 40.0 # the pop and the plate must fit too
		spot.x = clampf(spot.x, room, maxf(size.x - room, room))
		spot.y = clampf(spot.y, 120.0, size.y - 60.0)
		draw_set_transform(spot, note.drift * 0.002, Vector2.ONE * pop)
		var base := Vector2(-wide * 0.5, note.size * 0.35)
		if not note.words.is_valid_int():
			# Words get a dark plate: they must read over sky, sails or white armor.
			var plate := Rect2(-wide * 0.5 - 16.0, -note.size * 0.62, wide + 32.0, note.size * 1.24)
			draw_style_box(UiNotch.make({"fill": Color(UiTheme.DEEP, 0.86 * fade), "line": Color(note.tone, 0.9 * fade), "width": 2.0, "notch": 9.0}), plate)
		draw_string_outline(font, base, note.words, HORIZONTAL_ALIGNMENT_LEFT, -1, note.size, 14, Color(UiTheme.DEEP, fade))
		draw_string(font, base, note.words, HORIZONTAL_ALIGNMENT_LEFT, -1, note.size, Color(note.tone, fade))
	draw_set_transform(Vector2.ZERO)


## Name over the head, with the sign of its side: an arrow for the player's team, a diamond for the rivals.
func _name(who: Battler) -> void:
	var at := who.spot("head") + Vector3.UP * 0.42
	if view.is_position_behind(at):
		return
	const POINTS := 19
	var words := I18n.text(who.fighter.label)
	var wide := UiTheme.bold_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, POINTS).x + 46.0
	var spot := view.unproject_position(at)
	# Whoever is out of the picture has no tag: held at the edge it would name somebody else.
	if spot.x < 0.0 or spot.x > size.x or spot.y > size.y:
		return
	spot.y = clampf(spot.y, 96.0, size.y - 190.0)
	# A word just said over the same head ("Guard") keeps its place.
	for note in _notes:
		if note.age >= 0.0 and not note.words.is_valid_int() and not view.is_position_behind(note.at) and absf(view.unproject_position(note.at).x - spot.x) < 90.0:
			spot.y = maxf(spot.y - 62.0, 96.0)
			break
	# Beside the cards of the rivals in the upper corner, not under them.
	var edge := size.x - (StatusCard.SIZE.x + 40.0 if spot.y < StatusCard.SIZE.y * 3.0 + 60.0 else 8.0)
	spot.x = clampf(spot.x, wide * 0.5 + 8.0, edge - wide * 0.5)
	var tone: Color = TeamRing.TONES[who.fighter.team]
	draw_style_box(UiNotch.make({"fill": tone.darkened(0.45), "line": tone.lightened(0.35), "width": 2.0, "notch": 7.0}), Rect2(spot.x - wide * 0.5, spot.y - 16.0, wide, 32.0))
	var sign := spot + Vector2(-wide * 0.5 + 18.0, 0)
	draw_colored_polygon(PackedVector2Array([sign + Vector2(0, -8), sign + Vector2(8, 7), sign + Vector2(-8, 7)] if who.fighter.team == 0 \
		else [sign + Vector2(0, -8), sign + Vector2(8, 0), sign + Vector2(0, 8), sign + Vector2(-8, 0)]), Color.WHITE)
	BattleInk.text(self, spot + Vector2(-wide * 0.5 + 34.0, 0), words, POINTS, Color.WHITE)


## Vernier jaws closing on the selected part.
func _callipers(point: Vector3) -> void:
	if view.is_position_behind(point):
		return
	var at := view.unproject_position(point)
	var r := 46.0 + sin(_clock * 5.0) * 4.0
	for layer: Array in [[7.0, UiTheme.DEEP], [3.0, UiTheme.AMBER]]:
		for side: float in [-1.0, 1.0]:
			draw_polyline(PackedVector2Array([at + Vector2(side * r * 0.45, -r), at + Vector2(side * r, -r * 0.55), at + Vector2(side * r, r * 0.55), at + Vector2(side * r * 0.45, r)]), layer[1], layer[0], true)
			draw_line(at + Vector2(side * r, 0), at + Vector2(side * (r + 22), 0), layer[1], layer[0], true)
	draw_circle(at, 6.0, UiTheme.DEEP)
	draw_circle(at, 3.6, UiTheme.AMBER)
