class_name MeshKit
extends RefCounted
## Accumulates smooth, vertex-colored shapes into one surface, so a joint costs a single draw.
## Every shape is a closed volume with smooth normals: the outline pass depends on it.

## What things are made of, see `stuff`. Whatever is neither skin nor cloth is hard: leather, rubber, metal, wood.
const SKIN := 0.0
const HARD := 0.2
const SHEER := 0.4 ## stockings and socks: they show no folds
const KNIT := 0.6
const LEATHER := 0.7 ## thin enough to fold: a jacket
const DENIM := 0.8
const NYLON := 0.9
const COTTON := 1.0

## A lathed surface remembered so flat details (eyes, markings) can be projected on it.
class Surf:
	var ring: PackedVector2Array
	var sx: float
	var sz: float
	var xf: Transform3D
	var warp: Callable

	func radius_at(y: float) -> float:
		for i in range(1, ring.size()):
			if y <= ring[i].y:
				var a := ring[i - 1]
				var b := ring[i]
				return lerpf(a.x, b.x, clampf(inverse_lerp(a.y, b.y, y), 0.0, 1.0)) if b.y - a.y > 1e-6 else b.x
		return ring[ring.size() - 1].x

	func point(p: Vector2, side: float) -> Vector3:
		var r := radius_at(p.y)
		var x := p.x / sx
		var q := Vector3(p.x, p.y, side * sz * sqrt(maxf(r * r - x * x, 1e-7)))
		return warp.call(q) if warp.is_valid() else q


## A lofted surface, see form(): what is painted on it follows cross-sections that need not be round.
class LoftSurf extends Surf:
	var rows: Array[PackedFloat32Array] = []
	## How far round it goes, when shell() made it: see MeshKit.reach_of().
	var spread: Variant = Vector2(180.0, 180.0)

	## How far from the middle of the front its open edge lies at a height. What is laid on the fronts of a coat
	## starts there, and what stands on its collar ends there.
	func edge(y: float) -> float:
		var last := rows.size() - 1
		var along := 1.0
		for i in range(1, rows.size()):
			if y <= rows[i][0]:
				var span := rows[i][0] - rows[i - 1][0]
				along = (i - 1 + (clampf((y - rows[i - 1][0]) / span, 0.0, 1.0) if span > 1e-6 else 1.0)) / last
				break
		var row := row_at(y)
		return MeshKit.loft_point(row, MeshKit.reach_of(row, spread, along)).x

	func row_at(y: float) -> PackedFloat32Array:
		var last := rows.size() - 1
		if y <= rows[0][0]:
			return rows[0]
		for i in range(1, rows.size()):
			if y <= rows[i][0]:
				var a := rows[i - 1]
				var b := rows[i]
				var t := clampf(inverse_lerp(a[0], b[0], y), 0.0, 1.0) if b[0] - a[0] > 1e-6 else 1.0
				var out := PackedFloat32Array()
				out.resize(7)
				for c in 7:
					out[c] = lerpf(a[c], b[c], t)
				return out
		return rows[last]

	func radius_at(y: float) -> float:
		return row_at(y)[1]

	func point(p: Vector2, side: float) -> Vector3:
		var s := row_at(p.y)
		var x := clampf((p.x - s[5]) / maxf(s[1], 1e-5), -0.999, 0.999)
		var reach := s[3] if side > 0.0 else -s[2]
		var q := Vector3(p.x, p.y, s[6] + reach * pow(1.0 - pow(absf(x), s[4]), 1.0 / s[4]))
		return warp.call(q) if warp.is_valid() else q


var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()
var uvs := PackedVector2Array()
var bones := PackedInt32Array() ## four a vertex, only for what bends: see HumanBody.skirt()
var weights := PackedFloat32Array()
var before_bend := PackedFloat32Array() ## see bend()
var sewn := PackedFloat32Array() ## see sew()
var sewn_norms := PackedFloat32Array()
var idx := PackedInt32Array()
## Applied to everything added; a negative X scale mirrors a left-hand part.
var base := Transform3D.IDENTITY
## What the next things are made of, kept in the alpha of their color for human.gdshader.
var stuff := COTTON
## The color that is skin whatever `stuff` says: a sleeve and the arm in it are drawn by one builder.
var bare := Color.TRANSPARENT
var sheen := Color(1.0, 0.95, 0.9) ## tone of the highlight painted on locks of hair


static func mirrored() -> MeshKit:
	var kit := MeshKit.new()
	kit.base = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	return kit


static func at(origin: Vector3, degrees := Vector3.ZERO, scale := Vector3.ONE) -> Transform3D:
	var basis := Basis.from_euler(degrees * PI / 180.0)
	return Transform3D(basis * Basis.from_scale(scale), origin)


## LODs pay off on dense curved shapes; plated ones barely simplify.
## Lets all that was made bend about a joint at height `y`: bone 0 above it, bone 2 below, and bone 1 between them, which
## turns half as much, or a joint bent to the full would pinch flat. The
## shader measures cloth on the limb as it was before bending, so that is written down too (CUSTOM0).
func bend(y: float, reach: float) -> void:
	bones.resize(verts.size() * 4)
	weights.resize(verts.size() * 4)
	bones.fill(0)
	weights.fill(0.0)
	before_bend.resize(verts.size() * 4)
	for i in verts.size():
		var up := verts[i].y - y
		var above := smoothstep(0.0, reach, up)
		var below := smoothstep(0.0, reach, -up)
		bones[i * 4 + 1] = 1
		bones[i * 4 + 2] = 2
		weights[i * 4] = above
		weights[i * 4 + 1] = 1.0 - above - below
		weights[i * 4 + 2] = below
		before_bend[i * 4] = verts[i].x
		before_bend[i * 4 + 1] = verts[i].y
		before_bend[i * 4 + 2] = verts[i].z
		before_bend[i * 4 + 3] = norms[i].y


