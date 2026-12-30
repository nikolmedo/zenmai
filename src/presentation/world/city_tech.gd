class_name CityTech
extends RefCounted
## Robot-age street furniture: chargers, service bots, holograms, spare parts, repair arms.

const INK := Color("332b35")
const STEEL := Color("ada8a2")
const SHELL := Color("eef2f5")
const GLOW := Color("7ff0f0")


static func charger() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var teal := Color("2f8f98")
	k.box(t, 0, 0, 0, 0.7, 0.07, 0.6, INK)
	k.box(t, 0, 0.07, 0.05, 0.56, 0.1, 0.4, STEEL)
	k.kind = CityMesh.METAL
	k.box(t, 0, 0.17, 0.05, 0.46, 1.42, 0.3, SHELL)
	k.beam(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 1.68, 0.02)), Vector3(0.52, 0.34, 0.28), teal)
	k.kind = CityMesh.PAINT
	# Colored flanks, service hatch, and the bolt mark over it.
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.225, 0.174, 0.05, 0.045, 1.412, 0.32, teal)
	k.box(t, 0, 0.24, -0.105, 0.34, 0.34, 0.02, Color("cfd6d8"))
	for i in 3:
		k.box(t, 0, 0.3 + i * 0.07, -0.12, 0.22, 0.025, 0.015, STEEL)
	k.strut(Vector3(0.04, 0.85, -0.11), Vector3(-0.045, 0.74, -0.11), 0.045, 0.02, Color("ffb83d"), Vector3.BACK)
	k.strut(Vector3(-0.045, 0.74, -0.11), Vector3(0.045, 0.74, -0.11), 0.035, 0.02, Color("ffb83d"), Vector3.BACK)
	k.strut(Vector3(0.045, 0.74, -0.11), Vector3(-0.04, 0.63, -0.11), 0.045, 0.02, Color("ffb83d"), Vector3.BACK)
	k.box(t, 0, 0.95, -0.12, 0.34, 0.42, 0.04, INK)
	k.kind = CityMesh.NEON
	for i in 4:
		k.box(t, 0, 1.0 + i * 0.09, -0.15, 0.24, 0.05, 0.02, Color("37b6c4") if i < 3 else Color("33434c"))
	k.kind = CityMesh.PAINT
	k.box(t, 0.29, 0.75, 0, 0.12, 0.26, 0.16, Color("f28a3c"))
	k.box(t, 0.29, 0.98, -0.02, 0.07, 0.12, 0.08, INK)
	var last := Vector3(0.32, 0.75, 0)
	for i in range(1, 9):
		var u := i / 8.0
		var p := Vector3(0.32 + sin(u * PI) * 0.16, 0.75 - sin(u * PI) * 0.5 - u * 0.4, -0.05)
		k.strut(last, p, 0.04, 0.04, INK)
		last = p
	# Floor pad where a robot stands to recharge.
	k.cylinder(t.translated(Vector3(0, 0, -0.95)), 0.62, 0.56, 0.07, 6, INK)
	k.kind = CityMesh.NEON
	k.cylinder(t.translated(Vector3(0, 0.07, -0.95)), 0.46, 0.46, 0.015, 6, Color("37b6c4"))
	k.kind = CityMesh.PAINT
	k.cylinder(t.translated(Vector3(0, 0.085, -0.95)), 0.38, 0.38, 0.012, 6, STEEL)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.12, 0.097, -0.95, 0.11, 0.008, 0.26, Color("ffb83d"))
	_charger_panels(k, teal)
	return k


