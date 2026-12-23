class_name CityRail
extends RefCounted
## Elevated twin-beam line: leaves the hills, follows the east street behind the arena square and
## runs out over the bay past the lighthouse. No view of the stadium front crosses it.

const TOP := 11.0
const LINE_X := 112.0 ## axis of the street it follows
const GAUGE := 2.05
const ISLET_X := 136.0
const CONCRETE := Color("b4afa7")
const AMBER := Color("e0a23c")
const BOGIE := 3.2 ## from the middle of a car to each bogie

static var _curve: Curve3D


static func curve() -> Curve3D:
	if _curve == null:
		_curve = Curve3D.new()
		_curve.bake_interval = 1.0
		_curve.add_point(Vector3(LINE_X, TOP, -190))
		_curve.add_point(Vector3(LINE_X, TOP, 36), Vector3.ZERO, Vector3(0, 0, 22))
		_curve.add_point(Vector3(115.5, TOP, 94), Vector3(0, 0, -22), Vector3(0, 0, 60))
		_curve.add_point(Vector3(ISLET_X, TOP, 470), Vector3(0, 0, -140))
	return _curve


static func at(s: float) -> Transform3D:
	return curve().sample_baked_with_rotation(clampf(s, 0.0, curve().get_baked_length()))


## True when the deck passes over `p`.
static func covers(p: Vector2, grow: float) -> bool:
	var near := curve().get_closest_point(Vector3(p.x, TOP, p.y))
	return Vector2(near.x, near.z).distance_to(p) < GAUGE + 1.4 + grow


static func build(city: CityBuilder, layout: CityLayout, far: CityMesh) -> void:
	var length := curve().get_baked_length()
	var s := 60.0
	while s < length - 1.0:
		var a := at(s)
		var step := 10.0 if a.origin.z < 30.0 else 5.0
		var b := at(minf(s + step, length))
		var k := far if a.origin.z > 130.0 else city.at(a.origin.x, a.origin.z)
		for side: float in [-GAUGE, GAUGE]:
			var p := a * Vector3(side, 0, 0)
			var q := b * Vector3(side, 0, 0)
			k.kind = CityMesh.STONE
			k.strut(p - Vector3(0, 0.62, 0), q - Vector3(0, 0.62, 0), 0.85, 1.25, CONCRETE)
			k.kind = CityMesh.PAINT
			var out := signf(side) * 0.62
			k.strut(a * Vector3(side + out, -1.02, 0), b * Vector3(side + out, -1.02, 0), 0.34, 0.16, Color("5b5f63"))
		k.kind = CityMesh.PAINT
		k.box(a, 0, -1.05, 0, GAUGE * 2, 0.42, 0.5, Color("8f8b85"))
		s += step
	s = 66.0
	while s < length:
		var over_sea := at(s).origin.z > 93.0
		for shift: float in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5, 6.0, -6.0]:
			if _pier(city, layout, far, at(s + shift)):
				break
		s += 30.0 if over_sea else 17.0
	_portal(far)
	_islet(far)


## Concrete mouth where the line leaves the hill. The dark plane stands for the tunnel.
static func _portal(k: CityMesh) -> void:
	var t := Transform3D(Basis(), Vector3(LINE_X, 0, -95.5))
	k.kind = CityMesh.STONE
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 5.2, 2.0, -6.0, 1.8, 14.2, 14.0, CONCRETE)
		k.box(t, s * 8.6, 2.0, -7.0, 5.2, 11.6, 9.0, CityMesh.shade(CONCRETE, -0.08))
	k.box(t, 0, 15.6, -7.0, 13.4, 1.6, 16.6, CityMesh.shade(CONCRETE, 0.06))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 15.0, 1.4, 12.2, 0.5, 0.3, AMBER)
	k.box(t, 0, 4.0, -4.0, 8.8, 11.8, 0.3, Color("23202a"))


## Wooded rock on the horizon that takes the far end of the viaduct.
static func _islet(k: CityMesh) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED + 5
	k.kind = CityMesh.PAINT
	for b: Array in [[Vector3(ISLET_X, -4, 492), Vector3(78, 34, 40)], [Vector3(ISLET_X - 48, -4, 500), Vector3(56, 20, 34)], [Vector3(ISLET_X + 50, -4, 498), Vector3(50, 25, 32)]]:
		k.ball(Transform3D(Basis(), b[0]), b[1], 18, 8, Color("5b7f5c"), Color("86ab6c"))
		k.ball(Transform3D(Basis(), b[0]), Vector3(b[1].x * 1.04, 7.5, b[1].z * 1.06), 18, 4, Color("9a948a"))
	for i in 40:
		var a := rng.randf_range(PI * 1.05, PI * 1.95)
		var r := rng.randf_range(0.25, 0.8)
		var at := Vector3(ISLET_X + cos(a) * 78 * r, -4 + 34 * sqrt(1.0 - r * r), 492 + sin(a) * 40 * r)
		k.ball(Transform3D(Basis(), at), Vector3(5, 5.5, 5) * rng.randf_range(0.7, 1.2), 7, 4, Color("3f6d4a"), Color("6f9c58"))


