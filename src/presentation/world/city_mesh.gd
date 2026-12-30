class_name CityMesh
extends RefCounted
## Quad buffer. Everything is stored as quads so one shared index pattern serves
## every mesh, and whole stamps are appended with native array transforms.
## Quads are given counter-clockwise as seen from outside.

## Surface ids understood by city.gdshader, stored in the colour alpha.
enum { PAINT, PLASTER, BRICK, WOOD, ASPHALT, PAVE, STONE, GLASS, PLAIN, GRASS, PANEL, NEON, TOWER, SLAB, METAL, CLAD, BARK }

const FACE: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
const NO_EDGE: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]

static var _balls := {}
static var _indices := PackedInt32Array()
static var _box: CityMesh
static var _open_box: CityMesh

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
## Place on the face (0-1) and face size in metres; a zero axis draws no ink.
var uvs := PackedVector2Array()
var sizes := PackedVector2Array()
## Four numbers for each corner, only filled by CityFlora: the way to the middle of a leaf card or clump.
var tangents := PackedFloat32Array()
## Surface id given to whatever is added next.
var kind := PAINT
## Companion buffer of multiplied occlusion, created on first use.
var shadow: CityMesh
var cast_only := PackedVector3Array()
## Only for tools/audit_open.gd, and empty in the game: with `probe` on, each end a cylinder leaves open is noted
## as three points (its middle, a point of its rim, its middle moved a metre outwards) and the line that drew it.
static var probe := false
static var probe_sites: Array[String] = []
static var probe_meshes := {}
var ends := PackedVector3Array()
var end_sites := PackedInt32Array()
## Small trim that casts no shadow and is hidden far away.
var fine_mesh: CityMesh


static func shade(c: Color, amount: float) -> Color:
	return c.lightened(amount) if amount > 0.0 else c.lerp(Color("403542"), -amount)


## Untagged brown paint becomes timber, so every plank gets grain.
func _ink(c: Color) -> Color:
	var l := c.srgb_to_linear()
	var id := kind
	if id == PAINT and c.h > 0.05 and c.h < 0.095 and c.s > 0.34 and c.s < 0.66 and c.v < 0.86:
		id = WOOD
	l.a = id / 255.0
	return l


func fine() -> CityMesh:
	if fine_mesh == null:
		fine_mesh = CityMesh.new()
	return fine_mesh


## Sides and top of a box for the shadow map alone: for what is too slim to pass `caster` and yet carries
## something that does, whose shadow would lie on the ground by itself. Each face goes in both ways round.
func cast_box(t: Transform3D, w: float, h: float, d: float) -> void:
	var c: Array[Vector3] = [Vector3(-w, 0, -d) / 2, Vector3(w, 0, -d) / 2, Vector3(w, 0, d) / 2, Vector3(-w, 0, d) / 2]
	for i in 4:
		var a := t * c[i]
		var b := t * c[(i + 1) % 4]
		var up := t.basis.y * h
		cast_only.append_array([a, b, b + up, a + up, b, a, a + up, b + up])
	var lid := t.basis.y * h
	cast_only.append_array([t * c[0] + lid, t * c[1] + lid, t * c[2] + lid, t * c[3] + lid, t * c[3] + lid, t * c[2] + lid, t * c[1] + lid, t * c[0] + lid])


## Upright sheet between two points, `h` tall, for the shadow map alone: a rail too slim to pass `caster`.
func cast_sheet(a: Vector3, b: Vector3, h: float) -> void:
	var up := Vector3(0, h, 0)
	cast_only.append_array([a, b, b + up, a + up, b, a, a + up, b + up])


## Positions-only copy without trim thinner than a hand: all a shadow map can show.
func caster() -> ArrayMesh:
	var keep := PackedVector3Array()
	for i in range(0, verts.size(), 4):
		var s := sizes[i]
		if s == Vector2.ZERO or (minf(s.x, s.y) > 0.22 and s.x * s.y > 0.7) or (s.x == 0.0 and s.y > 0.7) or (s.y == 0.0 and s.x > 0.7):
			keep.append_array(verts.slice(i, i + 4))
	keep.append_array(cast_only)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = keep
	data[Mesh.ARRAY_INDEX] = _pattern(keep.size() / 4)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh


## Triangles of every face near a point, for collision that matches what is drawn.
## Faces already in `taken` are skipped, as are strips too thin to stop a camera.
func faces_near(center: Vector3, radius: float, low: float, high: float, taken: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0, verts.size(), 4):
		if colors[i].a8 == PLAIN or (sizes[i] != Vector2.ZERO and (maxf(sizes[i].x, sizes[i].y) < 0.3 or minf(sizes[i].x, sizes[i].y) < 0.09) and sizes[i].x > 0.0):
			continue
		var a := verts[i]
		var c := verts[i + 2]
		var mid := (a + c) * 0.5
		if absf(mid.x - center.x) > radius + 6.0 or absf(mid.z - center.z) > radius + 6.0:
			continue
		var b := verts[i + 1]
		var d := verts[i + 3]
		var top := maxf(maxf(a.y, b.y), maxf(c.y, d.y))
		var bottom := minf(minf(a.y, b.y), minf(c.y, d.y))
		if top < low or bottom > high:
			continue
		var near := Geometry3D.get_closest_point_to_segment(center, a, c)
		var other := Geometry3D.get_closest_point_to_segment(center, b, d)
		if Vector2(near.x - center.x, near.z - center.z).length() < radius or Vector2(other.x - center.x, other.z - center.z).length() < radius:
			if not taken.has(i):
				taken[i] = true
				out.append_array([a, b, c, a, c, d])
	return out


## Folded leaf: two halves share a midrib that arches, and the tip bends down a little. The rib is drawn by the paint
## of the halves, pale on one side of it and dark on the other.
func leaf(at: Vector3, dir: Vector3, length: float, width: float, low: Color, high: Color) -> void:
	var side := dir.cross(Vector3.UP).normalized() * width * 0.5
	var mid := at + dir * length * 0.52 + Vector3(0, length * 0.05, 0)
	var rib := mid - Vector3(0, length * 0.02, 0)
	var tip := at + dir * length - Vector3(0, length * 0.1, 0)
	var was := kind
	kind = PLAIN
	var n: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
	var pale := high.lerp(Color("eef6b4"), 0.45)
	quad_n([at, mid + side, tip, rib], n, [low, high, high, pale])
	quad_n([at, rib, tip, mid - side], n, [low, low, low.lerp(high, 0.7), low.lerp(high, 0.45)])
	quad_n([mid - side, tip, mid + side, at], n, [low, low, low, low])
	kind = was


## Cupped flower on a stem that reaches down among the leaves, or to `from` when the plant it grows on is given.
## Its petals are notched, darker at the throat and split by a pale vein; the eye is a ring round a bright button.
func flower(at: Vector3, r: float, col: Color, from := Vector3.INF, turn := at.x * 9.0) -> void:
	var was := kind
	kind = PLAIN
	var n: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
	var throat := shade(col, -0.34)
	var dark := shade(col, -0.16)
	var vein := col.lerp(Color.WHITE, 0.5)
	var green := Color("3f8a4c")
	var foot := at - Vector3(cos(turn) * r * 0.5, r * 2.6, sin(turn) * r * 0.5) if from == Vector3.INF else from
	for i in 2:
		var w := Vector3(cos(turn + i * PI), 0, sin(turn + i * PI)).cross(Vector3.UP) * r * 0.09
		quad_n([foot - w, foot + w, at + w, at - w], n, [green, green, green, green])
	for i in 5:
		var a := TAU * i / 5 + turn
		var d := Vector3(cos(a), 0.55, sin(a)) * r
		var e := Vector3(-sin(a), 0, cos(a)) * r
		var notch := at + d * 0.84
		quad_n([at, at + d * 0.62 - e * 0.36, at + d * 1.02 - e * 0.17, notch], n, [throat, col, col, vein])
		quad_n([at, notch, at + d * 1.02 + e * 0.17, at + d * 0.62 + e * 0.36], n, [throat, dark, dark, dark])
		quad_n([at + d * 0.62 + e * 0.36, notch, at + d * 0.62 - e * 0.36, at], n, [dark, col, dark, throat])
	for eye: Array in [[0.27, 0.2, Color("a8552f")], [0.18, 0.24, Color("ffd45c")]]:
		var top := at + Vector3(0, r * eye[1], 0)
		var x := Vector3(r * eye[0], 0, 0)
		var z := Vector3(0, 0, r * eye[0])
		for half: float in [-1.0, 1.0]:
			quad_n([top - x * half, top - x * half * 0.5 + z * half, top + x * half * 0.5 + z * half, top + x * half], n, [eye[2], eye[2], eye[2], eye[2]])
	kind = was


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var n := (c - a).cross(d - b).normalized()
	verts.append_array([a, b, c, d])
	normals.append_array([n, n, n, n])
	var l := _ink(col)
	colors.append_array([l, l, l, l])
	uvs.append_array(FACE)
	var size := Vector2(a.distance_to(b), a.distance_to(d))
	sizes.append_array([size, size, size, size])


