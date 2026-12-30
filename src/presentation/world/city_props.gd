class_name CityProps
extends RefCounted
## Repeated props as MultiMeshes, split in cells so culling and ranges work.

const FIELD := 44.0
const INK := Color("3b313d")

class Kind:
	var mesh: ArrayMesh
	var view_range: float
	var shadows: bool
	## Collision half extents; zero disables it.
	var solid := Vector3.ZERO
	var cells := {}

## Kinds of the first kit made. Later kits (every duel builds one) share those meshes and only place them anew.
static var _built := {}

## Never in anything's way: marks on the ground, growth that brushes past, things that hang or ride on another.
const SOFT: Array[String] = ["contact", "cover", "papers", "tuft", "ivy", "pendant", "hedge"]
## Slim posts with a wide head: only the post stands in the way.
const POSTS: Array[String] = ["lamp", "pole", "signal", "walk_light", "parasol"]

var kinds := {}
var _toon: Material
var _leaf: Material
## Where every solid prop stands, by cell of 8 m: [centre, half extents, yaw, bottom, top, is a plant].
var _stood := {}
## With `rolling`, service bots are neither drawn nor felt here: they keep their ground and are listed in `sweepers`,
## for whoever sends them round it.
var rolling := false
var sweepers: Array[Transform3D] = []


func _init() -> void:
	if not _built.is_empty():
		for id: String in _built:
			kinds[id] = _copy(_built[id])
		return
	_toon = CityMaterials.variant(CityMaterials.PROPS)
	_leaf = CityFlora.material()
	for i in 3:
		_tree("tree_%d" % i, CityFlora.round_tree(31 + i))
	_tree("tall_0", CityFlora.tall_tree(51))
	_tree("tall_1", CityFlora.tall_tree(52))
	_tree("pine_0", CityFlora.pine(61))
	_tree("pine_1", CityFlora.pine(64))
	_tree("blossom", CityFlora.blossom(71))
	# Hillside copies carry few leaves and cast nothing.
	for i in 2:
		_kind("hill_%d" % i, CityFlora.round_tree(41 + i, 7)[0], _leaf, 330, false)
	_kind("hill_2", CityFlora.tall_tree(55, 7)[0], _leaf, 330, false)
	_kind("charger", CityTech.charger(), _toon, 80, true, Vector3(0.3, 0.9, 0.3))
	_kind("bot", CityTech.service_bot(), _toon, 60, true, Vector3(0.4, 0.45, 0.4))
	_kind("emitter", CityTech.emitter(), _toon, 60, false, Vector3(0.24, 0.35, 0.24))
	var holo := ShaderMaterial.new()
	holo.shader = preload("res://src/presentation/world/hologram.gdshader")
	for i in 4:
		_kind("holo_%d" % i, CityTech.hologram(i), holo, 80, false)
	_kind("bush", CityFlora.bush(81), _leaf, 80, true, Vector3(0.45, 0.42, 0.45))
	_kind("tuft", CityFlora.tuft(), _leaf, 38, false)
	_kind("lamp", _lamp(), _toon, 130, true, Vector3(0.14, 2, 0.14))
	_kind("bench", _bench(), _toon, 70, false, Vector3(0.9, 0.45, 0.3))
	_kind("planter", _planter(), _toon, 80, false, Vector3(0.75, 0.4, 0.35))
	_kind("vending", _vending(), _toon, 90, true, Vector3(0.55, 0.95, 0.4))
	_kind("bike", _bike(), _toon, 55, false, Vector3(0.24, 0.50, 0.74))
	_kind("pots", _pots(), _toon, 50, false, Vector3(0.55, 0.32, 0.28))
	_kind("pendant", CityTech.pendant(), _toon, 70, false)
	_kind("crate", _crate(), _toon, 70, true, Vector3(0.5, 0.5, 0.5))
	_kind("barrel", _barrel(), _toon, 70, false, Vector3(0.35, 0.5, 0.35))
	_kind("bollard", _bollard(), _toon, 60, false, Vector3(0.22, 0.34, 0.22))
	_kind("post", _mail(), _toon, 60, false, Vector3(0.3, 0.7, 0.3))
	_kind("pole", _pole(), _toon, 170, true, Vector3(0.18, 4, 0.18))
	_kind("boat", CityBoats.fishing_boat(), _toon, 260, true)
	_kind("punt", CityBoats.rowboat(), _toon, 120, false)
	# Names starting with "boat" are mirrored in the water; rigging is too thin to be worth it.
	_kind("boat_skiff", CityBoats.skiff(), _toon, 200, true)
	_kind("boat_sail", CityBoats.sailing_boat(), _toon, 260, true)
	_kind("rig_boat", CityBoats.fishing_rig(), _toon, 40, false)
	_kind("rig_skiff", CityBoats.skiff_rig(), _toon, 30, false)
	_kind("rig_sail", CityBoats.sailing_rig(), _toon, 40, false)
	_kind("rig_punt", CityBoats.rowboat_rig(), _toon, 20, false)
	_kind("net_pile", CityBoats.net_pile(), _toon, 70, true, Vector3(0.95, 0.35, 0.7))
	_kind("traps", CityBoats.trap_stack(), _toon, 70, true, Vector3(0.85, 0.65, 0.5))
	_kind("buoys", CityBoats.buoys(), _toon, 60, false, Vector3(0.62, 0.4, 0.5))
	_kind("ring_post", CityBoats.ring_post(), _toon, 70, false, Vector3(0.3, 1.0, 0.16))
	_kind("fish_crates", CityBoats.fish_crates(), _toon, 60, false, Vector3(0.62, 0.42, 0.52))
	_kind("hand_cart", CityBoats.hand_cart(), _toon, 70, true, Vector3(0.6, 0.5, 0.85))
	_kind("dinghy", CityBoats.upturned_dinghy(), _toon, 80, true, Vector3(0.7, 0.5, 1.55))
	_kind("anchor", CityBoats.anchor_stone(), _toon, 80, true, Vector3(0.65, 0.9, 0.4))
	_kind("drying_rack", CityBoats.drying_rack(), _toon, 70, true, Vector3(1.3, 0.95, 0.4))
	_kind("rope_coil", CityBoats.rope_coil(), _toon, 50, false, Vector3(0.4, 0.13, 0.4))
	_kind("parasol", _parasol(), _toon, 110, true, Vector3(0.6, 0.4, 0.6))
	_kind("stone_lamp", _stone_lamp(), _toon, 110, true, Vector3(0.35, 0.9, 0.35))
	_kind("board", _board(), _toon, 50, false, Vector3(0.32, 0.48, 0.22))
	_kind("hedge_box", _hedge_box(), _toon, 90, false, Vector3(1.25, 0.45, 0.48))
	_kind("hedge", CityFlora.hedge(91), _leaf, 90, true)
	_kind("ivy", CityFlora.ivy(95), _leaf, 80, false)
	for n in CityFlora.CREEPERS.size():
		_kind("creeper_%d" % n, CityFlora.creeper(120 + n, CityFlora.CREEPERS[n]), _leaf, 80, false)
	_kind("tiers", _tiers(), _toon, 90, true, Vector3(1.6, 0.45, 0.85))
	_kind("kiosk", _kiosk(), _toon, 110, true, Vector3(1.25, 1.35, 0.85))
	_kind("bins", _bins(), _toon, 60, false, Vector3(0.6, 0.5, 0.3))
	_kind("signal", _signal(), _toon, 110, true, Vector3(0.13, 2.5, 0.13))
	_kind("walk_light", _walk_light(), _toon, 80, true, Vector3(0.12, 1.4, 0.12))
	_kind("shed", _shed(), _toon, 70, true, Vector3(1.05, 1.0, 0.7))
	_kind("laundry", _laundry(), _toon, 60, true, Vector3(1.32, 0.95, 0.20))
	_kind("bed", _bed(), _toon, 60, false, Vector3(1.0, 0.25, 0.55))
	var spot := CityMesh.new()
	spot.contact(Vector3.ZERO, 1.0, 1.0)
	_kind("contact", spot.shadow, CityMaterials.shade(), 50, false)
	for id: String in kinds:
		_built[id] = _copy(kinds[id])


## The same kind with nothing placed yet.
static func _copy(from: Kind) -> Kind:
	var out := Kind.new()
	out.mesh = from.mesh
	out.view_range = from.view_range
	out.shadows = from.shadows
	out.solid = from.solid
	return out


## The part of a kind that other things keep out of, in its own frame; of no size when it has none.
static func footprint(kind: String) -> AABB:
	if kind in SOFT or kind.begins_with("holo_") or kind.begins_with("hill_") or kind.begins_with("rig_") or kind.begins_with("creeper_") or _built.has(kind + "_trunk"):
		return AABB()
	var box: AABB = _built[kind].mesh.get_aabb()
	if kind.ends_with("_trunk") or kind in POSTS:
		return AABB(Vector3(-0.17, box.position.y, -0.17), Vector3(0.34, minf(box.size.y, 2.4), 0.34))
	return box


## Where a prop of that kind stands when put there, as `_stood` keeps it; empty when it is never in the way.
static func stand(kind: String, at: Vector3, yaw: float, scale: float) -> Array:
	var box := footprint(kind)
	if box.size == Vector3.ZERO:
		return []
	var centre := at + Basis(Vector3.UP, yaw) * (box.get_center() * scale)
	return [Vector2(centre.x, centre.z), Vector2(box.size.x, box.size.z) * scale * 0.5, yaw, at.y + box.position.y * scale, at.y + box.end.y * scale,
		kind.ends_with("_trunk") or kind == "bush"]


## How far two stands reach into each other, in metres; zero when they are apart or one is above the other.
static func overlap(a: Array, b: Array) -> float:
	var rise := minf(a[4], b[4]) - maxf(a[3], b[3])
	if rise < 0.12 or (a[5] and b[5]):
		return 0.0
	var least := rise
	var between: Vector2 = b[0] - a[0]
	for yaw: float in [a[2], b[2]]:
		for axis: Vector2 in [Vector2(cos(yaw), -sin(yaw)), Vector2(sin(yaw), cos(yaw))]:
			var reach := 0.0
			for box: Array in [a, b]:
				var x: Vector2 = Vector2(cos(box[2]), -sin(box[2])) * box[1].x * 0.9
				var z: Vector2 = Vector2(sin(box[2]), cos(box[2])) * box[1].y * 0.9
				reach += absf(x.dot(axis)) + absf(z.dot(axis))
			var gap := reach - absf(between.dot(axis))
			if gap <= 0.0:
				return 0.0
			least = minf(least, gap)
	return least


## True when a prop put there would stand inside one that is already placed.
func crowds(kind: String, at: Vector3, yaw := 0.0, scale := 1.0) -> bool:
	var mine := stand(kind, at, yaw, scale)
	return not mine.is_empty() and _crowded(mine)


## Notes where street kit stands that is no prop of its own: the middle of its box on the ground, half its size,
## its heading and the heights it spans.
func hold(centre: Vector2, half: Vector2, yaw: float, low: float, high: float) -> void:
	var key := Vector2i(floori(centre.x / 8.0), floori(centre.y / 8.0))
	if not _stood.has(key):
		_stood[key] = []
	_stood[key].append([centre, half, yaw, low, high, false])


## True when a box put there would stand inside a prop, see `hold`.
func crowds_box(centre: Vector2, half: Vector2, yaw: float, low: float, high: float) -> bool:
	return _crowded([centre, half, yaw, low, high, false])


## True when a round body of that girth, standing at `at`, would touch a prop. Stricter than `crowds_box`, which
## lets street kit lean a hand into its neighbour: a person may not. The prop that stands at `but` is passed over.
func touches(at: Vector3, girth: float, tall := 1.2, but := Vector3.INF) -> bool:
	var cell := Vector2i(floori(at.x / 8.0), floori(at.z / 8.0))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for other: Array in _stood.get(cell + Vector2i(dx, dz), []):
				if other[3] > at.y + tall or other[4] < at.y + 0.2 or (other[0] as Vector2).distance_squared_to(Vector2(but.x, but.z)) < 0.04:
					continue
				var to: Vector2 = (Vector2(at.x, at.z) - (other[0] as Vector2)).rotated(other[2])
				var half: Vector2 = other[1]
				if absf(to.x) < half.x + girth and absf(to.y) < half.y + girth:
					return true
	return false


func _crowded(mine: Array) -> bool:
	var cell := Vector2i(floori(mine[0].x / 8.0), floori(mine[0].y / 8.0))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for other: Array in _stood.get(cell + Vector2i(dx, dz), []):
				if overlap(mine, other) > 0.1:
					return true
	return false


## Every prop that stands over the ground, for whatever flies: x, z, how far it reaches from there, and its top.
func stands() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for id: String in kinds:
		var k: Kind = kinds[id]
		var box := k.mesh.get_aabb()
		if box.end.y < 0.45:
			continue
		var reach := maxf(box.size.x, box.size.z) * 0.5
		for cell: Vector2i in k.cells:
			for t: Transform3D in k.cells[cell][0]:
				var s := t.basis.get_scale().x
				var c := t * box.get_center()
				out.append_array([c.x, c.z, reach * s, t.origin.y + box.end.y * s])
	for t in sweepers: # flown round where they are at home
		var box: AABB = kinds["bot"].mesh.get_aabb()
		var c := t * box.get_center()
		out.append_array([c.x, c.z, maxf(box.size.x, box.size.z) * 0.5, t.origin.y + box.end.y])
	return out


func put(kind: String, at: Vector3, yaw := 0.0, scale := 1.0, tint := Color.WHITE) -> void:
	var cell := Vector2i(floori(at.x / FIELD), floori(at.z / FIELD))
	var k: Kind = kinds[kind]
	var mine := stand(kind, at, yaw, scale)
	if not mine.is_empty():
		var key := Vector2i(floori(mine[0].x / 8.0), floori(mine[0].y / 8.0))
		if not _stood.has(key):
			_stood[key] = []
		_stood[key].append(mine)
	if rolling and kind == "bot":
		sweepers.append(Transform3D(Basis(Vector3.UP, yaw), at))
		return
	if k.solid != Vector3.ZERO:
		_ground(at + Vector3(0, 0.045, 0), yaw, k.solid * scale)
	if not k.cells.has(cell):
		k.cells[cell] = [[], []]
	k.cells[cell][0].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), at))
	k.cells[cell][1].append(tint.srgb_to_linear())


## Soft shade that follows the footprint, so long furniture does not float on a round spot.
func _ground(at: Vector3, yaw: float, half: Vector3) -> void:
	var cell := Vector2i(floori(at.x / FIELD), floori(at.z / FIELD))
	var k: Kind = kinds["contact"]
	if not k.cells.has(cell):
		k.cells[cell] = [[], []]
	k.cells[cell][0].append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(half.x * 1.45 + 0.3, 1.0, half.z * 1.45 + 0.3)), at))
	k.cells[cell][1].append(Color.WHITE)


func tree(kind: String, at: Vector3, yaw: float, scale: float, tint := Color.WHITE) -> void:
	put(kind, at, yaw, scale, tint)
	put(kind + "_trunk", at, yaw, scale)


## Pulls up the bushes that furniture was later stood in: beds are planted before the benches and sheds arrive.
func weed() -> void:
	var bushes: Kind = kinds["bush"]
	var shades: Kind = kinds["contact"]
	for cell: Vector2i in bushes.cells:
		var kept := [[], []]
		for i in bushes.cells[cell][0].size():
			var t: Transform3D = bushes.cells[cell][0][i]
			var mine := stand("bush", t.origin, t.basis.get_euler().y, t.basis.get_scale().x)
			var key := Vector2i(floori(mine[0].x / 8.0), floori(mine[0].y / 8.0))
			var smothered := false
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					for other: Array in _stood.get(key + Vector2i(dx, dz), []):
						if not other[5] and overlap(mine, other) > 0.1:
							smothered = true
			if not smothered:
				kept[0].append(t)
				kept[1].append(bushes.cells[cell][1][i])
				continue
			var shade: Array = shades.cells.get(cell, [[], []])
			for n in shade[0].size():
				if (shade[0][n] as Transform3D).origin.distance_to(t.origin + Vector3(0, 0.045, 0)) < 0.01:
					shade[0].remove_at(n)
					shade[1].remove_at(n)
					break
		bushes.cells[cell] = kept


func flush(parent: Node3D, body: StaticBody3D) -> void:
	weed()
	for id: String in kinds:
		var k: Kind = kinds[id]
		var shape: BoxShape3D
		if k.solid != Vector3.ZERO:
			shape = BoxShape3D.new()
			shape.size = k.solid * 2.0
		for cell: Vector2i in k.cells:
			var items: Array = k.cells[cell][0]
			var tints: Array = k.cells[cell][1]
			var origin := Vector3((cell.x + 0.5) * FIELD, 0, (cell.y + 0.5) * FIELD)
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.use_colors = true
			many.mesh = k.mesh
			many.instance_count = items.size()
			for i in items.size():
				var t: Transform3D = items[i]
				if shape:
					var owner := CollisionShape3D.new()
					var s := t.basis.get_scale().x
					if absf(s - 1.0) > 0.02:
						var scaled := BoxShape3D.new()
						scaled.size = k.solid * 2.0 * s
						owner.shape = scaled
					else:
						owner.shape = shape
					owner.transform = Transform3D(t.basis.orthonormalized(), t.origin + Vector3(0, k.solid.y * s, 0))
					body.add_child(owner)
				many.set_instance_transform(i, t.translated(-origin))
				many.set_instance_color(i, tints[i])
			var node := MultiMeshInstance3D.new()
			node.name = "%s_%d_%d" % [id, cell.x, cell.y]
			node.multimesh = many
			node.position = origin
			node.visibility_range_end = k.view_range + FIELD * 0.7
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k.shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)


