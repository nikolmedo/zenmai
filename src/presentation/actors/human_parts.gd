class_name HumanParts
extends RefCounted
## Meshes for people, cached by the options and colours that shape each part.

const INK := Color("2b2430")
const CREAM := Color("f8edd6")
const WHITE := Color("fdfaf4")
const BRASS := Color("d9a650")
const STRAW := Color("ecc877")
const VERMILION := Color("e2543b")
const V := Vector3.ZERO
## Head outline from chin to crown: radius and height above the neck pivot.
const SKULL: Array[Vector2] = [Vector2(0, 0.006), Vector2(0.036, 0.01), Vector2(0.079, 0.046), Vector2(0.112, 0.1), Vector2(0.125, 0.165), Vector2(0.116, 0.235), Vector2(0.07, 0.285), Vector2(0, 0.3)]

static var _cache := {}
static var _lock := Mutex.new() ## meshes are also built ahead of time on worker threads


static func meshes(look: Dictionary) -> Dictionary:
	var out := {}
	var seated: bool = look.get("seated", false) # long coats end at the seat
	var legs: String = "short" if seated and look.bottom == "pollera" else look.bottom # cloth all the way under the skirt
	var skin := Color(look.skin)
	var top := Color(look.top_color)
	var bottom := Color(look.bottom_color)
	var shoes := Color(look.shoes_color)
	var hair := Color(look.hair_color)
	out.head = _once("head|%s|%s|%s|%s" % [skin, hair, look.accessory == "anteojos", look.hair == "rapado"], func(k: MeshKit) -> void: _face(k, skin, hair, look.accessory == "anteojos"))
	out.hair = _once("hair|%s|%s|%s|%s" % [look.hair, look.hat, hair, top], func(k: MeshKit) -> void: _hair(k, look.hair, look.hat, hair, top))
	out.torso = _once("torso|%s|%s|%s|%s|%s|%s" % [look.top, look.accessory, top, skin, bottom, seated], func(k: MeshKit) -> void: _torso(k, look.top, look.accessory, top, skin, bottom, seated))
	out.pelvis = _once("pelvis|%s|%s|%s" % [look.top, top, bottom], func(k: MeshKit) -> void: _pelvis(k, look.top, top, bottom))
	out.skirt = _once("skirt|%s|%s|%s|%s" % [look.top == "delantal", top, look.bottom == "pollera", bottom], func(k: MeshKit) -> void: _skirt(k, look.top, top, look.bottom, bottom))
	for side: String in ["r", "l"]:
		var left := side == "l"
		out["upper_" + side] = _once("upper|%s|%s|%s|%s" % [side, look.top, top, skin], func(k: MeshKit) -> void: _upper(k, look.top, top, skin), left)
		out["fore_" + side] = _once("fore|%s|%s|%s|%s" % [side, look.top, top, skin], func(k: MeshKit) -> void: _fore(k, look.top, top, skin), left)
		out["thigh_" + side] = _once("thigh|%s|%s|%s|%s" % [side, bottom, legs, skin], func(k: MeshKit) -> void: _thigh(k, bottom, legs, skin), left)
		out["shin_" + side] = _once("shin|%s|%s|%s|%s|%s" % [side, bottom, shoes, skin, look.bottom == "pantalon"], func(k: MeshKit) -> void: _shin(k, bottom, shoes, skin, look.bottom == "pantalon"), left)
	return out


static func shadow_ball() -> ArrayMesh:
	return _once("shadow", func(k: MeshKit) -> void: k.ball(Vector3(0, 0.19, 0.045), Vector3(0.11, 0.12, 0.1), WHITE, V, 10))


static func _once(key: String, make: Callable, left := false) -> ArrayMesh:
	_lock.lock()
	var known: ArrayMesh = _cache.get(key)
	_lock.unlock()
	if known:
		return known
	var k := MeshKit.mirrored() if left else MeshKit.new()
	make.call(k)
	var mesh := k.to_mesh()
	_lock.lock()
	_cache[key] = mesh
	_lock.unlock()
	return mesh


# --- head (origin: top of the neck) ---

## Chin forward, nape tucked in.
static func _lean(p: Vector3) -> Vector3:
	var low := clampf((0.15 - p.y) / 0.15, 0.0, 1.0)
	return Vector3(p.x, p.y, p.z - 0.03 * low * low)


