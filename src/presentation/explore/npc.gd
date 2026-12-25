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
var _shaded := false
var _inked := true
var _go := 1.0 ## share of the walking pace; less while somebody is in the way
var _held := 0.0 ## seconds spent waiting for the way to clear
var _dodge := 0.0 ## seconds left of walking round whoever would not move
var _side := 1.0 ## and the side taken for it
var _tight := 0.0 ## seconds the karakuri keeps behind them, for want of room at their side
var _looked := 0.0 ## seconds until the room at their side is looked at again
## Tells whether somebody of a girth can stand at a point: `room.call(point, girth, who asks, mind people)`.
var room := Callable()
## Tells how far over the floor the ground is drawn under a point: `lift.call(point, standing still)`. See CityBuilder.lift().
var lift := Callable()
## Tells whether the player would notice a change at a point: `watched.call(point, reach, metres around it)`.
var watched := Callable()
var waits := false ## arrived where the player is looking: stays out of sight until they look elsewhere
var _later := Callable() ## what is left to do once nobody looks, see when_unseen()
var _body_shape: CollisionShape3D
var _partner_shape: CollisionShape3D

const PARTNER_MIDDLE := 0.55 ## metres from the ground to the middle of a karakuri's body
const REACH := 2.6 ## metres ahead a stroller minds
const STOP := 1.0 ## and the distance kept from whoever stands there
const PATIENCE := 1.4 ## seconds before walking round them
## Where their karakuri may stand, best first: at their right, at their left, then behind either shoulder.
const SIDES: Array[Vector3] = [Vector3(0.95, 0, 0.15), Vector3(-0.95, 0, 0.15), Vector3(0.6, 0, 0.95), Vector3(-0.6, 0, 0.95), Vector3(0.1, 0, 1.15)]
const BEHIND := Vector3(0.25, 0.0, 1.3) ## clear of the heel that swings back and of its own arms
const RESTING: Array[String] = ["sit", "perch", "lean", "ride"] ## poses held against something, already at its height


func setup(display_name: String, look: Dictionary) -> void:
	npc_name = display_name
	add_child(model)
	model.build(look)
	model.cast_coarse(false)
	model.play("idle")
	_body_shape = _add_collider(self, 0.28, 1.6, 0.8)
	_raise(1.0)


## Gives this person a karakuri that stands or walks beside them.
func bring(families: Dictionary, color: Color) -> void:
	partner = KarakuriModel.new()
	add_child(partner)
	partner.build(families, color)
	partner.cast_coarse(false)
	ActorRig.ink(partner, _inked)
	partner.play("move" if _route.size() > 1 else "idle")
	_partner_shape = _add_collider(partner, 0.26, 1.1, PARTNER_MIDDLE)
	settle()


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


## Call once this person stands where they belong: their karakuri takes a side that is free.
func settle() -> void:
	_place_partner(1.0)
	_raise(1.0)


## Shows this person and their karakuri on the paving, which is drawn a kerb over the floor that carries them.
## Their bodies stay on the floor.
func _raise(weight: float) -> void:
	if not lift.is_valid():
		return
	var still := _route.size() < 2 # a stroller strides over the kerb stones
	var up: float = 0.0 if model.anim in RESTING else lift.call(global_position, still)
	model.position.y = lerpf(model.position.y, up, weight)
	if partner:
		var under := Vector3(partner.global_position.x, global_position.y, partner.global_position.z)
		partner.position.y = lerpf(partner.position.y, lift.call(under, still), weight)
		_partner_shape.position.y = PARTNER_MIDDLE - partner.position.y


## Out of the way, unseen and unfelt, until arrive(): their place is not decided yet.
func stand_by() -> void:
	_vanish()
	set_process(false)


## Takes the place where they are now, as soon as the player is not looking at it.
func arrive() -> void:
	waits = true
	set_process(true)


## Does something that would show as a jump, once the player looks elsewhere.
func when_unseen(act: Callable) -> void:
	_later = act


func _vanish() -> void:
	visible = false
	_body_shape.disabled = true
	model.set_process(false)
	if partner:
		_partner_shape.disabled = true
		partner.set_process(false)


func _noticed(around: float) -> bool:
	return watched.is_valid() and watched.call(global_position, sight, around)


## True for somebody who keeps to one spot.
func stays() -> bool:
	return _route.size() <= 1


