class_name Npc
extends Node3D
## A person standing at a point or strolling along a route.

var npc_name := ""
var rival_id := ""
var lines: Array = []
var model := HumanModel.new()
var _route := PackedVector3Array()
var _next := 0
var _speed := 1.2


func setup(display_name: String, look: Dictionary) -> void:
	npc_name = display_name
	add_child(model)
	model.build(look)
	model.play("idle")


## Pedestrians move only near the camera to keep the CPU free.
func stroll(route: PackedVector3Array, offset: int) -> void:
	_route = route
	_next = (offset + 1) % route.size()
	_speed = randf_range(1.0, 1.5)
	position = route[offset % route.size()]
	model.play("walk")


func face(point: Vector3) -> void:
	var away := point - global_position
	model.global_rotation.y = atan2(-away.x, -away.z)


func _process(delta: float) -> void:
	if _route.size() < 2:
		return
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_squared_to(global_position) < 4900.0
	visible = near
	if not near:
		return
	var away := _route[_next] - position
	if away.length() < 0.3:
		_next = (_next + 1) % _route.size()
		return
	position += away.normalized() * _speed * delta
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-away.x, -away.z), minf(1.0, delta * 5.0))