static func _face(k: MeshKit, skin: Color, hair: Color, glasses: bool) -> void:
	# Darker skin needs lighter lips and deeper lines to stay readable.
	# Eye colour is part of the person: it comes from skin and hair.
	var iris: Color = [Color("8a5a3a"), Color("3f7f8f"), Color("5a7a45"), Color("7a4a5c"), Color("50609a")][absi((skin.to_html() + hair.to_html()).hash()) % 5]
	var deep := skin.get_luminance() < 0.45
	var line_tone := skin.darkened(0.62) if deep else skin.lerp(Color("a8483c"), 0.45)
	var blush := skin.lerp(Color("f0705c"), 0.38)
	k.lathe([Vector2(0, -0.06), Vector2(0.041, -0.07), Vector2(0.034, 0.0), Vector2(0.036, 0.05), Vector2(0, 0.05)], skin, MeshKit.at(Vector3(0, 0, 0.012)), 1, 1, 2, [], 14)
	var first := k.verts.size()
	var face := k.lathe(PackedVector2Array(SKULL), skin, Transform3D.IDENTITY, 1.0, 1.04, 5, [], 28, _lean)
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.126, 0.135, 0.012), Vector3(0.017, 0.031, 0.024), skin, Vector3(0, s * -18, 0), 12)
		var c := Vector2(s * 0.052, 0.128)
		# Eye: white, iris, pupil, light, then a thick upper lash.
		k.decal(face, MeshKit.oval(c, 0.0255, 0.031), WHITE, 0.0015)
		k.decal(face, MeshKit.oval(c + Vector2(-s * 0.002, -0.002), 0.0185, 0.0265), iris, 0.0025, iris.darkened(0.55))
		# Light pooling in the lower iris.
		k.decal(face, MeshKit.oval(c + Vector2(-s * 0.002, -0.0155), 0.011, 0.008, 0, 12), iris.lightened(0.38), 0.003)
		k.decal(face, MeshKit.oval(c + Vector2(-s * 0.002, 0.003), 0.0092, 0.0145), INK, 0.0035)
		k.decal(face, MeshKit.oval(c + Vector2(0.0065, 0.013), 0.0072, 0.0085, 0, 12), WHITE, 0.0045)
		k.decal(face, MeshKit.oval(c + Vector2(-0.006, -0.013), 0.0035, 0.004, 0, 10), WHITE, 0.0045)
		k.stroke(face, [c + Vector2(-s * 0.028, 0.014), c + Vector2(-s * 0.013, 0.03), c + Vector2(s * 0.011, 0.031), c + Vector2(s * 0.029, 0.015), c + Vector2(s * 0.035, 0.005)], 0.0105, INK, 0.0045, 0.35)
		k.stroke(face, [c + Vector2(-s * 0.02, 0.049), c + Vector2(s * 0.006, 0.055), c + Vector2(s * 0.03, 0.045)], 0.0095, INK if deep else hair.darkened(0.3), 0.004, 0.35)
		k.decal(face, MeshKit.oval(Vector2(s * 0.072, 0.083), 0.016, 0.0085, 0, 14), blush, 0.0015)
		if glasses:
			k.torus(MeshKit.at(Vector3(s * 0.052, 0.127, -0.137), Vector3(90, -s * 16, 0)), 0.036, 0.0022, INK, 1.0, 0.95, 24)
			k.tube([Vector3(s * 0.087, 0.132, -0.125), Vector3(s * 0.123, 0.134, -0.06), Vector3(s * 0.13, 0.138, 0.01)], [0.002, 0.002, 0.002], INK, 1.0, Vector3.UP, 6)
	if glasses:
		k.tube([Vector3(-0.018, 0.13, -0.145), Vector3(0, 0.135, -0.149), Vector3(0.018, 0.13, -0.145)], [0.002, 0.002, 0.002], INK, 1.0, Vector3.UP, 6)
	k.stroke(face, [Vector2(0.004, 0.098), Vector2(0.008, 0.087), Vector2(-0.003, 0.084)], 0.006, line_tone, 0.002, 0.3)
	k.stroke(face, [Vector2(-0.021, 0.056), Vector2(-0.009, 0.0505), Vector2(0.009, 0.0505), Vector2(0.021, 0.056)], 0.0085, Color("e08a78") if deep else Color("8c3b3a"), 0.003, 0.3)
	k.soften(first, Vector3(-0.12, 0.42, -0.9), 0.93)


# --- hair and hats ---