## Sheet work of the charger, all of it in the main buffer because props draw no fine trim: vents, seams and a lit
## strip on both flanks, the service door on one and the socket with its cable hook on the other, a door behind.
static func _charger_panels(k: CityMesh, teal: Color) -> void:
	var paint := CityMesh.PAINT
	var seam := CityMesh.shade(teal, -0.5)
	for s: float in [-1.0, 1.0]:
		var f := Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * 0.2475, 0, 0.05))
		_louvres(k, f, 0.105, CityMesh.shade(teal, 0.15))
		CityLandmarks._plate(k, f, -0.16, 0.16, 0.585, 0.597, -0.003, seam, paint)
		CityLandmarks._plate(k, f, -0.12, 0.12, 1.36, 1.42, -0.004, INK, paint)
		CityLandmarks._plate(k, f, -0.105, 0.105, 1.375, 1.405, -0.007, Color("37b6c4"), CityMesh.NEON)
		_bolts(k, f, 0.138, 0.2, 1.46)
		if s < 0.0:
			k.trim_box(f, 0, 0.66, -0.006, 0.26, 0.62, 0.012, CityMesh.shade(teal, 0.12))
			_lock(k, f, 0.09, 0.95, -0.015)
			for y: float in [0.74, 1.14]:
				CityLandmarks._plate(k, f, -0.145, -0.105, y, y + 0.07, -0.015, STEEL, paint)
		else:
			# The plug hangs in front of a steel plate with a dark well in it; the hook over it takes the cable.
			k.trim_box(f, -0.05, 0.66, -0.006, 0.21, 0.46, 0.012, STEEL)
			CityLandmarks._plate(k, f, -0.14, 0.04, 0.69, 1.09, -0.015, INK, paint)
			k.trim_box(f, -0.05, 1.2, -0.025, 0.06, 0.03, 0.05, STEEL)
			k.trim_box(f, -0.05, 1.23, -0.0425, 0.06, 0.035, 0.015, STEEL)
	var back := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0.2))
	_louvres(k, back, 0.13, Color("cfd6d8"))
	k.trim_box(back, 0, 0.6, -0.006, 0.33, 0.82, 0.012, Color("cfd6d8"))
	_lock(k, back, 0.12, 0.98, -0.015)
	CityLandmarks._plate(k, back, -0.08, 0.08, 1.2, 1.32, -0.015, Color("ffb83d"), paint)
	for n in 2:
		CityLandmarks._plate(k, back, -0.055, 0.055 - n * 0.04, 1.23 + n * 0.035, 1.245 + n * 0.035, -0.018, INK, paint)
	_bolts(k, Transform3D(Basis(), Vector3(0, 0, -0.1)), 0.186, 0.2, 1.46)
	for x: float in [-0.315, 0.315]:
		for z: float in [-0.265, 0.265]:
			k.box(Transform3D.IDENTITY, x, 0.07, z, 0.04, 0.022, 0.04, STEEL)


## Dark well with four slats that lean out of it. `f` looks along -Z from the face they are cut in.
static func _louvres(k: CityMesh, f: Transform3D, half: float, col: Color) -> void:
	CityLandmarks._plate(k, f, -half, half, 0.26, 0.53, -0.003, INK, CityMesh.PAINT)
	for n in 4:
		var y := 0.275 + n * 0.062
		k.quad(f * Vector3(half - 0.012, y, -0.022), f * Vector3(0.012 - half, y, -0.022), f * Vector3(0.012 - half, y + 0.042, -0.006), f * Vector3(half - 0.012, y + 0.042, -0.006), col)


static func _lock(k: CityMesh, f: Transform3D, x: float, y: float, z: float) -> void:
	CityLandmarks._plate(k, f, x - 0.018, x + 0.018, y, y + 0.06, z, Color("d9a854"), CityMesh.PAINT)
	CityLandmarks._plate(k, f, x - 0.005, x + 0.005, y + 0.015, y + 0.045, z - 0.003, INK, CityMesh.PAINT)


static func _bolts(k: CityMesh, f: Transform3D, x: float, low: float, high: float) -> void:
	for at: Vector2 in [Vector2(-x, low), Vector2(x, low), Vector2(-x, high), Vector2(x, high)]:
		CityLandmarks._plate(k, f, at.x - 0.011, at.x + 0.011, at.y - 0.011, at.y + 0.011, -0.004, STEEL, CityMesh.PAINT)


## Where the moving parts of the service bot are joined to it: Sweeper turns them there.
const BOT_HEAD := Vector3(0, 0.64, -0.23)
const BOT_TILT := 0.5 ## how far its face leans back
const BOT_ARM := Vector3(0.3, 0.5, 0.2)
const BOT_BEACON := Vector3(0, 0.875, 0.18)
const BOT_BRUSH := Vector3(0.15, 0.02, -0.41) ## the right one; the left one mirrors it


## Knee-high sweeper unit: tracks with a hazard skirt, two spinning brushes in front, an optic bar, a dust hatch with
## vents behind, a beacon on the lid and a folded brush arm. Whole, for where it stands still.
static func service_bot() -> CityMesh:
	var k := CityMesh.new()
	bot_body(k)
	bot_head(k, Transform3D(Basis(), BOT_HEAD))
	bot_eyes(k, Transform3D(Basis(), BOT_HEAD))
	bot_beacon(k, Transform3D(Basis(), BOT_BEACON))
	for s: float in [-1.0, 1.0]:
		bot_brush(k, Transform3D(Basis(Vector3.UP, s), BOT_BRUSH * Vector3(s, 1, 1)))
	bot_arm(k, Transform3D(Basis(), BOT_ARM))
	return k


