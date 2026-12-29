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
	var span := 0
	while s < length - 1.0:
		var a := at(s)
		var step := 10.0 if a.origin.z < 30.0 else 5.0
		var b := at(minf(s + step, length))
		var k := far if a.origin.z > 130.0 else city.at(a.origin.x, a.origin.z)
		for side: float in [-GAUGE, GAUGE]:
			var p := a * Vector3(side, 0, 0)
			var q := b * Vector3(side, 0, 0)
			k.kind = CityMesh.STONE
			k.strut(p - Vector3(0, 0.665, 0), q - Vector3(0, 0.665, 0), 0.85, 1.17, CONCRETE)
			k.kind = CityMesh.PAINT
			var out := signf(side) * 0.62
			k.strut(a * Vector3(side + out, -1.02, 0), b * Vector3(side + out, -1.02, 0), 0.34, 0.16, Color("5b5f63"))
			# Pale running cap over the beam, proud of its flanks.
			k.strut(a * Vector3(side, -0.03, 0), b * Vector3(side, -0.03, 0), 0.98, 0.1, Color("c4c0b8"))
		k.kind = CityMesh.PAINT
		k.box(a, 0, -1.05, 0, GAUGE * 2, 0.42, 0.5, Color("8f8b85"))
		_walkway(k, k if k == far else k.fine(), a, b, span)
		span += 1
		s += step
	piers.clear()
	s = 66.0
	while s < length:
		var over_sea := at(s).origin.z > 93.0
		for shift: float in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5, 6.0, -6.0]:
			if _pier(city, layout, far, at(s + shift)):
				break
		s += 30.0 if over_sea else 17.0
	_portal(far)
	_islet(far)


## Service gangway between the beams: grating, rails and cable trays, with a signal now and then. The line takes
## its current from the rail on the beams, so it needs no wires overhead. Rails and trays are left out at sea.
static func _walkway(k: CityMesh, trim: CityMesh, a: Transform3D, b: Transform3D, span: int) -> void:
	var steel := Color("6d7276")
	k.strut(a * Vector3(0, -0.5, 0), b * Vector3(0, -0.5, 0), 1.2, 0.1, Color("868a8c"))
	if k != trim:
		for side: float in [-1.0, 1.0]:
			trim.strut(a * Vector3(side * 0.56, 0.5, 0), b * Vector3(side * 0.56, 0.5, 0), 0.07, 0.07, steel)
			trim.strut(a * Vector3(side * 0.56, 0.02, 0), b * Vector3(side * 0.56, 0.02, 0), 0.05, 0.05, steel)
			trim.strut(a * Vector3(side * 0.42, -0.72, 0), b * Vector3(side * 0.42, -0.72, 0), 0.16, 0.16, Color("4b4f54"))
			for n in 2:
				var post := a.interpolate_with(b, n * 0.5)
				trim.box(post, side * 0.56, -0.5, 0, 0.07, 1.02, 0.07, steel)
	if span % 4 == 1:
		k.box(a, 0, -0.45, 0, 0.16, 4.3, 0.16, Color("5b5f63"))
		k.box(a, 0, 3.3, 0, 2.9, 0.12, 0.14, Color("5b5f63"))
		for side: float in [-1.0, 1.0]:
			k.strut(a * Vector3(side * 0.08, 2.6, 0), a * Vector3(side * 1.1, 3.3, 0), 0.07, 0.07, Color("5b5f63"))
			k.box(a, side * 1.3, 3.36, 0, 0.36, 0.86, 0.26, Color("2f3338"))
			k.kind = CityMesh.NEON
			k.box(a, side * 1.3, 3.9, 0, 0.18, 0.18, 0.32, Color("ff7a5c") if side > 0.0 else Color("ffb83d"))
			k.box(a, side * 1.3, 3.52, 0, 0.18, 0.18, 0.32, Color("5ff2dc"))
			k.kind = CityMesh.PAINT


## Concrete mouth where the line leaves the hill. The dark plane stands for the tunnel.
static func _portal(k: CityMesh) -> void:
	var t := Transform3D(Basis(), Vector3(LINE_X, 0, -95.5))
	k.kind = CityMesh.STONE
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 5.2, 2.0, -6.0, 1.8, 14.2, 14.0, CONCRETE)
		k.box(t, s * 8.6, 2.02, -7.0, 5.2, 11.58, 9.0, CityMesh.shade(CONCRETE, -0.08))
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