static func _pier(city: CityBuilder, layout: CityLayout, far: CityMesh, t: Transform3D) -> bool:
	var p := Vector2(t.origin.x, t.origin.z)
	var ground := CityLayout.hill_y(p) - 1.0 if p.y < -73.0 else (-5.0 if p.y > 91.0 and not CityLayout.PROMONTORY.has_point(p) else 0.0)
	if ground > TOP - 4.0:
		return true
	if absf(p.y) < 90.0 and (layout.in_lot(p, 1.0) or layout.near_walk(p, 1.7) or layout.near_point(p, 4.0)):
		return false
	var k := far if p.y > 130.0 else city.at(p.x, p.y)
	var base := Transform3D(t.basis, Vector3(p.x, ground, p.y))
	var h := TOP - 2.6 - ground
	k.kind = CityMesh.STONE
	k.box(base, 0, 0, 0, 1.5, h, 1.2, CONCRETE)
	k.box(base, 0, 0, 0, 2.1, 0.5, 1.8, CityMesh.shade(CONCRETE, -0.15))
	k.box(base, 0, h - 0.5, 0, 3.2, 0.7, 1.4, CONCRETE)
	k.box(base, 0, h + 0.1, 0, GAUGE * 2 + 1.7, 1.05, 1.6, CityMesh.shade(CONCRETE, 0.08))
	k.kind = CityMesh.PAINT
	if ground == 0.0:
		for i in 3:
			k.box(base, 0, 0.7 + i * 0.36, 0, 1.54, 0.18, 1.24, AMBER)
		k.box(base, 0, 2.6, 0, 0.5, h - 3.4, 1.26, Color("8d8a85"))
		city.solid_box(Vector3(p.x, 4.2, p.y), Vector3(1.6, 8.4, 1.3), t.basis)
	return true


## Outline of a car from the beam slot up to the middle of the roof, on the +X side: the body hangs
## over the beam, so its underside carries a channel.
const SHAPE: Array[Vector2] = [
	Vector2(0.5, 0.14), Vector2(0.5, -0.5), Vector2(1.16, -0.5), Vector2(1.3, -0.3), Vector2(1.3, 0.34), Vector2(1.3, 0.98), Vector2(1.3, 2.0),
	Vector2(1.22, 2.3), Vector2(1.02, 2.55), Vector2(0.7, 2.72), Vector2(0.34, 2.8), Vector2(0.0, 2.82),
]
const CREAM := Color("eeeae0")
const TEAL := Color("2f8f98")
const SMOKE := Color("22303a")
const RUBBER := Color("626770")


