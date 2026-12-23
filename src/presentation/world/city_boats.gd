class_name CityBoats
extends RefCounted
## Small craft and the loose gear of a working harbour. Every boat floats with its waterline
## on y = 0 and its bow towards -Z, so it can be scaled without sinking or flying.
## Builders called `*_rig` hold what is thinner than a hand and share the transform of their boat.

const INK := Color("3b313d")
const NAVY := Color("34508c")
const CREAM := Color("f4f1e6")
const TIMBER := Color("b9794f")
const DECK := Color("cf9a68")
const ROPE := Color("dcc88f")
const STEEL := Color("8d99a6")
const CORAL := Color("e2543b")
const AMBER := Color("f2b33d")
const TEAL := Color("2f8f98")
const NET := Color("3f9a8c")
## Planking between the outer and the inner skin.
const THICK := 0.075


## Lines of a hull as a surface: `u` runs from stem (0) to transom (1), `y` is height over the water.
class Hull:
	var length: float
	var beam: float
	var side: float
	var bow: float
	var keel: float
	var rake: float
	var taper: float
	var stations := PackedFloat32Array()

	func _init(long: float, wide: float, freeboard: float, bow_rise: float, draught: float, stem_rake: float, stern_taper: float, count: int) -> void:
		length = long
		beam = wide
		side = freeboard
		bow = bow_rise
		keel = -draught
		rake = stem_rake
		taper = stern_taper
		for i in count + 1:
			stations.append(pow(float(i) / count, 1.25))

	func sheer(u: float) -> float:
		return side + bow * pow(1.0 - u, 2.5) + bow * 0.12 * pow(u, 4.0)

	func half(u: float) -> float:
		if u < 0.55:
			return maxf(beam * 0.5 * pow(sin(u / 0.55 * PI * 0.5), 0.8), 0.03)
		return beam * 0.5 * (1.0 - taper * pow((u - 0.55) / 0.45, 2.0))

	func point(u: float, y: float, s: float, inset := 0.0) -> Vector3:
		var v := clampf((y - keel) / (sheer(u) - keel), 0.0, 1.0)
		# Sections go from a sharp flared bow to full round bilges.
		var x := half(u) * pow(v, lerpf(0.95, 0.27, smoothstep(0.0, 0.5, u)))
		var z := length * (u - 0.5) + rake * (1.0 - v) * pow(1.0 - u, 4.0) - length * 0.05 * (1.0 - v) * pow(u, 8.0)
		return Vector3(s * maxf(x - inset, 0.0), y, z)

	## Point of the inner skin, which stops at the inside of the transom.
	func inner(u: float, y: float, s: float) -> Vector3:
		return point(u, y, s, THICK) - Vector3(0, 0, THICK if u > 0.999 else 0.0)

	func normal(u: float, y: float, s: float) -> Vector3:
		var along := point(minf(u + 0.02, 1.0), y, s) - point(maxf(u - 0.02, 0.0), y, s)
		var up := point(u, minf(y + 0.03, sheer(u)), s) - point(u, y - 0.03, s)
		var n := along.cross(up).normalized()
		return n if n.x * s > 0.0 else -n

	## Frame lying on the planking with its front (-Z) facing out.
	func on_side(u: float, y: float, s: float, out := 0.0) -> Transform3D:
		var n := normal(u, y, s)
		var x := Vector3.UP.cross(-n).normalized()
		return Transform3D(Basis(x, (-n).cross(x), -n), point(u, y, s) + n * out)

	func at(z: float) -> float:
		return z / length + 0.5


static func _fishing_hull() -> Hull:
	return Hull.new(6.6, 2.4, 1.05, 0.72, 0.45, 0.7, 0.2, 11)


static func _skiff_hull() -> Hull:
	return Hull.new(4.7, 1.75, 0.66, 0.42, 0.3, 0.5, 0.16, 9)


static func _sail_hull() -> Hull:
	return Hull.new(6.4, 2.1, 0.86, 0.4, 0.4, 0.95, 0.34, 11)


static func _punt_hull() -> Hull:
	return Hull.new(4.8, 1.32, 0.56, 0.3, 0.22, 0.45, 0.4, 10)


## Bow and stern points where a mooring line is made fast.
static func cleats(kind: String) -> Array[Vector3]:
	var h: Hull = {"boat": _fishing_hull, "boat_skiff": _skiff_hull, "boat_sail": _sail_hull}[kind].call()
	return [h.point(0.06, h.sheer(0.06), 1.0) + Vector3(0, 0.08, 0), h.point(0.96, h.sheer(0.96), 1.0) + Vector3(0, 0.08, 0)]


# --- Boats ---------------------------------------------------------------------------------

## Inshore fishing boat: raised foredeck, working deck with winch and net, wheelhouse aft.
static func fishing_boat() -> CityMesh:
	var k := CityMesh.new()
	var h := _fishing_hull()
	var t := Transform3D.IDENTITY
	_hull(k, h, 0.35, [Vector2(1, 0), Vector2(0.6, 0.02), Vector2(0, 0.17), Vector2(0, -0.2)], [CREAM, CREAM, NAVY, Color("9c4436")], Color("dfe3dc"), DECK)
	_rail(k, h, Vector2(1, -0.03), 0.06, 0.12, 0.1, NAVY)
	_rail(k, h, Vector2(0.62, 0.0), 0.055, 0.0, 0.08, TIMBER)
	_foredeck(k, h, 0.28, 0.16, 0.35, Color("dbb083"), Color("dfe3dc"))
	k.box(_at(0.0, 1.2, -1.95), 0, 0, 0, 0.5, 0.12, 0.42, CREAM)
	k.box(_at(0.0, 1.32, -1.95), 0, 0, 0, 0.56, 0.05, 0.48, NAVY)
	_rod(k, Vector3(0, 1.3, -2.55), Vector3(0, 1.72, -2.55), 0.055, 6, STEEL)
	k.box(t, 0, 1.6, -2.55, 0.34, 0.06, 0.07, STEEL)
	k.box(t, 0, -0.35, h.length * 0.5 + 0.12, 0.07, 0.95, 0.3, NAVY)
	_wheelhouse(k)
	# Mast, boom and winch work the net over the open deck.
	k.cylinder(_at(0, 0.35, 0.22), 0.085, 0.05, 4.1, 7, Color("e9e2cf"))
	k.box(t, 0, 3.55, 0.22, 0.9, 0.07, 0.08, Color("e9e2cf"))
	_rod(k, Vector3(0, 1.45, 0.12), Vector3(0, 3.05, -2.25), 0.055, 6, AMBER)
	k.box(t, 0, 2.86, -2.22, 0.12, 0.2, 0.14, INK)
	k.box(t, 0, 1.3, 0.2, 0.26, 0.24, 0.26, STEEL)
	_winch(k, _at(0, 0.35, -0.28))
	_heap(k, _at(0.12, 0.35, -1.02, 0.4), Vector3(0.39, 0.42, 0.38), 9, 3, NET, 3)
	for i in 5:
		var a := 0.6 + i * 1.15
		_float(k, Vector3(0.12 + cos(a) * 0.3, 0.6 + (i % 2) * 0.1, -1.02 + sin(a) * 0.29), 0.085, AMBER if i % 2 else CORAL)
	_tray(k, _at(-0.43, 0.35, -0.68, 0.05), Vector3(0.46, 0.2, 0.34), Color("4f8fc4"), 3)
	_tray(k, _at(-0.42, 0.55, -0.68, -0.05), Vector3(0.46, 0.2, 0.34), Color("e9e4d6"), 4)
	_coil(k, _at(0.42, 0.35, 2.5), 0.24, 3, 9, ROPE)
	_tray(k, _at(-0.4, 0.35, 2.52, 1.5), Vector3(0.52, 0.2, 0.36), CORAL, 0)
	for s: float in [-1.0, 1.0]:
		for u: float in [0.42, 0.74]:
			_ring(k, h.on_side(u, 0.55, s, 0.07), 0.2, 0.085, 8, Color("3a3840"), Color("3a3840"))
	return k


