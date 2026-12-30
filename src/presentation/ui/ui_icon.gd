class_name UiIcon
extends Control
## Vector icons, drawn on a unit square. paint() lets other controls reuse them.

var id := ""
var color := UiTheme.TEXT


static func make(icon_id: String, side := 28.0, tint := UiTheme.TEXT) -> UiIcon:
	var node := UiIcon.new()
	node.id = icon_id
	node.color = tint
	node.custom_minimum_size = Vector2(side, side)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _draw() -> void:
	var side := minf(size.x, size.y)
	paint(self, id, Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)), color)


static func paint(ci: CanvasItem, icon: String, rect: Rect2, c: Color) -> void:
	ci.draw_set_transform(rect.position, 0.0, rect.size)
	var w := 0.075
	match icon:
		"head":
			# Helmet: angled crown, visor slit, jaw plates and antenna.
			_loop(ci, _pts([0.24, 0.22, 0.62, 0.14, 0.86, 0.36, 0.86, 0.6, 0.7, 0.9, 0.3, 0.9, 0.14, 0.6, 0.14, 0.4]), c, w)
			ci.draw_colored_polygon(_pts([0.22, 0.44, 0.78, 0.44, 0.7, 0.6, 0.3, 0.6]), c)
			ci.draw_line(Vector2(0.72, 0.2), Vector2(0.84, 0.03), c, w)
			ci.draw_line(Vector2(0.4, 0.74), Vector2(0.6, 0.74), c, w * 0.8)
		"torso":
			_loop(ci, _pts([0.06, 0.18, 0.3, 0.1, 0.7, 0.1, 0.94, 0.18, 0.84, 0.54, 0.68, 0.66, 0.64, 0.92, 0.36, 0.92, 0.32, 0.66, 0.16, 0.54]), c, w)
			ci.draw_colored_polygon(hexagon(Vector2(0.5, 0.4), 0.16), c)
			ci.draw_line(Vector2(0.4, 0.78), Vector2(0.6, 0.78), c, w * 0.8)
		"arm_r", "arm_l":
			var flip := icon == "arm_l"
			var m := func(flat: Array) -> PackedVector2Array:
				var points := _pts(flat)
				for i in points.size():
					points[i].x = 1.0 - points[i].x if flip else points[i].x
				return points
			_loop(ci, m.call([0.56, 0.06, 0.84, 0.06, 0.94, 0.22, 0.82, 0.38, 0.56, 0.38, 0.46, 0.22]), c, w)
			ci.draw_polyline(m.call([0.56, 0.36, 0.42, 0.5]), c, w * 1.6, true)
			ci.draw_colored_polygon(m.call([0.3, 0.46, 0.54, 0.54, 0.46, 0.8, 0.16, 0.7]), c)
			ci.draw_polyline(m.call([0.18, 0.74, 0.1, 0.86, 0.2, 0.96]), c, w * 1.2, true)
			ci.draw_polyline(m.call([0.4, 0.8, 0.42, 0.9, 0.32, 0.97]), c, w * 1.2, true)
		"legs":
			ci.draw_colored_polygon(_pts([0.26, 0.06, 0.74, 0.06, 0.66, 0.2, 0.34, 0.2]), c)
			for side in [0.0, 1.0]:
				var points := _pts([0.36, 0.24, 0.2, 0.48, 0.28, 0.76, 0.08, 0.92, 0.42, 0.92, 0.44, 0.5])
				for i in points.size():
					points[i].x = absf(side - points[i].x)
				_loop(ci, points, c, w)
		"kokoro":
			# Lens core inside a hex housing.
			_loop(ci, hexagon(Vector2(0.5, 0.5), 0.46), c, w)
			ci.draw_arc(Vector2(0.5, 0.5), 0.27, 0, TAU, 24, c, w * 0.9, true)
			ci.draw_circle(Vector2(0.5, 0.5), 0.13, c)
		"strike":
			ci.draw_set_transform(rect.position + rect.size * 0.5, -0.7, rect.size)
			ci.draw_rect(Rect2(-0.32, -0.42, 0.64, 0.32), c)
			ci.draw_rect(Rect2(-0.07, -0.1, 0.14, 0.56), c)
		"slash":
			var blade := PackedVector2Array()
			for i in 13:
				blade.append(Vector2(0.36, 0.5) + Vector2.from_angle(lerpf(-PI, PI, i / 12.0) * 0.5) * 0.45)
			for i in range(1, 12):
				blade.append(Vector2(0.36, 0.5) + Vector2.from_angle(lerpf(PI, -PI, i / 12.0) * 0.5) * Vector2(0.2, 0.45))
			ci.draw_colored_polygon(blade, c)
		"shot":
			ci.draw_circle(Vector2(0.5, 0.5), 0.15, c)
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8.0)
				ci.draw_line(Vector2(0.5, 0.5) + d * 0.25, Vector2(0.5, 0.5) + d * (0.46 if i % 2 == 0 else 0.38), c, w * 1.2, true)
		"spark":
			ci.draw_colored_polygon(_pts([0.6, 0.04, 0.2, 0.56, 0.46, 0.56, 0.36, 0.96, 0.8, 0.4, 0.53, 0.4]), c)
		"ryo":
			ci.draw_arc(Vector2(0.5, 0.5), 0.41, 0, TAU, 32, c, w * 1.2, true)
			ci.draw_rect(Rect2(0.36, 0.36, 0.28, 0.28), c, false, w)
		"key":
			# Wide swept butterfly-wing clockwork key with collar bar and notched drive foot.
			for s: float in [-1.0, 1.0]:
				_loop(ci, _pts([0.5, 0.34, 0.5 + s * 0.24, 0.16, 0.5 + s * 0.44, 0.18, 0.5 + s * 0.42, 0.40, 0.5 + s * 0.22, 0.44, 0.5, 0.36]), c, w * 1.15)
			ci.draw_line(Vector2(0.32, 0.52), Vector2(0.68, 0.52), c, w * 1.5)
			ci.draw_line(Vector2(0.5, 0.26), Vector2(0.5, 0.92), c, w * 1.6)
			ci.draw_line(Vector2(0.34, 0.88), Vector2(0.66, 0.88), c, w * 1.5)
			ci.draw_line(Vector2(0.5, 0.72), Vector2(0.68, 0.72), c, w * 1.2)
		"gear":
			_loop(ci, gear_points(Vector2(0.5, 0.5), 0.45, 0.34, 8), c, w)
			ci.draw_arc(Vector2(0.5, 0.5), 0.14, 0, TAU, 16, c, w, true)
		"wrench":
			ci.draw_line(Vector2(0.2, 0.82), Vector2(0.6, 0.42), c, w * 2.2, true)
			ci.draw_arc(Vector2(0.68, 0.32), 0.2, -0.2, 4.9, 18, c, w * 1.7, true)
		"book":
			_loop(ci, _pts([0.14, 0.12, 0.86, 0.12, 0.86, 0.88, 0.14, 0.88]), c, w)
			ci.draw_line(Vector2(0.3, 0.12), Vector2(0.3, 0.88), c, w)
			ci.draw_line(Vector2(0.44, 0.36), Vector2(0.72, 0.36), c, w * 0.8)
			ci.draw_line(Vector2(0.44, 0.54), Vector2(0.72, 0.54), c, w * 0.8)
		"lock":
			ci.draw_rect(Rect2(0.2, 0.44, 0.6, 0.46), c)
			ci.draw_arc(Vector2(0.5, 0.44), 0.2, PI, TAU, 14, c, w * 1.4, true)
		"check":
			ci.draw_polyline(_pts([0.14, 0.52, 0.4, 0.78, 0.88, 0.22]), c, w * 1.9, true)
		"cross":
			ci.draw_line(Vector2(0.2, 0.2), Vector2(0.8, 0.8), c, w * 1.9, true)
			ci.draw_line(Vector2(0.8, 0.2), Vector2(0.2, 0.8), c, w * 1.9, true)
		"top":
			_loop(ci, _pts([0.34, 0.12, 0.66, 0.12, 0.94, 0.34, 0.8, 0.52, 0.72, 0.46, 0.72, 0.9, 0.28, 0.9, 0.28, 0.46, 0.2, 0.52, 0.06, 0.34]), c, w)
			ci.draw_line(Vector2(0.5, 0.14), Vector2(0.5, 0.88), c, w * 0.8)
		"hat":
			ci.draw_line(Vector2(0.06, 0.7), Vector2(0.94, 0.7), c, w * 1.7)
			_loop(ci, _curve([Vector2(0.24, 0.68), Vector2(0.3, 0.3), Vector2(0.5, 0.2), Vector2(0.7, 0.3), Vector2(0.76, 0.68)]), c, w)
		"accessory":
			ci.draw_arc(Vector2(0.27, 0.52), 0.18, 0, TAU, 20, c, w, true)
			ci.draw_arc(Vector2(0.73, 0.52), 0.18, 0, TAU, 20, c, w, true)
			ci.draw_line(Vector2(0.44, 0.48), Vector2(0.56, 0.48), c, w)
		"top_color":
			var drop := _curve([Vector2(0.5, 0.06), Vector2(0.78, 0.58), Vector2(0.5, 0.92), Vector2(0.22, 0.58)])
			ci.draw_colored_polygon(drop, c)
		"left":
			ci.draw_colored_polygon(_pts([0.72, 0.14, 0.72, 0.86, 0.22, 0.5]), c)
		"right":
			ci.draw_colored_polygon(_pts([0.28, 0.14, 0.28, 0.86, 0.78, 0.5]), c)
		"bang":
			ci.draw_colored_polygon(_pts([0.36, 0.06, 0.64, 0.06, 0.58, 0.64, 0.42, 0.64]), c)
			ci.draw_circle(Vector2(0.5, 0.84), 0.11, c)
		"talk":
			ci.draw_colored_polygon(_pts([0.06, 0.14, 0.94, 0.14, 0.94, 0.7, 0.46, 0.7, 0.24, 0.94, 0.26, 0.7, 0.06, 0.7]), c)
		"pin":
			ci.draw_colored_polygon(_curve([Vector2(0.5, 0.96), Vector2(0.08, 0.32), Vector2(0.5, -0.1), Vector2(0.92, 0.32)]), c)
			ci.draw_circle(Vector2(0.5, 0.34), 0.13, UiTheme.DEEP)
		"wave":
			for y: float in [0.3, 0.56, 0.82]:
				var roll := PackedVector2Array()
				for i in 13:
					roll.append(Vector2(0.06 + 0.88 * i / 12.0, y - sin(TAU * i / 12.0) * 0.09))
				ci.draw_polyline(roll, c, w * 1.2, true)
		"fish":
			ci.draw_colored_polygon(_curve([Vector2(0.08, 0.5), Vector2(0.38, 0.26), Vector2(0.7, 0.5), Vector2(0.38, 0.74)]), c)
			ci.draw_colored_polygon(_pts([0.64, 0.5, 0.94, 0.24, 0.94, 0.76]), c)
			ci.draw_circle(Vector2(0.26, 0.46), 0.045, UiTheme.DEEP)
		"camera":
			ci.draw_rect(Rect2(0.08, 0.3, 0.84, 0.56), c, false, w * 1.2)
			ci.draw_rect(Rect2(0.3, 0.16, 0.3, 0.14), c)
			ci.draw_arc(Vector2(0.5, 0.58), 0.17, 0, TAU, 20, c, w * 1.2, true)
		"bottle":
			_loop(ci, _pts([0.42, 0.06, 0.58, 0.06, 0.58, 0.3, 0.74, 0.46, 0.74, 0.94, 0.26, 0.94, 0.26, 0.46, 0.42, 0.3]), c, w)
			ci.draw_rect(Rect2(0.36, 0.56, 0.28, 0.2), c)
		"bell":
			ci.draw_colored_polygon(_curve([Vector2(0.5, 0.1), Vector2(0.8, 0.36), Vector2(0.9, 0.78), Vector2(0.1, 0.78), Vector2(0.2, 0.36)]), c)
			ci.draw_circle(Vector2(0.5, 0.88), 0.09, c)
		"flag":
			ci.draw_line(Vector2(0.24, 0.06), Vector2(0.24, 0.96), c, w * 1.4)
			ci.draw_colored_polygon(_pts([0.24, 0.1, 0.86, 0.14, 0.68, 0.34, 0.86, 0.56, 0.24, 0.56]), c)
		"shield":
			_loop(ci, _pts([0.5, 0.06, 0.88, 0.2, 0.84, 0.6, 0.5, 0.94, 0.16, 0.6, 0.12, 0.2]), c, w * 1.4)
			ci.draw_colored_polygon(_pts([0.5, 0.22, 0.5, 0.76, 0.3, 0.55, 0.28, 0.3]), c)
		"speed":
			for x: float in [0.0, 0.36]:
				ci.draw_polyline(_pts([x + 0.14, 0.16, x + 0.48, 0.5, x + 0.14, 0.84]), c, w * 1.9, true)
		"level":
			ci.draw_polyline(_pts([0.14, 0.56, 0.5, 0.2, 0.86, 0.56]), c, w * 1.7, true)
			ci.draw_polyline(_pts([0.14, 0.84, 0.5, 0.48, 0.86, 0.84]), c, w * 1.7, true)
		"bottom_color":
			_loop(ci, _pts([0.24, 0.08, 0.76, 0.08, 0.86, 0.94, 0.6, 0.94, 0.5, 0.42, 0.4, 0.94, 0.14, 0.94]), c, w)
			ci.draw_line(Vector2(0.24, 0.24), Vector2(0.76, 0.24), c, w * 0.8)
		"shoes_color":
			_loop(ci, _pts([0.1, 0.22, 0.42, 0.22, 0.52, 0.46, 0.88, 0.58, 0.94, 0.78, 0.1, 0.78]), c, w)
			ci.draw_line(Vector2(0.08, 0.86), Vector2(0.95, 0.86), c, w * 1.4)
			for x: float in [0.0, 0.13]:
				ci.draw_line(Vector2(0.48 + x, 0.36 + x * 0.6), Vector2(0.38 + x, 0.48 + x * 0.6), c, w * 0.8)
		_:
			GadgetInk.paint(ci, icon, c, w)
	ci.draw_set_transform(Vector2.ZERO)


static func hexagon(center: Vector2, radius: float, turn := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		points.append(center + Vector2.from_angle(turn + i * TAU / 6.0) * radius)
	return points


static func gear_points(center: Vector2, outer: float, inner: float, count: int, turn := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var step := TAU / count
	for i in count:
		for pair in [[-0.30, inner], [-0.2, outer], [0.2, outer], [0.30, inner]]:
			points.append(center + Vector2.from_angle(turn + (i + pair[0]) * step) * pair[1])
	return points


static func _pts(flat: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		points.append(Vector2(flat[i], flat[i + 1]))
	return points


static func _loop(ci: CanvasItem, points: PackedVector2Array, c: Color, w: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	closed.append(points[1])
	ci.draw_polyline(closed, c, w, true)


## Closed smooth curve through the points (Catmull-Rom).
static func _curve(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for i in n:
		for s in 6:
			var t := s / 6.0
			out.append((points[i] as Vector2).cubic_interpolate(points[(i + 1) % n], points[posmod(i - 1, n)], points[(i + 2) % n], t))
	return out
