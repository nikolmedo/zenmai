class_name HumanParts
extends RefCounted
## Meshes for people, cached by the options and colours that shape each part.

const INK := Color("262b4a")
const CREAM := Color("f8edd6")
const WHITE := Color("fdfaf4")
const BRASS := Color("d9a650")
const STRAW := Color("ecc877")
const VERMILION := Color("e2543b")
const V := Vector3.ZERO
## Head outline from chin to crown: radius and height above the neck pivot.
const SKULL: Array[Vector2] = [Vector2(0, 0.006), Vector2(0.034, 0.012), Vector2(0.078, 0.052), Vector2(0.115, 0.108), Vector2(0.127, 0.17), Vector2(0.116, 0.235), Vector2(0.07, 0.285), Vector2(0, 0.3)]

static var _cache := {}


static func meshes(look: Dictionary) -> Dictionary:
	var out := {}
	var skin := Color(look.skin)
	var top := Color(look.top_color)
	var bottom := Color(look.bottom_color)
	var shoes := Color(look.shoes_color)
	var hair := Color(look.hair_color)
	out.head = _once("head|%s|%s|%s|%s" % [skin, hair, look.accessory == "anteojos", look.hair == "rapado"], func(k: MeshKit) -> void: _face(k, skin, hair, look.accessory == "anteojos"))
	out.hair = _once("hair|%s|%s|%s|%s" % [look.hair, look.hat, hair, top], func(k: MeshKit) -> void: _hair(k, look.hair, look.hat, hair, top))
	out.torso = _once("torso|%s|%s|%s|%s|%s" % [look.top, look.accessory, top, skin, bottom], func(k: MeshKit) -> void: _torso(k, look.top, look.accessory, top, skin, bottom))
	out.pelvis = _once("pelvis|%s|%s|%s" % [look.top, top, bottom], func(k: MeshKit) -> void: _pelvis(k, look.top, top, bottom))
	out.skirt = _once("skirt|%s|%s" % [look.top == "delantal", top], func(k: MeshKit) -> void: _skirt(k, look.top, top))
	for side: String in ["r", "l"]:
		var left := side == "l"
		out["upper_" + side] = _once("upper|%s|%s|%s|%s" % [side, look.top, top, skin], func(k: MeshKit) -> void: _upper(k, look.top, top), left)
		out["fore_" + side] = _once("fore|%s|%s|%s|%s" % [side, look.top, top, skin], func(k: MeshKit) -> void: _fore(k, look.top, top, skin), left)
		out["thigh_" + side] = _once("thigh|%s|%s" % [side, bottom], func(k: MeshKit) -> void: _thigh(k, bottom), left)
		out["shin_" + side] = _once("shin|%s|%s|%s|%s" % [side, bottom, shoes, skin], func(k: MeshKit) -> void: _shin(k, bottom, shoes, skin), left)
	return out


static func _once(key: String, make: Callable, left := false) -> ArrayMesh:
	if not _cache.has(key):
		var k := MeshKit.mirrored() if left else MeshKit.new()
		make.call(k)
		_cache[key] = k.to_mesh()
	return _cache[key]


# --- head (origin: top of the neck) ---

## Chin forward, nape tucked in.
static func _lean(p: Vector3) -> Vector3:
	var low := clampf((0.15 - p.y) / 0.15, 0.0, 1.0)
	return Vector3(p.x, p.y, p.z - 0.03 * low * low)


static func _face(k: MeshKit, skin: Color, hair: Color, glasses: bool) -> void:
	# Darker skin needs lighter lips and deeper lines to stay readable.
	var deep := skin.get_luminance() < 0.45
	var line_tone := skin.darkened(0.62) if deep else skin.lerp(Color("a8483c"), 0.45)
	var blush := skin.lerp(Color("f0705c"), 0.38)
	k.lathe([Vector2(0, -0.06), Vector2(0.045, -0.06), Vector2(0.04, 0.0), Vector2(0.042, 0.05), Vector2(0, 0.05)], skin, MeshKit.at(Vector3(0, 0, 0.012)), 1, 1, 2, [], 14)
	var first := k.verts.size()
	var face := k.lathe(PackedVector2Array(SKULL), skin, Transform3D.IDENTITY, 1.0, 1.04, 5, [], 28, _lean)
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.126, 0.135, 0.012), Vector3(0.017, 0.031, 0.024), skin, Vector3(0, s * -18, 0), 12)
		var c := Vector2(s * 0.052, 0.128)
		# Eye: white, iris, pupil, light, then a thick upper lash.
		k.decal(face, MeshKit.oval(c, 0.0255, 0.031), WHITE, 0.0015)
		k.decal(face, MeshKit.oval(c + Vector2(-s * 0.002, -0.002), 0.0185, 0.0265), Color("8a5a3a"), 0.0025, Color("3f2a2a"))
		# Light pooling in the lower iris.
		k.decal(face, MeshKit.oval(c + Vector2(-s * 0.002, -0.0155), 0.011, 0.008, 0, 12), Color("c98d55"), 0.003)
		k.decal(face, MeshKit.oval(c + Vector2(-s * 0.002, 0.003), 0.0092, 0.0145), INK, 0.0035)
		k.decal(face, MeshKit.oval(c + Vector2(0.0065, 0.013), 0.0072, 0.0085, 0, 12), WHITE, 0.0045)
		k.decal(face, MeshKit.oval(c + Vector2(-0.006, -0.013), 0.0035, 0.004, 0, 10), WHITE, 0.0045)
		k.stroke(face, [c + Vector2(-s * 0.028, 0.014), c + Vector2(-s * 0.013, 0.03), c + Vector2(s * 0.011, 0.031), c + Vector2(s * 0.029, 0.015), c + Vector2(s * 0.035, 0.005)], 0.0105, INK, 0.0045, 0.35)
		k.stroke(face, [c + Vector2(-s * 0.02, 0.049), c + Vector2(s * 0.006, 0.055), c + Vector2(s * 0.03, 0.045)], 0.0095, INK if deep else hair.darkened(0.3), 0.004, 0.35)
		k.decal(face, MeshKit.oval(Vector2(s * 0.072, 0.083), 0.016, 0.0085, 0, 14), blush, 0.0015)
		if glasses:
			k.torus(MeshKit.at(Vector3(s * 0.052, 0.127, -0.137), Vector3(90, -s * 16, 0)), 0.036, 0.0042, INK, 1.0, 0.95, 24)
			k.tube([Vector3(s * 0.087, 0.132, -0.125), Vector3(s * 0.123, 0.134, -0.06), Vector3(s * 0.13, 0.138, 0.01)], [0.004, 0.004, 0.004], INK, 1.0, Vector3.UP, 6)
	if glasses:
		k.tube([Vector3(-0.018, 0.13, -0.145), Vector3(0, 0.135, -0.149), Vector3(0.018, 0.13, -0.145)], [0.004, 0.004, 0.004], INK, 1.0, Vector3.UP, 6)
	k.stroke(face, [Vector2(0.004, 0.098), Vector2(0.008, 0.087), Vector2(-0.003, 0.084)], 0.006, line_tone, 0.002, 0.3)
	k.stroke(face, [Vector2(-0.021, 0.056), Vector2(-0.009, 0.0505), Vector2(0.009, 0.0505), Vector2(0.021, 0.056)], 0.0085, Color("e08a78") if deep else Color("8c3b3a"), 0.003, 0.3)
	k.soften(first, Vector3(-0.12, 0.42, -0.9), 0.86)


