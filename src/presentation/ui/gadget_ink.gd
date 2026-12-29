class_name GadgetInk
## Line drawings of the gadgets, in the unit square and with the pen of UiIcon.


static func paint(ci: CanvasItem, id: String, c: Color, w: float) -> void:
	match id:
		"fine_oil":
			# Oil can: round belly, long spout and one drop.
			UiIcon._loop(ci, UiIcon._pts([0.1, 0.9, 0.2, 0.52, 0.52, 0.52, 0.62, 0.9]), c, w)
			ci.draw_polyline(UiIcon._pts([0.36, 0.52, 0.36, 0.38, 0.8, 0.14]), c, w, true)
			_drop(ci, Vector2(0.84, 0.42), 0.09, c)
		"riveted_plates":
			for y: float in [0.1, 0.54]:
				ci.draw_rect(Rect2(0.12, y, 0.76, 0.36), c, false, w)
				for x: float in [0.25, 0.75]:
					ci.draw_circle(Vector2(x, y + 0.18), 0.055, c)
		"ground_lens":
			ci.draw_arc(Vector2(0.44, 0.42), 0.32, 0, TAU, 28, c, w * 1.2, true)
			ci.draw_line(Vector2(0.67, 0.66), Vector2(0.92, 0.92), c, w * 2.0, true)
			ci.draw_arc(Vector2(0.44, 0.42), 0.18, PI, PI * 1.5, 10, c, w * 0.8, true)
		"spare_spring":
			_coil(ci, 0.5, 0.3, c, w)
		"double_mainspring":
			_coil(ci, 0.27, 0.19, c, w)
			_coil(ci, 0.73, 0.19, c, w)
		"ballast":
			UiIcon._loop(ci, UiIcon._pts([0.28, 0.36, 0.72, 0.36, 0.92, 0.9, 0.08, 0.9]), c, w * 1.2)
			ci.draw_arc(Vector2(0.5, 0.24), 0.14, 0, TAU, 18, c, w, true)
			ci.draw_line(Vector2(0.36, 0.64), Vector2(0.64, 0.64), c, w)
		"paper_charm":
			UiIcon._loop(ci, UiIcon._pts([0.26, 0.24, 0.5, 0.12, 0.74, 0.24, 0.74, 0.94, 0.26, 0.94]), c, w)
			ci.draw_line(Vector2(0.5, 0.12), Vector2(0.5, 0.0), c, w)
			ci.draw_line(Vector2(0.5, 0.36), Vector2(0.5, 0.82), c, w)
			ci.draw_line(Vector2(0.38, 0.5), Vector2(0.62, 0.5), c, w)
		"tempered_shell":
			for ring: float in [0.42, 0.28, 0.14]:
				ci.draw_arc(Vector2(0.5, 0.72), ring, PI, TAU, 22, c, w * 1.2, true)
			ci.draw_line(Vector2(0.06, 0.74), Vector2(0.94, 0.74), c, w * 1.2)
		"cats_bell":
			ci.draw_arc(Vector2(0.5, 0.54), 0.36, 0, TAU, 28, c, w * 1.1, true)
			ci.draw_line(Vector2(0.16, 0.48), Vector2(0.84, 0.48), c, w)
			ci.draw_circle(Vector2(0.5, 0.66), 0.07, c)
			ci.draw_line(Vector2(0.5, 0.7), Vector2(0.5, 0.88), c, w)
			ci.draw_arc(Vector2(0.5, 0.1), 0.08, 0, TAU, 12, c, w, true)
		"annotated_page":
			UiIcon._loop(ci, UiIcon._pts([0.16, 0.08, 0.64, 0.08, 0.84, 0.28, 0.84, 0.92, 0.16, 0.92]), c, w)
			for y: float in [0.34, 0.5]:
				ci.draw_line(Vector2(0.3, y), Vector2(0.62, y), c, w * 0.8)
			ci.draw_polyline(UiIcon._pts([0.3, 0.72, 0.42, 0.82, 0.68, 0.62]), c, w * 1.2, true)
		"shrine_whetstone":
			UiIcon._loop(ci, UiIcon._pts([0.06, 0.62, 0.3, 0.44, 0.94, 0.44, 0.94, 0.7, 0.7, 0.9, 0.06, 0.9]), c, w)
			ci.draw_line(Vector2(0.2, 0.3), Vector2(0.82, 0.1), c, w * 1.8, true)
		"fathers_screw":
			UiIcon._loop(ci, UiIcon._pts([0.26, 0.08, 0.74, 0.08, 0.74, 0.28, 0.26, 0.28]), c, w)
			UiIcon._loop(ci, UiIcon._pts([0.38, 0.28, 0.62, 0.28, 0.62, 0.8, 0.5, 0.96, 0.38, 0.8]), c, w)
			for y: float in [0.44, 0.58, 0.72]:
				ci.draw_line(Vector2(0.32, y + 0.05), Vector2(0.68, y - 0.05), c, w)
		"twelfth_key":
			for i in 3:
				ci.draw_arc(Vector2(0.5, 0.26) + Vector2.from_angle(PI / 2 + PI * 0.5 * (i + 1)) * 0.15, 0.12, 0, TAU, 16, c, w, true)
			ci.draw_line(Vector2(0.5, 0.36), Vector2(0.5, 0.95), c, w * 1.6)
			for y: float in [0.74, 0.88]:
				ci.draw_line(Vector2(0.5, y), Vector2(0.72, y), c, w * 1.4)
		"crescent_key": # a thin moon for a bow, and the shaft of a key under it
			var moon := PackedVector2Array()
			for i in 15:
				moon.append(Vector2(0.44, 0.33) + Vector2.from_angle(lerpf(0.95, TAU - 0.95, i / 14.0)) * 0.27)
			for i in range(1, 14):
				moon.append(Vector2(0.545, 0.33) + Vector2.from_angle(lerpf(TAU - 1.25, 1.25, i / 14.0)) * 0.232)
			UiIcon._loop(ci, moon, c, w)
			ci.draw_line(Vector2(0.4, 0.6), Vector2(0.4, 0.96), c, w * 1.6)
			for y: float in [0.78, 0.92]:
				ci.draw_line(Vector2(0.4, y), Vector2(0.62, y), c, w * 1.4)
		"sea_glass_eye":
			ci.draw_polyline(UiIcon._curve([Vector2(0.06, 0.5), Vector2(0.5, 0.2), Vector2(0.94, 0.5), Vector2(0.5, 0.8)]) + PackedVector2Array([Vector2(0.06, 0.5)]), c, w * 1.2, true)
			ci.draw_arc(Vector2(0.5, 0.5), 0.17, 0, TAU, 20, c, w * 1.2, true)
			ci.draw_circle(Vector2(0.5, 0.5), 0.07, c)
		"barnacle_plate":
			ci.draw_rect(Rect2(0.1, 0.16, 0.8, 0.68), c, false, w * 1.2)
			for at: Vector2 in [Vector2(0.32, 0.4), Vector2(0.62, 0.34), Vector2(0.5, 0.64), Vector2(0.74, 0.62)]:
				ci.draw_arc(at, 0.09, 0, TAU, 12, c, w, true)
				ci.draw_circle(at, 0.03, c)
		"eel_skin_grip":
			ci.draw_line(Vector2(0.24, 0.9), Vector2(0.76, 0.1), c, w * 4.2, true)
			for i in 4:
				var at := Vector2(0.3, 0.8).lerp(Vector2(0.7, 0.2), i / 3.0)
				ci.draw_line(at + Vector2(-0.13, -0.04), at + Vector2(0.13, 0.04), UiTheme.DEEP, w * 1.1, true)
		"pinhole_shutter":
			ci.draw_arc(Vector2(0.5, 0.5), 0.4, 0, TAU, 28, c, w * 1.2, true)
			for i in 6:
				var a := TAU * i / 6
				ci.draw_line(Vector2(0.5, 0.5) + Vector2.from_angle(a) * 0.4, Vector2(0.5, 0.5) + Vector2.from_angle(a + 1.9) * 0.13, c, w, true)
			ci.draw_circle(Vector2(0.5, 0.5), 0.05, c)
		"buried_ratchet":
			ci.draw_colored_polygon(UiIcon.gear_points(Vector2(0.42, 0.46), 0.34, 0.25, 8, 0.2), c)
			ci.draw_circle(Vector2(0.42, 0.46), 0.1, UiTheme.DEEP)
			ci.draw_line(Vector2(0.94, 0.9), Vector2(0.68, 0.6), c, w * 2.2, true)
		"tide_bell":
			ci.draw_colored_polygon(UiIcon._curve([Vector2(0.5, 0.12), Vector2(0.78, 0.38), Vector2(0.88, 0.74), Vector2(0.12, 0.74), Vector2(0.22, 0.38)]), c)
			ci.draw_circle(Vector2(0.5, 0.84), 0.08, c)
			ci.draw_arc(Vector2(0.5, 0.8), 0.46, 0.25, 0.9, 8, c, w, true)
			ci.draw_arc(Vector2(0.5, 0.8), 0.46, PI - 0.9, PI - 0.25, 8, c, w, true)
		"no_gadget":
			ci.draw_arc(Vector2(0.5, 0.5), 0.36, 0, TAU, 28, Color(c, c.a * 0.6), w, true)
			ci.draw_line(Vector2(0.25, 0.75), Vector2(0.75, 0.25), Color(c, c.a * 0.6), w)
		"gadget":
			# A hook with a charm hanging: anything that can be carried.
			ci.draw_arc(Vector2(0.5, 0.18), 0.12, 0, TAU, 16, c, w, true)
			UiIcon._loop(ci, UiIcon.hexagon(Vector2(0.5, 0.63), 0.32, PI / 6.0), c, w * 1.2)
			ci.draw_circle(Vector2(0.5, 0.63), 0.1, c)


static func _drop(ci: CanvasItem, at: Vector2, side: float, c: Color) -> void:
	ci.draw_circle(at + Vector2(0, side), side, c)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -side), at + Vector2(side * 0.9, side * 0.8), at + Vector2(-side * 0.9, side * 0.8)]), c)


## A spring seen from the side, standing.
static func _coil(ci: CanvasItem, x: float, half: float, c: Color, w: float) -> void:
	var line := PackedVector2Array([Vector2(x - half, 0.08), Vector2(x + half, 0.08)])
	for i in 5:
		line.append(Vector2(x + half * (-1.0 if i % 2 == 0 else 1.0), 0.22 + i * 0.14))
	line.append(Vector2(x + half, 0.92))
	line.append(Vector2(x - half, 0.92))
	ci.draw_polyline(line, c, w * 1.2, true)
