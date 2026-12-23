class_name UiNotch
extends StyleBox
## Plate with bevelled corners, as cut from sheet metal. Used by panels, buttons and focus rings.

var fill := Color("fcf9f0")
var line := Color("1f2440")
var width := 2.0
var notch := 8.0 ## size of the corner bevel
var bolts := false ## hex bolts in the corners of large sheets
var drop := Vector2.ZERO
var drop_color := Color(0.12, 0.14, 0.25, 0.24)
var inner := Color.TRANSPARENT ## optional second ruled line
var grow := 0.0


## Any property by name, plus pad: Vector2 for the content margins.
static func make(options: Dictionary) -> UiNotch:
	var style := UiNotch.new()
	for key in options:
		if key == "pad":
			style.content_margin_left = options.pad.x
			style.content_margin_right = options.pad.x
			style.content_margin_top = options.pad.y
			style.content_margin_bottom = options.pad.y
		elif key == "teeth": # former name of bolts, still used by the battle overlay
			style.bolts = options.teeth
		else:
			style.set(key, options[key])
	return style


## The third argument is ignored; the battle overlay still passes it.
static func outline(rect: Rect2, c: float, _large := false) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([Vector2(a.x, a.y + c), Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c),
		Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c)])


func _draw(item: RID, rect: Rect2) -> void:
	rect = rect.grow(grow)
	if rect.size.x < notch * 2.5 or rect.size.y < notch * 2.5:
		return
	var points := outline(rect, notch)
	if drop != Vector2.ZERO:
		RenderingServer.canvas_item_add_polygon(item, outline(Rect2(rect.position + drop, rect.size), notch), PackedColorArray([drop_color]))
	if fill.a > 0.0:
		RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([fill]))
	if inner.a > 0.0:
		_stroke(item, outline(rect.grow(-5.0), notch), inner, 1.0)
	if width > 0.0:
		_stroke(item, points, line, width)
	if bolts and rect.size.y > 90.0:
		var area := rect.grow(-14.0)
		for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var at: Vector2 = area.position + area.size * corner
			_stroke(item, UiIcon.hexagon(at, 5.5, 0.3), Color(line, 0.65), 1.4)
			var slot := Vector2.from_angle(0.3 + corner.x + corner.y * 0.7) * 2.6
			RenderingServer.canvas_item_add_line(item, at - slot, at + slot, Color(line, 0.65), 1.4, true)


func _stroke(item: RID, points: PackedVector2Array, color: Color, thickness: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	RenderingServer.canvas_item_add_polyline(item, closed, PackedColorArray([color]), thickness, true)
