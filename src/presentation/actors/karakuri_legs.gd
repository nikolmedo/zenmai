class_name KarakuriLegs
extends RefCounted
## Pelvis (origin: hips), thigh, shin and foot, built for the right side.
## Knee at y -0.19 from the hip, ankle at y -0.21 from the knee, sole at y -0.08 from the ankle.

const FRAME := ArmorKit.FRAME
const DARK := ArmorKit.PANEL
const LIGHT := ArmorKit.FRAME_LIGHT
const STEEL := ArmorKit.STEEL
const BULK := {"kamado": 1.28, "komainu": 1.3, "namazu": 1.12, "hanabi": 1.08, "shirasagi": 0.84, "kitsune": 0.86, "silente": 0.9}


## Returns the hip offset.
static func pelvis(family: String, k: ArmorKit, c: Array) -> float:
	var b: float = BULK.get(family, 1.0)
	var hip := 0.082 * lerpf(1.0, b, 0.75)
	k.armor(Vector3(0, 0.0, 0), Vector3(0.13 * b, 0.09, 0.12), FRAME, {"ch": 0.026, "base": 0.03})
	k.rod(Vector3(-hip - 0.03, -0.02, 0), Vector3(hip + 0.03, -0.02, 0), 0.034, LIGHT, 10)
	# Crotch block, split front skirts, side skirts and rear guard.
	k.armor(Vector3(0, -0.022, -0.052), Vector3(0.05 * b, 0.1, 0.05), c[1], {"ch": 0.01, "base": 0.05, "top": Vector2(1.2, 1.0)})
	for s: float in [-1.0, 1.0]:
		var w := 0.082 * b
		var front := k.armor(Vector3(s * (0.03 * b + w * 0.52), -0.014, -0.074), Vector3(w, 0.092, 0.024), c[0], {"ch": 0.006, "base": 0.03, "deg": Vector3(9, s * -10, s * 5)})
		k.seam(front.front, [Vector2(-w * 0.3, 0.008), Vector2(w * 0.3, 0.008)])
		if family not in ["shirasagi", "silente"]:
			var side := k.armor(Vector3(s * (hip + 0.062 * b), -0.02, 0.006), Vector3(0.024, 0.1, 0.108 * b), c[0] if family != "tsubame" else c[1], {"ch": 0.006, "base": 0.024, "cap": 0.012, "deg": Vector3(0, 0, s * 9)})
			k.bolts(side["right" if s > 0 else "left"], [Vector2(0, 0.022)], 0.009)
		k.armor(Vector3(s * 0.045 * b, -0.012, 0.074), Vector3(0.082 * b, 0.09, 0.024), c[0], {"ch": 0.006, "base": 0.03, "deg": Vector3(-9, 0, 0)})
	k.armor(Vector3(0, 0.034, 0), Vector3(0.17 * b, 0.026, 0.15), c[1], {"ch": 0.036})
	return hip * 1.16


static func leg(family: String, t: ArmorKit, s: ArmorKit, f: ArmorKit, c: Array) -> void:
	var b: float = BULK.get(family, 1.0)
	t.ball(Vector3.ZERO, Vector3.ONE * 0.042 * b, FRAME, Vector3.ZERO, 12)
	t.armor(Vector3(0, -0.095, 0), Vector3(0.056 * b, 0.17, 0.064 * b), FRAME, {"ch": 0.014})
	for z: float in [-1.0, 1.0]:
		t.disc(Vector3(z * 0.034 * b, -0.19, 0), Vector3(z, 0, 0), 0.04 * b, 0.022, FRAME, STEEL, 10)
	s.armor(Vector3(0, -0.03, 0.004), Vector3(0.044 * b, 0.09, 0.056 * b), FRAME, {"ch": 0.01})
	s.piston(Vector3(0, -0.12, 0.034 * b), Vector3(0, -0.006, 0.042 * b), 0.014 * b)
	s.rod(Vector3(0, -0.13, 0), Vector3(0, -0.21, 0), 0.032 * b, FRAME, 10)
	f.disc(Vector3(0.026 * b, 0, 0), Vector3.RIGHT, 0.034 * b, 0.024, FRAME, STEEL, 10)
	f.disc(Vector3(-0.026 * b, 0, 0), Vector3.LEFT, 0.034 * b, 0.024, FRAME, LIGHT, 10)
	match family:
		"tsubame":
			_vector(t, s, f, c)
		"kamado":
			_bastion(t, s, f, c)
		"hanabi":
			_salva(t, s, f, c)
		"shirasagi":
			_lanza(t, s, f, c)
		"komainu":
			_coloso(t, s, f, c)
		"kitsune":
			_espectro(t, s, f, c)
		"namazu":
			_dinamo(t, s, f, c)
		"silente":
			_silente(t, s, f, c)


