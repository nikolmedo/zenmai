class_name UiShot
extends Control
## Picture of a real part, robot or person, taken by UiPhotoLab. Shows an icon until it is developed.

var key := ""
var icon := "gear"
var tint := UiTheme.CYAN
var close := false ## only the head
var _job := {}
var _last := "" ## previous picture, shown while the new one develops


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


## A garment as worn by the player. Backpacks are seen from behind.
static func garment(item: Dictionary, look: Dictionary) -> UiShot:
	var node := _new("", item.slot, UiTheme.CYAN)
	var worn := look.duplicate()
	if item.slot != "hat":
		worn.hat = "none"
	if item.slot != "accessory":
		worn.accessory = "none"
	worn[item.slot] = item.value
	var trunk := ["chest", "arm_r", "arm_l", "fore_r", "fore_l", "hips", "skirt"]
	var legs := ["hips", "skirt", "thigh_r", "thigh_l", "shin_r", "shin_l"]
	var shown: Array = legs if item.slot == "bottom_color" else ["shin_r", "shin_l"] if item.slot == "shoes_color" else trunk if item.slot in ["top", "top_color"] or item.value == "backpack" else (["head", "chest"] if item.value == "scarf" else ["head"])
	node._take({"key": "g%s%s" % [item.id, worn], "path": UiPhotoLab.HUMAN, "arguments": [worn], "show": shown, "shelf": "item",
		"turn": 152.0 if item.value == "backpack" else -26.0})
	return node


static func kokoro(id: String, color: Color) -> UiShot:
	var node := _new("", "kokoro", color)
	node._take({"key": "h" + id, "path": "res://src/presentation/ui/ui_kokoro_model.gd", "arguments": [id, color], "shelf": "item"})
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
	_last = key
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
	if not lab.knows(key) and _job.has("path"):
		_order.call_deferred() # a newer picture took its cell
	var shown := key if lab.is_ready(key) else _last
	if not lab.is_ready(shown):
		var side := minf(area.size.x, area.size.y) * 0.5
		UiIcon.paint(ci, icon, Rect2(area.get_center() - Vector2(side, side) * 0.5, Vector2(side, side)), Color(tint, 0.45))
		return
	var region := lab.face(shown) if close else lab.region(shown)
	var zoom := minf(area.size.x / region.size.x, area.size.y / region.size.y)
	var fit := region.size * zoom
	ci.draw_texture_rect_region(lab.get_texture(), Rect2(area.position + (area.size - fit) * 0.5, fit), region)