static func fishing_rig() -> CityMesh:
	var k := CityMesh.new()
	var h := _fishing_hull()
	var head := Vector3(0, 4.35, 0.22)
	var stem := Vector3(0, 1.78, -3.2)
	# The shrouds come down ahead of the wheelhouse: abreast of it they ran through its roof.
	for a: Vector3 in [stem, Vector3(-1.02, 1.1, -0.4), Vector3(1.02, 1.1, -0.4)]:
		_rod(k, a, head, 0.014, 4, INK)
	_rod(k, Vector3(0, 3.0, -2.2), Vector3(0, 3.6, 0.22), 0.014, 4, INK)
	_rod(k, Vector3(0, 2.86, -2.22), Vector3(0, 2.05, -2.22), 0.012, 4, INK)
	k.box(Transform3D.IDENTITY, 0, 1.92, -2.22, 0.06, 0.14, 0.06, AMBER)
	_pennants(k, head, stem, 7)
	_rod(k, head, Vector3(0, 2.36, 1.95), 0.014, 4, INK)
	_pennants(k, head, Vector3(0, 2.36, 1.95), 4)
	# Roof rail and grab rails.
	var roof: Array[Vector3] = [Vector3(-0.68, 2.36, 0.62), Vector3(0.68, 2.36, 0.62), Vector3(0.68, 2.36, 1.86), Vector3(-0.68, 2.36, 1.86)]
	for i in 4:
		var a := roof[i]
		var b := roof[(i + 1) % 4]
		_rod(k, a + Vector3(0, 0.2, 0), b + Vector3(0, 0.2, 0), 0.016, 4, STEEL)
		_rod(k, a, a + Vector3(0, 0.2, 0), 0.016, 4, STEEL)
	for s: float in [-1.0, 1.0]:
		_rod(k, Vector3(s * 0.73, 1.28, 0.6), Vector3(s * 0.73, 1.28, 1.8), 0.016, 4, STEEL)
		# Pulpit rail around the foredeck.
		var last := Vector3(0, 2.12, -3.1)
		for u: float in [0.08, 0.17, 0.27]:
			var foot := h.point(u, h.sheer(u), s, 0.05) + Vector3(0, 0.06, 0)
			var top := foot + Vector3(0, 0.36, 0)
			_rod(k, foot, top, 0.017, 4, STEEL)
			_rod(k, last, top, 0.017, 4, STEEL)
			last = top
		# Wave badge where a name would be painted.
		var badge := h.on_side(0.2, 1.08, s, 0.012)
		k.kind = CityMesh.PLAIN
		for i in 3:
			var x := (i - 1) * 0.17
			k.tri(badge * Vector3(x + 0.1, -0.05, 0), badge * Vector3(x - 0.1, -0.05, 0), badge * Vector3(x + 0.04, 0.09, 0), TEAL)
		k.quad(badge * Vector3(0.3, -0.1, 0), badge * Vector3(-0.3, -0.1, 0), badge * Vector3(-0.3, -0.07, 0), badge * Vector3(0.3, -0.07, 0), AMBER)
		k.kind = CityMesh.PAINT
		for u: float in [0.42, 0.74]:
			var hang := h.on_side(u, 0.62, s, 0.1).origin
			_rod(k, hang, h.point(u, h.sheer(u), s) + Vector3(s * 0.03, 0.07, 0), 0.014, 4, ROPE)
	_anchor(k, Transform3D(Basis(Vector3.RIGHT, 1.45), Vector3(0.28, 1.42, -2.1)), 0.62, STEEL)
	_rod(k, Vector3(0.1, 2.36, 0.95), Vector3(0.1, 3.3, 0.95), 0.012, 4, INK)
	return k


static func _wheelhouse(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var z0 := 0.5
	var z1 := 1.95
	var mid := (z0 + z1) * 0.5
	k.walls(t, 0, 0.35, mid, 1.36, 1.9, z1 - z0, Color("d9d3c6"), Color("fbf7ea"), CityMesh.PAINT)
	k.box(t, 0, 0.35, mid, 1.42, 0.2, z1 - z0 + 0.06, NAVY)
	k.box(t, 0, 2.2, mid - 0.06, 1.68, 0.09, z1 - z0 + 0.42, CORAL)
	k.box(t, 0, 2.29, mid - 0.02, 1.46, 0.07, z1 - z0 + 0.16, CityMesh.shade(CORAL, 0.14))
	for x: float in [-0.43, 0.0, 0.43]:
		_window(k, _at(x, 1.7, z0), 0.38, 0.56, NAVY)
	for s: float in [-1.0, 1.0]:
		var turn := Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * 0.68, 1.7, 0))
		_window(k, turn.translated(Vector3(0, 0, 0.86)), 0.5, 0.56, NAVY)
		_window(k, turn.translated(Vector3(0, 0, 1.5)), 0.5, 0.56, NAVY)
		_ring(k, turn.translated(Vector3(0, -0.72, 1.2)), 0.2, 0.065, 8, Color("f7f2e6"), CORAL)
		k.box(t, s * 0.72, 2.08, 0.62, 0.07, 0.1, 0.12, CORAL if s < 0.0 else Color("3fae74"))
	# Door in the aft wall with its porthole and handle.
	var back := Transform3D(Basis(Vector3.UP, PI), Vector3(-0.22, 0, z1))
	k.trim_box(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), 0.22, 0.5, -z1 - 0.02, 0.7, 1.56, 0.05, NAVY)
	k.trim_box(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), 0.22, 0.55, -z1 - 0.04, 0.58, 1.45, 0.05, TIMBER)
	_window(k, back.translated(Vector3(0, 1.65, 0.06)), 0.34, 0.38, CREAM)
	k.box(t, 0.0, 1.18, z1 + 0.09, 0.06, 0.14, 0.05, AMBER)
	_window(k, Transform3D(Basis(Vector3.UP, PI), Vector3(0.4, 1.7, z1)), 0.36, 0.5, NAVY)
	# Roof gear: search lamp, scanner bar, horn and the exhaust stack.
	k.cylinder(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-0.42, 2.52, 0.72)), 0.09, 0.13, 0.2, 7, STEEL, false)
	k.kind = CityMesh.PLAIN
	k.cylinder(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-0.42, 2.52, 0.54)), 0.12, 0.09, 0.02, 7, Color("fff0b8"))
	k.kind = CityMesh.PAINT
	k.box(t, -0.42, 2.34, 0.66, 0.06, 0.14, 0.06, INK)
	k.cylinder(_at(0.1, 2.36, 1.05), 0.12, 0.09, 0.22, 7, CREAM)
	k.beam(Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.1, 2.63, 1.05)), Vector3(0.86, 0.1, 0.12), CREAM)
	k.cylinder(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.45, 2.44, 0.86)), 0.035, 0.1, 0.34, 6, AMBER, true)
	k.cylinder(_at(0.5, 0.35, 2.06), 0.065, 0.065, 2.5, 6, STEEL)
	k.cylinder(_at(0.5, 2.5, 2.06), 0.09, 0.09, 0.34, 6, INK)


## Open workboat with thwarts and an outboard motor.
static func skiff() -> CityMesh:
	var k := CityMesh.new()
	var h := _skiff_hull()
	_hull(k, h, 0.18, [Vector2(1, 0), Vector2(0.55, 0.04), Vector2(0, 0.1), Vector2(0, -0.16)], [Color("f1ede0"), Color("e6e2d6"), TEAL, Color("4b5a63")], Color("e4d9c0"), DECK)
	_rail(k, h, Vector2(1, -0.02), 0.05, 0.11, 0.075, TIMBER)
	_rail(k, h, Vector2(0.72, 0.0), 0.045, 0.0, 0.06, TEAL)
	_foredeck(k, h, 0.22, 0.1, 0.18, Color("dbb083"), Color("e4d9c0"))
	for z: float in [-0.55, 0.55, 1.75]:
		_thwart(k, h, z, 0.46, 0.3, TIMBER)
	_ribs(k, h, [0.34, 0.48, 0.7, 0.82], 0.18, Color("c9b48c"))
	# Outboard clamped to the transom.
	var stern := h.point(1.0, h.sheer(1.0), 1.0).z
	var t := Transform3D(Basis(Vector3.UP, 0.12), Vector3(0, 0, stern))
	k.box(t, 0, 0.5, 0.06, 0.3, 0.34, 0.24, STEEL)
	k.box(t, 0, 0.84, 0.18, 0.34, 0.3, 0.5, CORAL)
	k.box(t, 0, 1.14, 0.18, 0.28, 0.08, 0.42, Color("f7f2e6"))
	k.box(t, 0, -0.3, 0.24, 0.12, 1.15, 0.2, INK)
	k.strut(t * Vector3(0, 0.92, -0.05), t * Vector3(0.05, 1.0, -0.55), 0.06, 0.06, INK)
	k.box(_at(0.42, 0.18, 1.2), 0, 0, 0, 0.26, 0.3, 0.38, CORAL)
	k.box(_at(0.42, 0.48, 1.2), 0, 0, 0, 0.08, 0.06, 0.2, INK)
	_tray(k, _at(-0.18, 0.18, 0.02, 0.1), Vector3(0.56, 0.22, 0.4), Color("4f8fc4"), 4)
	_heap(k, _at(0.05, 0.18, 1.18, 0.4), Vector3(0.34, 0.3, 0.32), 8, 2, NET, 5)
	for i in 3:
		_float(k, Vector3(-0.12 + i * 0.16, 0.42, 1.02 + (i % 2) * 0.2), 0.07, AMBER)
	_coil(k, _at(0.0, 0.92, -1.72), 0.17, 2, 8, ROPE)
	k.cylinder(_at(-0.2, 0.18, -0.93), 0.12, 0.16, 0.26, 7, STEEL, false)
	for s: float in [-1.0, 1.0]:
		_oar(k, Vector3(s * 0.52, 0.56, 1.3), Vector3(s * 0.36, 0.6, -1.2))
		_fender(k, h, 0.6, s)
	return k