## First two corners use `low`, last two use `high`.
func quad2(a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color) -> void:
	quad(a, b, c, d, low)
	var l := _ink(high)
	var n := colors.size()
	colors[n - 1] = l
	colors[n - 2] = l


func glass(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var was := kind
	kind = GLASS
	quad(a, b, c, d, Color.WHITE)
	kind = was


func quad_n(p: Array[Vector3], n: Array[Vector3], c: Array[Color], size := Vector2.ZERO) -> void:
	verts.append_array(p)
	normals.append_array(n)
	for k in 4:
		colors.append(_ink(c[k]))
	uvs.append_array(NO_EDGE if size == Vector2.ZERO else FACE)
	sizes.append_array([size, size, size, size])


func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	verts.append_array([a, b, c, c])
	normals.append_array([n, n, n, n])
	var l := _ink(col)
	colors.append_array([l, l, l, l])
	uvs.append_array(NO_EDGE)
	sizes.append_array(NO_EDGE)


## Painted shade: 0 leaves the surface alone, 1 is the deepest corner.
func dim(a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: float, high: float) -> void:
	if shadow == null:
		shadow = CityMesh.new()
	shadow.quad2(a, b, c, d, tone(low), tone(high))


## Rain marks below a sill, pipe or sign: `c` and `d` are the upper corners they hang from.
func drip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, amount := 0.6) -> void:
	if shadow == null:
		shadow = CityMesh.new()
	shadow.quad(a, b, c, d, Color(amount, 1.0, 0.0))


static func tone(amount: float) -> Color:
	return Color(amount, amount, amount)


## Soft round contact shade on the ground.
func contact(at: Vector3, r: float, amount := 0.55) -> void:
	if shadow == null:
		shadow = CityMesh.new()
	for i in 8:
		var a := TAU * i / 8
		var b := TAU * (i + 1) / 8
		var pa := at + Vector3(cos(a), 0, sin(a)) * r
		var pb := at + Vector3(cos(b), 0, sin(b)) * r
		shadow.quad2(pb, pa, at, at, tone(0.0), tone(amount))


func add(stamp: CityMesh, t: Transform3D) -> void:
	_carry_ends(stamp, t)
	verts.append_array(t * stamp.verts)
	normals.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * stamp.normals)
	colors.append_array(stamp.colors)
	uvs.append_array(stamp.uvs)
	sizes.append_array(stamp.sizes)
	if stamp.shadow:
		if shadow == null:
			shadow = CityMesh.new()
		shadow.add(stamp.shadow, t)
	if stamp.fine_mesh:
		fine().add(stamp.fine_mesh, t)


func add_tinted(stamp: CityMesh, t: Transform3D, col: Color, own_sizes := PackedVector2Array()) -> void:
	_carry_ends(stamp, t)
	verts.append_array(t * stamp.verts)
	normals.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * stamp.normals)
	var fill := PackedColorArray()
	fill.resize(stamp.verts.size())
	fill.fill(_ink(col))
	colors.append_array(fill)
	uvs.append_array(stamp.uvs)
	sizes.append_array(stamp.sizes if own_sizes.is_empty() else own_sizes)


static func _box_sizes(s: Vector3) -> PackedVector2Array:
	var a := Vector2(s.x, s.y)
	var b := Vector2(s.z, s.y)
	var c := Vector2(s.x, s.z)
	return PackedVector2Array([a, a, a, a, b, b, b, b, a, a, a, a, b, b, b, b, c, c, c, c, c, c, c, c])


## Box resting on y: x and z are its centre in the frame of `t`.
func box(t: Transform3D, x: float, y: float, z: float, w: float, h: float, d: float, col: Color) -> void:
	add_tinted(_unit_box(), t * Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(x, y + h * 0.5, z)), col, _box_sizes(Vector3(w, h, d)))


