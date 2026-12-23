class_name UiNotch
extends StyleBox
## Glass plate cut at two opposite corners, with a thin line. Used by panels, buttons and focus rings.

var fill := UiTheme.GLASS
var line := UiTheme.LINE
var width := 1.5
var notch := 10.0 ## size of the two cut corners
var sheen := 0.05 ## how much lighter the top edge is
var brackets := false ## bright strokes on the square corners of large panels
var accent := Color.TRANSPARENT ## bar along the left edge
var glow := 0.0 ## soft halo outside the line, in pixels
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
		else:
			style.set(key, options[key])
	return style


static func outline(rect: Rect2, c: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([a, Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), b, Vector2(a.x + c, b.y), Vector2(a.x, b.y - c)])


func _draw(item: RID, rect: Rect2) -> void:
	rect = rect.grow(grow)
	if rect.size.x < notch * 2.2 or rect.size.y < notch * 1.5:
		return
	var points := outline(rect, notch)
	if glow > 0.0:
		for i in 3:
			_stroke(item, outline(rect.grow(glow * (i + 1) / 4.0), notch), Color(line, line.a * (0.3 - i * 0.09)), glow * 0.42)
	if fill.a > 0.0:
		var top := fill.lightened(sheen)
		RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([top, top, top, fill, fill, fill]))
	if accent.a > 0.0:
		RenderingServer.canvas_item_add_rect(item, Rect2(rect.position, Vector2(4, rect.size.y - notch)), accent)
	if width > 0.0:
		_stroke(item, points, line, width)
	if brackets:
		var far := 22.0
		for corner: Array in [[rect.position, 1.0], [rect.end, -1.0]]:
			var at: Vector2 = corner[0]
			RenderingServer.canvas_item_add_polyline(item, PackedVector2Array([at + Vector2(0, far * corner[1]), at, at + Vector2(far * corner[1], 0)]),
				PackedColorArray([UiTheme.CYAN]), 3.0, true)


func _stroke(item: RID, points: PackedVector2Array, color: Color, thickness: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	RenderingServer.canvas_item_add_polyline(item, closed, PackedColorArray([color]), thickness, true)