## The shoulder of a limb: how much of the place of each vertex from `first` on is the doing of the trunk (`own`: the part
## of it in meters from the joint, and the share) and which way the cloth faces there (`faces`). human.gdshader turns that part back as far as the arm turns, so that a
## shoulder is a smooth curve from the chest to the sleeve wherever the arm is, which bones alone would crush.
func sew(first: int, own: PackedVector4Array, faces: PackedVector3Array) -> void:
	sewn.resize(verts.size() * 4)
	sewn_norms.resize(verts.size() * 3)
	for i in own.size():
		var part := base.basis * Vector3(own[i].x, own[i].y, own[i].z)
		sewn[(first + i) * 4] = part.x
		sewn[(first + i) * 4 + 1] = part.y
		sewn[(first + i) * 4 + 2] = part.z
		sewn[(first + i) * 4 + 3] = own[i].w
		var face := base.basis * faces[i]
		sewn_norms[(first + i) * 3] = face.x
		sewn_norms[(first + i) * 3 + 1] = face.y
		sewn_norms[(first + i) * 3 + 2] = face.z


## A sheet of points closed round, of `columns` each ring, cut clean where its color changes with height: `bands` are
## [from what height, color] from the lowest up. Gives the values of `along` and `faces` at every vertex it adds.
func banded(pts: PackedVector3Array, nrm: PackedVector3Array, along: PackedVector4Array, faces: PackedVector3Array, columns: int, bands: Array) -> Array:
	var out := PackedVector4Array()
	var out_faces := PackedVector3Array()
	var way := 0.0 # one side of the whole sheet is out, even where it folds under itself
	for i in pts.size() - columns:
		if i % columns < columns - 1:
			way += (pts[i + 1] - pts[i]).cross(pts[i + columns] - pts[i]).dot(nrm[i])
	way *= base.basis.determinant()
	var normal_basis := base.basis.inverse().transposed()
	for b in bands.size():
		var low: float = bands[b][0]
		var high: float = bands[b + 1][0] if b + 1 < bands.size() else INF
		var tone := _made(bands[b][1])
		var known := {}
		for i in pts.size() / columns - 1:
			for j in columns - 1:
				var a := i * columns + j
				for corner: Array in [[a, a + 1, a + columns], [a + 1, a + columns + 1, a + columns]]:
					var shape := []
					for c: int in corner:
						shape.append([pts[c], nrm[c], along[c], c, faces[c]])
					shape = _above(_above(shape, low, 1.0), -high, -1.0)
					var ids := PackedInt32Array()
					for v: Array in shape:
						if v[3] >= 0 and known.has(v[3]):
							ids.append(known[v[3]])
							continue
						if v[3] >= 0:
							known[v[3]] = verts.size()
						ids.append(verts.size())
						verts.append(base * (v[0] as Vector3))
						norms.append((normal_basis * (v[1] as Vector3)).normalized())
						cols.append(tone)
						out.append(v[2])
						out_faces.append(v[4])
					for t in range(2, ids.size()):
						idx.append_array([ids[0], ids[t], ids[t - 1]] if way > 0.0 else [ids[0], ids[t - 1], ids[t]])
	if not uvs.is_empty():
		uvs.resize(verts.size())
	return [out, out_faces]


## Another color for part of what was made since `first` (an index of `idx`): what lies on the inner side of all `planes`
## and is of the color `only` (or `also`), cut clean along them wherever the triangles run.
func dye(first: int, planes: Array[Plane], only: Color, color: Color, also := only) -> void:
	var from := _made(only)
	var from_too := _made(also)
	var to := _made(color)
	var kept := idx.slice(0, first)
	for t in range(first, idx.size(), 3):
		var tone := cols[idx[t]]
		var here := tone.is_equal_approx(from) or tone.is_equal_approx(from_too)
		if here:
			var a := verts[idx[t]]
			var b := verts[idx[t + 1]]
			var c := verts[idx[t + 2]]
			for plane in planes: # whole outside: left as it is, with whatever else its vertices carry
				if plane.distance_to(a) > -0.0001 and plane.distance_to(b) > -0.0001 and plane.distance_to(c) > -0.0001:
					here = false
					break
		if not here:
			kept.append(idx[t])
			kept.append(idx[t + 1])
			kept.append(idx[t + 2])
			continue
		var inside := [idx[t], idx[t + 1], idx[t + 2]]
		for plane in planes:
			var over := _parted(inside, plane)
			_fan(kept, _parted(inside, -plane))
			inside = over
			if inside.is_empty():
				break
		var again := []
		for v: int in inside:
			again.append(_copied(v, v, 0.0))
			cols[again[-1]] = to
		_fan(kept, again)
	idx = kept


func _fan(into: PackedInt32Array, shape: Array) -> void:
	for t in range(2, shape.size()):
		into.append_array([shape[0], shape[t - 1], shape[t]])


## The part of a flat shape, given by its vertices, on the side of a plane that its normal points away from.
func _parted(shape: Array, plane: Plane) -> Array:
	var out := []
	for i in shape.size():
		var a: int = shape[i]
		var b: int = shape[(i + 1) % shape.size()]
		var da := -plane.distance_to(verts[a])
		var db := -plane.distance_to(verts[b])
		if da >= 0.0:
			out.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			out.append(_copied(a, b, da / (da - db)))
	return out if out.size() > 2 else []


func _copied(a: int, b: int, t: float) -> int:
	verts.append(verts[a].lerp(verts[b], t))
	norms.append(norms[a].lerp(norms[b], t).normalized())
	cols.append(cols[a])
	if not uvs.is_empty():
		uvs.append(uvs[a] if a < uvs.size() else Vector2(0.01, 0.01))
	return verts.size() - 1


## What is left of a flat shape over a height, or with `way` -1 under it.
static func _above(shape: Array, y: float, way: float) -> Array:
	if is_inf(y):
		return shape
	var out := []
	for i in shape.size():
		var a: Array = shape[i]
		var b: Array = shape[(i + 1) % shape.size()]
		var da: float = a[0].y * way - y
		var db: float = b[0].y * way - y
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			var t := da / (da - db)
			out.append([a[0].lerp(b[0], t), a[1].lerp(b[1], t), a[2].lerp(b[2], t), -1, a[4].lerp(b[4], t)])
	return out


func to_mesh(lods := true) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	if uvs.size() == verts.size():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	if weights.size() == verts.size() * 4:
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
	var flags := 0
	if before_bend.size() == verts.size() * 4:
		arrays[Mesh.ARRAY_CUSTOM0] = before_bend
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if sewn.size() == verts.size() * 4:
		arrays[Mesh.ARRAY_CUSTOM1] = sewn
		arrays[Mesh.ARRAY_CUSTOM2] = sewn_norms
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
	arrays[Mesh.ARRAY_INDEX] = idx
	if not lods:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		# Only the shape, simplified across the hard edges that stop the plates themselves from losing triangles:
		# what a figure in a crowd casts with (ActorRig.cast_coarse).
		arrays[Mesh.ARRAY_COLOR] = null
		var shape := ImporterMesh.new()
		shape.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		shape.generate_lods(180.0, 25.0, [])
		mesh.shadow_mesh = shape.get_mesh()
		return mesh
	# Automatic LODs: crowds seen from afar cost a fraction of the triangles.
	var source := ImporterMesh.new()
	source.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", flags)
	source.generate_lods(60.0, 25.0, [])
	return source.get_mesh()