func _kind(id: String, k: CityMesh, material: Material, view_range: float, shadows: bool, solid := Vector3.ZERO) -> void:
	var out := Kind.new()
	# Each prop is painted by a material that knows only the surfaces it carries.
	out.mesh = k.to_mesh(CityMaterials.fitted(k.kinds(), CityMaterials.PROPS) if material == _toon else material)
	out.view_range = view_range
	out.shadows = shadows
	out.solid = solid
	kinds[id] = out


func _tree(id: String, parts: Array[CityMesh]) -> void:
	_kind(id, parts[0], _leaf, 330, true)
	_kind(id + "_trunk", parts[1], _toon, 130, true, Vector3(0.28, 1.5, 0.28))


func _lamp() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var brass := Color("d9a854")
	k.cylinder(t, 0.24, 0.23, 0.09, 10, INK)
	k.cylinder(t.translated(Vector3(0, 0.09, 0)), 0.19, 0.1, 0.45, 10, INK)
	k.cylinder(t.translated(Vector3(0, 0.5, 0)), 0.07, 0.055, 3.1, 8, INK, false)
	for y: float in [0.52, 1.3, 2.95]:
		k.cylinder(t.translated(Vector3(0, y, 0)), 0.1, 0.1, 0.08 if y != 1.3 else 0.13, 8, brass)
	for s: float in [-1.0, 1.0]:
		k.strut(Vector3(0, 3.35, 0), Vector3(s * 0.55, 3.65, 0), 0.06, 0.06, INK)
		k.box(t, s * 0.55, 3.55, 0, 0.05, 0.12, 0.05, INK)
		k.cylinder(t.translated(Vector3(s * 0.55, 2.99, 0)), 0.09, 0.15, 0.07, 8, INK, false)
		k.under(t.translated(Vector3(s * 0.55, 2.99, 0)), 0.09, INK, 8)
		k.cylinder(t.translated(Vector3(s * 0.55, 3.05, 0)), 0.14, 0.2, 0.42, 8, Color("ffe9a8"), false, Color("fffbe8"))
		k.cylinder(t.translated(Vector3(s * 0.55, 3.46, 0)), 0.28, 0.06, 0.16, 8, Color("2f8086"))
		k.under(t.translated(Vector3(s * 0.55, 3.46, 0)), 0.28, Color("2f8086"), 8)
	k.bead(Vector3(0, 3.7, 0), 0.11, brass, true)
	return k


func _bench() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	for i in 4:
		k.box(t, 0, 0.37, -0.22 + i * 0.14, 1.8, 0.05, 0.12, Color("b97a4c") if i % 2 else Color("c98a58"))
	for i in 3:
		k.box(t, 0, 0.53 + i * 0.15, 0.27 + i * 0.03, 1.8, 0.11, 0.05, Color("b97a4c") if i % 2 else Color("c98a58"))
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.75, 0, -0.16, 0.07, 0.37, 0.07, INK)
		k.box(t, s * 0.75, 0, 0.24, 0.07, 0.91, 0.07, INK)
		k.box(t, s * 0.75, 0.31, 0.03, 0.07, 0.06, 0.46, INK)
		k.box(t, s * 0.82, 0.59, 0.0, 0.07, 0.05, 0.44, INK)
		k.box(t, s * 0.82, 0.42, -0.19, 0.05, 0.19, 0.05, INK)
		k.box(t, s * 0.75, 0, 0.04, 0.15, 0.035, 0.6, INK)
	# Maker's plate on the back rest.
	k.box(t, 0, 0.85, 0.3, 0.22, 0.06, 0.02, Color("d9a854"))
	return k


func _planter() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	for i in 3:
		k.box(t, 0, 0.04 + i * 0.135, 0, 1.5 - (i % 2) * 0.02, 0.125, 0.65 - (i % 2) * 0.02, [Color("b8764c"), Color("ad6e47"), Color("bf7f54")][i])
	for x: float in [-0.7, 0.0, 0.7]:
		k.box(t, x, 0, 0, 0.09, 0.45, 0.7, Color("8a5a3c"))
	for s: float in [-1.0, 1.0]:
		k.box(t, 0, 0.44, s * 0.34, 1.62, 0.07, 0.1, Color("d49a68"))
		k.box(t, s * 0.76, 0.44, 0, 0.1, 0.07, 0.6, Color("d49a68"))
	k.box(t, 0, 0.36, 0, 1.44, 0.08, 0.6, Color("5a4038"))
	for i in 9:
		var at := Vector3(-0.6 + (i % 5) * 0.3 if i < 5 else -0.45 + (i - 5) * 0.3, 0.42, -0.13 if i < 5 else 0.14)
		greens(k, t.translated(at) * Transform3D(Basis(Vector3.UP, i * 1.3), Vector3.ZERO), 0.27, 13, i % 5)
	return k


## Drinks cabinet shaped like a wind-up radio, key on its side.
func _vending() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var shell := Color("f1efe6")
	var teal := Color("2f9fa8")
	var steel := Color("8f98a2")
	# Arched shell; its front half is a frame of separate pieces, which leaves a real case for the drinks.
	var arch: Array[Vector2] = [Vector2(-0.525, 1.7), Vector2(-0.5, 1.8), Vector2(-0.43, 1.88), Vector2(-0.32, 1.93), Vector2(0.32, 1.93), Vector2(0.43, 1.88), Vector2(0.5, 1.8), Vector2(0.525, 1.7)]
	var back := PackedVector2Array([Vector2(-0.525, 0.12)])
	back.append_array(PackedVector2Array(arch))
	back.append(Vector2(0.525, 0.12))
	var brow := PackedVector2Array([Vector2(-0.525, 1.55)])
	brow.append_array(PackedVector2Array(arch))
	brow.append(Vector2(0.525, 1.55))
	# This frame lays the outline across the front: its x runs towards -Z.
	var across := _face(PI / 2)
	k.kind = CityMesh.METAL
	_extrude(k, across, back, -0.375, 0.2, shell)
	_extrude(k, across, brow, 0.2, 0.375, shell, true)
	k.box(t, -0.485, 0.12, -0.2875, 0.08, 1.43, 0.175, shell)
	k.box(t, 0.4, 0.12, -0.2875, 0.25, 1.43, 0.175, shell)
	k.box(t, -0.085, 0.12, -0.2875, 0.72, 0.68, 0.175, shell)
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0.05, 0.02, 0.96, 0.09, 0.62, INK)
	for x: float in [-0.44, 0.44]:
		for z: float in [-0.29, 0.29]:
			k.cylinder(t.translated(Vector3(x, 0, z)), 0.06, 0.04, 0.12, 6, INK, false)
	# Visor with a lamp under it, and the maker's gear between two bars of light.
	k.beam(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.54, -0.41)), Vector3(1.0, 0.035, 0.12), teal)
	k.trim_box(t, 0, 1.6, -0.385, 0.9, 0.2, 0.025, teal)
	for i in 3:
		_plate(k, t * Transform3D(Basis(Vector3.BACK, PI * i / 3), Vector3(0, 1.7, -0.402)), 0, -0.022, 0, 0.19, 0.044, Color("d9a854"))
		_ink_last(k, 0, 0)
	_disc(k, Vector3(0, 1.7, -0.408), 0.072, Color("d9a854"))
	_disc(k, Vector3(0, 1.7, -0.414), 0.034, teal)
	k.kind = CityMesh.NEON
	for s: float in [-1.0, 1.0]:
		k.trim_box(t, s * 0.28, 1.67, -0.405, 0.26, 0.06, 0.02, Color("d8fbff"))
	k.trim_box(t, -0.085, 1.5, -0.32, 0.66, 0.04, 0.05, Color("d8fbff"))
	k.kind = CityMesh.PAINT
	k.quad(Vector3(0.275, 0.8, -0.205), Vector3(-0.445, 0.8, -0.205), Vector3(-0.445, 1.55, -0.205), Vector3(0.275, 1.55, -0.205), Color("473b49"))
	# Three shelves: cans, bottles and cartons, each over its price tag.
	var cans: Array[Color] = [Color("e2543b"), Color("f2b33d"), teal, Color("6fae58"), Color("f58f6c"), Color("fff6e2")]
	for r in 3:
		var y := 0.82 + r * 0.24
		k.trim_box(t, -0.085, y - 0.02, -0.29, 0.72, 0.025, 0.16, Color("cfd6e0"))
		for i in 5:
			var at := t.translated(Vector3(-0.365 + i * 0.14, y, -0.285))
			var col := cans[(i + r * 2) % 6]
			if r == 0:
				_half_round(k, at, 0.0, 0.14, 0.045, 0.045, col)
				_half_round(k, at, 0.14, 0.02, 0.045, 0.03, Color("cfd6e0"))
			elif r == 1:
				_half_round(k, at, 0.0, 0.11, 0.045, 0.045, col)
				_half_round(k, at, 0.11, 0.05, 0.045, 0.018, CityMesh.shade(col, 0.2))
				_half_round(k, at, 0.16, 0.03, 0.025, 0.025, cans[(i + 2) % 6])
			else:
				_plate(k, at, 0, 0, -0.04, 0.085, 0.1, col)
				for s: float in [-1.0, 1.0]:
					_plate(k, at * _face(-s * PI / 2), 0, 0, -0.0425, 0.08, 0.1, CityMesh.shade(col, -0.15))
				k.quad(at * Vector3(0.0425, 0.1, -0.04), at * Vector3(-0.0425, 0.1, -0.04), at * Vector3(-0.0425, 0.15, 0), at * Vector3(0.0425, 0.15, 0), CityMesh.shade(col, 0.25))
			k.quad(at * Vector3(0.04, -0.055, -0.092), at * Vector3(-0.04, -0.055, -0.092), at * Vector3(-0.04, -0.01, -0.092), at * Vector3(0.04, -0.01, -0.092), Color("fff6e2") if i % 3 else Color("ffc94a"))
	for s: float in [-1.0, 1.0]:
		k.trim_box(t, -0.085 + s * 0.375, 0.77, -0.385, 0.045, 0.79, 0.03, teal)
	k.trim_box(t, -0.085, 0.745, -0.39, 0.795, 0.05, 0.04, teal)
	# Coin column: display, choice buttons, coin slot with its lever, and the cup for the change.
	k.kind = CityMesh.METAL
	k.trim_box(t, 0.405, 0.8, -0.385, 0.17, 0.72, 0.025, steel)
	k.kind = CityMesh.NEON
	k.trim_box(t, 0.405, 1.41, -0.405, 0.12, 0.06, 0.02, Color("8ff0dc"))
	k.kind = CityMesh.PAINT
	for i in 6:
		k.trim_box(t, 0.375 + (i % 2) * 0.06, 1.32 - (i / 2) * 0.06, -0.405, 0.045, 0.04, 0.02, cans[i])
	k.cylinder(t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0.405, 1.1, -0.395)), 0.055, 0.05, 0.025, 8, Color("d9a854"))
	k.trim_box(t, 0.405, 1.065, -0.422, 0.014, 0.07, 0.006, INK)
	k.beam(t * Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0.405, 0.98, -0.415)), Vector3(0.1, 0.03, 0.04), INK)
	k.trim_box(t, 0.405, 0.83, -0.4, 0.12, 0.09, 0.015, INK)
	k.beam(t * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.405, 0.845, -0.42)), Vector3(0.13, 0.06, 0.02), Color("cfd6e0"))
	# Delivery hatch: hood, dark mouth with a can waiting, flap pushed half open. Kick plate below.
	k.trim_box(t, -0.085, 0.3, -0.385, 0.62, 0.27, 0.025, steel)
	k.trim_box(t, -0.085, 0.33, -0.395, 0.54, 0.2, 0.025, Color("16121a"))
	k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.09, 0.37, -0.42)), 0.036, 0.036, 0.13, 6, Color("e2543b"))
	k.beam(t * Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(-0.085, 0.485, -0.445)), Vector3(0.54, 0.13, 0.02), Color("cfd6e0"))
	k.trim_box(t, -0.085, 0.55, -0.41, 0.66, 0.045, 0.07, teal)
	k.trim_box(t, 0, 0.13, -0.385, 0.98, 0.1, 0.02, steel)
	k.trim_box(t, 0.4, 0.42, -0.385, 0.06, 0.09, 0.03, Color("d9a854"))
	# Sides: louvres low down, a festival sticker on the left and the key that keeps it running on the right.
	for s: float in [-1.0, 1.0]:
		for i in 4:
			k.trim_box(_face(-s * PI / 2), s * 0.09, 0.3 + i * 0.075, -0.54, 0.38, 0.04, 0.03, steel)
	var left := _face(PI / 2, Vector3(-0.532, 1.22, -0.02))
	_disc(k, left.origin, 0.17, Color("f58f6c"), PI / 2)
	_key_mark(k, left * Transform3D(Basis(Vector3.BACK, 0.3), Vector3(0, 0, -0.006)), 0.22, Color("fff6e2"))
	k.cylinder(t * Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0.52, 1.2, 0.1)), 0.13, 0.1, 0.04, 10, steel)
	_key(k, t * Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0.5, 1.2, 0.1)), 0.5, Color("d9a854"))
	# Back: cooling grille and the feed cable.
	var rear := _face(PI)
	k.trim_box(rear, 0, 0.3, -0.385, 0.8, 0.62, 0.02, steel)
	for i in 5:
		k.trim_box(rear, 0, 0.36 + i * 0.11, -0.4, 0.7, 0.05, 0.03, INK)
	k.trim_box(rear, 0.3, 0.92, -0.39, 0.05, 0.7, 0.04, INK)
	return k


func _bike() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var frame := Color("3f9fb0")
	var steel := Color("c5ced6")
	for z: float in [-0.52, 0.52]:
		var hub := Vector3(0, 0.34, z)
		_hoop_flat(k, hub, 0.285, 0.34, 0.045, 18, INK)
		_hoop_flat(k, hub, 0.262, 0.29, 0.03, 12, steel)
		for i in 3:
			var d := Vector3(0, sin(PI * i / 3 + 0.3), cos(PI * i / 3 + 0.3)) * 0.27
			var w := Vector3(0, d.z, -d.y) * 0.025
			k.quad(hub - d - w, hub - d + w, hub + d + w, hub + d - w, steel)
			k.quad(hub + d - w, hub + d + w, hub - d + w, hub - d - w, steel)
		k.box(t, 0, 0.31, z, 0.1, 0.06, 0.06, steel)
		# Mudguard over the upper back of the wheel.
		for i in 5:
			var a := 0.35 + i * 0.4
			var b := a + 0.42
			k.strut(hub + Vector3(0, sin(a), cos(a)) * 0.385, hub + Vector3(0, sin(b), cos(b)) * 0.385, 0.085, 0.018, frame, Vector3.RIGHT.cross(Vector3(0, sin(a), cos(a))))
	k.strut(Vector3(0, 0.34, 0.52), Vector3(0, 0.32, 0.04), 0.045, 0.045, frame)
	k.strut(Vector3(0, 0.34, 0.52), Vector3(0, 0.7, 0.19), 0.035, 0.035, frame)
	k.strut(Vector3(0, 0.32, 0.04), Vector3(0, 0.82, 0.22), 0.05, 0.05, frame)
	k.strut(Vector3(0, 0.32, 0.04), Vector3(0, 0.74, -0.38), 0.06, 0.06, frame)
	k.strut(Vector3(0, 0.66, 0.17), Vector3(0, 0.82, -0.4), 0.045, 0.045, frame)
	k.strut(Vector3(0, 0.34, -0.52), Vector3(0, 1.0, -0.35), 0.05, 0.05, frame)
	# Chain case, crank and pedals.
	k.beam(Transform3D(Basis(), Vector3(0.05, 0.33, 0.27)), Vector3(0.03, 0.11, 0.56), CityMesh.shade(frame, 0.18))
	k.strut(Vector3(0.09, 0.32, 0.04), Vector3(0.09, 0.18, -0.06), 0.03, 0.03, steel)
	k.strut(Vector3(-0.06, 0.32, 0.04), Vector3(-0.06, 0.46, 0.14), 0.03, 0.03, steel)
	k.box(t, 0.14, 0.16, -0.06, 0.11, 0.03, 0.08, INK)
	k.box(t, -0.11, 0.45, 0.14, 0.11, 0.03, 0.08, INK)
	# Swept bars with cork grips, sprung saddle, bell and lamp.
	for s: float in [-1.0, 1.0]:
		k.strut(Vector3(0, 1.0, -0.36), Vector3(s * 0.24, 1.05, -0.32), 0.03, 0.03, steel)
		k.strut(Vector3(s * 0.23, 1.05, -0.33), Vector3(s * 0.27, 1.02, -0.17), 0.045, 0.045, Color("8a5a3c"))
	k.box(t, 0, 0.82, 0.3, 0.2, 0.07, 0.17, Color("8a5a3c"))
	k.box(t, 0, 0.83, 0.15, 0.08, 0.05, 0.18, Color("8a5a3c"))
	k.bead(Vector3(0.1, 1.07, -0.34), 0.035, Color("d9a854"), true)
	k.box(t, 0, 0.66, 0.74, 0.06, 0.06, 0.04, Color("e2543b"))
	# Wicker basket: flared body with a rim, a band and a loaf inside.
	var wicker := Color("d9ae74")
	var basket := t * Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 0.74, -0.62))
	k.cylinder(basket, 0.17, 0.235, 0.24, 4, CityMesh.shade(wicker, -0.12), true, wicker)
	k.cylinder(basket.translated_local(Vector3(0, 0.1, 0)), 0.206, 0.214, 0.03, 4, Color("9a6a42"), false)
	k.cylinder(basket.translated_local(Vector3(0, 0.22, 0)), 0.245, 0.245, 0.035, 4, Color("9a6a42"), false)
	k.box(t, 0, 0.71, -0.62, 0.2, 0.03, 0.2, steel)
	k.box(t, 0, 0.7, 0.55, 0.16, 0.025, 0.34, steel)
	return k