## Box without its rear face, for trims mounted on a wall behind them (+Z).
func trim_box(t: Transform3D, x: float, y: float, z: float, w: float, h: float, d: float, col: Color) -> void:
	if _open_box == null:
		_open_box = CityMesh.new()
		_open_box.verts = _unit_box().verts.slice(4)
		_open_box.normals = _unit_box().normals.slice(4)
		_open_box.colors = _unit_box().colors.slice(4)
		_open_box.uvs = _unit_box().uvs.slice(4)
	add_tinted(_open_box, t * Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(x, y + h * 0.5, z)), col, _box_sizes(Vector3(w, h, d)).slice(4))


## Box with an explicit frame; the frame's basis carries rotation only.
func beam(t: Transform3D, size: Vector3, col: Color, edges := Vector3.INF) -> void:
	add_tinted(_unit_box(), t * Transform3D(Basis.from_scale(size), Vector3.ZERO), col, _box_sizes(size if edges == Vector3.INF else edges))


## Box between two points, `side` hints the width axis.
func strut(a: Vector3, b: Vector3, w: float, h: float, col: Color, side := Vector3.UP) -> void:
	var z := (b - a).normalized()
	var x := side.cross(z)
	if x.length_squared() < 0.001:
		x = Vector3.RIGHT.cross(z)
	x = x.normalized()
	beam(Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5), Vector3(w, h, a.distance_to(b)), col, Vector3(w, h, 0))


## Box in the paint of another surface, such as a plinth laid in stone or a wainscot of steel plates.
func faced_box(t: Transform3D, x: float, y: float, z: float, w: float, h: float, d: float, col: Color, skin: int) -> void:
	var was := kind
	kind = skin
	box(t, x, y, z, w, h, d, col)
	kind = was


## Four side walls whose lower edge is tinted darker, a cheap painted occlusion.
func walls(t: Transform3D, x: float, y: float, z: float, w: float, h: float, d: float, low: Color, high: Color, skin := PLASTER) -> void:
	var was := kind
	kind = skin
	var p: Array[Vector3] = [
		Vector3(x - w / 2, y, z - d / 2), Vector3(x + w / 2, y, z - d / 2),
		Vector3(x + w / 2, y, z + d / 2), Vector3(x - w / 2, y, z + d / 2)]
	var up := Vector3(0, h, 0)
	for i in 4:
		var a := p[(i + 1) % 4]
		var b := p[i]
		quad2(t * a, t * b, t * (b + up), t * (a + up), low, high)
	kind = was


func _carry_ends(stamp: CityMesh, t: Transform3D) -> void:
	if not stamp.ends.is_empty():
		ends.append_array(t * stamp.ends)
		end_sites.append_array(stamp.end_sites)


func _note_ends(t: Transform3D, r0: float, r1: float, h: float, top: bool) -> void:
	var site := ""
	for frame: Dictionary in get_stack():
		if frame.function != "_note_ends" and frame.function != "cylinder":
			site = "%s:%d %s" % [(frame.source as String).get_file(), frame.line, frame.function]
			break
	var id := probe_sites.find(site)
	if id < 0:
		id = probe_sites.size()
		probe_sites.append(site)
	if r0 > 0.0:
		ends.append_array([t.origin, t * Vector3(r0, 0, 0), t * Vector3(0, -1, 0)])
		end_sites.append(id)
	if r1 > 0.0 and not top:
		ends.append_array([t * Vector3(0, h, 0), t * Vector3(r1, h, 0), t * Vector3(0, h + 1.0, 0)])
		end_sites.append(id)


## Face that looks down the Y of `t`, at its origin: what closes from below a cylinder that hangs, juts out or
## stands on legs. `cylinder` draws its side and its top alone, and seen from the street such a shape is a shell
## one looks into. With `inner` it is the ring under a flange, around the body that carries it.
func under(t: Transform3D, r: float, col: Color, sides := 12, inner := 0.0) -> void:
	var n := -t.basis.y.normalized()
	var down: Array[Vector3] = [n, n, n, n]
	var paint: Array[Color] = [col, col, col, col]
	for i in sides:
		var da := Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
		var db := Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
		quad_n([t * (da * r), t * (db * r), t * (db * inner), t * (da * inner)], down, paint)


