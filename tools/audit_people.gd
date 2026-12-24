extends "res://tools/playthrough.gd"
## Lists people and karakuri that stand or walk inside something drawn: a post, a counter, a shop window.
## Colliders cannot tell, since most of what is drawn has none; this feels a hollow copy of the drawn town.
##   tools/shot.sh res://tools/audit_people.gd -- people          everyone as the street is set out
##   tools/shot.sh res://tools/audit_people.gd -- strolls [secs]  the same while the player stands on every walk in turn
##   tools/shot.sh res://tools/audit_people.gd -- beside [ids]    the player's karakuri as the player stands and walks by every front
## Run it through tools/godot.sh when it fails: shot.sh keeps only the last lines, and a town that does not compile
## prints its error first.
## Each ends with `inside=N`; a picture of every case goes to artifacts/play_inside_<n>.png.

const DRAWN := 512 ## physics layer of the temporary copy of the drawn town
## Seated and leaning people touch what they rest on: only their chest is felt.
const RESTING: Array[String] = ["sit", "perch", "lean", "ride"]

var _space: PhysicsDirectSpaceState3D
var _found := {}
var _shots := 0
var _away := 0 ## karakuri left out for want of room beside their person


func _people(_game: Node, _main: Node, city: Node) -> void:
	await _feel(city)
	var bodies := _bodies(city, false)
	for body: Array in bodies:
		_test(body)
	var crowded := 0
	for node in city.get_children():
		if not (node is Npc and node.partner and node.partner.visible):
			continue
		for other in city.get_children():
			if not (other is Npc or other == city.player):
				continue
			var to: Vector3 = other.global_position - node.partner.global_position
			if absf(to.y) < 1.5 and Vector2(to.x, to.z).length() < 0.75: # arms and plates reach past the 0.3 m of the body
				crowded += 1
				print("CROWDED a karakuri at (%.1f, %.1f) stands in %s" % [node.partner.global_position.x, node.partner.global_position.z,
					"its own person" if other == node else "somebody else"])
	_expect(crowded == 0, "%d karakuri stand in somebody" % crowded)
	print("tested=%d left_out=%d crowded=%d" % [bodies.size(), _away, crowded])
	_expect(bodies.size() > 100, "the street is all but empty: %d figures" % bodies.size())
	await _report(city)


func _strolls(_game: Node, _main: Node, city: Node) -> void:
	await _feel(city)
	var args := OS.get_cmdline_user_args()
	var stay := float(args[1]) if args.size() > 1 and args[1].is_valid_float() else 14.0
	for route: PackedVector3Array in city.city.routes():
		var gone := 60.0
		for i in route.size():
			var a := route[i]
			var b := route[(i + 1) % route.size()]
			gone += a.distance_to(b)
			if gone < 60.0:
				continue
			gone = 0.0
			# In the way, so those who come along have to walk round.
			city.player.place(Transform3D(Basis.IDENTITY, a.lerp(b, 0.5)))
			city.companion.snap()
			var until := Time.get_ticks_msec() + int(stay * 1000.0)
			while Time.get_ticks_msec() < until:
				await create_timer(0.2).timeout
				for body: Array in _bodies(city, true):
					_test(body)
	await _report(city)


func _beside(_game: Node, _main: Node, city: Node) -> void:
	await _feel(city)
	var stood := 0
	var ids: Array = ["workshop", "bazaar", "boutique", "clinic", "ramen", "plaza", "stadium", "shrine", "cable_car", "lighthouse", "pier"]
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		ids = Array(args[1].split(","))
	for id: String in ids:
		var door: Transform3D = city.city.point(id)
		var yaw := door.basis.get_euler().y
		# How far the front is from the point, felt at knee and at chest height.
		var front := 1.9
		for high: float in [0.35, 1.0]:
			var from := door.origin + Vector3.UP * high
			var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + door.basis.z * 8.0, 1))
			if not hit.is_empty():
				front = minf(front, from.distance_to(hit.position))
		# Along the front on both sides of the door, from a hand off the wall to a step back, facing every way.
		for step in 17:
			var along := (step - 8) * 0.75
			for off: float in [0.45, 0.9, 1.7]:
				var at := door.translated_local(Vector3(along, 0, front - off))
				if not _walkable(at.origin):
					continue
				stood += 1
				for turn in 4:
					city.player.place(Transform3D(Basis(Vector3.UP, yaw + turn * PI / 2), at.origin))
					city.companion.snap()
					await create_timer(0.15).timeout
					_test([city.companion, "the player's karakuri by %s" % id, 0.3, 0.85, 0.16])
					if turn % 2 == 0:
						# Then the player turns on the spot and it walks round to their other side.
						city.player.model.rotation.y += PI
						await create_timer(1.1).timeout
						_test([city.companion, "the player's karakuri by %s, after a turn" % id, 0.3, 0.85, 0.16])
		# And walking the length of the front both ways, a step off the wall, the karakuri at their heels.
		for way: float in [1.0, -1.0]:
			city.player.place(Transform3D(Basis(Vector3.UP, yaw - way * PI / 2), door.translated_local(Vector3(-7.0 * way, 0, front - 0.6)).origin))
			city.companion.snap()
			for step in 36:
				var at := door.translated_local(Vector3((-7.0 + step * 0.4) * way, 0, front - 0.6))
				if _walkable(at.origin):
					city.player.place(Transform3D(Basis(Vector3.UP, yaw - way * PI / 2), at.origin))
				await create_timer(0.3).timeout
				_test([city.companion, "the player's karakuri walking past %s" % id, 0.3, 0.85, 0.16])
	print("stood=%d" % stood)
	_expect(stood > 12 * ids.size(), "hardly anywhere to stand by the fronts: %d spots" % stood)
	await _report(city)