## Flat ring in the plane of a wheel: tread and both faces, no hidden inner side.
func _hoop_flat(k: CityMesh, c: Vector3, inner: float, outer: float, width: float, steps: int, col: Color) -> void:
	var w := Vector3(width * 0.5, 0, 0)
	for i in steps:
		var a := Vector3(0, sin(TAU * i / steps), cos(TAU * i / steps))
		var b := Vector3(0, sin(TAU * (i + 1) / steps), cos(TAU * (i + 1) / steps))
		var tone: Array[Color] = [col, col, col, col]
		var right: Array[Vector3] = [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT]
		var left: Array[Vector3] = [Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT]
		k.quad_n([c + a * inner + w, c + b * inner + w, c + b * outer + w, c + a * outer + w], right, tone)
		k.quad_n([c + a * outer - w, c + b * outer - w, c + b * inner - w, c + a * inner - w], left, tone)
		k.quad_n([c + a * outer - w, c + a * outer + w, c + b * outer + w, c + b * outer - w], [a, a, b, b], tone)


## Clump of folded leaves `r` in reach; `bloom` 0 to 3 picks the flowers, more means none.
static func greens(k: CityMesh, t: Transform3D, r: float, n: int, bloom: int) -> void:
	k.add(CityFlora.sprig(n, bloom), t * Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3.ZERO))


func _pots() -> CityMesh:
	var k := CityMesh.new()
	var spots: Array[Vector4] = [Vector4(-0.42, 0.02, 0.34, 0), Vector4(0.05, 0.06, 0.24, 1), Vector4(0.42, -0.04, 0.28, 2)]
	for s in spots:
		var c: Color = [Color("c9694a"), Color("3f7f96"), Color("e8dcc4")][int(s.w)]
		var t := Transform3D(Basis(), Vector3(s.x, 0, s.y))
		k.cylinder(t, s.z * 0.62, s.z * 0.6, 0.03, 12, CityMesh.shade(c, -0.25))
		k.cylinder(t.translated(Vector3(0, 0.03, 0)), s.z * 0.48, s.z * 0.66, s.z * 0.9, 12, CityMesh.shade(c, -0.14), false, c)
		k.cylinder(t.translated(Vector3(0, 0.03 + s.z * 0.5, 0)), s.z * 0.592, s.z * 0.622, s.z * 0.14, 12, CityMesh.shade(c, 0.3 if s.w < 2 else -0.4), false)
		k.cylinder(t.translated(Vector3(0, 0.03 + s.z * 0.88, 0)), s.z * 0.74, s.z * 0.76, s.z * 0.2, 12, CityMesh.shade(c, 0.1), false)
		k.cylinder(t.translated(Vector3(0, s.z * 0.98, 0)), s.z * 0.7, s.z * 0.7, 0.02, 12, Color("5a4038"))
		greens(k, t.translated(Vector3(0, s.z * 1.02, 0)), s.z * 0.95, 18, 5 if s.w == 1 else int(s.w))
	return k


## Slatted cargo crate on two runners; the lid stays flat because crates get stacked.
func _crate() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var post := Color("9a6a42")
	var boards: Array[Color] = [Color("c99a63"), Color("d6ab74"), Color("bd8d58"), Color("c4ad8a")]
	k.kind = CityMesh.WOOD
	k.walls(t, 0, 0.08, 0, 0.88, 0.82, 0.88, Color("4b362b"), Color("5f4535"), CityMesh.WOOD)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.34, 0, 0, 0.14, 0.1, 0.98, post)
	for side in 4:
		var f := _face(side * PI / 2)
		for i in 3:
			# Only the face and the upper edge of a slat are ever seen.
			var y := 0.11 + i * 0.27
			var col := boards[(side * 2 + i * 3) % 4]
			k.quad(f * Vector3(0.46, y, -0.48), f * Vector3(-0.46, y, -0.48), f * Vector3(-0.46, y + 0.22, -0.48), f * Vector3(0.46, y + 0.22, -0.48), col)
			k.quad(f * Vector3(0.46, y + 0.22, -0.48), f * Vector3(-0.46, y + 0.22, -0.48), f * Vector3(-0.46, y + 0.22, -0.44), f * Vector3(0.46, y + 0.22, -0.44), CityMesh.shade(col, 0.15))
		k.box(f, 0.45, 0.09, -0.45, 0.14, 0.79, 0.14, post)
		if side % 2:
			k.quad(f * Vector3(0.13, 0.72, -0.485), f * Vector3(-0.13, 0.72, -0.485), f * Vector3(-0.13, 0.81, -0.485), f * Vector3(0.13, 0.81, -0.485), INK)
		else:
			k.strut(f * Vector3(-0.38, 0.14, -0.495), f * Vector3(0.38, 0.84, -0.495), 0.12, 0.04, post, Vector3.BACK)
	for i in 4:
		k.box(t, 0, 0.88, -0.39 + i * 0.26, 1.04, 0.09, 0.24, boards[(i * 3 + 1) % 4])
	k.kind = CityMesh.PAINT
	_key_mark(k, _face(PI / 2, Vector3(-0.487, 0.44, 0)), 0.34, Color("2f8086"))
	return k


## Cask of twelve staves, each a facet of its own with a seam to the next, under four hoops: boards in the
## head, a bung in it and a plug in the belly, and the cooper's label on the front.
func _barrel() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var girth: Array[Vector2] = [Vector2(0.0, 0.29), Vector2(0.26, 0.355), Vector2(0.5, 0.375), Vector2(0.74, 0.355), Vector2(1.0, 0.29)]
	var foot := Color("a5673f")
	var head := Color("c98a58")
	for i in 12:
		var da := Vector3(cos(TAU * i / 12), 0, sin(TAU * i / 12))
		var db := Vector3(cos(TAU * (i + 1) / 12), 0, sin(TAU * (i + 1) / 12))
		var out := (da + db).normalized()
		# No two staves took the stain alike.
		var stain: float = [0.0, -0.09, 0.05, -0.04][(i * 5) % 4]
		for n in 4:
			var low := girth[n]
			var high := girth[n + 1]
			var normal := (out + Vector3.UP * (low.y - high.y) / (high.x - low.x)).normalized()
			var c0 := CityMesh.shade(foot.lerp(head, low.x), stain)
			var c1 := CityMesh.shade(foot.lerp(head, high.x), stain)
			k.quad_n([db * low.y + Vector3.UP * low.x, da * low.y + Vector3.UP * low.x, da * high.y + Vector3.UP * high.x, db * high.y + Vector3.UP * high.x],
				[normal, normal, normal, normal], [c0, c0, c1, c1], Vector2(0.19, 0))
		k.tri(Vector3(0, 1.0, 0), db * 0.29 + Vector3.UP, da * 0.29 + Vector3.UP, Color("8a5a3c"))
	for y: Vector2 in [Vector2(0.06, 0.32), Vector2(0.28, 0.375), Vector2(0.65, 0.375), Vector2(0.88, 0.335)]:
		k.cylinder(t.translated(Vector3(0, y.x, 0)), y.y, y.y, 0.06, 12, INK, false)
	k.cylinder(t.translated(Vector3(0, 1.0, 0)), 0.24, 0.24, 0.015, 12, Color("9a6a42"), true, Color("b07a4e"))
	k.kind = CityMesh.PLAIN
	for z: float in [-0.085, 0.085]:
		k.quad(Vector3(0.22, 1.017, z - 0.006), Vector3(0.22, 1.017, z + 0.006), Vector3(-0.22, 1.017, z + 0.006), Vector3(-0.22, 1.017, z - 0.006), Color("6a4632"))
	k.kind = CityMesh.PAINT
	k.box(t, 0.08, 1.01, -0.08, 0.07, 0.03, 0.07, Color("d9a854"))
	# The plug sits in the middle of a stave, half way up.
	var plug := Transform3D(Basis(Vector3.UP, -PI / 4 - PI / 2), Vector3(cos(PI / 4), 0, sin(PI / 4)) * 0.352 + Vector3(0, 0.5, 0))
	k.trim_box(plug, 0, -0.045, -0.01, 0.09, 0.09, 0.02, Color("6a4632"))
	k.trim_box(plug, 0, -0.025, -0.018, 0.05, 0.05, 0.016, Color("d9a854"))
	k.trim_box(t, 0, 0.44, -0.37, 0.24, 0.17, 0.02, Color("fff6e2"))
	k.trim_box(t, 0, 0.53, -0.386, 0.2, 0.05, 0.008, Color("2f8f98"))
	k.kind = CityMesh.PLAIN
	for n in 2:
		_plate(k, t, -0.02 * n, 0.47 + n * 0.028, -0.383, 0.16 - 0.04 * n, 0.012, Color("4a4d52"))
	k.kind = CityMesh.PAINT
	return k


func _bollard() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.cylinder(t, 0.23, 0.21, 0.06, 10, INK)
	k.cylinder(t.translated(Vector3(0, 0.06, 0)), 0.17, 0.14, 0.46, 10, INK, false, CityMesh.shade(INK, 0.12))
	k.cylinder(t.translated(Vector3(0, 0.34, 0)), 0.16, 0.156, 0.08, 10, Color("fff6e2"), false)
	k.cylinder(t.translated(Vector3(0, 0.52, 0)), 0.23, 0.23, 0.09, 10, Color("e2543b"), false)
	k.cylinder(t.translated(Vector3(0, 0.61, 0)), 0.23, 0.12, 0.08, 10, Color("f0805f"))
	return k


## Letter post: brass capsule on a stem.
func _mail() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var blue := Color("34508c")
	var brass := Color("d9a854")
	k.cylinder(t, 0.26, 0.25, 0.07, 12, INK)
	k.cylinder(t.translated(Vector3(0, 0.07, 0)), 0.17, 0.14, 0.5, 10, INK, false)
	k.cylinder(t.translated(Vector3(0, 0.55, 0)), 0.24, 0.31, 0.08, 14, brass, false)
	k.cylinder(t.translated(Vector3(0, 0.63, 0)), 0.3, 0.3, 0.6, 14, CityMesh.shade(blue, -0.1), false, blue)
	k.cylinder(t.translated(Vector3(0, 1.21, 0)), 0.34, 0.34, 0.06, 14, brass, false)
	k.cylinder(t.translated(Vector3(0, 1.27, 0)), 0.34, 0.24, 0.1, 14, blue, false)
	k.cylinder(t.translated(Vector3(0, 1.37, 0)), 0.24, 0.05, 0.07, 14, CityMesh.shade(blue, 0.1))
	k.bead(Vector3(0, 1.47, 0), 0.05, brass, true)
	# Slot under a hood, envelope mark, and the door with its lock.
	k.box(t, 0, 1.1, -0.3, 0.34, 0.05, 0.12, brass)
	k.box(t, 0, 1.04, -0.295, 0.27, 0.05, 0.04, INK)
	k.box(t, 0, 0.7, -0.295, 0.3, 0.29, 0.03, CityMesh.shade(blue, 0.14))
	k.box(t, 0, 0.79, -0.31, 0.2, 0.13, 0.02, Color("fff6e2"))
	k.strut(Vector3(-0.095, 0.915, -0.325), Vector3(0, 0.85, -0.325), 0.014, 0.01, blue)
	k.strut(Vector3(0.095, 0.915, -0.325), Vector3(0, 0.85, -0.325), 0.014, 0.01, blue)
	return k


func _pole() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var grey := Color("a19c95")
	var dark := Color("4b4c50")
	k.cylinder(t, 0.2, 0.15, 8.8, 8, grey, true, CityMesh.shade(grey, 0.1))
	for y: float in [7.62, 6.75]:
		k.box(t, 0, y, 0, 2.3 if y > 7.0 else 1.6, 0.13, 0.13, dark)
		k.strut(Vector3(-0.8, y, 0), Vector3(0, y - 0.55, 0), 0.05, 0.05, dark)
		k.strut(Vector3(0.8, y, 0), Vector3(0, y - 0.55, 0), 0.05, 0.05, dark)
	for x: float in [-0.9, -0.45, 0.45, 0.9]:
		k.cylinder(t.translated(Vector3(x, 7.74, 0)), 0.07, 0.05, 0.2, 6, Color("ded9cf"))
	# Twin transformers on a bracket, with loops of cable up to the arm.
	k.box(t, 0, 5.35, 0, 1.5, 0.1, 0.36, dark)
	for s: float in [-1.0, 1.0]:
		k.cylinder(t.translated(Vector3(s * 0.52, 5.45, 0)), 0.29, 0.29, 0.82, 10, Color("8b9092"))
		k.under(t.translated(Vector3(s * 0.52, 5.45, 0)), 0.29, Color("8b9092"), 10)
		k.cylinder(t.translated(Vector3(s * 0.52, 6.27, 0)), 0.31, 0.2, 0.12, 10, dark)
		k.box(t, s * 0.52, 5.6, 0, 0.64, 0.06, 0.16, dark)
		var last := Vector3(s * 0.52, 6.4, 0)
		for p: Vector3 in [Vector3(s * 0.75, 6.62, -0.12), Vector3(s * 0.95, 7.1, -0.1), Vector3(s * 0.9, 7.76, 0)]:
			k.strut(last, p, 0.045, 0.045, INK)
			last = p
	k.box(t, 0.02, 3.5, -0.27, 0.36, 0.55, 0.22, Color("c9c5bc"))
	k.strut(Vector3(0.12, 4.05, -0.25), Vector3(0.12, 5.4, -0.17), 0.05, 0.05, Color("b5613f"))
	for i in 3:
		k.cylinder(t.translated(Vector3(0, 1.0 + i * 0.3, 0)), 0.205, 0.203, 0.15, 8, Color("e0a23c"), false)
	return k


## Mast with a lamp bar over the road (-X), traffic side towards -Z.
func _signal() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var grey := Color("8f959a")
	k.cylinder(t, 0.2, 0.18, 0.4, 8, INK)
	k.cylinder(t, 0.11, 0.09, 5.4, 8, grey)
	k.strut(Vector3(0, 5.1, 0), Vector3(-2.9, 5.25, 0), 0.1, 0.1, grey)
	k.strut(Vector3(0, 4.4, 0), Vector3(-1.1, 5.12, 0), 0.06, 0.06, grey)
	# Housing with cut corners, laid on its back to be drawn, clamped to the arm at both ends.
	_cut_box(k, t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(-2.35, 5.11, 0)), 0.0, 0.24, Vector2(1.54, 0.54), Vector2(1.5, 0.5), 0.14, Color("4d5458"), true, true)
	for s: float in [-1.0, 1.0]:
		k.box(t, -2.35 + s * 0.48, 5.08, 0.02, 0.1, 0.24, 0.16, INK)
	k.cylinder(t.translated(Vector3(0, 4.98, 0)), 0.14, 0.14, 0.2, 8, INK)
	k.under(t.translated(Vector3(0, 4.98, 0)), 0.14, INK, 8)
	k.cylinder(t.translated(Vector3(0, 5.4, 0)), 0.12, 0.03, 0.1, 8, INK)
	k.trim_box(_face(PI), 0, 0.55, -0.1, 0.13, 0.36, 0.04, CityMesh.shade(grey, -0.25))
	for i in 3:
		var x := -1.88 - i * 0.47
		_hood(k, Vector3(x, 5.11, -0.24), 0.2, 0.22)
		k.kind = CityMesh.NEON
		_disc(k, Vector3(x, 5.11, -0.25), 0.16, [Color("59251f"), Color("5b4720"), Color("3fe6b0")][i])
		k.kind = CityMesh.PAINT
	_walk_head(k)
	return k


