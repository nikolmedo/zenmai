class_name KarakuriArms
extends RefCounted
## Arms built for the right side (+X is outwards) and mirrored for the left.
## `u` hangs from the shoulder to the elbow at y -0.13; `f` from the elbow down.

const FRAME := ArmorKit.FRAME
const DARK := ArmorKit.PANEL
const LIGHT := ArmorKit.FRAME_LIGHT
const STEEL := ArmorKit.STEEL
const OUT := Vector3.RIGHT
## Paint of the upper arm: bare metal there breaks the colour blocks from afar.
const SLEEVE := {"tsubame": 1, "kamado": 1, "hanabi": 2, "shirasagi": 0, "komainu": 1, "kitsune": 1, "namazu": 0, "silent": 0, "zenith": 1, "nora": 2}
const BULK := {"kamado": 1.25, "komainu": 1.3, "namazu": 1.1, "hanabi": 1.05, "shirasagi": 0.88, "kitsune": 0.88, "silent": 0.92}


static func build(family: String, left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var b: float = BULK.get(family, 1.0)
	u.ball(Vector3.ZERO, Vector3.ONE * 0.044 * b, FRAME, Vector3.ZERO, 12)
	u.armor(Vector3(0, -0.07, 0), Vector3(0.05, 0.1, 0.056) * Vector3(b, 1, b), c[SLEEVE[family]], {"ch": 0.012, "tier": false})
	u.piston(Vector3(0, -0.03, 0.034 * b), Vector3(0, -0.13, 0.03 * b), 0.011)
	u.disc(Vector3(0.026 * b, -0.13, 0), OUT, 0.036 * b, 0.022, FRAME, STEEL, 10)
	u.disc(Vector3(-0.026 * b, -0.13, 0), -OUT, 0.036 * b, 0.022, FRAME, LIGHT, 10)
	f.armor(Vector3(0, -0.026, 0), Vector3(0.036, 0.06, 0.05) * Vector3(b, 1, b), FRAME, {"ch": 0.01})
	match family:
		"tsubame":
			_vector(left, u, f, c)
		"kamado":
			_bastion(left, u, f, c)
		"hanabi":
			_salvo(left, u, f, c)
		"shirasagi":
			_lance(left, u, f, c)
		"komainu":
			_colossus(left, u, f, c)
		"kitsune":
			_specter(left, u, f, c)
		"namazu":
			_dynamo(left, u, f, c)
		"silent":
			_silente(left, u, f, c)
		"zenith":
			_zenith(left, u, f, c)
		"nora":
			_nora(left, u, f, c)


## Articulated mechanical hand: wrist, palm plate, three two-joint fingers and a thumb.
static func _hand(f: ArmorKit, y: float, s: float, plate: Color) -> void:
	if f.plain:
		f.armor(Vector3(0.002, y - 0.03 * s, 0), Vector3(0.05, 0.075, 0.075) * s, plate)
		f.armor(Vector3(-0.004, y - 0.09 * s, -0.004), Vector3(0.036, 0.06, 0.07) * s, FRAME, {"deg": Vector3(0, 0, -16)})
		return
	# Wrist: ribbed collar and two tendons running into the palm.
	f.coil(Vector3(0, y + 0.036 * s, 0), Vector3(0, y - 0.006 * s, 0), 0.024 * s, 3, LIGHT)
	for z: float in [-0.02, 0.02]:
		f.rod(Vector3(-0.017 * s, y + 0.032 * s, z * s), Vector3(-0.018 * s, y - 0.02 * s, z * 1.15 * s), 0.0045 * s, STEEL, 6)
	f.armor(Vector3(0, y - 0.03 * s, 0), Vector3(0.04, 0.05, 0.072) * s, FRAME, {"ch": 0.008 * s, "top": Vector2(0.86, 0.8)})
	# Back of the hand in the family colour, with a raised knuckle guard; soft pad on the palm.
	f.armor(Vector3(0.022 * s, y - 0.022 * s, 0), Vector3(0.014, 0.042, 0.066) * s, plate, {"ch": 0.003 * s, "cap": 0.012 * s, "tier": false})
	f.armor(Vector3(0.025 * s, y - 0.05 * s, 0), Vector3(0.018, 0.017, 0.076) * s, plate, {"ch": 0.004 * s, "tier": false})
	f.armor(Vector3(-0.021 * s, y - 0.034 * s, 0.006 * s), Vector3(0.008, 0.034, 0.046) * s, ArmorKit.PANEL, {"bevel": 0.002})
	for i in 4:
		# Fingers of different length in three joints, curling a little more towards the last one.
		var z := (i - 1.5) * 0.0186 * s
		var l: float = [0.92, 1.05, 1.0, 0.84][i] * s
		var curl := 6.0 + i * 5.0
		var at := Vector3(0.008 * s, y - 0.056 * s, z)
		for j in 3:
			var tilt := deg_to_rad(-curl - j * (20.0 + i * 2.0))
			var way := Vector3(sin(tilt), -cos(tilt), 0)
			var part: float = [0.03, 0.025, 0.021][j] * l
			f.armor(at + way * part * 0.5, Vector3([0.02, 0.018, 0.0155][j] * s, part * 1.02, 0.0165 * s), [FRAME, LIGHT, FRAME][j], {"bevel": 0.0022, "deg": Vector3(0, 0, rad_to_deg(tilt)), "tier": false})
			at += way * part
	# Thumb on a ball joint, reaching across the palm.
	f.disc(Vector3(-0.004 * s, y - 0.022 * s, -0.036 * s), Vector3(0, 0, -1), 0.012 * s, 0.012 * s, LIGHT, STEEL, 10)
	f.armor(Vector3(-0.01 * s, y - 0.04 * s, -0.046 * s), Vector3(0.019, 0.034, 0.018) * s, FRAME, {"bevel": 0.0025, "deg": Vector3(20, 0, -12), "tier": false})
	f.armor(Vector3(-0.019 * s, y - 0.066 * s, -0.049 * s), Vector3(0.016, 0.028, 0.0155) * s, LIGHT, {"bevel": 0.0025, "deg": Vector3(4, 0, -24), "tier": false})



static func _vector(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	# Smooth shoulder shell over one blue skirt plate.
	u.rbox(Vector3(0.042, 0.022, 0), Vector3(0.12, 0.12, 0.15), 0.046, c[1], Vector3(0, 0, -10), Vector2(0.86, 0.86))
	u.armor(Vector3(0.052, -0.044, 0), Vector3(0.108, 0.03, 0.142), c[0], {"ch": 0.026, "deg": Vector3(0, 0, -10)})
	var guard := f.armor(Vector3(0.008, -0.1, 0), Vector3(0.092, 0.156, 0.106), c[0], {"ch": 0.02, "base": 0.02, "cap": 0.03, "top": Vector2(0.8, 0.84)})
	f.seam(guard.front, [Vector2(-0.02, -0.03), Vector2(0.02, -0.044)])
	_hand(f, -0.19, 1.05, c[1])
	# Scabbard fairing with the retractable blade: out on the right arm, half stowed on the left.
	f.slab([Vector2(-0.036, 0.0), Vector2(-0.024, 0.052), Vector2(0.026, 0.04), Vector2(0.04, -0.03), Vector2(0.03, -0.15), Vector2(-0.026, -0.15)], 0.044, c[1], Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.068, -0.05, 0)), 0.01)
	var reach := 0.0 if not left else 0.13
	f.slab([Vector2(-0.036, 0.0), Vector2(0.034, 0.0), Vector2(0.046, -0.22), Vector2(-0.006, -0.35), Vector2(-0.038, -0.25)], 0.024, STEEL, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.072, -0.13 + reach, 0)), 0.005)


