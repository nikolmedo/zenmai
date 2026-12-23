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

var kinds := {}
var _toon: Material
var _leaf: Material


func _init() -> void:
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
	_kind("emitter", CityTech.emitter(), _toon, 60, false)
	var holo := ShaderMaterial.new()
	holo.shader = preload("res://src/presentation/world/hologram.gdshader")
	for i in 4:
		_kind("holo_%d" % i, CityTech.hologram(i), holo, 80, false)
	_kind("bush", CityFlora.bush(81), _leaf, 80, true)
	_kind("tuft", CityFlora.tuft(), _leaf, 38, false)
	_kind("lamp", _lamp(), _toon, 130, true, Vector3(0.14, 2, 0.14))
	_kind("bench", _bench(), _toon, 70, false, Vector3(0.9, 0.45, 0.3))
	_kind("planter", _planter(), _toon, 80, false, Vector3(0.75, 0.4, 0.35))
	_kind("vending", _vending(), _toon, 90, true, Vector3(0.55, 0.95, 0.4))
	_kind("bike", _bike(), _toon, 55, false)
	_kind("pots", _pots(), _toon, 50, false)
	_kind("pendant", CityTech.pendant(), _toon, 70, false)
	_kind("crate", _crate(), _toon, 70, true, Vector3(0.5, 0.5, 0.5))
	_kind("barrel", _barrel(), _toon, 70, false, Vector3(0.35, 0.5, 0.35))
	_kind("bollard", _bollard(), _toon, 60, false)
	_kind("post", _mail(), _toon, 60, false, Vector3(0.3, 0.7, 0.3))
	_kind("pole", _pole(), _toon, 170, true, Vector3(0.18, 4, 0.18))
	_kind("boat", _boat(), _toon, 260, true)
	_kind("punt", _punt(), _toon, 120, false)
	_kind("parasol", _parasol(), _toon, 110, true, Vector3(0.6, 0.4, 0.6))
	_kind("stone_lamp", _stone_lamp(), _toon, 110, true, Vector3(0.35, 0.9, 0.35))
	_kind("board", _board(), _toon, 50, false)
	_kind("hedge_box", _hedge_box(), _toon, 90, false, Vector3(1.25, 0.45, 0.48))
	_kind("hedge", CityFlora.hedge(91), _leaf, 90, true)
	_kind("ivy", CityFlora.ivy(95), _leaf, 80, false)
	_kind("tiers", _tiers(), _toon, 90, true, Vector3(1.6, 0.45, 0.85))
	_kind("kiosk", _kiosk(), _toon, 110, true, Vector3(1.25, 1.35, 0.85))
	_kind("bins", _bins(), _toon, 60, false, Vector3(0.6, 0.5, 0.3))
	_kind("hoop", _hoop(), _toon, 55, false, Vector3(0.8, 0.4, 0.06))
	_kind("signal", _signal(), _toon, 110, true, Vector3(0.13, 2.5, 0.13))
	_kind("walk_light", _walk_light(), _toon, 80, true, Vector3(0.12, 1.4, 0.12))
	_kind("shed", _shed(), _toon, 70, true, Vector3(1.05, 1.0, 0.7))
	_kind("laundry", _laundry(), _toon, 60, true)
	_kind("bed", _bed(), _toon, 60, false, Vector3(1.0, 0.25, 0.55))
	var spot := CityMesh.new()
	spot.contact(Vector3.ZERO, 1.0, 0.8)
	_kind("contact", spot.shadow, CityMaterials.shade(), 50, false)


func put(kind: String, at: Vector3, yaw := 0.0, scale := 1.0, tint := Color.WHITE) -> void:
	var cell := Vector2i(floori(at.x / FIELD), floori(at.z / FIELD))
	var k: Kind = kinds[kind]
	if k.solid != Vector3.ZERO:
		put("contact", at + Vector3(0, 0.045, 0), 0.0, (maxf(k.solid.x, k.solid.z) * 1.25 + 0.25) * scale)
	if not k.cells.has(cell):
		k.cells[cell] = [[], []]
	k.cells[cell][0].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), at))
	k.cells[cell][1].append(tint.srgb_to_linear())


func tree(kind: String, at: Vector3, yaw: float, scale: float, tint := Color.WHITE) -> void:
	put(kind, at, yaw, scale, tint)
	put(kind + "_trunk", at, yaw, scale)