## Tapered cylinder along Y, base at the origin of `t`: its side and, with `top`, its upper face. Nothing looks down: one that is seen
## from below takes `under` as well, and tools/audit_open.gd lists those that still lack it.
func cylinder(t: Transform3D, r0: float, r1: float, h: float, sides: int, col: Color, top := true, high := Color.TRANSPARENT) -> void:
	if probe:
		_note_ends(t, r0, r1, h, top)
	var up_color := col if high.a == 0.0 else high
	var slope := (r0 - r1) / maxf(h, 0.01)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var da := Vector3(cos(a), 0, sin(a))
		var db := Vector3(cos(b), 0, sin(b))
		var na := (t.basis * (da + Vector3.UP * slope)).normalized()
		var nb := (t.basis * (db + Vector3.UP * slope)).normalized()
		quad_n([t * (db * r0), t * (da * r0), t * (da * r1 + Vector3.UP * h), t * (db * r1 + Vector3.UP * h)],
			[nb, na, na, nb], [col, col, up_color, up_color], Vector2(0, h))
		if top and r1 > 0.0:
			var c := t * Vector3(0, h, 0)
			tri(c, t * (db * r1 + Vector3.UP * h), t * (da * r1 + Vector3.UP * h), up_color)


func ball(t: Transform3D, size: Vector3, sides: int, rings: int, col: Color, high := Color.TRANSPARENT) -> void:
	var top := col if high.a == 0.0 else high
	for r in rings:
		for i in sides:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			var c: Array[Color] = []
			for k: Vector2i in [Vector2i(i + 1, r), Vector2i(i, r), Vector2i(i, r + 1), Vector2i(i + 1, r + 1)]:
				var lat := PI * (float(k.y) / rings - 0.5)
				var lon := TAU * k.x / sides
				var d := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
				p.append(t * (d * size))
				n.append((t.basis * (d / size)).normalized())
				c.append(col.lerp(top, d.y * 0.5 + 0.5))
			quad_n(p, n, c)


## Cached small ball for fruit, rivets and caps.
func bead(at: Vector3, r: float, col: Color, small := false) -> void:
	if not _balls.has(small):
		var unit := CityMesh.new()
		unit.ball(Transform3D.IDENTITY, Vector3.ONE, 7 if small else 12, 4 if small else 8, Color.WHITE)
		_balls[small] = unit
	add_tinted(_balls[small], Transform3D(Basis.from_scale(Vector3.ONE * r), at), col)


## Flat toothed wheel in the XY plane with its front towards -Z.
## Drops the radial ink of the last face, so a ring of faces reads as one plate.
func _rims_only() -> void:
	var n := sizes.size()
	var size := Vector2(0.0, sizes[n - 1].y)
	for i in range(n - 4, n):
		sizes[i] = size


func gear(t: Transform3D, radius: float, teeth: int, depth: float, col: Color, hub: Color, from := 0.0, to := TAU) -> void:
	var steps := teeth * 4
	for i in steps:
		var a := lerpf(from, to, float(i) / steps)
		var b := lerpf(from, to, float(i + 1) / steps)
		var r := radius if i % 4 < 2 else radius * 0.84
		var inner := radius * 0.42
		var pa := Vector3(cos(a), sin(a), 0)
		var pb := Vector3(cos(b), sin(b), 0)
		var back := Vector3(0, 0, depth)
		quad(t * (pa * inner), t * (pb * inner), t * (pb * r), t * (pa * r), col)
		_rims_only()
		quad(t * (pb * inner + back), t * (pa * inner + back), t * (pa * r + back), t * (pb * r + back), col)
		_rims_only()
		quad(t * (pa * r), t * (pb * r), t * (pb * r + back), t * (pa * r + back), shade(col, -0.2))
		quad(t * (pb * inner), t * (pa * inner), t * (pa * inner + back), t * (pb * inner + back), shade(col, -0.35))
		_rims_only()
		if i % 4 == 1:
			var next := (r if i % 4 == 0 else radius * 0.84)
			quad(t * (pb * radius), t * (pb * next), t * (pb * next + back), t * (pb * radius + back), hub)
		if i % 4 == 3:
			quad(t * (pb * radius * 0.84), t * (pb * radius), t * (pb * radius + back), t * (pb * radius * 0.84 + back), hub)


