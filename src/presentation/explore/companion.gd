class_name Companion
extends CharacterBody3D
## The player's karakuri: walks beside them and mirrors the equipped parts.

var model: KarakuriModel
var _target: Node3D
var _ray := PhysicsRayQueryParameters3D.new()
var _speed := Vector3.ZERO
var _moving := false
var _ground := 0.0
var _climb := 0.0 ## vertical speed of a hop
var _delay := -1.0 ## hops a moment after the player does
var _hopping := false
var _player_up := false


func setup(target: Node3D) -> void:
	_target = target
	_ray.collision_mask = 1
	# Bumps into walls and props but never into the player.
	collision_layer = 0
	collision_mask = 1
	motion_mode = MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.28
	shape.shape.height = 0.7
	shape.position.y = 0.75
	add_child(shape)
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
	model.play("move")


func snap() -> void:
	global_position = _spot()
	_ground = global_position.y
	_find_ground(1.0)
	global_position.y = _ground
	_speed = Vector3.ZERO
	_hopping = false


func _process(delta: float) -> void:
	if _target == null or model == null:
		return
	var away := _spot() - global_position
	away.y = 0.0
	if away.length() > 9.0:
		snap()
		return
	# Sets off a little late, slows down on arrival and stays put for small shifts.
	_moving = away.length() > (0.25 if _moving else 0.7)
	var goal := away.normalized() * clampf(away.length() * 3.2, 0.0, 8.5) if _moving else Vector3.ZERO
	_speed = _speed.lerp(goal, 1.0 - exp(-delta * 7.0))
	_slide_by(_speed * delta)
	var heading: float = atan2(-_speed.x, -_speed.z) if _speed.length() > 0.5 else _target.model.rotation.y
	var from := rotation.y
	rotation.y = lerp_angle(from, heading, 1.0 - exp(-delta * (8.0 if _speed.length() > 0.5 else 3.0)))
	_find_ground(1.0 - exp(-delta * 14.0))
	_hop(delta)
	model.travel(0.0 if _hopping else delta, _speed.length(), angle_difference(from, rotation.y) / maxf(delta, 0.001))
	model.rise = _climb
	model.play("jump" if _hopping else "move")


## Slides along whatever is in the way.
func _slide_by(step: Vector3) -> void:
	for attempt in 3:
		var hit := move_and_collide(step)
		if hit == null:
			return
		step = hit.get_remainder().slide(hit.get_normal())
		step.y = 0.0


func _find_ground(weight: float) -> void:
	_ray.from = Vector3(global_position.x, _ground + 1.6, global_position.z)
	_ray.to = _ray.from + Vector3.DOWN * 4.6
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit:
		_ground = lerpf(_ground, hit.position.y, weight)


func _hop(delta: float) -> void:
	var up: bool = _target.velocity.y > 3.0
	if up and not _player_up and not _hopping:
		_delay = 0.16
	_player_up = up
	if _delay >= 0.0:
		_delay -= delta
		model.brace = 0.7
		if _delay < 0.0:
			_climb = 5.2
			_hopping = true
			model.brace = 0.0
	if not _hopping:
		global_position.y = _ground
		return
	_climb -= (17.0 if _climb > 0.0 else 25.0) * delta
	global_position.y += _climb * delta
	if global_position.y <= _ground and _climb < 0.0:
		global_position.y = _ground
		_hopping = false
		model.land(-_climb)


func _spot() -> Vector3:
	var side := Vector3(1.35, 0, -0.5).rotated(Vector3.UP, _target.model.rotation.y)
	return _target.global_position + side