# --- hair and hats ---

static func _hair(k: MeshKit, style: String, hat: String, color: Color, cloth: Color) -> void:
	var dark := color.darkened(0.14)
	var covered := hat in ["gorra", "sombrero_paja"]
	if style == "rapado":
		_cap(k, 1.03, color)
	else:
		_cap(k, 1.1 if not covered else 1.05, color)
		_fringe(k, style, color, 0.1 if covered else 0.0)
		if style in ["corto", "puntas"]:
			# Short overlapping locks down the nape.
			for row in 2:
				for i in 7:
					var a := deg_to_rad(-78 + i * 26 + row * 13)
					var out := Vector3(sin(a), 0, cos(a))
					var y := 0.2 - row * 0.055
					k.tube([out * 0.122 + Vector3(0, y + 0.05, 0.012), out * 0.146 + Vector3(0, y - 0.015, 0.014), out * (0.138 - row * 0.02) + Vector3(0, y - 0.085, 0.014)], [0.024, 0.034, 0.0], color if (i + row) % 2 == 0 else dark, 0.5, out, 8)
		if style == "corto" and not covered:
			for i in 5:
				var a := deg_to_rad(-70 + i * 40)
				k.tube([Vector3(0.02, 0.3, 0.05), Vector3(sin(a) * 0.075, 0.34, 0.03 - cos(a) * 0.06), Vector3(sin(a) * 0.14, 0.292, 0.02 - cos(a) * 0.12)], [0.03, 0.036, 0.0], color, 0.5, Vector3.UP, 8)
	match style:
		"melena":
			for i in 9:
				var a := deg_to_rad(-104 + i * 26)
				var out := Vector3(sin(a), 0, cos(a))
				var end := -0.13 - 0.03 * cos(a) - 0.012 * (i % 2)
				k.tube([out * 0.115 + Vector3(0, 0.23, 0.01), out * 0.15 + Vector3(0, 0.12, 0.012), out * 0.146 + Vector3(0, -0.01, 0.014), out * 0.16 + Vector3(0, end, 0.02)], [0.03, 0.046, 0.044, 0.004], color if i % 2 == 0 else dark, 0.5, out, 10)
		"coleta":
			k.ball(Vector3(0, 0.235, 0.15), Vector3(0.036, 0.036, 0.03), VERMILION, V, 12)
			for i in 3:
				var x := (i - 1) * 0.035
				k.tube([Vector3(0, 0.24, 0.15), Vector3(x, 0.265, 0.225), Vector3(x * 1.5, 0.15, 0.275), Vector3(x * 1.7, 0.0, 0.245), Vector3(x * 1.0, -0.1 - 0.02 * (i % 2), 0.265)], [0.022, 0.044, 0.05, 0.038, 0.0], color if i != 1 else dark, 0.7, Vector3.BACK, 10)
			_nape(k, color)
		"rodete":
			var bun := Vector3(0, 0.325, 0.085) if not covered else Vector3(0, 0.15, 0.175)
			k.ball(bun, Vector3(0.068, 0.06, 0.066), color, V, 16)
			k.torus(MeshKit.at(bun - Vector3(0, 0.03, 0.014), Vector3(24, 0, 0)), 0.05, 0.017, VERMILION)
			k.tube([bun + Vector3(-0.1, 0.035, 0.0), bun + Vector3(0.1, -0.005, 0.0)], [0.0065, 0.0065], BRASS, 1.0, Vector3.UP, 7, 2)
			k.ball(bun + Vector3(-0.108, 0.036, 0), Vector3.ONE * 0.014, VERMILION, V, 10)
			_nape(k, color)
		"puntas":
			if not covered:
				for spike: Array in [[0, 0.1, 0.02], [-52, 0.115, -0.02], [52, 0.115, -0.02], [-105, 0.12, 0.0], [105, 0.12, 0.0], [180, 0.12, 0.0], [-145, 0.13, 0.03], [145, 0.13, 0.03]]:
					var a := deg_to_rad(spike[0])
					var out := Vector3(sin(a), 0, -cos(a))
					k.tube([Vector3(0, 0.255, 0.012) + out * 0.045, Vector3(0, 0.325, 0.012) + out * 0.085, Vector3(0.012, 0.375 + spike[2], 0.022) + out * (0.06 + float(spike[1]))], [0.046, 0.043, 0.0], color if absf(spike[0]) != 52.0 else dark, 0.72, Vector3.UP, 9)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.11, 0.2, 0.04), Vector3(s * 0.16, 0.175, 0.07), Vector3(s * 0.205, 0.165, 0.12)], [0.03, 0.035, 0.0], color, 0.7, Vector3.UP, 8)
	_hat(k, hat, cloth)