func flush(parent: Node3D, body: StaticBody3D) -> void:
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
					owner.shape = shape
					owner.transform = Transform3D(t.basis.orthonormalized(), t.origin + Vector3(0, k.solid.y, 0))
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
	out.mesh = k.to_mesh(material)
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
	k.cylinder(t, 0.2, 0.14, 0.5, 8, INK)
	k.cylinder(t.translated(Vector3(0, 0.5, 0)), 0.07, 0.06, 3.1, 6, INK, false)
	k.cylinder(t.translated(Vector3(0, 1.3, 0)), 0.11, 0.11, 0.12, 6, Color("d9a854"))
	for s: float in [-1.0, 1.0]:
		k.strut(Vector3(0, 3.35, 0), Vector3(s * 0.55, 3.65, 0), 0.06, 0.06, INK)
		k.box(t, s * 0.55, 3.55, 0, 0.05, 0.12, 0.05, INK)
		k.cylinder(t.translated(Vector3(s * 0.55, 3.05, 0)), 0.14, 0.2, 0.42, 8, Color("ffe9a8"), true, Color("fffbe8"))
		k.cylinder(t.translated(Vector3(s * 0.55, 3.46, 0)), 0.28, 0.06, 0.16, 8, Color("2f8086"))
	k.bead(Vector3(0, 3.7, 0), 0.11, Color("d9a854"))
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
		CityBuildings.greens(k, t.translated(at) * Transform3D(Basis(Vector3.UP, i * 1.3), Vector3.ZERO), 0.27, 13, i % 5)
	return k


## Drinks cabinet shaped like a wind-up radio, key on its side.
func _vending() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.kind = CityMesh.METAL
	k.box(t, 0, 0.08, 0, 1.05, 1.78, 0.75, Color("f1efe6"))
	k.box(t, 0, 1.8, 0, 1.12, 0.14, 0.82, Color.WHITE)
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0, 0, 0.95, 0.1, 0.65, INK)
	# Lit header with a drop mark, coloured belt and a glazed shelf case.
	k.box(t, 0, 1.6, -0.385, 0.92, 0.16, 0.04, Color("2f9fa8"))
	k.kind = CityMesh.NEON
	k.box(t, 0, 1.655, -0.41, 0.74, 0.05, 0.02, Color("d8fbff"))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0.74, -0.38, 1.0, 0.07, 0.03, Color("2f9fa8"))
	k.box(t, -0.07, 0.86, -0.36, 0.76, 0.72, 0.06, Color("473b49"))
	var cans: Array[Color] = [Color("e2543b"), Color("f2b33d"), Color("2f9fa8"), Color("6fae58"), Color("f58f6c"), Color("fff6e2")]
	for r in 2:
		k.box(t, -0.07, 0.9 + r * 0.34, -0.4, 0.72, 0.03, 0.08, Color("cfd6e0"))
		for i in 5:
			k.box(t, -0.35 + i * 0.14, 0.94 + r * 0.34, -0.41, 0.09, 0.2, 0.08, cans[(i + r * 2) % 6])
			k.box(t, -0.35 + i * 0.14, 1.14 + r * 0.34, -0.41, 0.06, 0.03, 0.06, Color("cfd6e0"))
	# Coin column on the right hand side: display, buttons, slot.
	k.box(t, 0.41, 0.9, -0.385, 0.16, 0.64, 0.05, Color("8f98a2"))
	k.box(t, 0.41, 1.36, -0.42, 0.11, 0.1, 0.02, Color("bff5ee"))
	for i in 3:
		k.box(t, 0.41, 1.22 - i * 0.08, -0.42, 0.08, 0.05, 0.02, [Color("e2543b"), Color("f2b33d"), Color("6fae58")][i])
	k.box(t, 0.41, 0.93, -0.42, 0.05, 0.08, 0.02, INK)
	k.box(t, 0, 0.27, -0.38, 0.76, 0.26, 0.03, Color("8f98a2"))
	k.box(t, 0, 0.31, -0.395, 0.66, 0.18, 0.03, INK)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			k.box(t, s * 0.53, 0.35 + i * 0.07, 0.05, 0.02, 0.03, 0.4, Color("8f98a2"))
	k.wind_key(t * Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0.5, 1.2, 0.1)), 0.5, Color("d9a854"))
	return k


