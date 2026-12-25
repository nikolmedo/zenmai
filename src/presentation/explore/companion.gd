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
## Tells whether somebody of a girth can stand at a point: `room.call(point, girth, who asks, mind people)`.
var room := Callable()
## Tells whether a round body of a girth would touch street kit at a point: `kit.call(point, girth)`.
var kit := Callable()
## Tells how far over the floor the ground is drawn under a point: `lift.call(point, standing still)`. See CityBuilder.lift().
var lift := Callable()

## Where it may be set down beside the player, best first: at their right, their left, then behind them.
const SIDES: Array[Vector3] = [Vector3(1.35, 0, -0.5), Vector3(-1.35, 0, -0.5), Vector3(0.9, 0, 0.9), Vector3(-0.9, 0, 0.9), Vector3(0, 0, 1.2)]
const REACH := 0.42 ## how far its arms and wings stand out from the middle

var _side := 0 ## which of SIDES it keeps to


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


## Set down beside the player at once, on the first side that has room and no wall between them. In a tight
## corner it comes closer, and with no room at all it stands where the player does: that ground, at least, is free.
func snap() -> void:
	global_position = _spot()
	if room.is_valid() and is_inside_tree():
		var chest := _target.global_position + Vector3.UP * 0.7
		var found := false
		for near: float in [1.0, 0.65, 0.4]:
			for side in SIDES:
				var at := _target.global_position + (side * near).rotated(Vector3.UP, _target.model.rotation.y)
				var between := PhysicsRayQueryParameters3D.create(chest, at + Vector3.UP * 0.7, 1)
				# At arm's length it also keeps its wings off the street kit; closer in, a clear footing is enough.
				if not found and room.call(at, 0.3, self, near >= 1.0) and not (near >= 1.0 and kit.is_valid() and kit.call(at, REACH + 0.1)) \
						and get_world_3d().direct_space_state.intersect_ray(between).is_empty():
					global_position = at
					found = true
		if not found:
			global_position = _target.global_position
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
	step = _round_kit(step)
	for attempt in 3:
		var hit := move_and_collide(step)
		if hit == null:
			return
		step = hit.get_remainder().slide(hit.get_normal())
		step.y = 0.0


## Leaves, rims and seats are drawn wider than what is felt: it goes round them, not through. Once among them
## (set down there for want of a better place) it is free to walk out.
func _round_kit(step: Vector3) -> Vector3:
	var pace := step.length()
	if pace < 0.0005 or not kit.is_valid() or kit.call(global_position, 0.2):
		return step
	# With room to spare it keeps its arms and wings off the kit as well; in a narrow place its body is enough.
	var girth := 0.2 if kit.call(global_position, REACH) else REACH
	var ahead := step / pace
	if not kit.call(global_position + ahead * (pace + 0.1), girth):
		return step
	for side: Vector3 in [Vector3(ahead.z, 0, -ahead.x), Vector3(-ahead.z, 0, ahead.x)]:
		if not kit.call(global_position + side * (pace + 0.1), girth):
			return side * pace
	return Vector3.ZERO


func _find_ground(weight: float) -> void:
	_ray.from = Vector3(global_position.x, _ground + 1.6, global_position.z)
	_ray.to = _ray.from + Vector3.DOWN * 4.6
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit:
		_ground = lerpf(_ground, hit.position.y, weight)
	if lift.is_valid(): # shown on the paving, which is drawn a kerb over the floor it stands on
		model.position.y = lerpf(model.position.y, lift.call(Vector3(global_position.x, _ground, global_position.z), _speed.length() < 0.2), weight)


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
	var turn: float = _target.model.rotation.y
	if kit.is_valid():
		# At the player's right whenever that is free of street kit by the reach of its arms and wings; if not,
		# on the side it already keeps, then on the next best.
		for i: int in [0, _side, 1, 2, 3, 4]:
			var at := _target.global_position + SIDES[i].rotated(Vector3.UP, turn)
			if not kit.call(at, REACH + 0.1):
				_side = i
				return at
	return _target.global_position + SIDES[0].rotated(Vector3.UP, turn)
