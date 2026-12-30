class_name CityShops
extends RefCounted
## The five named shops. Each one has a silhouette readable from across the plaza.

const INK := Color("2f2730")
const CREAM := Color("fff4dc")
const BRASS := Color("d9a854")
const WOOD := Color("7a4f38")
const OAK := Color("c99a63")
const STEEL := Color("9aa3a6")
const CYAN := Color("6fe6ea")
## A shop floor lies a finger over the paving, which runs on under the house.
const FLOOR := 0.065

## Robots and full-size parts on show; CityDressing hangs them once the shops stand.
static var windows: Array[Showcase] = []

var _b: CityBuildings
var _show: Showcase


## Merged triangles with vertex colour.
class Pile:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var ids := PackedInt32Array()

	func add(mesh: ArrayMesh, t: Transform3D, tint := Color.WHITE) -> void:
		var data := mesh.surface_get_arrays(0) if mesh.get_surface_count() > 0 else []
		if data.is_empty() or data[Mesh.ARRAY_INDEX] == null: # The headless renderer keeps no copies.
			return
		var first := verts.size()
		verts.append_array(t * (data[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		norms.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * (data[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		var paint: PackedColorArray = data[Mesh.ARRAY_COLOR]
		if tint != Color.WHITE:
			var wash := tint.srgb_to_linear()
			for i in paint.size():
				paint[i] = Color(paint[i].r * wash.r, paint[i].g * wash.g, paint[i].b * wash.b)
		cols.append_array(paint)
		for i: int in data[Mesh.ARRAY_INDEX]:
			ids.append(first + i)

	func to_mesh() -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = verts
		data[Mesh.ARRAY_NORMAL] = norms
		data[Mesh.ARRAY_COLOR] = cols
		data[Mesh.ARRAY_INDEX] = ids
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		return mesh


## Robots of one shop merged in one node for each distance. Whoever stops at the front sees the finished parts;
## from the square the plain figures take their place.
class Showcase:
	const NEAR := 11.0
	const NEAR_LOOK := {"gloss": 0.56, "metal": 1.0, "rim": 0.2, "grain": 0.55}
	var label: String
	var _far := Pile.new()
	var _fine: Array[Array] = [] ## what the close view shows: ["robot" | "head" | "torso", Transform3D, families or family, glow]

	func robot(t: Transform3D, size: float, families: Dictionary, glow: Color) -> void:
		var f := t * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
		_far.add(KarakuriModel.figure(families, glow), f)
		_fine.append(["robot", f, families, glow])

	func head(t: Transform3D, size: float, family: String, glow: Color) -> void:
		var f := t * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0, 0.02 * size, 0))
		Showcase.put_head(_far, f, family, glow, true)
		_fine.append(["head", f, family, glow])

	func torso(t: Transform3D, size: float, family: String, glow: Color) -> void:
		var f := t * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0, 0.03 * size, 0))
		Showcase.put_torso(_far, f, family, glow, true)
		_fine.append(["torso", f, family, glow])

	static func put_head(pile: Pile, f: Transform3D, family: String, glow: Color, plain: bool) -> void:
		var made := KarakuriParts.part(family, "head", plain)
		pile.add(made.head, f)
		pile.add(made.eyes, f, glow.lightened(0.35))

	static func put_torso(pile: Pile, f: Transform3D, family: String, glow: Color, plain: bool) -> void:
		var made := KarakuriParts.part(family, "torso", plain)
		pile.add(made.torso, f)
		pile.add(KarakuriParts.kokoro(plain), f * Transform3D(Basis.from_scale(Vector3.ONE * float(made.kokoro_r)), made.kokoro_at + Vector3(0, 0, -0.008)), glow)

	## The figures stand at once. With `close`, the finished parts follow a moment later, off the loading path.
	func hang(parent: Node3D, close := true) -> void:
		if not _far.ids.is_empty():
			var far := Showcase.node(parent, "Showcase_far_" + label, _far.to_mesh(), Toon.robot_material(Color(1.12, 1.12, 1.12), KarakuriModel.FIGURE), 0.0, 46.0)
			if close:
				var fitter := Fitter.new()
				fitter.name = "Fitting_" + label
				fitter.fine = _fine
				fitter.far = far
				fitter.label = label
				parent.add_child(fitter)

	static func node(parent: Node3D, id: String, mesh: ArrayMesh, paint: Material, from: float, to: float) -> MeshInstance3D:
		var made := MeshInstance3D.new()
		made.name = id
		made.mesh = mesh
		made.material_override = paint
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.visibility_range_begin = from
		made.visibility_range_end = to
		parent.add_child(made)
		return made


## Finishes the close view of a showcase once the city stands: the parts are made on a worker thread, then one piece
## joins the mesh each frame, so nobody waits for robots they are not looking at yet.
class Fitter:
	extends Node
	var fine: Array[Array]
	var far: MeshInstance3D
	var label: String
	var _near := Pile.new()
	var _task := -1
	var _next := 0

	func _ready() -> void:
		_task = WorkerThreadPool.add_task(Fitter.make_parts.bind(fine))

	func _exit_tree() -> void:
		_join()

	func _process(_delta: float) -> void:
		if _task >= 0:
			if not WorkerThreadPool.is_task_completed(_task):
				return
			_join()
		if _next < fine.size():
			_put(fine[_next])
			_next += 1
			return
		# The bays are always in shade, so the robots carry the light of their case.
		Showcase.node(get_parent(), "Showcase_near_" + label, _near.to_mesh(), Toon.robot_material(Color(1.35, 1.35, 1.35), Showcase.NEAR_LOOK), 0.0, Showcase.NEAR)
		far.visibility_range_begin = Showcase.NEAR
		queue_free()

	func _join() -> void:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1

	func _put(item: Array) -> void:
		var f: Transform3D = item[1]
		var glow: Color = item[3]
		match item[0]:
			"head": Showcase.put_head(_near, f, item[2], glow, false)
			"torso": Showcase.put_torso(_near, f, item[2], glow, false)
			_:
				var body := KarakuriModel.new()
				body._seed = 0.0
				body.build(item[2], glow)
				body.snap("idle", 0.0)
				for node: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
					_near.add(node.mesh, f * body._world(node), glow if node == body._heart else glow.lightened(0.35) if node == body._eyes else Color.WHITE)
				body.free()

	static func make_parts(wanted: Array) -> void:
		for item: Array in wanted:
			if item[0] == "robot":
				KarakuriModel.prepare(item[2])
			else:
				KarakuriParts.part(item[2], item[0])


func _init(buildings: CityBuildings) -> void:
	_b = buildings


func build(k: CityMesh, lot: CityLayout.Lot) -> void:
	_show = Showcase.new()
	_show.label = lot.kind
	windows.append(_show)
	match lot.kind:
		"workshop": _taller(k, lot)
		"bazaar": _bazar(k, lot)
		"boutique": _boutique(k, lot)
		"clinic": _clinic(k, lot)
		"ramen": _ramen(k, lot)
		_: CityBranches.new(self, _b).build(k, lot)
	if lot.floors > 1 and lot.kind in CityLayout.SHOPS:
		_sides(k, lot)


## Side walls face alleys and the canal, so they get windows and a service box too.
func _sides(k: CityMesh, lot: CityLayout.Lot) -> void:
	for s: float in [-1.0, 1.0]:
		var side := lot.transform() * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * lot.width / 2, 0, 0))
		for z: float in [0.28, 0.7]:
			for y: float in [1.3, 4.7]:
				k.add(_b._stamp("sash", Color("34508c"), CREAM), side.translated_local(Vector3(s * lot.depth * z, y, 0)))
		_b._ac_unit(k, side.translated_local(Vector3(s * lot.depth * 0.49, 3.75, 0)))


## Side and rear walls; the street side starts at `foot`, above an open ground floor.
func _shell(k: CityMesh, t: Transform3D, w: float, h: float, d: float, foot: float, col: Color, skin := CityMesh.PLASTER) -> void:
	var low := CityMesh.shade(col, -0.2)
	k.kind = skin
	var p: Array[Vector3] = [Vector3(-w / 2, 0, 0), Vector3(w / 2, 0, 0), Vector3(w / 2, 0, d), Vector3(-w / 2, 0, d)]
	for i in range(1, 4):
		k.quad2(t * p[(i + 1) % 4], t * p[i], t * (p[i] + Vector3(0, h, 0)), t * (p[(i + 1) % 4] + Vector3(0, h, 0)), low, col)
	# Two courses, so the wall module does not take the lintel for its foot.
	for i in 2:
		var y := lerpf(foot, h, i / 2.0)
		_face(k, t, -w / 2, w / 2, y, lerpf(foot, h, (i + 1) / 2.0), 0.0, col, col)
	k.kind = CityMesh.PAINT


func _face(k: CityMesh, t: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float, low: Color, high: Color) -> void:
	k.quad2(t * Vector3(x1, y0, z), t * Vector3(x0, y0, z), t * Vector3(x0, y1, z), t * Vector3(x1, y1, z), low, high)


## Ground-floor wall with openings [left, right, sill, head], ordered from left to right.
func _front(k: CityMesh, t: Transform3D, w: float, h: float, holes: Array[Vector4], col: Color, skin: int) -> void:
	k.kind = skin
	var x := -w / 2
	for o in holes:
		_face(k, t, x, o.x, 0, h, 0, col, col)
		if o.z > 0.05:
			_face(k, t, o.x, o.y, 0, o.z, 0, col, col)
		_face(k, t, o.x, o.y, o.w, h, 0, col, col)
		x = o.y
	_face(k, t, x, w / 2, 0, h, 0, col, col)
	k.kind = CityMesh.PAINT


## Room behind an open front, [left, right, floor, head] and back to `depth`. Its walls glow from `low` at the foot
## to `high` under the ceiling, so it needs no lamp; the floor is laid in `skin`.
func _room(k: CityMesh, t: Transform3D, o: Vector4, depth: float, low: Color, high: Color, floor_col: Color, skin := CityMesh.PAINT) -> void:
	var foot := CityMesh.shade(low, -0.22)
	var top := CityMesh.shade(high, -0.16)
	k.kind = CityMesh.NEON
	_face(k, t, o.x, o.y, o.z, o.w, depth, low, high)
	k.quad2(t * Vector3(o.x, o.z, depth), t * Vector3(o.x, o.z, 0.08), t * Vector3(o.x, o.w, 0.08), t * Vector3(o.x, o.w, depth), foot, top)
	k.quad2(t * Vector3(o.y, o.z, 0.08), t * Vector3(o.y, o.z, depth), t * Vector3(o.y, o.w, depth), t * Vector3(o.y, o.w, 0.08), foot, top)
	k.quad(t * Vector3(o.x, o.w, depth), t * Vector3(o.x, o.w, 0.08), t * Vector3(o.y, o.w, 0.08), t * Vector3(o.y, o.w, depth), CityMesh.shade(low, -0.1))
	k.kind = skin
	k.quad(t * Vector3(o.x, o.z, 0), t * Vector3(o.x, o.z, depth), t * Vector3(o.y, o.z, depth), t * Vector3(o.y, o.z, 0), floor_col)
	k.kind = CityMesh.PAINT


## Shade on the pavement before a counter, deepest at its foot.
func _under(k: CityMesh, t: Transform3D, x0: float, x1: float, z: float, out := 0.55) -> void:
	k.dim(t * Vector3(x1, 0.075, z - out), t * Vector3(x0, 0.075, z - out), t * Vector3(x0, 0.075, z), t * Vector3(x1, 0.075, z), 0.0, 0.5)


## Paint on the shop floor: a flat patch a hair above it.
func _flat(k: CityMesh, t: Transform3D, x0: float, x1: float, z0: float, z1: float, col: Color) -> void:
	var was := k.kind
	var y := FLOOR + 0.008
	k.kind = CityMesh.PLAIN
	k.quad(t * Vector3(x0, y, z0), t * Vector3(x0, y, z1), t * Vector3(x1, y, z1), t * Vector3(x1, y, z0), col)
	k.kind = was


## Shade on the floor of a room along its back wall and its sides.
func _corners(k: CityMesh, t: Transform3D, o: Vector4, depth: float) -> void:
	var y := o.z + 0.016
	k.dim(t * Vector3(o.y, y, depth - 1.1), t * Vector3(o.x, y, depth - 1.1), t * Vector3(o.x, y, depth), t * Vector3(o.y, y, depth), 0.0, 0.5)
	k.dim(t * Vector3(o.x + 0.7, y, 0), t * Vector3(o.x + 0.7, y, depth), t * Vector3(o.x, y, depth), t * Vector3(o.x, y, 0), 0.0, 0.4)
	k.dim(t * Vector3(o.y - 0.7, y, depth), t * Vector3(o.y - 0.7, y, 0), t * Vector3(o.y, y, 0), t * Vector3(o.y, y, depth), 0.0, 0.4)


## Lamp on a cord from the ceiling at `at`: a shade of `col` with the light under it.
func _lamp(k: CityMesh, t: Transform3D, at: Vector3, drop: float, col: Color, r := 0.26) -> void:
	k.box(t, at.x, at.y - drop, at.z, 0.02, drop, 0.02, INK)
	var shade := t.translated_local(Vector3(at.x, at.y - drop - 0.18, at.z))
	k.cylinder(shade, r, r * 0.3, 0.18, 10, col)
	k.kind = CityMesh.NEON
	k.cylinder(shade.translated_local(Vector3(0, -0.03, 0)), r * 0.7, r * 0.7, 0.03, 8, Color("ffe9b0"))
	k.kind = CityMesh.PAINT


## Paper globe of radius `r` on a cord, lit from inside.
func _globe(k: CityMesh, t: Transform3D, at: Vector3, drop: float, r: float) -> void:
	k.box(t, at.x, at.y - drop, at.z, 0.02, drop, 0.02, INK)
	k.kind = CityMesh.NEON
	k.ball(t.translated_local(Vector3(at.x, at.y - drop - r, at.z)), Vector3.ONE * r, 10, 6, Color("f2c98a"), Color("fff2cf"))
	k.kind = CityMesh.PAINT
	k.cylinder(t.translated_local(Vector3(at.x, at.y - drop - 0.03, at.z)), r * 0.3, r * 0.3, 0.05, 8, INK)


## Coat on a hanger, seen from the front; the origin is the rail it hangs from.
func _coat(k: CityMesh, t: Transform3D, cloth: Color, trim: Color) -> void:
	k.box(t, 0, -0.1, 0, 0.02, 0.1, 0.02, STEEL)
	k.box(t, 0, -0.26, 0, 0.44, 0.16, 0.08, cloth)
	k.box(t, 0, -1.02, 0, 0.5, 0.78, 0.07, CityMesh.shade(cloth, -0.08))
	for s: float in [-1.0, 1.0]:
		k.beam(t * Transform3D(Basis(Vector3.BACK, s * 0.12), Vector3(s * 0.29, -0.56, 0)), Vector3(0.12, 0.66, 0.07), cloth)
		k.beam(t * Transform3D(Basis(Vector3.BACK, s * 0.4), Vector3(s * 0.07, -0.25, -0.045)), Vector3(0.08, 0.24, 0.015), trim)
	for i in 3:
		k.trim_box(t, 0.03, -0.58 - i * 0.17, -0.04, 0.035, 0.035, 0.015, BRASS)