func _walk_light() -> CityMesh:
	var k := CityMesh.new()
	k.cylinder(Transform3D.IDENTITY, 0.18, 0.16, 0.35, 8, INK)
	k.cylinder(Transform3D.IDENTITY, 0.09, 0.08, 3.1, 8, Color("8f959a"))
	_walk_head(k)
	return k


## Pedestrian lamp facing the road (-X) with its push button.
func _walk_head(k: CityMesh) -> void:
	var t := Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
	_cut_box(k, t.translated_local(Vector3(0, 0, -0.24)), 2.2, 0.84, Vector2(0.42, 0.26), Vector2(0.42, 0.26), 0.05, Color("4d5458"), true, true)
	_cut_box(k, t.translated_local(Vector3(0, 0, -0.25)), 3.04, 0.07, Vector2(0.48, 0.34), Vector2(0.3, 0.16), 0.05, INK, true, true)
	for y: float in [2.32, 2.86]:
		k.box(t, 0, y, -0.02, 0.24, 0.07, 0.24, INK)
	for y: float in [2.23, 2.62]:
		# Each picture sits in its own hooded box.
		_plate(k, t, 0, y, -0.38, 0.32, 0.37, Color("23282b"))
		k.beam(t * Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, y + 0.375, -0.44)), Vector3(0.38, 0.03, 0.17), INK)
		for s: float in [-1.0, 1.0]:
			k.trim_box(t, s * 0.175, y + 0.12, -0.42, 0.03, 0.25, 0.1, INK)
	k.kind = CityMesh.NEON
	for i in 2:
		var y := 2.27 + (1 - i) * 0.39
		var c := Color("5a2520") if i == 0 else Color("3fe6b0")
		# A small figure: head, body and legs.
		_disc(k, t * Vector3(0, y + 0.27, -0.385), 0.045, c, PI / 2)
		_plate(k, t, 0, y + 0.11, -0.392, 0.1, 0.11, c)
		for s: float in [-1.0, 1.0]:
			_plate(k, t, s * (0.03 if i == 0 else 0.06), y, -0.392, 0.045, 0.11, c)
	k.kind = CityMesh.PAINT
	# Call box: strap round the mast, leaning cap, a big round button under its lamp.
	var call_box := t.translated_local(Vector3(0, 0, -0.15))
	_cut_box(k, call_box, 0.95, 0.26, Vector2(0.18, 0.13), Vector2(0.2, 0.15), 0.035, Color("e0a23c"), false, true)
	_cut_box(k, call_box, 1.21, 0.06, Vector2(0.24, 0.19), Vector2(0.14, 0.09), 0.035, INK)
	k.cylinder(Transform3D(Basis(), Vector3(0, 1.04, 0)), 0.105, 0.105, 0.07, 8, INK, false)
	_disc(k, t * Vector3(0, 1.05, -0.226), 0.066, INK, PI / 2)
	_disc(k, t * Vector3(0, 1.05, -0.236), 0.044, Color("fff6e2"), PI / 2)
	k.trim_box(t, 0, 1.14, -0.225, 0.08, 0.04, 0.02, Color("e2543b"))


## Half-round shade over a signal lens, open towards -Z.
static func _hood(k: CityMesh, at: Vector3, r: float, depth: float) -> void:
	for i in 5:
		var a := Vector3(cos(PI * (i * 1.3 - 0.25) / 6), sin(PI * (i * 1.3 - 0.25) / 6), 0) * r
		var b := Vector3(cos(PI * (i * 1.3 + 1.05) / 6), sin(PI * (i * 1.3 + 1.05) / 6), 0) * r
		# The lip runs further out at the top than at the sides.
		var fa := Vector3(0, 0, -depth * (0.55 + 0.45 * maxf(a.y / r, 0.0)))
		var fb := Vector3(0, 0, -depth * (0.55 + 0.45 * maxf(b.y / r, 0.0)))
		k.quad(at + a + fa, at + b + fb, at + b, at + a, INK)
		_ink_last(k, 1, 0)
		k.quad(at + b + fb, at + a + fa, at + a, at + b, INK)
		_ink_last(k, 1, 0)


## Eight-sided lamp glass facing -Z before the turn.
func _disc(k: CityMesh, at: Vector3, r: float, col: Color, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in 8:
		var p := Vector3(cos(TAU * i / 8), sin(TAU * i / 8), 0) * r
		var q := Vector3(cos(TAU * (i + 1) / 8), sin(TAU * (i + 1) / 8), 0) * r
		k.tri(at, at + b * q, at + b * p, col)


## Frame looking out of another face of a prop: PI / 2 is its left side, -PI / 2 its right one, PI its back.
static func _face(turn: float, at := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), at)


## Ink of the last quad: a zero axis draws none, so facets of one curve read as one skin.
static func _ink_last(k: CityMesh, across: float, along: float) -> void:
	var n := k.sizes.size()
	for i in range(n - 4, n):
		k.sizes[i] = Vector2(k.sizes[i].x * across, k.sizes[i].y * along)


static func _cut_ring(size: Vector2, cut: float, y: float) -> Array[Vector3]:
	var x := size.x * 0.5
	var z := size.y * 0.5
	return [Vector3(x, y, -z + cut), Vector3(x, y, z - cut), Vector3(x - cut, y, z), Vector3(-x + cut, y, z),
		Vector3(-x, y, z - cut), Vector3(-x, y, -z + cut), Vector3(-x + cut, y, -z), Vector3(x - cut, y, -z)]


## Box with cut upright corners: `foot` is its plan at `y` and `head` the one on top, so it can flare or taper.
static func _cut_box(k: CityMesh, t: Transform3D, y: float, h: float, foot: Vector2, head: Vector2, cut: float, col: Color, lid := true, base := false) -> void:
	var low := _cut_ring(foot, cut, y)
	var high := _cut_ring(head, cut, y + h)
	for i in 8:
		var n := (i + 1) % 8
		k.quad(t * low[n], t * low[i], t * high[i], t * high[n], col)
		if i % 2:
			_ink_last(k, 0, 1)
	for q: Array in [[7, 6, 5, 4], [7, 4, 3, 0], [3, 2, 1, 0]]:
		if lid:
			k.quad(t * high[q[0]], t * high[q[1]], t * high[q[2]], t * high[q[3]], col)
			_ink_last(k, 0, 0)
		if base:
			k.quad(t * low[q[3]], t * low[q[2]], t * low[q[1]], t * low[q[0]], col)
			_ink_last(k, 0, 0)


## Convex outline in (z, y), drawn out from x0 to x1. It starts at the lower front, climbs the front and comes
## down the back; the underside stays open unless `closed`.
static func _extrude(k: CityMesh, t: Transform3D, line: PackedVector2Array, x0: float, x1: float, col: Color, closed := false) -> void:
	var n := line.size()
	for i in (n if closed else n - 1):
		var p := line[i]
		var q := line[(i + 1) % n]
		k.quad(t * Vector3(x1, p.y, p.x), t * Vector3(x0, p.y, p.x), t * Vector3(x0, q.y, q.x), t * Vector3(x1, q.y, q.x), col)
		if p.distance_to(q) < 0.15:
			_ink_last(k, 1, 0)
	for i in range(1, n - 1, 2):
		var a := line[0]
		var b := line[i]
		var c := line[i + 1]
		var d := line[mini(i + 2, n - 1)]
		k.quad(t * Vector3(x1, a.y, a.x), t * Vector3(x1, b.y, b.x), t * Vector3(x1, c.y, c.x), t * Vector3(x1, d.y, d.x), col)
		_ink_last(k, 0, 0)
		k.quad(t * Vector3(x0, d.y, d.x), t * Vector3(x0, c.y, c.x), t * Vector3(x0, b.y, b.x), t * Vector3(x0, a.y, a.x), col)
		_ink_last(k, 0, 0)


## Flat-sided ring standing on the XY plane, `depth` thick towards -Z. `other` paints every second pair of facets.
static func _ring(k: CityMesh, t: Transform3D, r: float, width: float, depth: float, steps: int, col: Color, other := Color.TRANSPARENT, back := false) -> void:
	var front := Vector3(0, 0, -depth)
	for i in steps:
		var a := Vector3(cos(TAU * i / steps), sin(TAU * i / steps), 0)
		var b := Vector3(cos(TAU * (i + 1) / steps), sin(TAU * (i + 1) / steps), 0)
		var c := other if other.a > 0.0 and i / 2 % 2 else col
		var inner := r - width
		k.quad(t * (a * inner + front), t * (b * inner + front), t * (b * r + front), t * (a * r + front), c)
		_ink_last(k, 0, 1)
		if depth > 0.0:
			k.quad(t * (a * r + front), t * (b * r + front), t * (b * r), t * (a * r), CityMesh.shade(c, -0.12))
			_ink_last(k, 0, 1)
			k.quad(t * (b * inner + front), t * (a * inner + front), t * (a * inner), t * (b * inner), CityMesh.shade(c, -0.25))
			_ink_last(k, 0, 1)
		if back:
			k.quad(t * (b * inner), t * (a * inner), t * (a * r), t * (b * r), c)
			_ink_last(k, 0, 1)


## Single face towards -Z for marks and for boards whose other sides never show.
static func _plate(k: CityMesh, t: Transform3D, x: float, y: float, z: float, w: float, h: float, col: Color) -> void:
	var r := w * 0.5
	k.quad(t * Vector3(x + r, y, z), t * Vector3(x - r, y, z), t * Vector3(x - r, y + h, z), t * Vector3(x + r, y + h, z), col)


## Front half of a six-sided cylinder, for goods on a shelf that nobody can walk behind.
static func _half_round(k: CityMesh, t: Transform3D, y: float, h: float, r0: float, r1: float, col: Color) -> void:
	for i in 3:
		var a := Vector3(cos(PI + i * PI / 3), 0, sin(PI + i * PI / 3))
		var b := Vector3(cos(PI + (i + 1) * PI / 3), 0, sin(PI + (i + 1) * PI / 3))
		var low := Vector3(0, y, 0)
		var high := Vector3(0, y + h, 0)
		k.quad(t * (b * r0 + low), t * (a * r0 + low), t * (a * r1 + high), t * (b * r1 + high), col)
		_ink_last(k, 0, 1)


