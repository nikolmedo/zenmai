class_name KarakuriArms
extends RefCounted
## Arms built for the right side (+X is outwards) and mirrored for the left.
## `u` hangs from the shoulder to the elbow at y -0.13; `f` from the elbow down.

const FRAME := ArmorKit.FRAME
const DARK := ArmorKit.PANEL
const LIGHT := ArmorKit.FRAME_LIGHT
const STEEL := ArmorKit.STEEL
const OUT := Vector3.RIGHT
const BULK := {"kamado": 1.25, "komainu": 1.3, "namazu": 1.1, "hanabi": 1.05, "shirasagi": 0.88, "kitsune": 0.88, "silente": 0.92}


static func build(family: String, left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var b: float = BULK.get(family, 1.0)
	u.ball(Vector3.ZERO, Vector3.ONE * 0.044 * b, FRAME, Vector3.ZERO, 12)
	u.armor(Vector3(0, -0.07, 0), Vector3(0.05, 0.1, 0.056) * Vector3(b, 1, b), LIGHT, {"ch": 0.012})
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
			_salva(left, u, f, c)
		"shirasagi":
			_lanza(left, u, f, c)
		"komainu":
			_coloso(left, u, f, c)
		"kitsune":
			_espectro(left, u, f, c)
		"namazu":
			_dinamo(left, u, f, c)
		"silente":
			_silente(u, f, c)


## Articulated mechanical hand: wrist, palm plate, three two-joint fingers and a thumb.
static func _hand(f: ArmorKit, y: float, s: float, plate: Color) -> void:
	f.rod(Vector3(0, y + 0.03 * s, 0), Vector3(0, y - 0.01 * s, 0), 0.022 * s, LIGHT, 8)
	f.armor(Vector3(0, y - 0.03 * s, 0), Vector3(0.042, 0.05, 0.072) * s, FRAME, {"ch": 0.008 * s})
	f.armor(Vector3(0.022 * s, y - 0.026 * s, 0), Vector3(0.014, 0.046, 0.07) * s, plate, {"ch": 0.003 * s, "cap": 0.012 * s})
	for i in 3:
		var z := (i - 1) * 0.0245 * s
		f.armor(Vector3(0.008 * s, y - 0.072 * s, z), Vector3(0.022, 0.036, 0.0205) * s, FRAME, {"bevel": 0.003, "deg": Vector3(0, 0, -10)})
		f.armor(Vector3(-0.007 * s, y - 0.098 * s, z), Vector3(0.019, 0.034, 0.019) * s, LIGHT, {"bevel": 0.003, "deg": Vector3(0, 0, -48)})
	f.armor(Vector3(-0.012 * s, y - 0.046 * s, -0.044 * s), Vector3(0.02, 0.044, 0.018) * s, LIGHT, {"bevel": 0.003, "deg": Vector3(22, 0, -14)})


static func _vector(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var pad := u.armor(Vector3(0.044, 0.022, 0), Vector3(0.12, 0.12, 0.15), c[1], {"ch": 0.024, "cap": 0.04, "base": 0.014, "top": Vector2(0.9, 0.86), "shift": Vector2(-0.008, 0), "deg": Vector3(0, 0, -9)})
	u.vent(pad.right, Vector2(0, 0.0), Vector2(0.07, 0.03), 2)
	u.armor(Vector3(0.05, -0.042, 0), Vector3(0.104, 0.024, 0.136), c[0], {"ch": 0.026, "deg": Vector3(0, 0, -9)})
	var guard := f.armor(Vector3(0.008, -0.1, 0), Vector3(0.09, 0.15, 0.104), c[0], {"ch": 0.022, "base": 0.02, "cap": 0.03, "top": Vector2(0.84, 0.86)})
	f.seam(guard.front, [Vector2(-0.02, 0.02), Vector2(0.02, 0.0)])
	f.armor(Vector3(0.056, -0.1, 0.004), Vector3(0.026, 0.13, 0.064), c[1], {"ch": 0.008, "cap": 0.03, "base": 0.03})
	_hand(f, -0.188, 1.0, c[1])
	# Retractable blade: extended on the right, half stowed on the left.
	var reach := 0.0 if not left else 0.07
	f.slab([Vector2(-0.02, 0.0), Vector2(0.018, 0.0), Vector2(0.02, -0.2), Vector2(-0.012, -0.275), Vector2(-0.022, -0.21)], 0.011, STEEL, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.074, -0.075 + reach, -0.004)), 0.004)
	f.armor(Vector3(0.074, -0.074, -0.004), Vector3(0.022, 0.05, 0.056), FRAME, {"ch": 0.006})


