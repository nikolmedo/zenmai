class_name CityFlora
extends RefCounted
## Trees, hedges and ivy: dark cores wrapped in cards of leaves, one flat tone per clump.

const GREENS: Array[Color] = [Color("3f7446"), Color("568f49"), Color("76a950")]
const DEEP: Array[Color] = [Color("35684a"), Color("477f4b"), Color("639a50")]
## Bark of each kind of tree from its furrows to the ridges that hands and weather have rubbed pale. The hues keep
## clear of the browns that CityMesh turns into planks.
const BARK: Array[Color] = [Color("3d3331"), Color("625149"), Color("7f6b60"), Color("a4917f")]
const CEDAR: Array[Color] = [Color("42302f"), Color("6d4a42"), Color("84594d"), Color("a87f70")]
const PINE: Array[Color] = [Color("372b2d"), Color("66504b"), Color("7f6259"), Color("a98778")]
const CHERRY: Array[Color] = [Color("40303a"), Color("5f484d"), Color("77595c"), Color("b7a297")]
const MOSS: Array[Color] = [Color("566b41"), Color("738750")]
const PETALS: Array[Color] = [Color("c98098"), Color("e3a3b2"), Color("f3c6cc")]


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/presentation/world/foliage.gdshader")
	m.set_shader_parameter("grain", CityMaterials.grain())
	m.set_shader_parameter("leaves", CityMaterials.leaves())
	CityMaterials.track_foliage(m)
	return m


## Each entry: crown mesh buffer and trunk buffer.
static func round_tree(seed_id: int, cards := 15, tones := GREENS, bark := BARK) -> Array[CityMesh]:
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
	return [crown, _trunk(2.9, 0.18, rng, bark, seed_id)]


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
	return [crown, _trunk(2.6, 0.17, rng, CEDAR, seed_id)]


## Seaside pine: flat pads on a leaning trunk with smooth organic procedural bark.
static func pine(seed_id: int) -> Array[CityMesh]:
	var crown := CityMesh.new()
	var trunk := CityMesh.new()
	trunk.kind = CityMesh.BARK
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
			_organic_limb(trunk, PackedVector3Array([next, c]), PackedFloat32Array([0.085, 0.045]), 8, PINE[1], PINE[2], seed_id + i * 7, false)
			blobs.append(Vector4(c.x, c.y, c.z, 1.35 - i * 0.12))
	# Smoothly interpolated curved pine trunk with flared root buttresses and warm reddish upper bark.
	var line := PackedVector3Array()
	var thick := PackedFloat32Array()
	for i in 15:
		var u_total := i / 14.0 * 5.0
		var n := mini(int(u_total), 4)
		var u := u_total - n
		line.append(bends[n].cubic_interpolate(bends[n + 1], bends[maxi(n - 1, 0)], bends[mini(n + 2, 5)], u))
		var flare := 0.08 * pow(maxf(1.0 - u_total / 0.9, 0.0), 2.0)
		thick.append(0.205 - u_total * 0.025 + flare)
	_organic_limb(trunk, line, thick, 14, PINE[1], PINE[2].lerp(Color("ae6f5e"), 0.45), seed_id, true)
	_crown(crown, blobs, Vector3(0.4, 2.6, 0), 20, rng, DEEP, 0.45)
	return [crown, trunk]


static func blossom(seed_id: int) -> Array[CityMesh]:
	return round_tree(seed_id, 15, PETALS, CHERRY)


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


static var _sprigs := {}


