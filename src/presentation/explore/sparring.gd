class_name Sparring
extends Node3D
## Two robots trading blows in a ring while people watch. Scenery only: nobody wins. They fight in bouts, with a
## breather between them, and whoever watches has something to answer to.

signal landed(strong: bool) ## a blow got through; the last of a bout is the strong one
signal rested ## the bout is over

const GAP := 1.25
const NEAR := 60.0
const SOUND_REACH := 28.0

var _blows := 7 ## left in this bout

var _pair: Array[KarakuriModel] = []
var _wait := 1.0
var _rest := 0.0 ## till both wind up again after a bout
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
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			for robot in _pair:
				robot.play("wind")
			Audio.play_at("wind", global_position + Vector3.UP, SOUND_REACH, 4.0, -7.0)
			rested.emit()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(1.5, 2.6)
	_turn = 1 - _turn
	_blows -= 1
	var last := _blows <= 0
	var melee := last or randf() < 0.7
	_pair[_turn].play("melee" if melee else "ranged")
	Audio.play_at("slash" if melee else "shot", _pair[_turn].global_position + Vector3.UP, SOUND_REACH, 4.5, -5.0)
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree() or not visible:
		return
	var through := last or randf() < 0.6
	_pair[1 - _turn].play("hit" if through else "wind")
	var target_pos := _pair[1 - _turn].global_position + Vector3.UP
	if through:
		Audio.play_at("heavy_hit" if last else "hit", target_pos, SOUND_REACH, 5.0, -3.5 if last else -5.5)
		if last:
			Audio.play_at("crowd_cheer", global_position + Vector3.UP * 1.4, SOUND_REACH + 4.0, 6.0, -4.5)
		landed.emit(last)
	else:
		Audio.play_at("guard", target_pos, SOUND_REACH, 4.0, -7.0)
	if last:
		# A breather: both wind up again before the next bout.
		_blows = randi_range(5, 9)
		_wait = randf_range(9.0, 14.0)
		_rest = 1.6 # counted here, not awaited: the town may be put away for a duel meanwhile
