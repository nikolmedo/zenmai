class_name ArmorKit
extends MeshKit
## Hard-surface shapes. Faces are flat shaded and joined by bevel strips that reuse the face normals,
## so edges look machined while the outline hull stays closed.

const PANEL := Color("322e38")
const FRAME := Color("504c5a")
const FRAME_LIGHT := Color("6d758c")
const STEEL := Color("c3ccdb")
const BRASS := Color("d9a650")
## Painted light: every plate darkens and cools towards its lower edge.
const SHADE_LOW := Color(0.88, 0.87, 0.94)
const SHADE_HIGH := Color(1.05, 1.04, 1.02)

## Solids smaller than this (diagonal, metres) are left out of plain kits.
const PLAIN_LEAST := 0.115

## Bare blocks without bevels, seams or small parts, for display figures that stand far away.
var plain := false
var least := PLAIN_LEAST


## Flat area of a solid: details are placed in metres from its centre, x right, y up, z outwards.
class Face:
	var xf: Transform3D
	var w := 0.0
	var h := 0.0
	## Width at the lower and upper edge, relative to `w`.
	var taper := Vector2.ONE


static func left_side() -> ArmorKit:
	var kit := ArmorKit.new()
	kit.base = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	return kit


## Closed polyhedron. `faces` are index loops with one consistent orientation.
func solid(points: PackedVector3Array, faces: Array[PackedInt32Array], color: Color, xf := Transform3D.IDENTITY,
		bevel := 0.006, shine := 0.05, concave := false) -> Array[Face]:
	var volume := 0.0
	for f in faces:
		for i in range(1, f.size() - 1):
			volume += points[f[0]].dot(points[f[i]].cross(points[f[i + 1]]))
	var full := base * xf
	var normals_xf := full.basis.inverse().transposed()
	# Loops end up counter-clockwise from outside; Godot wants clockwise, a mirror flips it back.
	var direct := full.basis.determinant() < 0.0
	var floor_y := INF
	var roof_y := -INF
	for p in points:
		var y := (full * p).y
		floor_y = minf(floor_y, y)
		roof_y = maxf(roof_y, y)
	if plain:
		return _bare(points, faces, color, xf, volume < 0.0, concave)
	var out: Array[Face] = []
	var corner_at := {}
	var corner_n := {}
	var next_of := {}
	var starts := {}
	for source in faces:
		var f := source.duplicate()
		if volume < 0.0:
			f.reverse()
		var n := f.size()
		var normal := Vector3.ZERO
		var center := Vector3.ZERO
		var shortest := INF
		for i in n:
			var a := points[f[i]]
			var b := points[f[(i + 1) % n]]
			normal += a.cross(b)
			center += a / n
			shortest = minf(shortest, a.distance_to(b))
		normal = normal.normalized()
		var cut := minf(bevel, shortest * 0.4)
		var world_n := (normals_xf * normal).normalized()
		var first := verts.size()
		var flat := PackedVector2Array()
		var ax := (points[f[1]] - points[f[0]]).normalized()
		var ay := normal.cross(ax)
		for i in n:
			var p := points[f[i]]
			var before := (p - points[f[(i - 1 + n) % n]]).normalized()
			var after := (points[f[(i + 1) % n]] - p).normalized()
			var n1 := normal.cross(before)
			var n2 := normal.cross(after)
			var q := p + (n1 + n2) * (cut / maxf(1.0 + n1.dot(n2), 0.35))
			var w := full * q
			verts.append(w)
			norms.append(world_n)
			cols.append(_painted(color, inverse_lerp(floor_y, roof_y, w.y), world_n))
			flat.append(Vector2(q.dot(ax), q.dot(ay)))
			var go := f[i] * 4096 + f[(i + 1) % n]
			corner_at[go] = w
			corner_n[go] = world_n
			next_of[f[(i - 1 + n) % n] * 4096 + f[i]] = go
			starts[f[i]] = go
		if concave and n > 4:
			var tris := Geometry2D.triangulate_polygon(flat)
			for i in range(0, tris.size(), 3):
				_tri(first + tris[i], first + tris[i + 1], first + tris[i + 2])
		else:
			for i in range(1, n - 1):
				_wind(first, first + i, first + i + 1, direct)
		out.append(_face(points, f, center, normal, xf))
	for go: int in corner_at:
		var a := go / 4096
		var b := go % 4096
		if a > b:
			continue
		var back := b * 4096 + a
		# Edge a-b as seen by both faces.
		var a2: int = next_of[back]
		var b1: int = next_of[go]
		var first := verts.size()
		# Only edges that catch the sky are bright; the rest stay close to the plate colour.
		var sky: float = (corner_n[go].y + corner_n[back].y) * 0.5
		var edge := color.lightened(shine * 1.7 * clampf(sky, 0.0, 0.6)) if sky > 0.0 else color.darkened(minf(-sky, 0.6) * 0.5)
		for key: int in [go, b1, back, a2]:
			verts.append(corner_at[key])
			norms.append(corner_n[key])
			cols.append(_painted(edge, inverse_lerp(floor_y, roof_y, corner_at[key].y), corner_n[key]))
		_wind(first + 1, first, first + 3, direct)
		_wind(first + 1, first + 3, first + 2, direct)
	for v: int in starts:
		var ring: Array[int] = []
		var at: int = starts[v]
		while ring.size() < 12 and at not in ring:
			ring.append(at)
			at = next_of[(at % 4096) * 4096 + v]
		var first := verts.size()
		for key in ring:
			verts.append(corner_at[key])
			norms.append(corner_n[key])
			cols.append(_painted(color, inverse_lerp(floor_y, roof_y, corner_at[key].y), corner_n[key]))
		for i in range(1, ring.size() - 1):
			_wind(first, first + i + 1, first + i, direct)
	return out