static func skiff_rig() -> CityMesh:
	var k := CityMesh.new()
	var h := _skiff_hull()
	rope(k, Vector3(0, 0.98, -2.3), Vector3(0.12, -0.1, -3.0), 0.12, 4, 0.016, ROPE)
	for s: float in [-1.0, 1.0]:
		_rowlock(k, h, 0.55, s)
		rope(k, h.point(0.6, 0.45, s) + Vector3(s * 0.1, 0, 0), h.point(0.6, h.sheer(0.6), s) + Vector3(-s * 0.02, 0.06, 0), 0.0, 1, 0.014, ROPE)
	_rod(k, Vector3(-0.35, 0.44, -0.93), Vector3(-0.2, 0.6, -0.93), 0.01, 4, INK)
	_rod(k, Vector3(-0.2, 0.6, -0.93), Vector3(-0.05, 0.44, -0.93), 0.01, 4, INK)
	rope(k, Vector3(0.42, 0.52, 1.35), Vector3(0.1, 0.8, 2.35), 0.2, 5, 0.014, INK)
	return k


## Day sailer with a low cabin, benches in the cockpit and the sail furled along the boom.
static func sailing_boat() -> CityMesh:
	var k := CityMesh.new()
	var h := _sail_hull()
	var t := Transform3D.IDENTITY
	_hull(k, h, 0.3, [Vector2(1, 0), Vector2(0.62, 0.02), Vector2(0, 0.14), Vector2(0, -0.2)], [Color("f6f2e8"), Color("f1ecdf"), CORAL, Color("40586a")], Color("efe6d2"), DECK)
	_rail(k, h, Vector2(1, -0.02), 0.045, 0.12, 0.075, TIMBER)
	_foredeck(k, h, 0.62, 0.05, 0.3, Color("e6c79b"), Color("efe6d2"))
	# Cabin trunk with a sloped front.
	var low := 0.84
	var roof := 1.32
	var plan: Array[Vector3] = [Vector3(-0.3, low, -1.55), Vector3(0.3, low, -1.55), Vector3(0.62, low, 0.72), Vector3(-0.62, low, 0.72)]
	var top: Array[Vector3] = [Vector3(-0.26, roof - 0.08, -1.2), Vector3(0.26, roof - 0.08, -1.2), Vector3(0.55, roof, 0.72), Vector3(-0.55, roof, 0.72)]
	for i in 4:
		k.quad2(plan[(i + 1) % 4], plan[i], top[i], top[(i + 1) % 4], Color("d8d0bf"), Color("fbf7ea"))
	k.quad(top[3], top[2], top[1], top[0], Color("e6c79b"))
	k.box(t, 0, roof - 0.02, 0.28, 0.6, 0.07, 0.66, TIMBER)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.7, -0.15, 0.4]:
			var x := lerpf(0.3, 0.62, (z + 1.55) / 2.27) - 0.02
			_window(k, Transform3D(Basis(Vector3.UP, -s * (PI * 0.5 - 0.14)), Vector3(s * x, 1.08, z)), 0.34, 0.2, AMBER)
		# Cockpit bench along each side.
		var inside := s * 0.3
		for i in 3:
			var a := h.inner(h.at(0.74 + i * 0.6), 0.64, s)
			var b := h.inner(h.at(1.34 + i * 0.6), 0.64, s)
			_skin(k, [Vector3(inside, 0.64, a.z), Vector3(inside, 0.64, b.z), b, a], Vector3.UP, TIMBER, Vector2(0.6, a.distance_to(Vector3(inside, 0.64, a.z))))
		_skin(k, [Vector3(inside, 0.3, 0.74), Vector3(inside, 0.3, 2.54), Vector3(inside, 0.64, 2.54), Vector3(inside, 0.64, 0.74)], Vector3(-s, 0, 0), Color("dccfb4"), Vector2(1.8, 0.34))
		_skin(k, [Vector3(inside, 0.3, 2.54), h.inner(h.at(2.54), 0.3, s), h.inner(h.at(2.54), 0.64, s), Vector3(inside, 0.64, 2.54)], Vector3.BACK, Color("dccfb4"), Vector2(0.4, 0.34))
		k.box(t, s * 0.5, 0.64, 1.2, 0.36, 0.08, 0.62, TEAL)
		_fender(k, h, 0.5, s)
		_fender(k, h, 0.76, s)
	k.trim_box(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), 0, 0.36, -0.755, 0.5, 0.86, 0.05, TIMBER)
	# Rudder and tiller.
	k.box(t, 0, -0.4, 3.32, 0.07, 1.2, 0.34, TIMBER)
	k.strut(Vector3(0, 0.92, 3.4), Vector3(0.1, 1.02, 2.3), 0.055, 0.06, Color("8a5238"))
	# Mast, boom and the furled sail under its cover.
	k.cylinder(_at(0, 0.84, -0.86), 0.07, 0.045, 6.1, 7, Color("e0b87f"))
	k.box(t, 0, 4.7, -0.86, 0.8, 0.055, 0.07, Color("e0b87f"))
	_rod(k, Vector3(0, 1.78, -0.84), Vector3(0, 1.86, 2.3), 0.05, 6, Color("e0b87f"))
	var steps := 7
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		var ra := 0.1 + 0.1 * sin(PI * minf(a * 1.1 + 0.18, 1.0)) - (0.03 if i % 2 else 0.0)
		var rb := 0.1 + 0.1 * sin(PI * minf(b * 1.1 + 0.18, 1.0)) - (0.0 if i % 2 else 0.03)
		var from := Vector3(0, 1.92, -0.74).lerp(Vector3(0, 1.98, 2.2), a)
		var to := Vector3(0, 1.92, -0.74).lerp(Vector3(0, 1.98, 2.2), b)
		k.cylinder(_along(from, to), ra, rb, from.distance_to(to), 7, Color("f3ead6") if i % 2 else Color("fbf5e6"), i == steps - 1)
	_coil(k, _at(-0.2, 1.17, -2.0), 0.16, 2, 8, ROPE)
	return k


static func sailing_rig() -> CityMesh:
	var k := CityMesh.new()
	var h := _sail_hull()
	var head := Vector3(0, 6.85, -0.86)
	var stem := Vector3(0, 1.3, -3.12)
	_rod(k, stem, head, 0.013, 4, INK)
	_rod(k, Vector3(0, 0.98, 3.15), head, 0.013, 4, INK)
	_pennants(k, head, stem, 9)
	for s: float in [-1.0, 1.0]:
		var foot := h.point(0.42, h.sheer(0.42), s)
		_rod(k, foot, Vector3(s * 0.4, 4.73, -0.86), 0.013, 4, INK)
		_rod(k, Vector3(s * 0.4, 4.73, -0.86), head, 0.013, 4, INK)
		var last := Vector3(0, 1.78, -3.05)
		for u: float in [0.1, 0.3, 0.5, 0.7, 0.95]:
			var base := h.point(u, h.sheer(u), s, 0.04) + Vector3(0, 0.05, 0)
			var tip := base + Vector3(0, 0.46, 0)
			_rod(k, base, tip, 0.015, 4, STEEL)
			_rod(k, last, tip, 0.01, 4, STEEL)
			last = tip
		rope(k, h.point(0.5, 0.5, s) + Vector3(s * 0.1, 0, 0), h.point(0.5, h.sheer(0.5), s) + Vector3(0, 0.06, 0), 0.0, 1, 0.014, ROPE)
		rope(k, h.point(0.76, 0.5, s) + Vector3(s * 0.1, 0, 0), h.point(0.76, h.sheer(0.76), s) + Vector3(0, 0.06, 0), 0.0, 1, 0.014, ROPE)
	for i in 5:
		var p := Vector3(0, 1.92, -0.74).lerp(Vector3(0, 1.98, 2.2), 0.12 + i * 0.18)
		_ring(k, Transform3D(Basis(), p), 0.19, 0.02, 7, TEAL, TEAL, false)
	rope(k, Vector3(0, 1.8, 2.2), Vector3(0, 0.7, 2.6), 0.0, 1, 0.014, ROPE)
	return k