## Profile is (radius, height) going from the bottom, outwards, to the top.
## `bands` optionally colors each profile segment. Set `face_uv` true for front-hemisphere anime face UVs.
func lathe(profile: PackedVector2Array, color: Color, xf := Transform3D.IDENTITY, sx := 1.0, sz := 1.0,
		div := 3, bands: Array = [], segs := 20, warp := Callable(), face_uv := false) -> Surf:
	var ring := PackedVector2Array()
	var segment_of := PackedInt32Array()
	var last := profile.size() - 1
	for i in last:
		for s in div:
			var p := profile[i]
			if s > 0:
				p = profile[i].cubic_interpolate(profile[i + 1], profile[maxi(i - 1, 0)], profile[mini(i + 2, last)], float(s) / div)
			ring.append(Vector2(maxf(p.x, 0.0), p.y))
			segment_of.append(i)
	ring.append(profile[last])
	var normals := PackedVector2Array()
	for i in ring.size():
		var t := (ring[mini(i + 1, ring.size() - 1)] - ring[maxi(i - 1, 0)]).normalized()
		var n := Vector2(t.y, -t.x)
		if ring[i].x < 1e-5:
			n = Vector2(0, -1 if i == 0 else 1)
		normals.append(n)
	var start := 0
	while start < ring.size() - 1:
		var tone := _tone(bands, segment_of[start], color)
		var stop := start + 1
		while stop < ring.size() - 1 and _tone(bands, segment_of[stop], color) == tone:
			stop += 1
		var pts := PackedVector3Array()
		var nrm := PackedVector3Array()
		var pt_uvs := PackedVector2Array()
		for i in range(start, stop + 1):
			for j in segs + 1:
				var a := TAU * j / segs
				var p := Vector3(sin(a) * ring[i].x * sx, ring[i].y, cos(a) * ring[i].x * sz)
				var wp: Vector3 = warp.call(p) if warp.is_valid() else p
				pts.append(wp)
				nrm.append(Vector3(sin(a) * normals[i].x / sx, normals[i].y, cos(a) * normals[i].x / sz))
				if face_uv:
					# Monotonic seam-free frontal hemisphere UV: a = PI (-Z front) maps to u = 0.5; sides clamp into transparent margin.
					var u := clampf(0.5 + ((a - PI) / 1.30) * 0.46, 0.01, 0.99)
					var v := clampf(1.0 - (wp.y - 0.004) / 0.220, 0.01, 0.99)
					pt_uvs.append(Vector2(u, v))
		grid(pts, nrm, stop - start + 1, segs + 1, tone, xf, PackedColorArray(), pt_uvs)
		start = stop
	var surf := Surf.new()
	surf.ring = ring
	surf.sx = sx
	surf.sz = sz
	surf.xf = xf
	surf.warp = warp
	return surf


func ball(center: Vector3, radii: Vector3, color: Color, degrees := Vector3.ZERO, segs := 18) -> Surf:
	var profile := PackedVector2Array()
	var rows := maxi(segs / 2, 5)
	for i in rows + 1:
		var a := PI * i / rows
		profile.append(Vector2(sin(a), -cos(a)) * radii.y)
	profile[0].x = 0.0
	profile[rows].x = 0.0
	var was := stuff
	stuff = minf(stuff, HARD)
	var surf := lathe(profile, color, at(center, degrees), radii.x / radii.y, radii.z / radii.y, 1, [], segs)
	stuff = was
	return surf


## Rounded box; `top` scales the upper face for tapered shapes.
func rbox(center: Vector3, size: Vector3, radius: float, color: Color, degrees := Vector3.ZERO, top := Vector2.ONE) -> void:
	var half := size * 0.5
	radius = minf(radius, minf(half.x, minf(half.y, half.z)))
	var core := half - Vector3.ONE * radius
	var was := stuff
	stuff = minf(stuff, HARD)
	var steps := [-1.0, -0.4142, 0.0, 0.0, 0.4142, 1.0]
	var xf := at(center, degrees)
	for face in 6:
		var axis := face / 2
		var side := 1.0 if face % 2 == 0 else -1.0
		var pts := PackedVector3Array()
		var nrm := PackedVector3Array()
		for i in 6:
			for j in 6:
				var d := Vector3.ZERO
				d[axis] = side
				d[(axis + 1) % 3] = steps[i]
				d[(axis + 2) % 3] = steps[j]
				var s := Vector3.ZERO
				s[axis] = side
				s[(axis + 1) % 3] = -1.0 if i < 3 else 1.0
				s[(axis + 2) % 3] = -1.0 if j < 3 else 1.0
				d = d.normalized()
				var p := s * core + d * radius
				var k := (p.y + half.y) / size.y
				p.x *= lerpf(1.0, top.x, k)
				p.z *= lerpf(1.0, top.y, k)
				pts.append(p)
				nrm.append(d)
		grid(pts, nrm, 6, 6, color, xf)
	stuff = was