## Closed car body on two bogies, front at -Z. `nose` streamlines the front and glazes it.
## Coupled ends carry half a bellows each, slightly longer than half the gap.
static func car(nose: bool) -> CityMesh:
	var k := CityMesh.new()
	# z, width and height factors of each section.
	var rings: Array[Vector3] = [Vector3(4.8, 0.97, 0.98), Vector3(4.62, 1, 1)]
	if nose:
		rings.append_array([Vector3(-2.5, 1, 1), Vector3(-3.7, 0.985, 0.985), Vector3(-4.7, 0.95, 0.92), Vector3(-5.5, 0.88, 0.78), Vector3(-6.1, 0.79, 0.60), Vector3(-6.5, 0.68, 0.44), Vector3(-6.72, 0.54, 0.32)])
	else:
		rings.append_array([Vector3(-4.62, 1, 1), Vector3(-4.8, 0.97, 0.98)])
	_loft(k, rings, SHAPE, func(band: int, z: float) -> Color:
		if band < 3:
			return RUBBER
		if nose and band >= 5 and z < -3.4:
			return SMOKE if z > -5.8 else TEAL if z < -6.4 else CREAM
		return TEAL if band == 3 else (CREAM if band < 7 else Color("d3d6d3")))
	_cap(k, rings[0], 1.0, RUBBER)
	_cap(k, rings[-1], -1.0, TEAL if nose else RUBBER)
	for end: float in ([1.0] if nose else [1.0, -1.0]):
		var folds: Array[Vector3] = []
		for n in 5:
			folds.append(Vector3(end * (4.76 + n * 0.145), 0.74 if n % 2 else 0.80, 0.78 if n % 2 else 0.82))
		if end > 0:
			folds.reverse()
		_loft(k, folds, SHAPE, func(_band: int, _z: float) -> Color: return RUBBER)
	_sides(k, nose)
	# Bogies: guide wheels on both sides of the beam, tucked under the skirt.
	for z: float in [-BOGIE, BOGIE]:
		for s: float in [-1.0, 1.0]:
			k.box(Transform3D.IDENTITY, s * 0.6, -0.8, z, 0.24, 0.36, 2.0, Color("33363c"))
			for w: float in [-0.7, 0.7]:
				k.cylinder(Transform3D(Basis(), Vector3(s * 0.6, -0.92, z + w)), 0.17, 0.17, 0.16, 8, Color("6b6f76"))
	# Roof: cooling units with grilles.
	k.kind = CityMesh.METAL
	for z: float in ([0.6] if nose else [-2.2, 2.2]):
		k.box(Transform3D.IDENTITY, 0, 2.74, z, 1.1, 0.24, 2.4, Color("c3c8c8"))
		k.kind = CityMesh.PAINT
		for n in 4:
			k.box(Transform3D.IDENTITY, 0, 2.98, z - 0.75 + n * 0.5, 0.8, 0.02, 0.24, Color("7e868a"))
		k.kind = CityMesh.METAL
	k.kind = CityMesh.PAINT
	if nose:
		k.kind = CityMesh.NEON
		for s: float in [-1.0, 1.0]:
			k.box(Transform3D.IDENTITY, s * 0.44, 0.66, -6.72, 0.36, 0.12, 0.06, Color("e8fbff"))
			k.box(Transform3D.IDENTITY, s * 0.44, 0.52, -6.72, 0.36, 0.05, 0.06, Color("ffb83d"))
		k.kind = CityMesh.PAINT
		k.box(Transform3D.IDENTITY, 0, 0.2, -6.74, 1.0, 0.1, 0.08, RUBBER)
		# Pillar of the windscreen and its wiper line.
		k.strut(Vector3(0, 2.83, -3.45), Vector3(0, 2.62, -4.7), 0.09, 0.05, CREAM)
		k.strut(Vector3(0, 2.62, -4.7), Vector3(0, 2.28, -5.5), 0.09, 0.05, CREAM)
		k.strut(Vector3(0, 2.28, -5.5), Vector3(0, 1.85, -6.08), 0.09, 0.05, CREAM)
	return k


## Skin between consecutive sections, listed from +Z to -Z. Roof faces share normals and stay free of ink.
static func _loft(k: CityMesh, rings: Array[Vector3], shape: Array[Vector2], paint: Callable) -> void:
	for r in rings.size() - 1:
		var a := rings[r]
		var b := rings[r + 1]
		for i in shape.size() - 1:
			var c: Color = paint.call(i, (a.x + b.x) * 0.5)
			for s: float in [-1.0, 1.0]:
				var p := _on(shape[i], a, s)
				var q := _on(shape[i + 1], a, s)
				var pp := _on(shape[i], b, s)
				var qq := _on(shape[i + 1], b, s)
				# Seen from +X the front lies to the right.
				var v: Array[Vector3] = [p, pp, qq, q]
				if s < 0:
					v = [pp, p, q, qq]
				var low := _round(shape, i, s)
				var high := _round(shape, i + 1, s)
				var flat := (v[1] - v[0]).cross(v[3] - v[0]).normalized()
				if i < 5:
					low = flat
					high = flat
				elif i == 5 or i == 6:
					low = Vector3(s, 0, 0) if absf(flat.z) < 0.1 else flat
				var tilt := Vector3(0, 0, flat.z)
				low = (low + tilt).normalized()
				high = (high + tilt).normalized()
				k.quad_n(v, [low, low, high, high], [c, c, c, c])


static func _on(p: Vector2, ring: Vector3, s: float) -> Vector3:
	var x := minf(p.x, 0.5) if p.x <= 0.5 and p.y < 0.2 else p.x * ring.y
	return Vector3(s * maxf(x, 0.5 if p.y < -0.4 else 0.0), p.y if p.y < 0.34 else 0.34 + (p.y - 0.34) * ring.z, ring.x)


static func _round(shape: Array[Vector2], i: int, s: float) -> Vector3:
	var along := shape[mini(i + 1, shape.size() - 1)] - shape[maxi(i - 1, 0)]
	if i == shape.size() - 1:
		return Vector3.UP
	return Vector3(s * along.y, -along.x, 0).normalized()