## Same solid as flat faces only.
func _bare(points: PackedVector3Array, faces: Array[PackedInt32Array], color: Color, xf: Transform3D, flip: bool, concave: bool) -> Array[Face]:
	var full := base * xf
	var normals_xf := full.basis.inverse().transposed()
	var direct := full.basis.determinant() < 0.0
	var box := AABB(full * points[0], Vector3.ZERO)
	for p in points:
		box = box.expand(full * p)
	var seen := box.size.length() >= least
	var out: Array[Face] = []
	for source in faces:
		var f := source.duplicate()
		if flip:
			f.reverse()
		var normal := Vector3.ZERO
		var center := Vector3.ZERO
		for i in f.size():
			normal += points[f[i]].cross(points[f[(i + 1) % f.size()]])
			center += points[f[i]] / f.size()
		normal = normal.normalized()
		out.append(_face(points, f, center, normal, xf))
		if not seen:
			continue
		var world_n := (normals_xf * normal).normalized()
		var ax := (points[f[1]] - points[f[0]]).normalized()
		var ay := normal.cross(ax)
		var first := verts.size()
		var flat := PackedVector2Array()
		for i in f:
			var w := full * points[i]
			verts.append(w)
			norms.append(world_n)
			cols.append(_painted(color, inverse_lerp(box.position.y, box.end.y, w.y), world_n))
			flat.append(Vector2(points[i].dot(ax), points[i].dot(ay)))
		if concave and f.size() > 4:
			var tris := Geometry2D.triangulate_polygon(flat)
			for i in range(0, tris.size(), 3):
				_tri(first + tris[i], first + tris[i + 1], first + tris[i + 2])
		else:
			for i in range(1, f.size() - 1):
				_wind(first, first + i, first + i + 1, direct)
	return out


static func _painted(color: Color, height: float, normal: Vector3) -> Color:
	var shade := SHADE_LOW.lerp(SHADE_HIGH, clampf(height * 1.25, 0.0, 1.0))
	var under := 1.0 - 0.26 * smoothstep(0.15, 0.7, -normal.y)
	return Color(minf(color.r * shade.r * under, 1.0), minf(color.g * shade.g * under, 1.0), minf(color.b * shade.b * under, 1.0)).srgb_to_linear()