## Canal rowing boat: clinker sides, ribs, thwarts, oars in and a little cargo.
static func rowboat() -> CityMesh:
	var k := CityMesh.new()
	var h := _punt_hull()
	var side := Color("b0714c")
	_hull(k, h, 0.13, [Vector2(1, 0), Vector2(0.66, 0.02), Vector2(0.3, 0.02), Vector2(0, -0.12)], [Color("f1e3c6"), side, CityMesh.shade(side, -0.18), CityMesh.shade(side, -0.4)], Color("d6a36e"), Color("d9ae74"))
	_rail(k, h, Vector2(1, -0.02), 0.045, 0.1, 0.06, Color("8a5238"))
	_foredeck(k, h, 0.2, 0.07, 0.13, Color("c98f5c"), Color("d6a36e"))
	_ribs(k, h, [0.3, 0.42, 0.54, 0.66, 0.78, 0.9], 0.13, Color("a9714a"))
	for z: float in [-0.75, 0.45, 1.6]:
		_thwart(k, h, z, 0.36, 0.26, Color("8a5238"))
	for s: float in [-1.0, 1.0]:
		_oar(k, Vector3(s * 0.4, 0.46, 1.75), Vector3(s * 0.24, 0.46, -1.15))
	_rod(k, Vector3(0.02, 0.47, 2.1), Vector3(-0.06, 0.5, -1.5), 0.028, 5, Color("e0bd85"))
	# Bow lantern, cushion and the day's errands.
	var lamp := _at(0, 0.76, -1.88)
	k.box(lamp, 0, 0, 0, 0.17, 0.04, 0.17, INK)
	k.kind = CityMesh.PLAIN
	k.box(lamp, 0, 0.04, 0, 0.12, 0.17, 0.12, Color("ffe6a0"))
	k.kind = CityMesh.PAINT
	k.cylinder(lamp.translated(Vector3(0, 0.21, 0)), 0.13, 0.03, 0.09, 6, CORAL)
	k.box(_at(0, 0.43, 1.6), 0, 0, 0, 0.42, 0.08, 0.28, TEAL)
	_tray(k, _at(0.13, 0.13, 1.02, 0.12), Vector3(0.4, 0.22, 0.32), Color("cf9a68"), 0)
	for i in 4:
		_float(k, Vector3(0.03 + (i % 2) * 0.19, 0.33, 0.95 + (i / 2) * 0.14), 0.085, AMBER if i % 3 else CORAL)
	k.cylinder(_at(-0.24, 0.13, 0.98), 0.13, 0.18, 0.2, 8, Color("d9b36c"), false)
	k.cylinder(_at(-0.24, 0.27, 0.98), 0.17, 0.1, 0.07, 8, Color("8fbf5a"))
	_coil(k, _at(0, 0.13, -1.15), 0.15, 2, 8, ROPE)
	return k


static func rowboat_rig() -> CityMesh:
	var k := CityMesh.new()
	var h := _punt_hull()
	for s: float in [-1.0, 1.0]:
		_rowlock(k, h, 0.56, s)
	rope(k, Vector3(0, 0.84, -2.36), Vector3(0.1, -0.08, -2.75), 0.1, 4, 0.015, ROPE)
	rope(k, Vector3(0, 0.84, -2.36), Vector3(0, 0.2, -1.2), 0.1, 4, 0.015, ROPE)
	for i in 6:
		# Wicker handle of the basket.
		var a := PI * i / 6
		var b := PI * (i + 1) / 6
		_rod(k, Vector3(-0.24 + cos(a) * 0.17, 0.33 + sin(a) * 0.2, 0.98), Vector3(-0.24 + cos(b) * 0.17, 0.33 + sin(b) * 0.2, 0.98), 0.012, 4, Color("b98a4a"))
	return k


# --- Quay gear -----------------------------------------------------------------------------

## Trawl net dumped on its tarpaulin, float line on top.
static func net_pile() -> CityMesh:
	var k := CityMesh.new()
	k.box(_at(0, 0, 0, 0.1), 0, 0, 0, 2.1, 0.03, 1.5, Color("5f7fa8"))
	_heap(k, _at(-0.42, 0.02, 0.08), Vector3(0.52, 0.62, 0.5), 13, 4, NET, 7)
	_heap(k, _at(0.12, 0.02, -0.14, 0.8), Vector3(0.54, 0.44, 0.44), 13, 3, CityMesh.shade(NET, 0.12), 9)
	_heap(k, _at(0.58, 0.02, 0.16, 0.3), Vector3(0.4, 0.3, 0.42), 11, 3, Color("d8b04a"), 4)
	# Floats lie on the folds, never in the air beside them.
	for item: Array in [[Vector3(-0.42, 0.02, 0.08), Vector3(0.52, 0.62, 0.5)], [Vector3(0.12, 0.02, -0.14), Vector3(0.49, 0.44, 0.49)], [Vector3(0.58, 0.02, 0.16), Vector3(0.41, 0.3, 0.41)]]:
		for i in 3:
			var lat := 0.35 + 0.25 * i
			var lon: float = item[0].x * 5.0 + i * 1.7
			_float(k, item[0] + Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon)) * item[1], 0.08, [AMBER, CORAL, CREAM][i % 3])
	return k


## Five round-topped fish traps, stacked and lashed.
static func trap_stack() -> CityMesh:
	var k := CityMesh.new()
	for item: Array in [[-0.42, 0.0, 0.0, 0.03], [0.42, 0.0, 0.02, -0.05], [-0.4, 0.44, 0.02, -0.04], [0.42, 0.44, 0.0, 0.06], [0.02, 0.88, 0.0, 0.1]]:
		_trap(k, _at(item[0], item[1], item[2], item[3]), NET if item[1] != 0.44 else Color("5b83b8"))
	_float(k, Vector3(-0.62, 0.95, -0.1), 0.12, CORAL)
	_float(k, Vector3(-0.38, 0.95, 0.12), 0.12, AMBER)
	_coil(k, _at(0.6, 0.88, 0.05), 0.15, 2, 8, ROPE)
	return k


static func _trap(k: CityMesh, t: Transform3D, net: Color) -> void:
	var arc: Array[Vector2] = [Vector2(0.38, 0.05), Vector2(0.36, 0.24), Vector2(0.2, 0.4), Vector2(-0.2, 0.4), Vector2(-0.36, 0.24), Vector2(-0.38, 0.05)]
	k.box(t, 0, 0, 0, 0.8, 0.05, 1.0, TIMBER)
	for i in arc.size() - 1:
		var a := arc[i]
		var b := arc[i + 1]
		var n := Vector3(b.y - a.y, a.x - b.x, 0)
		for j in 2:
			var z0 := -0.48 + j * 0.48
			_skin(k, [t * Vector3(a.x, a.y, z0), t * Vector3(a.x, a.y, z0 + 0.48), t * Vector3(b.x, b.y, z0 + 0.48), t * Vector3(b.x, b.y, z0)],
				t.basis * n.normalized(), net if (i + j) % 2 else CityMesh.shade(net, -0.12), Vector2(0.48, a.distance_to(b)))
		for z: float in [-0.46, 0.46]:
			# Bent hoop: only its outward face is ever seen.
			var s := signf(z)
			var up := n.normalized() * 0.018
			var p: Array[Vector3] = [Vector3(a.x, a.y, z) + up, Vector3(b.x, b.y, z) + up, Vector3(b.x, b.y, z) - up, Vector3(a.x, a.y, z) - up]
			var deep := Vector3(0, 0, 0.025)
			_skin(k, [t * (p[0] + deep * s), t * (p[1] + deep * s), t * (p[2] + deep * s), t * (p[3] + deep * s)], t.basis.z * s, TIMBER, Vector2(0, 0.06))
	# Dark mouth of the funnel at both ends.
	for s: float in [-1.0, 1.0]:
		var face := t * Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(0, 0, s * 0.45))
		k.quad(face * Vector3(0.37, 0.05, 0), face * Vector3(-0.37, 0.05, 0), face * Vector3(-0.35, 0.25, 0), face * Vector3(0.35, 0.25, 0), CityMesh.shade(net, -0.3))
		k.quad(face * Vector3(0.35, 0.25, 0), face * Vector3(-0.35, 0.25, 0), face * Vector3(-0.2, 0.4, 0), face * Vector3(0.2, 0.4, 0), CityMesh.shade(net, -0.3))
		_ring(k, face.translated_local(Vector3(0, 0.21, 0)), 0.12, 0.03, 6, ROPE, ROPE)


