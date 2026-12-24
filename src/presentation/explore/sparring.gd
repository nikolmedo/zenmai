class_name Sparring
extends Node3D
## Two robots trading blows in the plaza ring while people watch. Scenery only: nobody wins.

const GAP := 1.25
const NEAR := 60.0

var _pair: Array[KarakuriModel] = []
var _wait := 1.0
var _turn := 0
var _inked := true


func setup(families: Array[Dictionary], colors: Array[Color]) -> void:
	for i in 2:
		var robot := KarakuriModel.new()
		add_child(robot)
		robot.build(families[i], colors[i])
		robot.cast_coarse(true)
		robot.position.x = -GAP if i == 0 else GAP
		robot.rotation.y = -PI / 2 if i == 0 else PI / 2
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.32
		cap.height = 1.2
		shape.shape = cap
		shape.position.y = 0.6
		body.add_child(shape)
		robot.add_child(body)
		_pair.append(robot)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	visible = camera != null and camera.global_position.distance_to(global_position) < NEAR
	for robot in _pair:
		robot.set_process(visible)
	if not visible:
		return
	if _inked != (camera.global_position.distance_to(global_position) < ActorRig.INK_REACH):
		_inked = not _inked
		ActorRig.ink(self, _inked)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(1.5, 2.6)
	_turn = 1 - _turn
	_pair[_turn].play("melee" if randf() < 0.7 else "ranged")
	await get_tree().create_timer(0.35).timeout
	_pair[1 - _turn].play("hit" if randf() < 0.6 else "wind")
