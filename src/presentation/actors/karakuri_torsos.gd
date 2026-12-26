class_name KarakuriTorsos
extends RefCounted
## Chests with their back units. Origin at the waist joint, neck joint at y 0.28, front -Z.

const FRAME := ArmorKit.FRAME
const DARK := ArmorKit.PANEL
const LIGHT := ArmorKit.FRAME_LIGHT
const STEEL := ArmorKit.STEEL


## Meshes plus the sockets that depend on the chest: shoulder, core and winding key.
static func build(family: String, c: Array, k: ArmorKit) -> Dictionary:
	var out := {"shoulder": Vector3(0.192, 0.205, 0), "kokoro_at": Vector3(0, 0.165, -0.13), "kokoro_r": 0.04, "key_at": Vector3(0, 0.19, 0.18)}
	# Inner frame shared by all: waist block, belly pistons and neck post.
	k.armor(Vector3(0, 0.03, 0), Vector3(0.108, 0.12, 0.1), FRAME, {"ch": 0.03})
	for i in 3:
		if not k.plain:
			k.armor(Vector3(0, 0.0 + i * 0.026, -0.005), Vector3(0.122, 0.012, 0.112), LIGHT, {"ch": 0.034})
	for s: float in [-1.0, 1.0]:
		k.piston(Vector3(s * 0.05, -0.02, -0.05), Vector3(s * 0.074, 0.1, -0.052), 0.013)
	k.rod(Vector3(0, 0.22, 0), Vector3(0, 0.29, 0), 0.046, FRAME, 10)
	match family:
		"tsubame":
			_vector(k, c, out)
		"kamado":
			_bastion(k, c, out)
		"hanabi":
			_salvo(k, c, out)
		"shirasagi":
			_lance(k, c, out)
		"komainu":
			_colossus(k, c, out)
		"kitsune":
			_specter(k, c, out)
		"namazu":
			_dynamo(k, c, out)
		"silent":
			_silente(k, c, out)
		"zenith":
			_zenith(k, c, out)
		"nora":
			_nora(k, c, out)
	var x: float = out.shoulder.x
	k.rod(Vector3(-x, out.shoulder.y, 0), Vector3(x, out.shoulder.y, 0), 0.036, FRAME, 12)
	var at: Vector3 = out.kokoro_at
	var r: float = out.kokoro_r
	k.hexagon(at + Vector3(0, 0, 0.012), Vector3.FORWARD, r * 1.42, 0.034, STEEL if family != "silent" else c[0], 0.008)
	k.hexagon(at + Vector3(0, 0, 0.002), Vector3.FORWARD, r * 1.14, 0.012, DARK, 0.002)
	if out.key_at != null:
		k.turn([Vector2(0, -0.02), Vector2(0.036, -0.02), Vector2(0.036, 0.002), Vector2(0.026, 0.008), Vector2(0, 0.008)], STEEL, ArmorKit.along(out.key_at, out.key_at + Vector3.BACK), 8)
	out.torso = k.to_mesh(false)
	return out


static func _vector(k: ArmorKit, c: Array, out: Dictionary) -> void:
	var chest := k.armor(Vector3(0, 0.175, 0), Vector3(0.3, 0.165, 0.2), c[0], {"ch": 0.045, "base": 0.05, "low": Vector2(0.76, 0.86), "cap": 0.02, "top": Vector2(0.92, 0.82)})
	k.seam(chest.right, [Vector2(-0.05, 0), Vector2(0.05, 0)])
	k.armor(Vector3(0, 0.1, -0.052), Vector3(0.1, 0.085, 0.09), c[1], {"ch": 0.026, "base": 0.03, "top": Vector2(1.2, 1.0)})
	for s: float in [-1.0, 1.0]:
		var plate := k.armor(Vector3(s * 0.086, 0.196, -0.096), Vector3(0.12, 0.088, 0.044), c[1], {"ch": 0.012, "base": 0.03, "top": Vector2(1.0, 0.8), "shift": Vector2(s * 0.004, 0.014), "deg": Vector3(0, s * -13, s * 5)})
		k.vent(plate.front, Vector2(s * -0.014, 0.004), Vector2(0.052, 0.026), 3)
		# Swallow wings with pale tips, and twin thrusters.
		var wing := KarakuriHeads.side_xf(Vector3(s * 0.07, 0.2, 0.15), s * 50, 0)
		k.slab([Vector2(0.02, -0.06), Vector2(-0.12, -0.05), Vector2(-0.29, 0.09), Vector2(-0.34, 0.2), Vector2(-0.26, 0.19), Vector2(-0.09, 0.075), Vector2(0.01, 0.05)], 0.036, c[0], wing, 0.009)
		k.slab([Vector2(-0.205, 0.016), Vector2(-0.294, 0.088), Vector2(-0.347, 0.206), Vector2(-0.256, 0.196), Vector2(-0.185, 0.146)], 0.05, c[1], wing, 0.009)
		k.nozzle(Vector3(s * 0.056, 0.11, 0.142), Vector3(0, -0.8, 0.6), 0.036, 0.07)
	var pack := k.armor(Vector3(0, 0.18, 0.132), Vector3(0.17, 0.14, 0.09), c[1], {"ch": 0.022, "cap": 0.03, "base": 0.03})
	k.seam(pack.back, [Vector2(-0.05, -0.02), Vector2(0.05, -0.02)])