## Marker buoys and round floats waiting for the next trip.
static func buoys() -> CityMesh:
	var k := CityMesh.new()
	k.ball(_at(-0.34, 0.33, 0.02), Vector3.ONE * 0.34, 9, 6, CityMesh.shade(CORAL, -0.2), CORAL)
	k.cylinder(_at(-0.34, 0.64, 0.02), 0.08, 0.06, 0.12, 6, INK)
	k.ball(_at(0.32, 0.25, -0.22), Vector3.ONE * 0.26, 8, 5, CityMesh.shade(AMBER, -0.2), AMBER)
	k.cylinder(_at(0.32, 0.48, -0.22), 0.07, 0.05, 0.1, 6, INK)
	# Dan buoy: pole through a float, flag on top, leaning on its weight.
	var t := Transform3D(Basis(Vector3.FORWARD, 0.14), Vector3(0.24, 0, 0.3))
	k.cylinder(t, 0.16, 0.12, 0.14, 7, INK)
	k.cylinder(t.translated_local(Vector3(0, 0.14, 0)), 0.03, 0.03, 2.1, 5, Color("e9e2cf"))
	k.cylinder(t.translated_local(Vector3(0, 0.55, 0)), 0.09, 0.19, 0.2, 8, CREAM, false)
	k.cylinder(t.translated_local(Vector3(0, 0.75, 0)), 0.19, 0.09, 0.2, 8, CORAL)
	for turn: float in [0.0, PI]:
		var side := Vector3(0, 0, 0.004 if turn == 0.0 else -0.004)
		var p: Array[Vector3] = [Vector3(0.03, 1.75, 0), Vector3(0.03, 2.2, 0), Vector3(0.5, 2.02, 0)]
		if turn == 0.0:
			k.tri(t * (p[0] + side), t * (p[2] + side), t * (p[1] + side), AMBER)
		else:
			k.tri(t * (p[0] + side), t * (p[1] + side), t * (p[2] + side), AMBER)
	_coil(k, _at(-0.3, 0, 0.55), 0.2, 2, 9, ROPE)
	return k


## Life-ring station with a little gabled roof and a throwing line.
static func ring_post() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.box(t, 0, 0, 0, 0.34, 0.1, 0.34, Color("a9a6a2"))
	k.box(t, 0, 0.1, 0, 0.12, 1.95, 0.12, CREAM)
	k.box(t, 0, 0.88, -0.09, 0.78, 0.86, 0.05, TEAL)
	_ring(k, _at(0, 1.32, -0.15), 0.27, 0.085, 12, Color("f7f2e6"), CORAL)
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		k.box(t, cos(a) * 0.27, 1.27 + sin(a) * 0.27, -0.2, 0.09, 0.09, 0.09, INK)
	for s: float in [-1.0, 1.0]:
		k.strut(Vector3(s * 0.5, 1.84, -0.06), Vector3(0, 2.14, -0.06), 0.46, 0.05, CORAL, Vector3.UP)
	k.box(t, 0, 2.12, -0.06, 0.08, 0.06, 0.5, CREAM)
	_ring(k, _at(0, 0.62, -0.09), 0.13, 0.05, 8, ROPE, ROPE)
	k.box(t, 0, 0.7, -0.09, 0.07, 0.07, 0.12, INK)
	return k


## Morning's catch on a pallet: boxes of fish with ice, empties behind.
static func fish_crates() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	for z: float in [-0.42, 0.0, 0.42]:
		k.box(t, 0, 0, z, 1.2, 0.09, 0.1, TIMBER)
	for i in 5:
		k.box(t, -0.5 + i * 0.25, 0.09, 0, 0.19, 0.035, 1.0, Color("c98f5c"))
	var size := Vector3(0.56, 0.2, 0.42)
	var blue := Color("4f8fc4")
	_tray(k, _at(-0.29, 0.125, -0.24, 0.03), size, blue, 5)
	_tray(k, _at(0.3, 0.125, -0.24, -0.04), size, Color("e9e4d6"), 5)
	for i in 4:
		_tray(k, _at(-0.29 + (i % 2) * 0.02, 0.125 + i * 0.2, 0.25, 0.05 * (i % 3 - 1)), size, [blue, Color("e9e4d6"), blue, CORAL][i], 4 if i == 3 else -1)
	for i in 2:
		_tray(k, _at(0.31, 0.125 + i * 0.2, 0.25, -0.05 * i), size, [CORAL, blue][i], 5 if i == 1 else -1)
	return k


## Two-wheeled market cart loaded with a basket, a barrel and boxes.
static func hand_cart() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3.ZERO)
	k.box(t, 0, 0.56, 0, 0.94, 0.06, 1.5, Color("c98f5c"))
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.45, 0.62, 0, 0.05, 0.2, 1.5, TEAL)
		k.strut(t * Vector3(s * 0.4, 0.55, 0.7), t * Vector3(s * 0.34, 0.72, 1.65), 0.06, 0.06, TIMBER)
		k.strut(t * Vector3(s * 0.36, 0.56, -0.62), Vector3(s * 0.36, 0, -0.66), 0.07, 0.07, TIMBER)
		var hub := Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * 0.56, 0.4, 0.1))
		_ring(k, hub, 0.36, 0.045, 10, INK, INK, false)
		for i in 4:
			var d := Vector3(0, cos(i * PI / 4), sin(i * PI / 4)) * 0.35
			k.strut(hub.origin - d, hub.origin + d, 0.045, 0.045, AMBER, Vector3.RIGHT)
		k.cylinder(hub * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, 0.05)), 0.08, 0.06, 0.12, 7, CORAL)
	k.box(t, 0, 0.62, -0.74, 0.94, 0.2, 0.05, TEAL)
	k.strut(Vector3(-0.54, 0.4, 0.1), Vector3(0.54, 0.4, 0.1), 0.06, 0.06, INK)
	k.strut(t * Vector3(-0.38, 0.72, 1.65), t * Vector3(0.38, 0.72, 1.65), 0.055, 0.055, TIMBER)
	var bed := t.translated_local(Vector3(0, 0.62, 0))
	_tray(k, bed * _at(0.12, 0, -0.42, 0.06), Vector3(0.56, 0.2, 0.42), Color("4f8fc4"), -1)
	_tray(k, bed * _at(0.12, 0.2, -0.42, -0.05), Vector3(0.56, 0.2, 0.42), Color("e9e4d6"), 5)
	k.cylinder(bed * _at(-0.16, 0, 0.3), 0.19, 0.25, 0.3, 9, Color("d9b36c"), false)
	k.cylinder(bed * _at(-0.16, 0.24, 0.3), 0.23, 0.08, 0.12, 9, Color("8fbf5a"))
	_coil(k, bed * _at(0.26, 0, 0.42), 0.16, 2, 8, ROPE)
	return k


## Dinghy drying keel up on two trestles, fresh paint pot beside it.
static func upturned_dinghy() -> CityMesh:
	var k := CityMesh.new()
	var h := Hull.new(3.1, 1.3, 0.3, 0.2, 0.24, 0.35, 0.18, 8)
	var hull := CityMesh.new()
	_hull(hull, h, -0.05, [Vector2(1, 0), Vector2(0, 0.1), Vector2(0, -0.1), Vector2(0, -0.2)], [CREAM, TEAL, TEAL, Color("2a7f88")], Color("d6a36e"), Color("c98f5c"))
	_rail(hull, h, Vector2(1, -0.02), 0.045, 0.1, 0.06, TIMBER)
	hull.box(Transform3D.IDENTITY, 0, -0.29, 0.25, 0.06, 0.08, 2.2, CREAM)
	k.add(hull, Transform3D(Basis(Vector3.FORWARD, PI), Vector3(0, 0.86, 0)))
	for z: float in [-0.7, 0.85]:
		k.box(_at(0, 0.44, z), 0, 0, 0, 1.36, 0.09, 0.12, TIMBER)
		for s: float in [-1.0, 1.0]:
			for lean: float in [-0.16, 0.16]:
				k.strut(Vector3(s * 0.52, 0.46, z), Vector3(s * 0.6, 0, z + lean), 0.07, 0.07, TIMBER)
	k.cylinder(_at(0.86, 0, 0.3), 0.13, 0.13, 0.22, 8, STEEL, false)
	k.cylinder(_at(0.86, 0.17, 0.3), 0.125, 0.125, 0.02, 8, TEAL)
	return k


