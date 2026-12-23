class_name UiPointers
extends Control
## Signs that float over people and places of the street: who moves a story on, who fights, who sells.

const STORY := {"main": UiTheme.AMBER, "side": UiTheme.CYAN, "locked": UiTheme.SOFT, "goal": Color("ff9ac0")}
const EDGE := 74.0

## [{position: Vector3 over the head, kind, tracked?, chosen?}]
var pointers: Array = []
var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return
	for pointer in pointers:
		var story: bool = STORY.has(pointer.kind)
		var away: float = camera.global_position.distance_to(pointer.position)
		var behind: bool = camera.is_position_behind(pointer.position)
		var at := camera.unproject_position(pointer.position)
		var inside := not behind and Rect2(Vector2.ZERO, size).grow(-EDGE * 0.4).has_point(at)
		if story and pointer.get("tracked", false) and not inside:
			_draw_edge(at, behind, STORY[pointer.kind], "flag" if pointer.kind == "goal" else "bang")
		elif inside and story:
			_draw_story(at, away, pointer)
		elif inside:
			_draw_small(at, away, pointer)


## The sign of a story: a bouncing diamond with its mark, always the biggest thing over a head.
func _draw_story(at: Vector2, away: float, pointer: Dictionary) -> void:
	var tint: Color = STORY[pointer.kind]
	var side := clampf(150.0 / maxf(away, 1.0), 15.0, 30.0)
	if pointer.get("chosen", false):
		side *= 1.12
	at.y -= side + 8.0 + absf(sin(_time * 3.2)) * side * 0.35
	var beat := fmod(_time * 0.9, 1.0)
	if pointer.get("tracked", false):
		_diamond(at, side * (1.15 + beat * 0.75), Color(tint, 0.55 * (1.0 - beat)), false)
	_diamond(at, side + 3.5, UiTheme.DEEP)
	_diamond(at, side, tint)
	if pointer.get("chosen", false):
		_diamond(at, side + 6.0, UiTheme.TEXT, false)
	var icon: String = {"locked": "lock", "goal": "flag"}.get(pointer.kind, "bang")
	UiIcon.paint(self, icon, Rect2(at - Vector2(side, side) * 0.56, Vector2(side, side) * 1.12), UiTheme.DEEP)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var tip := at + Vector2(0, side + 5.0)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-6, 0), tip + Vector2(6, 0), tip + Vector2(0, 8)]), tint)


func _draw_small(at: Vector2, away: float, pointer: Dictionary) -> void:
	var look: Array = UiMiniMap.MARKS.get(pointer.kind, ["talk", UiTheme.TEXT])
	var chosen: bool = pointer.get("chosen", false)
	var side := 15.0 if chosen else 11.0
	var fade := 1.0 if chosen else clampf((13.0 - away) / 3.0, 0.0, 0.9)
	at.y -= side + 6.0
	draw_circle(at, side + 2.5, Color(UiTheme.DEEP, 0.85 * fade))
	draw_circle(at, side, Color(look[1], fade))
	if chosen:
		draw_arc(at, side + 5.0, 0, TAU, 32, UiTheme.TEXT, 2.0, true)
	UiIcon.paint(self, look[0], Rect2(at - Vector2(side, side) * 0.62, Vector2(side, side) * 1.24), Color(UiTheme.DEEP, fade))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Out of view, the followed story waits at the edge of the screen on its side.
func _draw_edge(at: Vector2, behind: bool, tint: Color, icon: String) -> void:
	var center := size * 0.5
	var way := (at - center) * (-1.0 if behind else 1.0)
	if behind:
		way.y = absf(way.y) * 0.3
	if way.length() < 1.0:
		way = Vector2.RIGHT
	way = way.normalized()
	var room := center - Vector2(EDGE, EDGE + 40.0)
	var spot := center + way * minf(room.x / maxf(absf(way.x), 0.001), room.y / maxf(absf(way.y), 0.001))
	_diamond(spot, 19.0, UiTheme.DEEP)
	_diamond(spot, 16.0, tint)
	var side := way.orthogonal() * 8.0
	draw_colored_polygon(PackedVector2Array([spot + way * 36, spot + way * 23 + side, spot + way * 23 - side]), tint)
	UiIcon.paint(self, icon, Rect2(spot - Vector2(9, 9), Vector2(18, 18)), UiTheme.DEEP)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _diamond(at: Vector2, side: float, tint: Color, filled := true) -> void:
	var points := PackedVector2Array([at + Vector2(0, -side), at + Vector2(side, 0), at + Vector2(0, side), at + Vector2(-side, 0)])
	if filled:
		draw_colored_polygon(points, tint)
	else:
		points.append(points[0])
		draw_polyline(points, tint, 2.5, true)