## Slatted crate standing on the origin of `t`, a stencil on its front.
func _crate(k: CityMesh, t: Transform3D, w: float, h: float, d: float, col: Color, mark := Color.TRANSPARENT) -> void:
	var was := k.kind
	k.kind = CityMesh.WOOD
	k.box(t, 0, 0, 0, w, h, d, col)
	for s: float in [-1.0, 1.0]:
		k.trim_box(t, s * (w / 2 - 0.04), 0, -d / 2 - 0.012, 0.08, h, 0.024, CityMesh.shade(col, -0.2))
	for y: float in [0.0, h - 0.07]:
		k.trim_box(t, 0, y, -d / 2 - 0.012, w - 0.16, 0.07, 0.024, CityMesh.shade(col, -0.2))
	k.kind = was
	if mark.a > 0.0:
		_print(k, t, -w * 0.2, w * 0.2, h * 0.38, h * 0.62, mark, -d / 2 - 0.004)


## Tins in a row along x from `at`, their caps dark.
func _tins(k: CityMesh, t: Transform3D, at: Vector3, n: int, gap: float, r: float, h: float, cols: Array[Color]) -> void:
	for i in n:
		var tin := t.translated_local(at + Vector3(i * gap, 0, 0))
		k.cylinder(tin, r, r, h, 8, cols[i % cols.size()])
		k.cylinder(tin.translated_local(Vector3(0, h, 0)), r * 0.45, r * 0.3, h * 0.16, 6, INK)


## Shelves on steel uprights against a side wall: `x` and `z` are the middle of the rack, `d` its run along the wall.
func _rack(k: CityMesh, t: Transform3D, x: float, z: float, w: float, d: float, tops: Array[float], col: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(t, x + sx * (w / 2 - 0.025), FLOOR, z + sz * (d / 2 - 0.025), 0.05, tops[-1] + 0.3 - FLOOR, 0.05, col)
	for y in tops:
		k.box(t, x, y - 0.04, z, w, 0.04, d, CityMesh.shade(col, 0.2))


## Drawer fronts with brass pulls on a cabinet whose front lies at `z`.
func _drawers(k: CityMesh, t: Transform3D, x: float, y: float, z: float, w: float, h: float, cols: int, rows: int, col: Color) -> void:
	var cw := w / cols
	var rh := h / rows
	for i in cols * rows:
		var cx := x - w / 2 + (i % cols + 0.5) * cw
		var cy := y + (i / cols) * rh
		k.trim_box(t, cx, cy + 0.03, z - 0.015, cw - 0.06, rh - 0.06, 0.03, col)
		k.trim_box(t, cx, cy + rh * 0.55, z - 0.04, minf(0.2, cw * 0.4), 0.035, 0.025, BRASS)


## Plinth round the house, left out across the stretches of the front in `gaps` [left, right], where a room opens
## lower than its top.
func _foot(k: CityMesh, t: Transform3D, w: float, d: float, h: float, col: Color, skin: int, gaps: Array[Vector2]) -> void:
	for s: float in [-1.0, 1.0]:
		k.faced_box(t, s * w / 2, 0, d / 2, 0.14, h, d + 0.14, col, skin)
	k.faced_box(t, 0, 0, d, w - 0.14, h, 0.14, col, skin)
	var x := -w / 2 + 0.07
	for gap: Vector2 in gaps + [Vector2(w / 2 - 0.07, 0)]:
		if gap.x - x > 0.05:
			k.faced_box(t, (x + gap.x) / 2, 0, 0, gap.x - x, h, 0.14, col, skin)
		x = gap.y


## Painted frame around an opening with a thin line of light on its inner edge.
func _frame(k: CityMesh, t: Transform3D, o: Vector4, col: Color, glow: Color, sill := true) -> void:
	var mid := (o.x + o.y) / 2
	var w := o.y - o.x
	for s: float in [-1.0, 1.0]:
		k.box(t, mid + s * (w / 2 + 0.03), o.z, -0.03, 0.14, o.w - o.z, 0.2, col)
	k.box(t, mid, o.w - 0.04, -0.03, w + 0.2, 0.16, 0.2, col)
	if sill:
		# A sill at the knee stays close to the wall, where nothing set down on the pavement meets it.
		var out := 0.34 if o.z > 0.6 else 0.2
		k.box(t, mid, o.z - 0.1, 0.09 - out / 2, w + 0.3, 0.12, out, col)
	k.kind = CityMesh.NEON
	for s: float in [-1.0, 1.0]:
		k.box(t, mid + s * (w / 2 - 0.06), o.z + 0.02, 0.02, 0.035, o.w - o.z - 0.08, 0.05, glow)
	k.box(t, mid, o.w - 0.085, 0.02, w - 0.12, 0.035, 0.05, glow)
	k.kind = CityMesh.PAINT


## Round plinth with a ring of light for a robot on show.
func _stand(k: CityMesh, t: Transform3D, r: float, h: float, glow: Color) -> void:
	k.cylinder(t, r, r * 0.94, h, 14, INK)
	k.kind = CityMesh.NEON
	k.cylinder(t.translated_local(Vector3(0, h, 0)), r * 0.9, r * 0.9, 0.02, 14, glow)
	k.kind = CityMesh.PAINT
	k.cylinder(t.translated_local(Vector3(0, h + 0.02, 0)), r * 0.74, r * 0.74, 0.015, 14, STEEL)


## Boxed part: printed card, a window with the part inside, a label and a price dot.
func _boxed(k: CityMesh, t: Transform3D, w: float, h: float, d: float, col: Color, n: int) -> void:
	k.box(t, 0, 0, 0, w, h, d, col)
	var f := -d / 2
	k.trim_box(t, 0, h * 0.30, f, w * 0.76, h * 0.52, 0.02, Color("26323c"))
	k.trim_box(t, 0, h * 0.07, f, w * 0.76, h * 0.15, 0.02, CREAM)
	k.trim_box(t, -w * 0.12, h * 0.12, f - 0.012, w * 0.4, h * 0.035, 0.01, CityMesh.shade(col, -0.35))
	k.trim_box(t, w * 0.27, h * 0.105, f - 0.012, w * 0.1, h * 0.08, 0.01, Color("f2b33d"))
	k.trim_box(t, 0, h * 0.86, f, w, h * 0.06, 0.015, CityMesh.shade(col, 0.45))
	# Print on the sides: a broad stripe, a seal and lines too small to read.
	for s: float in [-1.0, 1.0]:
		var side := t * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * (w / 2 + 0.002), 0, 0))
		_print(k, side, -d / 2, d / 2, h * 0.68, h * 0.8, CityMesh.shade(col, -0.35))
		_print(k, side, -d * 0.2, d * 0.2, h * 0.36, h * 0.6, CREAM)
		_print(k, side.translated_local(Vector3(0, 0, -0.002)), -d * 0.1, d * 0.1, h * 0.42, h * 0.54, CityMesh.shade(col, -0.35))
		for i in 3:
			_print(k, side, -d * 0.36, d * (0.36 - i * 0.1), h * (0.24 - i * 0.07), h * (0.265 - i * 0.07), CityMesh.shade(col, 0.4))
	for i in 5:
		_print(k, t, w * (0.36 - i * 0.045), w * (0.375 - i * 0.045 + (i % 2) * 0.012), h * 0.79, h * 0.845, CREAM, f - 0.004)
	var slot: String = ["head", "torso", "arm_l", "legs"][n % 4]
	var piece := CityTech.part((n * 3 + 1) % 8, slot)
	if not piece.is_empty():
		var size := piece.bounds()
		var s := minf(w * 0.66 / size.size.x, h * 0.46 / size.size.y)
		# Pressed flat against the window of the box.
		k.add(piece, t * Transform3D(Basis.from_scale(Vector3(s, s, s * 0.14)), Vector3(-size.get_center().x * s, h * 0.33, f - 0.015 - size.end.z * s * 0.14)))


## Flat print on a front that looks towards -Z, from `x0` to `x1` and from `y0` to `y1`.
func _print(k: CityMesh, t: Transform3D, x0: float, x1: float, y0: float, y1: float, col: Color, z := 0.0) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	k.quad(t * Vector3(x1, y0, z), t * Vector3(x0, y0, z), t * Vector3(x0, y1, z), t * Vector3(x1, y1, z), col)
	k.kind = was


## Kokoro kept in a lantern of brass and glass.
func _jar(k: CityMesh, t: Transform3D, s: float, glow: Color) -> void:
	k.cylinder(t, 0.12 * s, 0.11 * s, 0.05 * s, 8, INK)
	k.kind = CityMesh.NEON
	k.cylinder(t.translated_local(Vector3(0, 0.07 * s, 0)), 0.025 * s, 0.075 * s, 0.09 * s, 6, CityMesh.shade(glow, -0.25), false, glow)
	k.cylinder(t.translated_local(Vector3(0, 0.16 * s, 0)), 0.075 * s, 0.02 * s, 0.1 * s, 6, glow, true, glow.lightened(0.5))
	k.kind = CityMesh.PAINT
	for i in 4:
		var a := TAU * (i + 0.5) / 4
		k.box(t, cos(a) * 0.1 * s, 0.05 * s, sin(a) * 0.1 * s, 0.014 * s, 0.24 * s, 0.014 * s, BRASS)
	k.cylinder(t.translated_local(Vector3(0, 0.29 * s, 0)), 0.115 * s, 0.05 * s, 0.05 * s, 8, BRASS)


## A spool of thread standing on `t`. Its flanges are closed from below as well: it hangs from a bracket and stands
## on a roof, and is seen from the street in both places.
func _spool(k: CityMesh, t: Transform3D, r: float, h: float, thread: Color, sides := 10, turns := 4, label := true) -> void:
	var wood := Color("d9a06a")
	var body := r * 0.74
	k.cylinder(t, r, r, h * 0.12, sides, wood)
	k.under(t, r, CityMesh.shade(wood, -0.2), sides)
	k.cylinder(t.translated_local(Vector3(0, h * 0.12, 0)), body, body, h * 0.76, sides, thread, false, CityMesh.shade(thread, 0.25))
	# Turns of thread that swell out of the winding and sink back into it: a band standing proud of it would be a
	# ring open above and below.
	var pitch := h * 0.68 / turns
	for i in turns:
		var y := h * 0.18 + i * pitch
		k.cylinder(t.translated_local(Vector3(0, y, 0)), body, body * 1.07, pitch * 0.2, sides, CityMesh.shade(thread, -0.1), false, CityMesh.shade(thread, 0.3))
		k.cylinder(t.translated_local(Vector3(0, y + pitch * 0.2, 0)), body * 1.07, body, pitch * 0.2, sides, CityMesh.shade(thread, 0.3), false, CityMesh.shade(thread, -0.1))
	if label: # the strip of paper that holds the loose end
		k.cylinder(t.translated_local(Vector3(0, h * 0.42, 0)), body * 1.075, body * 1.075, h * 0.1, sides, CREAM, false)
	k.cylinder(t.translated_local(Vector3(0, h * 0.88, 0)), r, r, h * 0.12, sides, Color("e3b07a"))
	k.under(t.translated_local(Vector3(0, h * 0.88, 0)), r, CityMesh.shade(wood, -0.2), sides)


## Arm or leg hanging from a hook, seen from the front. With `cord` it hangs that far under the rail on a line and
## a loop, by its middle.
func _hung(k: CityMesh, t: Transform3D, family: int, slot: String, s: float, cord := 0.0) -> void:
	var piece := CityTech.part(family, slot)
	if piece.is_empty():
		return
	var size := piece.bounds()
	k.box(t, 0, -0.02, 0.05, 0.025, 0.06, 0.12, STEEL)
	if cord > 0.0:
		k.box(t, 0, -0.035, 0, 0.07, 0.07, 0.07, STEEL)
		k.box(t, 0, -cord, 0, 0.022, cord, 0.022, INK)
		k.box(t, 0, -cord - 0.03, 0, 0.1, 0.045, 0.05, STEEL)
	k.add(piece, t * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(-size.get_center().x * s if cord > 0.0 else 0.0, -size.end.y * s - cord + (0.025 if cord > 0.0 else 0.0), 0)))


## Gear plate whose front lies on the origin of `t`, facing -Z.
func _cog(k: CityMesh, t: Transform3D, r: float, teeth: int, depth: float, col: Color, hub: Color, to := TAU) -> void:
	k.gear(t, r, teeth, depth, col, hub, 0.0, to)


## Tool silhouettes on a board: spanner, hammer, driver, saw, tongs.
func _tool(k: CityMesh, t: Transform3D, n: int, s: float) -> void:
	var f := t * Transform3D(Basis.from_scale(Vector3(s, s, 1)), Vector3.ZERO)
	match n % 5:
		0:
			k.trim_box(f, 0, 0, 0, 0.07, 0.42, 0.03, STEEL)
			for q: float in [-1.0, 1.0]:
				k.trim_box(f, q * 0.055, 0.4, 0, 0.05, 0.13, 0.03, STEEL)
				k.trim_box(f, q * 0.05, -0.08, 0, 0.045, 0.1, 0.03, STEEL)
		1:
			k.trim_box(f, 0, 0, 0, 0.055, 0.46, 0.04, Color("b8764c"))
			k.trim_box(f, 0.02, 0.42, 0, 0.26, 0.11, 0.07, Color("5a6670"))
		2:
			k.trim_box(f, 0, 0.3, 0, 0.08, 0.2, 0.05, Color("e2543b"))
			k.trim_box(f, 0, 0, 0, 0.03, 0.3, 0.02, STEEL)
		3:
			k.trim_box(f, 0, 0.1, 0, 0.12, 0.4, 0.015, Color("dfe6ee"))
			k.trim_box(f, 0, 0.44, 0, 0.17, 0.13, 0.05, Color("b8764c"))
		4:
			for q: float in [-1.0, 1.0]:
				k.beam(f * Transform3D(Basis(Vector3.BACK, q * 0.16), Vector3(q * 0.05, 0.16, -0.02)), Vector3(0.045, 0.36, 0.03), Color("f2b33d"))
				k.beam(f * Transform3D(Basis(Vector3.BACK, -q * 0.2), Vector3(q * 0.03, 0.42, -0.02)), Vector3(0.05, 0.2, 0.03), STEEL)


func _mat(k: CityMesh, t: Transform3D, x: float, z: float, w: float, d: float, col: Color, band: Color) -> void:
	k.box(t, x, 0.05, z, w, 0.03, d, col)
	for s: float in [-1.0, 1.0]:
		k.box(t, x + s * (w / 2 - 0.1), 0.055, z, 0.05, 0.03, d - 0.12, band)
		k.box(t, x, 0.055, z + s * (d / 2 - 0.1), w - 0.15, 0.03, 0.05, band)
	k.dim(t * Vector3(x + w / 2 + 0.12, 0.075, z - d / 2 - 0.12), t * Vector3(x - w / 2 - 0.12, 0.075, z - d / 2 - 0.12), t * Vector3(x - w / 2 - 0.12, 0.075, z + d / 2), t * Vector3(x + w / 2 + 0.12, 0.075, z + d / 2), 0.25, 0.4)