## Old anchor set upright on a stone block, chain at its foot.
static func anchor_stone() -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.STONE
	k.box(Transform3D.IDENTITY, 0, 0, 0, 1.3, 0.24, 0.8, Color("a9a6a2"))
	k.box(Transform3D.IDENTITY, 0, 0.24, 0, 1.0, 0.12, 0.56, Color("bdb9b4"))
	k.kind = CityMesh.PAINT
	_anchor(k, Transform3D(Basis(Vector3.BACK, 0.1), Vector3(0, 0.36, 0)), 1.7, Color("4a5563"))
	# Chain laid around the base, links turned by quarters.
	for i in 14:
		var a := -0.5 + i * 0.29
		var b := a + 0.32
		var low := 0.26 if sin(a) > 0.2 else 0.385
		k.strut(Vector3(cos(a) * 0.55, low, sin(a) * 0.34), Vector3(cos(b) * 0.55, 0.26 if sin(b) > 0.2 else 0.385, sin(b) * 0.34), 0.075 if i % 2 else 0.035, 0.035 if i % 2 else 0.075, STEEL)
	return k


## Bamboo rack with the catch drying in two rows and a festival streamer at each end.
static func drying_rack() -> CityMesh:
	var k := CityMesh.new()
	var bamboo := Color("c9b86a")
	for s: float in [-1.0, 1.0]:
		for lean: float in [-1.0, 1.0]:
			_rod(k, Vector3(s * 1.15, 0, lean * 0.42), Vector3(s * 1.15, 2.05, -lean * 0.08), 0.04, 6, bamboo)
	for row: Vector2 in [Vector2(1.72, 0.0), Vector2(1.02, 0.17)]:
		for z: float in ([0.0] if row.y == 0.0 else [-row.y, row.y]):
			_rod(k, Vector3(-1.35, row.x, z), Vector3(1.35, row.x, z), 0.032, 6, bamboo)
			for i in 6:
				var at := Vector3(-0.92 + i * 0.37, row.x - 0.03, z)
				_hung_fish(k, at, 0.42 + (i * 7 % 3) * 0.04, [Color("d98f62"), Color("9fb4bd"), Color("e3b27a")][(i + int(z * 9)) % 3])
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var c: Color = [CORAL, CREAM, TEAL][i]
			var x := s * (1.27 + i * 0.05)
			k.quad(Vector3(x, 1.7, -0.05), Vector3(x, 1.7, 0.05), Vector3(x, 1.2 - i * 0.1, 0.09), Vector3(x, 1.2 - i * 0.1, -0.01), c)
			k.quad(Vector3(x, 1.7, 0.05), Vector3(x, 1.7, -0.05), Vector3(x, 1.2 - i * 0.1, -0.01), Vector3(x, 1.2 - i * 0.1, 0.09), c)
	return k


## Mooring hawser left in a neat coil, its eye on top.
static func rope_coil() -> CityMesh:
	var k := CityMesh.new()
	_coil(k, Transform3D.IDENTITY, 0.42, 4, 12, ROPE)
	_coil(k, Transform3D.IDENTITY, 0.27, 3, 10, CityMesh.shade(ROPE, -0.12))
	_ring(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.42), Vector3(0.24, 0.36, 0.1)), 0.15, 0.04, 9, ROPE, CORAL, false)
	return k


# --- Shared parts --------------------------------------------------------------------------

static func _at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


## Frame at `a` whose Y axis runs to `b`.
static func _along(a: Vector3, b: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), a)


static func _rod(k: CityMesh, a: Vector3, b: Vector3, r: float, sides: int, col: Color) -> void:
	k.cylinder(_along(a, b), r, r, a.distance_to(b), sides, col, sides > 4)


## Slack line from `a` to `b`.
static func rope(k: CityMesh, a: Vector3, b: Vector3, sag: float, steps: int, r: float, col: Color) -> void:
	var last := a
	for i in range(1, steps + 1):
		var f := float(i) / steps
		var p := a.lerp(b, f) - Vector3(0, sag * 4.0 * f * (1.0 - f), 0)
		_rod(k, last, p, r, 4, col)
		last = p


## Quad turned to face along `n` whatever the order it was given in; its first two corners stay the low edge.
static func _skin(k: CityMesh, p: Array[Vector3], n: Vector3, col: Color, size := Vector2.ZERO) -> void:
	_smooth(k, p, [n, n, n, n], col, col, size)


static func _smooth(k: CityMesh, p: Array[Vector3], n: Array[Vector3], low: Color, high: Color, size := Vector2.ZERO) -> void:
	if (p[2] - p[0]).cross(p[3] - p[1]).dot(n[0] + n[1] + n[2] + n[3]) < 0.0:
		p = [p[1], p[0], p[3], p[2]]
		n = [n[1], n[0], n[3], n[2]]
	k.quad_n(p, n, [low, low, high, high], size)


## Planked shell closed on every side: outer strakes, bottom, inner lining, sole and transom.
## `rows` are heights from the gunwale down, as a share of the sheer plus metres.
static func _hull(k: CityMesh, h: Hull, sole: float, rows: Array[Vector2], bands: Array[Color], lining: Color, deck: Color) -> void:
	var last := rows.size() - 1
	for i in h.stations.size() - 1:
		var u := h.stations[i]
		var w := h.stations[i + 1]
		for s: float in [-1.0, 1.0]:
			for r in last:
				var tops := Vector2(_row(h, rows[r], u), _row(h, rows[r], w))
				var feet := Vector2(_row(h, rows[r + 1], u), _row(h, rows[r + 1], w))
				_smooth(k, [h.point(u, feet.x, s), h.point(w, feet.y, s), h.point(w, tops.y, s), h.point(u, tops.x, s)],
					[h.normal(u, feet.x, s), h.normal(w, feet.y, s), h.normal(w, tops.y, s), h.normal(u, tops.x, s)],
					CityMesh.shade(bands[r], -0.12), bands[r], Vector2(0, tops.x - feet.x))
			var low := Vector2(_row(h, rows[last], u), _row(h, rows[last], w))
			_smooth(k, [h.point(u, h.keel, s), h.point(w, h.keel, s), h.point(w, low.y, s), h.point(u, low.x, s)],
				[Vector3.DOWN, Vector3.DOWN, h.normal(w, low.y, s), h.normal(u, low.x, s)], bands[last], bands[last])
			for r in 2:
				var a := Vector2(lerpf(sole, h.sheer(u), r * 0.5), lerpf(sole, h.sheer(w), r * 0.5))
				var b := Vector2(lerpf(sole, h.sheer(u), r * 0.5 + 0.5), lerpf(sole, h.sheer(w), r * 0.5 + 0.5))
				_smooth(k, [h.inner(u, a.x, s), h.inner(w, a.y, s), h.inner(w, b.y, s), h.inner(u, b.x, s)],
					[-h.normal(u, a.x, s), -h.normal(w, a.y, s), -h.normal(w, b.y, s), -h.normal(u, b.x, s)],
					CityMesh.shade(lining, -0.3 if r == 0 else -0.12), CityMesh.shade(lining, -0.12 if r == 0 else 0.0), Vector2(0, b.x - a.x))
		_planks(k, h, u, w, sole, sole, 4, deck)
	# Transom, seen from astern and from the cockpit.
	for r in last:
		var top := _row(h, rows[r], 1.0)
		var foot := _row(h, rows[r + 1], 1.0)
		_skin(k, [h.point(1, foot, -1), h.point(1, foot, 1), h.point(1, top, 1), h.point(1, top, -1)], Vector3.BACK, bands[r], Vector2(h.beam, top - foot))
	var bilge := _row(h, rows[last], 1.0)
	_skin(k, [h.point(1, h.keel, -1), h.point(1, h.keel, 1), h.point(1, bilge, 1), h.point(1, bilge, -1)], Vector3.BACK, bands[last])
	for r in 2:
		var a := lerpf(sole, h.sheer(1), r * 0.5)
		var b := lerpf(sole, h.sheer(1), r * 0.5 + 0.5)
		_smooth(k, [h.inner(1, a, -1), h.inner(1, a, 1), h.inner(1, b, 1), h.inner(1, b, -1)], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD],
			CityMesh.shade(lining, -0.3 if r == 0 else -0.12), CityMesh.shade(lining, -0.12 if r == 0 else 0.0), Vector2(h.beam, b - a))
	var rim := h.sheer(1)
	k.strut(h.point(1, rim, -1) + Vector3(-0.05, 0.02, -0.03), h.point(1, rim, 1) + Vector3(0.05, 0.02, -0.03), 0.075 + h.side * 0.07, 0.05 + h.side * 0.05, TIMBER)
	# Stem post from the forefoot to a hand above the gunwale.
	k.strut(h.point(0, h.keel, 1, 1.0), h.point(0, h.sheer(0), 1, 1.0) + Vector3(0, 0.05 + h.side * 0.07, -0.03), 0.085 + h.side * 0.06, 0.13, TIMBER, Vector3.BACK)