static func _hair(k: MeshKit, style: String, hat: String, color: Color, cloth: Color) -> void:
	var dark := color.darkened(0.13)
	var covered := hat in ["gorra", "sombrero_paja"]
	if style == "rapado":
		_cap(k, 1.04, color)
		_hat(k, hat, cloth)
		return
	_cap(k, 1.03, dark)
	_fringe(k, style, color, 0.1 if covered else 0.0)
	var crown := 98.0 if not covered else 38.0
	match style:
		"corto", "puntas":
			var wild := style == "puntas"
			# Under layer peeking out at the nape, then five broad locks falling from the crown.
			for i in 4:
				_sweep(k, -57 + i * 38, 22, -36, 0.05, 0.05 if wild else 0.045, 0.02, dark)
			for i in 5:
				_sweep(k, -76 + i * 38, crown, -6 - 8 * (1 - absi(i - 2)), 0.062, 0.085 if i % 2 == 0 else 0.066, 0.045 if wild else 0.022, color, 9.0 if i < 2 else -6.0)
			for s: float in [-1.0, 1.0]:
				_sweep(k, s * 112, crown, 2, 0.052, 0.075, 0.03 if wild else 0.014, color, s * 7)
			if not covered:
				if wild:
					for spike: Array in [[0, 0.1, 0.0], [-58, 0.12, -0.02], [58, 0.12, -0.02], [-122, 0.13, 0.0], [122, 0.13, 0.0], [180, 0.11, 0.01]]:
						var a := deg_to_rad(spike[0])
						var out := Vector3(sin(a), 0, -cos(a))
						k.lock([Vector3(0, 0.25, 0.012) + out * 0.04, Vector3(0, 0.318, 0.014) + out * 0.085, Vector3(0.012, 0.372 + spike[2], 0.03) + out * (0.055 + float(spike[1]))], [0.05, 0.052, 0.0], color, 0.62, Vector3.UP, 9, 5, Vector2(0.3, 0.318))
				else:
					# Loose volume on top, swept to one side from the whorl.
					for lift: Array in [[150, 0.105, 0.05], [205, 0.11, 0.054], [95, 0.1, 0.046], [-100, 0.1, 0.046]]:
						var a := deg_to_rad(lift[0])
						var out := Vector3(sin(a), 0, cos(a))
						k.lock([Vector3(0.012, 0.296, 0.04), Vector3(0, 0.325, 0.02) + out * 0.045, Vector3(0, 0.262, 0.01) + out * 0.137, Vector3(0, 0.222, 0.01) + out * 0.152], [0.022, lift[2], 0.04, 0.0], color, 0.45, Vector3.UP, 9, 4)
					k.lock([Vector3(0.0, 0.3, 0.045), Vector3(0.012, 0.345, 0.05), Vector3(0.05, 0.362, 0.03)], [0.016, 0.015, 0.0], color, 0.6, Vector3.RIGHT, 7)
			if wild:
				for s: float in [-1.0, 1.0]:
					k.lock([Vector3(s * 0.1, 0.2, 0.04), Vector3(s * 0.155, 0.17, 0.07), Vector3(s * 0.195, 0.15, 0.115)], [0.036, 0.036, 0.0], color, 0.6, Vector3.UP, 8)
		"melena":
			for i in 4:
				_sweep(k, -66 + i * 44, -12, -38, 0.05, 0.2, -0.02, dark)
			for i in 7:
				_sweep(k, -108 + i * 36, crown, -8, 0.058, 0.235 - 0.03 * absf(i - 3.0) * 0.6 + 0.02 * (i % 2), 0.012, color, 4.0 * (3 - i))
		"coleta":
			for i in 7:
				# Combed back towards the tie.
				var a := deg_to_rad(-120 + i * 40)
				var out := Vector3(sin(a), 0, cos(a))
				k.lock([Vector3(0, 0.165, 0.008) + out * 0.135 + Vector3(0, 0.02 - 0.07 * maxf(cos(a), 0.0), 0), Vector3(0, 0.215, 0.05) + out * 0.105, Vector3(0, 0.24, 0.15)], [0.02, 0.052, 0.022], color, 0.4, out, 8)
			k.ball(Vector3(0, 0.24, 0.158), Vector3(0.034, 0.034, 0.026), VERMILION, V, 12)
			for i in 3:
				var x := (i - 1) * 0.03
				k.lock([Vector3(0, 0.245, 0.155), Vector3(x, 0.272, 0.225), Vector3(x * 1.7, 0.16, 0.272), Vector3(x * 1.9, 0.0, 0.25), Vector3(x * 1.1, -0.13 - 0.03 * (i % 2), 0.285)], [0.02, 0.048, 0.056, 0.044, 0.0], color if i != 1 else dark, 0.6, Vector3.BACK, 9, 4, Vector2(0.17, 0.205))
			_nape(k, dark)
		"rodete":
			for i in 5:
				_sweep(k, -90 + i * 45, crown, -12, 0.058, 0.04, -0.012, color)
			var bun := Vector3(0, 0.325, 0.085) if not covered else Vector3(0, 0.15, 0.175)
			k.ball(bun, Vector3(0.066, 0.058, 0.064), color, V, 16)
			k.lock([bun + Vector3(-0.045, -0.02, 0.03), bun + Vector3(-0.01, 0.045, 0.045), bun + Vector3(0.052, 0.015, 0.02)], [0.012, 0.03, 0.0], color, 0.5, Vector3.UP, 7, 4, Vector2(0.345, 0.36))
			k.torus(MeshKit.at(bun - Vector3(0, 0.03, 0.014), Vector3(24, 0, 0)), 0.05, 0.015, VERMILION)
			k.tube([bun + Vector3(-0.1, 0.035, 0.0), bun + Vector3(0.1, -0.005, 0.0)], [0.0065, 0.0065], BRASS, 1.0, Vector3.UP, 7, 2)
			k.ball(bun + Vector3(-0.108, 0.036, 0), Vector3.ONE * 0.014, VERMILION, V, 10)
			_nape(k, dark)
	_hat(k, hat, cloth)


## Broad lock that follows the skull from elevation `from` to `to` at `azimuth` (0 is the nape), then drops `fall`
## metres and flicks outwards by `flick`.
static func _sweep(k: MeshKit, azimuth: float, from: float, to: float, width: float, fall: float, flick: float, color: Color, twist := 0.0) -> void:
	var line := PackedVector3Array()
	var c := Vector3(0, 0.165, 0.008)
	for i in 4:
		var t := i / 3.0
		var a := deg_to_rad(azimuth + twist * (t - 0.6) * 2.0)
		var el := deg_to_rad(lerpf(from, to, t))
		line.append(c + Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el)) * Vector3(0.138, 0.148, 0.142))
	var az := deg_to_rad(azimuth + twist)
	var out := Vector3(sin(az), 0, cos(az))
	if fall > 0.12:
		line.append(line[3] + Vector3(0, -fall * 0.55, 0) + out * 0.012)
		line.append(line[3] + Vector3(0, -fall, 0) + out * (0.012 + flick))
		k.lock(line, [width * 0.35, width * 0.8, width, width, width * 0.8, 0.0], color, 0.34, out, 9, 3)
	else:
		line.append(line[3] + Vector3(0, -fall, 0) + out * flick)
		k.lock(line, [width * 0.35, width * 0.85, width, width * 0.86, 0.0], color, 0.34, Vector3(out.x, 0.6, out.z).normalized(), 9, 3)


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
				var front := smoothstep(0.58, 0.96, -cos(a))
				var side := smoothstep(0.55, 1.0, absf(sin(a)))
				# The temple edge stays at brow height, clear of the eyes.
				var low := lerpf(lerpf(lerpf(-0.75, -0.42, side), 0.12, smoothstep(0.12, 0.45, -cos(a))), 0.5, front)
				var step := i if shell == 0 else rows - i
				var el := lerpf(PI / 2, low, float(step) / rows)
				var d := Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el))
				var r := Vector3(0.129, 0.138, 0.134) * (grow + 0.075 * smoothstep(-0.35, 0.35, -cos(a) * cos(el)) if shell == 0 else 0.96)
				pts.append(c + d * r)
				nrm.append(d if shell == 0 or i > 0 else (d * 0.4 + Vector3.DOWN).normalized())
	k.grid(pts.slice(0, (rows + 1) * (segs + 1)), nrm.slice(0, (rows + 1) * (segs + 1)), rows + 1, segs + 1, color, Transform3D.IDENTITY)
	# Rolled hairline hides the open rim.
	var rim := PackedVector3Array()
	var size := PackedFloat32Array()
	for j in segs:
		rim.append(pts[rows * (segs + 1) + j] * Vector3(0.985, 1, 0.985))
		size.append(0.005)
	rim.append(rim[0])
	size.append(size[0])
	k.tube(rim, size, color, 1.0, Vector3.UP, 6, 1)


