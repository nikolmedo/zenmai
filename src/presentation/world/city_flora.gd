class_name CityFlora
extends RefCounted
## Trees, hedges and ivy: dark cores wrapped in cards of leaves, one flat tone per clump.

const GREENS: Array[Color] = [Color("3f7446"), Color("568f49"), Color("76a950")]
const DEEP: Array[Color] = [Color("35684a"), Color("477f4b"), Color("639a50")]
## Bark from its furrows to the ridges that hands and weather have rubbed pale.
const BARK: Array[Color] = [Color("453a38"), Color("625149"), Color("7f6b60"), Color("9d8a78")]
const PETALS: Array[Color] = [Color("c98098"), Color("e3a3b2"), Color("f3c6cc")]


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/presentation/world/foliage.gdshader")
	m.set_shader_parameter("grain", CityMaterials.grain())
	m.set_shader_parameter("leaves", CityMaterials.leaves())
	return m


## Each entry: crown mesh buffer and trunk buffer.
static func round_tree(seed_id: int, cards := 15, tones := GREENS) -> Array[CityMesh]:
	var crown := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var blobs: Array[Vector4] = [Vector4(0.1, 5.5, 0, 1.05), Vector4(0, 4.4, 0, 1.4)]
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf() * 0.5
		blobs.append(Vector4(cos(a) * 1.55, 3.7 + rng.randf() * 0.5, sin(a) * 1.55, rng.randf_range(0.85, 1.1)))
	for i in 3:
		var a := TAU * i / 3.0 + rng.randf()
		blobs.append(Vector4(cos(a) * 0.95, 4.95 + rng.randf() * 0.3, sin(a) * 0.95, rng.randf_range(0.75, 0.95)))
	_crown(crown, blobs, Vector3(0, 4.3, 0), cards, rng, tones)
	return [crown, _trunk(2.9, 0.18, rng)]


static func tall_tree(seed_id: int, cards := 14) -> Array[CityMesh]:
	var crown := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var blobs: Array[Vector4] = []
	for i in 9:
		var u := i / 8.0
		var a := i * 2.4
		var out := lerpf(0.85, 0.15, u)
		blobs.append(Vector4(cos(a) * out, 2.8 + u * 4.0, sin(a) * out, lerpf(1.15, 0.7, u)))
	_crown(crown, blobs, Vector3(0, 4.4, 0), cards, rng, DEEP)
	return [crown, _trunk(2.6, 0.17, rng)]


## Seaside pine: flat pads on a leaning trunk.
static func pine(seed_id: int) -> Array[CityMesh]:
	var crown := CityMesh.new()
	var trunk := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var last := Vector3.ZERO
	var bends := PackedVector3Array([last])
	var blobs: Array[Vector4] = []
	for i in 5:
		var next := last + Vector3(rng.randf_range(-0.15, 0.55), 1.15, rng.randf_range(-0.3, 0.3))
		bends.append(next)
		last = next
		if i >= 1:
			var a := i * 2.4
			var c := next + Vector3(cos(a), 0.1, sin(a)) * (1.1 - i * 0.15)
			_limb(trunk, PackedVector3Array([next, c]), PackedFloat32Array([0.08, 0.045]), 6, BARK[1])
			blobs.append(Vector4(c.x, c.y, c.z, 1.35 - i * 0.12))
	# The bends are rounded off, and the foot flares into its roots.
	var line := PackedVector3Array()
	var thick := PackedFloat32Array()
	for i in 11:
		var n := mini(i / 2, 4)
		var u := i * 0.5 - n
		line.append(bends[n].cubic_interpolate(bends[n + 1], bends[maxi(n - 1, 0)], bends[mini(n + 2, 5)], u))
		thick.append(0.2 - i * 0.0125 + (0.07 if i == 0 else 0.0))
	_bark(trunk, line, thick, 7, seed_id)
	_crown(crown, blobs, Vector3(0.4, 2.6, 0), 14, rng, DEEP, 0.45)
	return [crown, trunk]


static func blossom(seed_id: int) -> Array[CityMesh]:
	return round_tree(seed_id, 15, PETALS)