## Tube through control points with rounded or pointed ends. `flat` squashes it along `thin`.
func tube(points: PackedVector3Array, radii: PackedFloat32Array, color: Color, flat := 1.0,
		thin := Vector3.BACK, segs := 10, div := 4, xf := Transform3D.IDENTITY) -> void:
	var c := PackedVector3Array()
	var r := PackedFloat32Array()
	var last := points.size() - 1
	for i in last:
		for s in div:
			var t := float(s) / div
			c.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, last)], t))
			r.append(maxf(cubic_interpolate(radii[i], radii[i + 1], radii[maxi(i - 1, 0)], radii[mini(i + 2, last)], t), 0.0))
	c.append(points[last])
	r.append(radii[last])
	var head := (c[1] - c[0]).normalized()
	var tail := (c[c.size() - 1] - c[c.size() - 2]).normalized()
	if r[0] > 1e-4:
		var c0 := c[0]
		var r0 := r[0]
		for a: float in [0.45, 0.85, 1.2, PI / 2]:
			c.insert(0, c0 - head * r0 * sin(a) * flat)
			r.insert(0, r0 * cos(a) if a < 1.5 else 0.0)
	if r[r.size() - 1] > 1e-4:
		var c1 := c[c.size() - 1]
		var r1 := r[r.size() - 1]
		for a: float in [0.45, 0.85, 1.2, PI / 2]:
			c.append(c1 + tail * r1 * sin(a) * flat)
			r.append(r1 * cos(a) if a < 1.5 else 0.0)
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var up := thin
	var n := c.size()
	for i in n:
		var prev := maxi(i - 1, 0)
		var next := mini(i + 1, n - 1)
		var dir := (c[next] - c[prev]).normalized()
		if absf(up.dot(dir)) > 0.98:
			up = Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP
		up = (up - dir * up.dot(dir)).normalized()
		var side := dir.cross(up)
		var ds := c[prev].distance_to(c[next])
		var dr := r[next] - r[prev]
		for j in segs + 1:
			var a := TAU * j / segs
			pts.append(c[i] + (side * cos(a) + up * sin(a) * flat) * r[i])
			if r[i] < 1e-5:
				nrm.append(-dir if i == 0 else dir)
			else:
				nrm.append((side * cos(a) * flat + up * sin(a)).normalized() * ds - dir * dr)
	grid(pts, nrm, n, segs + 1, color, xf)


## Extruded 2D outline (XY plane) with a soft bevel; `bend` curls it toward +Z away from x = 0.
func plate(outline: PackedVector2Array, thick: float, color: Color, xf := Transform3D.IDENTITY,
		div := 3, bevel := 0.008, bend := 0.0) -> void:
	var o := PackedVector2Array()
	var count := outline.size()
	for i in count:
		for s in div:
			o.append(outline[i].cubic_interpolate(outline[(i + 1) % count], outline[(i - 1 + count) % count],
					outline[(i + 2) % count], float(s) / div))
	if Geometry2D.is_polygon_clockwise(o):
		o.reverse()
	var n := o.size()
	var out := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in n:
		var t := (o[(i + 1) % n] - o[(i - 1 + n) % n]).normalized()
		out.append(Vector2(t.y, -t.x))
		inner.append(o[i] - out[i] * bevel)
	var tris := Geometry2D.triangulate_polygon(inner)
	if tris.is_empty():
		tris = Geometry2D.triangulate_polygon(o)
	for side: float in [1.0, -1.0]:
		var pts := PackedVector3Array()
		var nrm := PackedVector3Array()
		for ring in 3:
			for i in n + 1:
				var k := i % n
				var p := o[k] if ring == 0 else o[k].lerp(inner[k], 0.35 if ring == 1 else 1.0)
				var z: float = side * thick * [0.0, 0.32, 0.5][ring]
				pts.append(Vector3(p.x, p.y, z + bend * p.x * p.x))
				nrm.append(Vector3(out[k].x, out[k].y, 0) * [1.0, 0.75, 0.25][ring] + Vector3(-2.0 * bend * p.x, 0, 1) * side * [0.0, 0.6, 1.0][ring])
		var first := verts.size()
		grid(pts, nrm, 3, n + 1, color, xf)
		var o3 := first + 2 * (n + 1)
		for i in range(0, tris.size(), 3):
			_tri(o3 + tris[i], o3 + tris[i + 1], o3 + tris[i + 2])


## One cross-section of a form with what it leaves out filled in: height, half width, reach to the front (-Z) and
## to the back, squareness (2 is an ellipse, more is boxier) and where its middle lies in x and z.
static func section(given: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0, 0.0, -1.0, -1.0, 2.0, 0.0, 0.0])
	for i in mini(given.size(), 7):
		out[i] = given[i]
	if out[2] < 0.0:
		out[2] = out[1]
	if out[3] < 0.0:
		out[3] = out[2]
	return out


## Cross-sections smoothed into the rows of a loft, and which of the given ones each row comes after.
static func loft_rows(sections: Array, div: int, segment_of: PackedInt32Array = PackedInt32Array()) -> Array[PackedFloat32Array]:
	var raw: Array[PackedFloat32Array] = []
	for given: Variant in sections:
		raw.append(given if given is PackedFloat32Array else section(given))
	var last := raw.size() - 1
	# Hermite curves over the length of the outline, so that sections set close together make a tight corner.
	var along := PackedFloat32Array([0.0])
	for i in last:
		along.append(along[i] + maxf(Vector2(raw[i + 1][0] - raw[i][0], raw[i + 1][1] - raw[i][1]).length(), 1e-5))
	var rows: Array[PackedFloat32Array] = []
	for i in last:
		var h := along[i + 1] - along[i]
		for d in div:
			var t := float(d) / div
			var row := PackedFloat32Array()
			row.resize(7)
			for c in 7:
				if d == 0:
					row[c] = raw[i][c]
					continue
				var m0 := (raw[i + 1][c] - raw[maxi(i - 1, 0)][c]) / (along[i + 1] - along[maxi(i - 1, 0)])
				var m1 := (raw[mini(i + 2, last)][c] - raw[i][c]) / (along[mini(i + 2, last)] - along[i])
				var t2 := t * t
				var t3 := t2 * t
				row[c] = (2.0 * t3 - 3.0 * t2 + 1.0) * raw[i][c] + (t3 - 2.0 * t2 + t) * m0 * h + (-2.0 * t3 + 3.0 * t2) * raw[i + 1][c] + (t3 - t2) * m1 * h
			for c: int in [1, 2, 3]:
				row[c] = maxf(row[c], 0.0)
			row[4] = maxf(row[4], 1.2)
			rows.append(row)
			segment_of.append(i)
	rows.append(raw[last])
	return rows


## Where a row of a loft reaches at angle `a`: 0 is the back (+Z), PI the front.
static func loft_point(row: PackedFloat32Array, a: float) -> Vector3:
	var sa := sin(a)
	var ca := cos(a)
	var e := 2.0 / row[4]
	return Vector3(row[5] + row[1] * signf(sa) * pow(absf(sa), e), row[0], row[6] + (row[3] if ca >= 0.0 else row[2]) * signf(ca) * pow(absf(ca), e))