## Skull cap open at the face: the hairline rises at the front and drops at the nape.
static func _cap(k: MeshKit, grow: float, color: Color) -> void:
	var rows := 9
	var segs := 26
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var c := Vector3(0, 0.165, 0.008)
	for shell in 2:
		for i in rows + 1:
			for j in segs + 1:
				var a := TAU * j / segs
				# a = 0 is the nape, PI the forehead.
				var front := smoothstep(0.35, 0.95, -cos(a))
				var side := smoothstep(0.55, 1.0, absf(sin(a)))
				var low := lerpf(lerpf(-0.75, -0.42, side), 0.5, front)
				var step := i if shell == 0 else rows - i
				var el := lerpf(PI / 2, low, float(step) / rows)
				var d := Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el))
				var r := Vector3(0.129, 0.138, 0.134) * (grow if shell == 0 else 0.96)
				pts.append(c + d * r)
				nrm.append(d if shell == 0 or i > 0 else (d * 0.4 + Vector3.DOWN).normalized())
	k.grid(pts.slice(0, (rows + 1) * (segs + 1)), nrm.slice(0, (rows + 1) * (segs + 1)), rows + 1, segs + 1, color, Transform3D.IDENTITY)
	# Rolled hairline hides the open rim.
	var rim := PackedVector3Array()
	var size := PackedFloat32Array()
	for j in segs:
		rim.append(pts[rows * (segs + 1) + j] * Vector3(0.985, 1, 0.985))
		size.append(0.011 if grow > 1.05 else 0.005)
	rim.append(rim[0])
	size.append(size[0])
	k.tube(rim, size, color, 1.0, Vector3.UP, 6, 1)


static func _fringe(k: MeshKit, style: String, color: Color, sink: float) -> void:
	var dark := color.darkened(0.14)
	# x of the root, x of the tip, height of the tip.
	var locks: Array = [[-0.02, -0.092, 0.172], [0.0, -0.05, 0.18], [0.015, -0.008, 0.172], [0.03, 0.036, 0.186], [0.04, 0.086, 0.172]]
	if style in ["coleta", "rodete"]:
		locks = [[0.03, -0.1, 0.17], [0.03, -0.062, 0.198], [0.035, 0.07, 0.196], [0.035, 0.1, 0.168]]
	elif style == "melena":
		locks = [[-0.05, -0.088, 0.17], [-0.03, -0.048, 0.166], [0.0, 0.0, 0.163], [0.03, 0.048, 0.166], [0.05, 0.088, 0.17]]
	for i in locks.size():
		var l: Array = locks[i]
		var z := -sqrt(maxf(0.0205 - float(l[1]) * float(l[1]), 0.002))
		k.tube([Vector3(l[0], 0.3 - sink, -0.04 - sink * 0.6), Vector3(lerpf(l[0], l[1], 0.6), 0.262 - sink * 0.6, z * (0.95 - sink) - 0.006), Vector3(l[1], l[2], z - 0.004)], [0.026, 0.034, 0.0], color if i % 2 == 0 else dark, 0.42, Vector3(0, 0.5, -1).normalized(), 9)
	for s: float in [-1.0, 1.0]:
		var drop: float = {"melena": -0.02, "coleta": 0.03, "rodete": 0.02}.get(style, 0.085)
		k.tube([Vector3(s * 0.1, 0.25, -0.05), Vector3(s * 0.137, 0.175, -0.055), Vector3(s * 0.128, drop, -0.06)], [0.026, 0.026, 0.0], color, 0.5, Vector3.RIGHT, 8)


static func _nape(k: MeshKit, color: Color) -> void:
	for i in 5:
		var a := deg_to_rad(-60 + i * 30)
		var out := Vector3(sin(a), 0, cos(a))
		k.tube([out * 0.11 + Vector3(0, 0.15, 0.01), out * 0.132 + Vector3(0, 0.08, 0.012), out * 0.1 + Vector3(0, 0.02, 0.012)], [0.03, 0.032, 0.0], color, 0.5, out, 8)