static func _fringe(k: MeshKit, style: String, color: Color, sink: float) -> void:
	var dark := color.darkened(0.06)
	# x of the root, x of the tip, height of the tip, width. Few uneven locks, swept to one side.
	var locks: Array = [[0.0, -0.1, 0.15, 0.042], [0.02, -0.058, 0.184, 0.04], [0.03, -0.004, 0.158, 0.052], [0.04, 0.05, 0.19, 0.036], [0.045, 0.098, 0.16, 0.046]]
	if style in ["coleta", "rodete"]:
		locks = [[0.03, -0.1, 0.17], [0.03, -0.062, 0.198], [0.035, 0.07, 0.196], [0.035, 0.1, 0.168]]
	elif style == "melena":
		locks = [[-0.05, -0.096, 0.15, 0.044], [-0.03, -0.05, 0.172, 0.044], [0.0, 0.004, 0.165, 0.05], [0.03, 0.056, 0.176, 0.04], [0.05, 0.098, 0.15, 0.044]]
	for i in locks.size():
		var l: Array = locks[i]
		var z := -sqrt(maxf(0.0205 - float(l[1]) * float(l[1]), 0.002))
		k.lock([Vector3(l[0], 0.3 - sink, -0.04 - sink * 0.6), Vector3(lerpf(l[0], l[1], 0.6), 0.262 - sink * 0.6, z * (0.95 - sink) - 0.006), Vector3(l[1], l[2], z - 0.004)], [0.03, l[3] if l.size() > 3 else 0.041, 0.0], color if i % 2 == 0 else dark, 0.36, Vector3(0, 0.5, -1).normalized(), 9)
	if style in ["coleta", "rodete"]:
		# Broad locks combed back over the temples, so no scalp shows from any side.
		for s: float in [-1.0, 1.0]:
			k.lock([Vector3(s * 0.02, 0.302 - sink, -0.05 - sink * 0.4), Vector3(s * 0.09, 0.27 - sink * 0.6, -0.052), Vector3(s * 0.134, 0.205, -0.012), Vector3(s * 0.128, 0.16, 0.06)], [0.03, 0.05, 0.05, 0.02], color, 0.32, Vector3(s, 0.6, -0.4).normalized(), 9)
	for s: float in [-1.0, 1.0]:
		var drop: float = {"melena": -0.02, "coleta": 0.03, "rodete": 0.02}.get(style, 0.085)
		k.lock([Vector3(s * 0.1, 0.25, -0.05), Vector3(s * 0.137, 0.175, -0.055), Vector3(s * 0.128, drop, -0.06)], [0.026, 0.026, 0.0], color, 0.5, Vector3.RIGHT, 8)


static func _nape(k: MeshKit, color: Color) -> void:
	for i in 5:
		var a := deg_to_rad(-60 + i * 30)
		var out := Vector3(sin(a), 0, cos(a))
		k.lock([out * 0.11 + Vector3(0, 0.15, 0.01), out * 0.132 + Vector3(0, 0.08, 0.012), out * 0.1 + Vector3(0, 0.02, 0.012)], [0.03, 0.032, 0.0], color, 0.5, out, 8)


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