## The winding key as a painted mark, centred on `t` and facing -Z.
static func _key_mark(k: CityMesh, t: Transform3D, size: float, col: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var wing := t * Transform3D(Basis(Vector3.BACK, s * 0.18).scaled(Vector3(1.45, 0.76, 1.0)), Vector3(s * size * 0.27, size * 0.24, 0))
		_ring(k, wing, size * 0.20, size * 0.10, 0.0, 10, col)
	var w := size * 0.065
	# Collar bar, stem, and notched key-bit foot.
	k.quad(t * Vector3(size * 0.17, size * 0.04, 0), t * Vector3(-size * 0.17, size * 0.04, 0), t * Vector3(-size * 0.17, size * 0.13, 0), t * Vector3(size * 0.17, size * 0.13, 0), col)
	k.quad(t * Vector3(w, -size * 0.46, 0), t * Vector3(-w, -size * 0.46, 0), t * Vector3(-w, size * 0.26, 0), t * Vector3(w, size * 0.26, 0), col)
	k.quad(t * Vector3(size * 0.18, -size * 0.46, 0), t * Vector3(-size * 0.18, -size * 0.46, 0), t * Vector3(-size * 0.18, -size * 0.36, 0), t * Vector3(size * 0.18, -size * 0.36, 0), col)
	k.quad(t * Vector3(w * 3.8, -size * 0.34, 0), t * Vector3(w, -size * 0.34, 0), t * Vector3(w, -size * 0.22, 0), t * Vector3(w * 3.8, -size * 0.22, 0), col)


## Leaner cousin of CityMesh.wind_key, for props placed by the dozen.
static func _key(k: CityMesh, t: Transform3D, size: float, col: Color) -> void:
	var d := size * 0.13
	k.box(t, 0, 0, 0, size * 0.24, size * 0.09, size * 0.18, CityMesh.shade(col, -0.18))
	k.box(t, 0, size * 0.08, 0, size * 0.13, size * 0.36, size * 0.13, CityMesh.shade(col, -0.15))
	k.box(t, 0, size * 0.42, 0, size * 0.32, size * 0.09, size * 0.20, col)
	k.box(t, 0, size * 0.51, 0, size * 0.17, size * 0.24, size * 0.16, CityMesh.shade(col, -0.08))
	for s: float in [-1.0, 1.0]:
		var wing := t * Transform3D(Basis(Vector3.BACK, s * 0.18).scaled(Vector3(1.42, 0.76, 1.0)), Vector3(s * size * 0.31, size * 0.69, d * 0.5))
		_ring(k, wing, size * 0.22, size * 0.10, d, 10, col, Color.TRANSPARENT, true)


## Tool shed knocked together by its owner: saltbox roof with a mended sheet, ledged doors, a lifebuoy on the side.
func _shed() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var timber := Color("a98a68")
	var frame := Color("80654c")
	var paint := Color("7f9a98")
	var sheet := Color("5a6b74")
	k.kind = CityMesh.STONE
	for x: float in [-0.84, 0.84]:
		for z: float in [-0.5, 0.5]:
			k.box(t, x, 0, z, 0.32, 0.1, 0.3, Color("b9b3a9"))
	k.kind = CityMesh.WOOD
	_extrude(k, t, PackedVector2Array([Vector2(-0.62, 0.1), Vector2(-0.62, 1.8), Vector2(-0.3, 1.95), Vector2(0.62, 1.7), Vector2(0.62, 0.1)]), -0.96, 0.96, timber)
	k.box(t, 0, 0.08, 0, 2.02, 0.12, 1.34, frame)
	# Cover battens over the board joints; the right side makes room for a window.
	for z: float in [-0.36, -0.12, 0.12, 0.36]:
		k.trim_box(_face(PI / 2), -z, 0.2, -0.975, 0.06, 1.66 - (z + 0.3) * 0.27, 0.04, CityMesh.shade(timber, -0.12))
	for z: float in [-0.4, 0.4]:
		k.trim_box(_face(-PI / 2), z, 0.2, -0.975, 0.06, 1.66 - (z + 0.3) * 0.27, 0.04, CityMesh.shade(timber, -0.12))
	for i in 5:
		k.trim_box(_face(PI), -0.64 + i * 0.32, 0.2, -0.635, 0.06, 1.46, 0.04, CityMesh.shade(timber, -0.12))
	for x: float in [-0.94, 0.94]:
		k.box(t, x, 0.18, -0.61, 0.13, 1.6, 0.13, frame)
		k.box(t, x, 0.18, 0.59, 0.13, 1.5, 0.13, frame)
	k.box(t, 0, 1.63, -0.64, 1.76, 0.12, 0.1, frame)
	# Two doors of four boards each, the oldest ones bleached, on ledges and a brace.
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var tone: float = [0.0, 0.1, -0.08, 0.2][(i + (1 if s > 0 else 0)) % 4]
			k.trim_box(t, s * (0.115 + i * 0.213), 0.21, -0.645, 0.2, 1.42, 0.05, CityMesh.shade(paint, tone))
		for y: float in [0.36, 1.36]:
			k.trim_box(t, s * 0.44, y, -0.69, 0.8, 0.11, 0.04, CityMesh.shade(paint, -0.22))
		k.strut(Vector3(s * 0.76, 0.48, -0.685), Vector3(s * 0.14, 1.36, -0.685), 0.1, 0.035, CityMesh.shade(paint, -0.22), Vector3.BACK)
	k.kind = CityMesh.PAINT
	for s: float in [-1.0, 1.0]:
		for y: float in [0.39, 1.39]:
			k.trim_box(t, s * 0.68, y, -0.72, 0.4, 0.05, 0.03, INK)
		k.trim_box(t, s * 0.12, 0.98, -0.695, 0.05, 0.24, 0.06, INK)
	k.trim_box(t, 0, 0.86, -0.69, 0.26, 0.06, 0.04, INK)
	k.trim_box(t, 0.02, 0.74, -0.71, 0.11, 0.11, 0.06, Color("d9a854"))
	k.trim_box(t, 0, 1.47, -0.72, 0.36, 0.2, 0.03, Color("fff6e2"))
	_key_mark(k, t.translated(Vector3(0, 1.57, -0.737)), 0.17, Color("2f8086"))
	# Roof sheets with standing seams and barge boards.
	var ridge := Vector3(0, 2.0, -0.3)
	var eaves: Array[Vector3] = [Vector3(0, 1.73, -0.87), Vector3(0, 1.69, 0.84)]
	for e in eaves:
		k.kind = CityMesh.METAL
		k.strut(e, ridge, 2.24, 0.05, sheet)
		k.kind = CityMesh.PAINT
		for i in 6:
			var x := Vector3(-1.0 + i * 0.4, 0.045, 0)
			k.strut(e + x, ridge + x, 0.06, 0.05, CityMesh.shade(sheet, 0.12))
		for s: float in [-1.0, 1.0]:
			k.strut(e + Vector3(s * 1.09, -0.07, 0), ridge + Vector3(s * 1.09, -0.07, 0), 0.05, 0.12, frame)
	k.strut(ridge + Vector3(-1.14, 0.05, 0), ridge + Vector3(1.14, 0.05, 0), 0.18, 0.06, CityMesh.shade(sheet, -0.2))
	k.strut(eaves[0].lerp(ridge, 0.12) + Vector3(0.4, 0.035, 0), eaves[0].lerp(ridge, 0.8) + Vector3(0.4, 0.035, 0), 0.33, 0.04, Color("e58a72"))
	k.cylinder(t.translated(Vector3(-0.6, 1.8, 0.3)), 0.07, 0.07, 0.3, 8, Color("8f98a2"), false)
	k.cylinder(t.translated(Vector3(-0.6, 2.1, 0.3)), 0.14, 0.03, 0.08, 8, INK)
	# Window with a cross bar on the right, lifebuoy and broom on the left.
	var right := _face(-PI / 2)
	k.trim_box(right, 0, 0.92, -0.97, 0.54, 0.54, 0.03, Color("8fb9c4"))
	for s: float in [-1.0, 1.0]:
		k.trim_box(right, s * 0.27, 0.88, -0.99, 0.07, 0.62, 0.06, frame)
	k.trim_box(right, 0, 1.45, -0.99, 0.6, 0.07, 0.06, frame)
	k.trim_box(right, 0, 0.84, -1.0, 0.68, 0.07, 0.1, frame)
	k.trim_box(right, 0, 0.92, -0.99, 0.05, 0.54, 0.04, frame)
	var left := _face(PI / 2)
	_ring(k, left * Transform3D(Basis(), Vector3(0.12, 1.2, -0.99)), 0.25, 0.11, 0.08, 12, Color("e2543b"), Color("fff6e2"))
	k.strut(Vector3(-1.1, 0.2, 0.36), Vector3(-1.02, 1.45, 0.28), 0.045, 0.045, Color("d49a68"))
	k.box(t, -1.1, 0.02, 0.36, 0.09, 0.2, 0.3, Color("e0bd85"))
	return k


## Low store against the wall: one slope of rusty sheet, a sliding door in bright paint, firewood under the same roof.
static func _lean_to(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var board := Color("9c8a78")
	var post := Color("6b5546")
	var door := Color("c9694a")
	var rust := Color("a06a4e")
	k.kind = CityMesh.STONE
	k.box(t, 0, 0, 0, 1.96, 0.12, 1.2, Color("b0aaa0"))
	k.kind = CityMesh.WOOD
	_extrude(k, t, PackedVector2Array([Vector2(-0.46, 0.12), Vector2(-0.46, 1.42), Vector2(0.56, 1.8), Vector2(0.56, 0.12)]), -0.3, 0.92, board)
	for x: float in [-0.92, -0.3, 0.92]:
		k.box(t, x, 0.12, -0.5, 0.1, 1.34, 0.1, post)
	k.box(t, -0.92, 0.12, 0.5, 0.1, 1.66, 0.1, post)
	k.trim_box(_face(PI), 0.6, 0.12, -0.52, 0.66, 1.62, 0.04, CityMesh.shade(board, -0.2))
	for n in 3:
		k.trim_box(_face(-PI / 2), -0.3 + n * 0.3, 0.14, -0.935, 0.05, 1.32 + n * 0.1, 0.03, CityMesh.shade(board, -0.18))
	# Logs, sawn ends out.
	for row in 5:
		for n in 3 - row % 2:
			var at := Vector3(-0.78 + n * 0.19 + (row % 2) * 0.095, 0.22 + row * 0.165, -0.42)
			k.cylinder(Transform3D(Basis(Vector3.RIGHT, PI / 2), at), 0.088, 0.088, 0.8, 6, Color("7d5f49"), false)
			k.kind = CityMesh.PLAIN
			CityArena._disc(k, Transform3D(Basis(), at + Vector3(0, 0, -0.004)), 0.088, 6, Color("d9b98c") if (row + n) % 3 else Color("c79f72"))
			k.kind = CityMesh.WOOD
	k.kind = CityMesh.PAINT
	k.trim_box(t, 0.3, 0.2, -0.53, 1.06, 1.14, 0.06, door)
	for n in 5:
		k.trim_box(t, -0.1 + n * 0.2, 0.24, -0.565, 0.03, 1.06, 0.02, CityMesh.shade(door, -0.25))
	k.trim_box(t, 0.3, 1.36, -0.57, 1.3, 0.06, 0.06, INK)
	k.trim_box(t, -0.12, 0.7, -0.59, 0.05, 0.26, 0.05, Color("fff6e2"))
	_key_mark(k, t.translated(Vector3(0.42, 0.86, -0.58)), 0.34, Color("fff6e2"))
	k.kind = CityMesh.METAL
	k.strut(Vector3(0, 1.45, -0.74), Vector3(0, 1.95, 0.64), 2.1, 0.05, rust)
	k.kind = CityMesh.PAINT
	for n in 8:
		k.strut(Vector3(-0.98 + n * 0.28, 1.49, -0.74), Vector3(-0.98 + n * 0.28, 1.99, 0.64), 0.06, 0.04, CityMesh.shade(rust, 0.14 if n % 3 else -0.2))
	k.box(t, 0.62, 1.68, 0.05, 0.34, 0.12, 0.3, Color("8a8f94"))
	k.box(t, 0.62, 1.8, 0.05, 0.24, 0.1, 0.2, Color("c9694a"))


## Small glasshouse on a brick foot: white bars, seedlings on two shelves and a vent propped open.
static func _glasshouse(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var bar := Color("f1ede2")
	var pane := Color("bfe0dc")
	k.kind = CityMesh.STONE
	k.box(t, 0, 0, 0, 1.92, 0.42, 1.16, Color("a5735f"))
	k.box(t, 0, 0.42, 0, 2.0, 0.06, 1.24, Color("c6c3c0"))
	k.kind = CityMesh.PLAIN
	# What grows inside is seen as shapes on the far side of misted glass, so the panes stay solid.
	for turn: float in [0.0, PI]:
		var f := _face(turn)
		_plate(k, f, 0, 0.48, -0.54, 1.84, 0.95, pane)
		for n in 6:
			_seedling(k, f.translated_local(Vector3(-0.75 + n * 0.3, 0.5, -0.545)), 0.42 + 0.14 * (n * 5 % 4), n)
	for turn: float in [PI / 2, -PI / 2]:
		var f := _face(turn)
		_plate(k, f, 0, 0.48, -0.92, 1.08, 0.95, pane)
		k.tri(f * Vector3(0.54, 1.43, -0.92), f * Vector3(-0.54, 1.43, -0.92), f * Vector3(0, 1.9, -0.92), pane)
		for n in 3:
			_seedling(k, f.translated_local(Vector3(-0.32 + n * 0.32, 0.5, -0.925)), 0.5 + 0.16 * (n % 2), n + 2)
	for s: float in [-1.0, 1.0]:
		k.strut(Vector3(0, 1.42, s * 0.58), Vector3(0, 1.91, 0), 1.9, 0.03, pane.lerp(Color("8fc9e0"), 0.4))
	k.kind = CityMesh.PAINT
	for x: float in [-0.93, -0.31, 0.31, 0.93]:
		for s: float in [-1.0, 1.0]:
			k.box(t, x, 0.48, s * 0.55, 0.06, 0.96, 0.06, bar)
			k.strut(Vector3(x, 1.45, s * 0.6), Vector3(x, 1.95, 0), 0.06, 0.05, bar)
	for s: float in [-1.0, 1.0]:
		k.box(t, 0, 1.4, s * 0.56, 1.96, 0.07, 0.07, bar)
		k.box(t, 0, 0.92, s * 0.555, 1.86, 0.04, 0.04, bar)
		k.box(t, s * 0.93, 1.4, 0, 0.06, 0.06, 1.1, bar)
		k.box(t, s * 0.93, 0.48, 0, 0.05, 1.42, 0.05, bar)
	k.box(t, 0, 1.92, 0, 1.98, 0.07, 0.1, bar)
	k.strut(Vector3(0.62, 1.94, -0.04), Vector3(0.62, 1.86, -0.6), 0.56, 0.035, bar)
	k.strut(Vector3(0.62, 1.62, -0.4), Vector3(0.62, 1.86, -0.56), 0.03, 0.03, INK)


## Plant pressed flat behind misted glass: a stem, pairs of leaves that shrink upwards and a fruit or two.
static func _seedling(k: CityMesh, t: Transform3D, high: float, n: int) -> void:
	var green: Color = [Color("6fa868"), Color("86b86e"), Color("569064")][n % 3]
	_plate(k, t, 0, 0, 0, 0.02, high, CityMesh.shade(green, -0.2))
	_ink_last(k, 0, 0)
	for row in 3:
		var y := high * (0.12 + row * 0.29)
		var wide := 0.17 - row * 0.035
		for s: float in [-1.0, 1.0]:
			var leaf: Array[Vector3] = [t * Vector3(0, y, -0.002), t * Vector3(-s * wide * 0.7, y + 0.02, -0.002), t * Vector3(-s * wide, y + 0.13, -0.002), t * Vector3(-s * wide * 0.3, y + 0.12, -0.002)]
			if s < 0.0:
				leaf.reverse()
			k.quad(leaf[0], leaf[1], leaf[2], leaf[3], CityMesh.shade(green, 0.1 * row))
			_ink_last(k, 0, 0)
		if n % 2 and row < 2:
			_plate(k, t, 0.07 - row * 0.12, y + 0.1, -0.004, 0.06, 0.06, [Color("e2543b"), Color("ffc94a"), Color("f58f6c")][n / 2 % 3])
			_ink_last(k, 0, 0)


func _laundry() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		k.cylinder(t.translated(Vector3(s * 1.3, 0.12, 0)), 0.045, 0.045, 1.83, 8, Color("8f959a"))
		k.box(t, s * 1.3, 0, 0, 0.4, 0.12, 0.4, Color("b9b3a9"))
		k.box(t, s * 1.3, 1.84, 0, 0.06, 0.06, 0.4, Color("8f959a"))
	k.box(t, 0, 1.85, 0, 2.7, 0.025, 0.025, INK)
	# Sheet with a stripe, shirt with its sleeves, towel and a pair of socks.
	_cloth(k, -0.8, 1.84, 0.72, 1.02, Color("f4efe4"), Color("8fc3cb"), 0.0)
	k.box(t, -0.08, 1.16, 0, 0.4, 0.64, 0.05, Color("e58a72"))
	for s: float in [-1.0, 1.0]:
		k.strut(Vector3(-0.08 + s * 0.17, 1.74, 0), Vector3(-0.08 + s * 0.31, 1.45, 0.01), 0.05, 0.15, Color("d97b64"))
	k.box(t, -0.08, 1.745, -0.005, 0.14, 0.06, 0.055, Color("fff6e2"))
	_cloth(k, 0.52, 1.84, 0.42, 0.82, Color("8fc3cb"), Color("f4efe4"), 2.0)
	for x: float in [0.9, 1.06]:
		k.box(t, x, 1.52, 0, 0.09, 0.32, 0.03, Color("f0cf78"))
		k.box(t, x, 1.46, -0.03, 0.09, 0.08, 0.13, Color("f0cf78"))
	for x: float in [-1.1, -0.5, -0.24, 0.08, 0.36, 0.68, 0.9, 1.06]:
		k.box(t, x, 1.81, 0, 0.025, 0.09, 0.05, Color("b8764c"))
	return k


## Cloth pegged to the line at `top`: folds deepen towards a hem that hangs in a curve, with a stripe above it.
func _cloth(k: CityMesh, x: float, top: float, width: float, drop: float, col: Color, stripe: Color, phase: float) -> void:
	var folds := 8
	var level: Array[float] = [0.0, 0.78, 0.88, 1.0]
	var front: Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD]
	var back: Array[Vector3] = [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK]
	var pick := func(w: float, down: float) -> Vector3:
		return Vector3(x + (w - 0.5) * width * (1.0 - 0.06 * down), top - drop * down * (1.0 - 0.05 * sin(PI * w)) - 0.03 * sin(PI * w) * (1.0 - down), sin(w * TAU * 1.6 + phase) * 0.055 * down)
	for i in folds:
		var u := float(i) / folds
		var v := float(i + 1) / folds
		# Folds are painted, because flat light on such shallow facets flickers between two tones.
		var turn := cos((u + v) * PI * 1.6 + phase)
		for n in 3:
			var c := stripe if n == 1 else col
			var low := CityMesh.shade(c, -0.2 * maxf(turn, 0.0))
			var far := CityMesh.shade(c, -0.2 * maxf(-turn, 0.0))
			var p: Array[Vector3] = [pick.call(v, level[n + 1]), pick.call(u, level[n + 1]), pick.call(u, level[n]), pick.call(v, level[n])]
			k.quad_n(p, front, [low, low, c if n == 0 else low, c if n == 0 else low])
			k.quad_n([p[1], p[0], p[3], p[2]], back, [far, far, c if n == 0 else far, c if n == 0 else far])


## Raised vegetable bed.
func _bed() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	# Two courses of planks nailed to stakes that stand a little proud, each cut to its own length.
	k.kind = CityMesh.WOOD
	for row in 2:
		var tone: Color = [Color("8a6445"), Color("a87d58")][row]
		for s: float in [-1.0, 1.0]:
			k.box(t, s * 0.015 * row, 0.01 + row * 0.195, s * 0.52, 1.98, 0.185, 0.06, CityMesh.shade(tone, 0.08 * s))
			k.box(t, s * 0.965, 0.01 + row * 0.195, 0, 0.06, 0.185, 0.98, CityMesh.shade(tone, -0.06 * s))
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.93, 0.0, 0.93]:
			k.box(t, x, 0, s * 0.465, 0.09, 0.46 + 0.03 * s * x, 0.08, Color("6f4f38"))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0.3, 0, 1.88, 0.07, 0.98, Color("4a342e"))
	for z: float in [-0.22, 0.24]:
		_extrude(k, t, PackedVector2Array([Vector2(z - 0.2, 0.36), Vector2(z - 0.09, 0.44), Vector2(z + 0.09, 0.44), Vector2(z + 0.2, 0.36)]), -0.9, 0.9, Color("5f443a"))
	# Bean canes tied at the top, seed tags in the rows and a gourd nearly ripe.
	var tie := Vector3(0.38, 1.12, 0.02)
	for foot: Vector3 in [Vector3(0.16, 0.4, -0.2), Vector3(0.62, 0.4, -0.16), Vector3(0.38, 0.4, 0.3)]:
		k.strut(foot, tie + (tie - foot) * 0.1, 0.035, 0.035, Color("d9b878"))
	k.box(t, 0.38, 1.08, 0.02, 0.09, 0.05, 0.09, Color("e58a72"))
	for i in 12:
		var climb: Vector3 = [Vector3(0.16, 0.4, -0.2), Vector3(0.62, 0.4, -0.16), Vector3(0.38, 0.4, 0.3)][i % 3].lerp(tie, 0.2 + i * 0.065)
		k.leaf(climb, Vector3(cos(i * 2.2), 0.35, sin(i * 2.2)).normalized(), 0.21, 0.15, Color("2f7f4c"), Color("7cc253"))
	for x: float in [-0.88, 0.86]:
		k.box(t, x, 0.4, -0.3, 0.035, 0.17, 0.025, Color("d9b878"))
		k.box(t, x, 0.53, -0.315, 0.13, 0.09, 0.02, Color("fff6e2") if x < 0.0 else Color("ffc94a"))
	k.bead(Vector3(-0.57, 0.5, 0.0), 0.1, Color("f0953f"), true)
	for i in 10:
		greens(k, Transform3D(Basis(Vector3.UP, i), Vector3(-0.76 + (i % 5) * 0.38, 0.42, -0.22 + int(i / 5) * 0.46)), 0.2, 9, 5 if i % 3 else 0)
	return k


func _hedge_box() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var stone := Color("bdb7ad")
	# Precast tub: it stands back on its foot, swells upwards and ends in a rolled lip.
	k.kind = CityMesh.STONE
	k.box(t, 0, 0, 0, 2.3, 0.08, 0.76, CityMesh.shade(stone, -0.45))
	_cut_box(k, t, 0.07, 0.36, Vector2(2.4, 0.84), Vector2(2.5, 0.95), 0.07, stone, false)
	_cut_box(k, t, 0.43, 0.07, Vector2(2.62, 1.07), Vector2(2.62, 1.07), 0.09, Color("ccc6bb"), false)
	_cut_box(k, t, 0.5, 0.04, Vector2(2.62, 1.07), Vector2(2.52, 0.97), 0.07, Color("d6d0c5"))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0.5, 0, 2.3, 0.07, 0.75, Color("5a4a3e"))
	# Glazed tiles set between ribs on both long sides, one of them long gone.
	var lean := Basis(Vector3.RIGHT, -0.15)
	for turn: float in [0.0, PI]:
		var f := _face(turn) * Transform3D(lean, Vector3(0, 0.25, -0.452))
		k.kind = CityMesh.STONE
		for i in 4:
			k.trim_box(f, -1.02 + i * 0.68, -0.17, -0.015, 0.12, 0.34, 0.05, CityMesh.shade(stone, 0.12))
		k.kind = CityMesh.PAINT
		for i in 9:
			if i == 7 and turn == 0.0:
				continue
			var c := Vector3(-0.68 + (i / 3) * 0.68 + (i % 3 - 1) * 0.17, 0.01, -0.012)
			k.quad(f * (c + Vector3(0, -0.085, 0)), f * (c + Vector3(-0.085, 0, 0)), f * (c + Vector3(0, 0.085, 0)), f * (c + Vector3(0.085, 0, 0)), Color("2f8f98") if i % 3 != 1 else Color("e58a72"))
	return k