## Clump of `n` bent leaves one metre in reach, kept so that every pot and window box stamps the same few; `bloom` 0 to 3
## picks the flowers, more means none.
static func sprig(n: int, bloom: int) -> CityMesh:
	var key := Vector2i(n, mini(bloom, 4))
	if _sprigs.has(key):
		return _sprigs[key]
	var tints: Array[Color] = [Color("ff7f8f"), Color("ffc94a"), Color("fff3f0"), Color("b98be0")]
	var k := CityMesh.new()
	for i in n:
		var a := i * 2.399
		var u := float(i) / n
		var d := Vector3(cos(a) * lerpf(0.35, 1.0, 1.0 - u), lerpf(0.55, 1.5, u), sin(a) * lerpf(0.35, 1.0, 1.0 - u)).normalized()
		var root := Vector3(cos(a), 0, sin(a)) * 0.25
		var c := Color("2f7f4c").lerp(Color("62b04c"), fmod(i * 0.37, 1.0))
		k.leaf(root, d, 1.0 + 0.35 * fmod(i * 0.61, 1.0), 0.48, c, c.lerp(Color("c4e86a"), 0.55))
		if bloom < 4 and i % 3 == 1:
			k.flower(root + d * 1.08, 0.3, tints[bloom] if i % 2 else tints[bloom].lerp(Color.WHITE, 0.35), root, i * 0.9)
	_sprigs[key] = k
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
		# Keep the inner core tucked neatly behind leaf cards so faceted polygons never poke out naked.
		_core(k, c, size * (0.64 if flat == 1.0 else 0.44), middle, CityMesh.shade(tones[maxi(step - 1, 0)], -0.18))
		for i in cards:
			# Even spread over the clump; on flat pine pads keep underside cards so eye-level views see full needles.
			var y := 1.0 - 2.0 * (i + 0.5) / cards
			var a := i * 2.39996 + b.w * 7.0
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			if flat >= 0.7 and d.dot(c - middle) < -0.35 * b.w:
				continue
			var tilt := (d + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.28).normalized()
			var n := (d * 0.8 + (c + d * b.w - middle).normalized() * 0.4).normalized()
			var reach := 0.82 if flat >= 0.7 else 0.74
			var half_scale := rng.randf_range(0.58, 0.74) if flat >= 0.7 else rng.randf_range(0.54, 0.70)
			_card(k, c + d * size * reach, tilt, n, b.w * half_scale, rng.randf() * TAU, tones[clampi(step + (1 if d.y > 0.55 else (-1 if d.y < -0.3 else 0)), 0, 2)])


static func _card(k: CityMesh, at: Vector3, face: Vector3, light: Vector3, half: float, roll: float, col: Color) -> void:
	var x := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized().rotated(face, roll) * half
	var y := face.cross(x)
	k.quad_n([at - x - y, at + x - y, at + x + y, at - x + y], [light, light, light, light], [col, col, col, col], Vector2.ONE)
	_gather(k, at)


static func _core(k: CityMesh, c: Vector3, size: Vector3, middle: Vector3, col: Color) -> void:
	var sides := 10
	var rings := 6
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


## The wood under the bark: thin enough that no flat plate laid over it is pierced by one of its edges.
static func _within(thick: PackedFloat32Array) -> PackedFloat32Array:
	var out := thick.duplicate()
	for i in out.size():
		out[i] *= 0.93
	return out


