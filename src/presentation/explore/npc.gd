class_name Npc
extends Node3D
## A person standing at a point or strolling along a route.

var npc_name := ""
var sight := 70.0 ## meters from which this person is drawn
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
var _partner_was := Vector3.ZERO ## where their karakuri was a frame ago
var _tight := 0.0 ## seconds the karakuri keeps behind them, for want of room at their side
var heading := Vector3.ZERO ## level way they walk
var _looked := 0.0 ## seconds until the room at their side is looked at again
## Tells whether somebody of a girth can stand at a point: `room.call(point, girth, who asks, mind people)`.
var room := Callable()
var in_the_way := Callable() ## where somebody who stays would be walked into
## Tells how far over the floor the ground is drawn under a point: `lift.call(point, standing still)`. See CityBuilder.lift().
var lift := Callable()
## Tells whether the player would notice a change at a point: `watched.call(point, reach, meters around it)`.
var watched := Callable()
var chat: Npc ## whoever they are talking with: the two take turns, and this one keeps count of them
var looks_about := false ## stands waiting for somebody: looks up and down the street now and then
var _look := 5.0 ## seconds until they look another way
var _home := NAN ## the heading they were set down with
var greets := false ## waves at whoever comes by, once, and not at an empty street
var browse := Callable() ## for a stroller: which way there is something worth a look, from where they are
var _say := 2.0 ## seconds until the talk changes hands
var _gesture := 0.0 ## seconds left of a passing gesture
var _gesture_in := 0.0 ## seconds until it begins
var _gesture_as := ""
var _pose_back := "" ## how they stood before it
var _greeted := false
var _turn_to := NAN ## the heading they are turning to, to face whoever speaks to them
var _partner_to := NAN ## and that of their karakuri
var _stroll_left := 20.0 ## meters until they may stop to look at something
var _pause := 0.0 ## seconds left of looking at it
var _pause_to := 0.0 ## the heading it is at
var _pause_step := Vector3.ZERO ## what is left of the step they take toward it, off the line of the walk
var waits := false ## arrived where the player is looking: stays out of sight until they look elsewhere
var _later := Callable() ## what is left to do once nobody looks, see when_unseen()
var _body_shape: CollisionShape3D
var _partner_shape: CollisionShape3D

const PARTNER_MIDDLE := 0.55 ## meters from the ground to the middle of a karakuri's body
const REACH := 2.6 ## meters ahead a stroller minds
const STOP := 1.0 ## and the distance kept from whoever stands there
const QUEUE := 1.7 ## and from a slower stroller going the same way
const BRAKE := 2.2 ## meters per second lost in each second when somebody stands ahead
const CREEP := 0.35 ## meters per second: slower than this nobody walks, they stand
const SETTLE := 0.3 ## meters that have to come free before whoever stopped sets off again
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


## Shows this person and their karakuri on the paving, which is drawn a curb over the floor that carries them.
## Their bodies stay on the floor.
func _raise(weight: float) -> void:
	if not lift.is_valid():
		return
	var still := _route.size() < 2 # a stroller strides over the curb stones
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
		# Out of the way of the strollers. Only those with a name, who cannot step aside, make do with any side.
		for off_walk: bool in ([true, false] if npc_name != "" or rival_id != "" else [true]):
			for side in SIDES:
				var at := side.rotated(Vector3.UP, turn)
				if not found and _room(at, 0.3) and not (off_walk and in_the_way.is_valid() and in_the_way.call(to_global(at))):
					slot = at
					found = true
		partner.visible = found or _route.size() > 1 # no room on any side of somebody who stays: it waits elsewhere
	if weight < 1.0 and Traffic.near(to_global(slot), 0.9): # somebody stands where it would go
		return
	slot.y = partner.position.y # its height is _raise()'s business
	partner.position = partner.position.lerp(slot, weight)
	var out := Vector2(partner.position.x, partner.position.z)
	if out.length() < 0.8 and out.length() > 0.01: # round their person, not through them
		out = out.normalized() * 0.8
		partner.position = Vector3(out.x, partner.position.y, out.y)
	partner.rotation.y = lerp_angle(partner.rotation.y, turn, weight)


## Its legs answer for the ground it covers, which is not what its person covers: it swings round them in a corner and
## comes up to its place after they stop.
func _walk_partner(delta: float, turning := 0.0) -> void:
	var gone := partner.global_position - _partner_was
	_partner_was = partner.global_position
	partner.travel(delta, minf(Vector2(gone.x, gone.z).length() / maxf(delta, 0.001), 3.0), turning)


## Pedestrians move only near the camera to keep the CPU free.
func stroll(route: PackedVector3Array, offset: int) -> void:
	_route = route
	_next = (offset + 1) % route.size()
	_speed = randf_range(1.0, 1.5)
	_stroll_left = randf_range(6.0, 40.0)
	position = route[offset % route.size()]
	model.play("move")
	_raise(1.0)
	Traffic.walk(self)


