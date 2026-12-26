class_name Companion
extends CharacterBody3D
## The player's karakuri: walks beside them and mirrors the equipped parts.

const LAYER := 8 ## bumps into nobody there: only the box camera asks who stands in front of it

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
var lift := Callable():
	set(value):
		lift = value
		if model:
			model.paving = value

## Where it may be set down beside the player, best first: at their right, their left, then behind them.
const SIDES: Array[Vector3] = [Vector3(1.35, 0, -0.5), Vector3(-1.35, 0, -0.5), Vector3(0.9, 0, 0.9), Vector3(-0.9, 0, 0.9), Vector3(0, 0, 1.2)]
## Where it walks, seen along the way the player is going: a step behind at their right or left, or at their heels.
const HEELS: Array[Vector3] = [Vector3(1.0, 0, 0.8), Vector3(-1.0, 0, 0.8), Vector3(0, 0, 1.35)]
const REACH := 0.42 ## how far its arms and wings stand out from the middle
const CRUMB := 0.7 ## the player's way is remembered a point every so far
const CRUMBS := 48 ## and this many points back
const LOST := 18.0 ## farther from the player than this, it rejoins them at once
const HELD_UP := 1.5 ## seconds held up with the player out of reach before it rejoins them
const PERSONAL := 0.62 ## how near the player's middle it comes at most

var _side := 0 ## which of HEELS it keeps to
var _heading := 0.0 ## the way the player last walked
var _trail: Array[Vector3] = [] ## the way the player came, oldest first
var _held := 0.0 ## seconds it has been held up
var _since_rejoin := 99.0 ## seconds since it last rejoined behind the camera
var _mark := Vector3.ZERO ## where it was when that was last looked at
var _mark_for := 0.0 ## seconds until it is looked at again
var _round := 1.0 ## the side it goes round street kit by: 1 its left, -1 its right
var _via := Vector3.ZERO ## the point it walks at when something stands between it and its place
var _via_for := 0.0 ## seconds until that is looked up again


func setup(target: Node3D) -> void:
	_target = target
	_ray.collision_mask = 1
	# Bumps into walls and props but never into the player.
	collision_layer = LAYER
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
	model.stairs = CityStairs.at
	model.paving = lift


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
	_heading = _target.model.rotation.y
	_settle()


func _process(delta: float) -> void:
	if _target == null or model == null:
		return
	var them: Vector3 = _target.global_position
	var gap := Vector2(them.x - global_position.x, them.z - global_position.z).length()
	if gap > LOST:
		_rejoin()
		return
	_remember(them)
	var away := _toward(_place(them), delta) - global_position
	away.y = 0.0
	# Sets off a little late, slows down on arrival and stays put for small shifts. It keeps the player's pace,
	# and hurries only when it has fallen behind.
	_moving = away.length() > (0.25 if _moving else 0.7)
	var top := 8.5 if gap > 4.0 else clampf(Vector2(_target.velocity.x, _target.velocity.z).length() + 2.2, 3.4, 8.5)
	var goal := away.normalized() * clampf(away.length() * 3.2, 0.0, top) if _moving else Vector3.ZERO
	_speed = _speed.lerp(goal, 1.0 - exp(-delta * 7.0))
	var before := global_position
	_slide_by(_keep_off(_speed * delta, them))
	var moved := global_position - before
	moved.y = 0.0
	var pace := moved.length() / maxf(delta, 0.001)
	# Held up: it wants to go and gets nowhere, with the player out of reach.
	_mark_for -= delta
	_since_rejoin += delta
	if _mark_for <= 0.0:
		_held = _held + 0.5 if _moving and gap > 2.8 and global_position.distance_to(_mark) < 0.6 else 0.0
		_mark = global_position
		_mark_for = 0.5
	if _held >= HELD_UP:
		_rejoin()
		return
	var heading: float = atan2(-moved.x, -moved.z) if pace > 0.5 else _target.model.rotation.y
	var from := rotation.y
	rotation.y = lerp_angle(from, heading, 1.0 - exp(-delta * (8.0 if pace > 0.5 else 3.0)))
	_find_ground(1.0 - exp(-delta * 14.0))
	_hop(delta)
	model.travel(0.0 if _hopping else delta, pace, angle_difference(from, rotation.y) / maxf(delta, 0.001))
	model.rise = _climb
	model.play("jump" if _hopping else "move")


## Its place: a step behind the player on the side it is already on, seen along the way they have come. While
## they stand, turn about or push against something, that place stays where it was, and so does the karakuri.
func _place(them: Vector3) -> Vector3:
	var mine := (global_position - them).rotated(Vector3.UP, -_heading)
	# It changes side only once it is clearly on the other one, or when its own is taken by a wall or street kit.
	var first := _side
	if _side == 2 or absf(mine.x) > 0.35:
		first = 0 if mine.x > 0.0 else 1
	for i: int in [first, 1 - first, 2]:
		var at := them + HEELS[i].rotated(Vector3.UP, _heading)
		if not (kit.is_valid() and kit.call(at, REACH + 0.1)) and _clear(them, at):
			_side = i
			return at
	return them + HEELS[2].rotated(Vector3.UP, _heading) * 0.6


## The point to walk at now: its place when nothing stands between, and if not the farthest point of the player's
## own way that it can reach in a straight line, which leads round the corner or through the gate they took.
func _toward(place: Vector3, delta: float) -> Vector3:
	if _clear(global_position, place):
		_via_for = 0.0
		return place
	# It makes for one such point until it is there: looked up afresh at every step, it would waver between two.
	_via_for -= delta
	if _via_for <= 0.0 or _via.distance_to(global_position) < 0.6:
		_via_for = 0.8
		_via = place
		for i in range(_trail.size() - 1, -1, -1):
			if _clear(global_position, _trail[i]):
				_via = _trail[i]
				break
		# No way to its place and none along the trail, yet the player is in plain sight: up to them, then.
		if _via == place and _clear(global_position, _target.global_position):
			_via = _target.global_position
	return _via