static func _bastion(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var pad := u.armor(Vector3(0.06, 0.03, 0), Vector3(0.17, 0.16, 0.21), c[0], {"ch": 0.034, "cap": 0.05, "base": 0.016, "top": Vector2(0.88, 0.9), "shift": Vector2(-0.01, 0), "deg": Vector3(0, 0, -5)})
	u.corners(pad.right, 0.018, 0.009)
	u.seam(pad.front, [Vector2(-0.05, 0.0), Vector2(0.05, 0.0)])
	u.armor(Vector3(0.066, -0.058, 0), Vector3(0.18, 0.03, 0.218), c[1], {"ch": 0.036, "deg": Vector3(0, 0, -5)})
	if left:
		var guard := f.armor(Vector3(0.01, -0.095, 0), Vector3(0.13, 0.15, 0.14), c[0], {"ch": 0.028, "base": 0.02, "cap": 0.024, "top": Vector2(0.84, 0.86)})
		f.corners(guard.right, 0.02, 0.008)
		f.armor(Vector3(0.012, -0.158, 0), Vector3(0.146, 0.03, 0.156), c[1], {"ch": 0.032})
		_hand(f, -0.19, 1.5, c[0])
	else:
		# Hydraulic fist: exposed rams drive one solid striking block.
		f.armor(Vector3(0.006, -0.066, 0), Vector3(0.12, 0.09, 0.13), c[1], {"ch": 0.026, "cap": 0.02})
		for z: float in [-0.044, 0.044]:
			f.piston(Vector3(0.056, -0.05, z), Vector3(0.056, -0.17, z), 0.017, c[0])
			f.piston(Vector3(-0.044, -0.05, z), Vector3(-0.044, -0.17, z), 0.017, c[0])
		f.rod(Vector3(0, -0.1, 0), Vector3(0, -0.18, 0), 0.04, LIGHT, 10)
		var ram := f.armor(Vector3(0.006, -0.225, 0), Vector3(0.17, 0.125, 0.18), c[0], {"ch": 0.036, "cap": 0.024, "base": 0.03})
		f.corners(ram.right, 0.02, 0.009)
		f.seam(ram.front, [Vector2(-0.05, 0.012), Vector2(0.05, 0.012)])
		for z in 3:
			f.armor(Vector3(0.006, -0.29, (z - 1) * 0.048), Vector3(0.12, 0.034, 0.038), STEEL, {"ch": 0.006, "base": 0.012})


static func _salva(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var pad := u.armor(Vector3(0.05, 0.028, 0), Vector3(0.14, 0.12, 0.17), c[1], {"ch": 0.018, "cap": 0.028, "top": Vector2(0.92, 0.9), "shift": Vector2(-0.006, 0)})
	u.seam(pad.right, [Vector2(-0.05, 0.01), Vector2(0.05, 0.01)])
	u.bolts(pad.right, [Vector2(-0.045, -0.024), Vector2(0.045, -0.024)], 0.008)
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


static func _lanza(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	# Layered pauldron with a raked upper blade.
	u.armor(Vector3(0.04, 0.02, 0), Vector3(0.1, 0.1, 0.13), c[0], {"ch": 0.026, "cap": 0.04, "top": Vector2(0.84, 0.84), "deg": Vector3(0, 0, -14)})
	u.slab([Vector2(-0.07, 0.03), Vector2(0.07, 0.03), Vector2(0.056, -0.05), Vector2(0.0, -0.105), Vector2(-0.056, -0.05)], 0.018, c[1], Transform3D(Basis.from_euler(Vector3(0, PI / 2, 0.0)).rotated(Vector3.BACK, 0.16), Vector3(0.094, 0.01, 0)))
	u.hexagon(Vector3(0.106, 0.0, 0), Vector3(1, 0.16, 0), 0.016, 0.012, STEEL, 0.003)
	var guard := f.armor(Vector3(0.004, -0.1, 0), Vector3(0.074, 0.15, 0.086), c[0], {"ch": 0.02, "base": 0.02, "cap": 0.03, "top": Vector2(0.84, 0.84)})
	f.seam(guard.front, [Vector2(-0.014, 0.0), Vector2(0.014, 0.0)])
	if left:
		# Duelling buckler: narrow faceted shield on the forearm.
		_hand(f, -0.186, 0.88, c[1])
		var shield := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.066, -0.09, 0))
		f.slab([Vector2(-0.056, 0.09), Vector2(0.0, 0.13), Vector2(0.056, 0.09), Vector2(0.066, -0.04), Vector2(0.0, -0.18), Vector2(-0.066, -0.04)], 0.02, c[1], shield, 0.007)
		f.slab([Vector2(-0.03, 0.06), Vector2(0.0, 0.085), Vector2(0.03, 0.06), Vector2(0.036, -0.03), Vector2(0.0, -0.11), Vector2(-0.036, -0.03)], 0.034, c[0], shield, 0.005)
	else:
		# Lance: guard cone and a square-section point.
		f.turn([Vector2(0, -0.09), Vector2(0.03, -0.09), Vector2(0.05, -0.03), Vector2(0.084, 0.012), Vector2(0.076, 0.026), Vector2(0.03, 0.034), Vector2(0, 0.034)], c[1], MeshKit.at(Vector3(0.002, -0.18, 0)), 8, [c[2], c[1], c[1], STEEL])
		var section: PackedVector2Array = [Vector2(0, -0.03), Vector2(0.021, 0), Vector2(0, 0.03), Vector2(-0.021, 0)]
		f.loft(section, [[-0.36, 0.02, 0.02, 0, 0], [-0.27, 0.6, 0.6, 0, 0], [0.0, 1.15, 1.15, 0, 0]], STEEL, MeshKit.at(Vector3(0.002, -0.21, 0)), 0.003)
		f.loft(section, [[-0.06, 1.12, 1.12, 0, 0], [0.0, 1.35, 1.35, 0, 0]], c[0], MeshKit.at(Vector3(0.002, -0.21, 0)), 0.004)


static func _coloso(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var pad := u.armor(Vector3(0.056, 0.03, 0), Vector3(0.17, 0.14, 0.2), c[0], {"ch": 0.014, "cap": 0.03, "top": Vector2(0.94, 0.86)})
	u.corners(pad.right, 0.02, 0.01)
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


static func _espectro(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	# Shingled shoulder: three raked scales.
	for i in 3:
		u.armor(Vector3(0.032 + i * 0.012, 0.04 - i * 0.034, 0), Vector3(0.1 - i * 0.008, 0.034, 0.142 - i * 0.012), [c[0], c[1], c[0]][i], {"ch": 0.03, "top": Vector2(0.8, 0.84), "deg": Vector3(0, 0, -20 - i * 4)})
	var guard := f.armor(Vector3(0.004, -0.1, 0), Vector3(0.076, 0.15, 0.09), c[1], {"ch": 0.022, "base": 0.03, "cap": 0.03, "top": Vector2(0.82, 0.84)})
	f.seam(guard.front, [Vector2(-0.012, 0.02), Vector2(0.012, -0.01)])
	f.slab([Vector2(-0.034, 0.05), Vector2(0.03, 0.03), Vector2(0.036, -0.06), Vector2(-0.01, -0.1), Vector2(-0.05, 0.13)], 0.016, c[0], Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0.05, -0.1, 0.0)))
	if left:
		_hand(f, -0.186, 0.9, c[0])
	else:
		# Arc emitter: twin prongs around an induction stack.
		f.coil(Vector3(0.002, -0.172, 0), Vector3(0.002, -0.225, 0), 0.034, 3, c[2])
		for z: float in [-1.0, 1.0]:
			f.slab([Vector2(0.018, 0.0), Vector2(0.046, -0.004), Vector2(0.05, -0.08), Vector2(0.022, -0.15), Vector2(0.03, -0.076)], 0.026, c[1], KarakuriHeads.side_xf(Vector3(0.002, -0.17, 0)) * Transform3D(Basis.from_scale(Vector3(z, 1, 1)), Vector3.ZERO), 0.004)
			f.armor(Vector3(0.002, -0.306, z * -0.024), Vector3(0.018, 0.026, 0.016), STEEL, {"base": 0.012, "bevel": 0.003})


static func _dinamo(left: bool, u: ArmorKit, f: ArmorKit, c: Array) -> void:
	var pad := u.armor(Vector3(0.05, 0.02, 0), Vector3(0.14, 0.12, 0.17), c[0], {"ch": 0.044, "cap": 0.036, "base": 0.016, "top": Vector2(0.9, 0.9)})
	u.coil(Vector3(0.05, 0.076, 0), Vector3(0.056, 0.116, 0), 0.044, 3, c[2])
	u.armor(Vector3(0.056, 0.124, 0), Vector3(0.07, 0.018, 0.08), c[1], {"ch": 0.022})
	u.vent(pad.right, Vector2(0, -0.006), Vector2(0.05, 0.04), 3)
	if left:
		var guard := f.armor(Vector3(0.006, -0.095, 0), Vector3(0.108, 0.15, 0.12), c[0], {"ch": 0.032, "base": 0.024, "cap": 0.03, "top": Vector2(0.84, 0.86)})
		f.seam(guard.right, [Vector2(-0.024, 0.0), Vector2(0.024, 0.0)])
		f.armor(Vector3(0.006, -0.152, 0), Vector3(0.12, 0.022, 0.132), c[1], {"ch": 0.036})
		_hand(f, -0.186, 1.15, c[1])
	else:
		# Discharge gauntlet: exposed windings between two flanges, three contact claws.
		f.armor(Vector3(0.004, -0.056, 0), Vector3(0.112, 0.06, 0.124), c[0], {"ch": 0.034, "cap": 0.026})
		f.coil(Vector3(0.004, -0.086, 0), Vector3(0.004, -0.172, 0), 0.052, 5, c[2])
		f.disc(Vector3(0.004, -0.184, 0), Vector3.DOWN, 0.07, 0.028, c[1], FRAME, 12)
		for i in 3:
			var turn_by := Basis(Vector3.UP, TAU * i / 3)
			f.slab([Vector2(0.03, 0.0), Vector2(0.06, 0.0), Vector2(0.066, -0.05), Vector2(0.03, -0.1), Vector2(0.038, -0.048)], 0.026, STEEL, Transform3D(turn_by, Vector3(0.004, -0.194, 0)), 0.004)


static func _silente(u: ArmorKit, f: ArmorKit, c: Array) -> void:
	u.armor(Vector3(0.04, 0.02, 0), Vector3(0.11, 0.11, 0.14), c[1], {"ch": 0.03, "cap": 0.045, "base": 0.02, "top": Vector2(0.86, 0.86), "deg": Vector3(0, 0, -10)})
	var guard := f.armor(Vector3(0.004, -0.1, 0), Vector3(0.08, 0.16, 0.096), c[1], {"ch": 0.026, "base": 0.03, "cap": 0.03, "top": Vector2(0.84, 0.86)})
	f.seam(guard.front, [Vector2(0, 0.04), Vector2(0, -0.04)])
	f.armor(Vector3(0.004, -0.164, 0), Vector3(0.076, 0.024, 0.09), c[0], {"ch": 0.024})
	_hand(f, -0.188, 0.94, c[0])