static func bush(seed_id: int) -> CityMesh:
	var k := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var blobs: Array[Vector4] = [Vector4(0, 0.42, 0, 0.5), Vector4(0.5, 0.28, 0.1, 0.38), Vector4(-0.45, 0.3, -0.1, 0.38)]
	_crown(k, blobs, Vector3(0, 0.05, 0), 15, rng, GREENS)
	return k


## Clipped hedge that fills a raised bed 2.2 x 0.7 m.
static func hedge(seed_id: int) -> CityMesh:
	var k := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var blobs: Array[Vector4] = []
	for i in 6:
		blobs.append(Vector4(-0.9 + i * 0.36, 0.66 + (i % 2) * 0.06, rng.randf_range(-0.08, 0.08), 0.36))
	_crown(k, blobs, Vector3(0, 0.3, 0), 10, rng, GREENS)
	return k


## Curtain of ivy hanging from y = 0, facing +Z.
static func ivy(seed_id: int) -> CityMesh:
	var k := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	for i in 26:
		var x := rng.randf_range(-1.1, 1.1)
		var drop := rng.randf() * (1.35 - absf(x) * 0.5)
		var s := rng.randf_range(0.34, 0.5)
		_card(k, Vector3(x, 0.12 - drop, 0.1 + rng.randf() * 0.12), Vector3(rng.randf_range(-0.3, 0.3), 0.25, 1).normalized(), Vector3(0, 0.5, 1).normalized(), s, rng.randf() * TAU, CityMesh.shade(GREENS[clampi(int(2.2 - drop * 1.8), 0, 2)], -0.12))
	return k


## Heights of the climbing plants, from the ground to the highest shoot.
const CREEPERS: Array[float] = [2.3, 3.0, 3.7, 4.4, 5.2, 6.0]


## Creeper that climbs a wall from a root on the ground: runners fan out and stop where they like, so the edge is
## ragged; the foot is bare stem. It hangs from y = 0 down to its root at -`high`, facing +Z: wind moves what is
## above the origin, and this clings to its wall.
static func creeper(seed_id: int, high: float) -> CityMesh:
	var k := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var bark := Color("6b5648")
	var lean := rng.randf_range(-0.35, 0.35)
	var runners := 6
	for i in runners:
		var fan := (i - (runners - 1) * 0.5) / runners * 2.0
		var p := Vector2(fan * 0.22, 0.0)
		var reach := high * (1.0 if i == seed_id % runners else rng.randf_range(0.45, 0.92))
		var bend := rng.randf() * TAU
		while p.y < reach - 0.01: # points are single precision, so an exact end is never met
			var up := p.y / high
			var step := Vector2(fan * 0.3 * (1.0 - up * 0.7) + lean * 0.12 + sin(p.y * 2.3 + bend) * 0.13, rng.randf_range(0.3, 0.42))
			var q := p + step
			q.x = clampf(q.x, -0.8, 0.8)
			q.y = minf(q.y, reach)
			var thick := lerpf(0.045, 0.014, up)
			var across := (q - p).orthogonal().normalized() * thick
			var stem: Array[Vector3] = []
			for c: Vector2 in [p + across, p - across, q - across, q + across]:
				stem.append(Vector3(c.x, c.y - high, 0.045))
			if (stem[1] - stem[0]).cross(stem[3] - stem[0]).z < 0.0:
				stem.reverse()
			k.quad_n(stem, [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK], [bark, bark, bark, bark])
			# Few leaves by the root, most in the middle, single ones at the tip of each shoot.
			var tip := p.y / reach
			var leaves := 1 if p.y < 0.5 or tip > 0.85 else 3
			for n in leaves:
				var at := p.lerp(q, rng.randf()) + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.12, 0.16)) * (1.4 - tip)
				at.y = maxf(at.y, 0.16)
				var half := rng.randf_range(0.2, 0.33) * (1.0 - tip * 0.35)
				var tone := clampi(int(up * 2.0 + rng.randf() * 1.3), 0, 2)
				_card(k, Vector3(clampf(at.x, -0.88, 0.88), minf(at.y, high - half * 1.4) - high, rng.randf_range(0.08, 0.2)), Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.0, 0.4), 1).normalized(),
					Vector3(0, 0.5, 1).normalized(), half, rng.randf() * TAU, CityMesh.shade(GREENS[tone], -0.12))
			p = q
	return k