## Flat bulkhead: a column on each side of the beam slot and strips above it.
static func _cap(k: CityMesh, ring: Vector3, way: float, col: Color) -> void:
	for i in range(1, SHAPE.size() - 1):
		var low := SHAPE[i]
		var high := SHAPE[i + 1]
		if high.y <= low.y:
			continue
		for s: float in [-1.0, 1.0]:
			var inner_low := Vector3(s * (0.5 if low.y < 0.14 else 0.0), _on(low, ring, s).y, ring.x)
			var inner_high := Vector3(inner_low.x, _on(high, ring, s).y, ring.x)
			var v: Array[Vector3] = [inner_low, _on(low, ring, s), _on(high, ring, s), inner_high]
			if s * way < 0.0:
				v = [v[1], v[0], v[3], v[2]]
			k.quad_n(v, [Vector3(0, 0, way), Vector3(0, 0, way), Vector3(0, 0, way), Vector3(0, 0, way)], [col, col, col, col])
	# Lintel over the slot.
	var lintel: Array[Vector3] = [Vector3(-0.5, 0.14, ring.x), Vector3(0.5, 0.14, ring.x), Vector3(0.5, 0.36, ring.x), Vector3(-0.5, 0.36, ring.x)]
	if way < 0.0:
		lintel = [lintel[1], lintel[0], lintel[3], lintel[2]]
	k.quad_n(lintel, [Vector3(0, 0, way), Vector3(0, 0, way), Vector3(0, 0, way), Vector3(0, 0, way)], [col, col, col, col])


## One glazed band with doors in line, seats and passengers behind the panes, and a warm waist line.
static func _sides(k: CityMesh, nose: bool) -> void:
	var t := Transform3D.IDENTITY
	# Start and width of each bay from the rear; doors are negative.
	var bays: Array[float] = [1.3, -1.2, 1.3, 1.3, -1.2]
	if not nose:
		bays = [1.3, -1.2, 1.3, 1.3, 1.3, -1.2, 1.3]
	var length := 0.0
	for b in bays:
		length += absf(b)
	for s: float in [-1.0, 1.0]:
		var z := 4.45
		for n in bays.size():
			var w := absf(bays[n])
			var mid := z - w / 2
			z -= w
			if bays[n] < 0.0:
				k.kind = CityMesh.METAL
				for leaf: float in [-0.27, 0.27]:
					k.box(t, s * 1.31, -0.2, mid + leaf, 0.05, 2.2, 0.52, TEAL)
				k.kind = CityMesh.PAINT
				for leaf: float in [-0.27, 0.27]:
					_pane(k, s, 1.342, mid + leaf, 0.36, 0.9, 1.86)
				k.box(t, s * 1.32, 2.0, mid, 0.07, 0.06, 1.14, Color("8d9498"))
				continue
			_pane(k, s, 1.306, mid, w - 0.14, 1.04, 1.9)
			for seat in 2:
				var at := mid + (seat - 0.5) * 0.56
				k.box(t, s * 1.3, 1.06, at, 0.022, 0.26, 0.36, Color("35606c"))
				if (n * 5 + seat * 3 + (1 if nose else 0) + (2 if s > 0 else 0)) % 4 < 2:
					var who: Color = [Color("6b4a40"), Color("8b5a4c"), Color("4a5a74"), Color("7a6a48")][(n + seat * 2) % 4]
					k.box(t, s * 1.3, 1.06, at + 0.04, 0.026, 0.30, 0.3, who)
					k.box(t, s * 1.3, 1.36, at + 0.04, 0.026, 0.2, 0.17, Color("c79f86"))
					k.box(t, s * 1.3, 1.5, at + 0.04, 0.028, 0.09, 0.19, Color("3a2f34"))
		k.box(t, s * 1.305, 0.44, 4.55 - length / 2, 0.02, 0.1, length, AMBER)
		k.box(t, s * 1.305, 0.58, 4.55 - length / 2, 0.02, 0.04, length, TEAL)


## Pane with an id of its own in the colour, so its lights do not flicker while it moves.
static func _pane(k: CityMesh, s: float, x: float, z: float, w: float, low: float, high: float) -> void:
	k.kind = CityMesh.GLASS
	var a := Vector3(s * x, low, z + s * w / 2)
	var b := Vector3(s * x, low, z - s * w / 2)
	k.quad(a, b, b + Vector3(0, high - low, 0), a + Vector3(0, high - low, 0), Color(0.2, 0.2, 0.2))
	k.kind = CityMesh.PAINT