static func _torso(k: MeshKit, top: String, accessory: String, color: Color, skin: Color, bottom: Color, seated := false) -> void:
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
			_coat(k, color, light, -0.11 if seated else -0.27, 0.165 if seated else 0.185)
			# Braided tie: a cord from each lapel into a bow with two tassels.
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.062, 0.232, -0.118), Vector3(s * 0.034, 0.214, -0.129), Vector3(0, 0.208, -0.132)], [0.0065, 0.0065, 0.0065], VERMILION, 1.0, Vector3.UP, 7)
				k.tube([Vector3(0, 0.208, -0.134), Vector3(s * 0.026, 0.226, -0.143), Vector3(s * 0.04, 0.208, -0.142), Vector3(s * 0.022, 0.196, -0.14), Vector3(0, 0.206, -0.136)], [0.006, 0.008, 0.008, 0.007, 0.006], VERMILION, 0.8, Vector3.BACK, 7)
				k.tube([Vector3(0, 0.204, -0.134), Vector3(s * 0.012, 0.17, -0.137), Vector3(s * 0.016, 0.125, -0.132)], [0.006, 0.006, 0.012], VERMILION, 0.8, Vector3.BACK, 7)
			k.ball(Vector3(0, 0.207, -0.138), Vector3(0.013, 0.012, 0.01), VERMILION.darkened(0.12), V, 10)
		"campera":
			# Colour blocks: ribbed hem, body, pale stripe and dark yoke.
			var yoke := color.darkened(0.42)
			var body := k.lathe([Vector2(0, -0.075), Vector2(0.115, -0.075), Vector2(0.12, -0.045), Vector2(0.138, -0.01), Vector2(0.143, 0.14), Vector2(0.153, 0.255), Vector2(0.154, 0.284), Vector2(0.142, 0.366), Vector2(0.08, 0.42), Vector2(0, 0.425)], color, Transform3D.IDENTITY, 1, 0.8, 4, [yoke, yoke, color, color, color, light, yoke, yoke, yoke], 26)
			k.stroke(body, [Vector2(0, 0.4), Vector2(0, 0.2), Vector2(0, -0.065)], 0.014, CREAM, 0.004, 1.0)
			# Hexagonal crest across the back.
			for ring: Array in [[0.058, light], [0.044, color], [0.03, VERMILION]]:
				k.decal(body, MeshKit.oval(Vector2(0, 0.165), ring[0], ring[0], 30, 6), ring[1], 0.0065 - ring[0] * 0.07, Color.TRANSPARENT, 1.0)
			for s: float in [-1.0, 1.0]:
				k.stroke(body, [Vector2(s * 0.055, 0.1), Vector2(s * 0.085, 0.045)], 0.009, yoke, 0.004, 1.0)
				_crease(k, body, [Vector2(s * 0.12, 0.05), Vector2(s * 0.07, 0.015), Vector2(s * 0.02, 0.02)], color, 1.0)
				_crease(k, body, [Vector2(s * 0.135, 0.22), Vector2(s * 0.095, 0.16), Vector2(s * 0.085, 0.09)], color, 1.0)
			for s: float in [-1.0, 1.0]:
				_crease(k, body, [Vector2(s * 0.13, 0.03), Vector2(s * 0.085, 0.012), Vector2(s * 0.05, 0.016)], color)
				_crease(k, body, [Vector2(s * 0.135, 0.215), Vector2(s * 0.1, 0.18), Vector2(s * 0.08, 0.13)], color)
			k.ball(Vector3(0, 0.33, -0.122), Vector3(0.008, 0.013, 0.007), BRASS, V, 8)
			k.torus(MeshKit.at(Vector3(0, 0.425, 0.004), Vector3(8, 0, 0)), 0.068, 0.026, color, 1.05, 0.98, 22)
			# Hood resting on the shoulders.
			k.tube([Vector3(-0.11, 0.4, 0.03), Vector3(-0.07, 0.375, 0.115), Vector3(0, 0.352, 0.145), Vector3(0.07, 0.375, 0.115), Vector3(0.11, 0.4, 0.03)], [0.022, 0.044, 0.052, 0.044, 0.022], color, 0.8, Vector3.UP, 12)
		"remera":
			# Loose tee with a contrast collar, chest block and rolled hem.
			var tee := k.lathe([Vector2(0, -0.085), Vector2(0.15, -0.085), Vector2(0.152, -0.06), Vector2(0.137, 0.03), Vector2(0.13, 0.15), Vector2(0.135, 0.19), Vector2(0.148, 0.29), Vector2(0.137, 0.36), Vector2(0.078, 0.412), Vector2(0.046, 0.428), Vector2(0, 0.428)], CREAM, Transform3D.IDENTITY, 1, 0.78, 4, [color, color, CREAM, CREAM, color, color, color, color, light, light], 24)
			for side: float in [-1.0, 1.0]:
				_crease(k, tee, [Vector2(0.1, 0.0), Vector2(0.05, -0.02), Vector2(0.0, -0.01)], CREAM, side)
				_crease(k, tee, [Vector2(-0.115, 0.1), Vector2(-0.08, 0.06), Vector2(-0.07, 0.01)], CREAM, side)
		"saco":
			# Open blazer over a shirt and tie.
			var shirt := k.lathe(trunk, WHITE, Transform3D.IDENTITY, 1.0, 0.74, 4, [], 24)
			k.stroke(shirt, [Vector2(0, 0.4), Vector2(0, 0.25), Vector2(0, 0.06)], 0.034, VERMILION.darkened(0.15), 0.004, 0.5)
			_shell(k, color, [Vector2(0.15, -0.13), Vector2(0.138, -0.04), Vector2(0.125, 0.06), Vector2(0.138, 0.18), Vector2(0.155, 0.3), Vector2(0.144, 0.372), Vector2(0.078, 0.43)], 1.0, 0.8, 172.0, 152.0, true)
			for s: float in [-1.0, 1.0]:
				k.plate([Vector2(0, 0), Vector2(s * 0.05, 0.0), Vector2(s * 0.064, -0.09), Vector2(s * 0.04, -0.105), Vector2(-s * 0.004, -0.27)], 0.014, dark, MeshKit.at(Vector3(s * 0.022, 0.41, -0.1), Vector3(-9, -s * 14, 0)), 2, 0.004)
			k.ball(Vector3(0.018, 0.075, -0.106), Vector3(0.01, 0.01, 0.006), BRASS, V, 8)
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
			# Canvas pack: tan body, teal lid, straps with buckles, pockets, bedroll, flask and a hexagonal charm.
			var pack := Color("cf9152")
			var lid := Color("2c7f88")
			k.rbox(Vector3(0, 0.2, 0.18), Vector3(0.22, 0.28, 0.13), 0.042, pack, V, Vector2(0.9, 0.92))
			k.rbox(Vector3(0, 0.318, 0.186), Vector3(0.216, 0.1, 0.15), 0.036, lid)
			k.rbox(Vector3(0, 0.272, 0.254), Vector3(0.19, 0.07, 0.022), 0.01, lid.darkened(0.12))
			k.rbox(Vector3(0, 0.135, 0.252), Vector3(0.15, 0.11, 0.04), 0.016, pack.darkened(0.16))
			k.rbox(Vector3(0, 0.178, 0.262), Vector3(0.156, 0.032, 0.036), 0.012, pack.lightened(0.18))
			k.rbox(Vector3(-0.12, 0.135, 0.18), Vector3(0.04, 0.12, 0.09), 0.016, pack.darkened(0.16))
			k.lathe([Vector2(0, 0.08), Vector2(0.027, 0.08), Vector2(0.027, 0.19), Vector2(0.014, 0.206), Vector2(0.014, 0.216), Vector2(0.018, 0.216), Vector2(0.018, 0.236), Vector2(0, 0.236)], Color("dfe8ee"), MeshKit.at(Vector3(0.128, 0.0, 0.18)), 1, 1, 1, [WHITE, VERMILION, WHITE, WHITE, INK, INK, INK], 14)
			k.tube([Vector3(-0.112, 0.392, 0.17), Vector3(0.112, 0.392, 0.17)], [0.034, 0.034], CREAM, 1.0, Vector3.UP, 12, 2)
			k.torus(MeshKit.at(Vector3(0, 0.38, 0.105), Vector3(90, 0, 0)), 0.024, 0.006, pack.darkened(0.35), 1.0, 1.0, 12)
			for s: float in [-1.0, 1.0]:
				k.rbox(Vector3(s * 0.06, 0.29, 0.262), Vector3(0.02, 0.19, 0.012), 0.004, pack.darkened(0.42))
				k.rbox(Vector3(s * 0.06, 0.235, 0.27), Vector3(0.03, 0.022, 0.012), 0.004, BRASS)
				k.torus(MeshKit.at(Vector3(s * 0.075, 0.392, 0.17), Vector3(0, 0, 90)), 0.034, 0.005, pack.darkened(0.42), 1.0, 1.0, 12)
			k.plate(MeshKit.oval(Vector2.ZERO, 0.021, 0.021, 0, 6), 0.012, VERMILION, MeshKit.at(Vector3(0.0, 0.132, 0.276)), 1, 0.003)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.085, 0.37, 0.12), Vector3(s * 0.095, 0.41, 0.02), Vector3(s * 0.098, 0.34, -0.105), Vector3(s * 0.108, 0.2, -0.118), Vector3(s * 0.135, 0.1, 0.0), Vector3(s * 0.1, 0.1, 0.13)], [0.016, 0.016, 0.016, 0.016, 0.014, 0.014], pack.darkened(0.42), 0.5, Vector3.BACK, 8)