static func _bastion(k: ArmorKit, c: Array, out: Dictionary) -> void:
	out.shoulder = Vector3(0.24, 0.195, 0)
	out.kokoro_at = Vector3(0, 0.175, -0.158)
	out.kokoro_r = 0.045
	out.key_at = Vector3(0, 0.15, 0.225)
	var chest := k.armor(Vector3(0, 0.165, 0), Vector3(0.37, 0.2, 0.26), c[0], {"ch": 0.05, "base": 0.045, "low": Vector2(0.76, 0.86), "cap": 0.03, "top": Vector2(0.94, 0.88)})
	k.corners(chest.right, 0.022, 0.009)
	k.corners(chest.left, 0.022, 0.009)
	# Raised armoured collar around the sunken head.
	k.armor(Vector3(0, 0.265, 0.085), Vector3(0.26, 0.075, 0.06), c[1], {"ch": 0.02, "cap": 0.02})
	for s: float in [-1.0, 1.0]:
		k.armor(Vector3(s * 0.138, 0.262, 0.005), Vector3(0.05, 0.06, 0.17), c[1], {"ch": 0.014, "cap": 0.02})
		var slab_plate := k.armor(Vector3(s * 0.108, 0.186, -0.13), Vector3(0.17, 0.13, 0.07), c[0], {"ch": 0.02, "cap": 0.03, "base": 0.02, "low": Vector2(0.72, 0.8), "deg": Vector3(4, s * -11, s * 4)})
		k.seam(slab_plate.front, [Vector2(s * 0.02, -0.03), Vector2(s * 0.05, -0.03), Vector2(s * 0.05, 0.02)])
		# Slanted heat exchangers either side of the pack.
		var louvre := k.armor(Vector3(s * 0.135, 0.165, 0.168), Vector3(0.078, 0.17, 0.09), LIGHT, {"ch": 0.012, "cap": 0.024, "base": 0.02, "deg": Vector3(0, s * 14, s * -10)})
		k.vent(louvre.back, Vector2(0, 0), Vector2(0.05, 0.1), 5)
		k.nozzle(Vector3(s * 0.07, 0.085, 0.17), Vector3(0, -0.85, 0.5), 0.04, 0.065)
	var belly := k.armor(Vector3(0, 0.082, -0.118), Vector3(0.16, 0.07, 0.07), c[1], {"ch": 0.026, "base": 0.022})
	k.vent(belly.front, Vector2(0, 0.004), Vector2(0.09, 0.03), 6, FRAME, true)
	k.armor(Vector3(0, 0.15, 0.17), Vector3(0.18, 0.17, 0.1), c[1], {"ch": 0.024, "cap": 0.03, "base": 0.03})