## Everything of it that does not move on its own, in the frame of the whole.
static func bot_body(k: CityMesh) -> void:
	var t := Transform3D.IDENTITY
	var orange := Color("f28a3c")
	var seam := Color("b9c4cc")
	for s: float in [-1.0, 1.0]:
		k.kind = CityMesh.PAINT # rubber; the rest of it is painted sheet and steel
		k.box(t, s * 0.33, 0.04, 0, 0.16, 0.24, 0.8, INK)
		k.kind = CityMesh.METAL
		for z: float in [-0.26, 0.0, 0.26]:
			k.cylinder(Transform3D(Basis(Vector3.BACK, -s * PI / 2), Vector3(s * 0.405, 0.16, z)), 0.085, 0.06, 0.03, 16, STEEL)
		k.box(t, s * 0.33, 0.27, 0, 0.19, 0.035, 0.84, orange)
	k.box(t, 0, 0.2, 0, 0.56, 0.4, 0.7, SHELL)
	k.box(t, 0, 0.58, 0, 0.6, 0.035, 0.74, orange)
	k.kind = CityMesh.NEON
	k.box(t, 0, 0.5, -0.356, 0.4, 0.03, 0.015, GLOW)
	k.kind = CityMesh.METAL
	# Body: hazard stripes low in front, then the service panel on each flank with its latch.
	k.box(t, 0, 0.3, -0.356, 0.5, 0.13, 0.012, Color("ffc23d"))
	for n in 5:
		var x := 0.2 - n * 0.1
		k.quad(Vector3(x + 0.045, 0.3, -0.364), Vector3(x - 0.005, 0.3, -0.364), Vector3(x - 0.045, 0.43, -0.364), Vector3(x + 0.005, 0.43, -0.364), INK)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.283, 0.33, 0.02, 0.012, 0.21, 0.46, seam)
		k.box(t, s * 0.291, 0.36, 0.02, 0.01, 0.15, 0.4, SHELL)
		k.box(t, s * 0.298, 0.41, -0.12, 0.012, 0.05, 0.03, INK)
		CityArena._crest(k, Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * 0.299, 0.435, 0.06)), 0.05, 0, orange)
	# Lid with a handle rail; the dust hatch at the back over three vents.
	k.box(t, 0, 0.6, 0.12, 0.5, 0.24, 0.42, SHELL)
	k.box(t, 0, 0.68, 0.12, 0.52, 0.03, 0.44, seam)
	k.box(t, 0, 0.64, 0.333, 0.36, 0.16, 0.012, seam)
	k.box(t, 0, 0.74, 0.342, 0.16, 0.03, 0.02, INK)
	for n in 3:
		k.box(t, 0, 0.36 + n * 0.055, 0.354, 0.34, 0.025, 0.012, INK)
	for s: float in [-1.0, 1.0]:
		k.kind = CityMesh.NEON
		k.box(t, s * 0.22, 0.5, 0.354, 0.06, 0.04, 0.012, Color("ff5a48"))
	k.kind = CityMesh.PAINT
	k.cylinder(Transform3D(Basis(), Vector3(0, 0.84, 0.18)), 0.1, 0.085, 0.035, 16, INK)


## Slanted face with its dark glass, about BOT_HEAD.
static func bot_head(k: CityMesh, t: Transform3D) -> void:
	var brow := t * Transform3D(Basis(Vector3.RIGHT, BOT_TILT), Vector3.ZERO)
	k.kind = CityMesh.METAL
	k.beam(brow, Vector3(0.5, 0.16, 0.36), SHELL)
	k.kind = CityMesh.PAINT
	k.beam(brow.translated_local(Vector3(0, 0, -0.183)), Vector3(0.42, 0.11, 0.012), INK)