static func _thigh(t: ArmorKit, size: Vector3, paint: Color) -> Dictionary:
	return t.armor(Vector3(0, -0.09, -0.002), size, paint, {"ch": size.x * 0.24, "cap": 0.024, "base": 0.02, "top": Vector2(1.06, 1.04)})


## Faceted boot: instep block, toe wedge, heel spur and dark sole.
static func _boot(f: ArmorKit, w: float, toe: float, heel: float, main: Color, tip: Color) -> void:
	f.armor(Vector3(0, -0.071, (heel - toe) * 0.5), Vector3(w * 1.04, 0.018, toe + heel), DARK, {"ch": w * 0.24, "bevel": 0.003})
	f.armor(Vector3(0, -0.036, -0.008), Vector3(w * 0.88, 0.056, 0.11), main, {"ch": w * 0.18, "cap": 0.018, "top": Vector2(0.82, 0.8), "shift": Vector2(0, 0.01)})
	var length := toe - 0.03
	f.armor(Vector3(0, -0.045, -0.03 - length * 0.5), Vector3(w, 0.042, length), tip, {"ch": w * 0.26, "cap": 0.016, "top": Vector2(0.84, 0.66), "shift": Vector2(0, 0.022)})
	f.armor(Vector3(0, -0.042, heel - 0.022), Vector3(w * 0.74, 0.046, 0.044), tip, {"ch": 0.008, "cap": 0.014})


static func _vector(t: ArmorKit, s: ArmorKit, f: ArmorKit, c: Array) -> void:
	_thigh(t, Vector3(0.086, 0.13, 0.1), c[1])
	# Blue greave with a white blade down the front.
	s.armor(Vector3(0.002, -0.12, 0.012), Vector3(0.112, 0.17, 0.124), c[0], {"ch": 0.024, "cap": 0.03, "base": 0.02, "top": Vector2(0.8, 0.86)})
	s.loft([Vector2(-0.034, 0.02), Vector2(-0.03, -0.008), Vector2(0, -0.03), Vector2(0.03, -0.008), Vector2(0.034, 0.02)], [[-0.195, 0.6, 0.7, 0, 0], [-0.06, 1.05, 1.05, 0, -0.004], [0.004, 1.15, 1.1, 0, -0.012], [0.044, 0.5, 0.5, 0, -0.004]], c[1], MeshKit.at(Vector3(0, 0, -0.05)), 0.006)
	# Booster nacelle on the outer calf.
	s.turn([Vector2(0, -0.075), Vector2(0.03, -0.075), Vector2(0.038, -0.05), Vector2(0.038, 0.03), Vector2(0.024, 0.075), Vector2(0, 0.082)], c[1], MeshKit.at(Vector3(0.062, -0.085, 0.052), Vector3(16, 0, 0)), 14, [LIGHT, LIGHT, c[1], c[1], c[0]])
	s.nozzle(Vector3(0.062, -0.152, 0.034), Vector3(0, -1, -0.29), 0.034, 0.034)
	s.slab([Vector2(0.0, -0.05), Vector2(-0.07, 0.0), Vector2(-0.15, 0.12), Vector2(-0.06, 0.07), Vector2(0.01, 0.04)], 0.018, c[0], KarakuriHeads.side_xf(Vector3(0.09, -0.09, 0.05), 24), 0.006)
	_boot(f, 0.104, 0.142, 0.066, c[0], c[1])