## Stacked cross-sections of one XZ outline. Each section is [y, scale x, scale z, shift x, shift z].
## Returns side faces first (section by section), then bottom and top.
func loft(outline: PackedVector2Array, sections: Array, color: Color, xf := Transform3D.IDENTITY, bevel := 0.006) -> Array[Face]:
	var n := outline.size()
	var points := PackedVector3Array()
	for s: Array in sections:
		for p in outline:
			points.append(Vector3(p.x * s[1] + s[3], s[0], p.y * s[2] + s[4]))
	var faces: Array[PackedInt32Array] = []
	for j in sections.size() - 1:
		for i in n:
			var k := (i + 1) % n
			faces.append(PackedInt32Array([j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i]))
	var low := PackedInt32Array()
	var high := PackedInt32Array()
	for i in n:
		low.append(n - 1 - i)
		high.append((sections.size() - 1) * n + i)
	faces.append(low)
	faces.append(high)
	return solid(points, faces, color, xf, bevel)


## Armour block. Options: ch (vertical edge chamfer), cap / base (upper / lower chamfer height),
## top / low (upper and lower scale), tier (false for a single layer), shift (upper offset x, z), deg (rotation), bevel.
## Returns the faces front, right, back, left and top.
func armor(center: Vector3, size: Vector3, color: Color, o := {}) -> Dictionary:
	var ch: float = o.get("ch", 0.0)
	var cap: float = o.get("cap", 0.0)
	var foot: float = o.get("base", 0.0)
	var top: Vector2 = o.get("top", Vector2.ONE)
	var low: Vector2 = o.get("low", Vector2.ONE)
	var shift: Vector2 = o.get("shift", Vector2.ZERO)
	var w := size.x * 0.5
	var d := size.z * 0.5
	var h := size.y
	# Broad flat faces: oversized cuts would read as rounded lumps.
	ch = minf(ch, minf(w, d) * 0.3)
	cap = minf(cap, h * 0.17)
	foot = minf(foot, h * 0.17)
	if plain:
		ch = 0.0
		cap = 0.0
		foot = 0.0
	var line := PackedVector2Array()
	if ch > 0.0:
		line = [Vector2(-w + ch, -d), Vector2(w - ch, -d), Vector2(w, -d + ch), Vector2(w, d - ch), Vector2(w - ch, d), Vector2(-w + ch, d), Vector2(-w, d - ch), Vector2(-w, -d + ch)]
	else:
		line = [Vector2(-w, -d), Vector2(w, -d), Vector2(w, d), Vector2(-w, d)]
	var levels := [0.0]
	if foot > 0.0:
		levels.append(foot)
	if cap > 0.0:
		levels.append(h - cap)
	levels.append(h)
	var sections := []
	for i in levels.size():
		var t: float = levels[i] / h
		var trim := 0.0
		if i == 0:
			trim = foot * 0.85
		elif i == levels.size() - 1:
			trim = cap * 0.85
		sections.append([levels[i] - h * 0.5, lerpf(low.x, top.x, t) * (1.0 - minf(trim / w, 0.42)), lerpf(low.y, top.y, t) * (1.0 - minf(trim / d, 0.42)), shift.x * t, shift.y * t])
	var faces := loft(line, sections, color, MeshKit.at(center, o.get("deg", Vector3.ZERO)), o.get("bevel", clampf(minf(minf(w * 2.0, d * 2.0), h) * 0.13, 0.002, 0.011)))
	var n := line.size()
	var step := n / 4
	var row := n if foot > 0.0 else 0
	var out := {"front": faces[row], "right": faces[row + step], "back": faces[row + step * 2], "left": faces[row + step * 3], "top": faces[faces.size() - 1]}
	if o.get("tier", color not in [FRAME, PANEL, FRAME_LIGHT, STEEL, BRASS]):
		for side: String in ["front", "right", "back", "left"]:
			if minf(out[side].w, out[side].h) > 0.068:
				out[side] = tier(out[side], color)
	return out