func _remember(them: Vector3) -> void:
	if _trail.is_empty() or _trail[-1].distance_to(them) > CRUMB:
		if not _trail.is_empty():
			_heading = atan2(_trail[-1].x - them.x, _trail[-1].z - them.z)
		_trail.append(them)
		if _trail.size() > CRUMBS:
			_trail.pop_front()


## Whether nothing solid stands between two points, at the height of its shins and of its chest.
func _clear(from: Vector3, to: Vector3) -> bool:
	if not is_inside_tree():
		return true
	for high: float in [0.3, 0.85]:
		_ray.from = from + Vector3.UP * high
		_ray.to = to + Vector3.UP * high
		if not get_world_3d().direct_space_state.intersect_ray(_ray).is_empty():
			return false
	return true


## It walks round the player, never through them.
func _keep_off(step: Vector3, them: Vector3) -> Vector3:
	var next := global_position + step - them
	next.y = 0.0
	var now := global_position - them
	now.y = 0.0
	if next.length() >= PERSONAL or next.length() >= now.length():
		return step
	if next.length() < 0.01:
		next = Vector3(step.z, 0.0, -step.x)
	var round := them + next.normalized() * minf(PERSONAL, now.length()) - global_position
	round.y = 0.0
	return round


## Left far behind, or held up with no way round, it turns up again near the player: behind the camera where there
## is room, so that it walks into view, and if not at their side, dropping in from a hop.
func _rejoin() -> void:
	var them: Vector3 = _target.global_position
	var camera := get_viewport().get_camera_3d()
	# Behind the camera once: if that did not bring it to the player's side, it is set down there.
	if camera and room.is_valid() and _since_rejoin > 5.0:
		var back := camera.global_transform.basis.z
		back.y = 0.0
		back = back.normalized()
		var across := back.cross(Vector3.UP)
		for far: float in [1.2, 2.2, 3.2]:
			for off: float in [1.0, -1.0, 0.0, 2.0, -2.0]:
				var at := Vector3(camera.global_position.x, them.y, camera.global_position.z) + back * far + across * off
				if camera.is_position_in_frustum(at + Vector3.UP * 0.7) or not room.call(at, 0.3, self, true) or not _clear(at, them) \
						or (kit.is_valid() and kit.call(at, REACH)):
					continue
				global_position = at
				_settle()
				_since_rejoin = 0.0
				return
	snap()
	global_position.y = _ground + 0.9
	_climb = 0.0
	_hopping = true


## On the ground where it has just been put, at rest, with nothing remembered of the way it came.
func _settle() -> void:
	_ground = global_position.y
	_find_ground(1.0)
	global_position.y = _ground
	_speed = Vector3.ZERO
	_hopping = false
	_held = 0.0
	_mark = global_position
	_via_for = 0.0
	_trail.clear()
	if _target:
		var mine: Vector3 = (global_position - _target.global_position).rotated(Vector3.UP, -_heading)
		_side = 0 if mine.x > 0.0 else 1


## Slides along whatever is in the way. Head on against a post or a corner there is nothing to slide along: it
## steps round, by the side it has already taken.
func _slide_by(step: Vector3) -> void:
	step = _round_kit(step)
	var want := step
	var from := global_position
	for attempt in 3:
		var hit := move_and_collide(step)
		if hit == null:
			break
		step = hit.get_remainder().slide(hit.get_normal())
		step.y = 0.0
	if want.length() < 0.0005 or (global_position - from).length() > want.length() * 0.25:
		return
	for side: float in [_round, -_round]:
		move_and_collide(want.rotated(Vector3.UP, 1.25 * side))
		if (global_position - from).length() > want.length() * 0.5:
			_round = side
			return


## Leaves, rims and seats are drawn wider than what is felt: it goes round them, not through, and by the side it
## has already taken, so that it does not waver before a planter. Once among them (set down there for want of a
## better place) it is free to walk out.
func _round_kit(step: Vector3) -> Vector3:
	var pace := step.length()
	if pace < 0.0005 or not kit.is_valid() or kit.call(global_position, 0.2):
		return step
	# With room to spare it keeps its arms and wings off the kit as well; in a narrow place, or where that leaves it
	# no way on, its body is enough.
	var ahead := step / pace
	for girth: float in ([0.2] if kit.call(global_position, REACH) else [REACH, 0.2]):
		if not kit.call(global_position + ahead * (pace + 0.1), girth):
			return step
		for side: float in [_round, -_round]:
			for turn: float in [0.6, 1.1, 1.57]:
				var way := ahead.rotated(Vector3.UP, turn * side)
				if not kit.call(global_position + way * (pace + 0.1), girth):
					_round = side
					return way * pace
	return Vector3.ZERO


func _find_ground(weight: float) -> void:
	_ray.from = Vector3(global_position.x, _ground + 1.6, global_position.z)
	_ray.to = _ray.from + Vector3.DOWN * 4.6
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit:
		# Eased, so a ledge is not a jolt; but on the way up it gains at least a hand a frame, or at a run up a
		# stair the easing left it that deep in the steps.
		_ground = maxf(lerpf(_ground, hit.position.y, weight), minf(hit.position.y, _ground + 0.15))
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
		# on the next best side.
		for side in SIDES:
			var at := _target.global_position + side.rotated(Vector3.UP, turn)
			if not kit.call(at, REACH + 0.1):
				return at
	return _target.global_position + SIDES[0].rotated(Vector3.UP, turn)