## Open coat: a flared shell with a gap at the front and a contrasting lapel.
static func _coat(k: MeshKit, color: Color, trim: Color, hem: float, flare: float) -> void:
	_shell(k, color, [Vector2(flare, hem), Vector2(flare * 0.88, hem * 0.45), Vector2(0.133, 0.05), Vector2(0.142, 0.18), Vector2(0.158, 0.3), Vector2(0.148, 0.375), Vector2(0.078, 0.432)], 1.0, 0.8, 152.0, 158.0, true)
	for s: float in [-1.0, 1.0]:
		# Long soft pleats falling from the waist.
		for fold: Array in [[52.0, 0.0], [82.0, -0.05], [128.0, -0.02]]:
			var a := deg_to_rad(fold[0])
			var drop := PackedVector3Array()
			for q: Array in [[0.129, 0.03 + fold[1]], [flare * 0.885, hem * 0.45], [flare * 0.985, hem + 0.02]]:
				drop.append(Vector3(s * sin(a) * q[0], q[1], -cos(a) * q[0] * 0.8))
			k.tube(drop, [0.002, 0.011, 0.014], color.darkened(0.22), 0.75, Vector3(s * sin(a), 0, -cos(a)), 7)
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
static func _skirt(k: MeshKit, top: String, color: Color, kind: String, bottom: Color) -> void:
	if kind == "pollera":
		# Pleated skirt: alternating tones with a pale hem line.
		var cloth := k.lathe([Vector2(0.2, -0.262), Vector2(0.232, -0.268), Vector2(0.228, -0.245), Vector2(0.225, -0.235), Vector2(0.176, -0.11), Vector2(0.126, 0.0), Vector2(0.11, 0.03), Vector2(0, 0.03)], bottom, Transform3D.IDENTITY, 1.0, 0.86, 2, [bottom, bottom, bottom.lerp(CREAM, 0.7)], 24)
		for side: float in [-1.0, 1.0]:
			for i in 5:
				var x := (i - 2) * 0.055
				k.stroke(cloth, [Vector2(x * 0.72, -0.03), Vector2(x * 1.05, -0.13), Vector2(x * 1.35, -0.232)], 0.014, bottom.darkened(0.3), 0.003, 0.2, side)
	if top != "delantal":
		return
	var dark := color.darkened(0.22)
	_shell(k, color, [Vector2(0.19, -0.31), Vector2(0.165, -0.15), Vector2(0.12, 0.02)], 1.02, 0.86, 72.0, 80.0)
	k.plate([Vector2(-0.05, 0.03), Vector2(0.05, 0.03), Vector2(0.044, -0.035), Vector2(-0.044, -0.035)], 0.012, dark, MeshKit.at(Vector3(0, -0.09, -0.143), Vector3(-12, 0, 0)), 3, 0.004)


static func _pelvis(k: MeshKit, _top: String, _color: Color, bottom: Color) -> void:
	k.lathe([Vector2(0, -0.115), Vector2(0.07, -0.105), Vector2(0.128, -0.05), Vector2(0.122, 0.01), Vector2(0.106, 0.05), Vector2(0, 0.055)], bottom, Transform3D.IDENTITY, 1.04, 0.8, 4, [], 22)


# --- limbs (built for the right side) ---

static func _upper(k: MeshKit, top: String, color: Color, skin: Color) -> void:
	match top:
		"haori":
			k.lathe([Vector2(0, -0.235), Vector2(0.055, -0.235), Vector2(0.068, -0.2), Vector2(0.058, -0.08), Vector2(0.05, 0.0), Vector2(0.034, 0.034), Vector2(0, 0.046)], color, Transform3D.IDENTITY, 0.9, 1.05, 4, [], 16)
		"campera":
			k.lathe([Vector2(0, -0.235), Vector2(0.045, -0.232), Vector2(0.058, -0.195), Vector2(0.051, -0.16), Vector2(0.059, -0.125), Vector2(0.059, -0.07), Vector2(0.058, -0.045), Vector2(0.053, 0.0), Vector2(0.034, 0.038), Vector2(0, 0.044)], color, Transform3D.IDENTITY, 1, 1.05, 4, [color, color, color, color, color, color.lerp(CREAM, 0.75), color.darkened(0.42), color.darkened(0.42), color.darkened(0.42)], 16)
		"remera":
			k.lathe([Vector2(0, -0.24), Vector2(0.03, -0.235), Vector2(0.034, -0.13), Vector2(0.036, -0.09)], skin, Transform3D.IDENTITY, 1, 1, 2, [], 14)
			k.lathe([Vector2(0.03, -0.13), Vector2(0.056, -0.138), Vector2(0.059, -0.112), Vector2(0.052, 0.0), Vector2(0.034, 0.034), Vector2(0, 0.042)], color, Transform3D.IDENTITY, 1, 1.05, 3, [color.lerp(CREAM, 0.75), color.lerp(CREAM, 0.75)], 16)
		"delantal":
			k.lathe([Vector2(0, -0.225), Vector2(0.045, -0.222), Vector2(0.052, -0.18), Vector2(0.05, -0.05), Vector2(0.046, 0.0), Vector2(0.03, 0.036), Vector2(0, 0.04)], CREAM, Transform3D.IDENTITY, 1, 1.05, 4, [], 16)
		_:
			k.lathe([Vector2(0, -0.23), Vector2(0.04, -0.227), Vector2(0.046, -0.18), Vector2(0.049, -0.05), Vector2(0.048, 0.0), Vector2(0.032, 0.038), Vector2(0, 0.043)], color, Transform3D.IDENTITY, 1, 1.05, 4, [], 16)