func _exit_tree() -> void:
	Traffic.leave(self)


## True for a stroller who is beside a road that runs `along` through `point` and stays there: stopped at a shop
## front, or walking the way the road goes or against it, with `clear` between the road and them and their
## karakuri. Whoever crosses, or steps round somebody, is on the road.
func keeps_off(point: Vector3, along: Vector3, clear: float) -> bool:
	if _pause <= 0.0:
		var way := Vector3(-sin(model.rotation.y), 0.0, -cos(model.rotation.y))
		if _dodge > 0.0 or absf(way.x * along.x + way.z * along.z) < 0.9:
			return false
	var bodies: Array[Node3D] = [self]
	if partner:
		bodies.append(partner)
	for body in bodies:
		var to := body.global_position - point
		# A karakuri is broader than a person.
		if absf(to.x * along.z - to.z * along.x) < clear + (0.15 if body == partner else 0.0):
			return false
	return true


## The town is put away for a duel and brought back: whoever strolls is on the street again.
func _enter_tree() -> void:
	if _route.size() > 1:
		Traffic.walk(self)


## Turns to whoever speaks to them. Somebody who stays turns where they stand, and their karakuri looks up from
## where it stands: set at their new side, it would cross the pavement in one frame.
func face(point: Vector3, at_once := false) -> void:
	var away := point - global_position
	if at_once or not visible or _route.size() > 1:
		model.global_rotation.y = atan2(-away.x, -away.z)
		settle()
		return
	_turn_to = atan2(-away.x, -away.z)
	if partner and partner.visible:
		var from := point - partner.global_position
		_partner_to = atan2(-from.x, -from.z)


## A passing gesture, after which they stand as they stood. Not for whoever walks, sits or leans.
func gesture(pose: String, secs: float, after := 0.0) -> void:
	if not visible or _route.size() > 1 or model.anim in RESTING or _gesture > 0.0 or _gesture_in > 0.0:
		return
	_gesture_as = pose
	_gesture = secs
	_gesture_in = maxf(after, 0.001)


## What somebody who stays does besides standing there: turns to who speaks to them, takes turns in a talk,
## greets whoever comes by.
func _attend(delta: float, distance: float) -> void:
	if not is_nan(_turn_to):
		var step := 1.0 - exp(-delta * 9.0)
		model.global_rotation.y = lerp_angle(model.global_rotation.y, _turn_to, step)
		if partner and not is_nan(_partner_to):
			partner.global_rotation.y = lerp_angle(partner.global_rotation.y, _partner_to, step)
		if absf(angle_difference(model.global_rotation.y, _turn_to)) < 0.02:
			_turn_to = NAN
			_partner_to = NAN
	if _gesture_in > 0.0:
		_gesture_in -= delta
		if _gesture_in <= 0.0:
			_pose_back = model.anim
			model.play(_gesture_as)
	elif _gesture > 0.0:
		_gesture -= delta
		if _gesture <= 0.0:
			model.play(_pose_back)
	if greets:
		if distance > 20.0:
			_greeted = false
		elif distance < 11.0 and not _greeted:
			_greeted = true
			gesture("wave", 1.9)
	if looks_about and is_nan(_turn_to):
		_look -= delta
		if _look <= 0.0:
			_look = randf_range(4.0, 11.0)
			if is_nan(_home):
				_home = model.global_rotation.y
			_turn_to = _home + randf_range(-1.2, 1.2)
	if chat == null or not is_instance_valid(chat):
		return
	_say -= delta
	if _say > 0.0:
		return
	# On the phone, or with a word for their karakuri: they speak and listen by turns.
	if chat == self:
		_say = randf_range(2.5, 7.0)
		_speak(model.anim != "talk")
		return
	# The talk changes hands; now and then nobody takes it up for a moment.
	_say = randf_range(2.2, 5.5)
	var mine := model.anim == "talk"
	var theirs := chat.model.anim == "talk"
	_speak(false)
	chat._speak(false)
	if not (mine or theirs):
		(self if randf() < 0.5 else chat)._speak(true)
	elif randf() < 0.8:
		(chat if mine else self)._speak(true)
	else:
		_say = randf_range(1.2, 3.0)