func _tiers() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var stone := Color("b9b3a9")
	for i in 3:
		var z := -0.55 + i * 0.55
		var top := 0.3 * (i + 1)
		# The riser stands back under its tread, which leaves a dark line for the feet.
		k.kind = CityMesh.STONE
		_plate(k, t, 0, 0, z - 0.215, 3.0, top - 0.09, CityMesh.shade(stone, -0.12))
		k.box(t, 0, top - 0.09, z, 3.0, 0.07, 0.55, CityMesh.shade(stone, 0.12))
		k.kind = CityMesh.WOOD
		for n in 3:
			var slat: Color = [Color("a57f5c"), Color("b58d67"), Color("9a7452")][(n + i) % 3]
			# Only the top row is ever seen from behind.
			if i == 2:
				k.box(t, 0, top, z - 0.175 + n * 0.165, 3.0, 0.05, 0.145, slat)
			else:
				k.trim_box(t, 0, top, z - 0.175 + n * 0.165, 3.0, 0.05, 0.145, slat)
		k.kind = CityMesh.PAINT
		for x: float in [-1.2, 0.0, 1.2]:
			k.trim_box(t, x, top - 0.03, z - 0.265, 0.06, 0.06, 0.03, Color("8f98a2"))
		k.kind = CityMesh.NEON
		for x: float in [-0.6, 0.6]:
			_plate(k, t, x, top - 0.17, z - 0.225, 0.16, 0.045, Color("ffe2a0"))
	k.kind = CityMesh.STONE
	_plate(k, _face(PI), 0, 0, -0.795, 3.0, 0.81, CityMesh.shade(stone, -0.12))
	# Cheek walls step with the seats; each carries a brass seat mark.
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var z := -0.55 + i * 0.55
			k.kind = CityMesh.STONE
			k.box(t, s * 1.55, 0, z, 0.1, 0.3 * (i + 1) + 0.03, 0.55, stone)
			k.box(t, s * 1.55, 0.3 * (i + 1) + 0.03, z, 0.12, 0.05, 0.57, CityMesh.shade(stone, 0.18))
			k.kind = CityMesh.PAINT
			_plate(k, t, s * 1.55, 0.3 * (i + 1) - 0.1, z - 0.285, 0.07, 0.07, Color("d9a854"))
	return k


func _kiosk() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var slate := Color("5c6d72")
	var cream := Color("d5cfc3")
	var teal := Color("2f8f98")
	var brass := Color("d9a854")
	var timber := Color("a57f5c")
	k.box(t, 0, 0, 0, 2.14, 0.12, 1.34, INK)
	k.kind = CityMesh.METAL
	_cut_box(k, t, 0.1, 0.88, Vector2(2.3, 1.5), Vector2(2.3, 1.5), 0.08, slate, false)
	k.box(t, 0, 1.0, 0.61, 2.3, 1.46, 0.3, Color("4c5a60"))
	# Counter front: three panels between ribs, the house key on the middle one, a rail for tired feet.
	for i in 3:
		k.trim_box(t, -0.7 + i * 0.7, 0.24, -0.765, 0.58, 0.62, 0.03, teal if i == 1 else Color("6e8085"))
	k.kind = CityMesh.PAINT
	for i in 4:
		k.trim_box(t, -1.05 + i * 0.7, 0.12, -0.775, 0.08, 0.84, 0.05, CityMesh.shade(slate, -0.3))
	_key_mark(k, t.translated(Vector3(0, 0.56, -0.785)), 0.42, cream)
	k.strut(Vector3(-1.12, 0.22, -0.88), Vector3(1.12, 0.22, -0.88), 0.045, 0.045, brass)
	for x: float in [-1.05, 0.0, 1.05]:
		k.box(t, x, 0.2, -0.83, 0.05, 0.05, 0.12, INK)
	var top := t.translated(Vector3(0, 0, -0.1))
	_cut_box(k, top, 0.94, 0.06, Vector2(2.34, 1.54), Vector2(2.44, 1.64), 0.1, timber, false, true)
	_cut_box(k, top, 1.0, 0.08, Vector2(2.5, 1.7), Vector2(2.5, 1.7), 0.12, cream)
	for s: float in [-1.0, 1.0]:
		var side := _face(-s * PI / 2)
		k.trim_box(side, s * 0.1, 0.3, -1.16, 0.9, 0.5, 0.03, Color("4c5a60"))
		for i in 4:
			k.trim_box(side, s * 0.1, 0.36 + i * 0.11, -1.185, 0.8, 0.045, 0.03, Color("8c9a9d"))
		# Turned posts on brass collars, braced to the eaves.
		var foot := Vector3(s * 1.08, 1.08, -0.62)
		k.cylinder(t.translated(foot), 0.055, 0.055, 1.4, 8, teal, false)
		for y: float in [0.0, 1.12]:
			k.cylinder(t.translated(foot + Vector3(0, y, 0)), 0.085, 0.07, 0.07, 8, brass)
		k.strut(foot + Vector3(0, 1.12, 0), foot + Vector3(-s * 0.3, 1.38, 0), 0.045, 0.045, teal)
		k.strut(foot + Vector3(0, 1.12, 0), foot + Vector3(0, 1.38, 0.3), 0.045, 0.045, teal)
	# Roof: eaves board, hipped metal with ribs, and a vent lantern on top.
	k.box(t, 0, 2.43, 0, 2.5, 0.04, 1.76, CityMesh.shade(cream, -0.25))
	_cut_box(k, t, 2.45, 0.12, Vector2(2.66, 1.86), Vector2(2.7, 1.9), 0.16, cream)
	k.kind = CityMesh.METAL
	_cut_box(k, t, 2.57, 0.34, Vector2(2.56, 1.76), Vector2(1.5, 0.7), 0.14, slate)
	k.kind = CityMesh.PAINT
	for z: float in [-1.0, 1.0]:
		for i in 5:
			var x := -1.0 + i * 0.5
			k.strut(Vector3(x, 2.59, z * 0.87), Vector3(x * 0.62, 2.92, z * 0.34), 0.05, 0.05, CityMesh.shade(slate, 0.15))
	_cut_box(k, t, 2.9, 0.17, Vector2(0.86, 0.5), Vector2(0.86, 0.5), 0.08, cream, false)
	for turn: float in [0.0, PI]:
		for i in 2:
			k.trim_box(_face(turn), 0, 2.94 + i * 0.065, -0.26, 0.6, 0.04, 0.03, INK)
	_cut_box(k, t, 3.07, 0.12, Vector2(1.02, 0.66), Vector2(0.6, 0.24), 0.1, teal, true, true)
	# The brass key over the counter is the sign you look for across the square.
	_key(k, t.translated(Vector3(0, 2.62, -0.8)), 0.62, brass)
	k.kind = CityMesh.NEON
	k.box(t, 0, 2.47, -0.95, 2.4, 0.05, 0.04, Color("5fe0e6"))
	k.kind = CityMesh.PAINT
	# Striped awning with a scalloped hem, seen from below as well.
	for i in 9:
		var a := -1.215 + i * 0.27
		var b := a + 0.27
		var c := Color("e9e4d8") if i % 2 else Color("e0a23c")
		var under := CityMesh.shade(c, -0.3)
		var line: Array[Vector2] = [Vector2(2.45, -0.88), Vector2(2.31, -1.04), Vector2(2.2, -1.045)]
		for n in 2:
			var p := line[n]
			var q := line[n + 1]
			k.quad(Vector3(b, q.x, q.y), Vector3(a, q.x, q.y), Vector3(a, p.x, p.y), Vector3(b, p.x, p.y), c)
			k.quad(Vector3(a, q.x, q.y), Vector3(b, q.x, q.y), Vector3(b, p.x, p.y), Vector3(a, p.x, p.y), under)
		var tip := Vector3(a + 0.135, 2.11, -1.045)
		k.tri(Vector3(a, 2.2, -1.045), Vector3(b, 2.2, -1.045), tip, c)
		k.tri(Vector3(b, 2.2, -1.045), Vector3(a, 2.2, -1.045), tip, under)
	# Back wall: price boards with written lines, and a shelf of lidded jars.
	for i in 3:
		var x := -0.72 + i * 0.72
		var paper: Color = [Color("e0a23c"), Color("d8d4cb"), Color("2f9fa0")][i]
		k.trim_box(t, x, 1.76, 0.42, 0.6, 0.52, 0.05, INK)
		_plate(k, t, x, 1.79, 0.388, 0.54, 0.46, paper)
		_plate(k, t, x + 0.12, 2.02, 0.38, 0.2, 0.16, CityMesh.shade(paper, -0.45))
		for n in 3:
			_plate(k, t, x + (0.0 if n else -0.05), 1.84 + n * 0.08, 0.38, 0.42 - (0.24 if n == 2 else n * 0.08), 0.03, CityMesh.shade(paper, -0.55))
		k.box(t, x, 1.4, 0.36, 0.7, 0.04, 0.18, timber)
		k.strut(Vector3(x, 1.4, 0.3), Vector3(x, 1.22, 0.44), 0.05, 0.04, INK)
		for n in 4:
			var jar := t.translated(Vector3(x - 0.24 + n * 0.16, 1.44, 0.36))
			var h := 0.15 + 0.05 * ((i + n) % 2)
			_half_round(k, jar, 0.0, h, 0.058, 0.058, [Color("d9573f"), Color("f0c04c"), Color("e9e4d8"), Color("6fae58")][(i + n) % 4])
			_half_round(k, jar, h, 0.04, 0.064, 0.05, brass)
	# Counter: sloped till, tray of buns with its price card, stacked cups and the tea urn.
	k.trim_box(t, 0.82, 1.08, -0.33, 0.4, 0.08, 0.36, INK)
	_extrude(k, t, PackedVector2Array([Vector2(-0.5, 1.16), Vector2(-0.48, 1.22), Vector2(-0.3, 1.36), Vector2(-0.18, 1.36), Vector2(-0.18, 1.16)]), 0.65, 0.99, Color("4a5a61"))
	k.box(t, 0.82, 1.36, -0.24, 0.3, 0.15, 0.06, Color("3a474d"))
	k.trim_box(t, 0.82, 1.385, -0.275, 0.25, 0.1, 0.01, Color("bff5ee"))
	for n in 3:
		k.beam(t * Transform3D(Basis(Vector3.RIGHT, 0.65), Vector3(0.73 + n * 0.09, 1.295, -0.395)), Vector3(0.06, 0.03, 0.11), cream)
	k.box(t, 0.0, 1.08, -0.5, 0.8, 0.04, 0.4, timber)
	for n in 6:
		k.cylinder(t.translated(Vector3(-0.27 + (n % 3) * 0.27, 1.12, -0.6 + int(n / 3) * 0.2)), 0.095, 0.05, 0.085, 6, Color("d99650"), true, Color("eeb56c"))
	k.beam(t * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.3, 1.18, -0.74)), Vector3(0.17, 0.12, 0.015), Color("fff6e2"))
	k.beam(t * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.3, 1.18, -0.75)), Vector3(0.09, 0.035, 0.015), Color("e2543b"))
	for n in 3:
		k.cylinder(t.translated(Vector3(-0.62, 1.08 + n * 0.07, -0.62)), 0.06, 0.045, 0.1, 7, [Color("d9573f"), cream, Color("2f9fa0")][n])
	var urn := t.translated(Vector3(-0.88, 1.08, -0.3))
	k.cylinder(urn, 0.13, 0.1, 0.06, 10, INK)
	k.cylinder(urn.translated(Vector3(0, 0.06, 0)), 0.14, 0.15, 0.3, 10, brass, false, CityMesh.shade(brass, 0.2))
	k.cylinder(urn.translated(Vector3(0, 0.36, 0)), 0.17, 0.05, 0.12, 10, CityMesh.shade(brass, 0.1))
	k.box(urn, 0, 0.47, 0, 0.05, 0.06, 0.05, INK)
	k.box(urn, 0, 0.12, -0.18, 0.05, 0.05, 0.12, INK)
	# Two shaded lamps over the counter.
	for x: float in [-0.5, 0.5]:
		k.box(t, x, 2.24, -0.4, 0.03, 0.2, 0.03, INK)
		k.cylinder(t.translated(Vector3(x, 2.12, -0.4)), 0.15, 0.05, 0.13, 8, Color("e2543b"))
		k.under(t.translated(Vector3(x, 2.12, -0.4)), 0.15, Color("e2543b"), 8)
		k.kind = CityMesh.NEON
		k.box(t, x, 2.08, -0.4, 0.09, 0.05, 0.09, Color("ffe2a0"))
		k.kind = CityMesh.PAINT
	# Behind: the way in, with its step, handle and vent, and the meter beside it.
	var rear := _face(PI)
	k.trim_box(rear, -0.4, 0.14, -0.765, 0.86, 2.16, 0.03, INK)
	k.kind = CityMesh.METAL
	k.trim_box(rear, -0.4, 0.17, -0.785, 0.76, 2.08, 0.03, teal)
	k.kind = CityMesh.PAINT
	k.trim_box(rear, -0.1, 1.1, -0.82, 0.05, 0.22, 0.05, brass)
	for i in 4:
		k.trim_box(rear, -0.4, 1.76 + i * 0.09, -0.81, 0.5, 0.05, 0.03, CityMesh.shade(teal, -0.4))
	k.box(rear, -0.4, 0, -0.84, 0.8, 0.1, 0.2, INK)
	k.trim_box(rear, 0.6, 1.3, -0.8, 0.36, 0.48, 0.1, Color("9aa3a6"))
	_disc(k, rear * Vector3(0.6, 1.62, -0.856), 0.09, cream, PI)
	k.trim_box(rear, 0.6, 1.78, -0.77, 0.05, 0.66, 0.05, INK)
	return k


func _bins() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	# Pair on a shared skid: cans go through the round mouth, paper through the slot.
	k.box(t, 0, 0.02, -0.18, 1.26, 0.06, 0.08, INK)
	k.box(t, 0, 0.02, 0.18, 1.26, 0.06, 0.08, INK)
	for i in 2:
		var b := t.translated(Vector3(-0.32 + i * 0.64, 0, 0))
		var c := Color("9b9c9a") if i else Color("5c7480")
		var accent := Color("6fae58") if i else Color("e0a23c")
		k.kind = CityMesh.METAL
		_cut_box(k, b, 0.08, 0.74, Vector2(0.5, 0.48), Vector2(0.57, 0.55), 0.07, c, false)
		k.trim_box(b * Transform3D(Basis(Vector3.RIGHT, -0.045), Vector3.ZERO), 0, 0.17, -0.262, 0.38, 0.52, 0.03, CityMesh.shade(c, 0.12))
		# Hood with a leaning face, so the rain stays out.
		k.kind = CityMesh.PAINT
		_extrude(k, b, PackedVector2Array([Vector2(-0.3, 0.8), Vector2(-0.3, 0.86), Vector2(-0.2, 1.09), Vector2(-0.12, 1.13), Vector2(0.2, 1.13), Vector2(0.28, 1.07), Vector2(0.3, 0.98), Vector2(0.3, 0.8)]), -0.305, 0.305, INK, true)
		k.trim_box(b, 0, 0.79, -0.305, 0.63, 0.05, 0.03, accent)
		var lean := b * Transform3D(Basis(Vector3.RIGHT, 0.41), Vector3(0, 0.975, -0.252))
		if i:
			_disc(k, lean * Vector3(0, 0, -0.012), 0.1, Color("16121a"))
			_ring(k, lean, 0.125, 0.04, 0.035, 10, accent)
		else:
			k.trim_box(lean, 0, -0.06, -0.01, 0.46, 0.12, 0.02, Color("16121a"))
			k.beam(lean * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.05, -0.05)), Vector3(0.48, 0.02, 0.1), accent)
		for s: float in [-1.0, 1.0]:
			k.trim_box(b * _face(-s * PI / 2), 0, 0.64, -0.29, 0.22, 0.05, 0.05, INK)
		for y: float in [0.24, 0.56]:
			k.trim_box(b, -0.19, y, -0.285, 0.05, 0.08, 0.05, INK)
		k.trim_box(b, 0.14, 0.42, -0.295, 0.06, 0.09, 0.04, Color("d9a854"))
		# Mark: ring for cans, two sheets for paper.
		if i:
			_ring(k, b * Transform3D(Basis(Vector3.RIGHT, -0.045), Vector3(-0.02, 0.44, -0.296)), 0.1, 0.04, 0.012, 10, Color("f1efe6"))
		else:
			k.trim_box(b, -0.05, 0.36, -0.29, 0.13, 0.16, 0.02, CityMesh.shade(c, 0.45))
			k.trim_box(b, 0.0, 0.33, -0.298, 0.13, 0.16, 0.02, Color("f1efe6"))
	# Somebody found the can bin full.
	k.cylinder(t.translated(Vector3(0.42, 1.13, 0.04)), 0.04, 0.04, 0.13, 7, Color("e2543b"), true, Color("f0805f"))
	return k