static func _row(h: Hull, row: Vector2, u: float) -> float:
	return row.x * h.sheer(u) + row.y


## Strip of deck between two stations, trimmed to the inner skin and lined with plank seams.
static func _planks(k: CityMesh, h: Hull, u: float, w: float, yu: float, yw: float, count: int, col: Color) -> void:
	var a := h.inner(u, yu, -1)
	var b := h.inner(u, yu, 1)
	var c := h.inner(w, yw, 1)
	var d := h.inner(w, yw, -1)
	for i in count:
		var f := float(i) / count
		var g := float(i + 1) / count
		_skin(k, [d.lerp(c, f), d.lerp(c, g), a.lerp(b, g), a.lerp(b, f)], Vector3.UP, col if i % 2 else CityMesh.shade(col, -0.07), Vector2(maxf(d.distance_to(c) / count, 0.02), 0))


## Closed bow deck `drop` below the gunwale, with the bulkhead that ends it.
static func _foredeck(k: CityMesh, h: Hull, end: float, drop: float, sole: float, deck: Color, wall: Color) -> void:
	var cuts := PackedFloat32Array()
	for u in h.stations:
		if u < end - 0.02:
			cuts.append(u)
	cuts.append(end)
	for i in cuts.size() - 1:
		_planks(k, h, cuts[i], cuts[i + 1], h.sheer(cuts[i]) - drop, h.sheer(cuts[i + 1]) - drop, 4, deck)
	var top := h.sheer(end) - drop
	for r in 2:
		var a := lerpf(sole, top, r * 0.5)
		var b := lerpf(sole, top, r * 0.5 + 0.5)
		_skin(k, [h.inner(end, a, -1), h.inner(end, a, 1), h.inner(end, b, 1), h.inner(end, b, -1)], Vector3.BACK, CityMesh.shade(wall, -0.16 + r * 0.1))
	var edge := h.inner(end, top, 1)
	k.box(Transform3D.IDENTITY, 0, top - 0.05, edge.z, edge.x * 2.0, 0.08, 0.07, TIMBER)


## Timber swept along both sides: `out` and `inn` are its reach from the planking.
static func _rail(k: CityMesh, h: Hull, row: Vector2, out: float, inn: float, height: float, col: Color) -> void:
	for i in h.stations.size() - 1:
		for s: float in [-1.0, 1.0]:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			for u: float in [h.stations[i], h.stations[i + 1]]:
				var at := h.point(u, _row(h, row, u), s)
				var o := at + Vector3(s * out, 0, 0)
				var q := Vector3(s * maxf(absf(at.x) - inn, 0.0), at.y, at.z)
				p.append_array([o, o + Vector3(0, height, 0), q + Vector3(0, height, 0), q])
				var side := h.normal(u, at.y, s)
				n.append(Vector3(side.x, 0, side.z).normalized())
			var wide := Vector2(0, out + inn)
			var tall := Vector2(0, height)
			_smooth(k, [p[0], p[4], p[5], p[1]], [n[0], n[1], n[1], n[0]], CityMesh.shade(col, -0.1), col, tall)
			_skin(k, [p[1], p[5], p[6], p[2]], Vector3.UP, CityMesh.shade(col, 0.1), wide)
			_skin(k, [p[0], p[4], p[7], p[3]], Vector3.DOWN, CityMesh.shade(col, -0.3))
			if inn > 0.0:
				_smooth(k, [p[3], p[7], p[6], p[2]], [-n[0], -n[1], -n[1], -n[0]], CityMesh.shade(col, -0.2), col, tall)


static func _ribs(k: CityMesh, h: Hull, places: Array[float], sole: float, col: Color) -> void:
	for u in places:
		for s: float in [-1.0, 1.0]:
			var half := Vector3(0, 0, 0.03)
			var a := h.inner(u, sole, s)
			var b := h.inner(u, h.sheer(u) - 0.02, s)
			var into := Vector3(-s * 0.05, 0, 0)
			_skin(k, [a + into - half, a + into + half, b + into + half, b + into - half], Vector3(-s, 0, 0), col, Vector2(0.06, a.distance_to(b)))
			for side: float in [-1.0, 1.0]:
				_skin(k, [a - into + half * side, a + into + half * side, b + into + half * side, b - into + half * side], Vector3(0, 0, side), CityMesh.shade(col, -0.2))


## Seat across the hull, cut to its width and held by a knee at each end.
static func _thwart(k: CityMesh, h: Hull, z: float, y: float, depth: float, col: Color) -> void:
	var u := h.at(z)
	var x := h.inner(u, y, 1).x + 0.03
	k.box(Transform3D.IDENTITY, 0, y, z, x * 2.0, 0.06, depth, col)
	for s: float in [-1.0, 1.0]:
		var top := h.inner(u, h.sheer(u) - 0.05, s)
		k.strut(Vector3(s * (x - 0.2), y + 0.05, z), Vector3(top.x, top.y, z), 0.05, 0.06, CityMesh.shade(col, 0.1), Vector3.BACK)


static func _oar(k: CityMesh, blade: Vector3, grip: Vector3) -> void:
	var wood := Color("e0bd85")
	var neck := blade.lerp(grip, 0.24)
	_rod(k, neck, grip, 0.028, 5, wood)
	k.strut(blade, neck, 0.15, 0.03, CREAM)


static func _rowlock(k: CityMesh, h: Hull, u: float, s: float) -> void:
	var at := h.point(u, h.sheer(u), s, 0.02) + Vector3(0, 0.04, 0)
	_rod(k, at, at + Vector3(0, 0.05, 0), 0.02, 4, STEEL)
	for side: float in [-1.0, 1.0]:
		_rod(k, at + Vector3(0, 0.05, 0), at + Vector3(0, 0.14, side * 0.05), 0.014, 4, STEEL)


## Soft white fender hanging outside the gunwale.
static func _fender(k: CityMesh, h: Hull, u: float, s: float) -> void:
	var at := h.point(u, 0.3, s) + Vector3(s * 0.11, -0.16, 0)
	k.cylinder(_at(at.x, at.y, at.z), 0.06, 0.09, 0.07, 6, NAVY, false)
	k.cylinder(_at(at.x, at.y + 0.07, at.z), 0.09, 0.09, 0.28, 6, Color("f7f2e6"), false)
	k.cylinder(_at(at.x, at.y + 0.35, at.z), 0.09, 0.03, 0.08, 6, NAVY)


## Window facing -Z: raised frame, reveal and a pane that is lighter towards the sky.
static func _window(k: CityMesh, t: Transform3D, w: float, h: float, frame: Color) -> void:
	var rim := 0.05
	var out := -0.045
	var corner: Array[Vector2] = [Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]
	for i in 4:
		var a := corner[i] * Vector2(w, h) * 0.5
		var b := corner[(i + 1) % 4] * Vector2(w, h) * 0.5
		var c := b - corner[(i + 1) % 4] * rim
		var d := a - corner[i] * rim
		k.quad(t * Vector3(a.x, a.y, out), t * Vector3(b.x, b.y, out), t * Vector3(c.x, c.y, out), t * Vector3(d.x, d.y, out), frame)
		k.quad(t * Vector3(b.x, b.y, out), t * Vector3(a.x, a.y, out), t * Vector3(a.x, a.y, 0), t * Vector3(b.x, b.y, 0), CityMesh.shade(frame, -0.15))
		k.quad(t * Vector3(d.x, d.y, out), t * Vector3(c.x, c.y, out), t * Vector3(c.x, c.y, -0.006), t * Vector3(d.x, d.y, -0.006), CityMesh.shade(frame, -0.3))
	var x := w * 0.5 - rim
	var y := h * 0.5 - rim
	k.quad2(t * Vector3(x, -y, -0.006), t * Vector3(-x, -y, -0.006), t * Vector3(-x, y, -0.006), t * Vector3(x, y, -0.006), Color("356f92"), Color("8fd0e2"))
	var was := k.kind
	k.kind = CityMesh.PLAIN
	k.quad(t * Vector3(x * 0.55, -y, -0.012), t * Vector3(x * 0.15, -y, -0.012), t * Vector3(-x * 0.55, y, -0.012), t * Vector3(-x * 0.15, y, -0.012), Color("a9dbe8"))
	k.kind = was