## Disc hanging from an iron arm, square to the street so it is read while walking along it.
func _bracket(k: CityMesh, t: Transform3D, x: float, y: float, back: Color, rim: Color) -> Transform3D:
	k.box(t, x, y + 0.36, -0.42, 0.05, 0.05, 0.9, INK)
	k.strut(t * Vector3(x, y - 0.02, -0.03), t * Vector3(x, y + 0.36, -0.55), 0.035, 0.035, INK)
	k.box(t, x, y + 0.2, -0.62, 0.03, 0.18, 0.03, INK)
	var disc := t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x, y - 0.1, -0.62))
	k.cylinder(disc.translated_local(Vector3(0, -0.05, 0)), 0.36, 0.36, 0.1, 16, rim)
	k.cylinder(disc.translated_local(Vector3(0, -0.06, 0)), 0.3, 0.3, 0.12, 16, back)
	var under := disc * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.0, 0))
	k.cylinder(under.translated_local(Vector3(0, 0.045, 0)), 0.36, 0.36, 0.006, 16, rim)
	k.cylinder(under.translated_local(Vector3(0, 0.05, 0)), 0.3, 0.3, 0.012, 16, back)
	return t.translated_local(Vector3(x, y - 0.1, -0.62))


func _board(k: CityMesh, t: Transform3D, y: float, w: float, h: float, back: Color, ink: Color, rim: Color, word: String, size: float) -> void:
	k.box(t, 0, y, -0.3, w, h, 0.2, rim)
	k.box(t, 0, y + 0.1, -0.4, w - 0.2, h - 0.2, 0.1, back)
	k.text(t.translated_local(Vector3(0, y + h / 2, -0.48)), word, size, ink, w - 0.7)


func _windows(k: CityMesh, t: Transform3D, kind: String, xs: Array[float], y: float, accent: Color, trim: Color) -> void:
	for x in xs:
		k.add(_b._stamp(kind, accent, trim), t.translated_local(Vector3(x, y, 0)))


## A cast bell with its mouth at the origin of `t`: a thick lip, the flare, the waist with its band, the shoulder
## and the crown, in brass that answers to light as metal. The mouth is closed a little way in by its dark hollow,
## and the clapper hangs out of it on its rod.
static func _gantry_bell(k: CityMesh, t: Transform3D, s: float) -> void:
	var was := k.kind
	k.kind = CityMesh.METAL
	var cast := Color("cb9434") # a shade deeper than trim brass: in full sun that one bleaches to cream
	var deep := CityMesh.shade(cast, -0.22)
	var y := 0.0
	# Radius below, radius above, height, colour below and above.
	for ring: Array in [[0.75, 0.73, 0.07, deep, deep], [0.72, 0.57, 0.22, CityMesh.shade(cast, -0.1), cast],
			[0.57, 0.48, 0.36, cast, cast], [0.48, 0.36, 0.2, cast, CityMesh.shade(cast, 0.12)], [0.36, 0.15, 0.1, CityMesh.shade(cast, 0.12), CityMesh.shade(cast, 0.2)]]:
		k.cylinder(t.translated_local(Vector3(0, y * s, 0)), ring[0] * s, ring[1] * s, ring[2] * s, 18, ring[3], true, ring[4])
		y += ring[2]
	k.cylinder(t.translated_local(Vector3(0, 0.3 * s, 0)), 0.585 * s, 0.57 * s, 0.045 * s, 18, deep, false)
	# The hollow: a lid turned over, so that its face looks down out of the mouth.
	var under := t * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.1 * s, 0))
	k.cylinder(under, 0.7 * s, 0.7 * s, 0.02 * s, 18, Color("3a2c1c"))
	k.cylinder(t.translated_local(Vector3(0, -0.1 * s, 0)), 0.035, 0.035, 0.2 * s, 6, INK, false)
	k.ball(t.translated_local(Vector3(0, -0.13 * s, 0)), Vector3.ONE * 0.16, 14, 9, INK)
	k.kind = was


## Workshop: white panels, indigo steel, an open work bay and three bells on a gantry.
func _taller(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 7.0
	var navy := Color("34508c")
	var panel := Color("ddd6c8")
	var bench := Vector4(-4.8, -1.74, FLOOR, 3.05)
	var stage := Vector4(1.74, 4.8, 0.3, 3.05)
	_shell(k, t, w, h, d, 3.4, panel)
	_front(k, t, w, 3.4, [bench, stage], panel, CityMesh.PANEL)
	_foot(k, t, w, d, 0.6, Color("4b4450"), CityMesh.STONE, [Vector2(bench.x, bench.y), Vector2(stage.x, stage.y)])
	k.faced_box(t, (stage.x + stage.y) / 2, 0, 0, stage.y - stage.x, 0.3, 0.14, Color("4b4450"), CityMesh.STONE)
	for x: float in [-w / 2, -1.55, 1.55, w / 2]:
		k.box(t, x, 0, -0.05, 0.34, h, 0.4, navy)
		k.box(t, x, 0, -0.08, 0.42, 0.5, 0.46, INK)
		k.box(t, x, 0.5, -0.08, 0.4, 0.05, 0.44, BRASS)
	for i in 3:
		for x: float in [-3.3, 0.0, 3.3]:
			k.box(t, x, 3.7 + i * 1.05, -0.01, 3.0, 0.05, 0.05, CityMesh.shade(panel, -0.25))
	_repair_bay(k, t, bench, navy)
	_winding_stage(k, t, stage)
	k.add(_b._stamp("door", navy, CREAM), t.translated_local(Vector3(0, 0.02, 0)))
	CityBuildings._note_door(t, 0)
	_mat(k, t, 0, -1.25, 1.7, 0.9, navy, BRASS)
	# Regulator clock over the door, stopped at the hour the shop was founded.
	var dial := t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 2.86, -0.05))
	k.cylinder(dial, 0.36, 0.36, 0.14, 18, BRASS)
	k.cylinder(dial.translated_local(Vector3(0, 0.14, 0)), 0.3, 0.3, 0.02, 18, Color("fffaf0"))
	for i in 12:
		var a := TAU * i / 12
		k.trim_box(t, sin(a) * 0.25, 2.845 + cos(a) * 0.25, -0.21, 0.022, 0.03, 0.01, INK)
	k.beam(t * Transform3D(Basis(Vector3.BACK, 0.9), Vector3(-0.06, 2.91, -0.22)), Vector3(0.022, 0.17, 0.01), INK)
	k.beam(t * Transform3D(Basis(Vector3.BACK, -0.4), Vector3(0.045, 2.96, -0.225)), Vector3(0.016, 0.24, 0.01), Color("c2503f"))
	var sign_at := _bracket(k, t, -1.55, 2.5, CREAM, navy)
	for s: float in [-1.0, 1.0]:
		var bell := sign_at * Transform3D(Basis(), Vector3(s * 0.07, -0.16, 0))
		k.cylinder(bell, 0.15, 0.06, 0.24, 8, BRASS)
	_windows(k, t, "wide", [-3.3, 3.3], 4.95, navy, CREAM)
	_windows(k, t, "wide", [0.0], 4.95, navy, CREAM)
	k.box(t, 0, 3.3, -0.75, w + 0.4, 0.16, 1.5, navy)
	k.box(t, 0, 3.24, -1.48, w + 0.4, 0.28, 0.1, Color("8ff0ee"))
	_board(k, t.translated_local(Vector3(0, 0, -0.95)), 3.45, 8.2, 1.1, navy, CREAM, BRASS, "THREE CHIMES", 0.66)
	k.box(t, 0, h - 0.05, d / 2, w + 0.6, 0.35, d + 0.6, navy)
	# Bell gantry: steel frame, three brass bells and their electric strikers.
	var top := t.translated_local(Vector3(0, h + 0.3, 1.3))
	for x: float in [-3.2, 3.2]:
		k.strut(top * Vector3(x, 0, -0.7), top * Vector3(x * 0.92, 2.9, 0), 0.24, 0.24, INK)
		k.strut(top * Vector3(x, 0, 0.7), top * Vector3(x * 0.92, 2.9, 0), 0.24, 0.24, INK)
	k.box(top, 0, 2.8, 0, 6.6, 0.34, 0.5, Color("e2543b"))
	for i in 3:
		var s := [0.95, 1.25, 0.95][i] as float
		var bell := top.translated_local(Vector3(-1.95 + i * 1.95, 2.75 - 1.3 * s, 0))
		_gantry_bell(k, bell, s)
		k.box(bell, 0, 0.98 * s, 0, 0.14, 0.37 * s, 0.14, INK)
		k.box(bell, 0.85 * s, 0.3, 0, 0.34, 0.24, 0.24, Color("dfe6ee"))
	CityTech.solar(k, t * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-1.6, h + 0.95, 6.3)), 5.0, 3.2, h + 0.3)
	CityTech.repair_arm(k, t.translated_local(Vector3(3.6, h + 0.3, 3.6)), Vector3(0.4, 1.9, -2.6), Color("f28a3c"), 1.1)
	k.wind_key(t.translated_local(Vector3(w / 2 - 0.9, h + 0.3, 7.5)), 2.6, BRASS)


## Open workshop behind the counter: a robot half apart on the bench against the back wall, its tools on the board
## over it and a rack of parts along the flank.
func _repair_bay(k: CityMesh, t: Transform3D, o: Vector4, navy: Color) -> void:
	var c := (o.x + o.y) / 2
	var deep := 3.0
	_room(k, t, o, deep, Color("5a4630"), Color("b98a4e"), Color("a07a56"), CityMesh.WOOD)
	_corners(k, t, o, deep)
	for i in 3:
		k.box(t, c, o.w - 0.32 + i * 0.12, -0.12, 3.0, 0.1, 0.12, CityMesh.shade(Color("dfe6ee"), -0.1 if i % 2 else 0.0))
	k.box(t, c, o.w - 0.38, -0.12, 3.0, 0.06, 0.16, Color("f2b33d"))
	# Tool board.
	k.trim_box(t, c - 0.35, 1.45, deep - 0.025, 1.9, 1.15, 0.05, Color("8a6448"))
	for i in 7:
		_tool(k, t.translated_local(Vector3(c - 1.12 + i * 0.26, 1.68 + (i % 2) * 0.12, deep - 0.055)), i, 1.0)
	k.box(t, c - 0.35, 1.52, deep - 0.11, 1.8, 0.04, 0.12, OAK)
	for i in 5:
		k.box(t, c - 1.05 + i * 0.34, 1.56, deep - 0.11, 0.12, 0.1, 0.1, [Color("e2543b"), Color("2f8f98"), Color("f2b33d"), CREAM, navy][i])
	# Drawers of small parts.
	for i in 12:
		k.trim_box(t, c + 0.86 + (i % 3) * 0.26, 1.3 + int(i / 3) * 0.26, deep - 0.08, 0.24, 0.24, 0.16, CityMesh.shade(Color("b8764c"), 0.06 * (i % 3 - 1)))
		k.trim_box(t, c + 0.86 + (i % 3) * 0.26, 1.38 + int(i / 3) * 0.26, deep - 0.175, 0.08, 0.05, 0.03, BRASS)
	# Bench, patient and the lamp over it.
	k.box(t, c, FLOOR, deep - 0.32, 2.9, 1.1 - FLOOR, 0.6, Color("6a4531"))
	_drawers(k, t, c, 0.2, deep - 0.62, 2.7, 0.82, 4, 2, Color("8a5a3c"))
	k.box(t, c, 1.1, deep - 0.37, 3.0, 0.07, 0.72, OAK)
	k.box(t, c - 0.1, 1.17, deep - 0.4, 0.36, 0.05, 0.3, INK)
	k.box(t, c - 0.1, 1.17, deep - 0.25, 0.05, 0.42, 0.05, STEEL)
	_show.torso(t.translated_local(Vector3(c - 0.1, 1.22, deep - 0.48)), 1.15, "komainu", Color("ffb347"))
	_show.head(t * Transform3D(Basis(Vector3.UP, 0.5), Vector3(c + 0.72, 1.17, deep - 0.55)), 1.15, "komainu", Color("ffb347"))
	k.add(CityTech.part(4, "arm_r"), t * Transform3D(Basis(Vector3.BACK, PI / 2 - 0.05), Vector3(c - 0.62, 1.28, deep - 0.6)))
	CityTech.repair_arm(k, t.translated_local(Vector3(c - 0.95, 1.17, deep - 0.2)), Vector3(0.62, 0.72, -0.3), Color("f28a3c"), 0.42)
	_lamp(k, t, Vector3(c + 0.35, o.w, deep - 1.1), 0.5, Color("2f8086"), 0.3)
	# Rack of parts along the flank, and a stool.
	_rack(k, t, o.x + 0.3, 1.35, 0.52, 1.5, [0.6, 1.25, 1.9], Color("5a6670"))
	for i in 6:
		k.box(t, o.x + 0.3, [0.6, 1.25, 1.9][i / 2], 1.0 + (i % 2) * 0.7, 0.4, 0.24 + 0.08 * (i % 3), 0.5, [Color("e2543b"), Color("2f8f98"), Color("f2b33d"), CREAM, navy, Color("f28a3c")][i])
	k.cylinder(t.translated_local(Vector3(c + 0.9, FLOOR, 1.6)), 0.03, 0.03, 0.5, 6, STEEL, false)
	k.cylinder(t.translated_local(Vector3(c + 0.9, FLOOR + 0.5, 1.6)), 0.19, 0.17, 0.07, 10, Color("f28a3c"))
	k.kind = CityMesh.METAL
	# Counter with a pressed front, an oak top and what a customer finds on it.
	k.box(t, c, 0.1, -0.35, 2.5, 0.84, 0.6, Color("f28a3c"))
	for i in 3:
		k.trim_box(t, c - 0.8 + i * 0.8, 0.2, -0.66, 0.72, 0.6, 0.03, CityMesh.shade(Color("f28a3c"), 0.12))
	k.kind = CityMesh.PAINT
	k.box(t, c, 0, -0.33, 2.4, 0.12, 0.5, INK)
	k.box(t, c, 0.94, -0.36, 2.72, 0.08, 0.78, OAK)
	_cog(k, t.translated_local(Vector3(c, 0.5, -0.71)), 0.2, 8, 0.04, CREAM, CREAM)
	_jar(k, t.translated_local(Vector3(c - 0.98, 1.02, -0.4)), 1.15, Color("7be06a"))
	_jar(k, t.translated_local(Vector3(c - 0.68, 1.02, -0.32)), 0.95, Color("ff8a5a"))
	_boxed(k, t.translated_local(Vector3(c + 1.02, 1.02, -0.3)), 0.36, 0.42, 0.24, navy, 0)
	k.cylinder(t.translated_local(Vector3(c + 0.62, 1.02, -0.5)), 0.13, 0.12, 0.03, 10, INK)
	k.cylinder(t.translated_local(Vector3(c + 0.62, 1.05, -0.5)), 0.11, 0.03, 0.09, 10, BRASS)
	k.box(t, c - 0.1, 1.02, -0.45, 0.5, 0.03, 0.34, navy)
	for i in 5:
		k.cylinder(t.translated_local(Vector3(c - 0.28 + i * 0.09, 1.05, -0.5 + (i % 2) * 0.12)), 0.04, 0.04, 0.02 + 0.015 * (i % 3), 8, [BRASS, STEEL][i % 2])
	k.contact(t * Vector3(c, 0.08, -0.4), 1.6, 0.5)