static func _hat(k: MeshKit, hat: String, cloth: Color) -> void:
	match hat:
		"gorra":
			var tone := cloth.lerp(VERMILION, 0.75)
			k.lathe([Vector2(0.142, 0.2), Vector2(0.151, 0.205), Vector2(0.15, 0.245), Vector2(0.115, 0.312), Vector2(0.05, 0.342), Vector2(0, 0.346)], tone, MeshKit.at(Vector3(0, 0, 0.006), V), 1, 1.04, 4, [CREAM], 28)
			k.ball(Vector3(0, 0.346, 0.006), Vector3(0.013, 0.009, 0.013), CREAM, V, 10)
			k.plate([Vector2(-0.115, 0), Vector2(-0.1, 0.07), Vector2(-0.045, 0.112), Vector2(0.045, 0.112), Vector2(0.1, 0.07), Vector2(0.115, 0)], 0.016, tone.darkened(0.12), MeshKit.at(Vector3(0, 0.222, -0.115), Vector3(-108, 0, 0), Vector3(1.05, 1.1, 1)), 4, 0.007, -2.2)
		"sombrero_paja":
			k.lathe([Vector2(0.12, 0.222), Vector2(0.2, 0.212), Vector2(0.275, 0.198), Vector2(0.282, 0.206), Vector2(0.2, 0.226), Vector2(0.146, 0.236), Vector2(0.144, 0.27), Vector2(0.137, 0.325), Vector2(0.09, 0.354), Vector2(0, 0.358)], STRAW, MeshKit.at(Vector3(0, 0, 0.01), Vector3(5, 0, 0)), 1, 1.02, 3, [STRAW, STRAW, STRAW, STRAW, STRAW, cloth.darkened(0.25)], 32)
			for r: float in [0.185, 0.235]:
				k.torus(MeshKit.at(Vector3(0, 0.229 - (r - 0.146) * 0.22, 0.01), Vector3(5, 0, 0)), r, 0.0035, STRAW.darkened(0.16), 1, 1.02, 30)
		"vincha":
			k.torus(MeshKit.at(Vector3(0, 0.215, 0.006), Vector3(7, 0, 0)), 0.1445, 0.0165, VERMILION, 1.0, 1.05, 30)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 0.2, 0.155), Vector3(s * 0.035, 0.17, 0.2), Vector3(s * 0.055, 0.08, 0.215)], [0.012, 0.019, 0.022], VERMILION, 0.35, Vector3.BACK, 8)
			k.ball(Vector3(0, 0.2, 0.158), Vector3(0.02, 0.018, 0.016), VERMILION, V, 10)


# --- body (origin of the chest: waist; neck at y 0.455) ---

const _TRUNK: Array[Vector2] = [Vector2(0, -0.06), Vector2(0.108, -0.055), Vector2(0.105, 0.03), Vector2(0.118, 0.15), Vector2(0.142, 0.28), Vector2(0.134, 0.35), Vector2(0.078, 0.412), Vector2(0.044, 0.43), Vector2(0, 0.43)]


