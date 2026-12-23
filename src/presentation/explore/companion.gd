class_name Companion
extends Node3D
## The player's karakuri: walks beside them and mirrors the equipped parts.

var model: KarakuriModel
var _target: Node3D
var _ray := PhysicsRayQueryParameters3D.new()


func setup(target: Node3D) -> void:
	_target = target
	_ray.collision_mask = 1
	refresh()


func refresh() -> void:
	if model:
		model.queue_free()
	var session: GameSession = Game.session
	var families := {}
	for slot in Catalog.SLOTS:
		families[slot] = Game.catalog.parts[session.state.equipped_part(slot).id].family
	model = KarakuriModel.new()
	add_child(model)
	model.build(families, Color(Game.catalog.kokoros[session.state.kokoro().id].color))
	for slot in Catalog.SLOTS:
		var item := session.state.equipped_part(slot)
		model.set_broken(slot, item.damage >= session.part_max_hp(item))
	model.play("idle")


func snap() -> void:
	global_position = _spot()


func _physics_process(delta: float) -> void:
	if _target == null or model == null:
		return
	var goal := _spot()
	var away := goal - global_position
	away.y = 0.0
	if away.length() > 14.0:
		snap()
		return
	var moving := away.length() > 0.45
	if moving:
		var speed := clampf(away.length() * 2.6, 1.6, 8.0)
		global_position += away.normalized() * minf(speed * delta, away.length())
		rotation.y = lerp_angle(rotation.y, atan2(-away.x, -away.z), minf(1.0, delta * 9.0))
	_ray.from = global_position + Vector3.UP * 1.6
	_ray.to = global_position + Vector3.DOWN * 3.0
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit:
		global_position.y = lerpf(global_position.y, hit.position.y, minf(1.0, delta * 14.0))
	model.play("walk" if moving else "idle")


func _spot() -> Vector3:
	var side := Vector3(1.35, 0, -0.5).rotated(Vector3.UP, _target.model.rotation.y)
	return _target.global_position + side
