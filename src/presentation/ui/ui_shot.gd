class_name UiShot
extends Control
## Picture of a real part, robot or person, taken by UiPhotoLab. Shows an icon until it is developed.

var key := ""
var icon := "gear"
var tint := UiTheme.CYAN
var close := false ## only the head
var _job := {}


static func part(family: String, slot: String, color := UiTheme.CYAN) -> UiShot:
	var node := _new("%s_%s" % [family, slot], slot, color)
	node._job = {"key": node.key, "path": UiPhotoLab.KARAKURI, "arguments": [{"torso": "tsubame"}.merged({slot: family}, true), Color("7fd0f2")], "slot": slot}
	return node


## Head and shoulders of a robot.
static func robot(families: Dictionary, color: Color, broken: Array = []) -> UiShot:
	var node := _new("", "head", color)
	node.pose_robot(families, color, broken)
	return node


static func person(look: Dictionary) -> UiShot:
	var node := _new("", "top", UiTheme.CYAN)
	node.pose_person(look)
	return node


static func _new(id: String, icon_id: String, color: Color) -> UiShot:
	var node := UiShot.new()
	node.key = id
	node.icon = icon_id
	node.tint = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func pose_robot(families: Dictionary, color: Color, broken: Array = []) -> void:
	_take({"key": "r%s%s%s" % [families, color.to_html(), broken], "path": UiPhotoLab.KARAKURI, "arguments": [families.duplicate(), color], "bust": true, "broken": broken})


func pose_person(look: Dictionary) -> void:
	_take({"key": "p%s" % look, "path": UiPhotoLab.HUMAN, "arguments": [look.duplicate()], "bust": true})


func _take(job: Dictionary) -> void:
	if job.key == key:
		return
	key = job.key
	_job = job
	if is_inside_tree():
		_order()


func _enter_tree() -> void:
	var lab := UiPhotoLab.shared(get_tree())
	if not lab.developed.is_connected(_on_developed):
		lab.developed.connect(_on_developed)
	_order()


func _exit_tree() -> void:
	UiPhotoLab.shared(get_tree()).developed.disconnect(_on_developed)


func _order() -> void:
	if ResourceLoader.exists(_job.get("path", "")):
		UiPhotoLab.shared(get_tree()).order(_job)
	queue_redraw()


func _on_developed(which: String) -> void:
	if which == key:
		queue_redraw()


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size))


## Draws the picture inside `area`, keeping its proportions.
func paint(ci: CanvasItem, area: Rect2) -> void:
	var lab := UiPhotoLab.shared(get_tree())
	if not lab.is_ready(key):
		var side := minf(area.size.x, area.size.y) * 0.5
		UiIcon.paint(ci, icon, Rect2(area.get_center() - Vector2(side, side) * 0.5, Vector2(side, side)), Color(tint, 0.45))
		return
	var region := lab.face(key) if close else lab.region(key)
	var zoom := minf(area.size.x / region.size.x, area.size.y / region.size.y)
	var fit := region.size * zoom
	ci.draw_texture_rect_region(lab.get_texture(), Rect2(area.position + (area.size - fit) * 0.5, fit), region)