## The two eyes that glow on the glass, about BOT_HEAD: wide open, or two arches when it is `glad`.
static func bot_eyes(k: CityMesh, t: Transform3D, glad := false) -> void:
	var brow := t * Transform3D(Basis(Vector3.RIGHT, BOT_TILT), Vector3.ZERO)
	k.kind = CityMesh.NEON
	for s: float in [-1.0, 1.0]:
		if not glad:
			k.beam(brow.translated_local(Vector3(s * 0.1, 0, -0.194)), Vector3(0.075, 0.06, 0.012), GLOW)
			continue
		for side: float in [-1.0, 1.0]:
			k.beam(brow * Transform3D(Basis(Vector3.BACK, -side * 0.75), Vector3(s * 0.1 + side * 0.022, 0.002, -0.194)), Vector3(0.066, 0.022, 0.012), GLOW)
	k.kind = CityMesh.PAINT


## The amber glass of the beacon, about BOT_BEACON.
static func bot_beacon(k: CityMesh, t: Transform3D) -> void:
	k.kind = CityMesh.NEON
	k.cylinder(t, 0.065, 0.045, 0.065, 16, Color("ffb83d"))
	k.kind = CityMesh.PAINT


## Round brush under the nose: a hub with bristles splayed over the ground.
static func bot_brush(k: CityMesh, t: Transform3D) -> void:
	k.cylinder(t, 0.15, 0.07, 0.07, 18, Color("e3c274"))
	k.cylinder(t.translated_local(Vector3(0, 0.07, 0)), 0.05, 0.05, 0.06, 12, INK)


## The brush arm, from its shoulder at BOT_ARM.
static func bot_arm(k: CityMesh, t: Transform3D) -> void:
	var elbow := Vector3(0.48, 0.72, -0.1) - BOT_ARM
	k.strut(t.origin, t * elbow, 0.08, 0.08, STEEL)
	k.strut(t * elbow, t * (Vector3(0.44, 0.2, -0.5) - BOT_ARM), 0.07, 0.07, STEEL)
	var f := t.translated_local(-BOT_ARM)
	k.kind = CityMesh.METAL
	k.box(f, 0.48, 0.67, -0.1, 0.11, 0.11, 0.11, Color("f28a3c"))
	k.box(f, 0.44, 0.12, -0.52, 0.24, 0.08, 0.16, Color("f2b33d"))
	k.kind = CityMesh.PAINT
	k.box(f, 0.44, 0.04, -0.52, 0.21, 0.09, 0.13, Color("e3c274"))


## Slim LED pendant that replaces festival lamps.
static func pendant() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.cylinder(t.translated(Vector3(0, 0.1, 0)), 0.2, 0.07, 0.16, 6, INK)
	k.cylinder(t.translated(Vector3(0, 0.02, 0)), 0.17, 0.2, 0.08, 6, Color("f4ffff"))
	k.box(t, 0, 0.2, 0, 0.025, 0.42, 0.025, INK)
	return k


static func emitter() -> CityMesh:
	var k := CityMesh.new()
	k.cylinder(Transform3D.IDENTITY, 0.36, 0.28, 0.2, 6, INK)
	k.cylinder(Transform3D(Basis(), Vector3(0, 0.2, 0)), 0.2, 0.2, 0.03, 6, GLOW)
	k.box(Transform3D.IDENTITY, 0, 0.05, -0.32, 0.2, 0.08, 0.06, Color("f28a3c"))
	return k


## Icons are ours: core, wrench, bolt, steps. Facing both ways, floating above an emitter.
static func hologram(icon: int) -> CityMesh:
	var k := CityMesh.new()
	var c := Vector3(0, 1.75, 0)
	for i in 6:
		var a := TAU * i / 6
		var b := TAU * (i + 1) / 6
		var pa := Vector3(sin(a), cos(a), 0)
		var pb := Vector3(sin(b), cos(b), 0)
		k.quad(c + pa * 0.62, c + pb * 0.62, c + pb * 0.55, c + pa * 0.55, Color.WHITE)
		k.quad2(Vector3(pa.x * 0.1, 0.25, pa.y * 0.1), Vector3(pb.x * 0.1, 0.25, pb.y * 0.1), Vector3(pb.x * 0.5, 1.1, pb.y * 0.2), Vector3(pa.x * 0.5, 1.1, pa.y * 0.2), Color(0.28, 0.28, 0.28), Color.BLACK)
		if icon == 0:
			k.quad(c + pa * 0.34, c + pb * 0.34, c + pb * 0.16, c + pa * 0.16, Color.WHITE)
	match icon:
		1:
			k.beam(Transform3D(Basis(Vector3.BACK, 0.7), c), Vector3(0.13, 0.6, 0.01), Color.WHITE)
			for s: float in [-1.0, 1.0]:
				k.beam(Transform3D(Basis(Vector3.BACK, 0.7), c) * Transform3D(Basis(), Vector3(s * 0.1, 0.32, 0)), Vector3(0.09, 0.2, 0.01), Color.WHITE)
		2:
			k.tri(c + Vector3(0.1, 0.38, 0), c + Vector3(-0.22, -0.06, 0), c + Vector3(0.04, -0.02, 0), Color.WHITE)
			k.tri(c + Vector3(-0.1, -0.38, 0), c + Vector3(0.22, 0.06, 0), c + Vector3(-0.04, 0.02, 0), Color.WHITE)
		3:
			for i in 3:
				k.box(Transform3D(Basis(), c), -0.22 + i * 0.22, -0.28, 0, 0.15, 0.2 + i * 0.17, 0.01, Color.WHITE)
	return k