func _bike() -> CityMesh:
	var k := CityMesh.new()
	var frame := Color("3f9fb0")
	for z: float in [-0.52, 0.52]:
		for i in 20:
			var a := TAU * i / 20
			var b := TAU * (i + 1) / 20
			k.strut(Vector3(0, 0.34 + sin(a) * 0.32, z + cos(a) * 0.32), Vector3(0, 0.34 + sin(b) * 0.32, z + cos(b) * 0.32), 0.05, 0.05, INK, Vector3.RIGHT)
		k.strut(Vector3(0, 0.02, z), Vector3(0, 0.66, z), 0.015, 0.015, Color("c5ced6"))
		k.strut(Vector3(0, 0.34, z - 0.32), Vector3(0, 0.34, z + 0.32), 0.015, 0.015, Color("c5ced6"))
	k.strut(Vector3(0, 0.34, 0.52), Vector3(0, 0.36, 0.05), 0.04, 0.04, frame)
	k.strut(Vector3(0, 0.36, 0.05), Vector3(0, 0.78, 0.2), 0.05, 0.05, frame)
	k.strut(Vector3(0, 0.36, 0.05), Vector3(0, 0.72, -0.36), 0.05, 0.05, frame)
	k.strut(Vector3(0, 0.34, -0.52), Vector3(0, 0.98, -0.34), 0.05, 0.05, frame)
	k.strut(Vector3(-0.27, 0.99, -0.3), Vector3(0.27, 0.99, -0.3), 0.04, 0.04, INK)
	k.box(Transform3D.IDENTITY, 0, 0.8, 0.22, 0.14, 0.07, 0.26, Color("8a5a3c"))
	k.box(Transform3D.IDENTITY, 0, 0.68, -0.68, 0.34, 0.24, 0.26, Color("d9ae74"))
	return k


func _pots() -> CityMesh:
	var k := CityMesh.new()
	var spots: Array[Vector4] = [Vector4(-0.45, 0, 0.32, 0), Vector4(0.05, 0.05, 0.24, 1), Vector4(0.45, -0.05, 0.28, 2)]
	for s in spots:
		var flowers: Array[Color] = []
		if s.w != 1:
			flowers = [Color("ffd45c"), Color("e86a8a")]
		var c: Color = [Color("c9694a"), Color("3f7f96"), Color("e8dcc4")][int(s.w)]
		k.cylinder(Transform3D(Basis(), Vector3(s.x, 0, s.y)), s.z * 0.5, s.z * 0.72, s.z * 1.1, 12, c)
		CityBuildings.greens(k, Transform3D(Basis(), Vector3(s.x, s.z * 1.02, s.y)), s.z * 0.95, 18, 5 if flowers.is_empty() else int(s.w))
	return k


func _crate() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.box(t, 0, 0, 0, 0.96, 0.96, 0.96, Color("c99a63"))
	for y: float in [0.0, 0.86]:
		for s: float in [-1.0, 1.0]:
			k.box(t, 0, y, s * 0.48, 1.04, 0.14, 0.08, Color("9a6a42"))
			k.box(t, s * 0.48, y, 0, 0.08, 0.14, 1.04, Color("9a6a42"))
	for s: float in [-1.0, 1.0]:
		k.beam(Transform3D(Basis(Vector3.BACK, 0.78), Vector3(0, 0.5, s * 0.49)), Vector3(1.15, 0.12, 0.05), Color("9a6a42"))
	return k


func _barrel() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.cylinder(t, 0.3, 0.38, 0.5, 10, Color("b8764c"), false)
	k.cylinder(t.translated(Vector3(0, 0.5, 0)), 0.38, 0.3, 0.5, 10, Color("c98a58"))
	for y: float in [0.16, 0.76]:
		k.cylinder(t.translated(Vector3(0, y, 0)), 0.37, 0.37, 0.08, 10, INK, false)
	return k


func _bollard() -> CityMesh:
	var k := CityMesh.new()
	k.cylinder(Transform3D.IDENTITY, 0.2, 0.15, 0.5, 8, INK, false)
	k.cylinder(Transform3D(Basis(), Vector3(0, 0.5, 0)), 0.26, 0.22, 0.16, 8, Color("e2543b"))
	return k