static func _salvo(k: ArmorKit, c: Array, out: Dictionary) -> void:
	out.shoulder = Vector3(0.212, 0.205, 0)
	out.kokoro_at = Vector3(0, 0.16, -0.136)
	out.key_at = Vector3(0, 0.12, 0.2)
	var chest := k.armor(Vector3(0, 0.175, 0), Vector3(0.32, 0.17, 0.22), c[0], {"ch": 0.036, "base": 0.035, "low": Vector2(0.76, 0.86), "cap": 0.025, "top": Vector2(0.96, 0.86)})
	k.seam(chest.right, [Vector2(-0.06, -0.02), Vector2(0.06, -0.02)])
	for s: float in [-1.0, 1.0]:
		# Ammunition lockers with grab latches.
		var bay := k.armor(Vector3(s * 0.106, 0.15, -0.112), Vector3(0.094, 0.11, 0.05), c[1], {"ch": 0.01, "cap": 0.016, "base": 0.016})
		k.seam(bay.front, [Vector2(-0.034, 0.012), Vector2(0.034, 0.012)])
		k.rect(bay.front, Vector2(0, -0.014), Vector2(0.034, 0.012), DARK)
		k.bolts(bay.front, [Vector2(-0.032, 0.03), Vector2(0.032, 0.03)], 0.006)
		# Shell drums behind the shoulders.
		k.turn([Vector2(0, 0), Vector2(0.066, 0), Vector2(0.066, 0.02), Vector2(0.06, 0.026), Vector2(0.06, 0.075), Vector2(0.066, 0.08), Vector2(0.066, 0.1), Vector2(0.03, 0.1), Vector2(0.03, 0.108), Vector2(0, 0.108)], c[1], ArmorKit.along(Vector3(s * 0.03, 0.225, 0.155), Vector3(s, 0.225, 0.155)), 12, [LIGHT, LIGHT, LIGHT, c[1], LIGHT, LIGHT, LIGHT, STEEL, STEEL])
	# Fire-control panel raised over one shoulder: nobody else has that outline.
	var mast := MeshKit.at(Vector3(-0.2, 0.4, 0.17), Vector3(-14, 16, 10))
	k.rod(Vector3(-0.11, 0.2, 0.17), Vector3(-0.19, 0.36, 0.18), 0.018, LIGHT, 8)
	k.slab([Vector2(-0.12, -0.05), Vector2(-0.09, -0.08), Vector2(0.09, -0.08), Vector2(0.12, -0.05), Vector2(0.12, 0.05), Vector2(0.09, 0.08), Vector2(-0.09, 0.08), Vector2(-0.12, 0.05)], 0.034, c[0], mast, 0.008)
	k.slab([Vector2(-0.092, -0.052), Vector2(0.092, -0.052), Vector2(0.092, 0.052), Vector2(-0.092, 0.052)], 0.046, DARK, mast, 0.003)
	for i in 3:
		k.slab([Vector2(-0.082 + i * 0.058, -0.042), Vector2(-0.034 + i * 0.058, -0.042), Vector2(-0.034 + i * 0.058, 0.042), Vector2(-0.082 + i * 0.058, 0.042)], 0.052, c[1], mast, 0.003)
	k.armor(Vector3(0, 0.245, -0.075), Vector3(0.17, 0.032, 0.07), c[2], {"ch": 0.02, "top": Vector2(0.9, 0.7), "shift": Vector2(0, 0.014)})
	k.armor(Vector3(0, 0.085, -0.075), Vector3(0.13, 0.06, 0.08), c[0], {"ch": 0.024, "base": 0.024})
	k.armor(Vector3(0, 0.15, 0.135), Vector3(0.2, 0.16, 0.09), c[0], {"ch": 0.02, "base": 0.03})


static func _lance(k: ArmorKit, c: Array, out: Dictionary) -> void:
	out.shoulder = Vector3(0.168, 0.21, 0)
	out.kokoro_at = Vector3(0, 0.168, -0.137)
	out.kokoro_r = 0.032
	out.key_at = Vector3(0, 0.2, 0.138)
	k.armor(Vector3(0, 0.185, 0.005), Vector3(0.29, 0.16, 0.18), c[0], {"ch": 0.045, "base": 0.06, "low": Vector2(0.76, 0.86), "cap": 0.025, "top": Vector2(0.94, 0.84)})
	# Pointed breastplate over a slim abdomen.
	var prow: PackedVector2Array = [Vector2(-0.105, 0.03), Vector2(-0.09, -0.012), Vector2(0, -0.056), Vector2(0.09, -0.012), Vector2(0.105, 0.03)]
	k.loft(prow, [[0.075, 0.36, 0.55, 0, 0.012], [0.155, 0.98, 1.0, 0, 0], [0.205, 1.0, 0.95, 0, 0], [0.24, 0.8, 0.6, 0, 0.016]], c[1], MeshKit.at(Vector3(0, 0, -0.074)))
	k.armor(Vector3(0, 0.07, -0.05), Vector3(0.076, 0.07, 0.07), c[0], {"ch": 0.024, "base": 0.02, "top": Vector2(1.15, 1)})
	for s: float in [-1.0, 1.0]:
		k.armor(Vector3(s * 0.096, 0.243, -0.03), Vector3(0.07, 0.024, 0.12), c[0], {"ch": 0.014, "deg": Vector3(0, 0, s * -14)})
		# Folded crane wings: one broad plate each, dipped in blue.
		var fold := Transform3D(MeshKit.at(Vector3.ZERO, Vector3(-20, s * 12, s * 24)).basis * Basis.from_scale(Vector3(s, 1, 1)), Vector3(s * 0.076, 0.17, 0.12))
		k.slab([Vector2(-0.05, 0.1), Vector2(0.06, 0.08), Vector2(0.12, -0.08), Vector2(0.104, -0.27), Vector2(0.04, -0.4), Vector2(-0.012, -0.29), Vector2(-0.045, -0.08)], 0.036, c[0], fold, 0.009)
		k.slab([Vector2(-0.033, -0.19), Vector2(0.117, -0.17), Vector2(0.11, -0.275), Vector2(0.042, -0.41), Vector2(-0.02, -0.295)], 0.05, c[1], fold, 0.009)
	k.nozzle(Vector3(0, 0.1, 0.105), Vector3(0, -0.8, 0.6), 0.036, 0.065)
	k.armor(Vector3(0, 0.185, 0.105), Vector3(0.12, 0.13, 0.06), c[2], {"ch": 0.018, "cap": 0.03, "base": 0.03})