## The town's recurring emblem: a wide-winged clockwork winding key with stepped collar and notched drive barrel.
func wind_key(t: Transform3D, size: float, col: Color) -> void:
	var dark := shade(col, -0.18)
	var mid := shade(col, -0.09)
	# Drive barrel and cross-lug foot at the base of the stem.
	box(t, 0, 0, 0, size * 0.24, size * 0.09, size * 0.20, dark)
	box(t, 0, size * 0.03, 0, size * 0.34, size * 0.055, size * 0.13, col)
	# Compact stepped shaft with a turned mid-ring and wide collar below the wings.
	box(t, 0, size * 0.09, 0, size * 0.13, size * 0.35, size * 0.13, dark)
	box(t, 0, size * 0.23, 0, size * 0.21, size * 0.055, size * 0.18, mid)
	box(t, 0, size * 0.42, 0, size * 0.32, size * 0.09, size * 0.21, col)
	# Central hub uniting the two wide swept butterfly wings.
	box(t, 0, size * 0.51, 0, size * 0.18, size * 0.26, size * 0.17, mid)
	box(t, 0, size * 0.77, 0, size * 0.12, size * 0.045, size * 0.14, col)
	var half_d := size * 0.068
	var rx_in := size * 0.185
	var ry_in := size * 0.082
	var rx_out := size * 0.315
	var ry_out := size * 0.178
	var front := Vector3(0, 0, -half_d)
	var back := Vector3(0, 0, half_d)
	for side: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.BACK, side * 0.19)
		var center := Vector3(side * size * 0.32, size * 0.69, 0)
		for i in 16:
			var a := TAU * i / 16
			var b := TAU * (i + 1) / 16
			var fa := 1.0 + 0.14 * side * cos(a)
			var fb := 1.0 + 0.14 * side * cos(b)
			var p_in_a := tilt * Vector3(cos(a) * rx_in, sin(a) * ry_in * fa, 0)
			var p_in_b := tilt * Vector3(cos(b) * rx_in, sin(b) * ry_in * fb, 0)
			var p_out_a := tilt * Vector3(cos(a) * rx_out, sin(a) * ry_out * fa, 0)
			var p_out_b := tilt * Vector3(cos(b) * rx_out, sin(b) * ry_out * fb, 0)
			quad(t * (center + p_in_a + front), t * (center + p_in_b + front), t * (center + p_out_b + front), t * (center + p_out_a + front), col)
			_rims_only()
			quad(t * (center + p_in_b + back), t * (center + p_in_a + back), t * (center + p_out_a + back), t * (center + p_out_b + back), col)
			_rims_only()
			quad(t * (center + p_out_a + front), t * (center + p_out_b + front), t * (center + p_out_b + back), t * (center + p_out_a + back), shade(col, -0.12))
			_rims_only()
			quad(t * (center + p_in_b + front), t * (center + p_in_a + front), t * (center + p_in_a + back), t * (center + p_in_b + back), shade(col, -0.25))
			_rims_only()


## Bakes a text into the buffer, facing -Z and centred on the origin of `t`.
func text(t: Transform3D, content: String, height: float, col: Color, max_width := 0.0) -> void:
	var stamp := text_stamp(I18n.text(content))
	var box := stamp.bounds()
	if max_width > 0.0:
		height = minf(height, max_width / box.size.x)
	var drop := accent_fit(box)
	height *= drop.x
	var was := kind
	kind = PLAIN
	add_tinted(stamp, t * Transform3D(Basis.from_scale(Vector3(height, height, 1)), Vector3(0, drop.y * height, 0)), col)
	kind = was


func bounds() -> AABB:
	if verts.is_empty(): # a chunk that holds nothing but fine trim
		return AABB()
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	return box


static var _texts := {}


## An accent over a capital stands above the line its board was cut for. Returns by how much such a word shrinks
## and how far it comes down, in its own heights, so that the accent ends where a plain capital would.
static func accent_fit(box: AABB) -> Vector2:
	var plain := text_stamp("H").bounds()
	var over := box.end.y - plain.end.y
	# Not the ascenders of small letters, which the boards allow for, nor a second line of text.
	if over < plain.size.y * 0.2 or over > plain.size.y * 0.6:
		return Vector2(1, 0)
	return Vector2(plain.size.y / (plain.size.y + over), -over / 2.0)

