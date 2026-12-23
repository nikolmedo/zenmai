class_name UiCityMap
extends Control
## The whole city from above, north up. Drag to move it, wheel to zoom, click a sign to choose it.

signal picked(key: String)

const NEAR := 4.5 ## closest zoom, as times the one that shows the whole city

var shapes: Array = []
var places: Array = [] ## [{key, name, kind, at: Vector2, title?: bool, shift?: Vector2}] drawn in order, important ones last
var route := PackedVector2Array()
var chosen := "" ## place under the cursor of the list
var goal := "" ## place the player is heading for
var player := Vector2.ZERO
var yaw := 0.0
var _zoom := 0.0 ## 0 until the first layout
var _center := Vector2.ZERO
var _aim := Vector2.ZERO
var _dragged := 0.0


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	resized.connect(func() -> void:
		if _zoom == 0.0 and size.x > 10.0:
			_zoom = _fit() * 1.9
		queue_redraw())


func _fit() -> float:
	var area := _area()
	return minf(size.x / maxf(area.size.x, 1.0), size.y / maxf(area.size.y, 1.0))


func _area() -> Rect2:
	var area := Rect2(player, Vector2.ONE)
	for shape in shapes:
		area = area.merge(shape.rect)
	return area


func focus_on(at: Vector2, at_once := false) -> void:
	_aim = at
	if at_once:
		_center = at
	queue_redraw()


func zoom_by(factor: float) -> void:
	_zoom = clampf(_zoom * factor, _fit(), _fit() * NEAR)
	queue_redraw()


## Between the whole city and a couple of blocks.
func toggle_zoom() -> void:
	_zoom = _fit() if _zoom > _fit() * 1.2 else _fit() * 2.4
	queue_redraw()


func to_screen(at: Vector2) -> Vector2:
	return size * 0.5 + (at - _middle()) * _zoom


## Signs that share a place stand side by side.
func _spot(place: Dictionary) -> Vector2:
	return to_screen(place.at) + place.get("shift", Vector2.ZERO)


## The view never leaves the city.
func _middle() -> Vector2:
	var area := _area()
	var half := size * 0.5 / maxf(_zoom, 0.01)
	var result := _center
	for axis in 2:
		if area.size[axis] <= half[axis] * 2.0:
			result[axis] = area.get_center()[axis]
		else:
			result[axis] = clampf(result[axis], area.position[axis] + half[axis], area.end[axis] - half[axis])
	return result


func _process(delta: float) -> void:
	if _center.distance_to(_aim) > 0.05:
		_center = _center.lerp(_aim, 1.0 - exp(-delta * 9.0))
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_dragged += event.relative.length()
		_center = _middle() - event.relative / _zoom
		_aim = _center
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(1.15)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.0 / 1.15)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragged = 0.0
			elif _dragged < 6.0:
				var key := at_screen(event.position)
				if key != "":
					picked.emit(key)
		else:
			return
	else:
		return
	accept_event()


func at_screen(point: Vector2) -> String:
	var best := ""
	var distance := 26.0
	for place in places:
		var away := _spot(place).distance_to(point)
		if away <= distance:
			distance = away
			best = place.key
	return best


func _draw() -> void:
	if _zoom == 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("213547"))
	for kind in ["park", "water", "road", "building"]:
		for shape in shapes:
			if shape.kind != kind:
				continue
			var box := Rect2(to_screen(shape.rect.position), shape.rect.size * _zoom)
			draw_rect(box, UiMiniMap.COLORS[kind])
			if kind == "building":
				draw_rect(box, Color(UiTheme.CYAN, 0.28), false, 1.0)
	if route.size() > 1:
		var line := PackedVector2Array()
		for point in route:
			line.append(to_screen(point))
		draw_polyline(line, UiTheme.DEEP, 9.0, true)
		draw_polyline(line, UiTheme.AMBER, 4.5, true)
	for place in places:
		_draw_place(place)
	_draw_names()
	var here := to_screen(player)
	var ahead := Vector2(-sin(yaw), -cos(yaw)) * 1.35
	var side := ahead.orthogonal()
	draw_circle(here, 25.0, Color(UiTheme.TEXT, 0.12 + 0.08 * sin(Time.get_ticks_msec() * 0.005)))
	var arrow := PackedVector2Array([here + ahead * 14, here - ahead * 9 + side * 9, here - ahead * 4, here - ahead * 9 - side * 9])
	draw_colored_polygon(arrow, UiTheme.TEXT)
	arrow.append(arrow[0])
	draw_polyline(arrow, UiTheme.DEEP, 2.0, true)
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.LINE, false, 2.0)


func _draw_place(place: Dictionary) -> void:
	var at := _spot(place)
	var look: Array = UiMiniMap.MARKS.get(place.kind, ["flag", UiTheme.SOFT])
	var story: bool = place.kind in ["main", "side"]
	var side := 17.0 if story else 13.0
	if place.key == goal:
		var beat := fmod(Time.get_ticks_msec() * 0.0009, 1.0)
		draw_arc(at, side + 6.0 + beat * 16.0, 0, TAU, 40, Color(UiTheme.AMBER, 1.0 - beat), 3.0, true)
	if place.key == chosen:
		side += 3.0
		draw_arc(at, side + 6.0, 0, TAU, 40, UiTheme.TEXT, 2.5, true)
	draw_circle(at, side + 2.5, UiTheme.DEEP)
	draw_circle(at, side, look[1])
	UiIcon.paint(self, look[0], Rect2(at - Vector2(side, side) * 0.62, Vector2(side, side) * 1.24), UiTheme.DEEP)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## The chosen name first; the others only where they cover neither a name nor a sign.
func _draw_names() -> void:
	var font := UiTheme.bold_font()
	var order := places.filter(func(place: Dictionary) -> bool: return place.get("title", true))
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.key == chosen) * 2 + int(a.key == goal) > int(b.key == chosen) * 2 + int(b.key == goal))
	var used: Array[Rect2] = []
	for place in places:
		used.append(Rect2(_spot(place) - Vector2(13, 13), Vector2(26, 26)))
	for place in order:
		var at := _spot(place)
		var wide := font.get_string_size(place.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		for start: Vector2 in [Vector2(-wide * 0.5, 36), Vector2(22, 6), Vector2(-wide - 22, 6), Vector2(-wide * 0.5, -24)]:
			var room := Rect2(at + start - Vector2(2, 14), Vector2(wide + 4, 18))
			if used.any(func(other: Rect2) -> bool: return other.intersects(room)) or not Rect2(Vector2.ZERO, size).encloses(room):
				continue
			used.append(room)
			draw_string_outline(font, at + start, place.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 7, UiTheme.DEEP)
			draw_string(font, at + start, place.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiTheme.TEXT)
			break