func _speak(on: bool) -> void:
	if _gesture <= 0.0 and _gesture_in <= 0.0 and model.anim == ("idle" if on else "talk"):
		model.play("talk" if on else "idle")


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
	if near and _route.size() < 2:
		_attend(delta, distance)
	if not near or _route.size() < 2:
		return
	# Stopped at a shop front: a step toward it, a look, and on.
	if _pause > 0.0:
		_pause -= delta
		var step := _pause_step.limit_length(delta * 0.9)
		_pause_step -= step
		position += step
		var was := model.rotation.y
		model.rotation.y = lerp_angle(was, _pause_to, 1.0 - exp(-delta * 5.0))
		model.travel(delta, step.length() / maxf(delta, 0.001), angle_difference(was, model.rotation.y) / maxf(delta, 0.001))
		if partner:
			partner.rotation.y = lerp_angle(partner.rotation.y, _pause_to, 1.0 - exp(-delta * 5.0))
			_walk_partner(delta)
		_raise(1.0 - exp(-delta * 12.0))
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
	heading = aim
	var free := _way(aim)
	_held = _held + delta if _go == 0.0 and free < STOP + SETTLE and _dodge <= 0.0 else 0.0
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
	var most := _share(free, STOP)
	var line := Traffic.queue(self, aim, QUEUE + 1.2, 0.7)
	if line < QUEUE + 1.2:
		most = minf(most, _share(line, QUEUE))
	_go = move_toward(_go, most, delta * (4.0 if most > _go else 8.0)) if most > 0.0 else 0.0
	var from := model.rotation.y
	var want := atan2(-aim.x, -aim.z)
	model.rotation.y = lerp_angle(from, want, 1.0 - exp(-delta * 4.0))
	# Slower through a corner, so the body turns before it goes.
	var pace := _speed * maxf(cos(angle_difference(model.rotation.y, want)), 0.15) * _go
	position += (aim + Vector3(0, away.y / maxf(Vector2(away.x, away.z).length(), 0.3), 0)) * pace * delta
	_stroll_left -= pace * delta
	if _stroll_left <= 0.0:
		_stroll_left = randf_range(16.0, 44.0)
		# On level ground, with the way clear and nobody standing where they would stop.
		# And on a pavement: nobody stops to look at a window from the middle of a road.
		var paved: bool = lift.is_valid() and lift.call(global_position, true) > 0.02
		var look: Vector3 = browse.call(global_position) if paved and browse.is_valid() and _dodge <= 0.0 and _go > 0.9 and absf(away.y) < 0.05 else Vector3.ZERO
		if look != Vector3.ZERO and not Traffic.near(global_position + look * 0.9, 0.9):
			_pause = randf_range(3.5, 8.0)
			_pause_to = atan2(-look.x, -look.z)
			var both := partner == null or _room(partner.position + look * 0.9, 0.3)
			_pause_step = look * 0.9 if both and _room(look * 0.9, 0.34) and _room(look * 0.45, 0.34) else Vector3.ZERO
	var turning := angle_difference(from, model.rotation.y) / maxf(delta, 0.001)
	model.travel(delta, pace, turning)
	if partner:
		# A planter, a lamp or a rail on their right, here or a few steps on: the karakuri falls in behind in time.
		_looked -= delta
		if _looked <= 0.0:
			_looked = 0.15
			var blocked := _beside()
			for on: float in [-0.7, 0.0, 0.7, 1.4]:
				blocked = blocked or not _room((SIDES[0] + Vector3(0, 0, -on)).rotated(Vector3.UP, model.rotation.y), 0.3, false)
			# Through a corner it tucks in as well: its side would sweep over ground nobody looked at.
			_tight = 0.5 if blocked or absf(turning) > 0.6 else maxf(_tight - 0.15, 0.0)
		_place_partner(minf(1.0, delta * (6.0 if _tight > 0.0 else 4.0)), _dodge > 0.0 or _tight > 0.0)
		_walk_partner(delta, turning)
	_raise(1.0 - exp(-delta * 12.0))


## Share of their pace somebody walks at with `free` meters to a body they keep `keep` meters from. It falls to nothing
## in the last step, not little by little: a body that creeps on with its legs still is seen to slide.
func _share(free: float, keep: float) -> float:
	if _go == 0.0 and free < keep + SETTLE:
		return 0.0
	var fastest := sqrt(2.0 * BRAKE * maxf(free - keep, 0.0))
	return minf(fastest / _speed, 1.0) if fastest > CREEP else 0.0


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


## True when somebody is, or soon will be, where the karakuri goes at their right: people who stand by the walk with
## theirs, and strollers who come the other way.
func _beside() -> bool:
	var right := Vector3(-heading.z, 0, heading.x)
	for other in get_parent().get_children():
		if other == self or not (other is Npc and other.visible):
			continue
		for body: Node3D in [other, other.partner]:
			if body == null or not body.visible:
				continue
			var to := body.global_position - global_position
			var along := to.x * heading.x + to.z * heading.z
			var side := to.x * right.x + to.z * right.z
			if absf(to.y) < 1.8 and along > -1.0 and along < 2.4 and absf(side - SIDES[0].x) < 0.8:
				return true
	return false


## Meters clear ahead of this person and of the karakuri at their side.
func _way(heading: Vector3, half := 0.8) -> float:
	var free := Traffic.way(global_position, heading, REACH, half)
	if partner:
		free = minf(free, Traffic.way(partner.global_position, heading, REACH, half - 0.05))
	return free