## Letter post: brass capsule on a stem.
func _mail() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.cylinder(t, 0.2, 0.16, 0.6, 8, INK)
	k.cylinder(t.translated(Vector3(0, 0.6, 0)), 0.3, 0.3, 0.62, 10, Color("34508c"))
	k.cylinder(t.translated(Vector3(0, 1.22, 0)), 0.36, 0.1, 0.22, 10, Color("d9a854"))
	k.box(t, 0, 1.02, -0.3, 0.32, 0.06, 0.05, Color("fff6e2"))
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
	k.box(t, -2.35, 4.86, -0.12, 1.5, 0.5, 0.24, Color("4d5458"))
	for i in 3:
		var x := -1.88 - i * 0.47
		k.box(t, x, 5.26, -0.34, 0.4, 0.05, 0.24, INK)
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
	k.box(t, 0, 2.2, -0.24, 0.42, 0.84, 0.26, Color("4d5458"))
	k.kind = CityMesh.NEON
	for i in 2:
		var y := 2.27 + (1 - i) * 0.39
		var c := Color("5a2520") if i == 0 else Color("3fe6b0")
		# A small figure: head, body and legs.
		_disc(k, t * Vector3(0, y + 0.27, -0.385), 0.045, c, PI / 2)
		k.box(t, 0, y + 0.11, -0.385, 0.1, 0.11, 0.02, c)
		for s: float in [-1.0, 1.0]:
			k.box(t, s * (0.03 if i == 0 else 0.06), y, -0.385, 0.045, 0.11, 0.02, c)
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0.95, -0.15, 0.2, 0.3, 0.14, Color("e0a23c"))
	k.box(t, 0, 1.03, -0.23, 0.1, 0.1, 0.04, Color("fff6e2"))


## Eight-sided lamp glass facing -Z before the turn.
func _disc(k: CityMesh, at: Vector3, r: float, col: Color, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in 8:
		var p := Vector3(cos(TAU * i / 8), sin(TAU * i / 8), 0) * r
		var q := Vector3(cos(TAU * (i + 1) / 8), sin(TAU * (i + 1) / 8), 0) * r
		k.tri(at, at + b * q, at + b * p, col)


func _shed() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.kind = CityMesh.WOOD
	k.box(t, 0, 0.08, 0, 2.0, 1.75, 1.3, Color("a98a68"))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0, 0, 2.06, 0.12, 1.36, INK)
	for x: float in [-0.48, 0.48]:
		k.kind = CityMesh.METAL
		k.box(t, x, 0.16, -0.67, 0.92, 1.56, 0.06, Color("7f9a98"))
		k.kind = CityMesh.PAINT
		k.box(t, x * 0.2, 0.85, -0.72, 0.05, 0.26, 0.05, INK)
	k.beam(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 1.93, 0)), Vector3(2.3, 0.1, 1.65), Color("5a6b74"))
	return k


func _laundry() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 1.3, 0, 0, 0.09, 1.95, 0.09, Color("8f959a"))
		k.box(t, s * 1.3, 0, 0, 0.4, 0.12, 0.4, Color("b9b3a9"))
	k.box(t, 0, 1.84, 0, 2.7, 0.04, 0.04, INK)
	var x := -1.05
	for i in 4:
		var w: float = [0.62, 0.4, 0.5, 0.36][i]
		var h: float = [1.05, 0.62, 0.8, 0.55][i]
		k.box(t, x + w * 0.5, 1.84 - h, 0, w, h, 0.03, [Color("f4efe4"), Color("e58a72"), Color("8fc3cb"), Color("f0cf78")][i])
		x += w + 0.08
	return k


## Raised vegetable bed.
func _bed() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.kind = CityMesh.WOOD
	k.box(t, 0, 0, 0, 2.0, 0.4, 1.1, Color("9c7350"))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0.36, 0, 1.86, 0.07, 0.96, Color("5a4038"))
	for i in 10:
		CityBuildings.greens(k, Transform3D(Basis(Vector3.UP, i), Vector3(-0.76 + (i % 5) * 0.38, 0.42, -0.22 + int(i / 5) * 0.46)), 0.2, 9, 5 if i % 3 else 0)
	return k


func _hedge_box() -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.STONE
	k.box(Transform3D.IDENTITY, 0, 0, 0, 2.5, 0.5, 0.95, Color("bdb7ad"))
	k.box(Transform3D.IDENTITY, 0, 0.44, 0, 2.62, 0.1, 1.07, Color("ccc6bb"))
	k.kind = CityMesh.PAINT
	k.box(Transform3D.IDENTITY, 0, 0.5, 0, 2.3, 0.07, 0.75, Color("5a4a3e"))
	return k