## Skin of a body drawn through cross-sections, see section(). A section of no width closes an end in a point.
## `bands` colors what follows each section; `face_uv` maps the front to the face texture, see HumanFace.
func form(sections: Array, color: Color, xf := Transform3D.IDENTITY, div := 3, bands: Array = [], segs := 20,
		warp := Callable(), face_uv := Vector2.ZERO) -> LoftSurf:
	var segment_of := PackedInt32Array()
	var rows := loft_rows(sections, div, segment_of)
	var count := rows.size()
	var cols := segs + 1
	var pts := PackedVector3Array()
	for row in rows:
		for j in cols:
			var p := loft_point(row, TAU * (j % segs) / segs)
			pts.append(warp.call(p) if warp.is_valid() else p)
	var nrm := _sheet_normals(pts, count, cols, true)
	var pt_uvs := PackedVector2Array()
	if face_uv != Vector2.ZERO:
		for p in pts:
			# Flat from the front. Behind the ears it runs off into the clear margin of the picture.
			var u := 0.5 + p.x / face_uv.x
			if p.z > 0.012:
				u = 0.5 + signf(p.x) * 0.495
			pt_uvs.append(Vector2(clampf(u, 0.005, 0.995), clampf(1.0 - p.y / face_uv.y, 0.005, 0.995)))
	var start := 0
	while start < count - 1:
		var tone := _tone(bands, segment_of[start], color)
		var stop := start + 1
		while stop < count - 1 and _tone(bands, segment_of[stop], color) == tone:
			stop += 1
		grid(pts.slice(start * cols, (stop + 1) * cols), nrm.slice(start * cols, (stop + 1) * cols), stop - start + 1, cols, tone, xf,
				PackedColorArray(), pt_uvs.slice(start * cols, (stop + 1) * cols) if not pt_uvs.is_empty() else PackedVector2Array())
		start = stop
	var surf := LoftSurf.new()
	surf.rows = rows
	surf.xf = xf
	surf.warp = warp
	surf.sx = 1.0
	surf.sz = 1.0
	return surf


## Part of a loft with thickness: cloth that does not go all the way round. It covers `spread` degrees each side of
## `center` (0 is the back, 180 the front), from `spread.x` at the first section to `spread.y` at the last; or, with
## [height, meters] pairs for `spread`, as far as leaves its open edge that far from the middle of the front.
## What is painted on the surface it returns needs a lift of more than half of `thick`.
func shell(sections: Array, color: Color, center: float, spread: Variant, thick := 0.012, div := 3, bands: Array = [],
		segs := 20, warp := Callable(), xf := Transform3D.IDENTITY) -> LoftSurf:
	var segment_of := PackedInt32Array()
	var rows := loft_rows(sections, div, segment_of)
	var count := rows.size()
	var across := segs + 1
	var mid := PackedVector3Array()
	for i in count:
		var reach := reach_of(rows[i], spread, float(i) / (count - 1))
		for j in across:
			var p := loft_point(rows[i], deg_to_rad(center) + lerpf(-reach, reach, float(j) / segs))
			mid.append(warp.call(p) if warp.is_valid() else p)
	var out := _sheet_normals(mid, count, across, false)
	var half := thick * 0.5
	var loop := 2 * segs + 3
	var start := 0
	while start < count - 1:
		var tone := _tone(bands, segment_of[start], color)
		var stop := start + 1
		while stop < count - 1 and _tone(bands, segment_of[stop], color) == tone:
			stop += 1
		# Cross-section loop: outer face, then inner face back again; the first and last rows close the two hems.
		var pts := PackedVector3Array()
		var nrm := PackedVector3Array()
		var lines := 0
		for i in range(start - 1 if start == 0 else start, (stop + 2) if stop == count - 1 else stop + 1):
			var q := clampi(i, 0, count - 1)
			var hem := -1.0 if i < 0 else (1.0 if i == count else 0.0)
			var down := (mid[mini(q + 1, count - 1) * across] - mid[maxi(q - 1, 0) * across]).normalized()
			lines += 1
			for j in loop:
				var outer := j <= segs or j == loop - 1
				var c := 0 if j == loop - 1 else (j if outer else 2 * segs + 1 - j)
				var side := 1.0 if outer else -1.0
				var n := out[q * across + c]
				# Rounded at the open edges, so cloth shows its thickness instead of a razor.
				var edge := 1.0 - smoothstep(0.0, 1.5, float(mini(c, segs - c)))
				var sideways := (mid[q * across + mini(c + 1, segs)] - mid[q * across + maxi(c - 1, 0)]).normalized() * (1.0 if c * 2 > segs else -1.0)
				pts.append(mid[q * across + c] + n * half * side * (1.0 if hem == 0.0 else 0.0))
				nrm.append((n * side * (1.0 - 0.6 * edge) + sideways * 0.9 * edge + down * hem * 2.0).normalized())
		grid(pts, nrm, lines, loop, tone, xf)
		start = stop
	var surf := LoftSurf.new()
	surf.rows = rows
	surf.spread = spread
	surf.xf = xf
	surf.warp = warp
	surf.sx = 1.0
	surf.sz = 1.0
	return surf


## How far round a row a shell goes each side of the back, in radians: see shell() for `spread`. `along` is how
## far up the shell the row is, 0 to 1.
static func reach_of(row: PackedFloat32Array, spread: Variant, along: float) -> float:
	if spread is Vector2:
		return deg_to_rad(lerpf(spread.x, spread.y, along))
	var cut: Array = spread
	var x: float = cut[cut.size() - 1][1]
	for i in cut.size():
		if row[0] <= cut[i][0]:
			x = cut[i][1] if i == 0 else lerpf(cut[i - 1][1], cut[i][1], inverse_lerp(cut[i - 1][0], cut[i][0], row[0]))
			break
	return PI - asin(pow(clampf(x / maxf(row[1], 1e-5), 0.0, 1.0), row[4] * 0.5))


