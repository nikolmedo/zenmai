class_name UiMiniMap
extends Control
## Round north-up map with a graduated bezel. World x goes right and z goes down.

const REACH := 62.0 ## metres from the centre to the rim
const COLORS := {"road": Color("fff6e2"), "water": Color("8ccbd0"), "building": Color("c9ab82"), "park": Color("a9cf95")}
const MARKS := {"main": ["flag", Color("c6402a")], "side": ["flag", Color("1f7f8a")], "bazar": ["ryo", Color("b07a22")], "boutique": ["top", Color("b0527a")],
	"clinica": ["wrench", Color("3d7a35")], "taller": ["gear", Color("34508c")], "duel": ["key", Color("76559f")], "friend": ["kokoro", Color("1f7f8a")]}

var shapes: Array = []
var markers: Array = []
var overlay: Control
var _at := Vector2.ZERO
var _yaw := 0.0


func _init() -> void:
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)


func move(at: Vector2, yaw: float) -> void:
	if at.distance_to(_at) > 0.15:
		_at = at
		queue_redraw()
		overlay.queue_redraw()
	if absf(angle_difference(yaw, _yaw)) > 0.02:
		_yaw = yaw
		overlay.queue_redraw()


func _radius() -> float:
	return minf(size.x, size.y) * 0.5 - 14.0


func _draw() -> void:
	var center := size * 0.5
	var radius := _radius()
	draw_circle(center + Vector2(3, 4), radius + 13.0, Color(UiTheme.INK, 0.28))
	draw_circle(center, radius + 13.0, UiTheme.INK)
	draw_circle(center, radius + 11.2, UiTheme.SHEET)
	for i in 36:
		var way := Vector2.from_angle(i * TAU / 36.0)
		draw_line(center + way * (radius + (3.0 if i % 9 == 0 else 6.0)), center + way * (radius + 11.0), UiTheme.INK, 2.4 if i % 9 == 0 else 1.2, true)
	draw_circle(center, radius, UiTheme.AGED)
	var disc := PackedVector2Array()
	for i in 40:
		disc.append(center + Vector2.from_angle(i * TAU / 40.0) * radius)
	var zoom := radius / REACH
	var view := Rect2(_at - Vector2(REACH, REACH), Vector2(REACH, REACH) * 2.0)
	for kind in ["park", "water", "road", "building"]:
		for shape in shapes:
			if shape.kind != kind or not view.intersects(shape.rect):
				continue
			var from: Vector2 = center + (shape.rect.position - _at) * zoom
			var to: Vector2 = center + (shape.rect.end - _at) * zoom
			var box := PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])
			for piece in Geometry2D.intersect_polygons(box, disc):
				if piece.size() > 2 and _area(piece) > 0.5: # slivers cannot be triangulated
					draw_colored_polygon(piece, COLORS[kind])
					if kind == "building":
						piece.append(piece[0])
						draw_polyline(piece, Color(UiTheme.INK, 0.55), 1.0, true)
	draw_arc(center, radius, 0, TAU, 72, UiTheme.INK, 2.4, true)


static func _area(piece: PackedVector2Array) -> float:
	var total := 0.0
	for i in piece.size():
		total += piece[i - 1].cross(piece[i])
	return absf(total) * 0.5


func _draw_overlay() -> void:
	var center := size * 0.5
	var radius := _radius()
	for marker in markers:
		var place: Vector3 = marker.position
		var offset := (Vector2(place.x, place.z) - _at) * (radius / REACH)
		var look: Array = MARKS.get(marker.kind, ["", UiTheme.SOFT])
		var far := offset.length() > radius - 12.0
		if far and marker.kind != "main":
			continue
		var at := center + (offset.normalized() * (radius - 6.0) if far else offset)
		var side := 13.0 if marker.kind == "main" else 10.5
		if far:
			var way := offset.normalized()
			overlay.draw_colored_polygon(PackedVector2Array([at + way * 25, at + way.rotated(1.0) * 15, at + way.rotated(-1.0) * 15]), look[1])
		overlay.draw_circle(at, side + 1.8, UiTheme.INK)
		overlay.draw_circle(at, side, look[1])
		if look[0] != "":
			UiIcon.paint(overlay, look[0], Rect2(at - Vector2(side, side) * 0.62, Vector2(side, side) * 1.24), UiTheme.SHEET)
	# Player arrow: forward is -Z.
	var ahead := Vector2(-sin(_yaw), -cos(_yaw))
	var side_way := ahead.orthogonal()
	var arrow := PackedVector2Array([center + ahead * 14, center - ahead * 9 + side_way * 9, center - ahead * 4, center - ahead * 9 - side_way * 9])
	overlay.draw_colored_polygon(arrow, UiTheme.SEAL)
	arrow.append(arrow[0])
	overlay.draw_polyline(arrow, UiTheme.INK, 2.0, true)
	var north := center - Vector2(0, radius + 4)
	overlay.draw_circle(north, 12, UiTheme.INK)
	overlay.draw_circle(north, 10.2, UiTheme.SHEET)
	overlay.draw_string(UiTheme.heading_font(), north + Vector2(-8, 5.5), "N", HORIZONTAL_ALIGNMENT_CENTER, 16, 15, UiTheme.SEAL_TEXT)