static func _colossus(k: ArmorKit, c: Array, out: Dictionary) -> void:
	out.shoulder = Vector3(0.25, 0.195, 0)
	out.kokoro_at = Vector3(0, 0.148, -0.152)
	out.kokoro_r = 0.042
	out.key_at = Vector3(0, 0.2, 0.222)
	var chest := k.armor(Vector3(0, 0.17, 0), Vector3(0.38, 0.19, 0.26), c[0], {"ch": 0.034, "base": 0.03, "low": Vector2(0.76, 0.86), "cap": 0.024, "top": Vector2(1.0, 0.86)})
	k.corners(chest.right, 0.02, 0.01)
	k.corners(chest.left, 0.02, 0.01)
	var bar := k.armor(Vector3(0, 0.226, -0.118), Vector3(0.33, 0.05, 0.05), c[1], {"ch": 0.012, "deg": Vector3(8, 0, 0)})
	for i in 8:
		# Work-machine warning stripes.
		k.rect(bar.front, Vector2((i - 3.5) * 0.038, 0), Vector2(0.018, 0.034), c[2] if i % 2 == 0 else DARK, 0.0015, 0.008)
	for s: float in [-1.0, 1.0]:
		var flank := k.armor(Vector3(s * 0.124, 0.142, -0.124), Vector3(0.1, 0.1, 0.044), c[0], {"ch": 0.01, "base": 0.02})
		k.vent(flank.front, Vector2(0, 0), Vector2(0.066, 0.05), 4)
		k.piston(Vector3(s * 0.082, 0.04, -0.098), Vector3(s * 0.158, 0.12, -0.12), 0.016)
		k.rod(Vector3(s * 0.09, 0.2, 0.2), Vector3(s * 0.11, 0.42, 0.235), 0.026, LIGHT, 8)
		k.turn([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.026, 0.026), Vector2(0.016, 0.026), Vector2(0.016, 0.018), Vector2(0, 0.018)], STEEL, MeshKit.at(Vector3(s * 0.11, 0.41, 0.234), Vector3(6, 0, s * -5), Vector3(1.3, 1.3, 1.3)), 8, [STEEL, STEEL, STEEL, DARK, DARK])
	k.armor(Vector3(0, 0.078, -0.09), Vector3(0.17, 0.05, 0.09), c[1], {"ch": 0.022, "base": 0.02})
	# Diesel block with a radiator.
	var engine := k.armor(Vector3(0, 0.15, 0.17), Vector3(0.24, 0.18, 0.1), c[1], {"ch": 0.016, "cap": 0.02, "base": 0.02})
	k.vent(engine.back, Vector2(0, -0.046), Vector2(0.17, 0.05), 4)
	k.vent(engine.right, Vector2(0, 0), Vector2(0.05, 0.1), 5)
	k.vent(engine.left, Vector2(0, 0), Vector2(0.05, 0.1), 5)