## Second armour layer on a face: raised plate with two cut corners, an ink seam around it and a painted glint.
## Returns the new outer face, so details land on top.
func tier(face: Face, color: Color) -> Face:
	if plain:
		return face
	var inset := minf(face.w, face.h) * 0.11
	var x := face.w * 0.5 - inset
	var y := face.h * 0.5 - inset
	var cut := minf(x, y) * 0.42
	var line := PackedVector2Array([Vector2(-x, -y), Vector2(x - cut, -y), Vector2(x, -y + cut), Vector2(x, y), Vector2(-x + cut, y), Vector2(-x, y - cut)])
	# Follow tapering faces instead of overhanging them.
	for i in line.size():
		line[i].x *= lerpf(face.taper.x, face.taper.y, (line[i].y + face.h * 0.5) / face.h)
	var seam_line := PackedVector2Array()
	for p in line:
		seam_line.append(p * Vector2(1.0 + 0.0032 / x, 1.0 + 0.0032 / y))
	patch(face, seam_line, PANEL, 0.0009)
	var thick := clampf(minf(face.w, face.h) * 0.07, 0.003, 0.007)
	slab(line, thick * 2.0, color.lightened(0.05), face.xf, 0.002)
	var up := Face.new()
	up.xf = face.xf.translated_local(Vector3(0, 0, thick))
	up.w = x * 2.0
	up.h = y * 2.0
	up.taper = face.taper
	# Crisp slanted reflection near the upper corner.
	if x > 0.028 and y > 0.028:
		var at := Vector2(-x * 0.62 * face.taper.y, y * 0.42)
		rect(up, at, Vector2(x * 0.2, y * 0.62), color.lightened(0.34), 0.0008, x * 0.1)
		rect(up, at + Vector2(x * 0.26, y * 0.08), Vector2(x * 0.07, y * 0.46), color.lightened(0.34), 0.0008, x * 0.075)
	return up


## Flat plate cut from a XY outline, `thick` along Z.
func slab(outline: PackedVector2Array, thick: float, color: Color, xf := Transform3D.IDENTITY, bevel := 0.005) -> Array[Face]:
	var n := outline.size()
	var points := PackedVector3Array()
	for z: float in [-0.5, 0.5]:
		for p in outline:
			points.append(Vector3(p.x, p.y, z * thick))
	var faces: Array[PackedInt32Array] = []
	var low := PackedInt32Array()
	var high := PackedInt32Array()
	for i in n:
		var k := (i + 1) % n
		faces.append(PackedInt32Array([i, k, n + k, n + i]))
		low.append(n - 1 - i)
		high.append(n + i)
	faces.append(low)
	faces.append(high)
	return solid(points, faces, color, xf, minf(bevel, thick * 0.35), 0.05, true)


## Machined round part: every profile corner is a crisp bevel. Profile is (radius, height), bottom to top.
func turn(profile: PackedVector2Array, color: Color, xf := Transform3D.IDENTITY, segs := 14, bands: Array = [], bevel := 0.004) -> void:
	if plain:
		_bare_turn(profile, color, xf, bands)
		return
	var rows := PackedVector2Array()
	var tilt := PackedVector2Array()
	var tone: Array[Color] = []
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var t := (b - a).normalized()
		var cut := minf(bevel, a.distance_to(b) * 0.3)
		rows.append_array([a + t * (cut if a.x > 0.0 else 0.0), b - t * (cut if b.x > 0.0 else 0.0)])
		tilt.append_array([Vector2(t.y, -t.x), Vector2(t.y, -t.x)])
		var c: Color = MeshKit._tone(bands, i, color)
		tone.append_array([c, c])
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var tones := PackedColorArray()
	for i in rows.size():
		for j in segs + 1:
			var a := TAU * j / segs
			pts.append(Vector3(sin(a) * rows[i].x, rows[i].y, cos(a) * rows[i].x))
			nrm.append(Vector3(sin(a) * tilt[i].x, tilt[i].y, cos(a) * tilt[i].x))
			tones.append(tone[i])
	grid(pts, nrm, rows.size(), segs + 1, color, xf, tones)