func _tiers() -> CityMesh:
	var k := CityMesh.new()
	for i in 3:
		k.kind = CityMesh.STONE
		k.box(Transform3D.IDENTITY, 0, 0, -0.55 + i * 0.55, 3.2, 0.3 * (i + 1), 0.55, Color("b9b3a9"))
		k.kind = CityMesh.WOOD
		for n in 2:
			k.box(Transform3D.IDENTITY, 0, 0.3 * (i + 1), -0.68 + i * 0.55 + n * 0.26, 3.1, 0.05, 0.23, Color("a57f5c"))
	k.kind = CityMesh.PAINT
	return k


func _kiosk() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var slate := Color("5c6d72")
	var cream := Color("d5cfc3")
	k.kind = CityMesh.METAL
	k.box(t, 0, 0.1, 0, 2.3, 0.9, 1.5, slate)
	k.box(t, 0, 1.0, 0.6, 2.3, 1.5, 0.3, Color("4c5a60"))
	k.box(t, 0, 2.5, 0, 2.7, 0.14, 1.9, cream)
	k.box(t, 0, 2.64, 0, 2.3, 0.3, 1.5, slate)
	k.box(t, 0.55, 2.94, 0.25, 0.7, 0.3, 0.6, Color("9aa3a6"))
	# Counter front: three pressed plates in alternating paint, with a cup mark on the middle one.
	for i in 3:
		k.box(t, -0.74 + i * 0.74, 0.2, -0.77, 0.68, 0.7, 0.05, Color("2f8f98") if i == 1 else Color("6e8085"))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0, 0, 2.2, 0.12, 1.4, INK)
	k.box(t, 0, 0.42, -0.81, 0.2, 0.2, 0.03, cream)
	k.box(t, -0.13, 0.48, -0.81, 0.06, 0.08, 0.03, cream)
	k.box(t, 0, 0.36, -0.81, 0.3, 0.04, 0.03, cream)
	k.box(t, 0, 1.0, -0.1, 2.5, 0.08, 1.7, cream)
	k.box(t, 0, 0.94, -0.93, 2.5, 0.06, 0.04, Color("a57f5c"))
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 1.08, 1.0, -0.62, 0.1, 1.5, 0.1, INK)
		k.box(t, s * 1.16, 0.3, 0.1, 0.03, 0.5, 0.9, Color("4c5a60"))
		for i in 4:
			k.box(t, s * 1.18, 0.36 + i * 0.11, 0.1, 0.03, 0.04, 0.8, Color("8c9a9d"))
	k.kind = CityMesh.NEON
	k.box(t, 0, 2.47, -0.93, 2.5, 0.05, 0.05, Color("5fe0e6"))
	k.kind = CityMesh.PAINT
	# Striped valance.
	for i in 9:
		k.box(t, -1.2 + i * 0.3, 2.26, -0.95, 0.3, 0.22, 0.03, Color("e9e4d8") if i % 2 else Color("e0a23c"))
	# Back wall: price boards with written lines, and a shelf of jars.
	for i in 3:
		var x := -0.72 + i * 0.72
		var paper: Color = [Color("e0a23c"), Color("d8d4cb"), Color("2f9fa0")][i]
		k.box(t, x, 1.72, 0.42, 0.6, 0.52, 0.05, INK)
		k.box(t, x, 1.75, 0.4, 0.54, 0.46, 0.04, paper)
		k.box(t, x + 0.12, 1.98, 0.37, 0.2, 0.16, 0.02, CityMesh.shade(paper, -0.45))
		for n in 3:
			k.box(t, x + (0.0 if n else -0.12), 1.8 + n * 0.08, 0.37, 0.42 - (0.24 if n == 2 else n * 0.08), 0.03, 0.02, CityMesh.shade(paper, -0.55))
		k.box(t, x, 1.4, 0.36, 0.68, 0.04, 0.18, Color("a57f5c"))
		for n in 4:
			k.box(t, x - 0.24 + n * 0.16, 1.44, 0.36, 0.1, 0.16 + 0.04 * ((i + n) % 2), 0.1, [Color("d9573f"), Color("f0c04c"), Color("e9e4d8"), Color("6fae58")][(i + n) % 4])
	# Counter: till, tray of buns and cups.
	k.box(t, 0.78, 1.08, -0.35, 0.36, 0.26, 0.3, Color("3a474d"))
	k.box(t, 0.78, 1.34, -0.3, 0.3, 0.16, 0.06, Color("bff5ee"))
	k.box(t, -0.1, 1.08, -0.45, 0.8, 0.04, 0.36, Color("a57f5c"))
	for n in 6:
		k.bead(Vector3(-0.38 + (n % 3) * 0.28, 1.16, -0.54 + int(n / 3) * 0.18), 0.09, Color("e3a35c"), true)
	for n in 3:
		k.box(t, -0.98 + n * 0.15, 1.08, -0.5, 0.11, 0.2, 0.11, [Color("d9573f"), Color("e9e4d8"), Color("2f9fa0")][n])
	return k