func _parasol() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.cylinder(t, 0.3, 0.26, 0.07, 12, INK)
	k.cylinder(t.translated(Vector3(0, 0.07, 0)), 0.045, 0.04, 2.55, 8, Color("8a5a3c"))
	k.bead(Vector3(0, 2.66, 0), 0.07, Color("d9a854"), true)
	k.cylinder(t.translated(Vector3(0, 0.67, 0)), 0.6, 0.64, 0.035, 16, Color("8a5a3c"), false)
	k.cylinder(t.translated(Vector3(0, 0.705, 0)), 0.65, 0.65, 0.035, 16, Color("fff6e2"))
	# Two cups and a plate of buns.
	for i in 2:
		var cup := t.translated(Vector3(0.36 - i * 0.7, 0.74, 0.12 - i * 0.3))
		k.cylinder(cup, 0.1, 0.11, 0.015, 9, Color("8fc3cb"))
		k.cylinder(cup.translated(Vector3(0, 0.015, 0)), 0.045, 0.06, 0.09, 9, Color("fffaf0"))
		k.cylinder(cup.translated(Vector3(0, 0.106, 0)), 0.048, 0.048, 0.004, 9, Color("6b4030"))
		# The ear of the cup, turned to whoever sits there.
		var ear := cup.origin + Vector3(0.055 if i else -0.055, 0.062, 0)
		for n in 3:
			var a := -PI * 0.4 + n * PI * 0.27
			var b := a + PI * 0.27
			var side := 1.0 if i else -1.0
			k.strut(ear + Vector3(side * cos(a), sin(a), 0) * 0.03, ear + Vector3(side * cos(b), sin(b), 0) * 0.03, 0.014, 0.018, Color("fffaf0"), Vector3.BACK)
	k.cylinder(t.translated(Vector3(-0.05, 0.74, 0.34)), 0.14, 0.17, 0.02, 10, Color("e58a72"))
	for i in 3:
		k.bead(Vector3(-0.05 + cos(i * 2.1) * 0.07, 0.8, 0.34 + sin(i * 2.1) * 0.07), 0.065, Color("e3a35c"), true)
	for i in 10:
		var a := TAU * i / 10
		var b := TAU * (i + 1) / 10
		var c := Color.WHITE if i % 2 else Color("f58f6c")
		var pa := Vector3(cos(a) * 1.5, 2.05, sin(a) * 1.5)
		var pb := Vector3(cos(b) * 1.5, 2.05, sin(b) * 1.5)
		k.tri(Vector3(0, 2.6, 0), pb, pa, c)
		k.tri(Vector3(0, 2.57, 0), pa, pb, CityMesh.shade(c, -0.3))
		var hem := (pa + pb) / 2 - Vector3(0, 0.26, 0)
		k.quad(pb, hem, pa, (pa + pb) / 2, CityMesh.shade(c, -0.1))
		k.strut(Vector3(0, 2.2, 0), pa + Vector3(0, 0.02, 0), 0.02, 0.02, Color("8a5a3c"))
	for i in 3:
		var a := TAU * i / 3
		var stool := t.translated(Vector3(cos(a) * 1.05, 0, sin(a) * 1.05))
		k.cylinder(stool, 0.17, 0.12, 0.36, 10, CityMesh.shade(Color("2f8086"), -0.2), false, Color("2f8086"))
		k.cylinder(stool.translated(Vector3(0, 0.36, 0)), 0.22, 0.23, 0.05, 12, Color("8a5a3c"), false)
		k.cylinder(stool.translated(Vector3(0, 0.41, 0)), 0.22, 0.19, 0.06, 12, Color("f58f6c"))
	return k


func _stone_lamp() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var stone := Color("c8c6c3")
	k.box(t, 0, 0, 0, 0.7, 0.2, 0.7, stone)
	k.cylinder(t.translated(Vector3(0, 0.2, 0)), 0.17, 0.14, 0.8, 8, stone)
	k.box(t, 0, 1.0, 0, 0.6, 0.12, 0.6, stone)
	k.box(t, 0, 1.125, 0, 0.42, 0.39, 0.42, Color("ffe6a0"))
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]:
			k.box(t, x, 1.12, z, 0.1, 0.4, 0.1, stone)
	k.cylinder(t * Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 1.52, 0)), 0.62, 0.12, 0.32, 4, CityMesh.shade(stone, -0.2))
	k.ball(t.translated(Vector3(0, 1.9, 0)), Vector3.ONE * 0.1, 6, 4, stone)
	return k


## Folding pavement board with chalk lines.
func _board() -> CityMesh:
	var k := CityMesh.new()
	for s: float in [-1.0, 1.0]:
		# Both leaves lean in and meet at the hinge.
		var t := Transform3D(Basis(Vector3.RIGHT, s * -0.17), Vector3(0, 0, s * 0.2))
		for x: float in [-0.29, 0.29]:
			k.box(t, x, 0, 0, 0.06, 0.9, 0.06, Color("b8764c"))
		k.box(t, 0, 0.9, 0, 0.66, 0.08, 0.07, Color("c98a58"))
		k.box(t, 0, 0.12, 0, 0.6, 0.06, 0.055, Color("b8764c"))
		k.box(t, 0, 0.17, 0, 0.54, 0.74, 0.035, Color("2f4a4a"))
		# Chalk: a winding key over two prices.
		var z := s * 0.022
		var chalk := Color("fff6e2")
		var out := Basis(Vector3.RIGHT, s * PI / 2)
		for x: float in [-0.08, 0.08]:
			k.cylinder(t * Transform3D(out, Vector3(x, 0.74, z)), 0.075, 0.075, 0.004, 10, Color("ffd45c"))
			k.cylinder(t * Transform3D(out, Vector3(x, 0.74, z + s * 0.004)), 0.04, 0.04, 0.003, 8, Color("2f4a4a"))
		k.box(t, 0, 0.53, z, 0.035, 0.17, 0.012, Color("ffd45c"))
		k.box(t, 0.03, 0.53, z, 0.07, 0.03, 0.012, Color("ffd45c"))
		for i in 2:
			k.box(t, -0.09, 0.27 + i * 0.11, z, 0.26, 0.03, 0.01, chalk)
			k.box(t, 0.17, 0.265 + i * 0.11, z, 0.1, 0.045, 0.01, Color("f0805f"))
	k.box(Transform3D.IDENTITY, 0.27, 0.36, 0, 0.025, 0.025, 0.26, INK)
	for x: float in [-0.2, 0.2]:
		k.box(Transform3D.IDENTITY, x, 0.94, 0, 0.1, 0.05, 0.12, Color("d9a854"))
	return k


static var _kit := {}

## Street furniture baked into the city's own chunks, so it costs no draw of its own. Front towards -Z.
static func kit(id: String) -> CityMesh:
	if not _kit.has(id):
		var k := CityMesh.new()
		match id:
			"guard": _guard(k)
			"hydrant": _hydrant(k)
			"cabinet": _cabinet(k)
			"capsules": _capsules(k)
			"papers": _papers(k)
			"cart": _cart(k)
			"tools": _tool_cart(k)
			"banner": _banner(k)
			"rack": _rack(k)
			"cover": _cover(k)
			"lean_to": _lean_to(k)
			"glasshouse": _glasshouse(k)
			"timetable": _timetable(k)
			"ticket_post": _ticket_post(k)
			"hoops": _hoops(k)
			"litter": _litter(k)
			"tub": _tub(k)
		_kit[id] = k
	return _kit[id]


## Two metres of kerb railing with a wave between its bars.
static func _guard(k: CityMesh) -> void:
	var teal := Color("2f8086")
	var t := Transform3D.IDENTITY
	for x: float in [-0.95, 0.95]:
		k.cylinder(t.translated(Vector3(x, 0, 0)), 0.09, 0.08, 0.06, 8, INK)
		k.cylinder(t.translated(Vector3(x, 0.06, 0)), 0.045, 0.045, 0.82, 8, teal, false)
		k.bead(Vector3(x, 0.92, 0), 0.07, Color("d9a854"), true)
	k.box(t, 0, 0.78, 0, 1.9, 0.055, 0.055, teal)
	k.box(t, 0, 0.26, 0, 1.9, 0.045, 0.045, teal)
	var last := Vector3(-0.92, 0.53, 0)
	for i in range(1, 13):
		var next := Vector3(-0.92 + i * 1.84 / 12, 0.53 + sin(i * TAU / 6) * 0.17, 0)
		k.strut(last, next, 0.035, 0.035, Color("f1efe6"), Vector3.BACK)
		last = next


static func _hydrant(k: CityMesh) -> void:
	var red := Color("e2543b")
	var brass := Color("d9a854")
	var t := Transform3D.IDENTITY
	k.cylinder(t, 0.19, 0.18, 0.07, 10, INK)
	k.cylinder(t.translated(Vector3(0, 0.07, 0)), 0.125, 0.115, 0.46, 10, CityMesh.shade(red, -0.12), false, red)
	k.cylinder(t.translated(Vector3(0, 0.53, 0)), 0.165, 0.165, 0.05, 10, red)
	k.cylinder(t.translated(Vector3(0, 0.58, 0)), 0.135, 0.05, 0.12, 10, CityMesh.shade(red, 0.12))
	k.box(t, 0, 0.7, 0, 0.06, 0.06, 0.06, brass)
	for turn: float in [-PI / 2, 0.0, PI / 2]:
		var out := t * Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.38, 0))
		k.cylinder(out, 0.06, 0.06, 0.17, 8, red, false)
		k.cylinder(out.translated_local(Vector3(0, 0.16, 0)), 0.08, 0.07, 0.05, 8, brass)
	k.cylinder(t.translated(Vector3(0, 0.2, 0)), 0.128, 0.126, 0.05, 10, Color("fff6e2"), false)