## Painted cloth fold.
static func _crease(k: MeshKit, surf: MeshKit.Surf, line: PackedVector2Array, color: Color, side := -1.0) -> void:
	k.stroke(surf, line, 0.0135, color.darkened(0.3).lerp(INK, 0.12), 0.0025, 0.0, side)


## Relaxed hand, palm towards the body: solid palm, index apart, three fingers curling together, loose thumb.
static func _hand(k: MeshKit, skin: Color) -> void:
	var tuck := skin.lerp(Color("9c4a3c"), 0.26)
	var nail := skin.lerp(Color("ffe9e2"), 0.5)
	k.ball(Vector3(0, -0.2, 0), Vector3(0.024, 0.026, 0.028), skin, V, 12)
	# Palm: narrow at the wrist, wide at the knuckles, with the pads of the thumb and the little finger.
	k.rbox(Vector3(0.001, -0.23, 0.002), Vector3(0.031, 0.064, 0.074), 0.0145, skin, V, Vector2(0.95, 0.76))
	k.ball(Vector3(-0.011, -0.224, -0.018), Vector3(0.013, 0.024, 0.017), skin, Vector3(12, 0, 0), 10)
	k.ball(Vector3(-0.009, -0.226, 0.021), Vector3(0.011, 0.025, 0.013), skin, V, 10)
	for i in 4:
		# Index to little finger: own length, a knuckle and a deeper curl each.
		var z: float = -0.0275 + i * 0.0182
		var l: float = [0.94, 1.06, 1.0, 0.8][i]
		var curl := 0.26 + i * 0.13
		var line := PackedVector3Array([Vector3(0.004, -0.25, z * 0.98)])
		for j in 3:
			var tilt := -curl * (0.35 + j * 0.85)
			line.append(line[j] + Vector3(sin(tilt), -cos(tilt), signf(z) * -0.03) * [0.028, 0.022, 0.017][j] * l)
		var thick: float = [1.0, 1.04, 1.0, 0.86][i]
		k.tube(line, [0.0112 * thick, 0.0104 * thick, 0.0096 * thick, 0.0074 * thick], skin, 1.0, Vector3.BACK, 8, 3)
		k.ball(Vector3(0.0115, -0.25, z), Vector3(0.0058, 0.0085, 0.0072), skin, V, 8)
		var tip := line[3].lerp(line[2], 0.12)
		k.ball(tip + Vector3(0.0062, -0.0005, 0), Vector3(0.0028, 0.0062, 0.0048), nail, Vector3(0, 0, rad_to_deg(-curl * 2.0)), 8)
		if i > 0:
			k.tube([Vector3(0.0085, -0.247, z - 0.0091), Vector3(0.0065, -0.262, z - 0.0091)], [0.0022, 0.0022], tuck, 1.0, Vector3.BACK, 5, 1)
	k.tube([Vector3(-0.006, -0.208, -0.024), Vector3(-0.012, -0.23, -0.042), Vector3(-0.017, -0.25, -0.0485), Vector3(-0.022, -0.268, -0.047)], [0.0155, 0.0135, 0.0112, 0.0082], skin, 1.0, Vector3.BACK, 9, 3)
	k.ball(Vector3(-0.0155, -0.263, -0.0545), Vector3(0.0046, 0.0066, 0.0028), nail, Vector3(14, 0, -16), 8)


static func _fore(k: MeshKit, top: String, color: Color, skin: Color) -> void:
	var dark := color.darkened(0.22)
	# Muscle below the elbow, flat narrow wrist with its bone.
	k.lathe([Vector2(0, -0.195), Vector2(0.0195, -0.193), Vector2(0.021, -0.165), Vector2(0.0275, -0.115), Vector2(0.0355, -0.055), Vector2(0.034, -0.012), Vector2(0, 0.02)], skin, Transform3D.IDENTITY, 0.94, 1.08, 4, [], 16)
	k.ball(Vector3(0.012, -0.168, 0.012), Vector3(0.0095, 0.011, 0.0095), skin, V, 8)
	var wrist := k.base
	k.base = wrist * MeshKit.at(Vector3(0, -0.034, 0), V, Vector3(0.86, 0.83, 0.82))
	_hand(k, skin)
	k.base = wrist
	match top:
		"haori":
			k.lathe([Vector2(0.03, -0.1), Vector2(0.078, -0.13), Vector2(0.094, -0.13), Vector2(0.09, -0.108), Vector2(0.078, -0.04), Vector2(0.06, 0.02), Vector2(0, 0.045)], color, Transform3D.IDENTITY, 0.72, 1.2, 3, [dark, color.lerp(CREAM, 0.75), color.lerp(CREAM, 0.75)], 20)
		"campera":
			k.lathe([Vector2(0, -0.18), Vector2(0.036, -0.18), Vector2(0.04, -0.155), Vector2(0.057, -0.135), Vector2(0.05, -0.105), Vector2(0.055, -0.075), Vector2(0.049, -0.04), Vector2(0.053, 0.0), Vector2(0.03, 0.03), Vector2(0, 0.036)], color, Transform3D.IDENTITY, 1, 1.04, 4, [color.darkened(0.42), color.darkened(0.42), color.lerp(CREAM, 0.75)], 16)
		"remera":
			k.lathe([Vector2(0, -0.186), Vector2(0.03, -0.186), Vector2(0.03, -0.166), Vector2(0, -0.166)], VERMILION, Transform3D.IDENTITY, 1, 1, 1, [], 12)
		"delantal":
			k.lathe([Vector2(0.03, -0.035), Vector2(0.05, -0.04), Vector2(0.056, -0.025), Vector2(0.052, 0.0), Vector2(0.034, 0.028), Vector2(0, 0.034)], CREAM, Transform3D.IDENTITY, 1, 1.05, 3, [], 16)
		_:
			k.lathe([Vector2(0, -0.182), Vector2(0.039, -0.182), Vector2(0.041, -0.155), Vector2(0.041, -0.09), Vector2(0.043, 0.0), Vector2(0.03, 0.03), Vector2(0, 0.034)], color, Transform3D.IDENTITY, 1, 1.04, 3, [dark, dark], 16)