## Finished work on turning plinths, with the room behind them open to the street: a winding gauge in light on its
## back wall and the next orders boxed under it.
func _winding_stage(k: CityMesh, t: Transform3D, o: Vector4) -> void:
	var c := (o.x + o.y) / 2
	var deep := 2.4
	_room(k, t, o, deep, Color("173d4c"), Color("3f9fae"), Color("2a3440"))
	k.kind = CityMesh.NEON
	# Gauge drawn in light on the back wall.
	for i in 24:
		var a := lerpf(-0.35, PI + 0.35, i / 23.0)
		k.beam(t * Transform3D(Basis(Vector3.BACK, a), Vector3(c + cos(a) * 1.12, 1.72 + sin(a) * 1.12, deep - 0.02)), Vector3(0.2 if i % 4 == 0 else 0.1, 0.025, 0.01), Color("bdf6f4") if i < 17 else Color("ffb347"))
	k.box(t, c, o.z + 0.56, deep - 0.41, 2.6, 0.03, 0.02, CYAN)
	k.box(t, c, o.w - 0.05, 1.3, 1.6, 0.04, 0.3, Color("d8fbff"))
	k.kind = CityMesh.PAINT
	k.trim_box(t, c, o.z, deep - 0.2, 2.7, 0.56, 0.4, Color("22303c"))
	for i in 5:
		var x := c - 1.0 + i * 0.5
		k.box(t, x, o.z + 0.56, deep - 0.2, 0.34, 0.3 + 0.08 * (i % 2), 0.26, [Color("e2543b"), Color("2f8f98"), CREAM, Color("f2b33d"), Color("34508c")][i])
		_print(k, t, x - 0.1, x + 0.1, o.z + 0.64, o.z + 0.74, CREAM if i != 2 else INK, deep - 0.334)
	_stand(k, t.translated_local(Vector3(c - 0.92, o.z, 0.35)), 0.42, 0.14, CYAN)
	_stand(k, t.translated_local(Vector3(c, o.z, 0.72)), 0.44, 0.5, Color("ffd27a"))
	_stand(k, t.translated_local(Vector3(c + 0.96, o.z, 0.35)), 0.42, 0.14, CYAN)
	_show.robot(t * Transform3D(Basis(Vector3.UP, -0.25), Vector3(c - 0.92, o.z + 0.17, 0.35)), 1.12, {"head": "tsubame", "torso": "tsubame", "arm_r": "hanabi", "arm_l": "tsubame", "legs": "tsubame"}, Color("7be06a"))
	_show.robot(t.translated_local(Vector3(c, o.z + 0.53, 0.72)), 1.12, {"head": "shirasagi", "torso": "shirasagi", "arm_r": "shirasagi", "arm_l": "komainu", "legs": "hanabi"}, Color("58d8ff"))
	_show.robot(t * Transform3D(Basis(Vector3.UP, 0.3), Vector3(c + 0.96, o.z + 0.17, 0.35)), 1.12, {"head": "kamado", "torso": "kamado", "arm_r": "kamado", "arm_l": "namazu", "legs": "kamado"}, Color("ffb347"))
	for i in 3:
		k.beam(t * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(c - 0.82 + i * 0.87, o.z + 0.06, 0.02)), Vector3(0.26, 0.14, 0.015), CREAM)
	_frame(k, t, o, INK, CYAN)


## Parts bazaar: turquoise metal front with a half gear sun rising over it.
func _bazar(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 7.2
	var teal := Color("6b9490")
	var stock := Vector4(-5.1, -1.46, FLOOR, 3.2)
	var stars := Vector4(1.46, 5.1, FLOOR, 3.2)
	_shell(k, t, w, h, d, 3.4, teal)
	_front(k, t, w, 3.4, [stock, stars], Color("d8b98a"), CityMesh.PANEL)
	_foot(k, t, w, d, 0.5, Color("5d5260"), CityMesh.STONE, [Vector2(stock.x, stock.y), Vector2(stars.x, stars.y)])
	for i in int(w / 0.5):
		k.box(t, -w / 2 + 0.25 + i * 0.5, 4.9, -0.03, 0.14, 2.2, 0.1, CityMesh.shade(teal, 0.22))
	k.box(t, 0, h - 0.1, d / 2, w + 0.4, 0.35, d + 0.4, CREAM)
	_cog(k, t.translated_local(Vector3(0, h + 0.2, 0.1)), 3.6, 9, 0.6, Color("f2724f"), Color("ffd27a"), PI)
	_cog(k, t.translated_local(Vector3(0, h + 0.2, -0.05)), 1.45, 7, 0.75, Color("ffc95c"), CREAM, PI)
	_cog(k, t.translated_local(Vector3(4.0, h + 1.2, 0.4)), 1.15, 8, 0.4, Color("34508c"), Color("8fb4e0"))
	k.box(t, 4.0, h, 0.6, 0.25, 1.2, 0.25, INK)
	_board(k, t, 3.55, w - 0.6, 1.3, Color("ffd766"), INK, CREAM, "GEARWORK BAZAAR", 0.72)
	_stockroom(k, t, stock)
	_star_case(k, t, stars)
	k.box(t, 0, 0.1, -0.02, 2.6, 3.1, 0.12, Color("f2724f"))
	_b._glass(k, t.translated_local(Vector3(0, 0.12, -0.12)), 2.2, 2.9)
	k.box(t, 0, 0.12, -0.16, 0.1, 2.9, 0.08, CREAM)
	for x: float in [-0.2, 0.2]:
		k.box(t, x, 0.9, -0.17, 0.05, 0.7, 0.05, BRASS)
	_cog(k, t.translated_local(Vector3(-0.62, 1.75, -0.15)), 0.24, 8, 0.02, CREAM, CREAM)
	_mat(k, t, 0, -0.95, 2.3, 1.1, Color("b5452f"), Color("ffc95c"))
	CityBuildings._note_door(t, 0, 2.2)
	var sign_at := _bracket(k, t, 5.28, 2.45, Color("ffd766"), Color("b5452f"))
	_cog(k, sign_at * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.075, 0, 0)), 0.2, 8, 0.15, INK, INK)
	_b.awning(k, t.translated_local(Vector3(0, 3.5, -0.2)), w - 0.4, 1.7, Color("f2724f"), CREAM)
	_windows(k, t, "wide", [-3.4, 0.0, 3.4], 5.3, teal, CREAM)
	k.cylinder(t.translated_local(Vector3(-w / 2 + 0.9, h, 1.6)), 0.35, 0.35, 1.8, 8, Color("ada9a3"))
	k.cylinder(t.translated_local(Vector3(-w / 2 + 0.9, h + 1.8, 1.6)), 0.6, 0.1, 0.4, 8, INK)


## Warm half of the bazaar: heads on the counter at the door, and the stock room behind it: boxed parts on a chest,
## jars of kokoro on the shelf over them, limbs on hooks under the lintel.
func _stockroom(k: CityMesh, t: Transform3D, o: Vector4) -> void:
	var c := (o.x + o.y) / 2
	var deep := 3.0
	var glow: Array[Color] = [Color("58d8ff"), Color("ffb347"), Color("7be06a"), Color("ff6f9a")]
	_room(k, t, o, deep, Color("6b3d22"), Color("d99a4c"), Color("b98f62"), CityMesh.WOOD)
	_corners(k, t, o, deep)
	# Counter of drawers that carries the front row.
	k.kind = CityMesh.METAL
	k.box(t, c, 0.12, -0.12, 3.5, 0.62, 0.62, Color("d5573a"))
	for i in 5:
		k.trim_box(t, c - 1.36 + i * 0.68, 0.24, -0.44, 0.62, 0.4, 0.03, Color("f2724f"))
	k.kind = CityMesh.PAINT
	k.box(t, c, 0, -0.1, 3.4, 0.14, 0.5, INK)
	for i in 5:
		k.trim_box(t, c - 1.36 + i * 0.68, 0.48, -0.47, 0.2, 0.05, 0.04, BRASS)
		k.trim_box(t, c - 1.36 + i * 0.68, 0.33, -0.46, 0.16, 0.09, 0.01, CREAM)
		for q in 2:
			_print(k, t, c - 1.42 + i * 0.68, c - 1.31 + i * 0.68 - q * 0.04, 0.35 + q * 0.03, 0.362 + q * 0.03, INK, -0.467)
	k.box(t, c, 0.74, -0.1, 3.62, 0.06, 0.74, OAK)
	var fronts: Array[String] = ["kitsune", "hanabi", "tsubame", "kamado", "namazu"]
	for i in 5:
		var at := t.translated_local(Vector3(c - 1.4 + i * 0.7, 0.8, -0.2))
		k.cylinder(at, 0.17, 0.15, 0.06, 8, INK)
		k.cylinder(at.translated_local(Vector3(0, 0.06, 0)), 0.05, 0.05, 0.07, 6, STEEL)
		_show.head(at * Transform3D(Basis(Vector3.UP, 0.35 - i * 0.17), Vector3(0, 0.13, 0.02)), 1.3, fronts[i], glow[i % 4])
		var card := at * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.05, -0.23))
		k.beam(card, Vector3(0.2, 0.11, 0.012), CREAM)
		_print(k, card, -0.1, 0.1, 0.03, 0.055, glow[i % 4].lerp(INK, 0.3), -0.008)
		_print(k, card, -0.08, 0.03, 0.004, 0.016, INK, -0.008)
		_print(k, card, -0.08, 0.055, -0.014, -0.006, Color("8d8880"), -0.008)
		_print(k, card, 0.0, 0.08, -0.042, -0.022, Color("c9402f"), -0.008)
	# Against the back wall: boxes on a chest of drawers, with a chest among them.
	k.box(t, c, FLOOR, deep - 0.28, 3.5, 0.95, 0.5, Color("8a5a3c"))
	_drawers(k, t, c, 0.14, deep - 0.53, 3.3, 0.8, 5, 1, Color("a06a45"))
	k.box(t, c, FLOOR + 0.95, deep - 0.28, 3.56, 0.04, 0.56, OAK)
	for i in 6:
		if i == 3:
			_show.torso(t.translated_local(Vector3(c + 0.3, 1.08, deep - 0.33)), 0.95, "shirasagi", glow[0])
		elif i != 4:
			_boxed(k, t * Transform3D(Basis(Vector3.UP, (i % 3 - 1) * 0.12), Vector3(c - 1.45 + i * 0.58, 1.06, deep - 0.33)), 0.44, 0.5, 0.3, [Color("e2543b"), Color("2f8f98"), Color("f2b33d"), CREAM, CREAM, Color("7d3f6d")][i], i)
	for y: float in [1.78, 2.5]:
		k.box(t, c, y, deep - 0.22, 3.5, 0.05, 0.42, OAK)
	for i in 9:
		var at := t.translated_local(Vector3(c - 1.55 + i * 0.39, 1.83, deep - 0.25))
		match i % 3:
			0: _jar(k, at, 1.15, glow[(i / 3) % 4])
			1: _boxed(k, at, 0.32, 0.4, 0.26, [Color("6fae58"), Color("34508c"), Color("f58f6c")][i / 3], i + 1)
			2: _spool(k, at, 0.13, 0.3, [Color("d98a4e"), BRASS, Color("7fd0cf")][i / 3])
	for i in 4:
		_crate(k, t.translated_local(Vector3(c - 1.3 + i * 0.86, 2.55, deep - 0.24)), 0.6, 0.34, 0.36, [Color("b8845a"), Color("c59a68"), Color("9a6b48"), Color("b8845a")][i], Color("d5573a") if i % 2 else CREAM)
	# A ladder to the top shelf, and a lamp over the aisle.
	for z: float in [1.45, 1.9]:
		k.strut(t * Vector3(o.x + 0.75, FLOOR, z), t * Vector3(o.x + 0.1, 2.7, z), 0.05, 0.05, Color("c59a68"))
	for i in 6:
		var u := 0.12 + i * 0.15
		k.box(t, lerpf(o.x + 0.75, o.x + 0.1, u), lerpf(FLOOR, 2.7, u), 1.675, 0.04, 0.035, 0.45, Color("c59a68"))
	_lamp(k, t, Vector3(c + 0.3, o.w, 1.55), 0.45, Color("d5573a"), 0.3)
	# Limbs on hooks along the lintel.
	k.box(t, c, 2.98, 0.05, 3.4, 0.05, 0.05, STEEL)
	for i in 6:
		_hung(k, t.translated_local(Vector3(c - 1.45 + i * 0.58, 2.98, 0.05)), (i * 3 + 1) % 8, "arm_r" if i % 2 else "legs", 0.95)
	_frame(k, t, o, Color("f2724f"), Color("ff9f45"), false)
	k.contact(t * Vector3(c, 0.08, -0.3), 1.9, 0.5)


## Cool half: three champions of the season on a stepped podium at the door of their hall, their cups on the
## bench under a wall of light.
func _star_case(k: CityMesh, t: Transform3D, o: Vector4) -> void:
	var c := (o.x + o.y) / 2
	var deep := 2.8
	_room(k, t, o, deep, Color("152c48"), Color("2f86a6"), Color("26323c"))
	k.kind = CityMesh.NEON
	for i in 9:
		# Honeycomb of light behind the podium.
		var h := Vector2((i % 5 - 2) * 0.66, 0.0 if i < 5 else 0.57)
		if i >= 5:
			h.x += 0.33
		for n in 6:
			var a := TAU * n / 6 + PI / 6
			var b := a + TAU / 6
			k.strut(t * Vector3(c + h.x + cos(a) * 0.33, 1.95 + h.y + sin(a) * 0.33, deep - 0.02), t * Vector3(c + h.x + cos(b) * 0.33, 1.95 + h.y + sin(b) * 0.33, deep - 0.02), 0.02, 0.01, Color("4fb6cc"), t.basis.z)
	k.kind = CityMesh.METAL
	k.box(t, c, 0.12, 0.1, 3.5, 0.5, 1.0, Color("2c3a4c"))
	k.kind = CityMesh.NEON
	k.box(t, c, 0.5, -0.41, 3.3, 0.04, 0.02, CYAN)
	k.box(t, c, FLOOR + 0.62, deep - 0.52, 3.0, 0.03, 0.02, CYAN)
	k.kind = CityMesh.PAINT
	k.box(t, c, 0, 0.1, 3.4, 0.14, 0.9, INK)
	k.box(t, c, 0.62, 0.1, 3.6, 0.06, 1.1, Color("46566a"))
	var cast: Array[Dictionary] = [
		{"head": "kitsune", "torso": "kitsune", "arm_r": "kitsune", "arm_l": "hanabi", "legs": "kitsune"},
		{"head": "hanabi", "torso": "tsubame", "arm_r": "hanabi", "arm_l": "kamado", "legs": "shirasagi"},
		{"head": "namazu", "torso": "namazu", "arm_r": "komainu", "arm_l": "namazu", "legs": "namazu"}]
	for i in 3:
		var tall := 0.32 if i == 1 else 0.12
		var at := t * Transform3D(Basis(Vector3.UP, (i - 1) * 0.3), Vector3(c - 1.1 + i * 1.1, 0.68, 0.5 if i == 1 else 0.2))
		_stand(k, at, 0.46, tall, [Color("ff9ad0"), Color("ffd27a"), Color("a8f06a")][i])
		_show.robot(at.translated_local(Vector3(0, tall + 0.03, 0)), 1.32, cast[i], [Color("ff6f9a"), Color("ffb347"), Color("7be06a")][i])
	# Cups of the seasons before on a bench along the back wall.
	k.box(t, c, FLOOR, deep - 0.3, 3.2, 0.62, 0.44, Color("2c3a4c"))
	for i in 5:
		var cup := t.translated_local(Vector3(c - 1.2 + i * 0.6, FLOOR + 0.62, deep - 0.3))
		var metal: Color = [BRASS, STEEL, BRASS, Color("c98a58"), BRASS][i]
		k.cylinder(cup, 0.09, 0.07, 0.05, 8, INK)
		k.cylinder(cup.translated_local(Vector3(0, 0.05, 0)), 0.025, 0.025, 0.12 + 0.04 * (i % 2), 6, metal, false)
		k.cylinder(cup.translated_local(Vector3(0, 0.17 + 0.04 * (i % 2), 0)), 0.05, 0.13, 0.2 + 0.05 * (i % 3), 8, metal, false, CityMesh.shade(metal, 0.3))
	_frame(k, t, o, Color("34508c"), CYAN, false)
	k.contact(t * Vector3(c, 0.08, -0.3), 1.9, 0.5)