## Where the piers of the last viaduct built stand, so that nothing else is put there.
static var piers: Array[Vector2] = []


static func _on_crossing(p: Vector2) -> bool:
	for c in CityLayout.crossings():
		var from: Vector2 = p - c.at
		var axis: Vector2 = c.axis
		if absf(from.dot(axis)) < c.width * 0.5 + 1.4 and absf(from.dot(axis.orthogonal())) < 7.0:
			return true
	return false


static func _pier(city: CityBuilder, layout: CityLayout, far: CityMesh, t: Transform3D) -> bool:
	var p := Vector2(t.origin.x, t.origin.z)
	var ground := CityLayout.hill_y(p) - 1.0 if p.y < -73.0 else (-5.0 if p.y > 91.0 and not CityLayout.PROMONTORY.has_point(p) else 0.0)
	if ground > TOP - 4.0:
		return true
	# In town a pier keeps off the plots and a pace clear of their doorsteps, off the routes people walk and off the zebras.
	if absf(p.y) < 90.0 and (layout.in_lot(p, 2.4) or layout.near_walk(p, 1.7) or layout.near_point(p, 4.0) or _on_crossing(p)):
		return false
	piers.append(p)
	var k := far if p.y > 130.0 else city.at(p.x, p.y)
	var base := Transform3D(t.basis, Vector3(p.x, ground, p.y))
	var h := TOP - 2.6 - ground
	k.kind = CityMesh.STONE
	k.box(base, 0, 0.5, 0, 1.5, h - 0.5, 1.2, CONCRETE)
	k.box(base, 0, 0, 0, 2.1, 0.5, 1.8, CityMesh.shade(CONCRETE, -0.15))
	# Hammer head: haunches spread from the shaft to a cap that carries a bearing under each beam.
	var wide := GAUGE + 0.85
	var foot := h - 1.7
	for way: float in [-1.0, 1.0]:
		var z := way * 0.72
		var low := [base * Vector3(0.75, foot, z), base * Vector3(-0.75, foot, z)]
		var top := [base * Vector3(wide, h + 0.12, z), base * Vector3(-wide, h + 0.12, z)]
		if way < 0.0:
			k.quad(low[0], low[1], top[1], top[0], CONCRETE)
		else:
			k.quad(low[1], low[0], top[0], top[1], CONCRETE)
		var near := Vector3(way * 0.75, foot, 0)
		var far_edge := Vector3(way * wide, h + 0.12, 0)
		var depth := Vector3(0, 0, 0.72 * way)
		k.quad(base * (near + depth), base * (near - depth), base * (far_edge - depth), base * (far_edge + depth), CityMesh.shade(CONCRETE, -0.12))
	k.box(base, 0, h + 0.1, 0, wide * 2, 1.05, 1.6, CityMesh.shade(CONCRETE, 0.08))
	k.kind = CityMesh.PAINT
	for side: float in [-GAUGE, GAUGE]:
		k.box(base, side, h + 1.15, 0, 1.0, 0.08, 1.1, Color("7b7873"))
		k.box(base, side, h + 1.23, 0, 0.7, 0.16, 0.8, Color("3a3c42"))
	# Rain leaves the deck by a pipe down the shaft and stains the cap below the joints.
	for way: float in [-1.0, 1.0]:
		var turn := base * Transform3D(Basis(Vector3.UP, 0.0 if way < 0.0 else PI), Vector3.ZERO)
		for x: float in [-1.9, 0.9, 2.2]:
			k.drip(turn * Vector3(x + 0.4, h + 0.15, -0.82), turn * Vector3(x - 0.4, h + 0.15, -0.82), turn * Vector3(x - 0.4, h + 1.12, -0.82), turn * Vector3(x + 0.4, h + 1.12, -0.82), 0.75)
		k.dim(turn * Vector3(0.75, foot - 1.4, -0.62), turn * Vector3(-0.75, foot - 1.4, -0.62), turn * Vector3(-0.75, foot, -0.62), turn * Vector3(0.75, foot, -0.62), 0.0, 0.7)
	var pipe := Color("75797c")
	k.strut(base * Vector3(1.5, h + 1.1, -0.86), base * Vector3(0.9, h - 0.6, -0.86), 0.15, 0.15, pipe, base.basis.z)
	k.strut(base * Vector3(0.9, h - 0.6, -0.86), base * Vector3(0.83, foot - 0.3, -0.4), 0.15, 0.15, pipe, base.basis.z)
	k.box(base, 0.83, 0.5, -0.4, 0.15, foot - 0.7, 0.15, pipe)
	var trim := k if k == far else k.fine()
	for n in int((foot - 1.0) / 1.9):
		trim.box(base, 0.81, 1.2 + n * 1.9, -0.4, 0.22, 0.08, 0.26, Color("55585c"))
	if ground == 0.0:
		for i in 3:
			k.box(base, 0, 0.7 + i * 0.36, 0, 1.54, 0.18, 1.24, AMBER)
		k.box(base, 0, 2.6, 0, 0.5, h - 4.6, 1.26, Color("8d8a85"))
		k.contact(Vector3(p.x, 0.09, p.y), 2.4, 0.7)
		# Plate of the line on both faces: teal field, amber stripe, wave.
		for way: float in [0.0, PI]:
			var plate := base * Transform3D(Basis(Vector3.UP, way), Vector3(0, 2.1, 0)).translated_local(Vector3(0, 0, -0.66))
			trim.box(plate, 0, 0, 0, 0.9, 0.62, 0.05, TEAL)
			trim.box(plate, 0, 0.08, -0.03, 0.9, 0.08, 0.02, AMBER)
			for n in 4:
				trim.strut(plate * Vector3(0.3 - n * 0.15, 0.32 + (n % 2) * 0.12, -0.035), plate * Vector3(0.15 - n * 0.15, 0.32 + ((n + 1) % 2) * 0.12, -0.035), 0.05, 0.02, CREAM, plate.basis.z)
		_pier_foot(k, trim, base, foot, piers.size())
		city.solid_box(Vector3(p.x, 4.2, p.y), Vector3(1.6, 8.4, 1.3), t.basis)
	return true