## Six-sided version of a turned part. Short steps of the profile are skipped.
func _bare_turn(profile: PackedVector2Array, color: Color, xf: Transform3D, bands: Array) -> void:
	var widest := 0.0
	for p in profile:
		widest = maxf(widest, p.x)
	# Long thin pipes stay: they draw the outline.
	var tall := absf(profile[profile.size() - 1].y - profile[0].y)
	if Vector2(widest * 2.0, tall).length() < least * 1.25:
		return
	var from := profile[0]
	for i in profile.size() - 1:
		var to := profile[i + 1]
		if from.distance_to(to) < 0.018 and i < profile.size() - 2:
			continue
		var t := (to - from).normalized()
		var pts := PackedVector3Array()
		var nrm := PackedVector3Array()
		for p: Vector2 in [from, to]:
			for j in 7:
				var a := TAU * j / 6.0
				pts.append(Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
				nrm.append(Vector3(sin(a) * t.y, -t.x, cos(a) * t.y))
		var first := idx.size()
		grid(pts, nrm, 2, 7, MeshKit._tone(bands, i, color), xf)
		if from.x <= 0.0 or to.x <= 0.0:
			_drop_flat(first)
		from = to


func rbox(center: Vector3, size: Vector3, radius: float, color: Color, degrees := Vector3.ZERO, top := Vector2.ONE) -> void:
	if not plain:
		super(center, size, radius, color, degrees, top)
		return
	var w := size.x * 0.5
	var d := size.z * 0.5
	var c := minf(radius, minf(w, d) * 0.6)
	var line: PackedVector2Array = [Vector2(-w + c, -d), Vector2(w - c, -d), Vector2(w, -d + c), Vector2(w, d - c), Vector2(w - c, d), Vector2(-w + c, d), Vector2(-w, d - c), Vector2(-w, -d + c)]
	loft(line, [[-size.y * 0.5, 0.94, 0.94, 0, 0], [size.y * 0.5 - c * 0.7, lerpf(1.0, top.x, 0.7), lerpf(1.0, top.y, 0.7), 0, 0], [size.y * 0.5, top.x * 0.7, top.y * 0.7, 0, 0]], color, MeshKit.at(center, degrees))


## Removes the empty triangles a cap leaves around its centre.
func _drop_flat(first: int) -> void:
	var kept := idx.slice(0, first)
	for i in range(first, idx.size(), 3):
		var a := verts[idx[i]]
		if (verts[idx[i + 1]] - a).cross(verts[idx[i + 2]] - a).length_squared() > 1e-14:
			kept.append_array(idx.slice(i, i + 3))
	idx = kept


func tube(points: PackedVector3Array, radii: PackedFloat32Array, color: Color, flat := 1.0,
		thin := Vector3.BACK, segs := 10, div := 4, xf := Transform3D.IDENTITY) -> void:
	if not plain:
		super(points, radii, color, flat, thin, segs, div, xf)


func ball(center: Vector3, radii: Vector3, color: Color, degrees := Vector3.ZERO, segs := 18) -> Surf:
	if not plain:
		return super(center, radii, color, degrees, segs)
	return null


## Frame at `from` whose Y axis points to `to`.
static func along(from: Vector3, to: Vector3) -> Transform3D:
	var d := (to - from).normalized()
	var turn_by := Quaternion(Vector3.UP, d) if d.dot(Vector3.UP) > -0.999 else Quaternion(Vector3.RIGHT, PI)
	return Transform3D(Basis(turn_by), from)


func rod(from: Vector3, to: Vector3, r: float, color: Color, segs := 10) -> void:
	var l := from.distance_to(to)
	turn([Vector2(0, 0), Vector2(r, 0), Vector2(r, l), Vector2(0, l)], color, along(from, to), segs)


## Hydraulic piston: fat sleeve near `from`, bright rod to `to`.
func piston(from: Vector3, to: Vector3, r: float, sleeve := FRAME_LIGHT) -> void:
	var mid := from.lerp(to, 0.55)
	rod(from, mid, r, sleeve)
	rod(mid, to, r * 0.58, STEEL, 8)


## Stepped disc facing `axis`: joints, hubs, wheels.
func disc(center: Vector3, axis: Vector3, r: float, h: float, color: Color, hub := FRAME_LIGHT, segs := 14) -> void:
	if plain and r < least * 0.6:
		return
	turn([Vector2(0, -h * 0.5), Vector2(r, -h * 0.5), Vector2(r, h * 0.35), Vector2(r * 0.68, h * 0.35), Vector2(r * 0.68, h * 0.5), Vector2(0, h * 0.5)],
			color, along(center, center + axis) * Transform3D.IDENTITY, segs, [color, color, color, hub, hub])


## Thruster bell opening towards `axis`.
func nozzle(from: Vector3, axis: Vector3, r: float, l: float, color := FRAME_LIGHT, heat := Color("f7a35c")) -> void:
	turn([Vector2(0, 0), Vector2(r * 0.62, 0), Vector2(r * 0.7, l * 0.35), Vector2(r, l), Vector2(r * 0.8, l), Vector2(r * 0.5, l * 0.6), Vector2(0, l * 0.6)],
			color, along(from, from + axis), 12, [color, color, color, color, PANEL, heat])


## Helical-looking winding: a stack of rings on a core.
func coil(from: Vector3, to: Vector3, r: float, rings: int, wire: Color, core := PANEL) -> void:
	var l := from.distance_to(to)
	if plain:
		turn([Vector2(r, 0), Vector2(r, l), Vector2(0, l)], wire, along(from, to))
		return
	var profile := PackedVector2Array([Vector2(0, 0)])
	var bands: Array = [core]
	for i in rings:
		var y := l * i / rings
		var step := l / rings
		profile.append_array([Vector2(r * 0.8, y), Vector2(r, y + step * 0.22), Vector2(r, y + step * 0.72), Vector2(r * 0.8, y + step * 0.94)])
		bands.append_array([wire, wire, wire, core])
	profile.append(Vector2(0, l))
	turn(profile, wire, along(from, to), 14, bands, 0.002)


## Painted or recessed flat detail on a face. No thickness, so it takes no outline.
## Alpha 0 tells the shader it may fade with distance.
func patch(face: Face, outline: PackedVector2Array, color: Color, lift := 0.0015) -> void:
	if plain:
		return
	var full := base * face.xf
	var n := (full.basis.inverse().transposed() * Vector3.BACK).normalized()
	var first := verts.size()
	var tone := color.srgb_to_linear()
	tone.a = 0.0
	for p in outline:
		verts.append(full * Vector3(p.x, p.y, lift))
		norms.append(n)
		cols.append(tone)
	for i in range(1, outline.size() - 1):
		_tri(first, first + i, first + i + 1)


func rect(face: Face, at: Vector2, size: Vector2, color: Color, lift := 0.0015, slant := 0.0) -> void:
	var h := size * 0.5
	patch(face, [at + Vector2(-h.x - slant, -h.y), at + Vector2(h.x - slant, -h.y), at + Vector2(h.x + slant, h.y), at + Vector2(-h.x + slant, h.y)], color, lift)


## Panel seam through the given points.
func seam(face: Face, points: PackedVector2Array, width := 0.0035, color := PANEL) -> void:
	for i in points.size() - 1:
		var t := (points[i + 1] - points[i]).normalized()
		var s := Vector2(-t.y, t.x) * width * 0.5
		var a := points[i] - t * width * 0.5
		var b := points[i + 1] + t * width * 0.5
		patch(face, [a - s, b - s, b + s, a + s], color, 0.0012)


## Dark grille with `count` slots.
func vent(face: Face, at: Vector2, size: Vector2, count: int, frame := FRAME, upright := false) -> void:
	rect(face, at, size, frame, 0.0014)
	for i in count:
		var t := (i + 0.5) / count - 0.5
		if upright:
			rect(face, at + Vector2(size.x * t, 0), Vector2(size.x / count * 0.5, size.y * 0.8), PANEL, 0.0022)
		else:
			rect(face, at + Vector2(0, size.y * t), Vector2(size.x * 0.86, size.y / count * 0.5), PANEL, 0.0022)


func bolts(face: Face, places: PackedVector2Array, r := 0.007, color := STEEL) -> void:
	if plain:
		return
	for p in places:
		var seat := face.xf * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(p.x, p.y, 0.0))
		turn([Vector2(r, -0.002), Vector2(r, 0.004), Vector2(0, 0.004)], color, seat, 6, [], 0.0015)