static func _bastion(t: ArmorKit, s: ArmorKit, f: ArmorKit, c: Array) -> void:
	_thigh(t, Vector3(0.12, 0.13, 0.13), c[1])
	var calf := s.armor(Vector3(0.004, -0.115, 0.006), Vector3(0.156, 0.18, 0.16), c[0], {"ch": 0.036, "cap": 0.03, "base": 0.016, "top": Vector2(0.86, 0.88)})
	s.vent(calf.back, Vector2(0, 0), Vector2(0.06, 0.06), 4)
	var knee := s.armor(Vector3(0, -0.012, -0.066), Vector3(0.11, 0.09, 0.05), c[1], {"ch": 0.022, "cap": 0.026, "base": 0.02})
	s.bolts(knee.front, [Vector2(0, 0)], 0.014)
	s.seam(calf.front, [Vector2(-0.03, -0.02), Vector2(0.03, -0.02)])
	# Tracked foot: two belts around road wheels with an armoured deck.
	for x: float in [-0.054, 0.054]:
		f.slab([Vector2(0.118, -0.05), Vector2(0.094, -0.08), Vector2(-0.094, -0.08), Vector2(-0.112, -0.052), Vector2(-0.092, -0.02), Vector2(0.092, -0.02)], 0.054, DARK, KarakuriHeads.side_xf(Vector3(x, 0, 0)), 0.006)
		for i in 7:
			f.armor(Vector3(x, -0.076, (i - 3) * 0.03), Vector3(0.06, 0.012, 0.016), LIGHT, {"bevel": 0.002})
		for i in 3:
			f.disc(Vector3(x + signf(x) * 0.026, -0.05, (i - 1) * 0.058), Vector3(signf(x), 0, 0), 0.022, 0.014, STEEL, FRAME, 10)
	f.armor(Vector3(0, -0.014, -0.004), Vector3(0.15, 0.036, 0.18), c[0], {"ch": 0.03, "cap": 0.014, "top": Vector2(0.86, 0.84)})
	f.armor(Vector3(0, -0.03, -0.106), Vector3(0.13, 0.04, 0.03), c[1], {"ch": 0.008, "cap": 0.014})


static func _salva(t: ArmorKit, s: ArmorKit, f: ArmorKit, c: Array) -> void:
	_thigh(t, Vector3(0.098, 0.13, 0.11), c[2])
	var calf := s.armor(Vector3(0.002, -0.12, 0.004), Vector3(0.126, 0.17, 0.13), c[0], {"ch": 0.022, "cap": 0.028, "base": 0.02, "top": Vector2(0.88, 0.9)})
	s.vent(calf.front, Vector2(0, -0.026), Vector2(0.05, 0.036), 3)
	s.armor(Vector3(0, -0.01, -0.056), Vector3(0.09, 0.076, 0.044), c[1], {"ch": 0.014, "cap": 0.02, "base": 0.02})
	# Side rocket cells and a recoil spade behind the heel.
	var cell := s.armor(Vector3(0.078, -0.1, 0.004), Vector3(0.044, 0.11, 0.1), c[1], {"ch": 0.01, "cap": 0.014, "base": 0.014})
	s.seam(cell.right, [Vector2(-0.034, 0.0), Vector2(0.034, 0.0)])
	s.bolts(cell.right, [Vector2(0, 0.024), Vector2(0, -0.024)], 0.009, DARK)
	_boot(f, 0.13, 0.13, 0.076, c[0], c[1])
	f.slab([Vector2(-0.06, -0.02), Vector2(-0.12, -0.05), Vector2(-0.128, -0.08), Vector2(-0.06, -0.066)], 0.07, STEEL, KarakuriHeads.side_xf(Vector3.ZERO))