## Normals of a sheet of `rows` x `columns` points from its own slopes, pointing away from the middle of each row.
## `closed` sheets repeat their first column as the last.
static func _sheet_normals(pts: PackedVector3Array, rows: int, columns: int, closed: bool) -> PackedVector3Array:
	var nrm := PackedVector3Array()
	nrm.resize(pts.size())
	var middles := PackedVector3Array()
	var sizes := PackedFloat32Array()
	for i in rows:
		var c := Vector3.ZERO
		for j in columns - (1 if closed else 0):
			c += pts[i * columns + j]
		c /= float(columns - (1 if closed else 0))
		middles.append(c)
		var size := 0.0
		for j in columns:
			size = maxf(size, pts[i * columns + j].distance_to(c))
		sizes.append(size)
	var whole := Vector3.ZERO
	for c in middles:
		whole += c / float(rows)
	for i in rows:
		var up := mini(i + 1, rows - 1)
		var down := maxi(i - 1, 0)
		if closed and sizes[i] < 1e-5: # a pole: straight out of the end
			var other := up if i == 0 else down
			var away := (pts[i * columns] - middles[other]).normalized()
			for j in columns:
				nrm[i * columns + j] = away
			continue
		for j in columns:
			var right := (j + 1) % (columns - 1) if closed else mini(j + 1, columns - 1)
			var left := (j - 1 + columns - 1) % (columns - 1) if closed else maxi(j - 1, 0)
			var du := pts[i * columns + right] - pts[i * columns + left]
			var dv := pts[up * columns + j] - pts[down * columns + j]
			var n := du.cross(dv)
			if n.length_squared() < 1e-20:
				n = pts[i * columns + j] - middles[i]
			n = n.normalized()
			var radial := pts[i * columns + j] - middles[i]
			var facing := n.dot(radial)
			if absf(facing) < 0.08 * radial.length(): # a flat end looks away from the whole
				facing = n.dot(pts[i * columns + j] - whole)
			if facing < 0.0:
				n = -n
			nrm[i * columns + j] = n
	return nrm


## Fills `line` and `sizes` with a smooth curve through `points` and their `widths`, `div` steps from each to the next.
static func _smooth(points: PackedVector3Array, widths: PackedFloat32Array, div: int, line: PackedVector3Array, sizes: PackedFloat32Array) -> void:
	var last := points.size() - 1
	for i in last * div + 1:
		var a := mini(i / div, last - 1)
		var t := float(i - a * div) / div
		line.append(points[a].cubic_interpolate(points[a + 1], points[maxi(a - 1, 0)], points[mini(a + 2, last)], t))
		sizes.append(maxf(cubic_interpolate(widths[a], widths[a + 1], widths[maxi(a - 1, 0)], widths[mini(a + 2, last)], t), 0.0))
	sizes[last * div] = widths[last]


## Lock of hair as a flat blade with a ridge down its back: wide and thin, ending in a point. Its normals lean away
## from `heart`, so that a head of them takes the light as one mass. `halves` are half widths along `points`;
## `thick` is how deep it is for its width, `face` the way its broad side looks.
func strand(points: PackedVector3Array, halves: PackedFloat32Array, color: Color, thick: float, face: Vector3, div := 4,
		heart := Vector3(0, 0.15, 0.01), under := Color.TRANSPARENT, lean := 0.62) -> void:
	var c := PackedVector3Array()
	var r := PackedFloat32Array()
	_smooth(points, halves, div, c, r)
	if r[0] > 1e-4: # a blunt root is rounded off under the hair above it
		c.insert(0, c[0] - (c[1] - c[0]).normalized() * r[0] * 0.5)
		r.insert(0, 0.0)
	# Outline of the blade: sharp at both edges, a ridge outside, nearly flat inside.
	const RING: Array[Vector2] = [Vector2(1, 0), Vector2(0.72, 0.5), Vector2(0.3, 0.9), Vector2(0, 1), Vector2(-0.3, 0.9), Vector2(-0.72, 0.5),
		Vector2(-1, 0), Vector2(-0.6, -0.28), Vector2(0, -0.4), Vector2(0.6, -0.28), Vector2(1, 0)]
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var tones := PackedColorArray()
	var dark := under if under.a > 0.0 else color.darkened(0.12)
	var up := face
	for q in c.size():
		var dir := (c[mini(q + 1, c.size() - 1)] - c[maxi(q - 1, 0)]).normalized()
		up = (up - dir * up.dot(dir)).normalized()
		var side := dir.cross(up)
		var w := maxf(r[q], 0.0002)
		for i in RING.size():
			var o := RING[i]
			var p := c[q] + side * o.x * w + up * o.y * w * thick
			pts.append(p)
			var own := (side * o.x * thick + up * o.y).normalized()
			var eff_lean := lean * smoothstep(-0.04, 0.36, o.y)
			nrm.append((own * (1.0 - eff_lean) + (p - heart).normalized() * eff_lean).normalized())
			tones.append(dark if o.y < 0.0 else color)
	grid(pts, nrm, c.size(), RING.size(), color, Transform3D.IDENTITY, tones)


## Strap lying on something: a flat ribbon through `points` with its broad side turned the way of `faces`, one for
## each point, `half` wide each way and `thick` deep. Unlike tube(), which carries one direction along, it stays
## flat on a surface that turns under it.
func band(points: PackedVector3Array, faces: PackedVector3Array, half: float, thick: float, color: Color, div := 3) -> void:
	const RING: Array[Vector2] = [Vector2(1, 0), Vector2(0.93, 0.72), Vector2(0.62, 1), Vector2(-0.62, 1), Vector2(-0.93, 0.72),
		Vector2(-1, 0), Vector2(-0.93, -0.72), Vector2(-0.62, -1), Vector2(0.62, -1), Vector2(0.93, -0.72), Vector2(1, 0)]
	const TURN: Array[Vector2] = [Vector2(1, 0), Vector2(0.7, 0.7), Vector2(0, 1), Vector2(0, 1), Vector2(-0.7, 0.7),
		Vector2(-1, 0), Vector2(-0.7, -0.7), Vector2(0, -1), Vector2(0, -1), Vector2(0.7, -0.7), Vector2(1, 0)]
	var c := PackedVector3Array()
	var f := PackedVector3Array()
	var last := points.size() - 1
	for i in last * div + 1:
		var a := mini(i / div, last - 1)
		var t := float(i - a * div) / div
		c.append(points[a].cubic_interpolate(points[a + 1], points[maxi(a - 1, 0)], points[mini(a + 2, last)], t))
		f.append(faces[a].lerp(faces[a + 1], t))
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var n := c.size()
	for q in range(-1, n + 1): # one row more at each end closes it
		var i := clampi(q, 0, n - 1)
		var dir := (c[mini(i + 1, n - 1)] - c[maxi(i - 1, 0)]).normalized()
		var up := (f[i] - dir * f[i].dot(dir)).normalized()
		var side := dir.cross(up)
		for j in RING.size():
			if q != i:
				pts.append(c[i])
				nrm.append(-dir if q < 0 else dir)
			else:
				pts.append(c[i] + side * RING[j].x * half + up * RING[j].y * thick * 0.5)
				nrm.append((side * TURN[j].x + up * TURN[j].y).normalized())
	var was := stuff
	stuff = minf(stuff, HARD)
	grid(pts, nrm, n + 2, RING.size(), color, Transform3D.IDENTITY)
	stuff = was


