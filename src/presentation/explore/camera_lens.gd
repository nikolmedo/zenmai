class_name CameraLens
extends Control
## The box camera held up to the eye. Looking around is free; the shutter keeps whatever of the album stands in the
## frame, and how well it was framed. Nothing says beforehand what is worth a plate.

signal closed(outcome)

const FOVS: Array[float] = [58.0, 34.0, 18.0]
const FRAME := Vector2(0.64, 0.7) ## the share of the screen that the plate takes
const FOLK := 4 | Companion.LAYER ## the bodies of whoever may stand in front: people, robots, riders
## The sights of the town: where to aim, and how many meters of it there are to fill the plate.
const SIGHTS := {
	"lighthouse": [Vector3(101, 16, 112), 34.0], "shrine": [Vector3(20, 15, -118), 14.0],
	"stadium": [Vector3(84, 8, -33), 44.0], "cable_car": [Vector3(92, 5, 66), 16.0], "ring": [Vector3(38, 2, 43), 16.0],
	"bridge": [Vector3(-6, 1.5, 0), 14.0], "pier": [Vector3(-31, 1, 104), 22.0], "park": [Vector3(-83, 2, -40), 10.0],
}

var reports: Array[Dictionary] = [] ## what `TownLife.photograph` said of each plate taken
var eye := Camera3D.new()
var _scene: ExploreScene
var _before: Camera3D
var _yaw := 0.0
var _pitch := 0.0
var _zoom := 0
var _flash := 0.0
var _caption := ""
var _stars := 0
var _shown := 0.0
var _hidden := false ## the last look found something of the album behind somebody


func setup(scene: ExploreScene) -> void:
	_scene = scene


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var keys := UiTheme.box(false, 26)
	keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 28)
	keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for hint: Array in [["interact", tr("Shutter")], ["run", tr("Change lens")], ["ui_cancel", tr("Put it away")]]:
		var row := UiTheme.box(false, 8)
		row.add_child(UiGlyph.make(hint[0]))
		row.add_child(UiTheme.label(hint[1], 18, UiTheme.TEXT, "bold"))
		keys.add_child(row)
	add_child(keys)
	_before = get_viewport().get_camera_3d()
	var ahead := -_before.global_basis.z
	_yaw = atan2(-ahead.x, -ahead.z)
	_scene.add_child(eye)
	eye.near = 0.35
	eye.far = _before.far
	eye.global_position = _scene.player.global_position + Vector3.UP * 1.42 + Vector3(ahead.x, 0, ahead.z).normalized() * 0.2
	_scene.player.visible = false
	# The scene frees the mouse for whatever opens over the street; the lens is aimed with it, as the view is.
	if Engine.get_main_loop().get_script() == null and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_turn(Vector2.ZERO)
	eye.fov = FOVS[0]
	eye.make_current()


func _exit_tree() -> void:
	_scene.player.visible = true
	if is_instance_valid(_before):
		_before.make_current()
	eye.queue_free()


func _process(delta: float) -> void:
	var pan := Input.get_vector("look_left", "look_right", "look_up", "look_down") + Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	_turn(pan.limit_length(1.0) * delta * Vector2(1.9, 1.3) * (eye.fov / FOVS[0]))
	eye.fov = lerpf(eye.fov, FOVS[_zoom], minf(delta * 9.0, 1.0))
	_flash = maxf(_flash - delta * 3.2, 0.0)
	_shown = maxf(_shown - delta, 0.0)
	if Input.is_action_just_pressed("run"):
		zoom()
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		snap()
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("camera"):
		closed.emit(null)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn(event.relative * 0.0022 * (eye.fov / FOVS[0]))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			snap()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_RIGHT]:
			zoom(-1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else 1)


## Points the camera at a place in the town.
func aim(point: Vector3) -> void:
	var way := point - eye.global_position
	_yaw = atan2(-way.x, -way.z)
	_pitch = atan2(way.y, Vector2(way.x, way.z).length())
	_turn(Vector2.ZERO)


func zoom(step := 1) -> void:
	_zoom = posmod(_zoom + step, FOVS.size())
	Audio.play("move")