func _bins() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	for i in 2:
		var x := -0.33 + i * 0.66
		var c := Color("9b9c9a") if i else Color("5c7480")
		k.kind = CityMesh.METAL
		k.box(t, x, 0.08, 0, 0.58, 0.92, 0.56, c)
		k.box(t, x, 0.16, -0.285, 0.46, 0.5, 0.03, CityMesh.shade(c, 0.12))
		k.kind = CityMesh.PAINT
		k.box(t, x, 0, 0, 0.5, 0.1, 0.48, INK)
		k.box(t, x, 1.0, 0, 0.62, 0.12, 0.6, INK)
		k.box(t, x, 0.76, -0.29, 0.36, 0.14, 0.03, INK)
		k.box(t, x, 0.92, -0.29, 0.5, 0.04, 0.03, Color("6fae58") if i else Color("e0a23c"))
		# Mark: ring for cans, folded sheet for paper.
		k.box(t, x, 0.34, -0.31, 0.16, 0.16, 0.02, Color("f1efe6"))
		k.box(t, x, 0.38, -0.32, 0.08, 0.08, 0.02, c)
	return k


func _hoop() -> CityMesh:
	var k := CityMesh.new()
	var c := Color("e0a23c")
	for s: float in [-1.0, 1.0]:
		k.box(Transform3D.IDENTITY, s * 0.75, 0, 0, 0.09, 0.8, 0.09, c)
	k.box(Transform3D.IDENTITY, 0, 0.75, 0, 1.59, 0.09, 0.09, c)
	k.box(Transform3D.IDENTITY, 0, 0.42, 0, 1.5, 0.06, 0.06, c)
	return k


func _boat() -> CityMesh:
	var k := CityMesh.new()
	_hull(k, 6.5, 2.2, 1.3, Color("f4f1e6"), Color("c98a58"))
	var t := Transform3D.IDENTITY
	k.box(t, 0, 0.9, 0.9, 1.4, 1.5, 1.8, Color("fbf7ea"))
	k.box(t, 0, 2.4, 0.9, 1.7, 0.14, 2.1, Color("e2543b"))
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.71, 1.5, 0.9, 0.04, 0.6, 1.3, Color("5fa9c9"))
	k.box(t, 0, 1.5, -0.01, 1.1, 0.6, 0.04, Color("5fa9c9"))
	k.box(t, 0, 0.9, -1.2, 0.1, 3.6, 0.1, Color("8a5a3c"))
	k.strut(Vector3(0, 4.4, -1.2), Vector3(0, 1.3, -3.2), 0.03, 0.03, INK)
	k.strut(Vector3(0, 4.4, -1.2), Vector3(0, 2.5, 1.8), 0.03, 0.03, INK)
	for i in 5:
		var p := Vector3(0, 4.4, -1.2).lerp(Vector3(0, 2.5, 1.8), (i + 0.5) / 5.0)
		k.tri(p + Vector3(0, 0, -0.16), p + Vector3(0, 0, 0.16), p + Vector3(0, -0.45, 0), Color("ffd45c"))
		k.tri(p + Vector3(0, 0, 0.16), p + Vector3(0, 0, -0.16), p + Vector3(0, -0.45, 0), Color("ffd45c"))
	return k