static func _lanza(t: ArmorKit, s: ArmorKit, f: ArmorKit, c: Array) -> void:
	_thigh(t, Vector3(0.07, 0.13, 0.086), c[0])
	s.armor(Vector3(0.0, -0.124, 0.01), Vector3(0.084, 0.17, 0.104), c[0], {"ch": 0.024, "cap": 0.05, "base": 0.03, "top": Vector2(0.86, 0.96)})
	# Greave rising to a pointed knee.
	s.loft([Vector2(-0.034, 0.02), Vector2(-0.03, -0.006), Vector2(0, -0.026), Vector2(0.03, -0.006), Vector2(0.034, 0.02)], [[-0.19, 0.7, 0.8, 0, 0], [-0.04, 1.1, 1.1, 0, -0.006], [0.01, 1.0, 1.0, 0, -0.01], [0.062, 0.2, 0.3, 0, -0.004]], c[1], MeshKit.at(Vector3(0, 0, -0.044)))
	s.slab([Vector2(-0.03, -0.03), Vector2(-0.07, 0.0), Vector2(-0.1, 0.09), Vector2(-0.05, 0.05), Vector2(-0.02, 0.03)], 0.016, c[1], KarakuriHeads.side_xf(Vector3(0.03, -0.1, 0), 10))
	_boot(f, 0.078, 0.14, 0.06, c[0], c[1])
	f.slab([Vector2(-0.03, 0.0), Vector2(-0.075, -0.012), Vector2(-0.092, -0.078), Vector2(-0.062, -0.05)], 0.022, STEEL, KarakuriHeads.side_xf(Vector3.ZERO), 0.004)


static func _coloso(t: ArmorKit, s: ArmorKit, f: ArmorKit, c: Array) -> void:
	_thigh(t, Vector3(0.12, 0.12, 0.13), c[0])
	t.piston(Vector3(0.062, -0.03, -0.02), Vector3(0.06, -0.17, -0.03), 0.016, c[1])
	var calf := s.armor(Vector3(0.002, -0.12, 0.004), Vector3(0.15, 0.17, 0.156), c[0], {"ch": 0.018, "cap": 0.024, "top": Vector2(0.9, 0.9)})
	s.bolts(calf.right, [Vector2(0, 0.03), Vector2(0, -0.04)], 0.012)
	s.armor(Vector3(0, -0.11, -0.08), Vector3(0.1, 0.12, 0.03), c[1], {"ch": 0.008, "cap": 0.02, "base": 0.02})
	var knee := s.armor(Vector3(0, -0.004, -0.066), Vector3(0.12, 0.07, 0.056), c[1], {"ch": 0.014, "cap": 0.02, "base": 0.014})
	for i in 3:
		s.rect(knee.front, Vector2((i - 1) * 0.03, 0), Vector2(0.014, 0.024), c[2] if i != 1 else DARK, 0.0015, 0.005)
	# Stabiliser foot: broad pad with three splayed steel toes.
	f.armor(Vector3(0, -0.066, 0.0), Vector3(0.17, 0.028, 0.18), c[1], {"ch": 0.036, "bevel": 0.004})
	f.armor(Vector3(0, -0.03, 0.0), Vector3(0.13, 0.05, 0.14), c[0], {"ch": 0.03, "cap": 0.02, "top": Vector2(0.84, 0.84)})
	for i in 3:
		f.slab([Vector2(0.07, -0.028), Vector2(0.11, -0.036), Vector2(0.15, -0.08), Vector2(0.07, -0.08)], 0.04, STEEL, Transform3D(Basis(Vector3.UP, (1 - i) * 0.24), Vector3.ZERO) * KarakuriHeads.side_xf(Vector3((i - 1) * 0.04, 0, 0)))