## Loose robot parts on small stands: 0 arm, 1 head, 2 leg, 3 torso. They are the real families, so shop windows
## sell what walks in the street; `col` paints the stand.
static func spare(k: CityMesh, t: Transform3D, kind: int, col: Color, s := 1.0) -> void:
	var f := t * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	var pick := posmod(roundi(t.origin.x * 7.0 + t.origin.y * 5.0 + t.origin.z * 3.0), KarakuriParts.FAMILIES.size())
	match kind:
		0:
			k.cylinder(f, 0.13, 0.11, 0.05, 6, col)
			k.box(f, 0, 0.05, 0.1, 0.03, 0.62, 0.03, INK)
			k.box(f, 0, 0.62, 0.05, 0.03, 0.03, 0.12, STEEL)
			k.add(part(pick, "arm_r"), f.translated_local(Vector3(0, 0.08, 0)))
		1:
			k.cylinder(f, 0.14, 0.12, 0.05, 6, col)
			k.cylinder(f.translated_local(Vector3(0, 0.05, 0)), 0.05, 0.04, 0.1, 6, STEEL)
			k.add(part(pick, "head"), f * Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3(0, 0.12, 0)))
		2:
			k.box(f, 0, 0, 0, 0.24, 0.04, 0.36, col)
			k.add(part(pick, "legs"), f.translated_local(Vector3(0, 0.04, 0)))
		3:
			k.cylinder(f, 0.15, 0.13, 0.05, 6, col)
			k.cylinder(f.translated_local(Vector3(0, 0.05, 0)), 0.04, 0.04, 0.08, 6, STEEL)
			k.add(part(pick, "torso"), f.translated_local(Vector3(0, 0.1, 0)))


static var _parts := {}


## One part of a family as painted sheet, resting on y = 0 with its front toward -Z.
static func part(family: int, slot: String) -> CityMesh:
	var key := "%d/%s" % [family, slot]
	if _parts.has(key):
		return _parts[key]
	var made := KarakuriParts.part(KarakuriParts.FAMILIES[family], slot, true)
	var out := CityMesh.new()
	match slot:
		"head":
			_plates(out, made.head, Transform3D.IDENTITY, Color.WHITE)
			_plates(out, made.eyes, Transform3D.IDENTITY, GLOW)
		"torso":
			_plates(out, made.torso, Transform3D.IDENTITY, Color.WHITE)
			_plates(out, KarakuriParts.kokoro(true), Transform3D(Basis.from_scale(Vector3.ONE * float(made.kokoro_r)), made.kokoro_at + Vector3(0, 0, -0.008)), GLOW)
		"legs":
			_plates(out, made.shin_r, Transform3D.IDENTITY, Color.WHITE)
			_plates(out, made.foot_r, Transform3D(Basis(), Vector3(0, -KarakuriParts.ANKLE, 0)), Color.WHITE)
		_:
			_plates(out, made.upper, Transform3D.IDENTITY, Color.WHITE)
			_plates(out, made.fore, Transform3D(Basis(), Vector3(0, -0.13, 0)), Color.WHITE)
	if not out.is_empty():
		var low := out.bounds().position.y
		out.verts = Transform3D(Basis(), Vector3(0, -low, 0)) * out.verts
	_parts[key] = out
	return out