## True where the player can stand: the ground is there and no wall, counter or prop that is felt.
func _walkable(at: Vector3) -> bool:
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = CylinderShape3D.new()
	body.shape.radius = 0.3
	body.shape.height = 0.9
	body.collision_mask = 1
	body.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.8)
	if not _space.intersect_shape(body, 1).is_empty():
		return false
	return not _space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 0.5, 1)).is_empty()


## Builds the hollow copy: every mesh of the town and every prop that stands in the way.
func _feel(city: Node) -> void:
	while not city.street_full:
		await process_frame
	var world := Node3D.new()
	world.name = "Felt"
	city.add_child(world)
	for node: MeshInstance3D in city.city.find_children("*", "MeshInstance3D", true, false):
		var id := String(node.name)
		if node.get_viewport() != root or id.begins_with("Caster") or id.begins_with("Shade") or id in ["Holograms", "Water", "CableLine"]:
			continue
		var faces := node.mesh.get_faces()
		if faces.is_empty():
			continue
		_solid(world, id, node.global_transform, faces)
	var names := {}
	for id: String in CityProps._built:
		names[CityProps._built[id].mesh] = id
	var shapes := {}
	for node: MultiMeshInstance3D in city.city.find_children("*", "MultiMeshInstance3D", true, false):
		var id: String = names.get(node.multimesh.mesh, "")
		if id == "" or node.get_viewport() != root or (CityProps.footprint(id).size == Vector3.ZERO and not id.ends_with("_trunk")):
			continue
		if not shapes.has(id):
			shapes[id] = node.multimesh.mesh.get_faces()
		for i in node.multimesh.instance_count:
			_solid(world, id, node.global_transform * node.multimesh.get_instance_transform(i), shapes[id])
	for i in 3:
		await physics_frame
	_space = city.get_world_3d().direct_space_state
	_expect(world.get_child_count() > 800, "the drawn town was not copied: %d solids" % world.get_child_count())


func _solid(world: Node3D, id: String, at: Transform3D, faces: PackedVector3Array) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var solid := StaticBody3D.new()
	solid.collision_layer = DRAWN
	solid.collision_mask = 0
	solid.name = id.validate_node_name()
	world.add_child(solid, true)
	var owner := CollisionShape3D.new()
	owner.shape = shape
	solid.add_child(owner)
	solid.global_transform = at


## Everyone to feel: [node, who, foot of the felt part, its top, its radius].
func _bodies(city: Node, moving: bool) -> Array:
	var out: Array = []
	for node in city.get_children():
		if node is Npc:
			if moving and not node.visible:
				continue
			var pose: String = node.model.anim
			var who := "%s (%s)" % [node.npc_name if node.npc_name != "" else "someone", pose]
			if pose in RESTING:
				out.append([node.model, who, 0.85, 1.25, 0.08])
			else:
				out.append([node.model, who, 0.45, 1.3, 0.15])
			if node.partner and node.partner.visible:
				out.append([node.partner, "the karakuri of " + who, 0.3, 0.85, 0.16])
			elif node.partner:
				_away += 1
				print("left out: the karakuri of %s at (%.1f, %.1f)%s" % [who, node.global_position.x, node.global_position.z, " rival" if node.get("rival_id") else ""])
		elif node is Sparring:
			for child in node.get_children():
				if child is KarakuriModel:
					out.append([child, "a karakuri in the ring", 0.3, 0.85, 0.16])
	out.append([city.companion, "the player's karakuri", 0.3, 0.85, 0.16])
	return out


func _test(body: Array) -> void:
	var node: Node3D = body[0]
	var core := CylinderShape3D.new()
	core.radius = body[4]
	core.height = body[3] - body[2]
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = core
	query.collision_mask = DRAWN
	query.transform = Transform3D(Basis.IDENTITY, node.global_position + Vector3.UP * (body[2] + body[3]) * 0.5)
	if body[1].contains("(lean)"):
		# Their back is on the wall: feel a hand's breadth before it.
		query.transform.origin -= node.global_basis.z * 0.22
	var hits := _space.intersect_shape(query, 4)
	if hits.is_empty():
		return
	query.collision_mask = 1
	var walled := not _space.intersect_shape(query, 1).is_empty()
	var into := {}
	for hit: Dictionary in hits:
		into[String(hit.collider.name).rstrip("0123456789")] = true
	var at := node.global_position
	var key := "%s|%d|%d" % [body[1], roundi(at.x), roundi(at.z)]
	if not _found.has(key):
		_found[key] = {"who": body[1], "at": at, "into": ", ".join(into.keys()) + (" (a collider)" if walled else " (nothing solid)"), "node": node}


func _report(city: Node) -> void:
	_expect(_space != null, "nothing was felt: the town never got its hollow copy")
	for key: String in _found:
		var one: Dictionary = _found[key]
		print("INSIDE %s at (%.1f, %.1f, %.1f) in %s" % [one.who, one.at.x, one.at.y, one.at.z, one.into])
	# A look at the first few, from where the player would stand.
	for key: String in _found:
		if _shots >= 8:
			break
		var one: Dictionary = _found[key]
		if not is_instance_valid(one.node):
			continue
		var eye := Camera3D.new()
		city.add_child(eye)
		eye.look_at_from_position(one.at + Vector3(2.4, 3.2, 2.4), one.at + Vector3.UP * 0.8)
		eye.make_current()
		_shots += 1
		await _shot("inside_%d" % _shots, 6)
		eye.queue_free()
	print("inside=%d" % _found.size())
	_expect(_found.is_empty(), "%d people or karakuri stand inside something" % _found.size())