## Flares everything added so far by height: `keys` are [y, width, depth] from top to bottom.
func swell(keys: Array) -> void:
	for i in verts.size():
		var p := verts[i]
		var k := Vector2(keys[0][1], keys[0][2])
		for j in range(1, keys.size()):
			if p.y <= keys[j - 1][0]:
				var t := clampf(inverse_lerp(keys[j - 1][0], keys[j][0], p.y), 0.0, 1.0)
				k = Vector2(keys[j - 1][1], keys[j - 1][2]).lerp(Vector2(keys[j][1], keys[j][2]), t)
		verts[i] = Vector3(p.x * k.x, p.y, p.z * k.y)


## Four bolts near the corners of a face.
func corners(face: Face, inset := 0.016, r := 0.006, color := STEEL) -> void:
	var x := face.w * 0.5 - inset
	var y := face.h * 0.5 - inset
	bolts(face, [Vector2(x, y), Vector2(-x, y), Vector2(x, -y), Vector2(-x, -y)], r, color)


func hexagon(center: Vector3, axis: Vector3, r: float, h: float, color: Color, trim := 0.0) -> Array[Face]:
	var line := PackedVector2Array()
	for i in 6:
		line.append(Vector2(cos(TAU * i / 6), sin(TAU * i / 6)) * r)
	var k := 1.0 - trim / r
	return loft(line, [[-h * 0.5, 1, 1, 0, 0], [h * 0.5 - trim, 1, 1, 0, 0], [h * 0.5, k, k, 0, 0]] if trim > 0.0 else [[-h * 0.5, 1, 1, 0, 0], [h * 0.5, 1, 1, 0, 0]], color, along(center, center + axis), 0.004)


