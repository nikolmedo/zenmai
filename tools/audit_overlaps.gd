extends SceneTree
## Lists props that stand inside each other or inside the drawn city, float, sink, straddle a step or hang over water.
## Colliders cannot tell: most props have none. Parts of one model that run through each other are not seen either:
## those are one mesh, and only a look at the model finds them.
##   tools/shot.sh res://tools/audit_overlaps.gd                 summary by kind; full list in artifacts/overlaps.txt
##   tools/shot.sh res://tools/audit_overlaps.gd -- kinds        size and count of every kind
##   tools/shot.sh res://tools/audit_overlaps.gd -- probe X Z [X Z ...]   what is drawn under each point, from the top down
##   tools/godot.sh --headless --script res://tools/audit_overlaps.gd -- skyline   far buildings that share ground
## "hard" counts what is wrong beyond doubt; the rest is a list to look at.
## Left out by name, because it is how the town is meant to be:
##   - what is made fast to a prop (a mooring line on a bollard or a cleat, cloths on a lamp) is not in its way;
##   - a plant is measured from where it is planted, roots and skirts go into the soil and down a slope;
##   - a bike or a set of pots is put against a wall, and its box is mostly air: only "deep" counts for them.

const DRAWN := 512 ## physics layer of the temporary copy of the drawn city
const AFLOAT: Array[String] = ["boat", "boat_skiff", "boat_sail", "punt"]
const HARD: Array[String] = ["inside each other", "over water", "floating", "buried"]
const LEANED: Array[String] = ["bike", "pots"]

var _items: Array[Dictionary] = []
var _found: Array[Dictionary] = []
var _space: PhysicsDirectSpaceState3D
var _trim: Array[RID] = [] ## bodies of the fine trim: lines, cloths, rails
var _none: Array[RID] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_cmdline_user_args().has("skyline"):
		var grounds := CityGround.far_grounds()
		var shared := 0
		var close := 0
		for i in grounds.size():
			for j in i:
				if not CityGround.apart(grounds[i], grounds[j], 0.0):
					shared += 1
					print("SHARED %s and %s" % [grounds[i].at.round(), grounds[j].at.round()])
				elif not CityGround.apart(grounds[i], grounds[j]):
					close += 1
		print("skyline blocks=%d towers=%d shared=%d close=%d" % [CityGround.outskirts().size(), CityGround.towers().size(), shared, close])
		quit(1 if shared + close > 0 else 0)
		return
	var world := Node3D.new()
	root.add_child(world)
	var city := CityBuilder.new()
	world.add_child(city)
	city.build()
	var asked := OS.get_cmdline_user_args()
	var names := {}
	for id: String in CityProps._built:
		names[CityProps._built[id].mesh] = id
	var counts := {}
	for node: MultiMeshInstance3D in city.find_children("*", "MultiMeshInstance3D", true, false):
		var id: String = names.get(node.multimesh.mesh, "")
		if id == "" or node.get_viewport() != root: # the water mirror draws its own copies
			continue
		counts[id] = counts.get(id, 0) + node.multimesh.instance_count
		if CityProps.footprint(id).size == Vector3.ZERO:
			continue
		for i in node.multimesh.instance_count:
			var t := node.global_transform * node.multimesh.get_instance_transform(i)
			var yaw := t.basis.get_euler().y
			var stand := CityProps.stand(id, t.origin, yaw, t.basis.get_scale().x)
			var item := {"kind": id, "at": t.origin, "yaw": yaw, "stand": stand, "low": stand[3], "high": stand[4],
				"center": Vector3(stand[0].x, 0, stand[0].y), "half": Vector3(stand[1].x, 0, stand[1].y), "skip": _none}
			item.fitted = city.fitted.any(func(p: Vector3) -> bool:
				var off: Vector3 = Basis(Vector3.UP, -yaw) * (p - (item.center as Vector3))
				return absf(off.x) < item.half.x + 0.2 and absf(off.z) < item.half.z + 0.2)
			_items.append(item)
	if asked.has("kinds"):
		for id: String in CityProps._built:
			var size: Vector3 = CityProps._built[id].mesh.get_aabb().size
			print("KIND %-14s n=%-4d size=%.2f x %.2f x %.2f%s" % [id, counts.get(id, 0), size.x, size.y, size.z, "" if CityProps.footprint(id).size != Vector3.ZERO else "  (never in the way)"])
		quit()
		return
	# A hollow copy of everything drawn, so rays and boxes can feel walls, steps, posts and decks.
	for node: MeshInstance3D in city.find_children("*", "MeshInstance3D", true, false):
		if node.get_viewport() != root:
			continue
		var id := String(node.name)
		# Unnamed ones are the trim of chunks that share a key, and the landmarks' own meshes.
		if id.begins_with("Caster") or id.begins_with("Shade") or id.begins_with("Showcase") or id.begins_with("Panes") or id in ["Holograms", "Water", "CableLine"]:
			continue
		var faces := node.mesh.get_faces()
		if faces.is_empty():
			continue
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
		solid.global_transform = node.global_transform
		if id.begins_with("Fine"):
			_trim.append(solid.get_rid())
	for i in 3:
		await physics_frame
	_space = world.get_world_3d().direct_space_state
	if asked.size() >= 3 and asked[0] == "probe":
		for i in range(1, asked.size() - 1, 2):
			var from := Vector3(float(asked[i]), 60.0, float(asked[i + 1]))
			for n in 6:
				var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 80.0, DRAWN))
				if not hit:
					break
				print("PROBE %s, %s y=%.2f %s" % [asked[i], asked[i + 1], hit.position.y, hit.collider.name])
				from = hit.position + Vector3.DOWN * 0.02
		quit()
		return
	for item in _items:
		if item.fitted:
			item.skip = _trim
		_against_ground(item)
		_against_city(item)
	_against_each_other()
	_report()
	quit()