## Boutique: rose plaster, arches open on its salon and a giant threaded needle.
func _boutique(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 7.0
	var rose := Color("cdaaa2")
	var plum := Color("7d3f6d")
	_shell(k, t, w, h, d, 3.5, rose)
	_foot(k, t, w, d, 0.6, CREAM, CityMesh.STONE, [Vector2(-4.465, -1.935), Vector2(1.935, 4.465)])
	k.box(t, 0, 3.55, d / 2, w + 0.3, 0.22, d + 0.3, CREAM)
	k.box(t, 0, h - 0.1, d / 2, w + 0.6, 0.35, d + 0.6, CREAM)
	for i in 14:
		k.box(t, -w / 2 + 0.35 + i * (w - 0.7) / 13.0, h - 0.4, -0.18, 0.3, 0.3, 0.3, CREAM)
	# Panelled plum shop front with an arch on each side of the door.
	for x: float in [-w / 2 + 0.265, -1.3, 1.3, w / 2 - 0.265]:
		k.box(t, x, 0.6, -0.06, 0.54 if absf(x) > 2.0 else 1.27, 2.95, 0.12, plum)
		k.box(t, x, 0.75, -0.13, 0.26 if absf(x) > 2.0 else 0.2, 2.6, 0.03, CityMesh.shade(plum, 0.14))
	k.box(t, 0, 2.4, -0.06, 1.6, 1.15, 0.12, plum)
	for s: float in [-1.0, 1.0]:
		_salon(k, t.translated_local(Vector3(s * 3.2, 0, 0)), s, plum)
		# Basket of flowers by the door.
		k.box(t, s * 1.15, 2.62, -0.35, 0.04, 0.04, 0.55, INK)
		k.box(t, s * 1.15, 2.2, -0.52, 0.015, 0.44, 0.015, INK)
		k.cylinder(t.translated_local(Vector3(s * 1.15, 1.98, -0.52)), 0.1, 0.22, 0.22, 9, Color("8a5a3c"))
		k.under(t.translated_local(Vector3(s * 1.15, 1.98, -0.52)), 0.1, Color("8a5a3c"), 9)
		CityProps.greens(k.fine(), t.translated_local(Vector3(s * 1.15, 2.17, -0.52)), 0.3, 14, 3 if s > 0 else 0)
	k.add(_b._stamp("door", plum, CREAM), t.translated_local(Vector3(0, 0.02, -0.06)))
	CityBuildings._note_door(t, 0)
	_mat(k, t, 0, -1.3, 1.7, 0.9, Color("7a3f69"), CREAM)
	_b.awning(k, t.translated_local(Vector3(0, 3.35, -0.1)), 2.1, 0.9, plum, CREAM)
	var sign_at := _bracket(k, t, -w / 2 + 0.23, 2.5, CREAM, plum)
	_spool(k, sign_at.translated_local(Vector3(0, -0.17, 0)), 0.12, 0.34, Color("2f9fa8"))
	_board(k, t, 3.75, 7.6, 1.05, plum, CREAM, BRASS, "THREAD & STEAM", 0.68)
	_windows(k, t, "tall", [-3.0, 0.0, 3.0], 4.75, plum, CREAM)
	# Rooftop spool, needle and the thread that ties them together.
	var s := t.translated_local(Vector3(-1.6, h + 0.25, 1.6))
	_spool(k, s, 1.35, 2.5, Color("2f9fa8"), 18, 6, false)
	var a := t * Vector3(0.2, h + 0.3, 1.2)
	var b := t * Vector3(3.6, h + 4.4, 1.2)
	k.strut(a, a.lerp(b, 0.86), 0.2, 0.2, Color("dfe6ee"), t.basis.z)
	var side := t.basis.x.cross(Vector3.UP).cross((b - a).normalized()).normalized() * 0.16
	for q: float in [-1.0, 1.0]:
		k.strut(a.lerp(b, 0.84) + side * q, b + side * q, 0.12, 0.12, Color("dfe6ee"), t.basis.z)
	k.strut(b - side * 1.6, b + side * 1.6, 0.14, 0.14, Color("dfe6ee"), t.basis.z)
	var loose := t * Vector3(-0.62, h + 1.6, 1.38) # on the winding, where it faces the needle
	var last := loose
	for i in range(1, 11):
		var u := i / 10.0
		var p := loose.lerp(a.lerp(b, 0.93), u) - Vector3.UP * sin(u * PI) * 0.9
		k.strut(last, p, 0.09, 0.09, Color("2f9fa8"))
		last = p
	# Steam stack.
	k.cylinder(t.translated_local(Vector3(w / 2 - 0.8, h, 4)), 0.3, 0.3, 2.2, 8, BRASS)
	for i in 4:
		k.ball(t.translated_local(Vector3(w / 2 - 0.8 + i * 0.35, h + 2.6 + i * 0.6, 4)), Vector3.ONE * (0.4 + i * 0.16), 14, 9, Color("f0ece7"), Color.WHITE)


## Arch open on a dressing room: coats on busts or a robot in its scarf on the low sill, and behind them the rail,
## the shelves of cloth and the lamp of the salon.
func _salon(k: CityMesh, t: Transform3D, side: float, plum: Color) -> void:
	var r := 1.27
	var spring := 3.3 - r
	var sill := 0.3
	var deep := 2.6
	var o := Vector4(-r, r, sill, 3.3)
	_room(k, t, o, deep, Color("a0676b"), Color("f0c39a"), Color("b08a66"), CityMesh.WOOD)
	for i in 12:
		var a := PI * i / 12
		var b := PI * (i + 1) / 12
		var pa := Vector3(cos(a) * r, spring + sin(a) * r, -0.12)
		var pb := Vector3(cos(b) * r, spring + sin(b) * r, -0.12)
		k.quad_n([t * pa, t * pb, t * Vector3(pb.x, 3.56, -0.12), t * Vector3(pa.x, 3.56, -0.12)], [-t.basis.z, -t.basis.z, -t.basis.z, -t.basis.z], [plum, plum, plum, plum])
		k.quad(t * (pb + Vector3(0, 0, 0.2)), t * (pa + Vector3(0, 0, 0.2)), t * pa, t * pb, CREAM)
		var u := 1.09
		k.quad(t * (pa + Vector3(0, 0, -0.05)), t * (pb + Vector3(0, 0, -0.05)), t * Vector3(pb.x * u, spring + sin(b) * r * u, -0.17), t * Vector3(pa.x * u, spring + sin(a) * r * u, -0.17), CREAM)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * (r + 0.05), sill, -0.06, 0.13, spring - sill, 0.22, CREAM)
	k.box(t, 0, sill - 0.12, -0.16, r * 2 + 0.4, 0.14, 0.5, CREAM)
	k.faced_box(t, 0, 0, 0, r * 2 - 0.01, sill - 0.12, 0.14, CREAM, CityMesh.STONE)
	# Drapes tied back at both sides.
	for s: float in [-1.0, 1.0]:
		for n in 3:
			k.box(t, s * (r - 0.1 - n * 0.09), sill + 0.33 + n * 0.35, 0.16 + n * 0.03, 0.1, 2.62 - sill - n * 0.35, 0.06, CityMesh.shade(plum, 0.1 * (n % 2) + 0.12))
	if side < 0:
		_bust(k, t.translated_local(Vector3(-0.55, sill, 0.32)), Color("e2543b"), Color("ffe2b8"), 0)
		_bust(k, t.translated_local(Vector3(0.12, sill, 0.55)), Color("2f9fa8"), CREAM, 1)
		k.box(t, 0.78, sill, 0.3, 0.44, 0.34, 0.4, OAK)
		_hat(k, t.translated_local(Vector3(0.78, sill + 0.34, 0.3)), Color("34508c"), BRASS)
		for i in 3:
			_spool(k, t.translated_local(Vector3(0.55 + i * 0.2, sill, 0.0)), 0.075, 0.18, [Color("f2b33d"), Color("e2543b"), Color("2f9fa8")][i])
		# Ready to wear on a rail along the back wall, hats on the shelf over it.
		k.box(t, 0, 2.05, deep - 0.3, 2.2, 0.035, 0.035, BRASS)
		for i in 4:
			_coat(k, t.translated_local(Vector3(-0.8 + i * 0.54, 2.05, deep - 0.3)), [Color("34508c"), Color("f2b33d"), Color("7fd0cf"), Color("e58a72")][i], CREAM)
		k.box(t, 0, 2.42, deep - 0.2, 2.3, 0.04, 0.36, OAK)
		_hat(k, t.translated_local(Vector3(-0.6, 2.46, deep - 0.2)), Color("e2543b"), CREAM)
		_hat(k, t.translated_local(Vector3(0.55, 2.46, deep - 0.2)), Color("2f9fa8"), BRASS)
	else:
		_stand(k, t.translated_local(Vector3(-0.42, sill, 0.42)), 0.42, 0.12, Color("ffc08a"))
		_show.robot(t * Transform3D(Basis(Vector3.UP, -0.15), Vector3(-0.42, sill + 0.15, 0.42)), 1.25, {"head": "shirasagi", "torso": "kitsune", "arm_r": "shirasagi", "arm_l": "shirasagi", "legs": "kitsune"}, Color("ff9ad0"))
		_bust(k, t.translated_local(Vector3(0.45, sill, 0.6)), Color("f2b33d"), Color("34508c"), 2)
		for i in 5:
			# Bolts of cloth lean in the corner.
			k.cylinder(t * Transform3D(Basis(Vector3.BACK, -0.1), Vector3(0.72 + (i % 3) * 0.17, sill, 0.15 + (i / 3) * 0.2)), 0.075, 0.075, 0.7 + 0.12 * (i % 3), 8, [Color("2f9fa8"), Color("e2543b"), CREAM, Color("7d3f6d"), Color("6fae58")][i])
		for i in 4:
			k.box(t, -1.0 + (i % 2) * 0.02, sill + i * 0.08, 0.1, 0.36, 0.07, 0.3, [Color("34508c"), CREAM, Color("e58a72"), Color("2f9fa8")][i])
		# The cutting counter at the back, cloth by the bolt on the wall behind it.
		k.box(t, 0, sill, deep - 0.75, 1.7, 0.86, 0.5, plum)
		k.box(t, 0, sill + 0.86, deep - 0.75, 1.8, 0.05, 0.58, OAK)
		k.box(t, 0.5, sill + 0.91, deep - 0.75, 0.3, 0.2, 0.26, BRASS)
		for row in 3:
			k.box(t, 0, 1.55 + row * 0.48, deep - 0.16, 2.3, 0.04, 0.3, OAK)
			for i in 8:
				k.trim_box(t, -0.98 + i * 0.28, 1.59 + row * 0.48, deep - 0.16, 0.22, 0.3 + 0.05 * ((i + row) % 2), 0.24, [Color("2f9fa8"), Color("e2543b"), CREAM, Color("f2b33d"), Color("34508c"), Color("7fd0cf"), Color("e58a72"), Color("6fae58")][(i * 3 + row * 5) % 8])
	_globe(k, t, Vector3(0, 3.3, 1.45), 0.28, 0.32)


## Dressmaker's bust: 0 long coat with belt, 1 short jacket and scarf, 2 cape.
func _bust(k: CityMesh, t: Transform3D, cloth: Color, trim: Color, cut: int) -> void:
	k.cylinder(t, 0.2, 0.16, 0.04, 10, INK)
	k.cylinder(t.translated_local(Vector3(0, 0.04, 0)), 0.03, 0.03, 0.6, 6, BRASS)
	var hem := 0.45 if cut == 0 else 0.72
	var dark := CityMesh.shade(cloth, -0.25)
	k.cylinder(t.translated_local(Vector3(0, hem, 0)), 0.31 if cut != 1 else 0.23, 0.19, 1.0 - hem, 12, dark, false, cloth)
	k.cylinder(t.translated_local(Vector3(0, 1.0, 0)), 0.19, 0.25, 0.3, 12, cloth, false, cloth)
	k.cylinder(t.translated_local(Vector3(0, 1.3, 0)), 0.25, 0.09, 0.13, 12, cloth, false, CityMesh.shade(cloth, 0.12))
	k.cylinder(t.translated_local(Vector3(0, 1.42, 0)), 0.07, 0.06, 0.12, 8, Color("e8cfa8"))
	k.bead(t * Vector3(0, 1.57, 0), 0.05, BRASS, true)
	if cut == 2:
		k.cylinder(t.translated_local(Vector3(0, 0.82, 0)), 0.42, 0.13, 0.6, 12, cloth, false, CityMesh.shade(cloth, 0.15))
		k.cylinder(t.translated_local(Vector3(0, 0.8, 0)), 0.43, 0.42, 0.05, 12, trim, false)
		k.box(t, 0, 1.33, -0.16, 0.08, 0.08, 0.03, BRASS)
	else:
		for s: float in [-1.0, 1.0]:
			k.strut(t * Vector3(s * 0.24, 1.3, 0), t * Vector3(s * 0.33, 0.86, -0.04), 0.11, 0.11, cloth)
			k.strut(t * Vector3(s * 0.325, 0.9, -0.035), t * Vector3(s * 0.335, 0.82, -0.045), 0.125, 0.125, trim)
			k.beam(t * Transform3D(Basis(Vector3.BACK, s * 0.35), Vector3(s * 0.075, 1.22, -0.225)), Vector3(0.09, 0.26, 0.02), trim)
		for i in 3:
			k.box(t, 0.03, 0.74 + i * 0.13, -0.255 + i * 0.015, 0.035, 0.035, 0.02, BRASS)
	if cut == 0:
		k.cylinder(t.translated_local(Vector3(0, 0.97, 0)), 0.2, 0.2, 0.07, 12, INK, false)
		k.box(t, 0, 0.965, -0.205, 0.09, 0.08, 0.02, BRASS)
	elif cut == 1:
		k.cylinder(t.translated_local(Vector3(0, 1.36, 0)), 0.14, 0.12, 0.1, 10, Color("f2b33d"))
		k.box(t, 0.1, 1.0, -0.23, 0.1, 0.38, 0.03, Color("f2b33d"))