## Clump of fine blades, low and full: dressing sets it down at up to nearly twice this size.
static func tuft() -> CityMesh:
	var k := CityMesh.new()
	for i in 13:
		var a := i * 2.4
		var r := 0.02 + i * 0.011
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var side := Vector3(-sin(a + i), 0, cos(a + i)) * 0.016
		var tip := p * 2.0 + Vector3(0, 0.18 - i * 0.006 + (i % 3) * 0.025, 0)
		k.quad2(p - side, p + side, tip, tip, Color("4a7f48"), Color("8db45f"))
		for n in range(k.normals.size() - 4, k.normals.size()):
			k.normals[n] = Vector3.UP
			k.sizes[n] = Vector2.ZERO # no middle to draw in to, see foliage.gdshader
	return k


## Blades of a lawn for the ground's own mesh: same paint and same light as the grass they grow from.
static func blades(k: CityMesh, at: Vector3, count: int, high: float, turn: float, root: Color, tip: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.GRASS
	var up: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
	for i in count:
		var a := turn + i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var p := at + out * (0.015 + 0.02 * i)
		var side := Vector3(-sin(a * 1.7), 0, cos(a * 1.7)) * 0.02
		var end := p + out * high * 0.45 + Vector3(0, high * (1.0 - 0.13 * (i % 4)), 0)
		# Folded flat: one half of the quad is the front of the blade, the other its back.
		k.quad_n([p - side, p + side, end, p + side], up, [root, root, tip, root])
	k.kind = was


static func _crown(k: CityMesh, blobs: Array[Vector4], middle: Vector3, cards: int, rng: RandomNumberGenerator, tones: Array[Color], flat := 1.0) -> void:
	var low := INF
	var high := -INF
	for b in blobs:
		low = minf(low, b.y)
		high = maxf(high, b.y)
	for b in blobs:
		var c := Vector3(b.x, b.y, b.z)
		var step := clampi(int((b.y - low) / maxf(high - low, 0.01) * 2.99), 0, 2)
		var size := Vector3(b.w, b.w * flat, b.w)
		_core(k, c, size * (0.8 if flat == 1.0 else 0.68), middle, CityMesh.shade(tones[maxi(step - 1, 0)], -0.12))
		for i in cards:
			# Even spread over the clump; faces buried in the crown are skipped.
			var y := 1.0 - 2.0 * (i + 0.5) / cards
			var a := i * 2.39996 + b.w * 7.0
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			if d.dot(c - middle) < -0.35 * b.w:
				continue
			var tilt := (d + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.28).normalized()
			var n := (d * 0.8 + (c + d * b.w - middle).normalized() * 0.4).normalized()
			_card(k, c + d * size * 0.86, tilt, n, b.w * rng.randf_range(0.56, 0.7), rng.randf() * TAU, tones[clampi(step + (1 if d.y > 0.55 else (-1 if d.y < -0.3 else 0)), 0, 2)])


static func _card(k: CityMesh, at: Vector3, face: Vector3, light: Vector3, half: float, roll: float, col: Color) -> void:
	var x := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized().rotated(face, roll) * half
	var y := face.cross(x)
	k.quad_n([at - x - y, at + x - y, at + x + y, at - x + y], [light, light, light, light], [col, col, col, col], Vector2.ONE)
	_gather(k, at)


static func _core(k: CityMesh, c: Vector3, size: Vector3, middle: Vector3, col: Color) -> void:
	var sides := 7
	var rings := 4
	for r in rings:
		for i in sides:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			for q: Vector2i in [Vector2i(i + 1, r), Vector2i(i, r), Vector2i(i, r + 1), Vector2i(i + 1, r + 1)]:
				var lat := PI * (float(q.y) / rings - 0.5)
				var lon := TAU * q.x / sides
				var d := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
				p.append(c + d * size)
				n.append((d * 0.7 + (c + d * size - middle).normalized() * 0.5).normalized())
			k.quad_n(p, n, [col, col, col, col])
			_gather(k, c)


## Ties the last face to the middle it draws in to when the eye comes close, see foliage.gdshader.
static func _gather(k: CityMesh, middle: Vector3) -> void:
	for i in range(k.verts.size() - 4, k.verts.size()):
		var way := middle - k.verts[i]
		k.sizes[i].y = way.length()
		way = way.normalized()
		while k.tangents.size() < i * 4:
			k.tangents.append_array([1.0, 0.0, 0.0, 1.0])
		k.tangents.append_array([way.x, way.y, way.z, 1.0])


## Round limb through `line`, one ring for each point, so no joint shows between its lengths.
static func _limb(k: CityMesh, line: PackedVector3Array, thick: PackedFloat32Array, sides: int, col: Color) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in line.size():
		var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var x := along.cross(Vector3.UP if absf(along.y) < 0.6 else Vector3.BACK).normalized()
		var z := x.cross(along)
		var ring := PackedVector3Array()
		for s in sides:
			ring.append(x * cos(TAU * s / sides) + z * sin(TAU * s / sides))
		rings.append(ring)
	for i in line.size() - 1:
		for s in sides:
			var t := (s + 1) % sides
			var n: Array[Vector3] = [rings[i][t], rings[i][s], rings[i + 1][s], rings[i + 1][t]]
			k.quad_n([line[i] + n[0] * thick[i], line[i] + n[1] * thick[i], line[i + 1] + n[2] * thick[i + 1], line[i + 1] + n[3] * thick[i + 1]], n, [col, col, col, col])


## Trunk in long plates of bark, each in one flat tone, with dark furrows that wander between them and close here and there.
static func _bark(k: CityMesh, line: PackedVector3Array, thick: PackedFloat32Array, plates: int, seed_id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var was := k.kind
	k.kind = CityMesh.PAINT
	# Two edges for every furrow on every ring, as angles around the trunk.
	var edges: Array[PackedFloat32Array] = []
	for i in line.size():
		var ring := PackedFloat32Array()
		for s in plates:
			var middle := TAU * (s + rng.randf_range(-0.17, 0.17)) / plates
			var half := TAU / plates * (rng.randf_range(0.09, 0.17) if rng.randf() < 0.8 else 0.012)
			ring.append_array([middle - half, middle + half])
		edges.append(ring)
	var tones := PackedInt32Array()
	for s in plates:
		tones.append(1 + rng.randi() % 2)
	for i in line.size() - 1:
		for s in plates:
			# A plate keeps its tone over a few lengths, then breaks off.
			if rng.randf() < 0.5:
				tones[s] = 3 if rng.randf() < 0.28 else 1 + rng.randi() % 2
			for part in 2:
				var from := s * 2 + part
				var to := (from + 1) % (plates * 2)
				var n: Array[Vector3] = []
				var p: Array[Vector3] = []
				for c: Vector2i in [Vector2i(to, i), Vector2i(from, i), Vector2i(from, i + 1), Vector2i(to, i + 1)]:
					var along := (line[mini(c.y + 1, line.size() - 1)] - line[maxi(c.y - 1, 0)]).normalized()
					var x := along.cross(Vector3.BACK).normalized()
					var a := edges[c.y][c.x]
					var out := x * cos(a) + x.cross(along) * sin(a)
					n.append(out)
					p.append(line[c.y] + out * thick[c.y])
				var col := BARK[0 if part == 0 else tones[s]]
				k.quad_n(p, n, [col, col, col, col])
	k.kind = was


static func _trunk(h: float, r: float, rng: RandomNumberGenerator) -> CityMesh:
	var k := CityMesh.new()
	var line := PackedVector3Array()
	var thick := PackedFloat32Array()
	for step: Vector2 in [Vector2(0.0, 1.65), Vector2(0.16, 1.25), Vector2(0.5, 1.02), Vector2(1.0, 0.96), Vector2(1.55, 0.9), Vector2(2.15, 0.84), Vector2(h + 0.5, 0.75)]:
		line.append(Vector3(0, step.x, 0))
		thick.append(r * step.y)
	_bark(k, line, thick, 7, int(h * 100.0))
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf()
		k.strut(Vector3(0, h * (0.68 + i * 0.07), 0), Vector3(cos(a) * 1.2, h + 0.7, sin(a) * 1.2), 0.12, 0.12, BARK[1])
	# Stub of a sawn branch, its cut face pale.
	var stub := Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0, 1.32, r * 0.7))
	k.cylinder(stub, 0.062, 0.05, 0.15, 6, BARK[1], false)
	k.cylinder(stub.translated_local(Vector3(0, 0.15, 0)), 0.05, 0.0, 0.004, 6, Color("b3a48f"), false)
	return k