static func _specter(k: ArmorKit, c: Array, out: Dictionary) -> void:
	out.shoulder = Vector3(0.163, 0.208, 0)
	out.kokoro_at = Vector3(0, 0.158, -0.118)
	out.kokoro_r = 0.033
	out.key_at = Vector3(0, 0.19, 0.142)
	k.armor(Vector3(0, 0.18, 0), Vector3(0.25, 0.15, 0.17), c[0], {"ch": 0.05, "base": 0.065, "low": Vector2(0.76, 0.86), "cap": 0.02, "top": Vector2(0.94, 0.84)})
	for s: float in [-1.0, 1.0]:
		# Overlapping stealth scales.
		for i in 3:
			k.slab([Vector2(0.002, 0.03), Vector2(0.1 - i * 0.012, 0.042), Vector2(0.092 - i * 0.02, 0.002), Vector2(0.03, -0.034), Vector2(0.004, -0.022)], 0.014, [c[1], c[0], c[1]][i], Transform3D(Basis.from_euler(Vector3(-0.12, -s * 0.24, 0)) * Basis.from_scale(Vector3(s, 1, 1)), Vector3(s * 0.022, 0.212 - i * 0.052, -0.094 + i * 0.004)), 0.004)
		# Two full fox tails with pale tips.
		var brush: PackedVector2Array = [Vector2(-0.024, -0.058), Vector2(0.024, -0.058), Vector2(0.058, -0.024), Vector2(0.058, 0.024), Vector2(0.024, 0.058), Vector2(-0.024, 0.058), Vector2(-0.058, 0.024), Vector2(-0.058, -0.024)]
		var tail := MeshKit.at(Vector3(s * 0.05, 0.16, 0.12), Vector3(-24, 0, s * 30))
		k.loft(brush, [[-0.25, 1.05, 1.05, 0, 0], [-0.12, 0.86, 0.86, 0, 0], [0.0, 0.4, 0.4, 0, 0]], c[0], tail, 0.009)
		k.loft(brush, [[-0.42, 0.14, 0.14, 0, 0.02], [-0.34, 0.74, 0.74, 0, 0.006], [-0.245, 1.12, 1.12, 0, 0]], c[1], tail, 0.009)
	k.armor(Vector3(0, 0.25, 0.05), Vector3(0.17, 0.05, 0.08), c[1], {"ch": 0.022, "cap": 0.02})
	k.armor(Vector3(0, 0.18, 0.1), Vector3(0.11, 0.12, 0.066), c[0], {"ch": 0.022, "cap": 0.03, "base": 0.03})


static func _dynamo(k: ArmorKit, c: Array, out: Dictionary) -> void:
	out.shoulder = Vector3(0.222, 0.2, 0)
	out.kokoro_at = Vector3(0, 0.158, -0.162)
	out.kokoro_r = 0.036
	out.key_at = Vector3(0, 0.13, 0.19)
	var chest := k.armor(Vector3(0, 0.168, 0.01), Vector3(0.34, 0.195, 0.22), c[0], {"ch": 0.055, "base": 0.05, "low": Vector2(0.76, 0.86), "cap": 0.03, "top": Vector2(0.94, 0.9)})
	k.seam(chest.right, [Vector2(-0.04, 0.0), Vector2(0.04, 0.0)])
	# Turbine intake: rim, dark well and angled blades around the core.
	var hub := Vector3(0, 0.158, -0.09)
	k.turn([Vector2(0, 0), Vector2(0.112, 0), Vector2(0.118, 0.04), Vector2(0.112, 0.062), Vector2(0.094, 0.062), Vector2(0.09, 0.03), Vector2(0, 0.03)], c[1], ArmorKit.along(hub, hub + Vector3.FORWARD), 18, [c[0], c[1], c[1], c[1], DARK, DARK])
	for i in 9:
		var a := TAU * i / 9
		var spin := Basis(Vector3.FORWARD, a)
		k.solid([Vector3(-0.012, 0.035, -0.036), Vector3(0.012, 0.035, -0.05), Vector3(0.022, 0.09, -0.05), Vector3(-0.022, 0.09, -0.034), Vector3(-0.012, 0.035, -0.03), Vector3(0.012, 0.035, -0.044), Vector3(0.022, 0.09, -0.044), Vector3(-0.022, 0.09, -0.028)],
				[PackedInt32Array([0, 1, 2, 3]), PackedInt32Array([7, 6, 5, 4]), PackedInt32Array([0, 4, 5, 1]), PackedInt32Array([1, 5, 6, 2]), PackedInt32Array([2, 6, 7, 3]), PackedInt32Array([3, 7, 4, 0])], STEEL, Transform3D(spin, hub), 0.002)
	k.disc(hub + Vector3(0, 0, -0.045), Vector3.FORWARD, 0.05, 0.05, FRAME, FRAME, 12)
	for s: float in [-1.0, 1.0]:
		# Twin induction coils over the back.
		k.coil(Vector3(s * 0.09, 0.13, 0.155), Vector3(s * 0.14, 0.4, 0.2), 0.052, 8, c[2])
		k.disc(Vector3(s * 0.142, 0.412, 0.202), Vector3(s * 0.18, 1, 0.16), 0.05, 0.03, c[1], STEEL, 10)
		k.tube([Vector3(s * 0.104, 0.12, 0.17), Vector3(s * 0.13, 0.06, 0.15), Vector3(s * 0.11, 0.03, 0.06), Vector3(s * 0.066, 0.02, 0.03)], [0.012, 0.012, 0.012, 0.012], DARK, 1.0, Vector3.BACK, 8)
	k.armor(Vector3(0, 0.12, 0.135), Vector3(0.2, 0.11, 0.1), c[0], {"ch": 0.024, "base": 0.03})