## Ring around the local Y axis.
func torus(xf: Transform3D, big: float, small: float, color: Color, sx := 1.0, sz := 1.0, segs := 22, ripple := 0.0, waves := 0) -> void:
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	for i in segs + 1:
		var a := TAU * i / segs
		var out := Vector3(sin(a) * sx, 0, cos(a) * sz)
		for j in 9:
			var b := TAU * j / 8
			var r := small * (1.0 + ripple * sin(waves * a + b * 2.0))
			pts.append(out * big + (out.normalized() * cos(b) + Vector3.UP * sin(b)) * r)
			nrm.append(Vector3(sin(a) / sx, 0, cos(a) / sz).normalized() * cos(b) + Vector3.UP * sin(b))
	var was := stuff
	stuff = minf(stuff, HARD)
	grid(pts, nrm, segs + 1, 9, color, xf)
	stuff = was


## Projects a star-shaped outline on the front (-Z) of a surface, `lift` above it.
func decal(surf: Surf, outline: PackedVector2Array, color: Color, lift := 0.003, core := Color.TRANSPARENT, side := -1.0) -> void:
	var c := Vector2.ZERO
	for p in outline:
		c += p
	c /= outline.size()
	var n := outline.size()
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var tones := PackedColorArray()
	for ring in 4:
		for i in n + 1:
			_project(surf, c.lerp(outline[i % n], ring / 3.0), lift, side, pts, nrm)
			tones.append(color if core.a == 0.0 else core.lerp(color, clampf((ring - 0.6) / 1.8, 0.0, 1.0)))
	grid(pts, nrm, 4, n + 1, color, surf.xf, tones)


## Projects a brush stroke; width tapers to `ends` of its size at both tips.
func stroke(surf: Surf, points: PackedVector2Array, width: float, color: Color, lift := 0.004, ends := 0.3, side := -1.0) -> void:
	var line := PackedVector2Array()
	var dense := PackedVector2Array([points[0]]) # a long line would cut through a chest instead of going over it
	for p in points.slice(1):
		var from := dense[-1]
		var parts := ceili(from.distance_to(p) / 0.03)
		for i in parts:
			dense.append(from.lerp(p, float(i + 1) / parts))
	points = dense
	var last := points.size() - 1
	for i in last:
		for s in 4:
			line.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, last)], s / 4.0))
	line.append(points[last])
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	for i in line.size():
		var t := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var w := width * 0.5 * lerpf(ends, 1.0, sin(PI * i / (line.size() - 1)))
		for k: float in [-1.0, 0.0, 1.0]:
			_project(surf, line[i] + Vector2(-t.y, t.x) * w * k, lift, side, pts, nrm)
	grid(pts, nrm, line.size(), 3, color, surf.xf)


## Piping along the seam where a mask emerges from the head behind it; hides the raw intersection.
func rim(mask: Surf, head: Surf, width: float, color: Color) -> void:
	var low := mask.ring[0].y
	var high := mask.ring[mask.ring.size() - 1].y
	var wide := 0.0
	for p in mask.ring:
		wide = maxf(wide, p.x)
	var into := head.xf.affine_inverse() * mask.xf
	var line := PackedVector3Array()
	var sizes := PackedFloat32Array()
	for i in 41:
		var a := TAU * i / 40
		var reach := Vector2(cos(a) * wide * mask.sx, sin(a) * (high - low) * 0.5)
		var middle := Vector2(0, (high + low) * 0.5)
		var from := 0.0
		var to := 1.0
		for step in 14:
			var mid := (from + to) * 0.5
			var q := into * mask.point(middle + reach * mid, -1.0)
			var r := head.radius_at(q.y)
			if Vector2(q.x / head.sx, q.z / head.sz).length() > r:
				from = mid
			else:
				to = mid
		line.append(mask.xf * mask.point(middle + reach * from, -1.0))
		sizes.append(width)
	tube(line, sizes, color, 1.0, Vector3.FORWARD, 8, 1)


## Hair lock: a tube whose normals lean toward the head as a whole, so many locks shade as one mass,
## with one crisp painted highlight where it crosses the `band` heights. Down one side runs a darker strand, which
## says which way the hair falls even where a lock is seen flat on.
func lock(points: PackedVector3Array, radii: PackedFloat32Array, color: Color, flat: float, thin: Vector3, segs := 8, div := 4,
		band := Vector2(0.242, 0.258), heart := Vector3(0, 0.15, 0.01)) -> void:
	var c := PackedVector3Array()
	var r := PackedFloat32Array()
	_smooth(points, radii, div, c, r)
	# Split the lock where it enters and leaves the band.
	var i := 1
	while i < c.size():
		for edge: float in [band.x, band.y]:
			if (c[i - 1].y - edge) * (c[i].y - edge) < -1e-8:
				var t := inverse_lerp(c[i - 1].y, c[i].y, edge)
				c.insert(i, c[i - 1].lerp(c[i], t))
				r.insert(i, lerpf(r[i - 1], r[i], t))
				break
		i += 1
	var up := thin
	var light := color.lerp(sheen, 0.08)
	# Columns at both edges of the strand are doubled, so its tone starts and ends sharply at no cost in triangles.
	var strand := Vector2i(roundi(segs * 0.33), roundi(segs * 0.52))
	var columns: Array[Vector2i] = []
	for j in segs + 1:
		if j == strand.x or j == strand.y:
			columns.append(Vector2i(j, int(j == strand.y)))
			columns.append(Vector2i(j, int(j == strand.x)))
		else:
			columns.append(Vector2i(j, int(j > strand.x and j < strand.y)))
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var tones := PackedColorArray()
	var rows := 0
	for q in c.size():
		var dir := (c[mini(q + 1, c.size() - 1)] - c[maxi(q - 1, 0)]).normalized()
		up = (up - dir * up.dot(dir)).normalized()
		var side := dir.cross(up)
		var before := q > 0 and _within((c[q - 1].y + c[q].y) * 0.5, band)
		var after := q < c.size() - 1 and _within((c[q].y + c[q + 1].y) * 0.5, band)
		for lit: bool in ([before] if before == after or q == 0 or q == c.size() - 1 else [before, after]):
			if q == 0:
				lit = after
			rows += 1
			# The highlight ends in a point on every lock instead of running round the head as a ribbon.
			var sway := 0.0
			if absf(c[q].y - band.x) < 1e-5:
				sway = -0.3 * r[q]
			elif absf(c[q].y - band.y) < 1e-5:
				sway = 0.12 * r[q]
			for column in columns:
				var a := TAU * column.x / segs
				# Sculpted diamond-lens anime strand cross-section (sleeker, crisper edges than a puffy cylinder).
				var ca := cos(a)
				var sa := sin(a)
				var pinch := 1.0 - 0.18 * pow(absf(ca), 3.0)
				var ridge := 1.0 + 0.14 * pow(absf(sa), 2.0)
				var rad := maxf(r[q], 0.0002)
				var p := c[q] + (side * ca * pinch + up * sa * flat * ridge) * rad
				p += dir * signf(dir.y) * sway * (sa - 0.6) * float(sa > 0.0)
				pts.append(p)
				nrm.append(((side * ca * flat + up * sa).normalized() * 0.60 + (p - heart).normalized() * 0.68).normalized())
				tones.append((light if lit else color).darkened(0.07 * column.y))
	grid(pts, nrm, rows, columns.size(), color, Transform3D.IDENTITY, tones)