func _face(points: PackedVector3Array, loop: PackedInt32Array, center: Vector3, normal: Vector3, xf: Transform3D) -> Face:
	var up := Vector3.UP if absf(normal.y) < 0.9 else Vector3.FORWARD
	var y := (up - normal * up.dot(normal)).normalized()
	var x := y.cross(normal)
	var f := Face.new()
	var low := Vector2.INF
	var high := -Vector2.INF
	for i in loop:
		var d := points[i] - center
		var p := Vector2(d.dot(x), d.dot(y))
		low = low.min(p)
		high = high.max(p)
	f.w = high.x - low.x
	f.h = high.y - low.y
	var wide := Vector2.ZERO
	for i in loop:
		var d := points[i] - center
		var reach := absf(d.dot(x)) * 2.0 / maxf(f.w, 1e-5)
		if d.dot(y) < (low.y + high.y) * 0.5:
			wide.x = maxf(wide.x, reach)
		else:
			wide.y = maxf(wide.y, reach)
	f.taper = wide.min(Vector2.ONE)
	f.xf = xf * Transform3D(Basis(x, y, normal), center)
	return f


func _wind(a: int, b: int, c: int, direct: bool) -> void:
	idx.append(a)
	idx.append(b if direct else c)
	idx.append(c if direct else b)