static func _silente(k: ArmorKit, c: Array, out: Dictionary) -> void:
	out.shoulder = Vector3(0.172, 0.208, 0)
	out.kokoro_at = Vector3(0, 0.166, -0.124)
	out.kokoro_r = 0.028
	out.key_at = null
	k.armor(Vector3(0, 0.18, 0), Vector3(0.27, 0.155, 0.18), c[0], {"ch": 0.045, "base": 0.05, "low": Vector2(0.76, 0.86), "cap": 0.02, "top": Vector2(0.94, 0.86)})
	var plate := k.armor(Vector3(0, 0.182, -0.078), Vector3(0.21, 0.13, 0.064), c[1], {"ch": 0.034, "base": 0.06, "cap": 0.022, "top": Vector2(1.0, 0.86), "shift": Vector2(0, 0.006)})
	k.seam(plate.front, [Vector2(-0.066, 0.02), Vector2(-0.034, 0.02), Vector2(-0.034, -0.02)])
	k.seam(plate.front, [Vector2(0.066, 0.02), Vector2(0.034, 0.02), Vector2(0.034, -0.02)])
	# Sealed plate where the winding key should be.
	var back := k.armor(Vector3(0, 0.18, 0.098), Vector3(0.18, 0.14, 0.05), c[1], {"ch": 0.03, "cap": 0.03, "base": 0.03})
	k.corners(back.back, 0.02, 0.006, c[0])
	k.hexagon(Vector3(0, 0.18, 0.126), Vector3.BACK, 0.034, 0.012, c[0], 0.004)
	for s: float in [-1.0, 1.0]:
		k.nozzle(Vector3(s * 0.05, 0.1, 0.098), Vector3(0, -0.85, 0.5), 0.028, 0.05, FRAME, Color("9fb0d8"))
	# Stopped dial behind the shoulders: closed at the top, the fourth hour torn out.
	var dial := Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.27, 0.165))
	var arc := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 9:
		var a := TAU * (i - 4.5) / 12.0
		arc.append(Vector2(sin(a), cos(a)) * 0.29)
		inner.append(Vector2(sin(a), cos(a)) * 0.206)
	inner.reverse()
	arc.append_array(inner)
	k.slab(arc, 0.04, c[0], dial, 0.008)
	for i: int in [9, 0, 3]:
		k.slab([Vector2(-0.022, 0.216), Vector2(0.022, 0.216), Vector2(0.03, 0.32), Vector2(-0.03, 0.32)], 0.058, c[1], dial * Transform3D(Basis(Vector3.BACK, -TAU * i / 12.0), Vector3.ZERO), 0.007)
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.05, 0.19, 0.12), dial * Vector3(s * 0.22, -0.03, 0), 0.02, STEEL, 8)