static func text_stamp(content: String) -> CityMesh:
	if _texts.has(content):
		return _texts[content]
	var source := TextMesh.new()
	source.font = ThemeDB.fallback_font
	source.text = content
	source.font_size = 32
	source.pixel_size = 1.0 / 23.0
	source.depth = 0.0
	source.curve_step = 3.0
	var arrays := source.get_mesh_arrays()
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var flip := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var out := CityMesh.new()
	for i in range(0, ids.size(), 3):
		# Three shifted copies thicken the default face; real emboldening breaks triangulation.
		for shift: float in [-0.022, 0.0, 0.022]:
			var o := Vector3(shift, 0, absf(shift) * 0.1)
			out.tri(flip * v[ids[i]] + o, flip * v[ids[i + 2]] + o, flip * v[ids[i + 1]] + o, Color.WHITE)
	_texts[content] = out
	return out


func foam_quad(p: Array[Vector3], foam: Array, canal := 0.0) -> void:
	verts.append_array(p)
	for i in 4:
		normals.append(Vector3.UP)
		colors.append(Color(foam[i], canal, 0))


func is_empty() -> bool:
	return verts.is_empty()


func arrays() -> Array:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	if uvs.size() == verts.size():
		data[Mesh.ARRAY_TEX_UV] = uvs
		data[Mesh.ARRAY_TEX_UV2] = sizes
	if not tangents.is_empty():
		pad_tangents()
		data[Mesh.ARRAY_TANGENT] = tangents
	data[Mesh.ARRAY_INDEX] = _pattern(verts.size() / 4)
	return data


## Corners added since the last leaf point nowhere in particular.
func pad_tangents() -> void:
	while tangents.size() < verts.size() * 4:
		tangents.append_array([1.0, 0.0, 0.0, 1.0])


## The surfaces the mesh carries, one bit for each kind.
func kinds() -> int:
	var seen := 0
	for c: Color in colors:
		seen |= 1 << c.a8
	return seen


func to_mesh(material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays())
	mesh.surface_set_material(0, material)
	if probe:
		probe_meshes[mesh] = [ends, end_sites]
	return mesh


## One surface for each group of [ids, material], so every pixel runs a short shader. Ids that no
## group names go to the last one.
func to_split_mesh(groups: Array) -> ArrayMesh:
	var place := PackedInt32Array()
	place.resize(CLAD + 1)
	place.fill(groups.size() - 1)
	var parts: Array[CityMesh] = []
	for i in groups.size():
		parts.append(CityMesh.new())
		for id: int in groups[i][0]:
			place[id] = i
	var count := verts.size()
	var start := 0
	while start < count:
		var tag := colors[start].a
		var end := start + 4
		while end < count and colors[end].a == tag:
			end += 4
		var part := parts[place[roundi(tag * 255.0)]]
		part.verts.append_array(verts.slice(start, end))
		part.normals.append_array(normals.slice(start, end))
		part.colors.append_array(colors.slice(start, end))
		part.uvs.append_array(uvs.slice(start, end))
		part.sizes.append_array(sizes.slice(start, end))
		start = end
	var mesh := ArrayMesh.new()
	for i in groups.size():
		if not parts[i].is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts[i].arrays())
			mesh.surface_set_material(mesh.get_surface_count() - 1, groups[i][1])
	if probe:
		probe_meshes[mesh] = [ends, end_sites]
	return mesh


static func _pattern(quads: int) -> PackedInt32Array:
	var have := _indices.size() / 6
	if have < quads:
		_indices.resize(quads * 6)
		for q in range(have, quads):
			var v := q * 4
			var i := q * 6
			_indices[i] = v
			_indices[i + 1] = v + 2
			_indices[i + 2] = v + 1
			_indices[i + 3] = v
			_indices[i + 4] = v + 3
			_indices[i + 5] = v + 2
	return _indices.slice(0, quads * 6)


static func _unit_box() -> CityMesh:
	if _box == null:
		_box = CityMesh.new()
		var h := 0.5
		for b: Basis in [Basis(), Basis(Vector3.UP, PI / 2), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2),
				Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.RIGHT, -PI / 2)]:
			_box.quad(b * Vector3(-h, -h, h), b * Vector3(h, -h, h), b * Vector3(h, h, h), b * Vector3(-h, h, h), Color.WHITE)
	return _box