func _hat(k: CityMesh, t: Transform3D, felt: Color, band: Color) -> void:
	k.cylinder(t, 0.2, 0.18, 0.025, 12, felt)
	k.cylinder(t.translated_local(Vector3(0, 0.025, 0)), 0.12, 0.12, 0.05, 12, band, false)
	k.cylinder(t.translated_local(Vector3(0, 0.07, 0)), 0.12, 0.1, 0.1, 12, felt)


## Clinic: white and mint, round window, with the winding key as its emblem.
func _clinic(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 7.0
	var white := Color("f7fbf6")
	var mint := Color("6cc3ab")
	var ward := Vector4(-5.15, -2.55, 0.3, 3.05)
	var rehab := Vector4(2.55, 5.15, 0.3, 3.05)
	_shell(k, t, w, h, d, 3.4, white)
	_front(k, t, w, 3.4, [ward, rehab], white, CityMesh.PANEL)
	_foot(k, t, w, d, 0.9, mint, CityMesh.CLAD, [Vector2(ward.x, ward.y), Vector2(rehab.x, rehab.y)])
	for o: Vector4 in [ward, rehab]:
		k.faced_box(t, (o.x + o.y) / 2, 0, 0, o.y - o.x, o.z - 0.1, 0.14, mint, CityMesh.CLAD)
	k.box(t, 0, 3.4, d / 2, w + 0.3, 0.2, d + 0.3, mint)
	k.box(t, 0, h - 0.1, d / 2, w + 0.5, 0.4, d + 0.5, mint)
	k.box(t, 0, h + 0.3, d / 2, w + 0.1, 0.3, d + 0.1, white)
	# Glass vestibule under a rounded canopy.
	k.box(t, 0, 0.05, -0.1, 3.4, 3.0, 0.3, mint)
	for x: float in [-0.76, 0.76]:
		_b._glass(k, t.translated_local(Vector3(x, 0.15, -0.28)), 1.4, 2.7)
		k.box(t, x * 0.25, 1.0, -0.32, 0.07, 0.6, 0.07, BRASS)
		k.box(t, x, 1.55, -0.3, 1.3, 0.12, 0.02, mint)
	k.kind = CityMesh.NEON
	k.box(t, 0, 2.9, -0.95, 3.2, 0.03, 0.14, Color("e6fff6"))
	k.box(t, 0, 3.0, -1.885, 4.0, 0.05, 0.02, Color("7be0c0"))
	k.kind = CityMesh.PAINT
	_mat(k, t, 0, -1.05, 2.6, 1.0, Color("2f7f6e"), Color("dff5ea"))
	# The way out starts under the canopy, between its posts.
	CityBuildings._note_door(t.translated_local(Vector3(0, 0, -1.7)), 0, 3.4)
	k.box(t, 0, 3.02, -0.9, 4.2, 0.2, 1.9, white)
	k.box(t, 0, 2.94, -1.82, 4.2, 0.34, 0.12, mint)
	for x: float in [-1.9, 1.9]:
		k.box(t, x, 0, -1.7, 0.14, 3.0, 0.14, white)
	_board(k, t, 3.7, w - 0.8, 1.05, white, Color("1f6f66"), mint, "WINDING CLINIC", 0.66)
	_windows(k, t, "sash", [-4.2, -2.6, 2.6, 4.2], 5.1, mint, white)
	# Round emblem breaking the roof line.
	var c := t.translated_local(Vector3(0, h + 0.75, -0.1)) * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
	k.cylinder(c, 1.95, 1.95, 0.4, 20, mint)
	k.under(c, 1.95, mint, 20)
	k.cylinder(c.translated_local(Vector3(0, 0.1, 0)), 1.65, 1.65, 0.4, 20, Color("fffdf2"))
	k.wind_key(t.translated_local(Vector3(0, h - 0.45, -0.68)), 2.3, Color("e2543b"))
	_ward(k, t, ward, mint)
	_rehab(k, t, rehab, mint)
	var sign_at := _bracket(k, t, 2.2, 2.45, white, mint)
	for x: float in [-0.07, 0.07]:
		k.wind_key(sign_at * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, -0.24, 0)), 0.46, Color("e2543b"))
	for s: float in [-1.0, 1.0]:
		CityTech.solar(k, t * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(s * 3.4, h + 1.0, 4.6)), 3.4, 2.6, h + 0.6)


## Recovery ward, open to the square: a patient on the pad, wired to a monitor while an arm winds it up, and behind
## it the couch, the screen and the cabinet.
func _ward(k: CityMesh, t: Transform3D, o: Vector4, mint: Color) -> void:
	var c := (o.x + o.y) / 2
	var deep := 2.5
	var white := Color("f7fbf6")
	_room(k, t, o, deep, Color("2c6f66"), Color("a9e4d2"), Color("dfe8e4"))
	_stand(k, t.translated_local(Vector3(c + 0.35, o.z, 0.5)), 0.48, 0.12, Color("8ff0d0"))
	_show.robot(t * Transform3D(Basis(Vector3.UP, 0.25), Vector3(c + 0.35, o.z + 0.15, 0.5)), 1.22, {"head": "komainu", "torso": "hanabi", "arm_r": "komainu", "arm_l": "silent", "legs": "hanabi"}, Color("7be06a"))
	CityTech.repair_arm(k, t.translated_local(Vector3(c + 1.02, o.z, 0.75)), Vector3(-0.28, 1.05, -0.2), mint, 0.42)
	# Monitor with the beat of a kokoro.
	k.box(t, c - 0.72, o.z, 0.62, 0.42, 0.62, 0.4, white)
	k.trim_box(t, c - 0.72, o.z + 0.12, 0.42, 0.32, 0.16, 0.02, mint)
	k.trim_box(t, c - 0.72, o.z + 0.36, 0.42, 0.32, 0.16, 0.02, mint)
	k.box(t, c - 0.72, o.z + 0.62, 0.66, 0.08, 0.16, 0.08, STEEL)
	k.box(t, c - 0.72, o.z + 0.78, 0.6, 0.82, 0.56, 0.08, INK)
	k.kind = CityMesh.NEON
	k.trim_box(t, c - 0.72, o.z + 0.82, 0.555, 0.74, 0.48, 0.01, Color("0d3a3c"))
	var last := Vector3(c - 1.05, o.z + 1.04, 0.54)
	for p: Vector2 in [Vector2(0.18, 0), Vector2(0.24, 0.08), Vector2(0.30, -0.12), Vector2(0.36, 0.2), Vector2(0.42, -0.05), Vector2(0.48, 0), Vector2(0.66, 0)]:
		var next := Vector3(c - 1.05 + p.x, o.z + 1.04 + p.y, 0.54)
		k.strut(t * last, t * next, 0.018, 0.005, Color("8dffb0"), t.basis.z)
		last = next
	k.box(t, c, o.w - 0.05, 1.5, 1.5, 0.04, 0.4, Color("e6fff6"))
	k.kind = CityMesh.PAINT
	for i in 2:
		var a := Vector3(c - 0.4, o.z + 0.9 - i * 0.12, 0.62)
		var b := Vector3(c + 0.2, o.z + 1.0 - i * 0.14, 0.4)
		var m := (a + b) / 2 - Vector3(0, 0.3, 0)
		k.strut(t * a, t * m, 0.02, 0.02, [Color("e2543b"), INK][i])
		k.strut(t * m, t * b, 0.02, 0.02, [Color("e2543b"), INK][i])
	# Couch along the back wall, a folding screen at its head and the cabinet of springs over its foot.
	k.box(t, c - 0.35, o.z, deep - 0.4, 1.7, 0.4, 0.66, white)
	k.box(t, c - 0.35, o.z + 0.4, deep - 0.4, 1.66, 0.1, 0.62, mint)
	k.box(t, c - 1.0, o.z + 0.5, deep - 0.4, 0.36, 0.08, 0.5, white)
	for i in 3:
		k.beam(t * Transform3D(Basis(Vector3.UP, 0.45 if i % 2 else -0.45), Vector3(c + 0.34 + i * 0.36, o.z + 0.85, deep - 0.5)), Vector3(0.42, 1.6, 0.03), mint if i % 2 else CityMesh.shade(mint, 0.25))
	k.trim_box(t, c - 0.2, o.z + 1.3, deep - 0.11, 0.9, 0.8, 0.22, white)
	for s: float in [-1.0, 1.0]:
		k.trim_box(t, c - 0.2 + s * 0.22, o.z + 1.35, deep - 0.235, 0.4, 0.7, 0.03, mint)
		k.trim_box(t, c - 0.2 + s * 0.05, o.z + 1.62, deep - 0.26, 0.03, 0.14, 0.03, BRASS)
	_frame(k, t, o, white, Color("7be0c0"))


## Dispensary, open to the square: replacement limbs on hooks and heads on their pads at the front, the counter
## behind them and kokoro cells in rows on the back wall.
func _rehab(k: CityMesh, t: Transform3D, o: Vector4, mint: Color) -> void:
	var c := (o.x + o.y) / 2
	var deep := 2.5
	var white := Color("f7fbf6")
	_room(k, t, o, deep, Color("2c6f66"), Color("b8ead9"), Color("dfe8e4"))
	k.box(t, c, 2.84, 0.4, 2.4, 0.05, 0.05, STEEL)
	for i in 5:
		_hung(k, t.translated_local(Vector3(c - 0.96 + i * 0.48, 2.84, 0.4)), [3, 0, 7, 2, 5][i], "arm_l" if i % 2 else "arm_r", 1.0)
	for row in 3:
		k.box(t, c, 1.42 + row * 0.44, deep - 0.2, 2.5, 0.04, 0.36, white)
	for i in 6:
		_jar(k, t.translated_local(Vector3(c - 1.0 + i * 0.4, 1.46, deep - 0.23)), 1.0, [Color("7be06a"), Color("58d8ff"), Color("ff9a4a")][i % 3])
	for i in 7:
		k.box(t, c - 1.05 + i * 0.35, 1.9, deep - 0.2, 0.26, 0.22 + 0.06 * (i % 2), 0.26, [white, mint, Color("ff9a4a"), white, Color("58d8ff"), mint, white][i])
		_print(k, t, c - 1.13 + i * 0.35, c - 0.97 + i * 0.35, 1.96, 2.04, Color("1f6f66") if i % 2 == 0 else white, deep - 0.334)
	# Counter of the dispensary.
	k.box(t, c, o.z, deep - 0.95, 2.2, 0.82, 0.5, white)
	k.trim_box(t, c, o.z + 0.1, deep - 1.215, 2.0, 0.6, 0.03, mint)
	k.box(t, c, o.z + 0.82, deep - 0.95, 2.3, 0.05, 0.58, mint)
	k.box(t, c + 0.6, o.z + 0.87, deep - 0.95, 0.34, 0.05, 0.26, INK)
	k.cylinder(t.translated_local(Vector3(c + 0.6, o.z + 0.92, deep - 0.95)), 0.03, 0.03, 0.16, 6, STEEL, false)
	k.cylinder(t.translated_local(Vector3(c + 0.6, o.z + 1.08, deep - 0.95)), 0.16, 0.13, 0.03, 10, BRASS)
	k.kind = CityMesh.NEON
	k.box(t, c, o.w - 0.05, 1.5, 1.5, 0.04, 0.4, Color("e6fff6"))
	k.kind = CityMesh.PAINT
	_show.head(t * Transform3D(Basis(Vector3.UP, 0.25), Vector3(c - 0.78, o.z + 0.06, 0.35)), 1.2, "shirasagi", Color("7be06a"))
	_show.head(t * Transform3D(Basis(Vector3.UP, -0.2), Vector3(c + 0.8, o.z + 0.06, 0.35)), 1.2, "silent", Color("ff9a4a"))
	k.box(t, c - 0.78, o.z, 0.35, 0.44, 0.07, 0.36, mint)
	k.box(t, c + 0.8, o.z, 0.35, 0.44, 0.07, 0.36, mint)
	# A great mainspring between them.
	k.box(t, c, o.z, 0.35, 0.7, 0.06, 0.34, INK)
	for i in 26:
		var a := i * 0.62
		var b := (i + 1) * 0.62
		var ra := 0.05 + i * 0.0068
		k.strut(t * Vector3(c + cos(a) * ra, o.z + 0.3 + sin(a) * ra, 0.35), t * Vector3(c + cos(b) * (ra + 0.0068), o.z + 0.3 + sin(b) * (ra + 0.0068), 0.35), 0.016, 0.12, BRASS, t.basis.z)
	_frame(k, t, o, white, Color("7be0c0"))