static func _zenith(k: ArmorKit, c: Array, out: Dictionary) -> void:
	out.shoulder = Vector3(0.196, 0.208, 0)
	out.kokoro_at = Vector3(0, 0.166, -0.146)
	out.kokoro_r = 0.04
	out.key_at = Vector3(0, 0.17, 0.176)
	var chest := k.armor(Vector3(0, 0.178, 0), Vector3(0.31, 0.17, 0.2), c[0], {"ch": 0.045, "base": 0.055, "low": Vector2(0.72, 0.84), "cap": 0.02, "top": Vector2(0.94, 0.84)})
	k.seam(chest.right, [Vector2(-0.05, 0), Vector2(0.05, 0)])
	# The kokoro sits in the middle of a small sun of gold on enamel.
	var sun := MeshKit.at(Vector3(0, 0.166, -0.112))
	k.turn([Vector2(0, 0), Vector2(0.092, 0), Vector2(0.092, 0.018), Vector2(0.086, 0.024), Vector2(0.08, 0.018), Vector2(0, 0.018)], c[1],
			ArmorKit.along(Vector3(0, 0.166, -0.092), Vector3(0, 0.166, -1)), 24, [c[1], c[1], c[1], c[1], c[2]])
	KarakuriHeads.rays(k, sun, range(12), 0.052, 0.077, 0.008, 0.012, c[1])
	for s: float in [-1.0, 1.0]:
		var plate := k.armor(Vector3(s * 0.118, 0.204, -0.084), Vector3(0.09, 0.1, 0.05), c[0], {"ch": 0.014, "base": 0.03, "top": Vector2(1.0, 0.8), "shift": Vector2(s * 0.004, 0.012), "deg": Vector3(0, s * -15, s * 7)})
		k.vent(plate.front, Vector2(s * 0.004, 0.012), Vector2(0.036, 0.02), 2, c[1])
		# Collar and flank trim: the gold always runs along an edge.
		k.armor(Vector3(s * 0.082, 0.27, -0.01), Vector3(0.1, 0.022, 0.15), c[1], {"ch": 0.02, "deg": Vector3(0, 0, s * -15)})
		k.armor(Vector3(s * 0.098, 0.106, -0.062), Vector3(0.05, 0.05, 0.08), c[1], {"ch": 0.012, "base": 0.02, "deg": Vector3(0, s * -12, s * 22)})
		k.nozzle(Vector3(s * 0.052, 0.1, 0.116), Vector3(0, -0.85, 0.5), 0.032, 0.06)
	k.armor(Vector3(0, 0.074, -0.058), Vector3(0.084, 0.06, 0.07), c[0], {"ch": 0.022, "base": 0.02, "top": Vector2(1.15, 1)})
	var pack := k.armor(Vector3(0, 0.176, 0.118), Vector3(0.17, 0.15, 0.08), c[0], {"ch": 0.024, "cap": 0.03, "base": 0.03})
	k.corners(pack.back, 0.02, 0.006, c[1])
	# Whole dial behind the head, every hour in its place: what the stopped one of the Silents has lost.
	var dial := MeshKit.at(Vector3(0, 0.325, 0.168), Vector3(-6, 0, 0), Vector3(0.86, 0.86, 1))
	for half: float in [0.0, 6.0]:
		KarakuriHeads.band(k, dial, half, half + 6.0, 0.25, 0.282, 0.026, c[1], 12)
	for i in 12:
		var hour := dial * Transform3D(Basis(Vector3.BACK, -TAU * i / 12.0), Vector3.ZERO)
		var big := i % 3 == 0
		k.slab([Vector2(-0.015, 0.236), Vector2(0.015, 0.236), Vector2(0.019, 0.296), Vector2(-0.019, 0.296)] if big else [Vector2(-0.007, 0.25), Vector2(0.007, 0.25), Vector2(0.007, 0.281), Vector2(-0.007, 0.281)], 0.042 if big else 0.032, c[0] if big else c[2], hour, 0.004)
	# Its rays grow towards noon.
	for i in 5:
		KarakuriHeads.rays(k, dial, [0] if i == 0 else [-i, i], 0.276, 0.4 - i * 0.02, 0.026 - i * 0.002, 0.016, c[1])
	KarakuriHeads.rays(k, dial, [-3.5, -2.5, -1.5, -0.5, 0.5, 1.5, 2.5, 3.5], 0.276, 0.322, 0.014, 0.012, c[0])
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.05, 0.19, 0.12), dial * Vector3(s * 0.2, -0.155, 0), 0.016, STEEL, 8)