## Lengths along `line` at which its points stand.
static func _marks(line: PackedVector3Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		out.append(out[i - 1] + line[i].distance_to(line[i - 1]))
	return out


## Lays one flat piece of bark on a limb. Its corners are (angle, length along the limb, share of the limb's girth
## it stands at), in the order lower far, lower near, upper near, upper far, with `far` the larger angle.
static func _lay(k: CityMesh, line: PackedVector3Array, thick: PackedFloat32Array, marks: PackedFloat32Array, corners: Array[Vector3], low: Color, high: Color) -> void:
	var p: Array[Vector3] = []
	var n: Array[Vector3] = []
	for c in corners:
		var i := clampi(marks.bsearch(c.y) - 1, 0, line.size() - 2)
		var u := clampf((c.y - marks[i]) / (marks[i + 1] - marks[i]), 0.0, 1.0)
		var below := (line[i + 1] - line[maxi(i - 1, 0)]).normalized()
		var above := (line[mini(i + 2, line.size() - 1)] - line[i]).normalized()
		var along := below.lerp(above, u).normalized()
		var x := along.cross(Vector3.BACK).normalized()
		var out := x * cos(c.x) + x.cross(along) * sin(c.x)
		n.append(out)
		p.append(line[i].lerp(line[i + 1], u) + out * (lerpf(thick[i], thick[i + 1], u) * c.z))
	k.quad_n(p, n, [low, low, high, high])


## Paint of a piece of bark at `s` metres up and `a` round the trunk. Splashes darken the foot to an uneven height,
## moss climbs the side at angle 0, and the side across from it is rubbed pale where shoulders and hands reach.
static func _weather(tones: Array[Color], tone: int, a: float, s: float, luck: float) -> Color:
	var c := tones[tone]
	if s > 0.5 + luck * 0.4 and s < 1.7 + luck * 0.5 and cos(a) < -0.45:
		c = c.lerp(tones[3], 0.55)
	if cos(a) > 0.35 and s < 0.5 + luck * 1.5:
		c = c.lerp(MOSS[tone % 2], 0.75)
	return c.lerp(tones[0], 0.62 * (1.0 - smoothstep(0.05, 0.45 + luck * 0.5, s)))


## Girth at which the sides of a ridge pass into the wood, see `_within`.
const SUNK := 0.88


## Upright ridges in `columns` round a limb, broken at uneven heights: `reach` holds the shortest and the longest
## piece. Each is a roof of two slopes, one of them lit, whose eaves sink into the dark wood that shows between them.
static func _ridges(k: CityMesh, line: PackedVector3Array, thick: PackedFloat32Array, tones: Array[Color], columns: int, reach: Vector2, top: float, dice: RandomNumberGenerator, weathered := true) -> void:
	var marks := _marks(line)
	top = minf(top, marks[-1])
	var pitch := TAU / columns
	for c in columns:
		var s := -dice.randf() * reach.x * 0.5
		while s < top - 0.05:
			# Out of sight among the leaves the pieces run longer.
			var end := s + dice.randf_range(reach.x, reach.y) * (1.0 if s < 2.0 else 1.8)
			# Short pieces follow the flare of the foot, which a long one would bridge.
			if s < 0.4 and weathered:
				end = 0.16 + dice.randf() * 0.05 if s < 0.12 else minf(end, 0.5 + dice.randf() * 0.12)
			var a := pitch * (c + dice.randf_range(-0.09, 0.09))
			var half := pitch * dice.randf_range(0.36, 0.46)
			var from := maxf(s, 0.0)
			var to := minf(end, top)
			var slant := dice.randf_range(-0.07, 0.07)
			var luck := dice.randf()
			var tone := 1 + dice.randi() % 2
			var low := _weather(tones, tone, a, from, luck) if weathered else tones[tone]
			var high := _weather(tones, tone, a, to, luck) if weathered else tones[tone]
			var lean := pitch * dice.randf_range(-0.1, 0.1)
			var tip := half * dice.randf_range(0.45, 0.9)
			var ridge := a - half * 0.45
			var peak := a + lean - tip * 0.4
			var head := minf(to + slant, top)
			if to - from > 0.06:
				_lay(k, line, thick, marks, [Vector3(a + half, from, SUNK), Vector3(ridge, from, 1.03), Vector3(peak, head, 1.03), Vector3(a + lean + tip, to, SUNK)], low, high)
				_lay(k, line, thick, marks, [Vector3(ridge, from, 1.03), Vector3(a - half, from + absf(slant) * 0.5, SUNK), Vector3(a + lean - tip, to, SUNK), Vector3(peak, head, 1.03)], low.lerp(tones[3], 0.34), high.lerp(tones[3], 0.42))
			s = end + dice.randf_range(0.015, 0.05)


## Plates of an old pine: broad scales in staggered rows, wide in the middle, redder and paler towards the crown.
static func _scales(k: CityMesh, line: PackedVector3Array, thick: PackedFloat32Array, seed_id: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_id
	var marks := _marks(line)
	var columns := 7
	var pitch := TAU / columns
	for c in columns:
		var s := -0.14 * (c % 2) - dice.randf() * 0.08
		while s < marks[-1] - 0.1:
			var up := clampf(s / 4.5, 0.0, 1.0)
			var end := s + dice.randf_range(0.2, 0.32) * lerpf(1.0, 1.9, up)
			var a := pitch * (c + dice.randf_range(-0.07, 0.07))
			var half := pitch * dice.randf_range(0.4, 0.46)
			var from := maxf(s, 0.0)
			var to := minf(end, marks[-1])
			var waist := lerpf(from, to, dice.randf_range(0.4, 0.6))
			var luck := dice.randf()
			var tone := 1 + dice.randi() % 2
			var col := _weather(PINE, tone, a, waist, luck).lerp(Color("ae6f5e"), up * 0.55)
			var foot := half * dice.randf_range(0.45, 0.75)
			var tip := half * dice.randf_range(0.45, 0.75)
			_lay(k, line, thick, marks, [Vector3(a + foot, from, 1.01), Vector3(a - foot, from, 1.01), Vector3(a - half, waist, 1.01), Vector3(a + half, waist, 1.01)], CityMesh.shade(col, -0.22), CityMesh.shade(col, -0.1))
			_lay(k, line, thick, marks, [Vector3(a + half, waist, 1.01), Vector3(a - half, waist, 1.01), Vector3(a - tip, to, 1.01), Vector3(a + tip, to, 1.01)], col, col.lerp(PINE[3], 0.3))
			s = end + 0.025


## Skin of a cherry: smooth, with a satin side and short level scars, some pale and some dark.
static func _scars(k: CityMesh, line: PackedVector3Array, thick: PackedFloat32Array, dice: RandomNumberGenerator) -> void:
	var marks := _marks(line)
	for i in 5:
		# Long washes that lap over each other towards the worn side.
		var a := PI + (i - 2) * 0.55
		var from := 0.35 + 0.2 * absf(i - 2.0)
		var z := 0.985 + 0.004 * (i % 2)
		var tone := CHERRY[2].lerp(CHERRY[3], 0.28 - 0.11 * absf(i - 2.0))
		_lay(k, line, thick, marks, [Vector3(a + 0.3, from, z), Vector3(a - 0.3, from + 0.1, z), Vector3(a - 0.3, 1.55, z), Vector3(a + 0.3, 1.55, z)], CHERRY[1], tone)
		_lay(k, line, thick, marks, [Vector3(a + 0.3, 1.55, z), Vector3(a - 0.3, 1.55, z), Vector3(a - 0.28, 2.9 - 0.15 * i, z), Vector3(a + 0.28, 3.0 - 0.15 * i, z)], tone, CHERRY[1])
	for i in 58:
		var s := 0.42 + 2.5 * (i + dice.randf()) / 58.0
		var a := i * 2.39996 + dice.randf_range(-0.4, 0.4)
		var half := dice.randf_range(0.14, 0.34)
		var high := dice.randf_range(0.014, 0.034)
		var col := CHERRY[3] if i % 3 else CHERRY[0]
		_lay(k, line, thick, marks, [Vector3(a + half, s, 1.01), Vector3(a - half, s + high * 0.3, 1.01), Vector3(a - half * 0.8, s + high, 1.01), Vector3(a + half * 0.7, s + high, 1.01)], col, col)


## Scar of a lost branch: a swollen collar round a dark eye, `r` metres across the trunk.
static func _knot(k: CityMesh, line: PackedVector3Array, thick: PackedFloat32Array, a: float, s: float, r: float, tones: Array[Color]) -> void:
	var marks := _marks(line)
	var girth := thick[clampi(marks.bsearch(s) - 1, 0, thick.size() - 1)]
	for ring: Vector3 in [Vector3(1.0, 1.06, 3), Vector3(0.62, 1.085, 0), Vector3(0.26, 1.1, 1)]:
		var wide := r * ring.x / girth
		var tall := r * ring.x * 1.35
		var col := tones[int(ring.z)]
		var dark := col.lerp(tones[0], 0.35)
		_lay(k, line, thick, marks, [Vector3(a + wide * 0.5, s - tall, ring.y), Vector3(a - wide * 0.5, s - tall, ring.y), Vector3(a - wide, s, ring.y), Vector3(a + wide, s, ring.y)], dark, dark)
		_lay(k, line, thick, marks, [Vector3(a + wide, s, ring.y), Vector3(a - wide, s, ring.y), Vector3(a - wide * 0.5, s + tall, ring.y), Vector3(a + wide * 0.5, s + tall, ring.y)], col, col)


## Smooth organic fluted limb or trunk for procedural bark shading (zero blocky scale tiles).
static func _organic_limb(k: CityMesh, line: PackedVector3Array, thick: PackedFloat32Array, sides: int, low_col: Color, high_col: Color, seed_id: int, flare_roots: bool) -> void:
	var rings: Array[PackedVector3Array] = []
	var norms: Array[PackedVector3Array] = []
	var cols: Array[PackedColorArray] = []
	var marks := _marks(line)
	var total := maxf(marks[-1], 0.01)
	var phase := float(seed_id % 97) * 0.37
	for i in line.size():
		var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var x := along.cross(Vector3.UP if absf(along.y) < 0.6 else Vector3.BACK).normalized()
		var z := x.cross(along)
		var u := marks[i] / total
		var ring := PackedVector3Array()
		var nring := PackedVector3Array()
		var cring := PackedColorArray()
		for s in sides:
			var a := TAU * s / sides
			var dir := x * cos(a) + z * sin(a)
			# Subtle organic root flutes near ground + mild natural trunk irregularity.
			var root_buttress := 1.0 + (0.14 * cos(a * 5.0 + phase) + 0.07 * sin(a * 3.0 - phase)) * pow(maxf(1.0 - marks[i] / 0.75, 0.0), 1.8) if flare_roots else 1.0
			var gnarl := 1.0 + 0.04 * sin(a * 3.0 + marks[i] * 2.1 + phase)
			var r := thick[i] * root_buttress * gnarl
			ring.append(line[i] + dir * r)
			nring.append(dir)
			var c := low_col.lerp(high_col, smoothstep(0.08, 0.85, u))
			# Subtle splash darkening right at ground contact.
			if flare_roots and marks[i] < 0.45:
				c = c.lerp(low_col.darkened(0.35), 1.0 - smoothstep(0.0, 0.45, marks[i]))
			cring.append(c)
		rings.append(ring)
		norms.append(nring)
		cols.append(cring)
	for i in line.size() - 1:
		for s in sides:
			var t := (s + 1) % sides
			k.quad_n(
				[rings[i][t], rings[i][s], rings[i + 1][s], rings[i + 1][t]],
				[norms[i][t], norms[i][s], norms[i + 1][s], norms[i + 1][t]],
				[cols[i][t], cols[i][s], cols[i + 1][s], cols[i + 1][t]]
			)


## Trunk with its boughs: smooth multi-segment organic wood shaded by city.gdshader's procedural BARK material.
static func _trunk(h: float, r: float, rng: RandomNumberGenerator, tones: Array[Color], seed_id: int) -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.BARK
	var line := PackedVector3Array()
	var thick := PackedFloat32Array()
	var lean_x := rng.randf_range(-0.07, 0.07)
	var lean_z := rng.randf_range(-0.07, 0.07)
	for step: Vector2 in [Vector2(0.0, 1.55), Vector2(0.16, 1.24), Vector2(0.45, 1.04), Vector2(0.95, 0.96), Vector2(1.50, 0.90), Vector2(2.15, 0.84), Vector2(h + 0.5, 0.72)]:
		var u := clampf(step.x / maxf(h, 1.0), 0.0, 1.0)
		line.append(Vector3(lean_x * u * u, step.x, lean_z * u * u))
		thick.append(r * step.y)
	_organic_limb(k, line, thick, 14, tones[1], tones[2], seed_id, true)
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf()
		var out := Vector3(cos(a), 0, sin(a))
		var from := Vector3(lean_x * 0.5, h * (0.68 + i * 0.07), lean_z * 0.5)
		var to := out * 1.25 + Vector3(0, h + 0.72, 0)
		var bough := PackedVector3Array([from, from.lerp(to, 0.45) + Vector3(0, 0.08, 0) - out * 0.04, to])
		var girth := PackedFloat32Array([0.084, 0.064, 0.042])
		_organic_limb(k, bough, girth, 7, tones[1], tones[2], seed_id + i * 13, false)
	# Stub of a sawn branch, its cut face pale.
	var stub := Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0, 1.32, r * 0.7))
	k.cylinder(stub, 0.062, 0.05, 0.15, 8, tones[1], false)
	k.kind = CityMesh.WOOD
	k.cylinder(stub.translated_local(Vector3(0, 0.15, 0)), 0.05, 0.0, 0.004, 8, Color("b3a48f"), false)
	k.cylinder(stub.translated_local(Vector3(0, 0.153, 0)), 0.024, 0.0, 0.003, 8, Color("8d7d6c"), false)
	return k