## Bars of the stencilled figures, one bit each: top, upper right, lower right, foot, lower left, upper left, middle.
const FIGURES: Array[int] = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F]


## What is seen of a pier from the pavement: slanted warning marks on its bands, a splayed course where the shaft
## meets the plinth, the hatch of the cables with its conduit, and the number of the pier. Nothing stands more than
## 5 cm proud of the shaft, which is where its solid box ends.
static func _pier_foot(k: CityMesh, trim: CityMesh, base: Transform3D, top: float, number: int) -> void:
	var dark := Color("3a3c42")
	var steel := Color("8b9094")
	for side in 4:
		var f := base * Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3.ZERO)
		var half := 0.6 if side % 2 else 0.75
		var out := 0.75 if side % 2 else 0.6
		var marks := 3 if side % 2 else 4
		for band in 3:
			var y := 0.7 + band * 0.36
			for n in marks:
				var x := (n - (marks - 1) * 0.5) * 0.38
				trim.quad(f * Vector3(x + 0.14, y, -out - 0.025), f * Vector3(x - 0.02, y, -out - 0.025), f * Vector3(x - 0.14, y + 0.18, -out - 0.025), f * Vector3(x + 0.02, y + 0.18, -out - 0.025), dark)
		trim.kind = CityMesh.STONE
		trim.quad(f * Vector3(half + 0.05, 0.5, -out - 0.05), f * Vector3(-half - 0.05, 0.5, -out - 0.05), f * Vector3(-half, 0.63, -out), f * Vector3(half, 0.63, -out), CityMesh.shade(CONCRETE, 0.12))
		trim.kind = CityMesh.PAINT
		# Rust and rain run off the edge of the plinth.
		var wet := out + 0.305
		k.drip(f * Vector3(0.5, 0.1, -wet), f * Vector3(-0.3, 0.1, -wet), f * Vector3(-0.3, 0.5, -wet), f * Vector3(0.5, 0.5, -wet), 0.7)
		if side % 2 == 0:
			_pier_number(trim, f.translated_local(Vector3(0, 1.7, -out)), number)
	# Hatch and conduit on the side away from the rain pipe.
	var h := base * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.75, 0, 0))
	trim.trim_box(h, 0.16, 1.78, -0.015, 0.5, 0.66, 0.03, steel)
	CityLandmarks._plate(trim, h, -0.03, 0.35, 1.84, 2.38, -0.034, CityMesh.shade(steel, 0.2), CityMesh.PAINT)
	for n in 4:
		var x := -0.06 if n % 2 else 0.38
		var y := 1.81 if n < 2 else 2.41
		CityLandmarks._plate(trim, h, x - 0.016, x + 0.016, y - 0.016, y + 0.016, -0.035, dark)
	for n in 3:
		CityLandmarks._plate(trim, h, 0.04, 0.28, 1.92 + n * 0.06, 1.945 + n * 0.06, -0.038, dark)
	CityLandmarks._plate(trim, h, 0.0, 0.03, 2.14, 2.26, -0.038, dark)
	trim.trim_box(h, -0.36, 0.5, -0.0225, 0.05, top - 0.5, 0.045, Color("75797c"))
	trim.trim_box(h, -0.21, 2.1, -0.02, 0.25, 0.04, 0.04, Color("75797c"))
	for y: float in [1.3, 2.7]:
		trim.trim_box(h, -0.36, y, -0.025, 0.13, 0.05, 0.05, dark)
	k.drip(h * Vector3(0.4, 1.0, -0.03), h * Vector3(-0.08, 1.0, -0.03), h * Vector3(-0.08, 1.78, -0.03), h * Vector3(0.4, 1.78, -0.03), 0.8)