## Ramen counter: vermilion stall with a steaming bowl the size of a cart.
func _ramen(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 4.2
	var red := Color("b4553f")
	# Flanks and rear: the kitchen stands open to the counter.
	k.kind = CityMesh.PLASTER
	var p: Array[Vector3] = [Vector3(-w / 2, 0, 1.2), Vector3(w / 2, 0, 1.2), Vector3(w / 2, 0, d), Vector3(-w / 2, 0, d)]
	for i in range(1, 4):
		k.quad2(t * p[(i + 1) % 4], t * p[i], t * (p[i] + Vector3(0, h, 0)), t * (p[(i + 1) % 4] + Vector3(0, h, 0)), CityMesh.shade(red, -0.25), red)
	_face(k, t, -w / 2, w / 2, 3.45, h, 1.2, red, red)
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0, d / 2, w + 0.1, 0.25, d + 0.1, Color("86827d"))
	for x: float in [-w / 2 + 0.15, -1.7, 1.7, w / 2 - 0.15]:
		k.box(t, x, 0, 0.1, 0.26, h, 0.26, WOOD)
	_kitchen(k, t, w, red)
	_ramen_walls(k, t, w, d, h, red)
	k.kind = CityMesh.WOOD
	k.box(t, 0, 0.1, 0.25, w - 0.7, 0.95, 0.5, WOOD)
	for i in 9:
		k.trim_box(t, -4.0 + i * 1.0, 0.2, -0.01, 0.9, 0.76, 0.03, Color("8a5a40"))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0.02, 0.2, w - 0.8, 0.12, 0.44, INK)
	k.box(t, 0, 1.05, 0.05, w - 0.5, 0.09, 0.95, Color("e0a868"))
	k.box(t, 0, 1.14, 0.42, w - 0.6, 0.16, 0.2, Color("c98a58"))
	k.box(t, 0, 0.32, -0.12, w - 1.0, 0.05, 0.05, BRASS)
	for i in 6:
		var x := -3.6 + i * 1.44
		var stool := t.translated_local(Vector3(x, 0.05, -0.95))
		k.cylinder(stool, 0.2, 0.17, 0.05, 10, INK)
		k.cylinder(stool.translated_local(Vector3(0, 0.05, 0)), 0.045, 0.045, 0.56, 8, STEEL, false)
		k.cylinder(stool.translated_local(Vector3(0, 0.24, 0)), 0.16, 0.16, 0.03, 10, BRASS)
		k.cylinder(stool.translated_local(Vector3(0, 0.6, 0)), 0.23, 0.25, 0.04, 12, STEEL, false)
		k.cylinder(stool.translated_local(Vector3(0, 0.64, 0)), 0.26, 0.23, 0.09, 12, red, true, CityMesh.shade(red, 0.2))
		k.contact(t * Vector3(x, 0.075, -0.95), 0.42, 0.6)
		if i in [0, 2, 3, 5]:
			_ramen_bowl(k, t.translated_local(Vector3(x + 0.1, 1.14, -0.12)), Color("34508c") if i % 2 else CREAM)
		# Condiments in reach of every other stool.
		if i % 2:
			var tray := t.translated_local(Vector3(x - 0.72, 1.14, 0.1))
			k.box(tray, 0, 0, 0, 0.42, 0.02, 0.18, INK)
			k.cylinder(tray.translated_local(Vector3(-0.13, 0.02, 0)), 0.05, 0.03, 0.17, 8, Color("8a2f28"))
			k.cylinder(tray.translated_local(Vector3(0, 0.02, 0)), 0.045, 0.045, 0.11, 8, Color("f2b33d"))
			k.cylinder(tray.translated_local(Vector3(0.13, 0.02, 0)), 0.045, 0.055, 0.13, 8, WOOD)
			for n in 4:
				k.beam(tray * Transform3D(Basis(Vector3.BACK, (n - 1.5) * 0.12), Vector3(0.13 + (n - 1.5) * 0.015, 0.17, 0)), Vector3(0.01, 0.2, 0.01), Color("e0bd85"))
	# Short curtain split in panels, and paper lanterns at the ends.
	for i in 8:
		var x := -3.85 + i * 1.1
		k.trim_box(t, x, 2.5, -0.1, 1.02, 0.52, 0.025, Color("2f4a78"))
		k.trim_box(t, x, 2.53, -0.115, 1.02, 0.05, 0.01, CREAM)
		if i % 2 == 0:
			k.cylinder(t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x, 2.78, -0.12)), 0.15, 0.15, 0.012, 14, CREAM)
			k.trim_box(t, x, 2.7, -0.14, 0.18, 0.05, 0.01, red)
			for n in 3:
				k.trim_box(t, x - 0.05 + n * 0.05, 2.78, -0.14, 0.015, 0.09, 0.01, red)
	k.box(t, 0, 3.0, -0.1, w - 0.5, 0.05, 0.05, WOOD)
	for s: float in [-1.0, 1.0]:
		_lantern(k, t.translated_local(Vector3(s * (w / 2 - 0.35), 2.05, -0.95)), red)
	_mat(k, t, 3.3, -2.0, 1.3, 0.8, red, CREAM)
	# The whole counter is the way in: people come and go from every stool.
	CityBuildings._note_door(t.translated_local(Vector3(0, 0, -1.2)), 0, w - 1.0)
	# The sign hangs from the end post, over the alley: a steaming bowl.
	var sign_at := _bracket(k, t, w / 2 + 0.12, 2.75, CREAM, red)
	for x: float in [-0.066, 0.066]:
		var face := sign_at * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0, 0))
		k.box(face, 0, -0.1, 0, 0.34, 0.06, 0.02, red)
		k.box(face, 0, -0.17, 0, 0.22, 0.07, 0.02, red)
		for i in 3:
			k.box(face, -0.09 + i * 0.09, 0.0, 0, 0.025, 0.13 + 0.04 * (i % 2), 0.02, INK)
	_b.awning(k, t.translated_local(Vector3(0, 3.55, -0.05)), w - 0.3, 1.3, red, CREAM)
	_board(k, t.translated_local(Vector3(0, 0, -0.35)), 3.6, w - 0.8, 1.15, CREAM, red, WOOD, "RAMEN HAMADA", 0.76)
	for i in 5:
		var row := t * Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 4.75 + i * 0.27, 0.2 + i * 1.45))
		k.beam(row, Vector3(w + 1.2, 0.16, 1.6), CityMesh.shade(Color("4d4151"), 0.08 if i % 2 else -0.05))
	var bowl := t.translated_local(Vector3(0, 5.3, 2.6))
	k.cylinder(bowl, 0.9, 0.9, 0.35, 16, CREAM)
	k.cylinder(bowl.translated_local(Vector3(0, 0.35, 0)), 1.0, 2.5, 1.5, 16, Color("e2543b"), false, Color("f58f6c"))
	k.under(bowl.translated_local(Vector3(0, 0.35, 0)), 1.0, Color("e2543b"), 16)
	k.cylinder(bowl.translated_local(Vector3(0, 1.85, 0)), 2.6, 2.6, 0.22, 16, CREAM)
	k.under(bowl.translated_local(Vector3(0, 1.85, 0)), 2.6, CREAM, 16)
	k.cylinder(bowl.translated_local(Vector3(0, 2.0, 0)), 2.3, 2.3, 0.12, 16, Color("e8a24a"))
	for i in 9:
		var a := i * 0.7
		k.ball(bowl.translated_local(Vector3(cos(a) * 1.0, 2.1, sin(a) * 1.0)), Vector3(0.75, 0.22, 0.3), 14, 9, Color("ffe29a"))
	for s: float in [-1.0, 1.0]:
		k.ball(bowl.translated_local(Vector3(s * 1.0, 2.2, -1.1)), Vector3(0.5, 0.26, 0.4), 14, 9, Color.WHITE)
		k.ball(bowl.translated_local(Vector3(s * 1.0, 2.36, -1.16)), Vector3(0.26, 0.18, 0.22), 14, 9, Color("ffb02e"))
	k.box(bowl, 0.1, 2.0, 1.0, 1.3, 1.1, 0.1, Color("2f5a4a"))
	k.strut(bowl * Vector3(-0.4, 2.0, 0), bowl * Vector3(2.9, 4.3, 0.6), 0.16, 0.16, WOOD)
	k.strut(bowl * Vector3(-0.2, 2.0, 0.5), bowl * Vector3(3.2, 4.0, 1.0), 0.16, 0.16, WOOD)
	for i in 5:
		k.ball(bowl.translated_local(Vector3(-0.9 + sin(i * 1.7) * 0.5, 2.9 + i * 0.75, 0.3)), Vector3.ONE * (0.32 + i * 0.13), 14, 9, Color("f0ece7"), Color.WHITE)


## Behind the counter: the cook at the pass with two pots on, and the kitchen as far as its back wall: the menu on
## slats, a shelf of bowls, the range under its hood and the cold store.
func _kitchen(k: CityMesh, t: Transform3D, w: float, red: Color) -> void:
	var deep := 2.9
	var x := w / 2 - 0.01
	var low := Color("8a5a2e")
	var high := Color("e0a050")
	k.kind = CityMesh.NEON
	_face(k, t, -x, x, 0.25, 3.45, deep, low, high)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * x, 0.25, deep if s < 0 else 1.2)
		var b := Vector3(s * x, 0.25, 1.2 if s < 0 else deep)
		k.quad2(t * a, t * b, t * (b + Vector3(0, 3.2, 0)), t * (a + Vector3(0, 3.2, 0)), CityMesh.shade(low, -0.22), CityMesh.shade(high, -0.16))
	k.quad(t * Vector3(-x, 3.45, deep), t * Vector3(-x, 3.45, 1.1), t * Vector3(x, 3.45, 1.1), t * Vector3(x, 3.45, deep), CityMesh.shade(low, -0.1))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 3.4, 0.5, w - 0.6, 0.06, 1.2, WOOD)
	# The cook's deck, a step over the kitchen floor.
	k.box(t, 0, 0.25, 0.85, w - 0.9, 0.77, 0.7, Color("6a4531"))
	k.box(t, 0, 1.55, deep - 0.16, w - 1.0, 0.05, 0.3, OAK)
	for i in 14:
		var bx := -4.0 + i * 0.62
		if i in [3, 4, 11, 12]:
			continue
		if i % 3 == 2:
			k.cylinder(t.translated_local(Vector3(bx, 1.6, deep - 0.19)), 0.07, 0.05, 0.3, 8, [Color("2f5a4a"), Color("8a2f28"), Color("34508c")][i % 3])
		else:
			for n in 3:
				k.cylinder(t.translated_local(Vector3(bx, 1.6 + n * 0.065, deep - 0.19)), 0.07, 0.15, 0.08, 10, CREAM if (i + n) % 2 else Color("34508c"), n == 2)
	# Dishes of the day on slats.
	for i in 9:
		var sx := -1.5 + i * 0.66
		k.trim_box(t, sx, 2.02, deep - 0.02, 0.3, 0.7, 0.03, [CREAM, Color("f0cf78"), CREAM][i % 3])
		k.trim_box(t, sx, 2.6, deep - 0.04, 0.3, 0.06, 0.02, red)
		for n in 3:
			k.trim_box(t, sx + (n % 2) * 0.03 - 0.015, 2.14 + n * 0.14, deep - 0.04, 0.13 - 0.03 * (n % 2), 0.07, 0.015, INK)
	# Range under its hood at one end of the back wall, the cold store at the other.
	k.kind = CityMesh.METAL
	k.box(t, -3.4, 0.25, deep - 0.4, 2.2, 1.05, 0.7, Color("8f98a2"))
	k.box(t, -3.4, 2.25, deep - 0.45, 2.3, 0.4, 0.8, Color("aab3bb"))
	k.box(t, -3.4, 2.65, deep - 0.3, 0.6, 0.8, 0.5, Color("8f98a2"))
	k.box(t, 3.7, 0.25, deep - 0.42, 1.5, 2.15, 0.76, Color("c5ccd0"))
	k.kind = CityMesh.PAINT
	k.trim_box(t, 3.7, 1.42, deep - 0.81, 1.4, 0.03, 0.02, INK)
	for s: float in [-1.0, 1.0]:
		k.trim_box(t, 3.7 + s * 0.08, 1.05, deep - 0.82, 0.04, 0.9, 0.04, STEEL)
	k.box(t, -3.4, 2.2, deep - 0.84, 2.3, 0.07, 0.03, red)
	for i in 5:
		k.box(t, -4.3 + i * 0.45, 1.78, deep - 0.82, 0.02, 0.44, 0.02, STEEL)
		k.cylinder(t.translated_local(Vector3(-4.3 + i * 0.45, 1.7, deep - 0.82)), 0.03, 0.08, 0.08, 8, STEEL if i % 2 else BRASS)
	for i in 2:
		var wok := t.translated_local(Vector3(-3.95 + i * 1.1, 1.3, deep - 0.42))
		k.cylinder(wok, 0.2, 0.36, 0.16, 12, INK, false, Color("4a4450"))
		k.cylinder(wok.translated_local(Vector3(0, 0.13, 0)), 0.33, 0.33, 0.02, 12, [Color("e8a24a"), Color("6fae58")][i])
		for n in 3:
			k.bead(wok * Vector3(sin(n * 2.1 + i) * 0.1, 0.38 + n * 0.19, 0), 0.09 + n * 0.03, Color("f6ead8"))
	# Stove with pots.
	k.kind = CityMesh.METAL
	k.box(t, -1.6, 0.6, 0.86, 2.4, 0.72, 0.44, Color("8f98a2"))
	k.kind = CityMesh.PAINT
	for i in 2:
		var pot := t.translated_local(Vector3(-2.2 + i * 1.1, 1.32, 0.84))
		k.cylinder(pot, 0.27, 0.27, 0.36, 14, STEEL, false, CityMesh.shade(STEEL, 0.2))
		k.cylinder(pot.translated_local(Vector3(0, 0.36, 0)), 0.29, 0.29, 0.04, 14, INK)
		k.cylinder(pot.translated_local(Vector3(0, 0.38, 0)), 0.23, 0.23, 0.03, 14, Color("e8a24a"))
		for n in 3:
			k.bead(pot * Vector3(sin(n * 2.1 + i) * 0.1, 0.55 + n * 0.2, 0), 0.1 + n * 0.035, Color("f6ead8"))
	_show.robot(t * Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.45, 1.02, 0.75)), 1.2, {"head": "kamado", "torso": "kamado", "arm_r": "namazu", "arm_l": "kamado", "legs": "kamado"}, Color("ffb347"))
	for lx: float in [-2.6, 2.2]:
		_lamp(k, t, Vector3(lx, 3.45, 1.9), 0.45, red, 0.3)


## Downpipe on a wall from the roof edge at `top` to the pavement: a hopper at its head, a clip at every storey
## and a shoe at its foot. Under the hopper it stands a hand proud of the wall.
func _downpipe(k: CityMesh, wall: Transform3D, x: float, top: float, col: Color) -> void:
	var dark := CityMesh.shade(col, -0.25)
	k.box(wall, x, 0.12, -0.055, 0.09, top - 0.34, 0.09, col)
	k.box(wall, x, top - 0.24, -0.12, 0.24, 0.2, 0.22, col)
	k.box(wall, x, top - 0.04, -0.12, 0.28, 0.05, 0.24, dark)
	k.box(wall, x, 0.05, -0.055, 0.11, 0.09, 0.11, dark)
	var f := k.fine()
	var y := 1.7
	while y < top - 0.5:
		f.box(wall, x, y, -0.055, 0.17, 0.05, 0.11, dark)
		y += CityBuildings.FLOOR_H


## Service door painted flat on a wall, with a kick plate, a grille, the meter beside it and a lamp over it.
func _back_door(k: CityMesh, wall: Transform3D, x: float, leaf: Color, frame: Color) -> void:
	k.trim_box(wall, x, 0, -0.035, 1.16, 2.2, 0.07, frame)
	k.trim_box(wall, x, 0.06, -0.045, 0.96, 2.06, 0.09, leaf)
	k.trim_box(wall, x - 0.34, 0.98, -0.055, 0.06, 0.18, 0.11, BRASS)
	_print(k, wall, x - 0.44, x + 0.44, 0.1, 0.4, STEEL, -0.093)
	for i in 4:
		_print(k, wall, x - 0.26, x + 0.26, 1.56 + i * 0.09, 1.61 + i * 0.09, CityMesh.shade(leaf, -0.3), -0.093)
	k.trim_box(wall, x + 0.95, 1.0, -0.05, 0.4, 0.56, 0.1, Color("c9ccce"))
	_print(k, wall, x + 0.82, x + 1.08, 1.3, 1.46, Color("5c6b80"), -0.103)
	_print(k, wall, x + 0.84, x + 1.0, 1.1, 1.14, INK, -0.103)
	_b._shed_lamp(k, wall.translated_local(Vector3(x, 2.72, 0)))


## Frame of one wall of a shell `w` wide and `d` deep, looking out of it: 1 and -1 the flanks on +X and -X, 2 the rear.
func _side(t: Transform3D, w: float, d: float, face: int) -> Transform3D:
	if face == 2:
		return t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, d))
	return t * Transform3D(Basis(Vector3.UP, -face * PI / 2), Vector3(face * w / 2, 0, 0))