## Height of whatever is drawn under a point, or NAN over open water.
## A few rays close together, so the gap between two planks does not read as a hole.
func _floor(at: Vector3, from: float, skip: Array[RID] = []) -> float:
	var best := NAN
	for off: Vector2 in [Vector2.ZERO, Vector2(0.08, 0.03), Vector2(-0.03, 0.08), Vector2(-0.08, -0.03), Vector2(0.03, -0.08)]:
		var top := Vector3(at.x + off.x, from, at.z + off.y)
		var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 6.0, DRAWN, skip))
		if hit and (is_nan(best) or hit.position.y > best):
			best = hit.position.y
	return best


func _against_ground(item: Dictionary) -> void:
	if item.kind in AFLOAT:
		return
	var plant: bool = item.stand[5]
	var half: Vector3 = item.half
	var turn := Basis(Vector3.UP, item.yaw)
	var under := _floor(item.center, maxf(item.low, item.at.y) + 0.6, item.skip)
	if is_nan(under) or under < -0.6:
		_note("over water", item, null, 9.0)
		return
	# A plant is measured from where it was planted: its roots reach below that on purpose.
	var sunk: float = under - (item.at.y if plant else item.low)
	if sunk > 0.45:
		_note("buried", item, null, sunk)
	elif sunk > (0.2 if plant else 0.12):
		_note("sunk", item, null, sunk)
	elif sunk < -0.15 and not _carried(item):
		_note("floating", item, null, -sunk)
	if plant:
		return
	var lowest := under
	var highest := under
	for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		var h := _floor(item.center + turn * (corner * half * 0.8), item.low + 0.6, item.skip)
		if is_nan(h) or h < -0.6:
			_note("edge over water", item, null, 9.0)
			return
		lowest = minf(lowest, h)
		highest = maxf(highest, h)
	if highest - lowest > 0.2 and not _carried(item):
		_note("on a step", item, null, highest - lowest)


