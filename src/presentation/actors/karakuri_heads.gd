class_name KarakuriHeads
extends RefCounted
## Helmets. Origin at the neck joint, about 0.24 m tall, front -Z. `e` collects the glowing optics.

const FRAME := ArmorKit.FRAME
const DARK := ArmorKit.PANEL
const LIGHT := ArmorKit.FRAME_LIGHT
const STEEL := ArmorKit.STEEL


static func build(family: String, k: ArmorKit, e: ArmorKit, paint: Array) -> void:
	k.turn([Vector2(0, -0.02), Vector2(0.05, -0.02), Vector2(0.05, 0.0), Vector2(0.036, 0.005), Vector2(0.036, 0.05), Vector2(0, 0.05)], FRAME, Transform3D.IDENTITY, 10)
	match family:
		"tsubame":
			_vector(k, e, paint)
		"kamado":
			_bastion(k, e, paint)
		"hanabi":
			_salvo(k, e, paint)
		"shirasagi":
			_lance(k, e, paint)
		"komainu":
			_colossus(k, e, paint)
		"kitsune":
			_specter(k, e, paint)
		"namazu":
			_dynamo(k, e, paint)
		"silent":
			_silente(k, e, paint)
		"zenith":
			_zenith(k, e, paint)
		"nora":
			_nora(k, e, paint)


## Outline drawn in side view: x points forward, y up. `splay` opens the rear outwards.
static func side_xf(at: Vector3, splay := 0.0, roll := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(90.0 + splay), 0)) * Basis(Vector3.RIGHT, deg_to_rad(roll)), at)