## Junction box of the winding mains.
static func _cabinet(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var green := Color("6d958c")
	k.box(t, 0, 0, 0, 1.0, 0.1, 0.42, Color("b9b3a9"))
	k.kind = CityMesh.METAL
	k.box(t, 0, 0.1, 0, 0.94, 1.08, 0.36, green)
	k.box(t, 0, 1.18, 0, 1.02, 0.07, 0.44, CityMesh.shade(green, 0.14))
	k.kind = CityMesh.PAINT
	for s: float in [-1.0, 1.0]:
		k.trim_box(t, s * 0.235, 0.16, -0.19, 0.44, 0.96, 0.025, CityMesh.shade(green, 0.07))
		for i in 3:
			k.trim_box(t, s * 0.235, 0.22 + i * 0.05, -0.21, 0.3, 0.02, 0.02, CityMesh.shade(green, -0.4))
	k.trim_box(t, 0.05, 0.62, -0.215, 0.035, 0.14, 0.03, INK)
	# Warning plate with a bolt, and the number of the box.
	k.trim_box(t, -0.235, 0.74, -0.205, 0.22, 0.22, 0.015, Color("ffc94a"))
	k.strut(Vector3(-0.21, 0.93, -0.22), Vector3(-0.255, 0.85, -0.22), 0.03, 0.008, INK, Vector3.BACK)
	k.strut(Vector3(-0.255, 0.85, -0.22), Vector3(-0.21, 0.85, -0.22), 0.025, 0.008, INK, Vector3.BACK)
	k.strut(Vector3(-0.21, 0.85, -0.22), Vector3(-0.255, 0.77, -0.22), 0.025, 0.008, INK, Vector3.BACK)
	k.trim_box(t, 0.26, 0.88, -0.205, 0.2, 0.09, 0.015, Color("fff6e2"))
	# The back is what the street sees: a bolted service panel with louvres, the cable duct at its foot, a label
	# and a lifting eye at each end of the roof. Grilles breathe on both flanks.
	var back := _face(PI)
	k.trim_box(back, 0, 0.16, -0.19, 0.8, 0.96, 0.02, CityMesh.shade(green, 0.07))
	for i in 5:
		_plate(k, back, 0.12, 0.74 + i * 0.062, -0.202, 0.46, 0.028, CityMesh.shade(green, -0.4))
	for x: float in [-0.36, 0.36]:
		for y: float in [0.2, 1.06]:
			_plate(k, back, x, y, -0.202, 0.035, 0.035, CityMesh.shade(green, -0.45))
	k.trim_box(back, -0.2, 0.36, -0.205, 0.26, 0.2, 0.01, Color("fff6e2"))
	k.kind = CityMesh.PLAIN
	_plate(k, back, -0.28, 0.4, -0.212, 0.07, 0.12, Color("2f8086"))
	for i in 3:
		_plate(k, back, -0.16, 0.39 + i * 0.05, -0.212, 0.13 - i * 0.02, 0.016, Color("4a4d52"))
	k.kind = CityMesh.PAINT
	k.trim_box(back, 0.3, 0.1, -0.2, 0.16, 0.3, 0.04, Color("8f98a2"))
	k.trim_box(back, 0.3, 0.4, -0.2, 0.2, 0.035, 0.04, Color("6b727c"))
	for s: float in [-1.0, 1.0]:
		var flank := _face(s * PI / 2)
		k.trim_box(flank, 0, 0.5, -0.474, 0.22, 0.4, 0.012, CityMesh.shade(green, 0.07))
		for i in 5:
			_plate(k, flank, 0, 0.54 + i * 0.07, -0.488, 0.17, 0.03, CityMesh.shade(green, -0.4))
		k.box(t, s * 0.4, 1.2, 0, 0.07, 0.05, 0.035, Color("5c6672"))


## Times of the trams on a post with a small roof, the same on both sides: rows of figures, the next one in amber.
static func _timetable(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var navy := Color("23405e")
	for x: float in [-0.36, 0.36]:
		k.box(t, x, 0, 0, 0.07, 1.86, 0.07, INK)
		k.box(t, x, 0, 0, 0.18, 0.06, 0.24, INK)
	k.box(t, 0, 0.72, 0, 0.7, 1.0, 0.07, navy)
	k.box(t, 0, 1.84, 0, 0.98, 0.06, 0.3, Color("2f8086"))
	for turn: float in [0.0, PI]:
		var f := _face(turn)
		_plate(k, f, 0, 0.76, -0.04, 0.6, 0.72, Color("f4efe4"))
		_plate(k, f, 0, 1.5, -0.04, 0.6, 0.18, Color("2f8086"))
		CityArena._crest(k, f * Transform3D(Basis(), Vector3(0.2, 1.585, -0.046)), 0.055, 1, Color("fff6e2"))
		_plate(k, f, -0.08, 1.57, -0.046, 0.3, 0.04, Color("fff6e2"))
		for n in 6:
			if n == 1:
				_plate(k, f, 0, 1.37 - n * 0.11, -0.044, 0.56, 0.09, Color("ffb83d"))
			for c in 3:
				_plate(k, f, 0.18 - c * 0.18, 1.4 - n * 0.11, -0.05, 0.12, 0.03, navy)


## Reader for the cards of the cup: a leaning head with a lit slot on a coral post, and a ring to hold the queue rope.
static func _ticket_post(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var coral := Color("d9603f")
	k.box(t, 0, 0, 0, 0.44, 0.06, 0.4, INK)
	k.box(t, 0, 0.06, 0.04, 0.24, 0.86, 0.18, coral)
	k.box(t, 0, 0.3, 0.04, 0.26, 0.08, 0.2, Color("fff6e2"))
	var head := Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 1.04, 0))
	k.beam(head, Vector3(0.42, 0.46, 0.2), Color("e9ecee"))
	k.beam(head, Vector3(0.46, 0.06, 0.24), coral)
	_plate(k, head, 0, 0.05, -0.105, 0.32, 0.14, Color("23405e"))
	_plate(k, head * _face(PI), 0, 0.05, -0.105, 0.34, 0.13, Color("23405e"))
	for n in 3:
		_plate(k, head * _face(PI), 0, -0.19 + n * 0.045, -0.105, 0.24, 0.02, Color("8b949c"))
	k.kind = CityMesh.NEON
	_plate(k, head, 0, 0.09, -0.11, 0.24, 0.05, Color("5fe0e6"))
	_plate(k, head, 0, -0.15, -0.105, 0.22, 0.035, Color("ffb83d"))
	k.kind = CityMesh.PAINT
	for turn: float in [0.0, PI]:
		_key_mark(k, _face(turn) * Transform3D(Basis(), Vector3(0, 0.62, -0.135 if turn > 0.0 else -0.055)), 0.18, Color("fff6e2"))


## Three hoops to lock a bike to, on one rail, with the brass caps the town gives its ironwork.
static func _hoops(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var teal := Color("2f8086")
	k.box(t, 0, 0, 0, 1.5, 0.05, 0.1, INK)
	for n in 3:
		var x := (n - 1) * 0.6
		var last := Vector3(x, 0.05, -0.3)
		for i in 7:
			var a := PI * i / 6
			var next := Vector3(x, 0.52 + sin(a) * 0.28, -cos(a) * 0.3)
			k.strut(last, next, 0.055, 0.055, teal, Vector3.RIGHT)
			last = next
		k.strut(last, Vector3(x, 0.05, 0.3), 0.055, 0.055, teal, Vector3.RIGHT)
		k.box(t, x, 0.3, 0, 0.04, 0.05, 0.6, Color("d9a854"))
		for z: float in [-0.3, 0.3]:
			k.box(t, x, 0, z, 0.13, 0.05, 0.13, INK)


## Litter drum of the stadium: slatted belly, coral lid with a mouth on each side.
static func _litter(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	k.cylinder(t, 0.3, 0.3, 0.07, 10, INK)
	k.cylinder(t.translated(Vector3(0, 0.07, 0)), 0.26, 0.28, 0.68, 10, Color("4d5a63"), false)
	for n in 10:
		var a := TAU * (n + 0.5) / 10
		k.box(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 0.275), 0, 0.1, 0, 0.1, 0.62, 0.035, Color("c98a58"))
	k.cylinder(t.translated(Vector3(0, 0.75, 0)), 0.31, 0.31, 0.05, 10, INK, false)
	k.cylinder(t.translated(Vector3(0, 0.8, 0)), 0.29, 0.29, 0.2, 10, Color("d9603f"), false)
	k.cylinder(t.translated(Vector3(0, 1.0, 0)), 0.32, 0.12, 0.12, 10, Color("d9603f"))
	for turn: float in [0.0, PI]:
		_plate(k, _face(turn), 0, 0.84, -0.292, 0.26, 0.11, INK)


## Round concrete tub with a small clipped tree-form of leaves and a band in the colours of the cup.
static func _tub(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	k.cylinder(t, 0.34, 0.46, 0.5, 10, Color("a9a39a"), false, Color("cfcac0"))
	k.cylinder(t.translated(Vector3(0, 0.5, 0)), 0.49, 0.49, 0.08, 10, Color("d8d3c9"), false)
	k.cylinder(t.translated(Vector3(0, 0.26, 0)), 0.415, 0.435, 0.09, 10, Color("d9603f"), false)
	k.kind = CityMesh.PLAIN
	k.cylinder(t.translated(Vector3(0, 0.44, 0)), 0.46, 0.46, 0.08, 10, Color("5e4a40"))
	k.kind = CityMesh.PAINT
	for n in 3:
		var a := TAU * n / 3
		CityBuildings.greens(k, t.translated(Vector3(cos(a) * 0.2, 0.52, sin(a) * 0.2)), 0.42, 10, n)
	CityBuildings.greens(k, t.translated(Vector3(0, 0.62, 0)), 0.5, 10, 9)


## Twin columns of capsule machines: a globe of toys above, crank and chute below.
static func _capsules(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var tints: Array[Color] = [Color("e2543b"), Color("ffc94a"), Color("2f9fa8"), Color("fff6e2"), Color("7be06a"), Color("ff8fb0")]
	k.box(t, 0, 0, 0, 1.0, 0.1, 0.44, INK)
	for column in 2:
		for row in 2:
			var c := t.translated(Vector3(-0.25 + column * 0.5, 0.1 + row * 0.66, 0))
			var paint: Color = [Color("e2543b"), Color("2f9fa8"), Color("ffb83d"), Color("7d5bb0")][column + row * 2]
			k.kind = CityMesh.METAL
			k.box(c, 0, 0, 0, 0.47, 0.3, 0.42, paint)
			k.kind = CityMesh.PAINT
			k.box(c, 0, 0.3, 0.03, 0.45, 0.3, 0.34, Color("bfe6ea"))
			k.box(c, 0, 0.6, 0, 0.47, 0.06, 0.42, CityMesh.shade(paint, 0.15))
			for i in 9:
				# Round capsules, tinted below and clear above, each rolled its own way.
				var ball := Vector3(-0.15 + (i % 4) * 0.1 + (0.05 if i > 3 else 0.0), 0.35 + (i / 4) * 0.082, -0.142)
				for n in 8:
					var a := TAU * n / 8 + i
					var b := TAU * (n + 1) / 8 + i
					k.tri(c * (ball + Vector3(0, 0, -0.03)), c * (ball + Vector3(cos(b), sin(b), 0) * 0.047), c * (ball + Vector3(cos(a), sin(a), 0) * 0.047), tints[(i * 5 + column + row) % 6] if n < 4 else Color("eefafa"))
			for s: float in [-1.0, 1.0]:
				k.box(c, s * 0.215, 0.3, -0.18, 0.035, 0.3, 0.04, CityMesh.shade(paint, -0.15))
			k.cylinder(c * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(-0.1, 0.17, -0.21)), 0.075, 0.07, 0.03, 10, Color("fff6e2"))
			k.beam(c * Transform3D(Basis(Vector3.BACK, 0.6 + column), Vector3(-0.1, 0.17, -0.25)), Vector3(0.12, 0.03, 0.03), INK)
			k.trim_box(c, 0.11, 0.05, -0.215, 0.15, 0.13, 0.02, INK)
			k.trim_box(c, 0.11, 0.21, -0.215, 0.13, 0.05, 0.02, Color("fff6e2"))


## Newspaper box, today's edition behind the glass.
static func _papers(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var coat := Color("ffb83d")
	for x: float in [-0.19, 0.19]:
		for z: float in [-0.14, 0.14]:
			k.box(t, x, 0, z, 0.05, 0.42, 0.05, INK)
	k.kind = CityMesh.METAL
	k.box(t, 0, 0.4, 0, 0.5, 0.62, 0.4, coat)
	k.kind = CityMesh.PAINT
	k.beam(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.06, 0)), Vector3(0.52, 0.07, 0.42), CityMesh.shade(coat, 0.18))
	k.trim_box(t, 0, 0.62, -0.205, 0.4, 0.34, 0.02, INK)
	k.trim_box(t, 0, 0.64, -0.22, 0.34, 0.28, 0.01, Color("f4efe4"))
	k.trim_box(t, 0, 0.86, -0.228, 0.28, 0.035, 0.008, INK)
	k.trim_box(t, -0.07, 0.7, -0.228, 0.14, 0.12, 0.008, Color("2f8f98"))
	for i in 4:
		k.trim_box(t, 0.09, 0.7 + i * 0.034, -0.228, 0.12, 0.014, 0.008, Color("8f98a2"))
	k.trim_box(t, 0, 0.53, -0.215, 0.24, 0.035, 0.04, INK)
	k.box(t, 0.18, 1.08, -0.05, 0.08, 0.1, 0.1, Color("8f98a2"))
	# Round the sides and the back: the band of the paper with its headline strip, the mark of the town, a
	# stacked bundle seen through the grille of the back, and rails that tie the legs.
	var band := Color("2f8f98")
	for s: float in [-1.0, 1.0]:
		var flank := _face(s * PI / 2)
		k.kind = CityMesh.PLAIN
		_plate(k, flank, 0, 0.78, -0.254, 0.4, 0.13, band)
		_plate(k, flank, 0, 0.815, -0.257, 0.3, 0.02, Color("f4efe4"))
		_plate(k, flank, -0.04, 0.855, -0.257, 0.22, 0.02, Color("f4efe4"))
		_plate(k, flank, 0, 0.47, -0.254, 0.4, 0.035, CityMesh.shade(coat, -0.25))
		k.kind = CityMesh.PAINT
		k.box(t, s * 0.19, 0.12, 0, 0.03, 0.03, 0.26, INK)
	k.box(t, 0, 0.12, 0.14, 0.36, 0.03, 0.03, INK)
	var back := _face(PI)
	k.kind = CityMesh.PLAIN
	_plate(k, back, 0, 0.78, -0.204, 0.5, 0.13, band)
	_key_mark(k, back.translated_local(Vector3(0, 0.845, -0.208)), 0.1, Color("f4efe4"))
	_plate(k, back, 0, 0.47, -0.204, 0.5, 0.035, CityMesh.shade(coat, -0.25))
	_plate(k, back, 0, 0.53, -0.204, 0.34, 0.2, Color("3f3a45"))
	for i in 4:
		_plate(k, back, 0, 0.545 + i * 0.045, -0.208, 0.3, 0.03, Color("f4efe4") if i % 2 else Color("d9d2c4"))
	k.kind = CityMesh.PAINT
	for x: float in [-0.21, 0.21]:
		k.trim_box(back, x, 0.96, -0.205, 0.05, 0.035, 0.008, INK)


## Hand truck with a delivery strapped on.
static func _cart(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var lean := Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.1, 0.05))
	for s: float in [-1.0, 1.0]:
		k.beam(lean * Transform3D(Basis(), Vector3(s * 0.21, 0.62, 0.2)), Vector3(0.045, 1.24, 0.045), Color("e2543b"))
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 0.3 + 0.035, 0.13, 0.26)), 0.13, 0.13, 0.07, 12, INK)
		# The tyre only has one cap, so a second one closes the face it leaves open.
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(s * 0.3 + 0.03, 0.13, 0.26)), 0.13, 0.13, 0.005, 12, INK)
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, s * -PI / 2), Vector3(s * 0.335, 0.13, 0.26)), 0.06, 0.06, 0.01, 8, Color("c5ced6"))
		k.box(t, s * 0.18, 0.11, 0.26, 0.2, 0.04, 0.04, Color("8f98a2"))
	for y: float in [0.35, 0.8, 1.2]:
		k.beam(lean * Transform3D(Basis(), Vector3(0, y, 0.2)), Vector3(0.42, 0.04, 0.04), Color("e2543b"))
	k.beam(lean * Transform3D(Basis(), Vector3(0, -0.03, 0)), Vector3(0.46, 0.025, 0.4), Color("8f98a2"))
	var y := 0.0
	for i in 3:
		var size: Vector3 = [Vector3(0.5, 0.36, 0.38), Vector3(0.44, 0.28, 0.34), Vector3(0.3, 0.2, 0.26)][i]
		var c: Color = [Color("c99a63"), Color("34508c"), Color("d9ae74")][i]
		k.box(lean, 0.03 * (i % 2), y, -0.03, size.x, size.y, size.z, c)
		k.trim_box(lean, 0.03 * (i % 2), y, -0.03 - size.z / 2 - 0.004, 0.07, size.y, 0.01, Color("fff6e2") if i == 1 else Color("9a6a42"))
		k.trim_box(lean, size.x * 0.28, y + size.y * 0.55, -0.03 - size.z / 2 - 0.006, size.x * 0.25, 0.08, 0.01, Color("fff6e2"))
		# The tape runs on over the top.
		k.box(lean, 0.03 * (i % 2), y + size.y, -0.03, 0.07, 0.006, size.z, Color("fff6e2") if i == 1 else Color("9a6a42"))
		y += size.y
	# Belt that holds the load against the frame.
	k.trim_box(lean, 0.03, 0.47, -0.21, 0.47, 0.05, 0.02, Color("e2543b"))
	for s: float in [-1.0, 1.0]:
		k.box(lean, 0.03 + s * 0.235, 0.47, -0.01, 0.02, 0.05, 0.41, Color("e2543b"))


## Mechanic's trolley: drawers, a tray of tools and a spare leg waiting on top.
static func _tool_cart(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var red := Color("e2543b")
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.16, 0.16]:
			k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x + 0.025, 0.06, z)), 0.06, 0.06, 0.05, 8, INK)
	k.kind = CityMesh.METAL
	k.box(t, 0, 0.12, 0, 0.76, 0.66, 0.44, red)
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0.78, 0, 0.82, 0.05, 0.5, INK)
	for i in 4:
		k.trim_box(t, 0, 0.16 + i * 0.155, -0.225, 0.68, 0.135, 0.02, CityMesh.shade(red, 0.1))
		k.trim_box(t, 0, 0.24 + i * 0.155, -0.245, 0.4, 0.025, 0.025, Color("d3dbe6"))
	k.strut(Vector3(0.44, 0.62, -0.18), Vector3(0.44, 0.62, 0.18), 0.03, 0.03, Color("d3dbe6"))
	k.beam(Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.18, 0.845, -0.1)), Vector3(0.3, 0.02, 0.04), Color("d3dbe6"))
	k.beam(Transform3D(Basis(Vector3.UP, -0.3), Vector3(0.2, 0.85, 0.06)), Vector3(0.26, 0.035, 0.035), Color("ffc94a"))
	k.cylinder(t.translated(Vector3(0.31, 0.83, 0.14)), 0.055, 0.055, 0.16, 8, Color("2f9fa8"))
	# The arm lies on its side: shoulder, sleeve, elbow, forearm and a two-fingered grip.
	var sleeve := Color("7d5bb0")
	k.bead(Vector3(-0.31, 0.9, 0.12), 0.075, Color("f1efe6"), true)
	k.strut(Vector3(-0.31, 0.9, 0.12), Vector3(-0.21, 0.89, -0.02), 0.07, 0.07, INK)
	k.strut(Vector3(-0.27, 0.9, 0.06), Vector3(-0.22, 0.89, -0.01), 0.12, 0.11, sleeve)
	k.bead(Vector3(-0.19, 0.89, -0.06), 0.055, Color("d9a854"), true)
	k.strut(Vector3(-0.19, 0.89, -0.06), Vector3(-0.03, 0.885, -0.12), 0.1, 0.1, Color("f1efe6"))
	k.strut(Vector3(-0.08, 0.885, -0.1), Vector3(-0.04, 0.885, -0.115), 0.12, 0.12, sleeve)
	for s: float in [-1.0, 1.0]:
		k.strut(Vector3(-0.03, 0.885, -0.12 + s * 0.03), Vector3(0.05, 0.875, -0.15 + s * 0.04), 0.03, 0.04, INK)


## Swallow-tailed cloth on a bracket for the lamp posts, a gear over two waves.
static func _banner(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var cloth := Color("2f8f98")
	k.box(t, 0.3, 2.78, 0, 0.6, 0.035, 0.035, INK)
	k.box(t, 0.3, 1.94, 0, 0.6, 0.03, 0.03, INK)
	k.box(t, 0.33, 1.96, 0, 0.44, 0.82, 0.02, cloth)
	k.box(t, 0.33, 2.68, 0, 0.45, 0.06, 0.03, Color("ffb83d"))
	k.box(t, 0.33, 2.0, 0, 0.45, 0.06, 0.03, Color("ffb83d"))
	for turn: float in [0.0, PI]:
		var f := Transform3D(Basis(Vector3.UP, turn), Vector3(0.33, 0, 0))
		for i in 8:
			k.beam(f * Transform3D(Basis(Vector3.BACK, TAU * i / 8), Vector3(0, 2.47, -0.014)) * Transform3D(Basis(), Vector3(0.095, 0, 0)), Vector3(0.05, 0.085, 0.008), Color("fff6e2"))
			k.beam(f * Transform3D(Basis(Vector3.BACK, TAU * i / 8), Vector3(0, 2.47, -0.013)) * Transform3D(Basis(), Vector3(0.13, 0, 0)), Vector3(0.05, 0.04, 0.008), Color("fff6e2"))
		for row in 2:
			for i in 4:
				var x := -0.16 + i * 0.08
				k.strut(f * Vector3(x, 2.2 - row * 0.08 + 0.03 * (i % 2), -0.014), f * Vector3(x + 0.08, 2.2 - row * 0.08 + 0.03 * ((i + 1) % 2), -0.014), 0.028, 0.008, Color("fff6e2"), Vector3.BACK)


## Rail with three hoops to lock bikes to.
static func _rack(k: CityMesh) -> void:
	var steel := Color("d3dbe6")
	for s: float in [-1.0, 1.0]:
		k.box(Transform3D.IDENTITY, -0.12, 0, s * 0.22, 1.66, 0.05, 0.1, INK)
	for i in 3:
		k.box(Transform3D.IDENTITY, -0.74 + i * 0.62, 0, 0, 0.1, 0.04, 0.5, INK)
		var c := Vector3(-0.74 + i * 0.62, 0.5, 0)
		var last := c + Vector3(0, -0.47, -0.22)
		for n in 7:
			var a := PI * n / 6
			var next := c + Vector3(0, sin(a) * 0.22, -cos(a) * 0.22)
			k.strut(last, next, 0.045, 0.045, steel)
			last = next
		k.strut(last, c + Vector3(0, -0.47, 0.22), 0.045, 0.045, steel)


## Cast lid with a gear pattern, flush with the paving.
static func _cover(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	k.cylinder(t, 0.42, 0.42, 0.012, 18, Color("6a6a70"))
	k.cylinder(t.translated(Vector3(0, 0.012, 0)), 0.36, 0.36, 0.004, 18, Color("8b8c90"))
	for i in 8:
		k.box(t * Transform3D(Basis(Vector3.UP, TAU * i / 8), Vector3.ZERO), 0.25, 0.016, 0, 0.12, 0.006, 0.07, Color("5c5c63"))
	k.cylinder(t.translated(Vector3(0, 0.016, 0)), 0.12, 0.12, 0.006, 12, Color("2f8086"))