## Cast plate with the number of the pier in stencil bars. `f` stands at the middle of its lower edge.
static func _pier_number(trim: CityMesh, f: Transform3D, number: int) -> void:
	trim.trim_box(f, 0, 0, -0.012, 0.46, 0.32, 0.024, Color("5b5f63"))
	CityLandmarks._plate(trim, f, -0.2, 0.2, 0.03, 0.29, -0.028, CREAM)
	for place in 2:
		var figure: int = FIGURES[(number / 10 if place == 0 else number) % 10]
		var x := 0.085 if place == 0 else -0.085
		for bar in 7:
			if figure & (1 << bar) == 0:
				continue
			var w := 0.05
			var low := 0.0
			if bar in [0, 3, 6]:
				low = {0: 0.234, 3: 0.06, 6: 0.147}[bar]
				CityLandmarks._plate(trim, f, x - w, x + w, low, low + 0.026, -0.031, Color("3a3c42"))
			else:
				var edge := x - w if bar < 3 else x + w
				low = 0.166 if bar in [1, 5] else 0.079
				CityLandmarks._plate(trim, f, edge - 0.014, edge + 0.014, low, low + 0.075, -0.031, Color("3a3c42"))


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
		k.box(t, s * 1.305, 1.99, 4.55 - length / 2, 0.02, 0.07, length, TEAL)
		if nose:
			# Three slanted strokes carry the colour of the nose along the first bay, over an amber heel.
			for n in 3:
				var back := -2.45 + n * 0.36
				var w := 0.26 - n * 0.06
				var x := s * 1.312
				var v: Array[Vector3] = [Vector3(x, 0.36, back - 0.5), Vector3(x, 0.36, back - 0.5 + w), Vector3(x, 1.96, back + w), Vector3(x, 1.96, back)]
				if s > 0.0:
					v = [v[1], v[0], v[3], v[2]]
				k.quad(v[0], v[1], v[2], v[3], AMBER if n == 2 else TEAL)


## Pane with an id of its own in the colour, so its lights do not flicker while it moves.
static func _pane(k: CityMesh, s: float, x: float, z: float, w: float, low: float, high: float) -> void:
	k.kind = CityMesh.GLASS
	var a := Vector3(s * x, low, z + s * w / 2)
	var b := Vector3(s * x, low, z - s * w / 2)
	k.quad(a, b, b + Vector3(0, high - low, 0), a + Vector3(0, high - low, 0), Color(0.2, 0.2, 0.2))
	k.kind = CityMesh.PAINT