static func _torso(k: MeshKit, top: String, accessory: String, color: Color, skin: Color, bottom: Color) -> void:
	var dark := color.darkened(0.22)
	var light := color.lerp(CREAM, 0.75)
	var trunk := PackedVector2Array(_TRUNK)
	match top:
		"haori":
			var shirt := k.lathe(trunk, CREAM, Transform3D.IDENTITY, 1.0, 0.72, 4, [], 24)
			k.decal(shirt, [Vector2(-0.034, 0.425), Vector2(0.034, 0.425), Vector2(0.0, 0.325)], skin, 0.002)
			k.stroke(shirt, [Vector2(-0.046, 0.42), Vector2(-0.02, 0.36), Vector2(0.03, 0.27)], 0.012, bottom.lightened(0.15), 0.004, 1.0)
			k.stroke(shirt, [Vector2(0.046, 0.42), Vector2(0.02, 0.36), Vector2(0.0, 0.32)], 0.012, bottom.lightened(0.15), 0.004, 1.0)
			k.lathe([Vector2(0.1, 0.0), Vector2(0.116, 0.005), Vector2(0.117, 0.07), Vector2(0.105, 0.075)], dark, Transform3D.IDENTITY, 1, 0.76, 2, [], 24)
			_coat(k, color, light, -0.27, 0.185)
			# Braided tie: a cord from each lapel into a bow with two tassels.
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.062, 0.232, -0.118), Vector3(s * 0.034, 0.214, -0.129), Vector3(0, 0.208, -0.132)], [0.0065, 0.0065, 0.0065], VERMILION, 1.0, Vector3.UP, 7)
				k.tube([Vector3(0, 0.208, -0.134), Vector3(s * 0.026, 0.226, -0.143), Vector3(s * 0.04, 0.208, -0.142), Vector3(s * 0.022, 0.196, -0.14), Vector3(0, 0.206, -0.136)], [0.006, 0.008, 0.008, 0.007, 0.006], VERMILION, 0.8, Vector3.BACK, 7)
				k.tube([Vector3(0, 0.204, -0.134), Vector3(s * 0.012, 0.17, -0.137), Vector3(s * 0.016, 0.125, -0.132)], [0.006, 0.006, 0.012], VERMILION, 0.8, Vector3.BACK, 7)
			k.ball(Vector3(0, 0.207, -0.138), Vector3(0.013, 0.012, 0.01), VERMILION.darkened(0.12), V, 10)
		"campera":
			var body := k.lathe([Vector2(0, -0.075), Vector2(0.115, -0.075), Vector2(0.12, -0.045), Vector2(0.138, -0.01), Vector2(0.144, 0.14), Vector2(0.156, 0.29), Vector2(0.142, 0.372), Vector2(0.08, 0.42), Vector2(0, 0.425)], color, Transform3D.IDENTITY, 1, 0.8, 4, [dark, dark], 26)
			k.shade(0, -0.08, 0.2, Color(0.84, 0.82, 0.93))
			k.stroke(body, [Vector2(0, 0.4), Vector2(0, 0.2), Vector2(0, -0.065)], 0.014, CREAM, 0.004, 1.0)
			for s: float in [-1.0, 1.0]:
				k.stroke(body, [Vector2(s * 0.13, 0.27), Vector2(s * 0.07, 0.262), Vector2(s * 0.012, 0.262)], 0.026, light, 0.003, 1.0)
				k.stroke(body, [Vector2(s * 0.055, 0.1), Vector2(s * 0.085, 0.045)], 0.009, dark, 0.004, 1.0)
			for s: float in [-1.0, 1.0]:
				_crease(k, body, [Vector2(s * 0.13, 0.03), Vector2(s * 0.085, 0.012), Vector2(s * 0.05, 0.016)], color)
				_crease(k, body, [Vector2(s * 0.135, 0.215), Vector2(s * 0.1, 0.18), Vector2(s * 0.08, 0.13)], color)
			k.ball(Vector3(0, 0.33, -0.122), Vector3(0.008, 0.013, 0.007), BRASS, V, 8)
			k.torus(MeshKit.at(Vector3(0, 0.425, 0.004), Vector3(8, 0, 0)), 0.068, 0.026, color, 1.05, 0.98, 22)
			# Hood resting on the shoulders.
			k.tube([Vector3(-0.11, 0.4, 0.03), Vector3(-0.07, 0.375, 0.115), Vector3(0, 0.352, 0.145), Vector3(0.07, 0.375, 0.115), Vector3(0.11, 0.4, 0.03)], [0.022, 0.044, 0.052, 0.044, 0.022], color, 0.8, Vector3.UP, 12)
		"delantal":
			var shirt := k.lathe(trunk, CREAM, Transform3D.IDENTITY, 1.04, 0.76, 4, [], 24)
			k.decal(shirt, [Vector2(-0.03, 0.408), Vector2(0, 0.412), Vector2(0.03, 0.408), Vector2(0.014, 0.375), Vector2(0.0, 0.345), Vector2(-0.014, 0.375)], skin, 0.002)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.075, 0.26, -0.106), Vector3(s * 0.08, 0.34, -0.1), Vector3(s * 0.08, 0.395, -0.055), Vector3(s * 0.078, 0.418, 0.0), Vector3(s * 0.07, 0.385, 0.066), Vector3(s * 0.03, 0.26, 0.113), Vector3(-s * 0.06, 0.09, 0.088)], [0.014, 0.014, 0.014, 0.014, 0.014, 0.014, 0.014], color, 0.5, Vector3.BACK, 8)
			# Bib and skirt of the apron as shells over the shirt.
			_shell(k, color, [Vector2(0.112, 0.02), Vector2(0.121, 0.12), Vector2(0.139, 0.27)], 1.05, 0.8, 50.0, 38.0)
			k.lathe([Vector2(0.105, 0.0), Vector2(0.121, 0.005), Vector2(0.121, 0.045), Vector2(0.108, 0.05)], dark, Transform3D.IDENTITY, 1, 0.82, 2, [], 24)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 0.025, 0.1), Vector3(s * 0.05, 0.045, 0.125), Vector3(s * 0.07, 0.02, 0.118)], [0.01, 0.024, 0.016], dark, 0.5, Vector3.BACK, 8)
		_:
			var body := k.lathe([Vector2(0, -0.1), Vector2(0.16, -0.1), Vector2(0.15, -0.03), Vector2(0.115, 0.035), Vector2(0.126, 0.16), Vector2(0.148, 0.29), Vector2(0.138, 0.368), Vector2(0.075, 0.42), Vector2(0, 0.43)], color, Transform3D.IDENTITY, 1, 0.8, 4, [], 26)
			k.lathe([Vector2(0.105, -0.004), Vector2(0.131, 0.002), Vector2(0.127, 0.036), Vector2(0.108, 0.042)], INK, Transform3D.IDENTITY, 1, 0.81, 2, [], 24)
			k.ball(Vector3(0, 0.019, -0.107), Vector3(0.018, 0.015, 0.008), BRASS, V, 10)
			k.torus(MeshKit.at(Vector3(0, 0.427, 0.004), Vector3(6, 0, 0)), 0.053, 0.017, dark, 1.05, 1, 20)
			k.stroke(body, [Vector2(0, 0.41), Vector2(0, 0.2), Vector2(0, 0.045)], 0.01, dark, 0.003, 1.0)
			for s: float in [-1.0, 1.0]:
				_crease(k, body, [Vector2(s * 0.11, 0.085), Vector2(s * 0.07, 0.06), Vector2(s * 0.03, 0.065)], color)
				_crease(k, body, [Vector2(s * 0.13, 0.22), Vector2(s * 0.1, 0.18), Vector2(s * 0.085, 0.12)], color)
				_crease(k, body, [Vector2(s * 0.07, -0.02), Vector2(s * 0.078, -0.06), Vector2(s * 0.082, -0.095)], color)
			for i in 4:
				k.ball(body.point(Vector2(0.024, 0.355 - i * 0.078), -1.0), Vector3.ONE * 0.0095, BRASS, V, 8)
			for s: float in [-1.0, 1.0]:
				k.plate([Vector2(0, 0), Vector2(s * 0.075, -0.012), Vector2(s * 0.068, -0.055), Vector2(s * 0.016, -0.075)], 0.012, light, MeshKit.at(Vector3(s * 0.006, 0.418, -0.088), Vector3(-34, -s * 16, 0)), 2, 0.004)
			k.stroke(body, [Vector2(-0.095, 0.27), Vector2(-0.05, 0.268)], 0.02, light, 0.004, 1.0)
	match accessory:
		"bufanda":
			k.torus(MeshKit.at(Vector3(0, 0.432, 0.0), Vector3(6, 0, 0)), 0.078, 0.034, VERMILION, 1.1, 1.05, 26, 0.12, 5)
			k.tube([Vector3(-0.05, 0.42, 0.085), Vector3(-0.075, 0.3, 0.16), Vector3(-0.06, 0.14, 0.185), Vector3(-0.09, 0.02, 0.2)], [0.024, 0.036, 0.04, 0.044], VERMILION, 0.3, Vector3.BACK, 10)
			k.tube([Vector3(-0.071, 0.09, 0.19), Vector3(-0.08, 0.055, 0.196)], [0.045, 0.046], CREAM, 0.33, Vector3.BACK, 10, 2)
			k.tube([Vector3(0.045, 0.425, -0.08), Vector3(0.062, 0.34, -0.135), Vector3(0.056, 0.23, -0.15)], [0.024, 0.034, 0.038], VERMILION, 0.32, Vector3.BACK, 10)
		"mochila":
			var pack := Color("b07a4c")
			k.rbox(Vector3(0, 0.22, 0.185), Vector3(0.23, 0.29, 0.14), 0.05, pack, V, Vector2(0.88, 0.9))
			k.rbox(Vector3(0, 0.315, 0.195), Vector3(0.215, 0.12, 0.15), 0.045, pack.lightened(0.14))
			k.rbox(Vector3(0, 0.155, 0.262), Vector3(0.14, 0.11, 0.045), 0.02, pack.darkened(0.12))
			k.ball(Vector3(0, 0.262, 0.275), Vector3(0.015, 0.015, 0.008), BRASS, V, 10)
			k.tube([Vector3(-0.115, 0.385, 0.17), Vector3(0.115, 0.385, 0.17)], [0.036, 0.036], CREAM, 1.0, Vector3.UP, 12, 2)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.085, 0.37, 0.12), Vector3(s * 0.095, 0.41, 0.02), Vector3(s * 0.098, 0.34, -0.105), Vector3(s * 0.108, 0.2, -0.118), Vector3(s * 0.135, 0.1, 0.0), Vector3(s * 0.1, 0.1, 0.13)], [0.016, 0.016, 0.016, 0.016, 0.014, 0.014], pack.darkened(0.2), 0.5, Vector3.BACK, 8)