static func _thigh(k: MeshKit, bottom: Color, kind: String, skin: Color) -> void:
	if kind != "pantalon":
		k.lathe([Vector2(0, -0.385), Vector2(0.036, -0.38), Vector2(0.041, -0.33), Vector2(0.052, -0.16), Vector2(0.056, -0.04), Vector2(0, 0.0)], skin, Transform3D.IDENTITY, 1, 1.06, 3, [], 16)
		if kind == "short":
			var hem := bottom.lerp(CREAM, 0.6)
			k.lathe([Vector2(0.04, -0.23), Vector2(0.072, -0.24), Vector2(0.074, -0.215), Vector2(0.071, -0.1), Vector2(0.069, -0.03), Vector2(0.052, 0.015), Vector2(0, 0.04)], bottom, Transform3D.IDENTITY, 1, 1.08, 3, [hem, hem], 18)
		return
	var leg := k.lathe([Vector2(0, -0.39), Vector2(0.04, -0.385), Vector2(0.051, -0.34), Vector2(0.058, -0.24), Vector2(0.069, -0.1), Vector2(0.069, -0.03), Vector2(0.052, 0.015), Vector2(0, 0.04)], bottom, Transform3D.IDENTITY, 1, 1.08, 4, [], 18)
	_crease(k, leg, [Vector2(-0.062, -0.075), Vector2(-0.025, -0.1), Vector2(0.012, -0.098)], bottom)
	_crease(k, leg, [Vector2(-0.058, -0.12), Vector2(-0.03, -0.138), Vector2(-0.008, -0.14)], bottom)
	_crease(k, leg, [Vector2(0.045, -0.29), Vector2(0.015, -0.312), Vector2(-0.018, -0.308)], bottom)
	_crease(k, leg, [Vector2(-0.045, -0.31), Vector2(0.0, -0.335), Vector2(0.035, -0.325)], bottom, 1.0)


static func _shin(k: MeshKit, bottom: Color, shoes: Color, skin: Color, covered: bool) -> void:
	if covered:
		_trouser(k, bottom, skin)
	else:
		# Bare leg with a ribbed sock.
		k.lathe([Vector2(0, -0.35), Vector2(0.032, -0.345), Vector2(0.034, -0.25), Vector2(0.041, -0.2), Vector2(0.0425, -0.185), Vector2(0.045, -0.11), Vector2(0.038, -0.02), Vector2(0.034, 0.02), Vector2(0, 0.036)], skin, Transform3D.IDENTITY, 1, 1.08, 3, [WHITE, WHITE, WHITE, VERMILION], 16)
	_trainer(k, shoes)


static func _trouser(k: MeshKit, bottom: Color, skin: Color) -> void:
	k.lathe([Vector2(0, -0.35), Vector2(0.029, -0.345), Vector2(0.031, -0.26), Vector2(0, -0.25)], skin, MeshKit.at(Vector3(0, 0, 0.008)), 1, 1, 2, [], 12)
	# Tapered leg gathering in soft rolls above the cuff.
	var cuff := bottom.darkened(0.2)
	var leg := k.lathe([Vector2(0, -0.292), Vector2(0.036, -0.294), Vector2(0.044, -0.29), Vector2(0.044, -0.266), Vector2(0.041, -0.262), Vector2(0.048, -0.242), Vector2(0.043, -0.218), Vector2(0.049, -0.19), Vector2(0.056, -0.11), Vector2(0.051, -0.02), Vector2(0.036, 0.03), Vector2(0, 0.04)], bottom, Transform3D.IDENTITY, 1, 1.1, 3, [cuff, cuff, cuff, cuff], 18)
	_crease(k, leg, [Vector2(-0.038, -0.205), Vector2(-0.008, -0.222), Vector2(0.024, -0.214)], bottom)
	_crease(k, leg, [Vector2(0.04, -0.16), Vector2(0.02, -0.182), Vector2(-0.006, -0.188)], bottom)
	_crease(k, leg, [Vector2(-0.044, -0.03), Vector2(-0.014, -0.05), Vector2(0.02, -0.044)], bottom)


static func _trainer(k: MeshKit, shoes: Color) -> void:
	# Trainer: chunky sole, toe cap, collar, tongue and ankle patch. Ground is at y -0.42.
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
		# Round ankle patch: plain on purpose, stripes read as a real brand.
		k.ball(Vector3(s * 0.0375, -0.348, 0.024), Vector3(0.008, 0.0135, 0.0135), CREAM, V, 10)
	k.base = old