## True when another prop is right under this one: a crate on a crate, a hedge in its box.
func _carried(item: Dictionary) -> bool:
	for other in _items:
		if not is_same(other, item) and other.high > item.low - 0.25 and other.low < item.low and Vector2(other.center.x - item.center.x, other.center.z - item.center.z).length() < maxf(other.half.x, other.half.z) + 0.3:
			return true
	return false


func _against_city(item: Dictionary) -> void:
	var half: Vector3 = item.half
	# The lowest part is left out, so standing on the ground or against a curb does not count.
	var rise: float = item.high - item.low
	var low: float = item.low + minf(0.25, rise * 0.3)
	var top: float = item.high - minf(0.06, rise * 0.1)
	for shrink: float in ([0.5] if item.kind in LEANED else [0.5, 0.82]):
		if item.stand[5]:
			# From the highest ground under it upward: skirts lie on the soil and a slope runs through them.
			for corner: Vector3 in [Vector3.ZERO, Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
				var h := _floor(item.center + Basis(Vector3.UP, item.yaw) * (corner * half * shrink), item.high + 0.3)
				if not is_nan(h) and h < item.high:
					low = maxf(low, h + 0.25)
		if top - low < 0.05:
			return
		var shape := BoxShape3D.new()
		shape.size = Vector3(maxf(half.x * 2.0 * shrink, 0.04), top - low, maxf(half.z * 2.0 * shrink, 0.04))
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		query.collision_mask = DRAWN
		query.exclude = item.skip
		query.transform = Transform3D(Basis(Vector3.UP, item.yaw), Vector3(item.center.x, (low + top) * 0.5, item.center.z))
		var hits := _space.intersect_shape(query, 1)
		if not hits.is_empty():
			_note("deep in the city" if shrink < 0.6 else "touches the city", item, null, 1.0 - shrink, hits[0].collider.name)
			return


func _against_each_other() -> void:
	var grid := {}
	for i in _items.size():
		var c: Vector3 = _items[i].center
		var cell := Vector2i(floori(c.x / 8.0), floori(c.z / 8.0))
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(i)
	for cell: Vector2i in grid:
		for i: int in grid[cell]:
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					for j: int in grid.get(cell + Vector2i(dx, dz), []):
						if j > i:
							var depth := CityProps.overlap(_items[i].stand, _items[j].stand)
							if depth > 0.1:
								_note("inside each other", _items[i], _items[j], depth)


func _note(what: String, a: Dictionary, b: Variant, amount: float, against := "") -> void:
	_found.append({"what": what, "a": a, "b": b, "amount": amount, "against": against})


func _report() -> void:
	var groups := {}
	var lines := PackedStringArray()
	var hard := 0
	for f in _found:
		var kinds: Array = [f.a.kind] if f.b == null else [f.a.kind, f.b.kind]
		kinds.sort()
		var key: String = f.what + " | " + " + ".join(kinds)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(f)
		hard += int(f.what in HARD)
		lines.append("%s | %s | %.2f | %.1f, %.2f, %.1f | %s" % [f.what, " + ".join(kinds), f.amount, f.a.at.x, f.a.at.y, f.a.at.z, f.against])
	var file := FileAccess.open("res://artifacts/overlaps.txt", FileAccess.WRITE)
	file.store_string("\n".join(lines))
	var keys := groups.keys()
	keys.sort()
	for key: String in keys:
		var list: Array = groups[key]
		list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.amount > y.amount)
		var where := PackedStringArray()
		for f: Dictionary in list.slice(0, 3):
			where.append("(%.1f, %.1f) %.2f" % [f.a.at.x, f.a.at.z, f.amount])
		print("%-52s n=%-3d %s" % [key, list.size(), "  ".join(where)])
	print("audited props=%d found=%d hard=%d" % [_items.size(), _found.size(), hard])