## Dark timbers on a wall from `x0` to `x1`: posts, a rail over head height and a pale frieze with studs above it.
func _timbers(k: CityMesh, wall: Transform3D, x0: float, x1: float, h: float, bays: int) -> void:
	var rail := 3.2
	var mid := (x0 + x1) / 2
	_print(k, wall, x0, x1, rail, h, Color("ecdcbc"), -0.012)
	k.kind = CityMesh.WOOD
	k.trim_box(wall, mid, rail, -0.03, x1 - x0, 0.14, 0.06, WOOD)
	k.trim_box(wall, mid, h - 0.12, -0.03, x1 - x0, 0.12, 0.06, WOOD)
	for i in bays + 1:
		k.trim_box(wall, lerpf(x0, x1, float(i) / bays), 0.25, -0.035, 0.16, h - 0.25, 0.07, WOOD)
	var studs := int((x1 - x0) / 0.7)
	for i in range(1, studs):
		k.trim_box(wall, lerpf(x0, x1, float(i) / studs), rail + 0.14, -0.022, 0.06, h - rail - 0.26, 0.045, WOOD)
	k.kind = CityMesh.PAINT


## The house mark painted on a wall: a bowl under three curls of steam and a pair of chopsticks, on a round field.
func _bowl_mark(k: CityMesh, wall: Transform3D, x: float, y: float, r: float, red: Color) -> void:
	var dark := CityMesh.shade(red, -0.3)
	for i in 2:
		k.cylinder(wall * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x, y, -0.012)), r * (1.08 - i * 0.08), r * (1.08 - i * 0.08), 0.006 + i * 0.008, 20, [dark, CREAM][i])
	var z := -0.03
	var was := k.kind
	k.kind = CityMesh.PLAIN
	k.quad(wall * Vector3(x + r * 0.26, y - r * 0.56, z), wall * Vector3(x - r * 0.26, y - r * 0.56, z), wall * Vector3(x - r * 0.6, y - r * 0.1, z), wall * Vector3(x + r * 0.6, y - r * 0.1, z), red)
	k.kind = was
	_print(k, wall, x - r * 0.66, x + r * 0.66, y - r * 0.1, y - r * 0.02, dark, z - 0.003)
	_print(k, wall, x - r * 0.2, x + r * 0.2, y - r * 0.64, y - r * 0.56, dark, z)
	_print(k, wall, x - r * 0.4, x + r * 0.4, y - r * 0.36, y - r * 0.3, CREAM, z - 0.003)
	for i in 3:
		for n in 3:
			var lean := 0.5 if (i + n) % 2 else -0.5
			k.beam(wall * Transform3D(Basis(Vector3.BACK, lean), Vector3(x + (i - 1) * r * 0.3, y + r * (0.14 + n * 0.19), z)), Vector3(r * 0.07, r * 0.25, 0.008), red)
	for i in 2:
		k.beam(wall * Transform3D(Basis(Vector3.BACK, 1.05), Vector3(x - r * 0.3, y + r * (0.05 + i * 0.09), z - 0.008)), Vector3(r * 0.035, r * 0.9, 0.008), WOOD)


## Gas bottles behind a mesh door, drawn on a wall: nothing of it stands far enough out to stop anyone.
func _gas_cage(k: CityMesh, wall: Transform3D, x: float) -> void:
	var y := 0.27
	_print(k, wall, x - 0.55, x + 0.55, y, y + 1.45, Color("2f333b"), -0.062)
	for s: float in [-1.0, 1.0]:
		var col := Color("d8452f") if s < 0 else Color("6fae58")
		_print(k, wall, x + s * 0.26 - 0.17, x + s * 0.26 + 0.17, y + 0.04, y + 0.98, col, -0.066)
		_print(k, wall, x + s * 0.26 - 0.11, x + s * 0.26 + 0.11, y + 0.98, y + 1.06, CityMesh.shade(col, -0.2), -0.066)
		_print(k, wall, x + s * 0.26 - 0.045, x + s * 0.26 + 0.045, y + 1.06, y + 1.2, BRASS, -0.066)
		_print(k, wall, x + s * 0.26 - 0.17, x + s * 0.26 + 0.17, y + 0.56, y + 0.62, CREAM, -0.068)
		k.trim_box(wall, x + s * 0.55, y, -0.045, 0.06, 1.5, 0.09, STEEL)
	k.trim_box(wall, x, y + 1.45, -0.045, 1.16, 0.06, 0.09, STEEL)
	for i in 6:
		_print(k, wall, x - 0.39 + i * 0.156 - 0.008, x - 0.39 + i * 0.156 + 0.008, y, y + 1.45, STEEL, -0.07)
	for i in 5:
		_print(k, wall, x - 0.52, x + 0.52, y + 0.24 + i * 0.26, y + 0.256 + i * 0.26, STEEL, -0.07)
	_print(k, wall, x - 0.52, x + 0.52, y, y + 0.05, STEEL, -0.07)
	_print(k, wall, x - 0.1, x + 0.1, y + 0.8, y + 1.0, Color("f2b33d"), -0.072)
	_print(k, wall, x - 0.06, x + 0.06, y + 0.84, y + 0.96, Color("d8452f"), -0.074)


## Bottle crates stacked `n` high against a wall, a hand deep.
func _crate_stack(k: CityMesh, wall: Transform3D, x: float, n: int, col: Color) -> void:
	for i in n:
		var y := 0.27 + i * 0.3
		k.trim_box(wall, x, y, -0.05, 0.48, 0.28, 0.1, col)
		_print(k, wall, x - 0.12, x + 0.12, y + 0.15, y + 0.21, CityMesh.shade(col, -0.4), -0.102)
		_print(k, wall, x - 0.21, x + 0.21, y + 0.04, y + 0.07, CityMesh.shade(col, -0.25), -0.102)
	for i in 4:
		_print(k, wall, x - 0.2 + i * 0.118, x - 0.154 + i * 0.118, 0.27 + n * 0.3 - 0.02, 0.27 + n * 0.3 + 0.07, Color("3d6b4f") if i % 2 else Color("8a5a2e"), -0.06)


## Vent with fixed slats in a timber frame, high on a wall, and the streak the rain has left under it.
func _louvre(k: CityMesh, wall: Transform3D, x: float, y: float, w: float, h: float, col: Color) -> void:
	k.trim_box(wall, x, y - 0.07, -0.035, w + 0.14, h + 0.14, 0.07, WOOD)
	_print(k, wall, x - w / 2, x + w / 2, y, y + h, Color("2b2630"), -0.072)
	var n := int(h / 0.12)
	for i in n:
		k.beam(wall * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(x, y + (i + 0.5) * h / n, -0.075)), Vector3(w, 0.1, 0.015), col)
	k.trim_box(wall, x, y - 0.12, -0.06, w + 0.24, 0.05, 0.12, WOOD)
	k.drip(wall * Vector3(x + w * 0.4, y - 1.3, -0.014), wall * Vector3(x - w * 0.4, y - 1.3, -0.014), wall * Vector3(x - w * 0.4, y - 0.12, -0.014), wall * Vector3(x + w * 0.4, y - 0.12, -0.014), 0.7)


## Kitchen flue on a wall: out through it at `y`, up in a square duct strapped back every little way, to a cowl at `top`.
func _flue(k: CityMesh, wall: Transform3D, x: float, y: float, top: float, col: Color) -> void:
	var dark := CityMesh.shade(col, -0.3)
	k.kind = CityMesh.METAL
	k.trim_box(wall, x, y, -0.21, 0.46, 0.42, 0.42, col)
	k.box(wall, x, y + 0.42, -0.25, 0.34, top - y - 0.42, 0.3, col)
	k.kind = CityMesh.PAINT
	var at := y + 0.95
	while at < top - 0.2:
		k.trim_box(wall, x, at, -0.2, 0.42, 0.06, 0.4, dark)
		at += 0.75
	k.box(wall, x, top, -0.28, 0.5, 0.24, 0.5, dark)
	for i in 3:
		k.trim_box(wall, x, top + 0.03 + i * 0.07, -0.535, 0.4, 0.035, 0.01, INK)
	k.drip(wall * Vector3(x + 0.2, y - 1.5, -0.014), wall * Vector3(x - 0.2, y - 1.5, -0.014), wall * Vector3(x - 0.2, y, -0.014), wall * Vector3(x + 0.2, y, -0.014), 0.8)


## The outside of the kitchen: timbers and a frieze round the three blind walls, the door the deliveries use, the
## flue of the range, gas and crates, a rack of pots and the house mark painted large.
func _ramen_walls(k: CityMesh, t: Transform3D, w: float, d: float, h: float, red: Color) -> void:
	var zinc := Color("aab3bb")
	var yellow := Color("e8b23a")
	var blue := Color("3d6fa8")
	var rear := _side(t, w, d, 2)
	var south := _side(t, w, d, -1)
	var north := _side(t, w, d, 1)
	var bay := (d - 1.2) / 3
	_timbers(k, rear, -w / 2, w / 2, h, 4)
	_timbers(k, south, -d, -1.2, h, 3)
	_timbers(k, north, 1.2, d, h, 3)
	# The street behind: the mark, crates and gas in the middle, the door at one end, the vent of the cold store at the other.
	_bowl_mark(k, rear, -w * 0.125, 2.0, 0.92, red)
	_back_door(k, rear, w * 0.33, Color("2f4a78"), CREAM)
	_gas_cage(k, rear, w * 0.18)
	_crate_stack(k, rear, w * 0.04, 3, yellow)
	_crate_stack(k, rear, w * 0.092, 2, blue)
	_louvre(k, rear, -w * 0.375, 2.15, 1.0, 0.6, zinc)
	_downpipe(k, rear, -w / 2 + 0.24, h, zinc)
	# The side on the plaza: the flue of the range over its switch box, the mark again, pots on a rack over more crates.
	var a := -(1.2 + bay * 0.5)
	_flue(k, south, a, 2.3, 4.5, zinc)
	k.trim_box(south, a, 0.95, -0.045, 0.42, 0.56, 0.09, Color("c9ccce"))
	_print(k, south, a - 0.14, a + 0.14, 1.24, 1.42, Color("5c6b80"), -0.092)
	_print(k, south, a - 0.03, a + 0.03, 1.02, 1.16, red, -0.092)
	_b._shed_lamp(k, south.translated_local(Vector3(a + 0.62, 2.85, 0)))
	_bowl_mark(k, south, -(1.2 + bay * 1.5), 2.0, 0.8, red)
	var c := -(1.2 + bay * 2.5)
	for y: float in [1.76, 2.42]:
		k.trim_box(south, c, y, -0.17, 1.5, 0.04, 0.34, WOOD)
		for s: float in [-1.0, 1.0]:
			k.strut(south * Vector3(c + s * 0.62, y - 0.2, -0.03), south * Vector3(c + s * 0.62, y, -0.3), 0.04, 0.04, INK)
	for i in 3:
		var pot := south.translated_local(Vector3(c - 0.45 + i * 0.45, 1.8, -0.18))
		k.cylinder(pot, 0.16 - i * 0.02, 0.17 - i * 0.02, 0.26 - i * 0.04, 10, STEEL, true, CityMesh.shade(STEEL, 0.2))
		k.box(pot, 0, 0.16 - i * 0.03, 0, 0.42 - i * 0.05, 0.03, 0.04, INK)
	k.box(south, c - 0.36, 2.46, -0.17, 0.56, 0.3, 0.3, yellow)
	k.box(south, c + 0.34, 2.46, -0.17, 0.44, 0.22, 0.28, Color("c59a68"))
	_crate_stack(k, south, c - 0.52, 3, yellow)
	_crate_stack(k, south, c, 2, blue)
	_crate_stack(k, south, c + 0.52, 1, red)
	k.drip(south * Vector3(c + 0.7, 0.3, -0.014), south * Vector3(c - 0.7, 0.3, -0.014), south * Vector3(c - 0.7, 1.74, -0.014), south * Vector3(c + 0.7, 1.74, -0.014), 0.5)
	# The alley by the clinic: a vent, the cooler and crates by the corner.
	_louvre(k, north, 1.2 + bay * 1.5, 2.15, 1.0, 0.6, zinc)
	_b._ac_unit(k, north.translated_local(Vector3(1.2 + bay * 2.5, 2.2, 0)))
	_crate_stack(k, north, 1.2 + bay * 0.38, 2, blue)
	_crate_stack(k, north, 1.2 + bay * 0.62, 3, yellow)
	_b._shed_lamp(k, north.translated_local(Vector3(1.2 + bay * 0.5, 2.85, 0)))


func _ramen_bowl(k: CityMesh, t: Transform3D, china: Color) -> void:
	k.cylinder(t, 0.09, 0.09, 0.03, 10, china, false)
	k.cylinder(t.translated_local(Vector3(0, 0.03, 0)), 0.1, 0.2, 0.11, 14, china, false, CityMesh.shade(china, 0.25))
	k.cylinder(t.translated_local(Vector3(0, 0.125, 0)), 0.185, 0.185, 0.005, 14, Color("d98a3a"))
	for i in 4:
		k.strut(t * Vector3(-0.1 + i * 0.03, 0.135, -0.1), t * Vector3(-0.04 + i * 0.045, 0.14, 0.09), 0.018, 0.012, Color("ffe29a"))
	k.cylinder(t.translated_local(Vector3(0.09, 0.128, -0.07)), 0.055, 0.045, 0.02, 9, Color("fffaf0"))
	k.cylinder(t.translated_local(Vector3(0.09, 0.148, -0.07)), 0.028, 0.022, 0.006, 8, Color("ffb02e"))
	k.box(t, 0.02, 0.12, 0.13, 0.12, 0.13, 0.012, Color("2f5a4a"))
	k.strut(t * Vector3(-0.22, 0.155, 0.06), t * Vector3(0.2, 0.155, -0.02), 0.012, 0.012, WOOD)
	k.strut(t * Vector3(-0.22, 0.155, 0.1), t * Vector3(0.2, 0.155, 0.0), 0.012, 0.012, WOOD)


## Paper lantern in ribs, lit from inside.
func _lantern(k: CityMesh, t: Transform3D, red: Color) -> void:
	k.box(t, 0, 0.62, 0, 0.02, 0.5, 0.02, INK)
	k.cylinder(t.translated_local(Vector3(0, -0.04, 0)), 0.12, 0.12, 0.06, 12, INK)
	k.under(t.translated_local(Vector3(0, -0.04, 0)), 0.12, INK, 12)
	k.kind = CityMesh.NEON
	var warm := Color("e8553a")
	for i in 6:
		var a := (i / 6.0 - 0.5) * 2.3
		var b := ((i + 1) / 6.0 - 0.5) * 2.3
		k.cylinder(t.translated_local(Vector3(0, i * 0.1, 0)), 0.27 * cos(a), 0.27 * cos(b), 0.1, 12, CityMesh.shade(warm, -0.35 + 0.1 * (i % 2)), false, warm if i in [2, 3] else CityMesh.shade(warm, -0.2))
	k.kind = CityMesh.PAINT
	k.cylinder(t.translated_local(Vector3(0, 0.59, 0)), 0.12, 0.12, 0.06, 12, INK)
	k.cylinder(t.translated_local(Vector3(0, -0.2, 0)), 0.015, 0.04, 0.17, 6, red)