## True when a body of that girth has room at `spot`, given in this person's own frame. On the move only the town
## is looked at: people are minded by giving way.
func _room(spot: Vector3, girth: float, people := true) -> bool:
	return not room.is_valid() or room.call(to_global(spot), girth, self, people)


## The karakuri keeps to their right, or falls in behind while they squeeze past somebody or a wall is in the way.
## Set down at once (`weight` 1), it takes the first side with room for it.
func _place_partner(weight: float, behind := false) -> void:
	if partner == null:
		return
	var turn := model.rotation.y
	var slot := (BEHIND if behind else SIDES[0]).rotated(Vector3.UP, turn)
	if weight >= 1.0 and not behind:
		var found := false
		for side in SIDES:
			if not found and _room(side.rotated(Vector3.UP, turn), 0.3):
				slot = side.rotated(Vector3.UP, turn)
				found = true
		partner.visible = found or _route.size() > 1 # no room on any side of somebody who stays: it waits elsewhere
	if weight < 1.0 and Traffic.near(to_global(slot), 0.9): # somebody stands where it would go
		return
	slot.y = partner.position.y # its height is _raise()'s business
	partner.position = partner.position.lerp(slot, weight)
	partner.rotation.y = lerp_angle(partner.rotation.y, turn, weight)


## Pedestrians move only near the camera to keep the CPU free.
func stroll(route: PackedVector3Array, offset: int) -> void:
	_route = route
	_next = (offset + 1) % route.size()
	_speed = randf_range(1.0, 1.5)
	position = route[offset % route.size()]
	model.play("move")
	_raise(1.0)
	Traffic.walk(self)


func _exit_tree() -> void:
	Traffic.leave(self)


func face(point: Vector3) -> void:
	var away := point - global_position
	model.global_rotation.y = atan2(-away.x, -away.z)
	settle()


func _process(delta: float) -> void:
	if waits:
		waits = _noticed(1.6)
		if waits:
			_vanish()
			return
	if _later.is_valid() and not _noticed(3.2):
		var act := _later
		_later = Callable()
		act.call()
	var camera := get_viewport().get_camera_3d()
	var distance := camera.global_position.distance_to(global_position) if camera else INF
	var near := distance < sight
	visible = near
	if _body_shape:
		_body_shape.disabled = not near
	if _partner_shape:
		_partner_shape.disabled = not near or not partner.visible
	# Far away or behind the camera nobody misses their shadow, and it costs as much as drawing them again.
	if near and _shaded != ActorRig.shadow_for(camera, global_position):
		_shaded = not _shaded
		model.cast_coarse(_shaded)
		if partner:
			partner.cast_coarse(_shaded)
	if near and _inked != (distance < ActorRig.INK_REACH):
		_inked = not _inked
		ActorRig.ink(self, _inked)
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
		# A planter, a lamp or a rail on their right, here or a few steps on: the karakuri falls in behind in time.
		_looked -= delta
		if _looked <= 0.0:
			_looked = 0.15
			var blocked := false
			for on: float in [-0.7, 0.0, 0.7, 1.4]:
				blocked = blocked or not _room((SIDES[0] + Vector3(0, 0, -on)).rotated(Vector3.UP, model.rotation.y), 0.3, false)
			# Through a corner it tucks in as well: its side would sweep over ground nobody looked at.
			_tight = 0.5 if blocked or absf(turning) > 0.6 else maxf(_tight - 0.15, 0.0)
		_place_partner(minf(1.0, delta * (6.0 if _tight > 0.0 else 4.0)), _dodge > 0.0 or _tight > 0.0)
	_raise(1.0 - exp(-delta * 12.0))


## Heading that passes whoever stands ahead on one side: +1 to the left.
func _round(ahead: Vector3, side: float) -> Vector3:
	return (ahead * 0.2 + Vector3(ahead.z, 0, -ahead.x) * side).normalized()


## True when no wall, railing or shop front stands within a step that way, nor a post or a planter half a step on.
func _open(heading: Vector3) -> bool:
	var from := global_position + Vector3(0, 0.6, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + heading * 1.1, 1)
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return false
	return not room.is_valid() or room.call(global_position + heading * 0.55, 0.28, self, false)


## Metres clear ahead of this person and of the karakuri at their side.
func _way(heading: Vector3, half := 0.8) -> float:
	var free := Traffic.way(global_position, heading, REACH, half)
	if partner:
		free = minf(free, Traffic.way(partner.global_position, heading, REACH, half - 0.05))
	return free
