class_name UiMiniMap
extends Control
## Round north-up map of dark glass. World x goes right and z goes down.

const REACH := 62.0 ## metres from the centre to the rim
const COLORS := {"road": Color("4a6379"), "water": Color("1f7f9c"), "building": Color("0f1b28"), "park": Color("2f6d57")}
const MARKS := {"main": ["flag", UiTheme.AMBER], "side": ["flag", UiTheme.CYAN], "bazaar": ["ryo", Color("ffe08a")], "boutique": ["top", Color("ff9ac0")],
	"clinic": ["wrench", UiTheme.GOOD], "workshop": ["gear", Color("9cc4ff")], "duel": ["key", Color("ff8a6b")], "friend": ["kokoro", UiTheme.TEXT],
	"talk": ["talk", UiTheme.TEXT], "goal": ["flag", Color("ff9ac0")], "place": ["kokoro", Color("c9d8e4")], "stop": ["speed", Color("ffb83d")], "find": ["gear", Color("ffe08a")]}

var shapes: Array = []
var markers: Array = []
var overlay: Control
var route := PackedVector2Array() ## way to the destination, in metres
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
	return minf(size.x, size.y) * 0.5 - 9.0


func _draw() -> void:
	var center := size * 0.5
	var radius := _radius()
	draw_circle(center, radius + 8.0, Color(UiTheme.DEEP, 0.55))
	draw_circle(center, radius, Color("213547", 0.92))
	var disc := PackedVector2Array()
	for i in 40:
		disc.append(center + Vector2.from_angle(i * TAU / 40.0) * radius)
	var zoom := radius / REACH
	var view := Rect2(_at - Vector2(REACH, REACH), Vector2(REACH, REACH) * 2.0)
	for kind in ["park", "water", "road", "building"]:
		for shape in shapes:
			if shape.kind != kind or not view.intersects(shape.rect):
				continue
			var box := Rect2(center + (shape.rect.position - _at) * zoom, shape.rect.size * zoom)
			# Clipping is slow, so only the shapes that cross the rim go through it.
			var near := center.clamp(box.position, box.end)
			if near.distance_squared_to(center) >= radius * radius:
				continue
			var far := (box.get_center() - center).abs() + box.size * 0.5
			if far.length_squared() <= radius * radius:
				draw_rect(box, COLORS[kind])
				if kind == "building":
					draw_rect(box, Color(UiTheme.CYAN, 0.28), false, 1.0)
				continue
			var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
			for piece in Geometry2D.intersect_polygons(corners, disc):
				if piece.size() > 2 and _area(piece) > 0.5: # slivers cannot be triangulated
					draw_colored_polygon(piece, COLORS[kind])
	draw_arc(center, radius, 0, TAU, 72, Color(UiTheme.TEXT, 0.9), 2.0, true)
	for i in 4:
		draw_arc(center, radius + 6.0, i * TAU / 4.0 + 0.25, (i + 1) * TAU / 4.0 - 0.25, 18, Color(UiTheme.CYAN, 0.75), 1.5, true)


static func _area(piece: PackedVector2Array) -> float:
	var total := 0.0
	for i in piece.size():
		total += piece[i - 1].cross(piece[i])
	return absf(total) * 0.5


func _draw_overlay() -> void:
	var center := size * 0.5
	var radius := _radius()
	_draw_route(center, radius)
	for marker in markers:
		var place: Vector3 = marker.position
		var offset := (Vector2(place.x, place.z) - _at) * (radius / REACH)
		var look: Array = MARKS.get(marker.kind, ["", UiTheme.SOFT])
		var far := offset.length() > radius - 12.0
		if far and marker.kind not in ["main", "goal"]:
			continue
		var at := center + (offset.normalized() * (radius - 6.0) if far else offset)
		var side := 10.5 if marker.kind in ["main", "goal"] else 8.5
		if far:
			var way := offset.normalized()
			overlay.draw_colored_polygon(PackedVector2Array([at + way * 19, at + way.rotated(1.0) * 12, at + way.rotated(-1.0) * 12]), look[1])
		overlay.draw_circle(at, side + 1.8, UiTheme.DEEP)
		overlay.draw_circle(at, side, look[1])
		if look[0] != "":
			UiIcon.paint(overlay, look[0], Rect2(at - Vector2(side, side) * 0.62, Vector2(side, side) * 1.24), UiTheme.DEEP)
	# Player arrow: forward is -Z.
	var ahead := Vector2(-sin(_yaw), -cos(_yaw))
	var side_way := ahead.orthogonal()
	var arrow := PackedVector2Array([center + ahead * 14, center - ahead * 9 + side_way * 9, center - ahead * 4, center - ahead * 9 - side_way * 9])
	overlay.draw_colored_polygon(arrow, UiTheme.TEXT)
	arrow.append(arrow[0])
	overlay.draw_polyline(arrow, UiTheme.DEEP, 1.5, true)
	var north := center - Vector2(0, radius)
	overlay.draw_circle(north, 9, UiTheme.TEXT)
	overlay.draw_string(UiTheme.heading_font(), north + Vector2(-8, 4.5), "N", HORIZONTAL_ALIGNMENT_CENTER, 16, 13, UiTheme.DEEP)


## The way to go, up to the rim.
func _draw_route(center: Vector2, radius: float) -> void:
	var line := PackedVector2Array()
	for point in route:
		var at := (point - _at) * (radius / REACH)
		if at.length() > radius:
			line.append(center + at.normalized() * radius)
			break
		line.append(center + at)
	if line.size() > 1:
		overlay.draw_polyline(line, Color(UiTheme.AMBER, 0.9), 3.5, true)
