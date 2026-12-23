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


func setup(display_name: String, look: Dictionary) -> void:
	npc_name = display_name
	add_child(model)
	model.build(look)
	model.play("idle")


## Gives this person a karakuri that stands or walks beside them.
func bring(families: Dictionary, color: Color) -> void:
	partner = KarakuriModel.new()
	add_child(partner)
	partner.build(families, color)
	partner.play("move" if _route.size() > 1 else "idle")
	_place_partner(1.0)


func _place_partner(weight: float) -> void:
	if partner == null:
		return
	var turn := model.rotation.y
	partner.position = partner.position.lerp(Vector3(0.95, 0.0, 0.15).rotated(Vector3.UP, turn), weight)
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
	var from := model.rotation.y
	model.rotation.y = lerp_angle(from, atan2(-away.x, -away.z), 1.0 - exp(-delta * 4.0))
	# Slower through a corner, so the body turns before it goes.
	var facing := maxf(cos(angle_difference(model.rotation.y, atan2(-away.x, -away.z))), 0.15)
	position += away.normalized() * _speed * facing * delta
	var turning := angle_difference(from, model.rotation.y) / maxf(delta, 0.001)
	model.travel(delta, _speed * facing, turning)
	if partner:
		partner.travel(delta, _speed * facing, turning)
	_place_partner(minf(1.0, delta * 4.0))