## Open coat: a flared shell with a gap at the front and a contrasting lapel.
static func _coat(k: MeshKit, color: Color, trim: Color, hem: float, flare: float) -> void:
	_shell(k, color, [Vector2(flare, hem), Vector2(flare * 0.88, hem * 0.45), Vector2(0.133, 0.05), Vector2(0.142, 0.18), Vector2(0.158, 0.3), Vector2(0.148, 0.375), Vector2(0.078, 0.432)], 1.0, 0.8, 152.0, 158.0, true)
	k.shade(0, hem, 0.15, Color(0.8, 0.79, 0.92))
	for s: float in [-1.0, 1.0]:
		# Long soft pleats falling from the waist.
		for fold: Array in [[52.0, 0.0], [82.0, -0.05], [128.0, -0.02]]:
			var a := deg_to_rad(fold[0])
			var drop := PackedVector3Array()
			for q: Array in [[0.129, 0.03 + fold[1]], [flare * 0.885, hem * 0.45], [flare * 0.985, hem + 0.02]]:
				drop.append(Vector3(s * sin(a) * q[0], q[1], -cos(a) * q[0] * 0.8))
			k.tube(drop, [0.002, 0.011, 0.014], color.lerp(INK, 0.16), 0.75, Vector3(s * sin(a), 0, -cos(a)), 7)
		var line := PackedVector3Array()
		for p: Array in [[flare, hem + 0.004, 28.0], [flare * 0.88, hem * 0.45, 27.5], [0.133, 0.05, 26.5], [0.142, 0.18, 25.0], [0.158, 0.3, 23.5], [0.135, 0.385, 24.0], [0.075, 0.44, 48.0], [0.066, 0.446, 120.0]]:
			var a := deg_to_rad(p[2])
			line.append(Vector3(s * sin(a) * p[0], p[1], -cos(a) * p[0] * 0.8 - 0.002))
		k.tube(line, [0.016, 0.016, 0.016, 0.016, 0.017, 0.017, 0.016, 0.015], trim, 0.55, Vector3(s * 0.4, 0, -1).normalized(), 8, 3)


## Curved sheet with thickness. It covers `spread` degrees each side of its centre:
## the back for coats, the front for aprons. Spread goes from `low` at the hem to `high` at the top.
static func _shell(k: MeshKit, color: Color, profile: PackedVector2Array, sx: float, sz: float, low: float, high: float, back := false) -> void:
	var ring := PackedVector2Array()
	var last := profile.size() - 1
	for i in last:
		for s in 3:
			ring.append(profile[i].cubic_interpolate(profile[i + 1], profile[maxi(i - 1, 0)], profile[mini(i + 2, last)], s / 3.0))
	ring.append(profile[last])
	var segs := 20
	var half := 0.006
	# Cross-section loop: outer face, then inner face back again, closing both edges.
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var rows := ring.size()
	for i in range(-1, rows + 1):
		var q := clampi(i, 0, rows - 1)
		var t := (ring[mini(q + 1, rows - 1)] - ring[maxi(q - 1, 0)]).normalized()
		var spread := deg_to_rad(lerpf(low, high, float(q) / (rows - 1)))
		var edge := -1.0 if i < 0 else (1.0 if i == rows else 0.0)
		for j in 2 * segs + 3:
			var outer := j <= segs
			var u := float(j) / segs if outer else (2 * segs + 1.0 - j) / segs
			if j == 2 * segs + 2:
				u = 0.0
				outer = true
			var a := lerpf(-spread, spread, clampf(u, 0.0, 1.0)) + (0.0 if back else PI)
			var out := Vector3(sin(a) / sx * t.y, -t.x, cos(a) / sz * t.y).normalized()
			var side := 1.0 if outer else -1.0
			var p := Vector3(sin(a) * ring[q].x * sx, ring[q].y, cos(a) * ring[q].x * sz)
			pts.append(p + out * half * side * (1.0 if edge == 0.0 else 0.0))
			nrm.append((out * side + Vector3.UP * edge * 2.0).normalized())
	k.grid(pts, nrm, rows + 2, 2 * segs + 3, color, Transform3D.IDENTITY)