static func _vector(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	# Aerodynamic shell: smooth, so the sun draws one hard band on it.
	k.rbox(Vector3(0, 0.142, 0.022), Vector3(0.196, 0.168, 0.24), 0.068, c[0], Vector3(-5, 0, 0), Vector2(0.86, 0.86))
	var nape := k.armor(Vector3(0, 0.1, 0.122), Vector3(0.12, 0.07, 0.04), c[1], {"ch": 0.012, "base": 0.02})
	k.vent(nape.back, Vector2.ZERO, Vector2(0.07, 0.032), 2)
	# Smoked wraparound glass with two lit blades behind it.
	k.rbox(Vector3(0, 0.122, -0.078), Vector3(0.176, 0.07, 0.074), 0.03, DARK)
	for s: float in [-1.0, 1.0]:
		var eye := Transform3D(Basis.from_euler(Vector3(0, s * 0.3, 0)) * Basis.from_scale(Vector3(s, 1, 1)), Vector3(s * 0.041, 0.124, -0.11))
		e.slab([Vector2(-0.03, -0.012), Vector2(0.014, -0.014), Vector2(0.036, 0.004), Vector2(0.04, 0.024), Vector2(-0.024, 0.004)], 0.016, Color.WHITE, eye, 0.002)
	k.armor(Vector3(0, 0.168, -0.092), Vector3(0.176, 0.026, 0.078), c[1], {"ch": 0.044, "top": Vector2(0.88, 0.8), "deg": Vector3(-12, 0, 0)})
	k.loft([Vector2(-0.056, 0.03), Vector2(-0.05, -0.02), Vector2(0, -0.044), Vector2(0.05, -0.02), Vector2(0.056, 0.03)], [[0.022, 0.5, 0.6, 0, 0.004], [0.052, 0.95, 1.0, 0, 0], [0.092, 1.1, 0.96, 0, 0]], c[1], MeshKit.at(Vector3(0, 0, -0.082)), 0.005)
	# Keel along the crown, trailing past the nape.
	k.slab([Vector2(0.1, 0.196), Vector2(0.02, 0.246), Vector2(-0.12, 0.236), Vector2(-0.2, 0.2), Vector2(-0.13, 0.18), Vector2(0.08, 0.17)], 0.032, c[1], side_xf(Vector3.ZERO), 0.008)
	for s: float in [-1.0, 1.0]:
		k.disc(Vector3(s * 0.1, 0.122, 0.02), Vector3(s, 0, 0), 0.04, 0.03, c[1], c[2], 16)
		k.slab([Vector2(0.03, -0.012), Vector2(-0.03, -0.024), Vector2(-0.16, -0.012), Vector2(-0.19, 0.004), Vector2(-0.05, 0.02), Vector2(0.02, 0.016)], 0.02, c[0], side_xf(Vector3(s * 0.118, 0.122, 0.0), s * 5), 0.006)


static func _bastion(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	k.rbox(Vector3(0, 0.11, 0.012), Vector3(0.232, 0.15, 0.2), 0.05, c[0], Vector3.ZERO, Vector2(0.92, 0.92))
	var shell := k.armor(Vector3(0, 0.1, 0.1), Vector3(0.16, 0.09, 0.03), c[1], {"ch": 0.01})
	k.vent(shell.back, Vector2(0, 0), Vector2(0.1, 0.06), 4)
	k.armor(Vector3(0, 0.098, -0.082), Vector3(0.196, 0.052, 0.05), DARK, {"ch": 0.012})
	# Two square lamps sunk below a massive brow.
	for s: float in [-1.0, 1.0]:
		e.armor(Vector3(s * 0.05, 0.098, -0.104), Vector3(0.062, 0.03, 0.02), Color.WHITE, {"deg": Vector3(0, 0, s * 11)})
		k.disc(Vector3(s * 0.12, 0.09, 0.02), Vector3(s, 0, 0), 0.042, 0.03, c[1], STEEL, 8)
		k.armor(Vector3(s * 0.094, 0.05, -0.07), Vector3(0.05, 0.075, 0.09), c[1], {"ch": 0.014, "base": 0.02})
	k.armor(Vector3(0, 0.138, -0.092), Vector3(0.224, 0.04, 0.074), c[1], {"ch": 0.03, "top": Vector2(0.94, 0.66), "shift": Vector2(0, 0.012)})
	var jaw := k.armor(Vector3(0, 0.044, -0.096), Vector3(0.13, 0.068, 0.07), c[0], {"ch": 0.022, "base": 0.018})
	k.vent(jaw.front, Vector2(0, 0.0), Vector2(0.068, 0.034), 5, FRAME, true)
	# Armoured spine block over the crown.
	var spine := k.armor(Vector3(0, 0.186, 0.022), Vector3(0.078, 0.036, 0.17), c[1], {"cap": 0.014, "top": Vector2(0.86, 0.92)})
	k.bolts(spine.top, [Vector2(0, 0.055), Vector2(0, 0), Vector2(0, -0.055)], 0.009)


static func _salvo(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	k.rbox(Vector3(0, 0.125, 0.01), Vector3(0.196, 0.165, 0.19), 0.036, c[0], Vector3.ZERO, Vector2(0.92, 0.92))
	var shell := k.armor(Vector3(0, 0.12, 0.094), Vector3(0.15, 0.12, 0.03), c[0], {"ch": 0.01})
	k.vent(shell.back, Vector2(0, 0.01), Vector2(0.08, 0.05), 3)
	k.armor(Vector3(0, 0.122, -0.088), Vector3(0.166, 0.122, 0.044), FRAME, {"ch": 0.022, "cap": 0.018, "base": 0.018})
	# Triple rangefinder: one wide lens and two auxiliaries.
	for lens: Array in [[0.03, 0.136, 0.036], [-0.044, 0.15, 0.022], [-0.036, 0.094, 0.027]]:
		var at := Vector3(lens[0], lens[1], -0.11)
		k.turn([Vector2(0, 0), Vector2(lens[2], 0), Vector2(lens[2], 0.016), Vector2(lens[2] * 0.76, 0.016), Vector2(lens[2] * 0.76, 0.006), Vector2(0, 0.006)], STEEL, ArmorKit.along(at, at + Vector3.FORWARD), 14)
		e.turn([Vector2(0, 0), Vector2(lens[2] * 0.72, 0), Vector2(lens[2] * 0.5, 0.012), Vector2(0, 0.013)], Color.WHITE, ArmorKit.along(at, at + Vector3.FORWARD), 14)
	k.armor(Vector3(0, 0.2, -0.05), Vector3(0.192, 0.024, 0.17), c[1], {"ch": 0.03, "top": Vector2(0.9, 0.86), "deg": Vector3(-7, 0, 0)})
	var jaw := k.armor(Vector3(0, 0.044, -0.076), Vector3(0.12, 0.048, 0.086), c[1], {"ch": 0.026, "base": 0.014})
	k.vent(jaw.front, Vector2(0, 0.004), Vector2(0.05, 0.018), 2)
	# Ballistic computer on one side, comms disc on the other.
	var box := k.armor(Vector3(-0.122, 0.135, 0.03), Vector3(0.05, 0.1, 0.12), c[1], {"ch": 0.012, "cap": 0.012})
	k.vent(box.left, Vector2(0, -0.01), Vector2(0.07, 0.04), 3)
	k.rod(Vector3(-0.128, 0.17, 0.05), Vector3(-0.134, 0.268, 0.074), 0.011, STEEL, 6)
	k.disc(Vector3(0.108, 0.122, 0.02), Vector3.RIGHT, 0.044, 0.03, LIGHT, c[1], 12)


static func _lance(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	k.rbox(Vector3(0, 0.145, 0.022), Vector3(0.164, 0.2, 0.196), 0.06, c[0], Vector3(-4, 0, 0), Vector2(0.82, 0.86))
	var prow: PackedVector2Array = [Vector2(-0.076, 0.03), Vector2(-0.066, -0.012), Vector2(0, -0.058), Vector2(0.066, -0.012), Vector2(0.076, 0.03)]
	# Knightly wedge: jaw, dark sight gap, brow.
	k.loft(prow, [[0.03, 0.55, 0.5, 0, 0.012], [0.06, 0.95, 0.95, 0, 0], [0.12, 1, 1, 0, 0]], c[0], MeshKit.at(Vector3(0, 0, -0.082)))
	k.loft(prow, [[0.118, 0.92, 0.86, 0, 0], [0.15, 0.92, 0.86, 0, 0]], DARK, MeshKit.at(Vector3(0, 0, -0.082)), 0.002)
	e.loft(prow, [[0.127, 0.95, 0.93, 0, 0], [0.143, 0.95, 0.93, 0, 0]], Color.WHITE, MeshKit.at(Vector3(0, 0, -0.082)), 0.002)
	k.loft(prow, [[0.147, 1.02, 1.04, 0, 0], [0.168, 1.02, 1.04, 0, 0], [0.22, 0.7, 0.55, 0, 0.045]], c[1], MeshKit.at(Vector3(0, 0, -0.082)))
	k.armor(Vector3(0, 0.13, -0.136), Vector3(0.012, 0.06, 0.016), c[0], {"top": Vector2(1, 1)})
	for s: float in [-1.0, 1.0]:
		var cheek := k.armor(Vector3(s * 0.086, 0.1, -0.01), Vector3(0.022, 0.13, 0.13), c[1], {"ch": 0.006, "cap": 0.035, "base": 0.03, "deg": Vector3(0, s * -7, 0)})
		k.bolts(cheek["right" if s > 0 else "left"], [Vector2(0, 0.0)], 0.013, STEEL)
	# Crane crest: three broad plates sweeping from the crown down the back.
	for i in 3:
		var link := side_xf(Vector3(0, 0.234 - i * i * 0.02, 0.066 + i * 0.066)) * Transform3D(Basis(Vector3.BACK, 0.12 + i * 0.36), Vector3.ZERO)
		var w := 0.05 - i * 0.004
		k.slab([Vector2(0.044, 0.0), Vector2(0.014, w * 0.8), Vector2(-0.066, w * 0.8), Vector2(-0.1, 0.0), Vector2(-0.056, -w), Vector2(0.014, -w)], 0.062 - i * 0.008, c[1] if i != 1 else c[2], link, 0.008)


static func _colossus(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	# Operator-cab look: broad pane behind a steel cage.
	var cab := k.armor(Vector3(0, 0.1, 0.012), Vector3(0.232, 0.15, 0.2), c[0], {"ch": 0.03, "cap": 0.03, "top": Vector2(0.84, 0.86)})
	k.vent(cab.back, Vector2(0, 0), Vector2(0.12, 0.06), 4)
	k.armor(Vector3(0, 0.104, -0.08), Vector3(0.186, 0.092, 0.044), DARK, {"ch": 0.016})
	e.armor(Vector3(0, 0.106, -0.094), Vector3(0.162, 0.062, 0.03), Color(0.8, 0.8, 0.84), {"ch": 0.012, "top": Vector2(0.92, 0.9)})
	for i in 4:
		k.armor(Vector3((i - 1.5) * 0.05, 0.104, -0.122), Vector3(0.012, 0.1, 0.014), c[1], {"deg": Vector3(3, 0, 0)})
	k.armor(Vector3(0, 0.156, -0.1), Vector3(0.21, 0.024, 0.06), c[1], {"ch": 0.018})
	k.armor(Vector3(0, 0.05, -0.096), Vector3(0.2, 0.026, 0.066), c[1], {"ch": 0.018})
	k.armor(Vector3(0, 0.026, -0.066), Vector3(0.14, 0.04, 0.09), FRAME, {"ch": 0.02, "base": 0.014})
	for s: float in [-1.0, 1.0]:
		k.armor(Vector3(s * 0.122, 0.1, 0.01), Vector3(0.03, 0.09, 0.12), c[1], {"ch": 0.008, "cap": 0.012, "base": 0.012})
		k.piston(Vector3(s * 0.124, 0.05, -0.04), Vector3(s * 0.116, 0.16, -0.075), 0.009)
	# Work beacon.
	k.disc(Vector3(0.06, 0.18, 0.04), Vector3.UP, 0.026, 0.014, FRAME)
	e.turn([Vector2(0.018, 0.0), Vector2(0.018, 0.018), Vector2(0.01, 0.026), Vector2(0, 0.026)], Color(0.9, 0.9, 0.9), MeshKit.at(Vector3(0.06, 0.186, 0.04)), 8)


static func _specter(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	k.armor(Vector3(0, 0.105, 0.0), Vector3(0.146, 0.14, 0.17), DARK, {"ch": 0.034, "cap": 0.03})
	# Cowl of separate facets with a forward peak.
	var hood: PackedVector2Array = [Vector2(-0.07, -0.1), Vector2(0, -0.152), Vector2(0.07, -0.1), Vector2(0.1, 0.0), Vector2(0.07, 0.11), Vector2(-0.07, 0.11), Vector2(-0.1, 0.0)]
	k.loft(hood, [[0.15, 1.06, 1.06, 0, -0.004], [0.176, 1.0, 0.94, 0, 0.006], [0.212, 0.56, 0.66, 0, 0.04]], c[0], Transform3D.IDENTITY, 0.012)
	for s: float in [-1.0, 1.0]:
		var side := k.armor(Vector3(s * 0.088, 0.098, 0.024), Vector3(0.03, 0.14, 0.16), c[0], {"ch": 0.01, "base": 0.05, "top": Vector2(1.0, 1.1), "deg": Vector3(0, s * -5, s * 5)})
		k.seam(side["right" if s > 0 else "left"], [Vector2(-0.05, 0.0), Vector2(0.0, 0.0), Vector2(0.03, 0.03)])
		# Fox ears, raked back: sound scoops with a pale lining.
		var ear := MeshKit.at(Vector3(s * 0.066, 0.182, 0.034), Vector3(14, s * -10, s * -14))
		k.slab([Vector2(-0.044, 0.0), Vector2(0.044, 0.0), Vector2(0.036, 0.034), Vector2(s * 0.014, 0.088), Vector2(-0.036, 0.034)], 0.05, c[0], ear, 0.008)
		k.slab([Vector2(-0.026, 0.012), Vector2(0.026, 0.012), Vector2(s * 0.01, 0.062)], 0.06, c[1], ear, 0.004)
	k.armor(Vector3(0, 0.1, 0.1), Vector3(0.15, 0.13, 0.03), c[0], {"ch": 0.01, "base": 0.03})
	# Needle visor over a pointed respirator.
	e.loft([Vector2(-0.066, 0.02), Vector2(-0.06, -0.012), Vector2(0, -0.034), Vector2(0.06, -0.012), Vector2(0.066, 0.02)], [[0.124, 1, 1, 0, 0], [0.137, 1.04, 1.04, 0, 0]], Color.WHITE, MeshKit.at(Vector3(0, 0, -0.082)), 0.002)
	k.loft([Vector2(-0.056, 0.03), Vector2(-0.05, -0.02), Vector2(0, -0.046), Vector2(0.05, -0.02), Vector2(0.056, 0.03)], [[0.022, 0.4, 0.5, 0, 0.006], [0.062, 0.9, 1.0, 0, -0.004], [0.112, 1.05, 0.9, 0, 0]], c[1], MeshKit.at(Vector3(0, 0, -0.076)))


static func _dynamo(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	k.rbox(Vector3(0, 0.122, 0.01), Vector3(0.204, 0.165, 0.2), 0.066, c[0], Vector3.ZERO, Vector2(0.92, 0.92))
	var shell := k.armor(Vector3(0, 0.12, 0.1), Vector3(0.12, 0.09, 0.03), c[0], {"ch": 0.01})
	k.vent(shell.back, Vector2(0, 0.0), Vector2(0.06, 0.05), 3)
	k.armor(Vector3(0, 0.122, -0.086), Vector3(0.17, 0.082, 0.04), FRAME, {"ch": 0.024})
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.045, 0.124, -0.106)
		k.hexagon(at, Vector3.FORWARD, 0.045, 0.024, STEEL, 0.006)
		e.hexagon(at + Vector3(0, 0, -0.012), Vector3.FORWARD, 0.031, 0.018, Color(0.88, 0.88, 0.9), 0.007)
		# Winding on each ear, capped in lime.
		k.coil(Vector3(s * 0.098, 0.112, 0.016), Vector3(s * 0.142, 0.112, 0.016), 0.05, 3, c[2])
		k.disc(Vector3(s * 0.148, 0.112, 0.016), Vector3(s, 0, 0), 0.042, 0.018, c[1], FRAME, 6)
	for s: float in [-1.0, 1.0]:
		k.armor(Vector3(s * 0.05, 0.171, -0.084), Vector3(0.1, 0.024, 0.056), c[1], {"ch": 0.014, "top": Vector2(0.86, 0.7), "shift": Vector2(0, 0.012), "tier": false, "deg": Vector3(-8, 0, s * 7)})
	var jaw := k.armor(Vector3(0, 0.05, -0.078), Vector3(0.13, 0.058, 0.084), c[1], {"ch": 0.034, "base": 0.02})
	k.vent(jaw.front, Vector2(0, 0.004), Vector2(0.046, 0.024), 3, FRAME, true)
	# Ceramic-style insulator stack behind the crown.
	k.coil(Vector3(0, 0.186, 0.05), Vector3(0, 0.236, 0.062), 0.036, 3, STEEL, FRAME)


static func _silente(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	k.rbox(Vector3(0, 0.138, 0.02), Vector3(0.18, 0.2, 0.2), 0.068, c[0], Vector3.ZERO, Vector2(0.86, 0.88))
	# Blank faceplate split by one optic slit.
	var plate := k.armor(Vector3(0, 0.122, -0.084), Vector3(0.15, 0.19, 0.056), c[1], {"ch": 0.034, "cap": 0.05, "base": 0.06, "top": Vector2(0.96, 1.0), "tier": false})
	k.seam(plate.front, [Vector2(0, -0.028), Vector2(0, -0.05)], 0.004)
	k.armor(Vector3(0, 0.142, -0.096), Vector3(0.156, 0.026, 0.044), DARK, {"ch": 0.034, "bevel": 0.002})
	e.armor(Vector3(0, 0.142, -0.101), Vector3(0.136, 0.011, 0.05), Color.WHITE, {"ch": 0.03, "bevel": 0.002})
	for s: float in [-1.0, 1.0]:
		k.armor(Vector3(s * 0.092, 0.12, 0.02), Vector3(0.018, 0.1, 0.12), c[1], {"ch": 0.005, "cap": 0.03, "base": 0.03})
	# The same blank plate again behind: from the back it still has no face.
	k.armor(Vector3(0, 0.13, 0.116), Vector3(0.12, 0.13, 0.03), c[1], {"ch": 0.03, "cap": 0.03, "base": 0.03, "tier": false})


## Rays of a dial between two hours counted from noon, straight and pointed. Drawn facing -Z.
static func rays(k: ArmorKit, xf: Transform3D, hours: Array, near: float, far: float, width: float, thick: float, paint: Color) -> void:
	for hour: float in hours:
		k.slab([Vector2(-width, near), Vector2(width, near), Vector2(width * 0.16, far), Vector2(-width * 0.16, far)],
				thick, paint, xf * Transform3D(Basis(Vector3.BACK, -TAU * hour / 12.0), Vector3.ZERO), 0.003)


## Flat ring sector of a dial between two hours, drawn facing -Z.
static func band(k: ArmorKit, xf: Transform3D, from: float, to: float, inner: float, outer: float, thick: float, paint: Color, steps := 10) -> void:
	if k.plain:
		steps = mini(steps, 5)
	var line := PackedVector2Array()
	var back := PackedVector2Array()
	for i in steps + 1:
		var a := TAU * lerpf(from, to, float(i) / steps) / 12.0
		line.append(Vector2(sin(a), cos(a)) * outer)
		back.append(Vector2(sin(a), cos(a)) * inner)
	back.reverse()
	line.append_array(back)
	k.slab(line, thick, paint, xf, 0.004)


static func _zenith(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	k.rbox(Vector3(0, 0.142, 0.02), Vector3(0.178, 0.19, 0.208), 0.064, c[0], Vector3(-3, 0, 0), Vector2(0.86, 0.88))
	var nape := k.armor(Vector3(0, 0.106, 0.116), Vector3(0.116, 0.1, 0.034), c[1], {"ch": 0.014, "base": 0.03, "cap": 0.02})
	k.vent(nape.back, Vector2(0, 0.004), Vector2(0.06, 0.04), 3)
	# A calm face: smoked glass, two level eyes and a pale chin.
	k.rbox(Vector3(0, 0.128, -0.076), Vector3(0.162, 0.074, 0.072), 0.028, DARK)
	for s: float in [-1.0, 1.0]:
		var eye := Transform3D(Basis.from_euler(Vector3(0, s * 0.28, 0)) * Basis.from_scale(Vector3(s, 1, 1)), Vector3(s * 0.04, 0.128, -0.108))
		e.slab([Vector2(-0.026, -0.008), Vector2(0.03, -0.011), Vector2(0.038, 0.004), Vector2(0.028, 0.013), Vector2(-0.022, 0.007)], 0.016, Color.WHITE, eye, 0.002)
	var prow: PackedVector2Array = [Vector2(-0.058, 0.03), Vector2(-0.05, -0.018), Vector2(-0.018, -0.042), Vector2(0.018, -0.042), Vector2(0.05, -0.018), Vector2(0.058, 0.03)]
	k.loft(prow, [[0.02, 0.5, 0.6, 0, 0.006], [0.05, 0.94, 1.0, 0, 0], [0.098, 1.1, 0.98, 0, 0]], c[0], MeshKit.at(Vector3(0, 0, -0.078)), 0.005)
	k.armor(Vector3(0, 0.034, -0.108), Vector3(0.03, 0.036, 0.03), c[1], {"ch": 0.008, "top": Vector2(1.3, 1.0)})
	# Gold circlet with the noon mark lit on the brow.
	k.armor(Vector3(0, 0.178, -0.082), Vector3(0.176, 0.026, 0.08), c[1], {"ch": 0.044, "top": Vector2(0.94, 0.88), "deg": Vector3(-7, 0, 0)})
	var gem: PackedVector2Array = [Vector2(0, -0.024), Vector2(0.013, 0.0), Vector2(0, 0.034), Vector2(-0.013, 0.0)]
	k.slab([Vector2(0, -0.034), Vector2(0.021, 0.0), Vector2(0, 0.048), Vector2(-0.021, 0.0)], 0.02, c[2], MeshKit.at(Vector3(0, 0.184, -0.114), Vector3(-14, 0, 0)), 0.003)
	e.slab(gem, 0.03, Color.WHITE, MeshKit.at(Vector3(0, 0.184, -0.114), Vector3(-14, 0, 0)), 0.003)
	for s: float in [-1.0, 1.0]:
		var cheek := k.armor(Vector3(s * 0.091, 0.112, 0.012), Vector3(0.024, 0.1, 0.1), c[0], {"ch": 0.006, "cap": 0.02, "base": 0.03, "deg": Vector3(0, s * -5, 0)})
		k.bolts(cheek["right" if s > 0 else "left"], [Vector2(0, 0.0)], 0.014, c[1])
	# A sun coming up behind the brow: five broad plates, the tallest at noon.
	var crest := MeshKit.at(Vector3(0, 0.142, -0.012), Vector3(-16, 0, 0))
	for i in 5:
		var hour := (i - 2) * 0.86
		var reach: float = [0.122, 0.142, 0.166, 0.142, 0.122][i]
		band(k, crest, hour - 0.4, hour + 0.4, 0.05, reach, 0.026 if i % 2 == 0 else 0.018, c[1] if i % 2 == 0 else c[0], 2)
	band(k, crest, -2.7, 2.7, 0.086, 0.108, 0.036, c[1])


## Crimped bottle cap lying on `at` and facing `axis`, with a painted middle.
static func cap(k: ArmorKit, at: Vector3, axis: Vector3, r: float, h: float, paint: Color, mark: Color) -> void:
	var teeth := 6 if k.plain else 12
	var rim := PackedVector2Array()
	for i in teeth * 2:
		var a := TAU * i / (teeth * 2)
		rim.append(Vector2(sin(a), cos(a)) * r * (1.0 if i % 2 == 0 else 0.88))
	var xf := ArmorKit.along(at, at + axis)
	k.loft(rim, [[0.0, 1.0, 1.0, 0, 0], [h * 0.6, 0.9, 0.9, 0, 0], [h, 0.76, 0.76, 0, 0]], paint, xf, 0.002)
	k.turn([Vector2(0, h * 0.9), Vector2(r * 0.5, h * 0.9), Vector2(r * 0.5, h * 1.12), Vector2(0, h * 1.12)], mark, xf, 12, [], 0.002)


## Sheet of another colour riveted over a hole, never quite straight. Lies on XY facing +Z.
static func patch(k: ArmorKit, xf: Transform3D, size: Vector2, paint: Color, bolt := 0.0075) -> void:
	var w := size.x * 0.5
	var h := size.y * 0.5
	k.slab([Vector2(-w, -h), Vector2(w * 0.7, -h), Vector2(w, -h * 0.6), Vector2(w * 0.94, h), Vector2(-w * 0.9, h * 0.92)], 0.014, paint, xf, 0.003)
	var face := ArmorKit.Face.new()
	face.xf = xf.translated_local(Vector3(0, 0, 0.007))
	k.bolts(face, [Vector2(-w * 0.7, -h * 0.68), Vector2(w * 0.62, -h * 0.64), Vector2(w * 0.68, h * 0.68), Vector2(-w * 0.64, h * 0.62)], bolt)


static func _nora(k: ArmorKit, e: ArmorKit, c: Array) -> void:
	# Half the helmet is one robot and the other half is another.
	k.armor(Vector3(0, 0.124, 0.014), Vector3(0.2, 0.168, 0.196), c[0], {"ch": 0.03, "cap": 0.03, "base": 0.024, "top": Vector2(0.86, 0.88), "tier": false})
	var cheek := k.armor(Vector3(0.094, 0.108, 0.012), Vector3(0.034, 0.12, 0.15), c[1], {"ch": 0.008, "cap": 0.02, "base": 0.02, "deg": Vector3(0, -4, 3)})
	k.bolts(cheek.right, [Vector2(-0.04, 0.03), Vector2(0.04, -0.03)], 0.009)
	k.disc(Vector3(-0.104, 0.1, 0.02), Vector3.LEFT, 0.036, 0.026, c[2], STEEL, 8)
	var nape := k.armor(Vector3(0, 0.11, 0.112), Vector3(0.12, 0.09, 0.03), c[2], {"ch": 0.01, "deg": Vector3(0, 0, 5)})
	k.vent(nape.back, Vector2.ZERO, Vector2(0.07, 0.044), 3)
	k.armor(Vector3(0, 0.12, -0.082), Vector3(0.178, 0.1, 0.044), DARK, {"ch": 0.018})
	# One lens came off something larger than the other.
	for lens: Array in [[0.043, 0.128, 0.047, STEEL], [-0.049, 0.119, 0.027, c[2]]]:
		var at := Vector3(lens[0], lens[1], -0.1)
		var r: float = lens[2]
		var forward := ArmorKit.along(at, at + Vector3.FORWARD)
		k.turn([Vector2(0, 0), Vector2(r, 0), Vector2(r, 0.02), Vector2(r * 0.76, 0.02), Vector2(r * 0.76, 0.008), Vector2(0, 0.008)], lens[3], forward, 12)
		e.turn([Vector2(0, 0.004), Vector2(r * 0.72, 0.004), Vector2(r * 0.5, 0.017), Vector2(0, 0.018)], Color.WHITE, forward, 12)
	# Brows at odds: one raised, one sunk.
	k.armor(Vector3(0.047, 0.187, -0.084), Vector3(0.1, 0.022, 0.06), c[1], {"ch": 0.012, "deg": Vector3(-8, 0, 7), "tier": false})
	k.armor(Vector3(-0.05, 0.158, -0.092), Vector3(0.094, 0.026, 0.056), c[0], {"ch": 0.012, "deg": Vector3(-6, 0, 9), "tier": false})
	var jaw := k.armor(Vector3(0, 0.05, -0.084), Vector3(0.108, 0.056, 0.084), c[2], {"ch": 0.024, "base": 0.014, "tier": false})
	k.rect(jaw.front, Vector2(0, 0.012), Vector2(0.024, 0.014), DARK)
	k.seam(jaw.front, [Vector2(-0.022, -0.014), Vector2(0, -0.006), Vector2(0.022, -0.014)], 0.004)
	patch(k, MeshKit.at(Vector3(-0.03, 0.209, 0.022), Vector3(-90, 14, 0)), Vector2(0.084, 0.1), c[1])
	# Two tin ears: a sound one and one that lost a fight, folded over at the tip.
	var sound := MeshKit.at(Vector3(-0.072, 0.176, 0.026), Vector3(6, 12, 13))
	k.slab([Vector2(-0.044, 0.0), Vector2(0.042, 0.0), Vector2(0.034, 0.034), Vector2(-0.012, 0.104), Vector2(-0.038, 0.05)], 0.032, c[0], sound, 0.006)
	k.slab([Vector2(-0.026, 0.014), Vector2(0.024, 0.014), Vector2(-0.01, 0.074)], 0.042, c[2], sound, 0.003)
	var torn := MeshKit.at(Vector3(0.072, 0.178, 0.026), Vector3(6, -12, -15))
	k.slab([Vector2(-0.042, 0.0), Vector2(0.044, 0.0), Vector2(0.038, 0.052), Vector2(-0.022, 0.058)], 0.032, c[1], torn, 0.006)
	k.slab([Vector2(-0.024, 0.0), Vector2(0.034, 0.0), Vector2(0.018, 0.054)], 0.026, c[1], torn * MeshKit.at(Vector3(0.006, 0.054, -0.008), Vector3(-52, 0, -64)), 0.005)
	k.rod(torn * Vector3(-0.024, 0.056, -0.014), torn * Vector3(0.04, 0.05, -0.014), 0.007, STEEL, 6)