static func _within(y: float, band: Vector2) -> bool:
	return y > band.x and y < band.y


## Paints a soft darkening from `high` (untouched) down to `low`, for everything added since `from`.
func shade(from: int, low: float, high: float, tint: Color) -> void:
	for i in range(from, cols.size()):
		cols[i] *= tint.lerp(Color.WHITE, smoothstep(low, high, verts[i].y))


## Knits ribs into what was lathed since `from` with `segs` segments, between two heights: every other column is tinted.
func ribs(from: int, segs: int, low: float, high: float, tint: Color) -> void:
	for i in range(from, cols.size()):
		if (i - from) % (segs + 1) % 2 == 1 and verts[i].y > low and verts[i].y < high:
			cols[i] *= tint


## Anime 3D NPR custom face normals (ellipsoidal transfer): replaces harsh nose/cheek polygon normals
## with a clean smooth frontal ellipsoid so cel-shading creates flattering anime shadow lines across the face.
func anime_face_normals(from: int, to: int, center := Vector3(0.0, 0.130, 0.022), radii := Vector3(0.115, 0.145, 0.13), amount := 0.84) -> void:
	for i in range(from, mini(to, norms.size())):
		var p := verts[i]
		var front_w := smoothstep(0.025, -0.045, p.z)
		if front_w <= 0.001:
			continue
		var rel := (p - center) / radii
		var ideal := Vector3(rel.x * 0.78, rel.y * 0.52 + 0.12, rel.z - 0.22).normalized()
		# Relax slightly at the jaw rim and chin tip so the lower face keeps a subtle 3D anime anchor.
		var jaw_relax := 1.0 - 0.22 * smoothstep(0.055, 0.008, p.y)
		norms[i] = norms[i].lerp(ideal, amount * front_w * jaw_relax).normalized()


static func oval(center: Vector2, rx: float, ry: float, degrees := 0.0, count := 18) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in count:
		var a := TAU * i / count
		out.append(center + Vector2(cos(a) * rx, sin(a) * ry).rotated(deg_to_rad(degrees)))
	return out


static func flip(outline: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in outline:
		out.append(Vector2(-p.x, p.y))
	return out


func _project(surf: Surf, p: Vector2, lift: float, side: float, pts: PackedVector3Array, nrm: PackedVector3Array) -> void:
	const E := 0.004
	if surf is LoftSurf: # a line drawn for broad hips stays on narrow ones, instead of standing out past their edge
		var row := (surf as LoftSurf).row_at(p.y)
		p.x = clampf(p.x, row[5] - row[1] * 0.955, row[5] + row[1] * 0.955)
	var q := surf.point(p, side)
	var dx := surf.point(p + Vector2(E, 0), side) - surf.point(p - Vector2(E, 0), side)
	var dy := surf.point(p + Vector2(0, E), side) - surf.point(p - Vector2(0, E), side)
	var n := dx.cross(dy).normalized()
	if n.z * side < 0.0:
		n = -n
	pts.append(q + n * lift)
	nrm.append(n)


static func _tone(bands: Array, i: int, fallback: Color) -> Color:
	return bands[i] if i < bands.size() else fallback


## Adds a rows x columns sheet of points sharing smooth normals.
func grid(pts: PackedVector3Array, nrm: PackedVector3Array, rows: int, columns: int, color: Color,
		xf: Transform3D, tones := PackedColorArray(), pt_uvs := PackedVector2Array()) -> void:
	var full := base * xf
	var normal_basis := full.basis.inverse().transposed()
	var first := verts.size()
	var linear := _made(color)
	var use_uvs := not pt_uvs.is_empty() or not uvs.is_empty()
	if use_uvs and uvs.size() < first:
		var old_n := uvs.size()
		uvs.resize(first)
		for k in range(old_n, first):
			uvs[k] = Vector2(0.01, 0.01)
	for i in pts.size():
		verts.append(full * pts[i])
		norms.append((normal_basis * nrm[i]).normalized())
		cols.append(linear if tones.is_empty() else _made(tones[i]))
		if use_uvs:
			uvs.append(pt_uvs[i] if i < pt_uvs.size() else Vector2(0.01, 0.01))
	for i in rows - 1:
		for j in columns - 1:
			var a := first + i * columns + j
			_tri(a, a + 1, a + columns)
			_tri(a + 1, a + columns + 1, a + columns)


## A color as the mesh keeps it: linear, with what it is made of in the alpha.
func _made(tone: Color) -> Color:
	var out := tone.srgb_to_linear()
	out.a = SKIN if bare.a > 0.0 and tone == bare else stuff
	return out


## Godot front faces are clockwise; the winding follows the vertex normals.
func _tri(a: int, b: int, c: int) -> void:
	var face := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if face.length_squared() < 1e-16:
		return
	if face.dot(norms[a] + norms[b] + norms[c]) > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])