## Takes the plate: the best of what stands in the frame goes to the album.
func snap() -> Dictionary:
	eye.fov = FOVS[_zoom]
	_flash = 1.0
	_shown = 3.2
	Audio.play("equip")
	var best := {}
	for one in _in_frame():
		var known := int(Game.session.state.photos.get(one.id, 0))
		one.gain = (2 if known == 0 else 1) if one.stars > known else 0
		if best.is_empty() or [one.gain, one.stars, -one.off] > [best.gain, best.stars, -best.off]:
			best = one
	if best.is_empty():
		_stars = 0
		_caption = tr("Somebody is standing in the way") if _hidden else tr("Nothing in the frame that the album wants")
		return {}
	var report: Dictionary = Game.session.life.photograph(best.id, best.stars)
	reports.append(report)
	_stars = best.stars
	var name := tr(Game.session.life.subject(best.id).name)
	if report.first:
		Audio.play("level_up")
		_caption = tr("New in the album: %s") % name
	elif report.better:
		_caption = tr("A better plate of: %s") % name
	else:
		_caption = tr("Already in the album: %s") % name
	return report


## Everything of the album that the frame holds now, as {id, stars, off}: `off` is how far from the middle.
func _in_frame() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var size := get_viewport_rect().size
	var plate := Rect2(size * (Vector2.ONE - FRAME) / 2, size * FRAME)
	var spread := 2.0 * tan(deg_to_rad(eye.fov) / 2)
	var space := _scene.get_world_3d().direct_space_state
	_hidden = false
	for one: Array in _subjects():
		var at: Vector3 = one[1]
		var extent: float = one[2]
		var away := eye.global_position.distance_to(at)
		if eye.is_position_behind(at) or away < 0.6:
			continue
		var spot := eye.unproject_position(at)
		var fill := extent / (away * spread)
		if not plate.has_point(spot) or fill < 0.07:
			continue
		if not _sees(space, at, maxf(extent * 0.6, 1.0)):
			continue
		# Whoever stands in front of it hides it, and spoils the plate by filling the rest of the frame too.
		var half := Vector2.ONE * fill * size.y * 0.3
		var behind := _crowded(space, Rect2(spot - half, half * 2).intersection(plate), at, extent)
		if behind > 0.6:
			_hidden = true
			continue
		var off := ((spot - plate.get_center()) / (plate.size / 2)).length()
		var clear := off < 0.4 and behind < 0.25 and _crowded(space, plate, at, extent) < 0.25
		found.append({"id": one[0], "off": off, "stars": 1 + int(clear) + int(clear and fill > 0.28 and fill < 1.25)})
	return found


## The share of a part of the screen, 0 to 1, taken by people and robots who stand nearer than what is at `at`.
func _crowded(space: PhysicsDirectSpaceState3D, part: Rect2, at: Vector3, extent: float) -> float:
	var from := eye.global_position
	var reach := from.distance_to(at) - maxf(extent * 0.6, 0.6)
	if reach <= 0.0:
		return 0.0
	var taken := 0
	for i in 49:
		var toward := eye.project_ray_normal(part.position + part.size * Vector2(i % 7 + 0.5, i / 7 + 0.5) / 7.0)
		taken += int(not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + toward * reach, FOLK)).is_empty())
	return taken / 49.0


## True when nothing solid stands between the lens and `at`, or only what stands within `slack` of it. The limits
## of the town are walls that nobody sees: the lens looks through them, out to the piers and the sea.
func _sees(space: PhysicsDirectSpaceState3D, at: Vector3, slack: float) -> bool:
	var from := eye.global_position
	for pass_through in 4:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, at, 1, [_scene.player.get_rid()]))
		if hit.is_empty() or (hit.position as Vector3).distance_to(at) < slack:
			return true
		var body := hit.collider as CollisionObject3D
		var box := body.shape_owner_get_shape(body.shape_find_owner(hit.shape), 0) as BoxShape3D if body else null
		if box == null or absf(box.size.x - 0.3) > 0.01 or box.size.y < CityCollision.WALL_H - 0.1:
			return false
		from = hit.position + (at - from).normalized() * 0.5
	return false


