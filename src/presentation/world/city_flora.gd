class_name CityFlora
extends RefCounted
## Trees, hedges and ivy: dark cores wrapped in cards of leaves, one flat tone per clump.

const GREENS: Array[Color] = [Color("3f7446"), Color("568f49"), Color("76a950")]
const DEEP: Array[Color] = [Color("35684a"), Color("477f4b"), Color("639a50")]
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
	var blobs: Array[Vector4] = []
	for i in 5:
		var next := last + Vector3(rng.randf_range(-0.15, 0.55), 1.15, rng.randf_range(-0.3, 0.3))
		trunk.strut(last, next, 0.34 - i * 0.05, 0.34 - i * 0.05, Color("75584a"))
		last = next
		if i >= 1:
			var a := i * 2.4
			var c := next + Vector3(cos(a), 0.1, sin(a)) * (1.1 - i * 0.15)
			trunk.strut(next, c, 0.12, 0.12, Color("75584a"))
			blobs.append(Vector4(c.x, c.y, c.z, 1.35 - i * 0.12))
	_crown(crown, blobs, Vector3(0.4, 2.6, 0), 12, rng, DEEP, 0.45)
	return [crown, trunk]


static func blossom(seed_id: int) -> Array[CityMesh]:
	return round_tree(seed_id, 15, PETALS)


static func bush(seed_id: int) -> CityMesh:
	var k := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var blobs: Array[Vector4] = [Vector4(0, 0.42, 0, 0.5), Vector4(0.5, 0.28, 0.1, 0.38), Vector4(-0.45, 0.3, -0.1, 0.38)]
	_crown(k, blobs, Vector3(0, 0.05, 0), 12, rng, GREENS)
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


static func tuft() -> CityMesh:
	var k := CityMesh.new()
	for i in 7:
		var a := i * 2.4
		var r := 0.05 + i * 0.03
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.045
		var tip := p * 2.6 + Vector3(0, 0.3 + (i % 3) * 0.1, 0)
		k.quad2(p - side, p + side, tip, tip, Color("4a7f48"), Color("93b862"))
		for n in range(k.normals.size() - 4, k.normals.size()):
			k.normals[n] = Vector3.UP
	return k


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
		_core(k, c, size * 0.8, middle, CityMesh.shade(tones[maxi(step - 1, 0)], -0.12))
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


static func _trunk(h: float, r: float, rng: RandomNumberGenerator) -> CityMesh:
	var k := CityMesh.new()
	var brown := Color("6f594c")
	k.cylinder(Transform3D.IDENTITY, r * 1.5, r, 0.5, 7, CityMesh.shade(brown, -0.2), false, brown)
	k.cylinder(Transform3D(Basis(), Vector3(0, 0.5, 0)), r, r * 0.75, h, 7, brown, false, CityMesh.shade(brown, -0.15))
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf()
		k.strut(Vector3(0, h * (0.68 + i * 0.07), 0), Vector3(cos(a) * 1.2, h + 0.7, sin(a) * 1.2), 0.12, 0.12, brown)
	return k
