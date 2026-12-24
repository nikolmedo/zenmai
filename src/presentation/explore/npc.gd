class_name Npc
extends Node3D
## A person standing at a point or strolling along a route.

var npc_name := ""
var sight := 70.0 ## metres from which this person is drawn
var rival_id := ""
var lines: Array = []
var model := HumanModel.new()
var partner: KarakuriModel ## their own karakuri, if any
var _route := PackedVector3Array()
var _next := 0
var _speed := 1.2
var _shaded := true
var _go := 1.0 ## share of the walking pace; less while somebody is in the way
var _held := 0.0 ## seconds spent waiting for the way to clear
var _dodge := 0.0 ## seconds left of walking round whoever would not move
var _side := 1.0 ## and the side taken for it
var _body_shape: CollisionShape3D
var _partner_shape: CollisionShape3D

const REACH := 2.6 ## metres ahead a stroller minds
const STOP := 1.0 ## and the distance kept from whoever stands there
const PATIENCE := 1.4 ## seconds before walking round them


func setup(display_name: String, look: Dictionary) -> void:
	npc_name = display_name
	add_child(model)
	model.build(look)
	model.play("idle")
	_body_shape = _add_collider(self, 0.28, 1.6, 0.8)


## Gives this person a karakuri that stands or walks beside them.
func bring(families: Dictionary, color: Color) -> void:
	partner = KarakuriModel.new()
	add_child(partner)
	partner.build(families, color)
	partner.play("move" if _route.size() > 1 else "idle")
	_partner_shape = _add_collider(partner, 0.26, 1.1, 0.55)
	_place_partner(1.0)


func _add_collider(parent: Node3D, radius: float, height: float, y: float) -> CollisionShape3D:
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = height
	shape.shape = cap
	shape.position.y = y
	body.add_child(shape)
	parent.add_child(body)
	return shape


## The karakuri keeps to their right, or falls in behind while they squeeze past somebody.
func _place_partner(weight: float, behind := false) -> void:
	if partner == null:
		return
	var turn := model.rotation.y
	var slot := (Vector3(0.2, 0.0, 1.0) if behind else Vector3(0.95, 0.0, 0.15)).rotated(Vector3.UP, turn)
	if weight < 1.0 and Traffic.near(global_position + slot, 0.9): # somebody stands where it would go
		return
	partner.position = partner.position.lerp(slot, weight)
	partner.rotation.y = lerp_angle(partner.rotation.y, turn, weight)


## Pedestrians move only near the camera to keep the CPU free.
func stroll(route: PackedVector3Array, offset: int) -> void:
	_route = route
	_next = (offset + 1) % route.size()
	_speed = randf_range(1.0, 1.5)
	position = route[offset % route.size()]
	model.play("move")


func face(point: Vector3) -> void:
	var away := point - global_position
	model.global_rotation.y = atan2(-away.x, -away.z)
	_place_partner(1.0)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var distance := camera.global_position.distance_to(global_position) if camera else INF
	var near := distance < sight
	visible = near
	if _body_shape:
		_body_shape.disabled = not near
	if _partner_shape:
		_partner_shape.disabled = not near
	# Far away nobody misses their shadow, and it costs as much as drawing them again.
	if near and _shaded != (distance < 20.0):
		_shaded = distance < 20.0
		for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			if part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and not part.has_meta("no_shadow"):
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _shaded else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.set_process(near)
	model.every = ActorRig.every_for(camera, global_position)
	if partner:
		partner.set_process(near)
		partner.every = model.every
	if not near or _route.size() < 2:
		return
	var away := _route[_next] - position
	if away.length() < 0.3:
		_next = (_next + 1) % _route.size()
		return
	# Gives way: slows down behind whoever is ahead, stops short of them, and walks round if they stay.
	var ahead := Vector3(away.x, 0, away.z).normalized()
	var aim := ahead
	if _dodge > 0.0:
		_dodge -= delta
		aim = _round(ahead, _side)
		if _way(ahead, 1.05) >= REACH or not _open(aim): # past them, or up against a wall: back on the way
			_dodge = 0.0
			aim = ahead
	var free := _way(aim)
	_held = _held + delta if free < STOP + 0.1 and _dodge <= 0.0 else 0.0
	if _held > PATIENCE:
		if Traffic.near(_route[_next], 1.3): # they stand on the very spot: on to the one after
			_next = (_next + 1) % _route.size()
		var left := _way(_round(ahead, 1.0))
		var right := _way(_round(ahead, -1.0))
		_side = 1.0 if left >= right else -1.0
		_held = PATIENCE * 0.5
		if (left if _side > 0.0 else right) > STOP + 0.3 and _open(_round(ahead, _side)):
			_held = 0.0
			_dodge = 1.6
		elif (right if _side > 0.0 else left) > STOP + 0.3 and _open(_round(ahead, -_side)):
			_side = -_side
			_held = 0.0
			_dodge = 1.6
	_go = move_toward(_go, clampf((free - STOP) / 1.2, 0.0, 1.0), delta * 4.0)
	if free < STOP:
		_go = 0.0
	var from := model.rotation.y
	var want := atan2(-aim.x, -aim.z)
	model.rotation.y = lerp_angle(from, want, 1.0 - exp(-delta * 4.0))
	# Slower through a corner, so the body turns before it goes.
	var pace := _speed * maxf(cos(angle_difference(model.rotation.y, want)), 0.15) * _go
	position += (aim + Vector3(0, away.y / maxf(Vector2(away.x, away.z).length(), 0.3), 0)) * pace * delta
	var turning := angle_difference(from, model.rotation.y) / maxf(delta, 0.001)
	model.travel(delta, pace, turning)
	if partner:
		partner.travel(delta, pace, turning)
		_place_partner(minf(1.0, delta * 4.0), _dodge > 0.0)


## Heading that passes whoever stands ahead on one side: +1 to the left.
func _round(ahead: Vector3, side: float) -> Vector3:
	return (ahead * 0.2 + Vector3(ahead.z, 0, -ahead.x) * side).normalized()


## True when no wall, railing or shop front stands within a step that way.
func _open(heading: Vector3) -> bool:
	var from := global_position + Vector3(0, 0.6, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + heading * 1.1, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Metres clear ahead of this person and of the karakuri at their side.
func _way(heading: Vector3, half := 0.8) -> float:
	var free := Traffic.way(global_position, heading, REACH, half)
	if partner:
		free = minf(free, Traffic.way(partner.global_position, heading, REACH, half - 0.05))
	return free
