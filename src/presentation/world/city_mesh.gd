class_name CityMesh
extends RefCounted
## Quad buffer. Everything is stored as quads so one shared index pattern serves
## every mesh, and whole stamps are appended with native array transforms.
## Quads are given counter-clockwise as seen from outside.

static var _indices := PackedInt32Array()
static var _box: CityMesh
static var _open_box: CityMesh

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()


static func shade(c: Color, amount: float) -> Color:
	return c.lightened(amount) if amount > 0.0 else c.lerp(Color("2b2d5c"), -amount)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var n := (c - a).cross(d - b).normalized()
	verts.append_array([a, b, c, d])
	normals.append_array([n, n, n, n])
	var l := col.srgb_to_linear()
	colors.append_array([l, l, l, l])


## First two corners use `low`, last two use `high`.
func quad2(a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color) -> void:
	quad(a, b, c, d, low)
	var l := high.srgb_to_linear()
	var n := colors.size()
	colors[n - 1] = l
	colors[n - 2] = l


func quad_n(p: Array[Vector3], n: Array[Vector3], c: Array[Color]) -> void:
	verts.append_array(p)
	normals.append_array(n)
	for k in 4:
		colors.append(c[k].srgb_to_linear())


func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	verts.append_array([a, b, c, c])
	normals.append_array([n, n, n, n])
	var l := col.srgb_to_linear()
	colors.append_array([l, l, l, l])


func add(stamp: CityMesh, t: Transform3D) -> void:
	verts.append_array(t * stamp.verts)
	normals.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * stamp.normals)
	colors.append_array(stamp.colors)


func add_tinted(stamp: CityMesh, t: Transform3D, col: Color) -> void:
	verts.append_array(t * stamp.verts)
	normals.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * stamp.normals)
	var from := colors.size()
	colors.resize(from + stamp.colors.size())
	var l := col.srgb_to_linear()
	for i in range(from, colors.size()):
		colors[i] = l


## Box resting on y: x and z are its centre in the frame of `t`.
func box(t: Transform3D, x: float, y: float, z: float, w: float, h: float, d: float, col: Color) -> void:
	add_tinted(_unit_box(), t * Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(x, y + h * 0.5, z)), col)


## Box without its rear face, for trims mounted on a wall behind them (+Z).
func trim_box(t: Transform3D, x: float, y: float, z: float, w: float, h: float, d: float, col: Color) -> void:
	if _open_box == null:
		_open_box = CityMesh.new()
		_open_box.verts = _unit_box().verts.slice(4)
		_open_box.normals = _unit_box().normals.slice(4)
		_open_box.colors = _unit_box().colors.slice(4)
	add_tinted(_open_box, t * Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(x, y + h * 0.5, z)), col)


## Box with an explicit frame; the frame's basis carries rotation only.
func beam(t: Transform3D, size: Vector3, col: Color) -> void:
	add_tinted(_unit_box(), t * Transform3D(Basis.from_scale(size), Vector3.ZERO), col)


## Box between two points, `side` hints the width axis.
func strut(a: Vector3, b: Vector3, w: float, h: float, col: Color, side := Vector3.UP) -> void:
	var z := (b - a).normalized()
	var x := side.cross(z)
	if x.length_squared() < 0.001:
		x = Vector3.RIGHT.cross(z)
	x = x.normalized()
	beam(Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5), Vector3(w, h, a.distance_to(b)), col)


## Four side walls whose lower edge is tinted darker, a cheap painted occlusion.
func walls(t: Transform3D, x: float, y: float, z: float, w: float, h: float, d: float, low: Color, high: Color) -> void:
	var p: Array[Vector3] = [
		Vector3(x - w / 2, y, z - d / 2), Vector3(x + w / 2, y, z - d / 2),
		Vector3(x + w / 2, y, z + d / 2), Vector3(x - w / 2, y, z + d / 2)]
	var up := Vector3(0, h, 0)
	for i in 4:
		var a := p[(i + 1) % 4]
		var b := p[i]
		quad2(t * a, t * b, t * (b + up), t * (a + up), low, high)


## Tapered cylinder along Y, base at the origin of `t`.
func cylinder(t: Transform3D, r0: float, r1: float, h: float, sides: int, col: Color, top := true, high := Color.TRANSPARENT) -> void:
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
			[nb, na, na, nb], [col, col, up_color, up_color])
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


## Flat toothed wheel in the XY plane with its front towards -Z.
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
		quad(t * (pb * inner), t * (pa * inner), t * (pa * r), t * (pb * r), col)
		quad(t * (pa * inner + back), t * (pb * inner + back), t * (pb * r + back), t * (pa * r + back), col)
		quad(t * (pb * r), t * (pa * r), t * (pa * r + back), t * (pb * r + back), shade(col, -0.2))
		quad(t * (pa * inner), t * (pb * inner), t * (pb * inner + back), t * (pa * inner + back), shade(col, -0.35))
		if i % 4 == 1:
			var next := (r if i % 4 == 0 else radius * 0.84)
			quad(t * (pb * next), t * (pb * radius), t * (pb * radius + back), t * (pb * next + back), hub)
		if i % 4 == 3:
			quad(t * (pb * radius), t * (pb * radius * 0.84), t * (pb * radius * 0.84 + back), t * (pb * radius + back), hub)


## The town's recurring emblem: a winding key standing on its stem.
func wind_key(t: Transform3D, size: float, col: Color) -> void:
	box(t, 0, 0, 0, size * 0.14, size * 0.5, size * 0.14, shade(col, -0.15))
	box(t, 0, size * 0.42, 0, size * 0.3, size * 0.12, size * 0.2, col)
	for side: float in [-1.0, 1.0]:
		var c := Vector3(side * size * 0.3, size * 0.72, 0)
		for i in 16:
			var a := TAU * (i - 0.12) / 16
			var b := TAU * (i + 1.12) / 16
			strut(t * (c + Vector3(cos(a), sin(a), 0) * size * 0.24), t * (c + Vector3(cos(b), sin(b), 0) * size * 0.24),
				size * 0.13, size * 0.13, col, t.basis.z)


## Bakes a text into the buffer, facing -Z and centred on the origin of `t`.
func text(t: Transform3D, content: String, height: float, col: Color, max_width := 0.0) -> void:
	var stamp := text_stamp(content)
	if max_width > 0.0:
		height = minf(height, max_width / stamp.bounds().size.x)
	add_tinted(stamp, t * Transform3D(Basis.from_scale(Vector3(height, height, 1)), Vector3.ZERO), col)


func bounds() -> AABB:
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	return box


static var _texts := {}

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


func foam_quad(p: Array[Vector3], foam: Array) -> void:
	verts.append_array(p)
	for i in 4:
		normals.append(Vector3.UP)
		colors.append(Color(foam[i], 0, 0))


func is_empty() -> bool:
	return verts.is_empty()


func arrays() -> Array:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = _pattern(verts.size() / 4)
	return data


func to_mesh(material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays())
	mesh.surface_set_material(0, material)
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