static func _espectro(t: ArmorKit, s: ArmorKit, f: ArmorKit, c: Array) -> void:
	_thigh(t, Vector3(0.07, 0.13, 0.086), c[1])
	# Reversed-calf silhouette: narrow ankle, scales down the shin.
	s.armor(Vector3(0.0, -0.105, 0.016), Vector3(0.084, 0.16, 0.106), c[0], {"ch": 0.026, "cap": 0.03, "base": 0.08, "top": Vector2(0.96, 1.0)})
	for i in 3:
		s.armor(Vector3(0, 0.004 - i * 0.056, -0.05 + i * 0.006), Vector3(0.078 - i * 0.01, 0.062, 0.026), [c[0], c[1], c[1]][i], {"ch": 0.01, "cap": 0.03, "base": 0.012, "top": Vector2(0.7, 1.0), "deg": Vector3(-10, 0, 0)})
	s.slab([Vector2(-0.02, -0.05), Vector2(-0.07, -0.02), Vector2(-0.12, 0.07), Vector2(-0.05, 0.05), Vector2(-0.01, 0.03)], 0.013, c[1], KarakuriHeads.side_xf(Vector3(0.042, -0.07, 0.01), 8))
	# Split two-toed foot for silent steps.
	f.armor(Vector3(0, -0.034, 0.0), Vector3(0.068, 0.06, 0.1), c[0], {"ch": 0.014, "cap": 0.02, "top": Vector2(0.8, 0.8)})
	f.armor(Vector3(0, -0.071, 0.006), Vector3(0.08, 0.018, 0.12), DARK, {"ch": 0.016, "bevel": 0.003})
	for x: float in [-1.0, 1.0]:
		f.armor(Vector3(x * 0.022, -0.056, -0.09), Vector3(0.036, 0.046, 0.1), c[1], {"ch": 0.008, "cap": 0.02, "top": Vector2(0.8, 0.6), "shift": Vector2(0, 0.02), "deg": Vector3(0, x * -7, 0)})


static func _dinamo(t: ArmorKit, s: ArmorKit, f: ArmorKit, c: Array) -> void:
	_thigh(t, Vector3(0.1, 0.13, 0.112), c[0])
	# Armour shells above and below an exposed winding.
	s.armor(Vector3(0, -0.052, 0.002), Vector3(0.12, 0.07, 0.126), c[0], {"ch": 0.034, "cap": 0.03})
	s.coil(Vector3(0, -0.088, 0.002), Vector3(0, -0.14, 0.002), 0.054, 3, c[2])
	s.armor(Vector3(0, -0.168, 0.002), Vector3(0.134, 0.062, 0.14), c[0], {"ch": 0.038, "cap": 0.014, "base": 0.012})
	s.armor(Vector3(0, -0.006, -0.056), Vector3(0.084, 0.076, 0.044), c[1], {"ch": 0.02, "cap": 0.026, "base": 0.02})
	s.armor(Vector3(0, -0.12, -0.062), Vector3(0.04, 0.13, 0.024), c[1], {"ch": 0.008, "cap": 0.02, "base": 0.02})
	_boot(f, 0.128, 0.126, 0.074, c[0], c[1])


static func _silente(t: ArmorKit, s: ArmorKit, f: ArmorKit, c: Array) -> void:
	_thigh(t, Vector3(0.076, 0.13, 0.092), c[0])
	var calf := s.armor(Vector3(0, -0.118, 0.006), Vector3(0.094, 0.18, 0.11), c[1], {"ch": 0.03, "cap": 0.05, "base": 0.03, "top": Vector2(0.86, 0.9)})
	s.seam(calf.front, [Vector2(0, 0.04), Vector2(0, -0.04)])
	s.armor(Vector3(0, -0.01, -0.044), Vector3(0.062, 0.07, 0.034), c[0], {"ch": 0.018, "cap": 0.026, "base": 0.024})
	_boot(f, 0.09, 0.12, 0.062, c[1], c[0])