static func _nora(k: ArmorKit, c: Array, out: Dictionary) -> void:
	out.shoulder = Vector3(0.188, 0.204, 0)
	out.kokoro_at = Vector3(0, 0.16, -0.134)
	out.kokoro_r = 0.038
	out.key_at = Vector3(0, 0.178, 0.192)
	var chest := k.armor(Vector3(0, 0.172, 0), Vector3(0.29, 0.166, 0.194), c[0], {"ch": 0.036, "base": 0.04, "low": Vector2(0.76, 0.86), "cap": 0.024, "top": Vector2(0.94, 0.86), "tier": false})
	k.seam(chest.left, [Vector2(-0.05, -0.02), Vector2(0.05, -0.02)])
	# Breastplates of two makers, hung at two heights.
	var big := k.armor(Vector3(0.082, 0.178, -0.094), Vector3(0.13, 0.13, 0.044), c[1], {"ch": 0.012, "base": 0.024, "low": Vector2(0.8, 0.9), "deg": Vector3(2, -11, 3)})
	k.vent(big.front, Vector2(0.018, -0.022), Vector2(0.046, 0.026), 2)
	var small := k.armor(Vector3(-0.088, 0.204, -0.094), Vector3(0.108, 0.076, 0.04), c[2], {"ch": 0.012, "base": 0.018, "deg": Vector3(2, 12, -8)})
	k.bolts(small.front, [Vector2(-0.03, 0.012), Vector2(0.026, 0.012)], 0.008)
	k.armor(Vector3(-0.082, 0.126, -0.088), Vector3(0.09, 0.05, 0.036), c[0], {"ch": 0.01, "deg": Vector3(4, 12, 5), "tier": false})
	# The belly is a tin can with its ribs showing.
	k.turn([Vector2(0, 0), Vector2(0.074, 0), Vector2(0.074, 0.012), Vector2(0.066, 0.016), Vector2(0.066, 0.026), Vector2(0.072, 0.032), Vector2(0.066, 0.038), Vector2(0.066, 0.05), Vector2(0.074, 0.054), Vector2(0.074, 0.066), Vector2(0, 0.066)],
			STEEL, MeshKit.at(Vector3(0, 0.038, -0.002)), 10, [STEEL, STEEL, LIGHT, c[2], c[2], c[2], c[2], LIGHT, STEEL, STEEL])
	k.armor(Vector3(0.012, 0.256, -0.056), Vector3(0.18, 0.026, 0.07), c[2], {"ch": 0.018, "deg": Vector3(8, 0, -4), "tier": false})
	# Backpack out of a lunch tin, patched, with an exhaust on one side only.
	var pack := k.armor(Vector3(0, 0.172, 0.132), Vector3(0.19, 0.15, 0.094), c[1], {"ch": 0.018, "cap": 0.02, "base": 0.02, "deg": Vector3(0, 0, -3), "tier": false})
	k.corners(pack.back, 0.022, 0.008)
	k.armor(Vector3(0, 0.226, 0.134), Vector3(0.2, 0.024, 0.106), c[2], {"ch": 0.02, "deg": Vector3(0, 0, -3), "tier": false})
	KarakuriHeads.patch(k, MeshKit.at(Vector3(-0.136, 0.172, 0.03), Vector3(0, -84, 6)), Vector2(0.09, 0.08), c[2])
	k.rod(Vector3(-0.078, 0.17, 0.17), Vector3(-0.1, 0.33, 0.186), 0.02, LIGHT, 8)
	k.armor(Vector3(-0.092, 0.268, 0.18), Vector3(0.05, 0.034, 0.05), c[2], {"deg": Vector3(4, 0, 8), "tier": false})
	k.rod(Vector3(-0.1, 0.33, 0.186), Vector3(-0.142, 0.376, 0.196), 0.022, STEEL, 8)
	# A bedspring for a tail, kinked and taped where it once broke.
	var way: Array[Vector3] = [Vector3(0.062, 0.12, 0.17), Vector3(0.128, 0.04, 0.27), Vector3(0.214, 0.11, 0.35), Vector3(0.226, 0.25, 0.352)]
	for i in 3:
		k.coil(way[i], way[i + 1], 0.027, 5, STEEL, FRAME)
	k.armor(way[2], Vector3(0.062, 0.05, 0.062), c[2], {"ch": 0.012, "deg": Vector3(-14, 0, -22), "tier": false})
	k.ball(way[1], Vector3.ONE * 0.028, FRAME, Vector3.ZERO, 8)
	var tip := ArmorKit.along(way[3], way[3] + Vector3(-0.5, 1.0, -0.1))
	k.loft([Vector2(-0.034, -0.02), Vector2(0, -0.036), Vector2(0.034, -0.02), Vector2(0.034, 0.02), Vector2(0, 0.036), Vector2(-0.034, 0.02)], [[-0.01, 0.8, 0.8, 0, 0], [0.04, 1.1, 1.1, 0, 0], [0.108, 0.2, 0.2, 0, 0]], c[0], tip, 0.005)