## What could be photographed at this moment, as [id, where to aim, meters across].
func _subjects() -> Array:
	var list := []
	var state: GameState = Game.session.state
	for id: String in SIGHTS:
		list.append([id, SIGHTS[id][0], SIGHTS[id][1]])
	var up := 0
	var middle := Vector3.ZERO
	for bird in _scene.pigeons.birds:
		if not bird.flying:
			list.append(["pigeon", bird.at + Vector3.UP * 0.12, 0.45])
		elif not eye.is_position_behind(bird.at) and Rect2(Vector2.ZERO, get_viewport_rect().size).has_point(eye.unproject_position(bird.at)):
			up += 1
			middle += bird.at
	if up >= 3:
		list.append(["flock", middle / up, 7.0])
	for child in _scene.get_children():
		if child is Sweeper and child.visible:
			list.append(["sweeper", child.global_position + Vector3.UP * 0.5, 1.4])
		elif child is Cyclist and child.visible:
			list.append(["cyclist", child.global_position + Vector3.UP * 0.9, 1.9])
		elif child is Sparring and child.visible:
			list.append(["bout", child.global_position + Vector3.UP * 0.8, 5.0])
	list.append(["karakuri", _scene.companion.global_position + Vector3.UP * 0.6, 1.3])
	for person in _scene._people:
		if person.rival_id != "" and person.visible:
			list.append(["duellist", person.global_position + Vector3.UP * 1.0, 1.8])
	for number: int in state.clocks:
		list.append(["clock", StreetClocks.SPOTS[number][0] + Vector3.UP * 2.6, 3.0])
	var hub: Pastimes = _scene.pastimes
	if hub.peddler.place >= 0:
		list.append(["pedlar", hub.peddler.hand(0) + Vector3.UP * 0.9, 2.8])
	if state.bell:
		list.append(["bell", hub.bell.hand(0) + Vector3.UP * 1.4, 2.6])
	return list


func _turn(by: Vector2) -> void:
	_yaw -= by.x
	_pitch = clampf(_pitch - by.y, -1.2, 1.3)
	eye.global_basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)


func _draw() -> void:
	var size := get_size()
	if size.y < 8.0:
		return
	var plate := Rect2(size * (Vector2.ONE - FRAME) / 2, size * FRAME)
	var shade := Color(0.03, 0.05, 0.08, 0.62)
	draw_rect(Rect2(0, 0, size.x, plate.position.y), shade)
	draw_rect(Rect2(0, plate.end.y, size.x, size.y - plate.end.y), shade)
	draw_rect(Rect2(0, plate.position.y, plate.position.x, plate.size.y), shade)
	draw_rect(Rect2(plate.end.x, plate.position.y, size.x - plate.end.x, plate.size.y), shade)
	var unit := size.y / 1080.0
	var ink := Color("fff6dc")
	var arm := 46.0 * unit
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var at := plate.position + plate.size * corner
		var turn := Vector2(1 - corner.x * 2, 1 - corner.y * 2)
		draw_line(at, at + Vector2(arm * turn.x, 0), ink, 4.0 * unit)
		draw_line(at, at + Vector2(0, arm * turn.y), ink, 4.0 * unit)
	var mid := plate.get_center()
	draw_arc(mid, plate.size.y * 0.2, 0, TAU, 48, Color(ink, 0.35), 2.0 * unit, true)
	draw_line(mid - Vector2(14 * unit, 0), mid + Vector2(14 * unit, 0), Color(ink, 0.7), 2.0 * unit)
	draw_line(mid - Vector2(0, 14 * unit), mid + Vector2(0, 14 * unit), Color(ink, 0.7), 2.0 * unit)
	var font := UiTheme.bold_font()
	var small := int(24 * unit)
	draw_string(font, plate.position + Vector2(18 * unit, plate.size.y - 18 * unit), "x%d" % [1, 2, 4][_zoom], HORIZONTAL_ALIGNMENT_LEFT, -1, small, ink)
	if _shown > 0.0:
		var fade := clampf(_shown * 2.0, 0.0, 1.0)
		draw_string(font, Vector2(0, plate.position.y - 30 * unit), _caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(34 * unit), Color(ink, fade))
		for i in _stars:
			var star := PackedVector2Array()
			var center := Vector2(size.x / 2 + (i - (_stars - 1) / 2.0) * 54 * unit, plate.position.y + 44 * unit)
			for p in 10:
				star.append(center + Vector2.UP.rotated(TAU * p / 10) * (20.0 if p % 2 == 0 else 8.5) * unit)
			draw_colored_polygon(star, Color(Color("f2b33d"), fade))
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, _flash * _flash))