## Apron skirt on its own joint so it rides the leading leg.
static func _skirt(k: MeshKit, top: String, color: Color) -> void:
	if top != "delantal":
		return
	var dark := color.darkened(0.22)
	_shell(k, color, [Vector2(0.19, -0.31), Vector2(0.165, -0.15), Vector2(0.12, 0.02)], 1.02, 0.86, 72.0, 80.0)
	k.plate([Vector2(-0.05, 0.03), Vector2(0.05, 0.03), Vector2(0.044, -0.035), Vector2(-0.044, -0.035)], 0.012, dark, MeshKit.at(Vector3(0, -0.09, -0.143), Vector3(-12, 0, 0)), 3, 0.004)


static func _pelvis(k: MeshKit, _top: String, _color: Color, bottom: Color) -> void:
	k.lathe([Vector2(0, -0.115), Vector2(0.07, -0.105), Vector2(0.128, -0.05), Vector2(0.122, 0.01), Vector2(0.106, 0.05), Vector2(0, 0.055)], bottom, Transform3D.IDENTITY, 1.04, 0.8, 4, [], 22)


# --- limbs (built for the right side) ---

static func _upper(k: MeshKit, top: String, color: Color) -> void:
	match top:
		"haori":
			k.lathe([Vector2(0, -0.235), Vector2(0.055, -0.235), Vector2(0.068, -0.2), Vector2(0.058, -0.08), Vector2(0.05, 0.0), Vector2(0.034, 0.034), Vector2(0, 0.046)], color, Transform3D.IDENTITY, 0.9, 1.05, 4, [], 16)
		"campera":
			k.lathe([Vector2(0, -0.235), Vector2(0.045, -0.232), Vector2(0.058, -0.195), Vector2(0.051, -0.16), Vector2(0.059, -0.125), Vector2(0.06, -0.06), Vector2(0.055, 0.0), Vector2(0.034, 0.042), Vector2(0, 0.048)], color, Transform3D.IDENTITY, 1, 1.05, 4, [], 16)
		"delantal":
			k.lathe([Vector2(0, -0.225), Vector2(0.045, -0.222), Vector2(0.052, -0.18), Vector2(0.05, -0.05), Vector2(0.046, 0.0), Vector2(0.03, 0.036), Vector2(0, 0.04)], CREAM, Transform3D.IDENTITY, 1, 1.05, 4, [], 16)
		_:
			k.lathe([Vector2(0, -0.23), Vector2(0.04, -0.227), Vector2(0.046, -0.18), Vector2(0.049, -0.05), Vector2(0.048, 0.0), Vector2(0.032, 0.038), Vector2(0, 0.043)], color, Transform3D.IDENTITY, 1, 1.05, 4, [], 16)


## Painted cloth fold.
static func _crease(k: MeshKit, surf: MeshKit.Surf, line: PackedVector2Array, color: Color, side := -1.0) -> void:
	k.stroke(surf, line, 0.0085, color.lerp(INK, 0.38), 0.0025, 0.1, side)


## Relaxed hand, palm towards the body: solid palm, index apart, three fingers curling together, loose thumb.
static func _hand(k: MeshKit, skin: Color) -> void:
	var tuck := skin.lerp(Color("9c4a3c"), 0.22)
	k.ball(Vector3(0, -0.2, 0), Vector3(0.025, 0.026, 0.029), skin, V, 12)
	k.rbox(Vector3(-0.001, -0.232, 0.002), Vector3(0.036, 0.066, 0.07), 0.017, skin, V, Vector2(0.95, 0.84))
	k.tube([Vector3(0.002, -0.252, -0.024), Vector3(0.001, -0.283, -0.028), Vector3(-0.009, -0.308, -0.026)], [0.0135, 0.0125, 0.0105], skin, 1.0, Vector3.BACK, 9, 3)
	for i in 3:
		var z := 0.0 + i * 0.0172
		k.tube([Vector3(0.002, -0.254, z), Vector3(-0.001, -0.284 + i * 0.004, z * 0.95), Vector3(-0.018, -0.302 + i * 0.007, z * 0.9)], [0.0132, 0.0125, 0.011], skin if i != 1 else skin.lerp(tuck, 0.35), 1.0, Vector3.BACK, 9, 3)
	k.tube([Vector3(-0.006, -0.212, -0.027), Vector3(-0.017, -0.238, -0.046), Vector3(-0.022, -0.264, -0.046)], [0.0155, 0.014, 0.0115], skin, 1.0, Vector3.BACK, 9, 3)


static func _fore(k: MeshKit, top: String, color: Color, skin: Color) -> void:
	var dark := color.darkened(0.22)
	k.lathe([Vector2(0, -0.195), Vector2(0.026, -0.193), Vector2(0.036, -0.09), Vector2(0.036, -0.02), Vector2(0, 0.02)], skin, Transform3D.IDENTITY, 1, 1, 4, [], 14)
	_hand(k, skin)
	match top:
		"haori":
			k.lathe([Vector2(0.03, -0.1), Vector2(0.078, -0.13), Vector2(0.094, -0.13), Vector2(0.09, -0.108), Vector2(0.078, -0.04), Vector2(0.06, 0.02), Vector2(0, 0.045)], color, Transform3D.IDENTITY, 0.72, 1.2, 3, [dark, color.lerp(CREAM, 0.75), color.lerp(CREAM, 0.75)], 20)
		"campera":
			k.lathe([Vector2(0, -0.18), Vector2(0.036, -0.18), Vector2(0.04, -0.155), Vector2(0.057, -0.135), Vector2(0.05, -0.105), Vector2(0.055, -0.075), Vector2(0.049, -0.04), Vector2(0.053, 0.0), Vector2(0.03, 0.03), Vector2(0, 0.036)], color, Transform3D.IDENTITY, 1, 1.04, 4, [dark, dark], 16)
		"delantal":
			k.lathe([Vector2(0.03, -0.035), Vector2(0.05, -0.04), Vector2(0.056, -0.025), Vector2(0.052, 0.0), Vector2(0.034, 0.028), Vector2(0, 0.034)], CREAM, Transform3D.IDENTITY, 1, 1.05, 3, [], 16)
		_:
			k.lathe([Vector2(0, -0.182), Vector2(0.039, -0.182), Vector2(0.041, -0.155), Vector2(0.041, -0.09), Vector2(0.043, 0.0), Vector2(0.03, 0.03), Vector2(0, 0.034)], color, Transform3D.IDENTITY, 1, 1.04, 3, [dark, dark], 16)