static func _bastion(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var pad := u.armor(Vector3(0.076, 0.044, 0), Vector3(0.2, 0.19, 0.25), c[0], {"ch": 0.034, "cap": 0.05, "base": 0.016, "top": Vector2(0.8, 0.84), "shift": Vector2(-0.01, 0), "deg": Vector3(0, 0, -5)})
	u.bolts(pad.right, [Vector2(-0.07, -0.04), Vector2(0.07, -0.04)], 0.012)
	u.armor(Vector3(0.08, -0.06, 0), Vector3(0.212, 0.036, 0.262), c[1], {"ch": 0.036, "deg": Vector3(0, 0, -5)})
	if left:
		var guard := f.armor(Vector3(0.01, -0.095, 0), Vector3(0.13, 0.15, 0.14), c[0], {"ch": 0.028, "base": 0.02, "cap": 0.024, "top": Vector2(0.84, 0.86)})
		f.seam(guard.right, [Vector2(-0.03, -0.02), Vector2(0.03, -0.02)])
		f.armor(Vector3(0.012, -0.158, 0), Vector3(0.146, 0.03, 0.156), c[1], {"ch": 0.032})
		# Pneumatic ram: a fat sleeve drives one round striking drum.
		f.turn([Vector2(0, -0.2), Vector2(0.056, -0.2), Vector2(0.08, -0.18), Vector2(0.08, -0.105), Vector2(0.068, -0.092), Vector2(0.048, -0.092), Vector2(0.048, 0), Vector2(0, 0)], c[0], MeshKit.at(Vector3(0.006, -0.165, 0)), 14, [STEEL, STEEL, c[0], c[0], LIGHT, LIGHT, LIGHT])
	else:
		# Hydraulic fist: exposed rams drive one solid striking block.
		f.armor(Vector3(0.006, -0.066, 0), Vector3(0.12, 0.09, 0.13), c[1], {"ch": 0.026, "cap": 0.02})
		for z: float in [-0.044, 0.044]:
			f.piston(Vector3(0.056, -0.05, z), Vector3(0.056, -0.17, z), 0.017, c[0])
			f.piston(Vector3(-0.044, -0.05, z), Vector3(-0.044, -0.17, z), 0.017, c[0])
		f.rod(Vector3(0, -0.1, 0), Vector3(0, -0.18, 0), 0.04, LIGHT, 10)
		var ram := f.armor(Vector3(0.006, -0.225, 0), Vector3(0.17, 0.125, 0.18), c[0], {"ch": 0.036, "cap": 0.024, "base": 0.03})
		f.bolts(ram.right, [Vector2(-0.05, 0.03), Vector2(0.05, 0.03)], 0.011)
		for z in 3:
			f.armor(Vector3(0.006, -0.29, (z - 1) * 0.048), Vector3(0.12, 0.034, 0.038), STEEL, {"ch": 0.006, "base": 0.012})


static func _salvo(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var pad := u.armor(Vector3(0.05, 0.028, 0), Vector3(0.14, 0.12, 0.17), c[1], {"ch": 0.018, "cap": 0.028, "top": Vector2(0.92, 0.9), "shift": Vector2(-0.006, 0)})
	u.seam(pad.right, [Vector2(-0.05, 0.01), Vector2(0.05, 0.01)])
	u.armor(Vector3(0.052, -0.044, 0), Vector3(0.126, 0.03, 0.156), c[0], {"ch": 0.02})
	if left:
		# Three-barrel cluster with a feed box.
		var body := f.armor(Vector3(0.004, -0.085, 0), Vector3(0.12, 0.12, 0.126), c[0], {"ch": 0.03, "cap": 0.03, "base": 0.012})
		f.vent(body.right, Vector2(0, -0.01), Vector2(0.05, 0.05), 3)
		for i in 3:
			var a := TAU * i / 3 + PI
			var at := Vector3(0.004 + sin(a) * 0.032, -0.135, cos(a) * 0.032)
			f.turn([Vector2(0, -0.14), Vector2(0.013, -0.14), Vector2(0.013, -0.155), Vector2(0.024, -0.155), Vector2(0.024, -0.125), Vector2(0.018, -0.12), Vector2(0.018, 0.0), Vector2(0, 0)], LIGHT, MeshKit.at(at), 10, [DARK, DARK, c[1], c[1], c[1], LIGHT, LIGHT])
		f.disc(Vector3(0.004, -0.205, 0), Vector3.DOWN, 0.062, 0.02, FRAME, FRAME, 12)
		f.armor(Vector3(0.076, -0.08, 0.01), Vector3(0.036, 0.09, 0.09), c[1], {"ch": 0.008, "cap": 0.02})
	else:
		# Mortar: short, wide bore with recoil sleeve.
		f.armor(Vector3(0.004, -0.07, 0), Vector3(0.12, 0.09, 0.13), c[0], {"ch": 0.03, "cap": 0.03})
		f.turn([Vector2(0, -0.17), Vector2(0.05, -0.17), Vector2(0.05, -0.188), Vector2(0.074, -0.188), Vector2(0.078, -0.15), Vector2(0.066, -0.14), Vector2(0.066, -0.08), Vector2(0.074, -0.074), Vector2(0.074, -0.03), Vector2(0, -0.03)], c[1], MeshKit.at(Vector3(0.004, -0.08, 0)), 14, [DARK, DARK, STEEL, c[1], c[1], LIGHT, c[1], c[1], c[1]])
		for z: float in [-0.066, 0.066]:
			f.piston(Vector3(0.004, -0.1, z), Vector3(0.004, -0.23, z), 0.014, c[2])


static func _lance(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	# Pauldron under one folded wing plate.
	u.armor(Vector3(0.042, 0.02, 0), Vector3(0.112, 0.11, 0.14), c[0], {"ch": 0.026, "cap": 0.04, "top": Vector2(0.84, 0.84), "deg": Vector3(0, 0, -14)})
	u.slab([Vector2(-0.076, 0.04), Vector2(0.076, 0.04), Vector2(0.062, -0.05), Vector2(0.0, -0.11), Vector2(-0.062, -0.05)], 0.032, c[1], Transform3D(Basis.from_euler(Vector3(0, PI / 2, 0.0)).rotated(Vector3.BACK, 0.16), Vector3(0.102, 0.01, 0)), 0.008)
	f.armor(Vector3(0.004, -0.1, 0), Vector3(0.096, 0.156, 0.112), c[0], {"ch": 0.024, "base": 0.02, "cap": 0.03, "top": Vector2(0.8, 0.8)})
	if left:
		# Short blade: broad leaf-shaped sword under a blue hilt guard.
		_hand(f, -0.186, 0.96, c[1])
		var side := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.072, -0.09, 0))
		f.slab([Vector2(-0.03, 0.0), Vector2(0.03, 0.0), Vector2(0.046, -0.12), Vector2(0.0, -0.235), Vector2(-0.046, -0.12)], 0.024, STEEL, side, 0.007)
		f.slab([Vector2(-0.05, 0.05), Vector2(0.0, 0.09), Vector2(0.05, 0.05), Vector2(0.056, -0.05), Vector2(0.0, -0.085), Vector2(-0.056, -0.05)], 0.042, c[1], side, 0.008)
	else:
		# Lance: guard cone and a square-section point.
		f.turn([Vector2(0, -0.09), Vector2(0.036, -0.09), Vector2(0.056, -0.03), Vector2(0.088, 0.012), Vector2(0.08, 0.028), Vector2(0.036, 0.036), Vector2(0, 0.036)], c[1], MeshKit.at(Vector3(0.002, -0.18, 0)), 10, [c[2], c[1], c[1], STEEL])
		var section: PackedVector2Array = [Vector2(0, -0.036), Vector2(0.029, 0), Vector2(0, 0.036), Vector2(-0.029, 0)]
		f.loft(section, [[-0.36, 0.04, 0.04, 0, 0], [-0.25, 0.74, 0.74, 0, 0], [0.0, 1.15, 1.15, 0, 0]], STEEL, MeshKit.at(Vector3(0.002, -0.21, 0)), 0.003)


static func _colossus(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var pad := u.armor(Vector3(0.056, 0.03, 0), Vector3(0.17, 0.14, 0.2), c[0], {"ch": 0.014, "cap": 0.03, "top": Vector2(0.94, 0.86)})
	u.bolts(pad.right, [Vector2(-0.06, -0.03), Vector2(0.06, -0.03)], 0.012)
	u.rect(pad.front, Vector2(-0.03, -0.034), Vector2(0.024, 0.02), c[2], 0.0015, 0.006)
	u.rect(pad.front, Vector2(0.01, -0.034), Vector2(0.024, 0.02), c[2], 0.0015, 0.006)
	u.armor(Vector3(0.05, 0.108, 0), Vector3(0.12, 0.026, 0.14), c[1], {"ch": 0.02, "top": Vector2(0.9, 0.9)})
	var guard := f.armor(Vector3(0.006, -0.09, 0), Vector3(0.12, 0.14, 0.13), c[0], {"ch": 0.018, "cap": 0.024, "top": Vector2(0.88, 0.9)})
	f.vent(guard.right, Vector2(0, 0.012), Vector2(0.06, 0.04), 3)
	f.piston(Vector3(0.076, -0.03, -0.03), Vector3(0.076, -0.19, -0.03), 0.017, c[1])
	f.armor(Vector3(0.004, -0.17, 0), Vector3(0.11, 0.04, 0.12), c[1], {"ch": 0.02})
	if left:
		# Crushing press: two plates on guide rods.
		for z: float in [-0.04, 0.04]:
			f.rod(Vector3(0.03, -0.18, z), Vector3(0.03, -0.3, z), 0.012, STEEL, 8)
		var upper := f.armor(Vector3(0.004, -0.212, 0), Vector3(0.16, 0.046, 0.17), c[1], {"ch": 0.02})
		f.corners(upper.right, 0.014, 0.007)
		var lower := f.armor(Vector3(0.004, -0.3, 0), Vector3(0.17, 0.044, 0.18), c[0], {"ch": 0.022, "base": 0.014})
		for i in 4:
			f.rect(lower.front, Vector2((i - 1.5) * 0.032, 0.004), Vector2(0.015, 0.022), c[2] if i % 2 == 0 else DARK, 0.0015, 0.005)
			f.armor(Vector3(-0.045 + i * 0.03, -0.27, 0), Vector3(0.016, 0.02, 0.14), STEEL, {"top": Vector2(0.4, 1.0), "bevel": 0.003})
	else:
		# Excavator claw: side jaws and three curved front teeth over a bucket shell.
		f.disc(Vector3(0.004, -0.2, 0), OUT, 0.044, 0.13, FRAME, STEEL, 12)
		var profile: PackedVector2Array = [Vector2(-0.05, 0.0), Vector2(0.04, 0.012), Vector2(0.092, -0.05), Vector2(0.082, -0.125), Vector2(0.028, -0.168), Vector2(0.044, -0.11), Vector2(0.034, -0.064), Vector2(-0.03, -0.044)]
		for i in 3:
			f.slab(profile, 0.036, c[1], KarakuriHeads.side_xf(Vector3(0.004 + (i - 1) * 0.048, -0.2, 0)), 0.005)
			f.slab([Vector2(0.034, -0.142), Vector2(0.072, -0.128), Vector2(0.006, -0.196)], 0.026, STEEL, KarakuriHeads.side_xf(Vector3(0.004 + (i - 1) * 0.048, -0.2, 0)), 0.004)
		var thumb: PackedVector2Array = [Vector2(-0.02, 0.01), Vector2(-0.07, -0.03), Vector2(-0.076, -0.09), Vector2(-0.02, -0.15), Vector2(-0.034, -0.086), Vector2(-0.014, -0.04)]
		f.slab(thumb, 0.07, c[2], KarakuriHeads.side_xf(Vector3(0.004, -0.2, 0)), 0.005)


static func _specter(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	# Shingled shoulder: three raked scales.
	for i in 3:
		u.armor(Vector3(0.032 + i * 0.012, 0.04 - i * 0.034, 0), Vector3(0.1 - i * 0.008, 0.034, 0.142 - i * 0.012), [c[0], c[1], c[0]][i], {"ch": 0.03, "top": Vector2(0.8, 0.84), "deg": Vector3(0, 0, -20 - i * 4)})
	f.armor(Vector3(0.004, -0.096, 0), Vector3(0.096, 0.15, 0.114), c[1], {"ch": 0.026, "base": 0.03, "cap": 0.03, "top": Vector2(0.78, 0.8)})
	f.armor(Vector3(0.004, -0.158, 0), Vector3(0.108, 0.034, 0.126), c[0], {"ch": 0.028})
	if left:
		# Horseshoe magnet with bare steel poles.
		for z: float in [-1.0, 1.0]:
			var half := KarakuriHeads.side_xf(Vector3(0.004, -0.17, 0), -45) * Transform3D(Basis.from_scale(Vector3(z, 1, 1)), Vector3.ZERO)
			f.slab([Vector2(0, 0.0), Vector2(0.046, -0.006), Vector2(0.074, -0.04), Vector2(0.076, -0.104), Vector2(0.036, -0.104), Vector2(0.034, -0.062), Vector2(0.02, -0.044), Vector2(0, -0.042)], 0.056, c[2], half, 0.007)
			f.slab([Vector2(0.034, -0.104), Vector2(0.078, -0.104), Vector2(0.078, -0.15), Vector2(0.034, -0.15)], 0.06, STEEL, half, 0.005)
	else:
		# Arc emitter: twin prongs around an induction stack.
		f.coil(Vector3(0.002, -0.172, 0), Vector3(0.002, -0.236, 0), 0.044, 3, c[2])
		for z: float in [-1.0, 1.0]:
			f.slab([Vector2(0.022, 0.0), Vector2(0.06, -0.004), Vector2(0.07, -0.08), Vector2(0.026, -0.15), Vector2(0.042, -0.076)], 0.044, STEEL, KarakuriHeads.side_xf(Vector3(0.002, -0.17, 0)) * Transform3D(Basis.from_scale(Vector3(z, 1, 1)), Vector3.ZERO), 0.006)


static func _dynamo(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var pad := u.armor(Vector3(0.05, 0.02, 0), Vector3(0.14, 0.12, 0.17), c[0], {"ch": 0.044, "cap": 0.036, "base": 0.016, "top": Vector2(0.9, 0.9)})
	u.coil(Vector3(0.05, 0.076, 0), Vector3(0.056, 0.116, 0), 0.044, 3, c[2])
	u.armor(Vector3(0.056, 0.124, 0), Vector3(0.07, 0.018, 0.08), c[1], {"ch": 0.022})
	u.vent(pad.right, Vector2(0, -0.006), Vector2(0.05, 0.04), 3)
	if left:
		var guard := f.armor(Vector3(0.006, -0.095, 0), Vector3(0.108, 0.15, 0.12), c[0], {"ch": 0.032, "base": 0.024, "cap": 0.03, "top": Vector2(0.84, 0.86)})
		f.seam(guard.right, [Vector2(-0.024, 0.0), Vector2(0.024, 0.0)])
		f.armor(Vector3(0.006, -0.152, 0), Vector3(0.12, 0.022, 0.132), c[1], {"ch": 0.036})
		# Tidal piston: copper rod and a broad lime plunger.
		f.turn([Vector2(0, -0.17), Vector2(0.05, -0.166), Vector2(0.076, -0.138), Vector2(0.076, -0.1), Vector2(0.062, -0.084), Vector2(0.034, -0.084), Vector2(0.034, 0), Vector2(0, 0)], c[1], MeshKit.at(Vector3(0.006, -0.16, 0)), 14, [c[0], c[0], c[1], c[1], c[2], c[2], c[2]])
	else:
		# Discharge gauntlet: exposed windings between two flanges, three contact claws.
		f.armor(Vector3(0.004, -0.056, 0), Vector3(0.112, 0.06, 0.124), c[0], {"ch": 0.034, "cap": 0.026})
		f.coil(Vector3(0.004, -0.086, 0), Vector3(0.004, -0.172, 0), 0.052, 5, c[2])
		f.disc(Vector3(0.004, -0.184, 0), Vector3.DOWN, 0.07, 0.028, c[1], FRAME, 12)
		for i in 3:
			var turn_by := Basis(Vector3.UP, TAU * i / 3)
			f.slab([Vector2(0.03, 0.0), Vector2(0.06, 0.0), Vector2(0.066, -0.05), Vector2(0.03, -0.1), Vector2(0.038, -0.048)], 0.026, STEEL, Transform3D(turn_by, Vector3(0.004, -0.194, 0)), 0.004)


static func _silente(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	u.armor(Vector3(0.042, 0.02, 0), Vector3(0.12, 0.12, 0.15), c[1], {"ch": 0.03, "cap": 0.045, "base": 0.02, "top": Vector2(0.86, 0.86), "deg": Vector3(0, 0, -10)})
	f.armor(Vector3(0.004, -0.092, 0), Vector3(0.1, 0.15, 0.116), c[1], {"ch": 0.028, "base": 0.03, "cap": 0.03, "top": Vector2(0.8, 0.82)})
	if left:
		# Hollow arm: an open ring instead of a hand, with steel contacts at the gap.
		f.armor(Vector3(0.004, -0.17, 0), Vector3(0.06, 0.03, 0.08), c[0], {"ch": 0.018})
		for i in 5:
			var turn_by := KarakuriHeads.side_xf(Vector3(0.004, -0.246, 0), -50) * Transform3D(Basis(Vector3.BACK, (i - 2) * PI / 3.0), Vector3.ZERO)
			f.slab([Vector2(-0.026, 0.045), Vector2(0.026, 0.045), Vector2(0.0445, 0.077), Vector2(-0.0445, 0.077)], 0.056, c[0], turn_by, 0.004)
		for z: float in [-1.0, 1.0]:
			f.slab([Vector2(z * 0.024, -0.036), Vector2(z * 0.058, -0.036), Vector2(z * 0.05, -0.07), Vector2(z * 0.02, -0.07)], 0.064, STEEL, KarakuriHeads.side_xf(Vector3(0.004, -0.246, 0), -50))
	else:
		# Mute arm: a fat silencer with a narrow dark bore.
		f.turn([Vector2(0, -0.15), Vector2(0.022, -0.15), Vector2(0.022, -0.172), Vector2(0.048, -0.172), Vector2(0.058, -0.158), Vector2(0.058, -0.03), Vector2(0.044, -0.018), Vector2(0.044, 0), Vector2(0, 0)], c[0], MeshKit.at(Vector3(0.004, -0.15, 0)), 14, [DARK, DARK, STEEL, STEEL, c[0], c[0], LIGHT, LIGHT])


static func _zenith(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	# White pauldron edged in gold, with a little enamel sun on the outside.
	var tip := Vector3(0, 0, -12)
	u.rbox(Vector3(0.044, 0.026, 0), Vector3(0.128, 0.124, 0.158), 0.044, c[0], tip, Vector2(0.84, 0.86))
	u.armor(Vector3(0.056, -0.04, 0), Vector3(0.124, 0.026, 0.162), c[1], {"ch": 0.028, "deg": tip})
	u.armor(Vector3(0.05, -0.066, 0), Vector3(0.1, 0.03, 0.136), c[0], {"ch": 0.026, "deg": tip, "tier": false})
	u.disc(Vector3(0.106, 0.026, 0), Vector3(1, 0.2, 0), 0.034, 0.018, c[1], c[2], 14)
	u.disc(Vector3(0.116, 0.028, 0), Vector3(1, 0.2, 0), 0.012, 0.012, c[1], c[1], 10)
	if left:
		var guard := f.armor(Vector3(0.006, -0.1, 0), Vector3(0.094, 0.15, 0.108), c[0], {"ch": 0.022, "base": 0.02, "cap": 0.03, "top": Vector2(0.8, 0.82)})
		f.seam(guard.front, [Vector2(-0.02, 0.03), Vector2(0.02, 0.03)])
		f.armor(Vector3(0.006, -0.162, 0), Vector3(0.102, 0.022, 0.118), c[1], {"ch": 0.024})
		_hand(f, -0.19, 1.02, c[0])
		# The hour hand itself: boss, stem, open ring and point, like the one of a pocket watch.
		var side := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.076, -0.07, 0))
		f.disc(Vector3(0.06, -0.07, 0), OUT, 0.046, 0.036, c[1], c[2], 18)
		f.disc(Vector3(0.08, -0.07, 0), OUT, 0.017, 0.022, c[1], c[1], 12)
		f.slab([Vector2(-0.02, 0.02), Vector2(0.02, 0.02), Vector2(0.026, -0.03), Vector2(0.016, -0.168), Vector2(-0.016, -0.168), Vector2(-0.026, -0.03)], 0.022, STEEL, side, 0.005)
		var ring := side * MeshKit.at(Vector3(0, -0.205, 0))
		for half: float in [0.0, 6.0]:
			KarakuriHeads.band(f, ring, half, half + 6.0, 0.026, 0.05, 0.026, c[1], 8)
		f.slab([Vector2(-0.03, -0.243), Vector2(0.03, -0.243), Vector2(0.042, -0.275), Vector2(0.0, -0.44), Vector2(-0.042, -0.275)], 0.022, STEEL, side, 0.006)
	else:
		# Emitter: a sunrise of rays for a guard and a pale crystal held by two gold prongs.
		f.armor(Vector3(0.004, -0.09, 0), Vector3(0.104, 0.14, 0.118), c[0], {"ch": 0.026, "base": 0.02, "cap": 0.03, "top": Vector2(0.8, 0.82)})
		f.turn([Vector2(0, -0.062), Vector2(0.036, -0.062), Vector2(0.05, -0.04), Vector2(0.07, -0.014), Vector2(0.07, 0.004), Vector2(0.05, 0.016), Vector2(0, 0.016)], c[1], MeshKit.at(Vector3(0.004, -0.17, 0)), 16, [FRAME, c[2], c[1], c[1], c[1], c[1]])
		var lie := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.004, -0.176, 0))
		KarakuriHeads.rays(f, lie, [0, 3, 6, 9], 0.06, 0.116, 0.02, 0.014, c[1])
		KarakuriHeads.rays(f, lie, [1.5, 4.5, 7.5, 10.5], 0.06, 0.1, 0.014, 0.012, c[0])
		var cut: PackedVector2Array = [Vector2(0, -0.026), Vector2(0.024, 0), Vector2(0, 0.026), Vector2(-0.024, 0)]
		f.loft(cut, [[-0.27, 0.05, 0.05, 0, 0], [-0.13, 1.0, 1.0, 0, 0], [0.0, 0.7, 0.7, 0, 0]], Color("ffe9a0"), MeshKit.at(Vector3(0.004, -0.23, 0)), 0.003)
		for z: float in [-1.0, 1.0]:
			var prong := KarakuriHeads.side_xf(Vector3(0.004, -0.222, 0)) * Transform3D(Basis.from_scale(Vector3(z, 1, 1)), Vector3.ZERO)
			f.slab([Vector2(0.024, 0.0), Vector2(0.048, 0.0), Vector2(0.064, -0.05), Vector2(0.056, -0.12), Vector2(0.032, -0.19), Vector2(0.042, -0.11), Vector2(0.046, -0.055)], 0.026, c[0], prong, 0.005)
			f.slab([Vector2(0.041, -0.04), Vector2(0.069, -0.04), Vector2(0.067, -0.07), Vector2(0.043, -0.07)], 0.034, c[1], prong, 0.004)


static func _nora(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	# Tape round the upper arm, where it gave way.
	for i in 2:
		u.armor(Vector3(0, -0.088 - i * 0.021, 0), Vector3(0.062, 0.017, 0.068), c[0] if i == 1 and left else c[2], {"ch": 0.012, "deg": Vector3(0, 0, 7 - i * 10), "tier": false})
	if left:
		# Bottle cap for a pauldron.
		u.armor(Vector3(0.036, 0.018, 0), Vector3(0.1, 0.11, 0.136), c[0], {"ch": 0.024, "cap": 0.03, "top": Vector2(0.86, 0.86), "deg": Vector3(0, 0, -10), "tier": false})
		KarakuriHeads.cap(u, Vector3(0.076, 0.03, 0), Vector3(1, 0.34, 0), 0.094, 0.042, c[2], c[1])
		# Slinger: an open tin with a spring round its neck, and the next caps waiting on top.
		var body := f.armor(Vector3(0.004, -0.078, 0), Vector3(0.108, 0.108, 0.116), c[1], {"ch": 0.022, "cap": 0.024, "base": 0.014, "tier": false})
		f.corners(body.front, 0.02, 0.007)
		KarakuriHeads.patch(f, MeshKit.at(Vector3(0.062, -0.07, 0.008), Vector3(0, 90, 8)), Vector2(0.08, 0.07), c[2])
		f.coil(Vector3(0.004, -0.128, 0), Vector3(0.004, -0.184, 0), 0.05, 3, STEEL, FRAME)
		f.turn([Vector2(0, -0.086), Vector2(0.05, -0.086), Vector2(0.05, -0.108), Vector2(0.07, -0.108), Vector2(0.072, -0.094), Vector2(0.064, -0.088), Vector2(0.064, -0.012), Vector2(0.07, -0.006), Vector2(0.07, 0.004), Vector2(0, 0.004)], c[0], MeshKit.at(Vector3(0.004, -0.182, 0)), 10,
				[DARK, DARK, STEEL, STEEL, LIGHT, c[0], LIGHT, STEEL, STEEL])
		for i in 3:
			KarakuriHeads.cap(f, Vector3(0.004, -0.2 + i * 0.034, -0.066 - i * 0.004), Vector3(0, -0.5, -1), 0.032, 0.018, [c[2], c[1], c[2]][i], [c[1], c[2], c[0]][i])
		return
	# Tin can for the other pauldron, its lid still hanging from the rim.
	var can := ArmorKit.along(Vector3(-0.018, 0.022, 0), Vector3(0.982, 0.2, 0))
	u.turn([Vector2(0, 0), Vector2(0.078, 0), Vector2(0.078, 0.012), Vector2(0.071, 0.016), Vector2(0.071, 0.04), Vector2(0.075, 0.046), Vector2(0.075, 0.054), Vector2(0.071, 0.06), Vector2(0.071, 0.088), Vector2(0.078, 0.092), Vector2(0.078, 0.106), Vector2(0.066, 0.106), Vector2(0.066, 0.088), Vector2(0, 0.088)],
			STEEL, can, 12, [STEEL, STEEL, LIGHT, c[1], c[1], STEEL, c[1], c[1], LIGHT, STEEL, STEEL, FRAME, FRAME])
	u.turn([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.06, 0.012), Vector2(0.046, 0.012), Vector2(0.042, 0.006), Vector2(0, 0.006)], LIGHT, can * MeshKit.at(Vector3(-0.097, 0.144, 0), Vector3(0, 0, 118)), 12, [LIGHT, STEEL, STEEL, STEEL, LIGHT])
	u.armor(can * Vector3(-0.078, 0.108, 0), Vector3(0.03, 0.024, 0.044), STEEL, {"deg": Vector3(0, 0, -20)})
	var guard := f.armor(Vector3(0.006, -0.092, 0), Vector3(0.096, 0.14, 0.108), c[0], {"ch": 0.02, "base": 0.02, "cap": 0.026, "top": Vector2(0.84, 0.86), "tier": false})
	f.seam(guard.front, [Vector2(-0.024, -0.03), Vector2(0.024, -0.022)])
	f.armor(Vector3(0.006, -0.154, 0), Vector3(0.1, 0.022, 0.112), c[2], {"ch": 0.022, "deg": Vector3(0, 0, 5), "tier": false})
	_hand(f, -0.188, 1.0, c[1])
	# Can opener: a hooked blade and the toothed wheel that bites the rim.
	var side := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.074, -0.1, 0))
	f.slab([Vector2(-0.03, 0.05), Vector2(0.026, 0.05), Vector2(0.034, -0.08), Vector2(0.05, -0.15), Vector2(0.092, -0.176), Vector2(0.06, -0.226), Vector2(0.0, -0.216), Vector2(-0.036, -0.15)], 0.026, STEEL, side, 0.005)
	var teeth := PackedVector2Array()
	for i in 16:
		teeth.append(Vector2(sin(TAU * i / 16.0), cos(TAU * i / 16.0)) * (0.05 if i % 2 == 0 else 0.037))
	f.slab(teeth, 0.024, c[2], side * MeshKit.at(Vector3(0, -0.012, 0.02)), 0.003)
	f.disc(Vector3(0.108, -0.112, 0), OUT, 0.02, 0.018, c[1], STEEL, 8)