## Copies a robot mesh into the quad buffer: pairs of triangles that share a side become one inked plate.
static func _plates(k: CityMesh, mesh: ArrayMesh, t: Transform3D, tint: Color) -> void:
	var data := mesh.surface_get_arrays(0) if mesh.get_surface_count() > 0 else []
	if data.is_empty() or data[Mesh.ARRAY_INDEX] == null: # The headless renderer keeps no copies.
		return
	var v: PackedVector3Array = t * (data[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var c: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var ids: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var i := 0
	while i < ids.size():
		var a := v[ids[i]]
		var b := v[ids[i + 1]]
		var d := v[ids[i + 2]]
		var n := (d - a).cross(b - a).normalized()
		var paint := c[ids[i]] * tint.srgb_to_linear()
		paint.a = CityMesh.METAL / 255.0
		var corners: Array[Vector3] = [a, d, b, b]
		var size := Vector2.ZERO
		if i + 5 < ids.size() and v[ids[i + 3]].is_equal_approx(a) and v[ids[i + 4]].is_equal_approx(d):
			var e := v[ids[i + 5]]
			if absf((e - a).dot(n)) < 0.002:
				corners = [a, e, d, b]
				size = Vector2(a.distance_to(e), a.distance_to(b))
				i += 3
		k.verts.append_array(corners)
		for q in 4:
			k.normals.append(n)
			k.colors.append(paint)
			k.uvs.append(CityMesh.FACE[q] if size != Vector2.ZERO else Vector2(0.5, 0.5))
			k.sizes.append(size if size != Vector2.ZERO else Vector2(0.2, 0.2))
		i += 3


## Jointed service arm from a base to a target, tool pointing down.
static func repair_arm(k: CityMesh, t: Transform3D, reach: Vector3, col: Color, s := 1.0) -> void:
	k.cylinder(t, 0.4 * s, 0.32 * s, 0.35 * s, 10, INK)
	var elbow := Vector3(reach.x * 0.25, reach.y + 0.9 * s, reach.z * 0.25)
	var from := Vector3(0, 0.35 * s, 0)
	var side := t.basis.x
	k.strut(t * from, t * elbow, 0.3 * s, 0.3 * s, col, side)
	k.strut(t * (from + Vector3(0.2, 0, 0) * s), t * (elbow * 0.7 + Vector3(0.2, 0, 0) * s), 0.09 * s, 0.09 * s, STEEL, side)
	k.strut(t * elbow, t * reach, 0.22 * s, 0.22 * s, SHELL, side)
	for p: Vector3 in [from, elbow, reach]:
		k.ball(t.translated_local(p), Vector3.ONE * 0.24 * s, 8, 6, STEEL)
	k.box(t, reach.x, reach.y - 0.5 * s, reach.z, 0.12 * s, 0.4 * s, 0.12 * s, INK)
	k.box(t, reach.x, reach.y - 0.6 * s, reach.z, 0.07 * s, 0.12 * s, 0.07 * s, GLOW)


## Panel of cells. With the height of a flat `deck` it stands on its own frame; without one it lies on a slope.
static func solar(k: CityMesh, t: Transform3D, w: float, d: float, deck := INF) -> void:
	k.beam(t, Vector3(w, 0.07, d), Color("dfe6ee"))
	if deck != INF:
		var f := k.fine()
		for x: float in [-w / 2 + 0.2, w / 2 - 0.2] if w < 3.6 else [-w / 2 + 0.2, 0.0, w / 2 - 0.2]:
			var feet: Array[Vector3] = []
			for z: float in [-d / 2 + 0.12, d / 2 - 0.12]:
				var top := t * Vector3(x, -0.02, z)
				feet.append(Vector3(top.x, deck + 0.03, top.z))
				if top.y > deck + 0.08:
					f.strut(feet[-1], top, 0.06, 0.06, INK, t.basis.x)
			f.strut(feet[0], feet[1], 0.09, 0.06, STEEL)
	var nx := maxi(1, roundi(w / 0.8))
	var nz := maxi(1, roundi(d / 0.8))
	for i in nx:
		for j in nz:
			var x0 := -w / 2 + 0.05 + i * (w - 0.05) / nx
			var x1 := x0 + (w - 0.05) / nx - 0.05
			var z0 := -d / 2 + 0.05 + j * (d - 0.05) / nz
			var z1 := z0 + (d - 0.05) / nz - 0.05
			k.quad2(t * Vector3(x0, 0.045, z1), t * Vector3(x1, 0.045, z1), t * Vector3(x1, 0.045, z0), t * Vector3(x0, 0.045, z0), Color("26407e"), Color("3f74b8"))
