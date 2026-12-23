class_name CityFlora
extends RefCounted
## Tree and bush meshes: lumpy crowns wrapped in small opaque leaf quads.

const LOW := Color("2f7a5c")
const MID := Color("55a84c")
const HIGH := Color("a9da5a")


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/presentation/world/foliage.gdshader")
	m.set_shader_parameter("grain", CityMaterials.grain())
	return m


## Each entry: crown mesh buffer and trunk buffer.
static func round_tree(seed_id: int, leaves := 62, low := LOW, mid := MID, high := HIGH) -> Array[CityMesh]:
	var crown := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var middle := Vector3(0, 3.9, 0)
	var blobs: Array[Vector4] = [Vector4(0, 4.5, 0, 1.55)]
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf() * 0.6
		blobs.append(Vector4(cos(a) * 1.25, 3.4 + rng.randf() * 1.0, sin(a) * 1.25, rng.randf_range(0.95, 1.3)))
	_crown(crown, blobs, middle, 2.4, leaves, rng, low, mid, high, 0.24)
	return [crown, _trunk(2.9, 0.2, rng)]


static func tall_tree(seed_id: int, leaves := 54) -> Array[CityMesh]:
	var crown := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var blobs: Array[Vector4] = []
	for i in 7:
		var u := i / 6.0
		blobs.append(Vector4(rng.randf_range(-0.6, 0.6), 2.9 + u * 3.6, rng.randf_range(-0.6, 0.6), lerpf(1.45, 0.75, u)))
	_crown(crown, blobs, Vector3(0, 4.4, 0), 3.0, leaves, rng, Color("27705f"), Color("3f9850"), Color("8ccc55"), 0.24)
	return [crown, _trunk(2.6, 0.19, rng)]


## Seaside pine: flat cloud-like pads on a leaning trunk.
static func pine(seed_id: int) -> Array[CityMesh]:
	var crown := CityMesh.new()
	var trunk := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var last := Vector3.ZERO
	for i in 5:
		var next := last + Vector3(rng.randf_range(-0.15, 0.55), 1.15, rng.randf_range(-0.3, 0.3))
		trunk.strut(last, next, 0.34 - i * 0.05, 0.34 - i * 0.05, Color("8c5a48"))
		last = next
		if i >= 1:
			var a := i * 2.4
			var c := next + Vector3(cos(a), 0.1, sin(a)) * (1.1 - i * 0.15)
			trunk.strut(next, c, 0.12, 0.12, Color("8c5a48"))
			_blob(crown, c, Vector3(1.5 - i * 0.12, 0.5, 1.3 - i * 0.1), c - Vector3(0, 1, 0), rng, Color("1f6658"), Color("6fb45a"))
			_leaves(crown, c, Vector3(1.5 - i * 0.12, 0.5, 1.3 - i * 0.1), c - Vector3(0, 1, 0), 40, 0.3, rng, Color("4b9a55"), Color("93cc66"))
	return [crown, trunk]


## Flowering crown: same build as the others, only the palette changes.
static func blossom(seed_id: int) -> Array[CityMesh]:
	return round_tree(seed_id, 62, Color("c4678c"), Color("f09aae"), Color("ffc6cb"))


static func bush(seed_id: int) -> CityMesh:
	var k := CityMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var blobs: Array[Vector4] = [Vector4(0, 0.45, 0, 0.6), Vector4(0.5, 0.32, 0.1, 0.45), Vector4(-0.45, 0.34, -0.1, 0.45)]
	_crown(k, blobs, Vector3(0, 0.1, 0), 0.9, 26, rng, LOW, MID, HIGH, 0.2)
	return k


static func tuft() -> CityMesh:
	var k := CityMesh.new()
	for i in 7:
		var a := i * 2.4
		var r := 0.05 + i * 0.03
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.045
		var tip := p * 2.6 + Vector3(0, 0.3 + (i % 3) * 0.1, 0)
		k.quad2(p - side, p + side, tip, tip, Color("4f9a48"), Color("b7e06a"))
		for n in range(k.normals.size() - 4, k.normals.size()):
			k.normals[n] = Vector3.UP
	return k


static func _crown(k: CityMesh, blobs: Array[Vector4], middle: Vector3, radius: float, leaves: int, rng: RandomNumberGenerator, low: Color, mid: Color, high: Color, size := 0.36) -> void:
	for b in blobs:
		var c := Vector3(b.x, b.y, b.z)
		var tone := clampf((b.y - middle.y) / radius * 0.5 + 0.5, 0, 1)
		_blob(k, c, Vector3.ONE * b.w, middle, rng, low.lerp(mid, tone * 0.7), mid.lerp(high, tone * 0.8), leaves > 10)
		_leaves(k, c, Vector3.ONE * b.w, middle, leaves, size, rng, mid.lerp(low, 0.35 - tone * 0.3), high)


static func _blob(k: CityMesh, c: Vector3, size: Vector3, middle: Vector3, rng: RandomNumberGenerator, low: Color, high: Color, smooth := true) -> void:
	var sides := 11 if smooth else 7
	var rings := 7 if smooth else 4
	var bumps := PackedFloat32Array()
	for i in (sides + 1) * (rings + 1):
		bumps.append(rng.randf_range(0.95, 1.04))
	for r in rings:
		for i in sides:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			var col: Array[Color] = []
			for q: Vector2i in [Vector2i(i + 1, r), Vector2i(i, r), Vector2i(i, r + 1), Vector2i(i + 1, r + 1)]:
				var lat := PI * (float(q.y) / rings - 0.5)
				var lon := TAU * q.x / sides
				var d := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
				var at := c + d * size * bumps[(q.x % sides) + q.y * sides]
				p.append(at)
				n.append((d * 0.65 + (at - middle).normalized() * 0.55).normalized())
				col.append(low.lerp(high, d.y * 0.5 + 0.5))
			k.quad_n(p, n, col)


static func _leaves(k: CityMesh, c: Vector3, size: Vector3, middle: Vector3, count: int, leaf: float, rng: RandomNumberGenerator, low: Color, high: Color) -> void:
	for i in count:
		var d := Vector3(rng.randfn(), rng.randfn() + 0.25, rng.randfn()).normalized()
		var at := c + d * size * rng.randf_range(0.94, 1.07)
		var a := d.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
		var b := (d.cross(a) + d * rng.randf_range(-0.2, 0.15)).normalized()
		var s := leaf * rng.randf_range(0.7, 1.2)
		var n := (d * 0.6 + (at - middle).normalized() * 0.6).normalized()
		var col := low.lerp(high, clampf(d.y * 0.5 + 0.5 + rng.randf_range(-0.2, 0.2), 0, 1))
		k.quad_n([at - a * s * 0.45, at - b * s * 0.8, at + a * s * 0.45, at + b * s * 0.8], [n, n, n, n], [col, col, col, col])


static func _trunk(h: float, r: float, rng: RandomNumberGenerator) -> CityMesh:
	var k := CityMesh.new()
	var brown := Color("8a6350")
	k.cylinder(Transform3D.IDENTITY, r * 1.5, r, 0.5, 7, CityMesh.shade(brown, -0.25), false, brown)
	k.cylinder(Transform3D(Basis(), Vector3(0, 0.5, 0)), r, r * 0.8, h, 7, brown, false, CityMesh.shade(brown, -0.2))
	for i in 3:
		var a := TAU * i / 3.0 + rng.randf()
		k.strut(Vector3(0, h * 0.75, 0), Vector3(cos(a) * 1.0, h + 0.7, sin(a) * 1.0), 0.13, 0.13, brown)
	return k