## Rounded ring around Z. `half` leaves out the rear, for rings hung on a wall or lying flat.
static func _ring(k: CityMesh, t: Transform3D, r: float, tube: float, segs: int, col: Color, other: Color, half := true) -> void:
	for i in segs:
		var c := col if i * 4 / segs % 2 == 0 or segs < 8 else other
		var p: Array[Vector3] = []
		var n: Array[Vector3] = []
		for j in 2:
			var a := TAU * (i + j) / segs
			var d := Vector3(cos(a), sin(a), 0)
			for v: Vector3 in [d, Vector3.FORWARD, -d, Vector3.BACK]:
				p.append(t * (d * r + v * tube))
				n.append((t.basis * v).normalized())
		for q in (2 if half else 4):
			var e := (q + 1) % 4
			_smooth(k, [p[q], p[q + 4], p[e + 4], p[e]], [n[q], n[q + 4], n[e + 4], n[e]], c, c, Vector2(0, tube * 1.4))


## Turns of rope stacked on the ground.
static func _coil(k: CityMesh, t: Transform3D, r: float, turns: int, segs: int, col: Color) -> void:
	var tube := 0.045
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	for i in turns:
		_ring(k, t * Transform3D(flat, Vector3(0.008 * (i % 2), tube * (0.9 + i * 1.5), 0)), r - 0.012 * i, tube, segs, CityMesh.shade(col, -0.08 * (i % 2)), CityMesh.shade(col, -0.08 * (i % 2)))


## Lumpy mound whose quads carry ink on every edge, which reads as knotted net.
static func _heap(k: CityMesh, t: Transform3D, size: Vector3, segs: int, rings: int, col: Color, code: int) -> void:
	var was := k.kind
	k.kind = CityMesh.PAINT
	for r in rings:
		for i in segs:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			for at: Vector2i in [Vector2i(i, r), Vector2i(i + 1, r), Vector2i(i + 1, r + 1), Vector2i(i, r + 1)]:
				var lat := PI * 0.5 * at.y / rings
				var lon := TAU * (at.x + at.y * 0.5) / segs
				var lump := 1.0
				if at.y < rings:
					# Folds run down the pile and spread where it meets the ground.
					lump += ((hash([at.x % segs, at.y, code]) % 100 / 100.0 - 0.5) * 0.24 + 0.1 * cos(TAU * at.x / segs * 4.0 + code)) * (1.0 - 0.7 * at.y / rings)
				var d := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
				p.append(t * (d * size * lump))
				n.append((t.basis * (d / size)).normalized())
			var tone := (hash([i, r, code]) % 5 - 2) * 0.05
			_smooth(k, p, n, CityMesh.shade(col, tone - 0.22 + 0.16 * r / rings), CityMesh.shade(col, tone), Vector2(p[0].distance_to(p[1]), p[0].distance_to(p[3])))
	k.kind = was


static func _float(k: CityMesh, at: Vector3, r: float, col: Color) -> void:
	k.ball(Transform3D(Basis(), at), Vector3.ONE * r, 6, 3, CityMesh.shade(col, -0.2), col)


## Open fish box. `fish` lie on ice when positive; -1 is a box covered by the one above.
static func _tray(k: CityMesh, t: Transform3D, size: Vector3, col: Color, fish: int) -> void:
	k.walls(t, 0, 0, 0, size.x, size.y, size.z, CityMesh.shade(col, -0.18), col, CityMesh.PAINT)
	if fish < 0:
		return
	var x := size.x * 0.5
	var z := size.z * 0.5
	var rim := 0.035
	var floor_y := size.y * (0.7 if fish > 0 else 0.15)
	var out: Array[Vector2] = [Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-x, z)]
	for i in 4:
		var a := out[i]
		var b := out[(i + 1) % 4]
		var c := b - b.sign() * rim
		var d := a - a.sign() * rim
		k.quad(t * Vector3(d.x, size.y, d.y), t * Vector3(c.x, size.y, c.y), t * Vector3(b.x, size.y, b.y), t * Vector3(a.x, size.y, a.y), CityMesh.shade(col, 0.15))
		k.quad(t * Vector3(c.x, size.y, c.y), t * Vector3(d.x, size.y, d.y), t * Vector3(d.x, floor_y, d.y), t * Vector3(c.x, floor_y, c.y), CityMesh.shade(col, -0.25))
	x -= rim
	z -= rim
	k.quad(t * Vector3(-x, floor_y, z), t * Vector3(x, floor_y, z), t * Vector3(x, floor_y, -z), t * Vector3(-x, floor_y, -z), Color("dcecf0") if fish > 0 else CityMesh.shade(col, -0.3))
	for i in fish:
		var c := t * Vector3(lerpf(-x + 0.07, x - 0.07, (i + 0.5) / fish), floor_y + 0.012, (i % 2 - 0.5) * 0.04)
		_flat_fish(k, c, t.basis.z * (1.0 if i % 3 else -1.0), t.basis.x, z * 1.7, [Color("7f9fb4"), Color("d98f7a"), Color("9fb4a4")][i % 3])


## Fish seen from above: two flanks along a raised back, and a tail.
static func _flat_fish(k: CityMesh, c: Vector3, along: Vector3, side: Vector3, length: float, col: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	var head := c + along * length * 0.5
	var tail := c - along * length * 0.34
	var back := c + along * length * 0.12 + Vector3(0, 0.045, 0)
	var w := side * length * 0.15
	for s: float in [-1.0, 1.0]:
		_smooth(k, [tail, c + along * length * 0.12 + w * s, head, back], [Vector3.UP, side * s, Vector3.UP, Vector3.UP], CityMesh.shade(col, 0.45), col)
	_skin(k, [tail, tail - along * length * 0.17 + w * 0.9, tail - along * length * 0.1, tail - along * length * 0.17 - w * 0.9], Vector3.UP, CityMesh.shade(col, -0.2))
	k.kind = was


static func _hung_fish(k: CityMesh, top: Vector3, length: float, col: Color) -> void:
	var w := Vector3(length * 0.16, 0, 0)
	var neck := top - Vector3(0, length * 0.2, 0)
	var belly := top - Vector3(0, length * 0.62, 0)
	var tip := top - Vector3(0, length, 0)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, 0, s)
		var off := n * 0.012
		_skin(k, [top - w * 0.55 + off, top + w * 0.55 + off, neck + w * 0.25 + off, neck - w * 0.25 + off], n, CityMesh.shade(col, -0.2))
		_skin(k, [neck + off, belly + w + off, tip + off, belly - w + off], n, col)


static func _winch(k: CityMesh, t: Transform3D) -> void:
	var lying := Basis(Vector3.BACK, PI * 0.5)
	k.box(t, 0, 0, 0, 0.92, 0.08, 0.4, STEEL)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.36, 0.08, 0, 0.07, 0.46, 0.34, AMBER)
	k.cylinder(t * Transform3D(lying, Vector3(0.33, 0.36, 0)), 0.17, 0.17, 0.66, 9, ROPE, false)
	k.cylinder(t * Transform3D(lying, Vector3(-0.39, 0.36, 0)), 0.09, 0.12, 0.14, 7, STEEL)
	k.box(t, 0.5, 0.24, 0, 0.2, 0.26, 0.24, TEAL)


## Admiralty anchor standing on its crown; `size` is the length of the shank.
static func _anchor(k: CityMesh, t: Transform3D, size: float, col: Color) -> void:
	var thick := size * 0.075
	k.strut(t * Vector3(0, 0, 0), t * Vector3(0, size, 0), thick, thick, col, t.basis.z)
	k.strut(t * Vector3(0, size * 0.84, -size * 0.32), t * Vector3(0, size * 0.84, size * 0.32), thick * 0.8, thick * 0.8, col, t.basis.y)
	_ring(k, t * Transform3D(Basis(), Vector3(0, size * 1.06, 0)), size * 0.075, size * 0.022, 8, col, col, false)
	for s: float in [-1.0, 1.0]:
		var elbow := Vector3(s * size * 0.24, size * 0.07, 0)
		var tip := Vector3(s * size * 0.4, size * 0.3, 0)
		k.strut(t * Vector3(0, 0.0, 0), t * elbow, thick, thick * 1.1, col, t.basis.z)
		k.strut(t * elbow, t * tip, thick * 0.9, thick * 0.9, col, t.basis.z)
		k.strut(t * (tip + Vector3(-s * size * 0.1, -size * 0.06, 0)), t * (tip + Vector3(s * size * 0.02, size * 0.05, 0)), size * 0.035, size * 0.17, col, t.basis.x * s)


## Line of festival pennants, visible from both sides.
static func _pennants(k: CityMesh, a: Vector3, b: Vector3, count: int) -> void:
	var along := (b - a).normalized() * 0.13
	for i in count:
		var p := a.lerp(b, (i + 0.6) / (count + 0.4))
		var c: Color = [AMBER, CORAL, CREAM, TEAL][i % 4]
		k.tri(p - along, p + along, p + Vector3(0.02, -0.36, 0), c)
		k.tri(p + along, p - along, p + Vector3(0.02, -0.36, 0), c)