static func _thigh(k: MeshKit, bottom: Color) -> void:
	var leg := k.lathe([Vector2(0, -0.39), Vector2(0.04, -0.385), Vector2(0.051, -0.34), Vector2(0.058, -0.24), Vector2(0.069, -0.1), Vector2(0.069, -0.03), Vector2(0.052, 0.015), Vector2(0, 0.04)], bottom, Transform3D.IDENTITY, 1, 1.08, 4, [], 18)
	_crease(k, leg, [Vector2(-0.062, -0.075), Vector2(-0.025, -0.1), Vector2(0.012, -0.098)], bottom)
	_crease(k, leg, [Vector2(-0.058, -0.12), Vector2(-0.03, -0.138), Vector2(-0.008, -0.14)], bottom)
	_crease(k, leg, [Vector2(0.045, -0.29), Vector2(0.015, -0.312), Vector2(-0.018, -0.308)], bottom)
	_crease(k, leg, [Vector2(-0.045, -0.31), Vector2(0.0, -0.335), Vector2(0.035, -0.325)], bottom, 1.0)


static func _shin(k: MeshKit, bottom: Color, shoes: Color, skin: Color) -> void:
	k.lathe([Vector2(0, -0.35), Vector2(0.029, -0.345), Vector2(0.031, -0.26), Vector2(0, -0.25)], skin, MeshKit.at(Vector3(0, 0, 0.008)), 1, 1, 2, [], 12)
	var first := k.verts.size()
	# Tapered leg gathering in soft rolls above the cuff.
	var cuff := bottom.darkened(0.2)
	var leg := k.lathe([Vector2(0, -0.292), Vector2(0.036, -0.294), Vector2(0.044, -0.29), Vector2(0.044, -0.266), Vector2(0.041, -0.262), Vector2(0.048, -0.242), Vector2(0.043, -0.218), Vector2(0.049, -0.19), Vector2(0.056, -0.11), Vector2(0.051, -0.02), Vector2(0.036, 0.03), Vector2(0, 0.04)], bottom, Transform3D.IDENTITY, 1, 1.1, 3, [cuff, cuff, cuff, cuff], 18)
	_crease(k, leg, [Vector2(-0.038, -0.205), Vector2(-0.008, -0.222), Vector2(0.024, -0.214)], bottom)
	_crease(k, leg, [Vector2(0.04, -0.16), Vector2(0.02, -0.182), Vector2(-0.006, -0.188)], bottom)
	_crease(k, leg, [Vector2(-0.044, -0.03), Vector2(-0.014, -0.05), Vector2(0.02, -0.044)], bottom)
	k.shade(first, -0.29, -0.06, Color(0.82, 0.81, 0.92))
	# Trainer: chunky sole, toe cap, collar, tongue and side stripe. Ground is at y -0.42.
	var old := k.base
	k.base = old * MeshKit.at(Vector3(0, -0.42 * -0.2, 0.004), V, Vector3(1.18, 1.2, 1.22))
	k.rbox(Vector3(0, -0.377, -0.022), Vector3(0.094, 0.066, 0.2), 0.03, shoes, V, Vector2(0.76, 0.78))
	k.ball(Vector3(0, -0.354, 0.026), Vector3(0.041, 0.04, 0.05), shoes, V, 14)
	k.ball(Vector3(0, -0.386, -0.096), Vector3(0.044, 0.027, 0.036), CREAM, V, 14)
	k.rbox(Vector3(0, -0.4075, -0.026), Vector3(0.103, 0.025, 0.226), 0.009, CREAM)
	k.rbox(Vector3(0, -0.401, 0.07), Vector3(0.09, 0.03, 0.05), 0.01, shoes.darkened(0.25))
	k.torus(MeshKit.at(Vector3(0, -0.326, 0.02), Vector3(-10, 0, 0)), 0.034, 0.0095, shoes.darkened(0.2), 1.0, 1.15, 16)
	k.plate([Vector2(-0.02, 0), Vector2(0.02, 0), Vector2(0.018, 0.045), Vector2(-0.018, 0.045)], 0.012, CREAM, MeshKit.at(Vector3(0, -0.348, -0.048), Vector3(24, 0, 0)), 2, 0.004)
	for i in 3:
		k.tube([Vector3(-0.026, -0.336 - i * 0.009, -0.045 - i * 0.017), Vector3(0.026, -0.336 - i * 0.009, -0.045 - i * 0.017)], [0.005, 0.005], WHITE, 1.0, Vector3.UP, 6, 1)
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.042, -0.362, 0.02), Vector3(s * 0.0465, -0.382, -0.012), Vector3(s * 0.045, -0.376, -0.045)], [0.004, 0.009, 0.003], CREAM, 0.4, Vector3.RIGHT, 6, 3)
	k.base = old