func _punt() -> CityMesh:
	var k := CityMesh.new()
	_hull(k, 4.8, 1.3, 0.65, Color("a86a48"), Color("d9ae74"))
	for z: float in [-0.8, 0.5]:
		k.box(Transform3D.IDENTITY, 0, 0.36, z, 1.1, 0.07, 0.3, Color("8a5238"))
	k.strut(Vector3(0.3, 0.45, -1.8), Vector3(0.1, 0.55, 1.9), 0.05, 0.05, Color("e0bd85"))
	return k


## Boat hull with a pointed bow towards -Z; tint colours the topsides.
func _hull(k: CityMesh, length: float, beam: float, height: float, side: Color, deck: Color) -> void:
	var n := 8
	var last_w := 0.02
	var last_z := -length / 2
	var last_y := height * 1.35
	for i in range(1, n + 1):
		var u := float(i) / n
		var w := beam * 0.5 * minf(1.0, pow(u * 1.9, 0.6)) * (1.0 if u < 0.8 else lerpf(1.0, 0.8, (u - 0.8) / 0.2))
		var z := -length / 2 + length * u
		var y := height * (1.0 + 0.35 * pow(1.0 - u, 2.0))
		for s: float in [-1.0, 1.0]:
			var a := Vector3(s * last_w, last_y, last_z)
			var b := Vector3(s * w, y, z)
			var c := Vector3(s * w * 0.7, -0.3, z)
			var d := Vector3(s * last_w * 0.7, -0.3, last_z)
			if s > 0:
				k.quad2(c, d, a, b, CityMesh.shade(side, -0.3), side)
				k.quad(b + Vector3(-0.12, 0, 0), a + Vector3(-0.1, 0, 0), a, b, Color("fff6e2"))
			else:
				k.quad2(d, c, b, a, CityMesh.shade(side, -0.3), side)
			k.strut(a, b, 0.12, 0.12, Color("34508c"))
		var low := height * 0.45
		k.quad(Vector3(-w, low, z), Vector3(w, low, z), Vector3(last_w, low, last_z), Vector3(-last_w, low, last_z), deck)
		last_w = w
		last_z = z
		last_y = y
	k.box(Transform3D.IDENTITY, 0, -0.3, length / 2, last_w * 1.7, height + 0.3, 0.1, side)


func _parasol() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.cylinder(t, 0.05, 0.05, 2.5, 6, Color("8a5a3c"))
	k.cylinder(t.translated(Vector3(0, 0.7, 0)), 0.65, 0.65, 0.07, 12, Color("fff6e2"))
	for i in 10:
		var a := TAU * i / 10
		var b := TAU * (i + 1) / 10
		var c := Color.WHITE if i % 2 else Color("f58f6c")
		var pa := Vector3(cos(a) * 1.5, 2.05, sin(a) * 1.5)
		var pb := Vector3(cos(b) * 1.5, 2.05, sin(b) * 1.5)
		k.tri(Vector3(0, 2.6, 0), pb, pa, c)
		k.tri(Vector3(0, 2.57, 0), pa, pb, CityMesh.shade(c, -0.3))
		k.quad(pb + Vector3(0, -0.18, 0), pa + Vector3(0, -0.18, 0), pa, pb, CityMesh.shade(c, -0.1))
	for i in 3:
		var a := TAU * i / 3
		k.cylinder(t.translated(Vector3(cos(a) * 1.05, 0, sin(a) * 1.05)), 0.2, 0.22, 0.45, 8, Color("2f8086"))
	return k


func _stone_lamp() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var stone := Color("c8c6c3")
	k.box(t, 0, 0, 0, 0.7, 0.2, 0.7, stone)
	k.cylinder(t.translated(Vector3(0, 0.2, 0)), 0.17, 0.14, 0.8, 8, stone)
	k.box(t, 0, 1.0, 0, 0.6, 0.12, 0.6, stone)
	k.box(t, 0, 1.12, 0, 0.42, 0.4, 0.42, Color("ffe6a0"))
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
		var t := Transform3D(Basis(Vector3.RIGHT, s * 0.2), Vector3(0, 0, s * 0.18))
		k.box(t, 0, 0, 0, 0.62, 0.95, 0.05, Color("b8764c"))
		k.box(t, 0, 0.1, s * 0.03, 0.5, 0.75, 0.04, Color("2f4a4a"))
		for i in 4:
			k.box(t, -0.05 + (i % 2) * 0.06, 0.22 + i * 0.15, s * 0.055, 0.3, 0.04, 0.01, [Color("fff6e2"), Color("ffd45c")][i % 2])
	return k
