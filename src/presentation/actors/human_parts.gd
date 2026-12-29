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
	var legs: String = "short" if seated and look.bottom == "skirt" else look.bottom # cloth all the way under the skirt
	var skin := Color(look.skin)
	var top := Color(look.top_color)
	var bottom := Color(look.bottom_color)
	var shoes := Color(look.shoes_color)
	var hair := Color(look.hair_color)
	var accent := Color(look.accent)
	var style: int = look.pattern
	var tucked: bool = look.bottom == "skirt" # tops end at the waist, or their hems would cut through the pleats
	var folds := _folds_of(top, skin)
	var size := HumanModel.proportions(look.merged({"girth": snappedf(look.girth, 0.05)}, true))
	var tails := coat_tails(look)
	var worn := "%s|%s|%s|%s|%s|%s" % [tails, top, accent, style, look.build, size] if tails != "" else ""
	var creases := _folds_of(bottom, skin)
	# What few people have, and nobody drawn by chance: eyes of a chosen colour, earrings, a dyed streak, rolled sleeves.
	var eyes: String = look.get("eyes", "")
	var rings: String = look.get("earrings", "")
	var streak := Color(look.get("streak", look.hair_color))
	var rolled: bool = look.get("cuffs", "") == "rolled"
	out.head = _once("head|%s|%s|%s|%s|%s|%s|%s|%s" % [skin, hair, look.accessory == "glasses", look.face, look.beard, look.build, eyes, rings], func(k: MeshKit) -> void:
		_face(k, skin, hair, look.accessory == "glasses", look.face, look.beard, look.build, eyes)
		if rings != "":
			for s: float in [-1.0, 1.0]:
				k.torus(MeshKit.at(Vector3(s * 0.107, 0.066, -0.052), Vector3(90, s * 12, 0)), 0.0175, 0.0036, Color(rings), 1.0, 1.0, 18))
	out.hair = _once("hair|%s|%s|%s|%s|%s|%s" % [look.hair, look.hat, hair, top, accent, streak], func(k: MeshKit) -> void: _hair(k, look.hair, look.hat, hair, top, accent, streak))
	var plait := " " + str(hair) if look.hair == "braid" else ""
	out.torso = _once("torso|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [look.top, look.accessory, top, skin, bottom, seated, style, accent, tucked, look.build] + plait, func(k: MeshKit) -> void:
		_torso(k, look.top, look.accessory, top, skin, bottom, accent, style, seated, tucked, folds)
		if plait != "":
			_plait(k, hair, accent)
		_figure(k, look.build))
	out.pelvis = _once("pelvis|%s" % bottom, func(k: MeshKit) -> void: _pelvis(k, bottom))
	var over: String = look.top if tails != "apron" else "none" # that one hangs from the thighs
	out.skirt = _once("skirt|%s|%s|%s|%s" % [over == "apron", top, look.bottom == "skirt", bottom] + (str(size) if sits(look) else ""), func(k: MeshKit) -> void: _skirt(k, over, top, look.bottom, bottom, size if sits(look) else {}))
	if look.hold not in ["none", "lantern"]:
		out.held = _once("held|%s|%s" % [look.hold, accent], func(k: MeshKit) -> void: _held(k, look.hold, accent), look.hold == "bag")
	for side: String in ["r", "l"]:
		var left := side == "l"
		out["upper_" + side] = _once("upper|%s|%s|%s|%s" % [side, look.top, top, skin], func(k: MeshKit) -> void: _upper(k, look.top, top, skin, (folds + int(left)) % 3), left)
		out["fore_" + side] = _once("fore|%s|%s|%s|%s|%s|%s" % [side, look.top, top, skin, accent, rolled], func(k: MeshKit) -> void: _fore(k, look.top, top, skin, accent, (folds + int(left)) % 3, rolled), left)
		out["thigh_" + side] = _once("thigh|%s|%s|%s|%s|%s" % [side, bottom, legs, skin, worn], func(k: MeshKit) -> void:
			_thigh(k, bottom, legs, skin, (creases + int(left)) % 3)
			if tails == "hanging":
				_tail(k, top, accent, style, look.build, size)
			elif tails == "lap":
				_lap(k, top, accent if style == 1 else top.lerp(CREAM, 0.75))
			elif tails == "apron":
				_apron_half(k, top, size), left)
		out["shin_" + side] = _once("shin|%s|%s|%s|%s|%s|%s" % [side, bottom, shoes, skin, look.bottom == "trousers", look.shoes], func(k: MeshKit) -> void: _shin(k, bottom, shoes, skin, look.bottom == "trousers", look.shoes, (creases + 2 * int(left)) % 3), left)
	return out


## Whether the cloth over the lap is modelled bent for good.
static func sits(look: Dictionary) -> bool:
	return look.get("seated", false) and look.bottom != "skirt"


## How the lower half of a long coat, or of an apron on its feet, is worn. It belongs to the thighs, so each half
## goes with its own leg.
static func coat_tails(look: Dictionary) -> String:
	if look.top == "apron" and look.bottom != "skirt" and not look.get("seated", false):
		return "apron"
	if look.top != "haori" or look.bottom == "skirt":
		return ""
	return "lap" if look.get("seated", false) else "hanging"


## Which of the three ways of creasing a garment has: always the same for the same cloth on the same person,
## and one further on the left, so no two sleeves of a body match.
static func _folds_of(cloth: Color, skin: Color) -> int:
	return absi((cloth.to_html() + skin.to_html()).hash()) % 3


## Ages and builds of the trunk, moved into the finished mesh so that all that is worn keeps its place on it:
## narrow or broad above, wide below, a belly in front, a rounded back. The neck stays as it was.
static func _figure(k: MeshKit, build: String, from := 0) -> void:
	# Width at the shoulders and at the hips, belly, hunch.
	var form: Array = {"child": [0.95, 1.04, 0.07, 0.0], "sturdy": [1.0, 1.06, 0.27, 0.0], "elder": [0.96, 1.2, 0.14, 0.034]}.get(build, [])
	if form.is_empty():
		return
	for i in range(from, k.verts.size()):
		var p := k.verts[i]
		var free := 1.0 - smoothstep(0.36, 0.42, p.y)
		var wide := lerpf(1.0, lerpf(form[1], form[0], smoothstep(0.02, 0.3, p.y)), free)
		p.x *= wide
		if p.z < 0.0:
			p.z *= lerpf(1.0, wide + form[2] * exp(-pow((p.y - 0.07) / 0.13, 2.0)), free)
		else:
			p.z = p.z * wide + form[3] * exp(-pow((p.y - 0.29) / 0.1, 2.0)) * clampf(p.z / 0.06, 0.0, 1.0)
		k.verts[i] = p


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


## Kinds of face: how far the eyes open, how high and how tilted the brows are, how wide the jaw is.
## The first TOWN_FACES are dealt out by chance; the ones after them belong to one person each.
const TOWN_FACES := 6
const FACES: Array = [[1.0, 0.0, 0.0, 1.0], [0.8, -0.004, -0.004, 1.12], [1.05, 0.004, 0.005, 0.95], [0.7, 0.0, 0.004, 1.02], [0.9, -0.006, -0.008, 1.16], [0.96, 0.006, 0.0, 0.88], [1.14, 0.004, -0.002, 0.95]]


static func _face(k: MeshKit, skin: Color, hair: Color, glasses: bool, kind := 0, beard := "none", build := "young", eyes := "") -> void:
	var lined := build == "elder"
	# Eyes narrow with the years.
	var open: float = FACES[kind][0] * {"child": 1.05, "adult": 0.92, "sturdy": 0.88, "elder": 0.78}.get(build, 1.0)
	var lift: float = FACES[kind][1] - (1.0 - minf(open, 1.0)) * 0.018
	var tilt: float = FACES[kind][2]
	var skull := PackedVector2Array(SKULL)
	for i in range(1, 4):
		skull[i].x *= lerpf(FACES[kind][3], 1.0, (i - 1) * 0.4)
	# Darker skin needs lighter lips and deeper lines to stay readable.
	# Eye colour is part of the person: it comes from skin and hair.
	var iris: Color = [Color("8a5a3a"), Color("3f7f8f"), Color("5a7a45"), Color("7a4a5c"), Color("50609a")][absi((skin.to_html() + hair.to_html()).hash()) % 5]
	if eyes != "":
		iris = Color(eyes)
	var deep := skin.get_luminance() < 0.45
	var line_tone := skin.darkened(0.62) if deep else skin.lerp(Color("a8483c"), 0.45)
	var blush := skin.lerp(Color("f0705c"), 0.38)
	k.lathe([Vector2(0, -0.06), Vector2(0.041, -0.07), Vector2(0.034, 0.0), Vector2(0.036, 0.05), Vector2(0, 0.05)], skin, MeshKit.at(Vector3(0, 0, 0.012)), 1, 1, 2, [], 14)
	var first := k.verts.size()
	var face := k.lathe(skull, skin, Transform3D.IDENTITY, 1.0, 1.04, 5, [], 28, _lean)
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.126, 0.135, 0.012), Vector3(0.017, 0.031, 0.024), skin, Vector3(0, s * -18, 0), 12)
		var c := Vector2(s * 0.052, 0.128)
		# Eye: white, iris, pupil, light, then a thick upper lash.
		k.decal(face, MeshKit.oval(c, 0.0255, 0.031 * open), WHITE, 0.0015)
		k.decal(face, MeshKit.oval(c + Vector2(-s * 0.002, -0.002), 0.0185, 0.0265 * open), iris, 0.0025, iris.darkened(0.55))
		# Light pooling in the lower iris.
		k.decal(face, MeshKit.oval(c + Vector2(-s * 0.002, -0.0155 * open), 0.011, 0.008 * open, 0, 12), iris.lightened(0.38), 0.003)
		k.decal(face, MeshKit.oval(c + Vector2(-s * 0.002, 0.003), 0.0092, 0.0145 * open), INK, 0.0035)
		k.decal(face, MeshKit.oval(c + Vector2(0.0065, 0.013 * open), 0.0072, 0.0085 * open, 0, 12), WHITE, 0.0045)
		k.decal(face, MeshKit.oval(c + Vector2(-0.006, -0.013 * open), 0.0035, 0.004, 0, 10), WHITE, 0.0045)
		k.stroke(face, [c + Vector2(-s * 0.028, 0.014 * open), c + Vector2(-s * 0.013, 0.03 * open), c + Vector2(s * 0.011, 0.031 * open), c + Vector2(s * 0.029, 0.015 * open), c + Vector2(s * 0.035, 0.005 * open)], 0.0105, INK, 0.0045, 0.35)
		k.stroke(face, [c + Vector2(-s * 0.02, 0.049 + lift + tilt), c + Vector2(s * 0.006, 0.055 + lift), c + Vector2(s * 0.03, 0.045 + lift - tilt)], 0.0135 if kind == 4 else 0.0115 if kind == 6 else 0.0095, INK if deep else hair.darkened(0.3), 0.004, 0.35)
		k.decal(face, MeshKit.oval(Vector2(s * 0.072, 0.083), 0.016, 0.0085, 0, 14), blush, 0.0015)
		if kind in [2, 5]: # freckles
			for dot: Vector2 in [Vector2(0.062, 0.094), Vector2(0.075, 0.097), Vector2(0.069, 0.087)]:
				k.decal(face, MeshKit.oval(Vector2(s * dot.x, dot.y), 0.0024, 0.0024, 0, 6), line_tone, 0.0025)
		elif kind == 6: # a light dusting over the cheeks and the bridge of the nose, not the same on both sides
			for dot: Vector2 in [Vector2(0.012, 0.106), Vector2(0.026, 0.1), Vector2(0.04, 0.092), Vector2(0.056, 0.095), Vector2(0.071, 0.092), Vector2(0.064, 0.082), Vector2(0.083, 0.098), Vector2(0.047, 0.082)]:
				k.decal(face, MeshKit.oval(Vector2(s * dot.x + 0.002, dot.y + s * 0.0022), 0.0021, 0.0021, 0, 6), skin.lerp(line_tone, 0.7), 0.0025)
		if lined: # years: a fold from the nose and one under the eye
			k.stroke(face, [Vector2(s * 0.026, 0.082), Vector2(s * 0.037, 0.068), Vector2(s * 0.038, 0.05)], 0.006, line_tone, 0.0025, 0.1)
			k.stroke(face, [c + Vector2(-s * 0.016, -0.038 * open), c + Vector2(s * 0.004, -0.042 * open), c + Vector2(s * 0.022, -0.036 * open)], 0.005, line_tone, 0.0025, 0.1)
			k.stroke(face, [c + Vector2(s * 0.037, 0.004), c + Vector2(s * 0.05, 0.012)], 0.005, line_tone, 0.0025, 0.1)
			k.stroke(face, [c + Vector2(s * 0.037, -0.004), c + Vector2(s * 0.05, -0.009)], 0.005, line_tone, 0.0025, 0.1)
		if beard != "none":
			k.stroke(face, [Vector2(s * 0.002, 0.071), Vector2(s * 0.018, 0.071), Vector2(s * 0.034, 0.06)], 0.013, hair, 0.005, 0.2)
		if glasses:
			k.torus(MeshKit.at(Vector3(s * 0.052, 0.127, -0.137), Vector3(90, -s * 16, 0)), 0.036, 0.0022, INK, 1.0, 0.95, 24)
			k.tube([Vector3(s * 0.087, 0.132, -0.125), Vector3(s * 0.123, 0.134, -0.06), Vector3(s * 0.13, 0.138, 0.01)], [0.002, 0.002, 0.002], INK, 1.0, Vector3.UP, 6)
	if glasses:
		k.tube([Vector3(-0.018, 0.13, -0.145), Vector3(0, 0.135, -0.149), Vector3(0.018, 0.13, -0.145)], [0.002, 0.002, 0.002], INK, 1.0, Vector3.UP, 6)
	k.stroke(face, [Vector2(0.004, 0.098), Vector2(0.008, 0.087), Vector2(-0.003, 0.084)], 0.006, line_tone, 0.002, 0.3)
	var lips := Color("e08a78") if deep else Color("8c3b3a")
	match kind:
		1: # Even line.
			k.stroke(face, [Vector2(-0.017, 0.053), Vector2(0.0, 0.0515), Vector2(0.018, 0.0535)], 0.008, lips, 0.003, 0.3)
		2, 5: # Laughing, teeth showing.
			k.decal(face, [Vector2(-0.024, 0.06), Vector2(-0.008, 0.057), Vector2(0.008, 0.057), Vector2(0.024, 0.06), Vector2(0.015, 0.044), Vector2(0.0, 0.0385), Vector2(-0.015, 0.044)], Color("7a2c30"), 0.003)
			k.stroke(face, [Vector2(-0.018, 0.0555), Vector2(0.0, 0.053), Vector2(0.018, 0.0555)], 0.0065, WHITE, 0.0045, 0.3)
		4: # One-sided smile.
			k.stroke(face, [Vector2(-0.02, 0.051), Vector2(0.0, 0.05), Vector2(0.024, 0.0595)], 0.0085, lips, 0.003, 0.3)
		6: # Knows something: closed, and up at one corner.
			k.stroke(face, [Vector2(-0.021, 0.0565), Vector2(-0.008, 0.0515), Vector2(0.008, 0.052), Vector2(0.024, 0.0605)], 0.0085, lips, 0.003, 0.3)
		_:
			k.stroke(face, [Vector2(-0.021, 0.056), Vector2(-0.009, 0.0505), Vector2(0.009, 0.0505), Vector2(0.021, 0.056)], 0.0085, lips, 0.003, 0.3)
	if build in ["adult", "sturdy"] and beard == "none": # a line under the lip gives the chin an age
		k.stroke(face, [Vector2(-0.008, 0.036), Vector2(0.008, 0.036)], 0.005, line_tone, 0.0025, 0.2)
	if beard == "full":
		k.lathe([Vector2(0.0, -0.012), Vector2(0.05, -0.002), Vector2(0.09, 0.044), Vector2(0.119, 0.1), Vector2(0.121, 0.125), Vector2(0.1, 0.13)], hair.darkened(0.06), MeshKit.at(Vector3(0, 0, 0.004)), 1.0, 0.93, 3, [], 22, _lean)
		k.decal(face, MeshKit.oval(Vector2(0, 0.036), 0.03, 0.013, 0, 14), hair.darkened(0.06), 0.006)
	k.soften(first, Vector3(-0.12, 0.42, -0.9), 0.93)


# --- hair and hats ---

static func _hair(k: MeshKit, style: String, hat: String, color: Color, cloth: Color, accent: Color, streak: Color) -> void:
	if style == "wavy": # night blue and violet, where the light catches it
		k.sheen = Color("7d74ff")
	_locks(k, style, hat, color, accent)
	if style == "wavy":
		_framing(k, color, streak)
	_press(k, hat)
	_hat(k, hat, cloth, accent)


## Presses hair flat under a hat: what is above its edge goes inside the crown, and what would come up through a
## brim stays below it. A headband ties the hair in where it runs.
static func _press(k: MeshKit, hat: String) -> void:
	if hat not in ["cap", "straw_hat", "headband"]:
		return
	var worn := MeshKit.at(Vector3(0, 0, 0.01), Vector3(5, 0, 0)) if hat == "straw_hat" else MeshKit.at(Vector3(0, 0, 0.006), Vector3(7, 0, 0) if hat == "headband" else V)
	var into := worn.affine_inverse()
	for i in k.verts.size():
		var p := into * k.verts[i]
		var r := Vector2(p.x, p.z / 1.04).length()
		var most := INF
		match hat:
			"cap":
				if p.y > 0.165 and (r < 0.18 or p.y > 0.21):
					p.y = minf(p.y, 0.335)
					most = lerpf(0.158, 0.142, smoothstep(0.165, 0.2, p.y)) if p.y < 0.24 else 0.136 * sqrt(maxf(1.0 - pow((p.y - 0.24) / 0.1, 2.0), 0.0))
			"straw_hat":
				var brim := lerpf(0.222, 0.196, clampf((r - 0.12) / 0.16, 0.0, 1.0)) - 0.006
				if p.y > brim + 0.022:
					p.y = minf(p.y, 0.345)
					most = 0.126 if p.y < 0.3 else 0.126 * sqrt(maxf(1.0 - pow((p.y - 0.3) / 0.052, 2.0), 0.0))
				elif p.y > brim:
					p.y = brim
			"headband":
				if r < 0.19: # a tail tied behind hangs over the band
					most = 0.153 + 0.45 * maxf(absf(p.y - 0.215) - 0.02, 0.0)
		# Eased, not cut off: the two faces of a lock must keep their order or its ink line comes out in front.
		const GIVE := 0.024
		if r > most - GIVE:
			var kept := most - GIVE * exp(-(r - most + GIVE) / GIVE)
			p.x *= kept / r
			p.z *= kept / r
		k.verts[i] = worn * p


static func _locks(k: MeshKit, style: String, hat: String, color: Color, accent: Color) -> void:
	var dark := color.darkened(0.13)
	var covered := hat in ["cap", "straw_hat"]
	if style == "buzz":
		_crop(k, color, covered)
		return
	if style == "curls":
		_curls(k, color, covered)
		return
	_cap(k, 1.03 if hat != "headband" else 0.99, dark)
	_fringe(k, style, color, 0.1 if covered else 0.0)
	var crown := 98.0 if not covered else 38.0
	match style:
		"short", "spiky":
			var wild := style == "spiky"
			# Three tiers, each overlapping the next like shingles: the hair of the nape closing in on the neck, the
			# back of the head, and what falls from the whorl. The lower ones start well inside those above.
			for i in 5:
				var turn := (i - 2) * 27.0
				_sweep(k, turn, -4, -42, 0.037, 0.05 if wild else 0.036, 0.012 if wild else -0.004, dark, -turn * 0.18, 0.95, 7)
			for i in 7:
				var turn := (i - 3) * 31.0
				var stray := 1.0 if i % 2 else -1.0
				_sweep(k, turn, 46 if not covered else 30, -14 + absf(turn) * 0.1 - 4 * (i % 2), 0.049, 0.06 if wild else 0.044, 0.036 if wild else 0.01, color if i % 2 else color.darkened(0.06), stray * 13.0 if wild else 9.0, 0.985)
			if not covered:
				for i in 6:
					_sweep(k, -88 + i * 36, crown, 26 - 9 * (i % 2), 0.05, 0.05 if wild else 0.036, 0.05 if wild else 0.014, color if i % 2 == 0 else color.lightened(0.04), (12.0 if i < 3 else -14.0) if wild else 13.0, 1.035)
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
		"long":
			for i in 4:
				_sweep(k, -66 + i * 44, -12, -38, 0.05, 0.2, -0.02, dark, 0.0, 0.95)
			for i in 7: # longest in the middle of the back, every end at its own height
				_sweep(k, -108 + i * 36, crown, -8, 0.057, [0.165, 0.215, 0.19, 0.25, 0.2, 0.225, 0.16][i], [0.03, 0.004, 0.02, 0.008, 0.022, 0.0, 0.03][i], color if i % 2 == 0 else color.darkened(0.08), 5.0 * (3 - i), 1.0 + 0.02 * (i % 2))
			# Loose strands over the slabs, and the parting they fall from.
			for strand: Array in [[-38, 0.17, 7.0], [-12, 0.24, -5.0], [24, 0.2, 6.0], [58, 0.16, -6.0]]:
				_sweep(k, strand[0], crown - 14.0, -8, 0.021, strand[1], 0.03, color.lightened(0.06), strand[2], 1.045)
		"wavy":
			# Long and loose from a parting in the middle, down to the shoulder blades, every lock in its own wave.
			for i in 5:
				_wave(k, -72 + i * 36, 0, -34, 0.052, 0.24, 0.016 if i % 2 else -0.016, dark, 0.95)
			for i in 8:
				_wave(k, -119 + i * 34, crown, -10, 0.054, [0.23, 0.29, 0.26, 0.33, 0.3, 0.34, 0.28, 0.24][i], 0.028 if i % 2 else -0.028, color if i % 2 == 0 else color.darkened(0.1), 1.0 + 0.02 * (i % 2))
			for strand: Array in [[-68, 0.2, "3f49a8"], [-24, 0.27, "5a3fa0"], [14, 0.24, "3f49a8"], [52, 0.22, "5a3fa0"], [92, 0.18, "3f49a8"]]:
				_wave(k, strand[0], crown - 24.0, -8, 0.019, strand[1], 0.02, color.lerp(Color(strand[2]), 0.42), 1.1)
		"ponytail":
			for i in 7:
				# Combed back towards the tie.
				var a := deg_to_rad(-120 + i * 40)
				var out := Vector3(sin(a), 0, cos(a))
				k.lock([Vector3(0, 0.165, 0.008) + out * 0.135 + Vector3(0, 0.02 - 0.07 * maxf(cos(a), 0.0), 0), Vector3(0, 0.215, 0.05) + out * 0.105, Vector3(0, 0.24 if not covered else 0.145, 0.15)], [0.02, 0.052, 0.022], color, 0.4, out, 8)
			var low := 0.1 if covered else 0.0 # tied below the hat
			k.ball(Vector3(0, 0.24 - low, 0.158), Vector3(0.034, 0.034, 0.026), accent, V, 12)
			for i in 3:
				var x := (i - 1) * 0.03
				k.lock([Vector3(0, 0.245 - low, 0.155), Vector3(x, 0.272 - low, 0.225), Vector3(x * 1.7, 0.16 - low * 0.8, 0.272), Vector3(x * 1.9, 0.0 - low * 0.4, 0.25), Vector3(x * 1.1, -0.13 - 0.03 * (i % 2), 0.285)], [0.02, 0.048, 0.056, 0.044, 0.0], color if i != 1 else dark, 0.6, Vector3.BACK, 9, 4, Vector2(0.17, 0.205))
			_nape(k, dark)
		"bun":
			for i in 5:
				_sweep(k, -90 + i * 45, crown, -12, 0.058, 0.04, -0.012, color)
			var bun := Vector3(0, 0.325, 0.085) if not covered else Vector3(0, 0.115, 0.17)
			k.ball(bun, Vector3(0.066, 0.058, 0.064), color, V, 16)
			k.lock([bun + Vector3(-0.045, -0.02, 0.03), bun + Vector3(-0.01, 0.045, 0.045), bun + Vector3(0.052, 0.015, 0.02)], [0.012, 0.03, 0.0], color, 0.5, Vector3.UP, 7, 4, Vector2(0.345, 0.36))
			k.torus(MeshKit.at(bun - Vector3(0, 0.03, 0.014), Vector3(24, 0, 0)), 0.05, 0.015, accent)
			k.tube([bun + Vector3(-0.1, 0.035, 0.0), bun + Vector3(0.1, -0.005, 0.0)], [0.0065, 0.0065], BRASS, 1.0, Vector3.UP, 7, 2)
			k.ball(bun + Vector3(-0.108, 0.036, 0), Vector3.ONE * 0.014, accent, V, 10)
			_nape(k, dark)
		"bob":
			# Jaw length, the ends curling in.
			for i in 5:
				_sweep(k, -72 + i * 36, -10, -42, 0.042, 0.034, -0.012, dark, 0.0, 0.965, 7)
			for i in 7:
				_sweep(k, -111 + i * 37, crown, -10, 0.06, 0.088 + 0.012 * (i % 2), -0.022, color if i % 2 == 0 else color.darkened(0.08), 5.0 * (3 - i))
			for strand: Array in [[-52, 0.05, 8.0], [6, 0.07, -6.0], [46, 0.05, 5.0]]:
				_sweep(k, strand[0], crown - 16.0, -10, 0.02, strand[1], 0.0, color.lightened(0.06), strand[2], 1.045)
		"parted":
			# Combed over from a parting on the right, clipped close at the nape.
			for i in 5:
				_sweep(k, -60 + i * 30, 6, -38, 0.04, 0.026, -0.006, dark, 8.0, 0.96, 7)
			for i in 7:
				_sweep(k, -104 + i * 35, crown, 0 - 9 * (i % 2), 0.05, 0.05, 0.0, color if i % 2 == 0 else color.darkened(0.08), 15.0, 1.0 + 0.02 * (i % 2))
			if not covered:
				for i in 4:
					var z := 0.06 - i * 0.045
					k.lock([Vector3(0.062, 0.284, z), Vector3(0.012, 0.338 - i * 0.004, z - 0.006), Vector3(-0.072, 0.304 - i * 0.004, z - 0.014), Vector3(-0.139, 0.228, z - 0.008)], [0.012, 0.04, 0.042, 0.0], color if i % 2 == 0 else color.lightened(0.05), 0.42, Vector3.UP, 9, 4)
		"braid":
			# Gathered at the nape. The braid itself lies on the shoulder and belongs to the trunk, see _plait().
			for i in 6:
				var a := deg_to_rad(-100 + i * 40)
				var out := Vector3(sin(a), 0, cos(a))
				k.lock([Vector3(0.02, 0.306 if not covered else 0.24, 0.02) + out * 0.04, Vector3(0, 0.235, 0.01) + out * 0.128, Vector3(0, 0.13, 0.012) + out * 0.139, Vector3(-0.05, 0.045, 0.08)], [0.028, 0.055, 0.05, 0.02], color if i % 2 == 0 else color.darkened(0.08), 0.36, Vector3(out.x, 0.5, out.z).normalized(), 9)
			k.ball(Vector3(-0.05, 0.038, 0.076), Vector3(0.036, 0.034, 0.032), dark, V, 10)


## Braid over the left shoulder, measured on the trunk: it rests on the chest, so it stays there when the head
## turns and ends above crossed arms.
static func _plait(k: MeshKit, color: Color, accent: Color) -> void:
	var fall := PackedVector3Array([Vector3(-0.052, 0.492, 0.076), Vector3(-0.08, 0.468, 0.056), Vector3(-0.096, 0.45, 0.022), Vector3(-0.101, 0.436, -0.018), Vector3(-0.099, 0.413, -0.058), Vector3(-0.094, 0.382, -0.095), Vector3(-0.088, 0.347, -0.121), Vector3(-0.083, 0.314, -0.134)])
	for i in fall.size():
		var way := 1.0 if i % 2 else -1.0
		var size := 1.0 - 0.035 * i
		k.ball(fall[i] + Vector3(way * 0.01, 0, 0), Vector3(0.023, 0.032, 0.022) * size, color if i % 2 else color.darkened(0.12), Vector3(0, 0, way * 34), 10)
	k.torus(MeshKit.at(Vector3(-0.081, 0.289, -0.139), Vector3(4, 0, 0)), 0.013, 0.007, accent, 1.0, 1.0, 12)
	k.lock([Vector3(-0.081, 0.289, -0.139), Vector3(-0.079, 0.268, -0.142), Vector3(-0.076, 0.238, -0.138)], [0.013, 0.02, 0.0], color, 0.7, Vector3.FORWARD, 7, 3)


## Cropped close: short tufts that overlap from the whorl down, and a clipped band round the nape.
static func _crop(k: MeshKit, color: Color, covered: bool) -> void:
	var dark := color.darkened(0.2)
	_cap(k, 1.015, dark)
	for i in 5: # the clipped nape ends in points, not in a rim
		_sweep(k, -50 + i * 25, -14, -47, 0.027, 0.012, -0.004, dark, 0.0, 0.99, 7)
	for i in 8:
		_sweep(k, -91 + i * 26, 12, -24 - 5 * (i % 2), 0.031, 0.018, 0.002, color.darkened(0.12), 9.0, 0.97, 7)
	if covered:
		return
	for i in 9:
		_sweep(k, -128 + i * 32, 52, 6 - 7 * (i % 2), 0.038, 0.026, 0.012, color if i % 2 else color.darkened(0.05), 13.0, 0.99, 7)
	for i in 8:
		_sweep(k, -160 + i * 45, 94, 44 - 6 * (i % 2), 0.04, 0.02, 0.014, color if i % 2 == 0 else color.lightened(0.05), 11.0, 1.02, 7)
	k.lock([Vector3(0.0, 0.305, 0.04), Vector3(-0.03, 0.325, 0.0), Vector3(-0.05, 0.318, -0.05)], [0.03, 0.045, 0.0], color, 0.5, Vector3.UP, 8, 3)


## Tight curls: a cloud of small round clumps in two tones.
static func _curls(k: MeshKit, color: Color, covered: bool) -> void:
	var dark := color.darkened(0.16)
	_cap(k, 1.03, dark)
	var c := Vector3(0, 0.165, 0.008)
	for ring: Array in [[-24.0, 5, 34.0], [-12.0 if covered else 4.0, 8, 34.0], [34.0, 10, 36.0], [64.0, 6, 60.0]]:
		if covered and ring[0] > 10.0:
			break
		for i in int(ring[1]):
			var a := deg_to_rad((i - (ring[1] - 1) * 0.5) * float(ring[2]) + (9.0 if i % 2 else 0.0))
			var el := deg_to_rad(ring[0] + (7.0 if i % 2 else -4.0))
			var out := Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el))
			var size := 0.044 + 0.008 * ((i * 5 + int(ring[1])) % 3) * 0.5
			k.ball(c + out * Vector3(0.137, 0.148, 0.141), Vector3(size, size * 0.92, size), color if (i + int(ring[1])) % 3 else color.lightened(0.07), Vector3(i * 40, i * 70, 0), 10)
	for x: float in [-0.085, -0.03, 0.03, 0.085]:
		if covered: # peeking out under the brim, not through it
			k.ball(Vector3(x, 0.196 - absf(x) * 0.2, -0.122 + absf(x) * 0.45), Vector3(0.032, 0.022, 0.02), dark, V, 10)
		else:
			k.ball(Vector3(x, 0.262 - absf(x) * 0.35, -0.112 + absf(x) * 0.45), Vector3(0.036, 0.03, 0.028), color, V, 10)


## Broad lock that follows the skull from elevation `from` to `to` at `azimuth` (0 is the nape), then drops `fall`
## metres and flicks outwards by `flick`. A `reach` over 1 lays it on top of the others, one under 1 below them.
static func _sweep(k: MeshKit, azimuth: float, from: float, to: float, width: float, fall: float, flick: float, color: Color, twist := 0.0, reach := 1.0, segs := 9) -> void:
	var line := PackedVector3Array()
	var c := Vector3(0, 0.165, 0.008)
	for i in 4:
		var t := i / 3.0
		var a := deg_to_rad(azimuth + twist * (t - 0.6) * 2.0)
		var el := deg_to_rad(lerpf(from, to, t))
		line.append(c + Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el)) * Vector3(0.138, 0.148, 0.142) * reach)
	var az := deg_to_rad(azimuth + twist)
	var out := Vector3(sin(az), 0, cos(az))
	if fall > 0.12:
		line.append(line[3] + Vector3(0, -fall * 0.55, 0) + out * 0.012)
		line.append(line[3] + Vector3(0, -fall, 0) + out * (0.012 + flick))
		k.lock(line, [width * 0.35, width * 0.8, width, width, width * 0.8, 0.0], color, 0.34, out, segs, 3)
	else:
		line.append(line[3] + Vector3(0, -fall, 0) + out * flick)
		k.lock(line, [width * 0.35, width * 0.85, width, width * 0.86, 0.0], color, 0.34, Vector3(out.x, 0.6, out.z).normalized(), segs, 3)


## The same lock when it hangs in a wave: it sways `sway` metres to one side and back on its way down.
static func _wave(k: MeshKit, azimuth: float, from: float, to: float, width: float, fall: float, sway: float, color: Color, reach := 1.0) -> void:
	var line := PackedVector3Array()
	var c := Vector3(0, 0.165, 0.008)
	var a := deg_to_rad(azimuth)
	var out := Vector3(sin(a), 0, cos(a))
	var side := Vector3(cos(a), 0, -sin(a))
	for i in 3:
		var el := deg_to_rad(lerpf(from, to, i / 2.0))
		line.append(c + Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el)) * Vector3(0.138, 0.148, 0.142) * reach)
	for i in 4:
		var t := (i + 1) / 4.0
		line.append(line[2] + Vector3(0, -fall * t, 0) + out * (0.01 + 0.014 * (i % 2)) + side * (sway * [1.0, -1.0, 0.9, -0.3][i]))
	k.lock(line, [width * 0.35, width * 0.9, width, width * 0.98, width * 0.94, width * 0.7, 0.0], color, 0.36, out, 9, 3)


## What falls from a parting in the middle, off the forehead and past the cheeks to the chest, with a dyed streak on
## each side.
static func _framing(k: MeshKit, color: Color, streak: Color) -> void:
	for s: float in [-1.0, 1.0]:
		k.lock([Vector3(s * 0.004, 0.305, -0.03), Vector3(s * 0.05, 0.284, -0.098), Vector3(s * 0.106, 0.224, -0.108), Vector3(s * 0.132, 0.15, -0.074), Vector3(s * 0.128, 0.09, -0.07)], [0.018, 0.04, 0.042, 0.032, 0.0], color, 0.36, Vector3(s * 0.4, 0.6, -0.8).normalized(), 9)
		k.lock([Vector3(s * 0.07, 0.29, -0.03), Vector3(s * 0.134, 0.21, -0.05), Vector3(s * 0.146, 0.12, -0.05), Vector3(s * 0.134, 0.035, -0.074), Vector3(s * 0.146, -0.045, -0.112), Vector3(s * 0.126, -0.125, -0.132)], [0.03, 0.04, 0.038, 0.034, 0.028, 0.0], color, 0.45, Vector3(s, 0, -0.4).normalized(), 9)
		k.lock([Vector3(s * 0.03, 0.308, -0.056), Vector3(s * 0.08, 0.284, -0.118), Vector3(s * 0.128, 0.204, -0.118), Vector3(s * 0.15, 0.115, -0.09), Vector3(s * 0.138, 0.03, -0.112), Vector3(s * 0.152, -0.045, -0.14), Vector3(s * 0.134, -0.105, -0.15)], [0.003, 0.008, 0.0105, 0.011, 0.0105, 0.009, 0.0], streak, 0.55, Vector3(s * 0.4, 0.4, -0.8).normalized(), 7, 4, Vector2(0.21, 0.23))
	k.lock([Vector3(0.082, 0.305, -0.06), Vector3(0.13, 0.25, -0.082), Vector3(0.166, 0.16, -0.062), Vector3(0.161, 0.07, -0.06), Vector3(0.17, -0.02, -0.08)], [0.002, 0.007, 0.0085, 0.008, 0.0], streak.darkened(0.12), 0.55, Vector3(0.5, 0.4, -0.7).normalized(), 7)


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
	if style == "wavy": # parted, see _framing()
		return
	var dark := color.darkened(0.06)
	# x of the root, x of the tip, height of the tip, width. Few uneven locks, swept to one side.
	var locks: Array = [[0.0, -0.1, 0.15, 0.042], [0.02, -0.058, 0.184, 0.04], [0.03, -0.004, 0.158, 0.052], [0.04, 0.05, 0.19, 0.036], [0.045, 0.098, 0.16, 0.046]]
	if style in ["ponytail", "bun"]:
		locks = [[0.03, -0.1, 0.17], [0.03, -0.062, 0.198], [0.035, 0.07, 0.196], [0.035, 0.1, 0.168]]
	elif style in ["long", "bob", "braid"]:
		locks = [[-0.05, -0.096, 0.15, 0.044], [-0.03, -0.05, 0.172, 0.044], [0.0, 0.004, 0.165, 0.05], [0.03, 0.056, 0.176, 0.04], [0.05, 0.098, 0.15, 0.044]]
	for i in locks.size():
		var l: Array = locks[i]
		var z := -sqrt(maxf(0.0205 - float(l[1]) * float(l[1]), 0.002))
		k.lock([Vector3(l[0], 0.3 - sink, -0.04 - sink * 0.6), Vector3(lerpf(l[0], l[1], 0.6), 0.262 - sink * 0.6, z * (0.95 - sink) - 0.006), Vector3(l[1], l[2], z - 0.004)], [0.03, l[3] if l.size() > 3 else 0.041, 0.0], color if i % 2 == 0 else dark, 0.36, Vector3(0, 0.5, -1).normalized(), 9)
	if style in ["ponytail", "bun", "braid"]:
		# Broad locks combed back over the temples, so no scalp shows from any side.
		for s: float in [-1.0, 1.0]:
			k.lock([Vector3(s * 0.02, 0.302 - sink, -0.05 - sink * 0.4), Vector3(s * 0.09, 0.27 - sink * 0.6, -0.052), Vector3(s * 0.134, 0.205, -0.012), Vector3(s * 0.128, 0.16, 0.06)], [0.03, 0.05, 0.05, 0.02], color, 0.32, Vector3(s, 0.6, -0.4).normalized(), 9)
	for s: float in [-1.0, 1.0]:
		var drop: float = {"long": -0.02, "ponytail": 0.03, "bun": 0.02, "bob": 0.045, "braid": 0.02}.get(style, 0.085)
		k.lock([Vector3(s * 0.1, 0.25, -0.05), Vector3(s * 0.137, 0.175, -0.055), Vector3(s * 0.128, drop, -0.06)], [0.026, 0.026, 0.0], color, 0.5, Vector3.RIGHT, 8)


static func _nape(k: MeshKit, color: Color) -> void:
	for i in 5:
		var a := deg_to_rad(-60 + i * 30)
		var out := Vector3(sin(a), 0, cos(a))
		k.lock([out * 0.11 + Vector3(0, 0.15, 0.01), out * 0.132 + Vector3(0, 0.08, 0.012), out * 0.1 + Vector3(0, 0.02, 0.012)], [0.03, 0.032, 0.0], color, 0.5, out, 8)


static func _hat(k: MeshKit, hat: String, cloth: Color, accent: Color) -> void:
	match hat:
		"cap":
			var tone := cloth.lerp(accent, 0.75)
			k.lathe([Vector2(0.142, 0.2), Vector2(0.151, 0.205), Vector2(0.15, 0.245), Vector2(0.115, 0.312), Vector2(0.05, 0.342), Vector2(0, 0.346)], tone, MeshKit.at(Vector3(0, 0, 0.006), V), 1, 1.04, 4, [CREAM], 28)
			k.ball(Vector3(0, 0.346, 0.006), Vector3(0.013, 0.009, 0.013), CREAM, V, 10)
			k.plate([Vector2(-0.115, 0), Vector2(-0.1, 0.07), Vector2(-0.045, 0.112), Vector2(0.045, 0.112), Vector2(0.1, 0.07), Vector2(0.115, 0)], 0.016, tone.darkened(0.12), MeshKit.at(Vector3(0, 0.222, -0.115), Vector3(-108, 0, 0), Vector3(1.05, 1.1, 1)), 4, 0.007, -2.2)
		"straw_hat":
			k.lathe([Vector2(0.12, 0.222), Vector2(0.2, 0.212), Vector2(0.275, 0.198), Vector2(0.282, 0.206), Vector2(0.2, 0.226), Vector2(0.146, 0.236), Vector2(0.144, 0.27), Vector2(0.137, 0.325), Vector2(0.09, 0.354), Vector2(0, 0.358)], STRAW, MeshKit.at(Vector3(0, 0, 0.01), Vector3(5, 0, 0)), 1, 1.02, 3, [STRAW, STRAW, STRAW, STRAW, STRAW, cloth.darkened(0.25)], 32)
			for r: float in [0.185, 0.235]:
				k.torus(MeshKit.at(Vector3(0, 0.229 - (r - 0.146) * 0.22, 0.01), Vector3(5, 0, 0)), r, 0.0035, STRAW.darkened(0.16), 1, 1.02, 30)
		"headband":
			k.torus(MeshKit.at(Vector3(0, 0.215, 0.006), Vector3(7, 0, 0)), 0.1465, 0.0165, accent, 1.0, 1.05, 30)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 0.2, 0.155), Vector3(s * 0.035, 0.17, 0.2), Vector3(s * 0.055, 0.08, 0.215)], [0.012, 0.019, 0.022], accent, 0.35, Vector3.BACK, 8)
			k.ball(Vector3(0, 0.2, 0.158), Vector3(0.02, 0.018, 0.016), accent, V, 10)


# --- body (origin of the chest: waist; neck at y 0.455) ---

const _TRUNK: Array[Vector2] = [Vector2(0, -0.06), Vector2(0.108, -0.055), Vector2(0.105, 0.03), Vector2(0.118, 0.15), Vector2(0.142, 0.28), Vector2(0.134, 0.35), Vector2(0.078, 0.412), Vector2(0.044, 0.43), Vector2(0, 0.43)]


## Folds of a garment seen from behind: pulls from the armpits and shoulder blades, and cloth gathering at the waist.
static func _back(k: MeshKit, surf: MeshKit.Surf, color: Color, lift := 0.0025, way := 0) -> void:
	var m := 1.0 if way == 1 else -1.0 # nobody's coat hangs the same on both sides
	match way:
		0: # Pulled between the shoulder blades, gathered at the waist.
			for s: float in [-1.0, 1.0]:
				var skew := 0.012 * s
				_fold(k, surf, [Vector2(s * 0.126, 0.268 + skew), Vector2(s * 0.094, 0.215), Vector2(s * 0.074, 0.14 + skew)], color, 1.0, lift)
				_fold(k, surf, [Vector2(s * 0.046, 0.335), Vector2(s * 0.066, 0.29 + skew), Vector2(s * 0.058, 0.228)], color, 1.0, lift, 0.011)
				_fold(k, surf, [Vector2(s * 0.108, 0.075 - skew), Vector2(s * 0.066, 0.046), Vector2(s * 0.022, 0.054 + skew)], color, 1.0, lift)
				_fold(k, surf, [Vector2(s * 0.112, 0.024), Vector2(s * 0.08, 0.004 + skew), Vector2(s * 0.044, 0.01)], color, 1.0, lift, 0.011)
		1, 2: # One long pull from a shoulder to the other hip, a shorter one beside it, the slack caught at the waist.
			_fold(k, surf, [Vector2(m * 0.112, 0.31), Vector2(m * 0.09, 0.225), Vector2(m * 0.036, 0.15), Vector2(m * -0.05, 0.11)], color, 1.0, lift, 0.017)
			_fold(k, surf, [Vector2(m * 0.126, 0.2), Vector2(m * 0.106, 0.145), Vector2(m * 0.06, 0.098)], color, 1.0, lift, 0.011)
			_fold(k, surf, [Vector2(m * -0.124, 0.262), Vector2(m * -0.106, 0.2), Vector2(m * -0.104, 0.125)], color, 1.0, lift, 0.013)
			_fold(k, surf, [Vector2(m * -0.114, 0.05), Vector2(m * -0.07, 0.026), Vector2(m * -0.012, 0.03)], color, 1.0, lift, 0.015)
			_fold(k, surf, [Vector2(m * 0.112, 0.03), Vector2(m * 0.085, 0.012), Vector2(m * 0.05, 0.02)], color, 1.0, lift, 0.01)


## Fold in heavier cloth: a dark valley with a lit ridge beside it.
static func _fold(k: MeshKit, surf: MeshKit.Surf, line: PackedVector2Array, color: Color, side := 1.0, lift := 0.0025, width := 0.0145) -> void:
	k.stroke(surf, line, width, color.darkened(0.3).lerp(INK, 0.12), lift, 0.0, side)
	var ridge := PackedVector2Array()
	for p in line:
		ridge.append(p + Vector2(signf(line[0].x) * width * 0.35, width * 0.62))
	k.stroke(surf, ridge, width * 0.5, color.lightened(0.17), lift + 0.001, 0.0, side)


## Stitched line: thin, and as wide at its ends as in the middle.
static func _seam(k: MeshKit, surf: MeshKit.Surf, line: PackedVector2Array, color: Color, side := 1.0, lift := 0.0025) -> void:
	k.stroke(surf, line, 0.0052, color.darkened(0.36).lerp(INK, 0.15), lift, 0.8, side)


static func _torso(k: MeshKit, top: String, accessory: String, color: Color, skin: Color, bottom: Color, accent: Color, pattern: int, seated := false, tucked := false, folds := 0) -> void:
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
			_coat(k, color, light, accent if pattern == 1 else light, pattern, folds, "short" if tucked else "seat" if seated else "tails")
			# Braided tie: a cord from each lapel into a bow with two tassels.
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.062, 0.232, -0.118), Vector3(s * 0.034, 0.214, -0.129), Vector3(0, 0.208, -0.132)], [0.0065, 0.0065, 0.0065], accent, 1.0, Vector3.UP, 7)
				k.tube([Vector3(0, 0.208, -0.134), Vector3(s * 0.026, 0.226, -0.143), Vector3(s * 0.04, 0.208, -0.142), Vector3(s * 0.022, 0.196, -0.14), Vector3(0, 0.206, -0.136)], [0.006, 0.008, 0.008, 0.007, 0.006], accent, 0.8, Vector3.BACK, 7)
				k.tube([Vector3(0, 0.204, -0.134), Vector3(s * 0.012, 0.17, -0.137), Vector3(s * 0.016, 0.125, -0.132)], [0.006, 0.006, 0.012], accent, 0.8, Vector3.BACK, 7)
			k.ball(Vector3(0, 0.207, -0.138), Vector3(0.013, 0.012, 0.01), accent.darkened(0.12), V, 10)
		"jacket":
			# Colour blocks: ribbed hem, body, pale stripe and dark yoke.
			var yoke := color.darkened(0.42)
			var under := bottom.darkened(0.25) # the inside of the hem reads as the shade it throws on the trousers
			var outline: PackedVector2Array = [Vector2(0, -0.012), Vector2(0.121, -0.012), Vector2(0.13, 0.008), Vector2(0.141, 0.035)] if tucked else [Vector2(0, -0.075), Vector2(0.136, -0.075), Vector2(0.141, -0.045), Vector2(0.144, -0.01)]
			outline.append_array([Vector2(0.143, 0.14), Vector2(0.153, 0.255), Vector2(0.154, 0.284), Vector2(0.142, 0.366), Vector2(0.08, 0.42), Vector2(0, 0.425)])
			var knit := k.verts.size()
			var body := k.lathe(outline, color, Transform3D.IDENTITY, 1, 0.8, 4, [under, yoke, color, color, color, light, yoke, yoke, yoke] if pattern != 2 else [under, yoke, color, accent, color, color, color, color, color], 26)
			k.ribs(knit, 26, outline[1].y - 0.001, outline[2].y + 0.002, Color(0.5, 0.5, 0.55))
			k.stroke(body, [Vector2(0, 0.4), Vector2(0, 0.2), Vector2(0, outline[0].y + 0.01)], 0.014, CREAM, 0.004, 1.0)
			if pattern == 0: # hexagonal crest across the back
				for ring: Array in [[0.058, light], [0.044, color], [0.03, accent]]:
					k.decal(body, MeshKit.oval(Vector2(0, 0.165), ring[0], ring[0], 30, 6), ring[1], 0.0065 - ring[0] * 0.07, Color.TRANSPARENT, 1.0)
			elif pattern == 1: # three rising bars
				for i in 3:
					k.stroke(body, [Vector2(-0.06 + i * 0.045, 0.13), Vector2(-0.04 + i * 0.045, 0.2 + i * 0.012)], 0.02, accent if i == 1 else light, 0.003, 0.9, 1.0)
			_seam(k, body, [Vector2(-0.128, 0.018), Vector2(0.0, 0.014), Vector2(0.128, 0.018)], color)
			for s: float in [-1.0, 1.0]:
				k.stroke(body, [Vector2(s * 0.052, 0.112), Vector2(s * 0.09, 0.04)], 0.017, yoke, 0.004, 1.0)
				k.stroke(body, [Vector2(s * 0.042, 0.108), Vector2(s * 0.08, 0.036)], 0.007, light, 0.005, 1.0)
				_fold(k, body, [Vector2(s * 0.125, 0.062), Vector2(s * 0.075, 0.032), Vector2(s * 0.02, 0.04)], color)
				_fold(k, body, [Vector2(s * 0.135, 0.225), Vector2(s * 0.1, 0.165), Vector2(s * 0.09, 0.09)], color)
			for s: float in [-1.0, 1.0]:
				if (s > 0.0) == (folds == 1): # hangs from the shoulder on this side and slumps on the other
					_crease(k, body, [Vector2(s * 0.12, 0.24), Vector2(s * 0.075, 0.17), Vector2(s * 0.05, 0.075)], color, -1.0, 0.012)
				else:
					_crease(k, body, [Vector2(s * 0.13, 0.05), Vector2(s * 0.085, 0.012), Vector2(s * 0.03, 0.022)], color, -1.0, 0.016)
					_crease(k, body, [Vector2(s * 0.135, 0.17), Vector2(s * 0.11, 0.135), Vector2(s * 0.095, 0.09)], color, -1.0, 0.01)
			k.ball(Vector3(0, 0.33, -0.122), Vector3(0.008, 0.013, 0.007), BRASS, V, 8)
			k.torus(MeshKit.at(Vector3(0, 0.425, 0.004), Vector3(8, 0, 0)), 0.068, 0.026, color, 1.05, 0.98, 22)
			# Hood resting on the shoulders.
			k.tube([Vector3(-0.11, 0.4, 0.03), Vector3(-0.07, 0.375, 0.115), Vector3(0, 0.352, 0.145), Vector3(0.07, 0.375, 0.115), Vector3(0.11, 0.4, 0.03)], [0.022, 0.044, 0.052, 0.044, 0.022], color, 0.8, Vector3.UP, 12)
		"tshirt":
			# Loose tee with a contrast collar and rolled hem: chest block, stripes, a chest print or contrast sleeves.
			var outline: PackedVector2Array = [Vector2(0, -0.085), Vector2(0.15, -0.085), Vector2(0.152, -0.06), Vector2(0.137, 0.03), Vector2(0.13, 0.15), Vector2(0.135, 0.19), Vector2(0.148, 0.29), Vector2(0.137, 0.36), Vector2(0.078, 0.412), Vector2(0.046, 0.428), Vector2(0, 0.428)]
			if tucked:
				outline[0] = Vector2(0, -0.022)
				outline[1] = Vector2(0.108, -0.022)
				outline[2] = Vector2(0.118, 0.002)
				pattern = 2 if pattern == 1 else pattern
			var cloth: Color = [CREAM, light, color, CREAM][pattern]
			var bands: Array = [color, color, CREAM, CREAM, color, color, color, color, light, light]
			if pattern == 1:
				outline = [Vector2(0, -0.085), Vector2(0.15, -0.085), Vector2(0.152, -0.06), Vector2(0.146, -0.02), Vector2(0.141, 0.01), Vector2(0.136, 0.05), Vector2(0.133, 0.08), Vector2(0.13, 0.12), Vector2(0.13, 0.15), Vector2(0.135, 0.19), Vector2(0.1385, 0.22), Vector2(0.1445, 0.26), Vector2(0.148, 0.29), Vector2(0.137, 0.36), Vector2(0.078, 0.412), Vector2(0.046, 0.428), Vector2(0, 0.428)]
				bands = [color, color, light, color, light, color, light, color, light, color, light, color, light, light, color, color]
			elif pattern == 2:
				bands = [color, color, color, color, color, color, color, color, light, light]
			elif pattern == 3:
				bands = [CREAM, CREAM, CREAM, CREAM, CREAM, CREAM, CREAM, CREAM, color, color]
			var tee := k.lathe(outline, color, Transform3D.IDENTITY, 1, 0.78, 4 if pattern != 1 else 2, bands, 24)
			k.torus(MeshKit.at(Vector3(0, 0.421, 0.0), Vector3(3, 0, 0)), 0.057, 0.0105, (color if pattern != 3 else CREAM).darkened(0.3), 1.06, 0.84, 16)
			if pattern == 2: # a sun over two waves
				k.decal(tee, MeshKit.oval(Vector2(0, 0.225), 0.036, 0.036), accent, 0.003)
				for i in 2:
					k.stroke(tee, [Vector2(-0.056, 0.2 - i * 0.02), Vector2(-0.03, 0.211 - i * 0.02), Vector2(0.0, 0.198 - i * 0.02), Vector2(0.03, 0.211 - i * 0.02), Vector2(0.056, 0.2 - i * 0.02)], 0.009, light, 0.0055, 0.4)
			for side: float in [-1.0, 1.0]:
				_fold(k, tee, [Vector2(-0.122, 0.112), Vector2(-0.082, 0.066), Vector2(-0.066, 0.006)], cloth, side, 0.003, 0.012)
				_fold(k, tee, [Vector2(0.118, 0.12), Vector2(0.09, 0.078), Vector2(0.044, 0.062)], cloth, side, 0.003, 0.011)
				if not tucked:
					_fold(k, tee, [Vector2(0.112, 0.008), Vector2(0.055, -0.018), Vector2(-0.004, -0.008)], cloth, side, 0.003, 0.012)
					_fold(k, tee, [Vector2(-0.106, -0.022), Vector2(-0.07, -0.04), Vector2(-0.034, -0.034)], cloth, side, 0.003, 0.01)
					_seam(k, tee, [Vector2(-0.13, -0.061), Vector2(0.0, -0.064), Vector2(0.13, -0.061)], cloth, side)
				for s: float in [-1.0, 1.0]: # pulls from the armpits, where the cloth is always the upper colour
					_fold(k, tee, [Vector2(s * 0.132, 0.275), Vector2(s * 0.1, 0.247), Vector2(s * 0.082, 0.205)], cloth if pattern != 0 else color, side, 0.003, 0.012)
			for s: float in [-1.0, 1.0]:
				_fold(k, tee, [Vector2(s * 0.04, 0.35), Vector2(s * 0.058, 0.3), Vector2(s * 0.05, 0.245)], cloth if pattern != 0 else color, 1.0, 0.003, 0.01)
		"blazer":
			# Open blazer over a shirt and tie.
			var knitted := accent if pattern == 2 else accent.lerp(CREAM, 0.35)
			var shirt := k.lathe(trunk, WHITE if pattern == 0 else knitted, Transform3D.IDENTITY, 1.0, 0.74, 4, [], 24)
			if pattern == 0:
				k.stroke(shirt, [Vector2(0, 0.4), Vector2(0, 0.25), Vector2(0, 0.06)], 0.034, accent.darkened(0.15), 0.004, 0.5)
			else: # a rolled neck instead of the tie
				k.torus(MeshKit.at(Vector3(0, 0.436, 0.004), Vector3(5, 0, 0)), 0.045, 0.017, knitted, 1.05, 1.0, 18)
				_crease(k, shirt, [Vector2(-0.03, 0.2), Vector2(0.0, 0.185), Vector2(0.032, 0.196)], knitted)
				_crease(k, shirt, [Vector2(0.03, 0.12), Vector2(0.0, 0.104), Vector2(-0.03, 0.112)], knitted)
			var coat := _shell(k, color, [Vector2(0.16, -0.13), Vector2(0.146, -0.04), Vector2(0.125, 0.06), Vector2(0.138, 0.18), Vector2(0.155, 0.3), Vector2(0.144, 0.372), Vector2(0.078, 0.43)], 1.0, 0.8, 172.0, 152.0, true)
			for s: float in [-1.0, 1.0]:
				k.plate([Vector2(0, 0), Vector2(s * 0.05, 0.0), Vector2(s * 0.064, -0.09), Vector2(s * 0.04, -0.105), Vector2(-s * 0.004, -0.27)], 0.014, dark, MeshKit.at(Vector3(s * 0.022, 0.41, -0.1), Vector3(-9, -s * 14, 0)), 2, 0.004)
			k.ball(Vector3(0.018, 0.075, -0.106), Vector3(0.01, 0.01, 0.006), BRASS, V, 8)
			_back(k, coat, color, 0.009, folds)
			_seam(k, coat, [Vector2(0, 0.41), Vector2(0.002, 0.2), Vector2(0, -0.035)], color, 1.0, 0.009)
			k.stroke(coat, [Vector2(0, -0.03), Vector2(0.002, -0.08), Vector2(0.004, -0.127)], 0.013, dark.darkened(0.35), 0.0095, 0.35, 1.0)
			_seam(k, coat, [Vector2(-0.142, -0.112), Vector2(0, -0.112), Vector2(0.142, -0.112)], color, 1.0, 0.009)
			for s: float in [-1.0, 1.0]:
				k.stroke(coat, [Vector2(s * 0.074, -0.012), Vector2(s * 0.13, -0.008)], 0.03, color.darkened(0.34), 0.0095, 1.0)
				k.stroke(coat, [Vector2(s * 0.072, 0.007), Vector2(s * 0.13, 0.011)], 0.007, color.lightened(0.18), 0.0105, 1.0)
				_fold(k, coat, [Vector2(s * 0.138, 0.225), Vector2(s * 0.108, 0.176), Vector2(s * 0.098, 0.1)], color, -1.0, 0.009)
				_fold(k, coat, [Vector2(s * 0.128, 0.05), Vector2(s * 0.1, 0.036), Vector2(s * 0.076, 0.042)], color, -1.0, 0.009, 0.011)
			if accessory != "register": # a pocket square, where that one wears her pin
				k.stroke(coat, [Vector2(-0.114, 0.262), Vector2(-0.074, 0.258)], 0.016, color.darkened(0.34), 0.0095, 0.9)
				k.decal(coat, [Vector2(-0.11, 0.268), Vector2(-0.098, 0.289), Vector2(-0.09, 0.274), Vector2(-0.082, 0.284), Vector2(-0.077, 0.265)], WHITE, 0.0105)
			# The collar that the lapels grow out of, folded down round the back of the neck.
			k.torus(MeshKit.at(Vector3(0, 0.421, 0.004), Vector3(8, 0, 0)), 0.068, 0.0175, dark, 1.08, 0.95, 16)
		"apron":
			var shirt := k.lathe(trunk, CREAM, Transform3D.IDENTITY, 1.04, 0.76, 4, [bottom, bottom], 24) # tucked in
			k.decal(shirt, [Vector2(-0.03, 0.408), Vector2(0, 0.412), Vector2(0.03, 0.408), Vector2(0.014, 0.375), Vector2(0.0, 0.345), Vector2(-0.014, 0.375)], skin, 0.002)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.075, 0.26, -0.106), Vector3(s * 0.08, 0.34, -0.1), Vector3(s * 0.08, 0.395, -0.055), Vector3(s * 0.078, 0.418, 0.0), Vector3(s * 0.07, 0.385, 0.066), Vector3(s * 0.03, 0.26, 0.113), Vector3(-s * 0.06, 0.09, 0.088)], [0.014, 0.014, 0.014, 0.014, 0.014, 0.014, 0.014], color, 0.5, Vector3.BACK, 8)
			_back(k, shirt, CREAM, 0.0025, folds)
			for s: float in [-1.0, 1.0]:
				_fold(k, shirt, [Vector2(s * 0.132, 0.25), Vector2(s * 0.106, 0.2), Vector2(s * 0.1, 0.13)], CREAM, -1.0)
			# Bib and skirt of the apron as shells over the shirt.
			var bib := _shell(k, color, [Vector2(0.112, 0.02), Vector2(0.121, 0.12), Vector2(0.139, 0.27)], 1.05, 0.8, 50.0, 38.0)
			k.stroke(bib, [Vector2(-0.036, 0.185), Vector2(-0.034, 0.128), Vector2(0.034, 0.128), Vector2(0.036, 0.185)], 0.0055, dark, 0.009, 0.8)
			_seam(k, bib, [Vector2(-0.07, 0.252), Vector2(0, 0.252), Vector2(0.07, 0.252)], color, -1.0, 0.009)
			_fold(k, bib, [Vector2(-0.082, 0.1), Vector2(-0.048, 0.082), Vector2(-0.012, 0.088)], color, -1.0, 0.009, 0.011)
			k.lathe([Vector2(0.105, 0.0), Vector2(0.121, 0.005), Vector2(0.121, 0.045), Vector2(0.108, 0.05)], dark, Transform3D.IDENTITY, 1, 0.82, 2, [], 24)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 0.025, 0.1), Vector3(s * 0.05, 0.045, 0.125), Vector3(s * 0.07, 0.02, 0.118)], [0.01, 0.024, 0.016], dark, 0.5, Vector3.BACK, 8)
		_:
			var tails: PackedVector2Array = [Vector2(0, -0.01), Vector2(0.112, -0.01), Vector2(0.114, 0.01)] if tucked else [Vector2(0, -0.1), Vector2(0.16, -0.1), Vector2(0.15, -0.03)]
			tails.append_array([Vector2(0.115, 0.035), Vector2(0.126, 0.16), Vector2(0.148, 0.29), Vector2(0.138, 0.368), Vector2(0.075, 0.42), Vector2(0, 0.43)])
			var body := k.lathe(tails, color, Transform3D.IDENTITY, 1, 0.8, 4, [], 26)
			k.lathe([Vector2(0.105, -0.004), Vector2(0.131, 0.002), Vector2(0.127, 0.036), Vector2(0.108, 0.042)], INK, Transform3D.IDENTITY, 1, 0.81, 2, [], 24)
			k.ball(Vector3(0, 0.019, -0.107), Vector3(0.018, 0.015, 0.008), BRASS, V, 10)
			k.torus(MeshKit.at(Vector3(0, 0.427, 0.004), Vector3(6, 0, 0)), 0.053, 0.017, dark, 1.05, 1, 20)
			k.stroke(body, [Vector2(0, 0.41), Vector2(0, 0.2), Vector2(0, 0.045)], 0.01, dark, 0.003, 1.0)
			for s: float in [-1.0, 1.0]:
				_crease(k, body, [Vector2(s * 0.11, 0.085), Vector2(s * 0.07, 0.06), Vector2(s * 0.03, 0.065)], color)
				_crease(k, body, [Vector2(s * 0.13, 0.22), Vector2(s * 0.1, 0.18), Vector2(s * 0.085, 0.12)], color)
				if not tucked:
					for side: float in [-1.0, 1.0]:
						_fold(k, body, [Vector2(s * 0.07, -0.018), Vector2(s * 0.078, -0.06), Vector2(s * 0.082, -0.095)], color, side, 0.0025, 0.012)
			_back(k, body, color, 0.0025, folds)
			_seam(k, body, [Vector2(-0.122, 0.318), Vector2(-0.05, 0.296), Vector2(0.05, 0.296), Vector2(0.122, 0.318)], color)
			_seam(k, body, [Vector2(0, 0.292), Vector2(0.001, 0.16), Vector2(0, 0.045)], color)
			for i in 4:
				k.ball(body.point(Vector2(0.024, 0.355 - i * 0.078), -1.0), Vector3.ONE * 0.0095, BRASS, V, 8)
			for s: float in [-1.0, 1.0]:
				k.plate([Vector2(0, 0), Vector2(s * 0.075, -0.012), Vector2(s * 0.068, -0.055), Vector2(s * 0.016, -0.075)], 0.012, light, MeshKit.at(Vector3(s * 0.006, 0.418, -0.088), Vector3(-34, -s * 16, 0)), 2, 0.004)
			k.stroke(body, [Vector2(-0.095, 0.27), Vector2(-0.05, 0.268)], 0.02, light, 0.004, 1.0)
	match accessory:
		"scarf":
			k.torus(MeshKit.at(Vector3(0, 0.432, 0.0), Vector3(6, 0, 0)), 0.078, 0.034, accent, 1.1, 1.05, 26, 0.12, 5)
			k.tube([Vector3(-0.05, 0.42, 0.085), Vector3(-0.075, 0.3, 0.16), Vector3(-0.06, 0.14, 0.185), Vector3(-0.09, 0.02, 0.2)], [0.024, 0.036, 0.04, 0.044], accent, 0.3, Vector3.BACK, 10)
			k.tube([Vector3(-0.071, 0.09, 0.19), Vector3(-0.08, 0.055, 0.196)], [0.045, 0.046], CREAM, 0.33, Vector3.BACK, 10, 2)
			k.tube([Vector3(0.045, 0.425, -0.08), Vector3(0.062, 0.34, -0.135), Vector3(0.056, 0.23, -0.15)], [0.024, 0.034, 0.038], accent, 0.32, Vector3.BACK, 10)
		"backpack":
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
			k.plate(MeshKit.oval(Vector2.ZERO, 0.021, 0.021, 0, 6), 0.012, accent, MeshKit.at(Vector3(0.0, 0.132, 0.276)), 1, 0.003)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.085, 0.37, 0.12), Vector3(s * 0.095, 0.41, 0.02), Vector3(s * 0.098, 0.34, -0.105), Vector3(s * 0.108, 0.2, -0.118), Vector3(s * 0.135, 0.1, 0.0), Vector3(s * 0.1, 0.1, 0.13)], [0.016, 0.016, 0.016, 0.016, 0.014, 0.014], pack.darkened(0.42), 0.5, Vector3.BACK, 8)
		"satchel":
			# Strap over the right shoulder, bag resting behind the left hip.
			var hide := Color("8a5a3c")
			k.tube([Vector3(0.075, 0.4, 0.052), Vector3(0.094, 0.414, 0.0), Vector3(0.072, 0.37, -0.108), Vector3(-0.02, 0.22, -0.133), Vector3(-0.118, 0.07, -0.098), Vector3(-0.166, -0.01, 0.02)], [0.013, 0.013, 0.013, 0.013, 0.013, 0.013], hide.darkened(0.25), 0.4, Vector3.BACK, 8, 3)
			k.tube([Vector3(0.094, 0.414, 0.0), Vector3(0.062, 0.36, 0.118), Vector3(-0.03, 0.2, 0.138), Vector3(-0.11, 0.06, 0.13)], [0.013, 0.013, 0.013, 0.013], hide.darkened(0.25), 0.4, Vector3.BACK, 8, 3)
			k.rbox(Vector3(-0.1, -0.03, 0.152), Vector3(0.2, 0.16, 0.066), 0.02, hide, Vector3(0, -18, 0))
			k.rbox(Vector3(-0.106, 0.014, 0.172), Vector3(0.208, 0.09, 0.05), 0.016, hide.lightened(0.12), Vector3(0, -18, 0))
			k.rbox(Vector3(-0.115, -0.034, 0.196), Vector3(0.03, 0.034, 0.012), 0.004, BRASS, Vector3(0, -18, 0))
		"creel":
			# A fisher's basket: strap over the left shoulder, wicker resting behind the right hip.
			var wicker := Color("c9a25e")
			k.tube([Vector3(-0.075, 0.4, 0.052), Vector3(-0.094, 0.414, 0.0), Vector3(-0.072, 0.37, -0.108), Vector3(0.02, 0.22, -0.133), Vector3(0.118, 0.07, -0.098), Vector3(0.166, -0.01, 0.02)], [0.012, 0.012, 0.012, 0.012, 0.012, 0.012], wicker.darkened(0.45), 0.4, Vector3.BACK, 8, 3)
			k.tube([Vector3(-0.094, 0.414, 0.0), Vector3(-0.062, 0.36, 0.118), Vector3(0.03, 0.2, 0.138), Vector3(0.11, 0.06, 0.13)], [0.012, 0.012, 0.012, 0.012], wicker.darkened(0.45), 0.4, Vector3.BACK, 8, 3)
			k.rbox(Vector3(0.1, -0.04, 0.16), Vector3(0.2, 0.17, 0.1), 0.03, wicker, Vector3(0, 18, 0))
			for band: float in [-0.085, -0.04, 0.005]:
				k.rbox(Vector3(0.1, band, 0.162), Vector3(0.206, 0.012, 0.106), 0.005, wicker.darkened(0.2), Vector3(0, 18, 0))
			k.rbox(Vector3(0.1, 0.052, 0.16), Vector3(0.21, 0.028, 0.11), 0.012, wicker.darkened(0.3), Vector3(0, 18, 0))
			k.rbox(Vector3(0.115, 0.03, 0.215), Vector3(0.03, 0.05, 0.012), 0.004, Color("8a5a3c"), Vector3(0, 18, 0))
		"camera":
			# A box camera on a strap round the neck, lens to the front.
			var box := Color("3a2e2a")
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.05, 0.41, 0.06), Vector3(s * 0.075, 0.4, -0.02), Vector3(s * 0.062, 0.3, -0.125), Vector3(s * 0.05, 0.2, -0.15)], [0.009, 0.009, 0.009, 0.009], Color("8a5a3c"), 0.4, Vector3.BACK, 8, 3)
			k.rbox(Vector3(0, 0.15, -0.172), Vector3(0.14, 0.1, 0.075), 0.012, box)
			k.rbox(Vector3(0, 0.15, -0.214), Vector3(0.066, 0.066, 0.02), 0.01, BRASS)
			k.rbox(Vector3(0, 0.15, -0.228), Vector3(0.04, 0.04, 0.012), 0.008, Color("1d2a33"))
			k.rbox(Vector3(0.042, 0.208, -0.172), Vector3(0.03, 0.02, 0.03), 0.006, BRASS)
		"register":
			_register(k)


## What Luna wears over the blazer: the moon on her left lapel, which is also a winding key, and a belt with the tools of
## her round, the Register among them.
static func _register(k: MeshKit) -> void:
	var gold := Color("f0bd4a")
	var hide := Color("7a4f35")
	var old := k.base
	k.base = old * MeshKit.at(Vector3(-0.071, 0.335, -0.129), Vector3(-9, 16, 0))
	var moon := PackedVector3Array()
	for i in 9: # open to the upper right, thin at the horns
		moon.append(Vector3(cos(deg_to_rad(75 + i * 33.75)), sin(deg_to_rad(75 + i * 33.75)), 0) * 0.017)
	k.tube(moon, [0.001, 0.0036, 0.0056, 0.0072, 0.0078, 0.0072, 0.0056, 0.0036, 0.001], gold, 0.6, Vector3.BACK, 8, 2)
	k.tube([Vector3(0, -0.02, 0), Vector3(0, -0.05, 0)], [0.0032, 0.0032], gold, 1.0, Vector3.BACK, 7, 1)
	for y: float in [-0.036, -0.047]:
		k.tube([Vector3(0, y, 0), Vector3(0.011, y, 0)], [0.003, 0.003], gold, 1.0, Vector3.BACK, 6, 1)
	k.base = old
	k.lathe([Vector2(0.12, 0.03), Vector2(0.141, 0.034), Vector2(0.139, 0.062), Vector2(0.118, 0.066)], hide, Transform3D.IDENTITY, 1, 0.82, 2, [], 26)
	k.rbox(Vector3(0, 0.048, -0.118), Vector3(0.036, 0.032, 0.01), 0.004, BRASS)
	k.rbox(Vector3(0, 0.048, -0.122), Vector3(0.02, 0.016, 0.006), 0.002, hide.darkened(0.3))
	# Winding keys on a ring, each with its own bow, short of the thigh.
	for one: Array in [[-0.055, -0.012, 9.0, -0.129], [-0.076, -0.02, -4.0, -0.122], [-0.096, -0.006, -14.0, -0.11]]:
		k.base = old * MeshKit.at(Vector3(one[0], 0.032, one[3]), Vector3(0, 28, one[2]))
		for s: float in [-1.0, 1.0]:
			k.torus(MeshKit.at(Vector3(s * 0.0085, -0.012, 0), Vector3(90, 0, 0)), 0.0075, 0.0028, BRASS, 1.0, 1.0, 10)
		k.tube([Vector3(0, -0.012, 0), Vector3(0, -0.056 + one[1], 0)], [0.0034, 0.0034], BRASS, 1.0, Vector3.BACK, 6, 1)
		k.rbox(Vector3(0.006, -0.05 + one[1], 0), Vector3(0.012, 0.012, 0.005), 0.001, BRASS)
	k.base = old
	# The notebook in its loop on the right hip: worn corners, a strap, and 11:11 on the cover.
	k.base = old * MeshKit.at(Vector3(0.094, -0.012, -0.129), Vector3(4, -34, -4))
	k.rbox(Vector3(0, 0, 0.002), Vector3(0.082, 0.112, 0.016), 0.002, Color("efe3c4"))
	for z: float in [-0.0085, 0.0125]:
		k.rbox(Vector3(0, 0, z), Vector3(0.09, 0.12, 0.005), 0.002, Color("2f6f78"))
	k.rbox(Vector3(-0.0435, 0, 0.002), Vector3(0.008, 0.12, 0.025), 0.003, Color("24545c"))
	k.rbox(Vector3(0.004, 0.014, -0.0118), Vector3(0.062, 0.042, 0.003), 0.001, CREAM)
	for x: float in [-0.017, -0.007, 0.015, 0.025]:
		k.rbox(Vector3(x, 0.014, -0.0138), Vector3(0.0036, 0.022, 0.002), 0.0005, INK)
	for y: float in [0.009, 0.019]:
		k.rbox(Vector3(0.004, y, -0.0138), Vector3(0.0036, 0.0036, 0.002), 0.0005, INK)
	for corner: Vector2 in [Vector2(0.039, 0.054), Vector2(0.039, -0.054)]:
		k.rbox(Vector3(corner.x, corner.y, -0.0085), Vector3(0.014, 0.014, 0.007), 0.002, BRASS)
	k.rbox(Vector3(0.004, -0.032, 0.002), Vector3(0.096, 0.012, 0.029), 0.002, hide)
	k.rbox(Vector3(0, 0.062, 0.01), Vector3(0.03, 0.05, 0.006), 0.002, hide)
	# And the pencil, behind it.
	k.tube([Vector3(0.058, -0.03, 0.006), Vector3(0.058, 0.07, 0.006)], [0.0055, 0.0055], Color("e0a23c"), 1.0, Vector3.BACK, 6, 1)
	k.tube([Vector3(0.058, 0.07, 0.006), Vector3(0.058, 0.086, 0.006)], [0.0055, 0.0008], CREAM, 1.0, Vector3.BACK, 6, 1)
	k.base = old


## Open coat: a shell with a gap at the front and a contrasting lapel. It ends in a flared hem at the seat, or at
## the waist over a skirt; with "tails" its edge turns in under the panels that hang from the thighs, see _tail().
static func _coat(k: MeshKit, color: Color, trim: Color, band: Color, pattern: int, folds: int, end: String) -> void:
	var hem: float = {"short": -0.075, "seat": -0.11, "tails": -0.086}[end]
	var profile: PackedVector2Array = [Vector2(0.165, hem), Vector2(0.15, hem * 0.45)]
	if end == "tails":
		profile = [Vector2(0.112, hem), Vector2(0.137, -0.068), Vector2(0.144, -0.035)]
	profile.append_array([Vector2(0.133, 0.05), Vector2(0.142, 0.18), Vector2(0.158, 0.3), Vector2(0.148, 0.375), Vector2(0.078, 0.432)])
	var cloth := _shell(k, color, profile, 1.0, 0.8, 152.0, 158.0, true)
	_back(k, cloth, color, 0.009, folds)
	_seam(k, cloth, [Vector2(0, 0.41), Vector2(0.002, 0.15), Vector2(0, -0.03)], color, 1.0, 0.009)
	if pattern > 0 and end != "tails": # a band woven round the hem
		_shell(k, band, [Vector2(0.167, hem + 0.028), Vector2(0.163, hem + 0.056)], 1.0, 0.8, 152.0, 152.0, true)
	if pattern == 2: # a round mark between the shoulders
		k.decal(cloth, MeshKit.oval(Vector2(0, 0.31), 0.034, 0.034), trim, 0.0095, Color.TRANSPARENT, 1.0)
		k.decal(cloth, MeshKit.oval(Vector2(0, 0.31), 0.021, 0.021, 0, 5), color.darkened(0.2), 0.0115, Color.TRANSPARENT, 1.0)
	for s: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		for p: Array in [[profile[0].x, hem + 0.004, 28.0], [profile[1].x, profile[1].y, 27.5], [0.133, 0.05, 26.5], [0.142, 0.18, 25.0], [0.158, 0.3, 23.5], [0.135, 0.385, 24.0], [0.075, 0.44, 48.0], [0.069, 0.446, 115.0], [0.074, 0.447, 178.0]]:
			var a := deg_to_rad(p[2])
			line.append(Vector3(s * sin(a) * p[0], p[1], -cos(a) * p[0] * 0.8 - 0.002))
		k.tube(line, [0.016, 0.016, 0.016, 0.016, 0.017, 0.017, 0.016, 0.015, 0.015], trim, 0.55, Vector3(s * 0.4, 0, -1).normalized(), 8, 3)


## Right half of a long coat from the hips down, open at the front and vented behind. It is drawn on the trunk, to
## match the coat above, and then moved to the thigh. Its top is round about the hip joint, so it turns inside the
## coat without opening a gap.
static func _tail(k: MeshKit, color: Color, accent: Color, pattern: int, build: String, size: Dictionary) -> void:
	const HEM := -0.27
	const BACK := 1.5
	const FRONT := 152.0
	var trim := color.lerp(CREAM, 0.75)
	var first := k.verts.size()
	var half := (FRONT - BACK) * 0.5
	var middle := (FRONT + BACK) * 0.5
	var cloth := _shell(k, color, [Vector2(0.185, HEM), Vector2(0.165, -0.13), Vector2(0.147, -0.05), Vector2(0.11, 0.03), Vector2(0.02, 0.068)], 1.0, 0.8, half, half, true, middle, 11)
	for fold: Array in [[0.045, -0.06, 0.8], [0.1, -0.04, 1.0]]:
		_fold(k, cloth, [Vector2(fold[0] * 0.8, fold[1]), Vector2(fold[0] * 0.95, HEM * 0.55), Vector2(fold[0] * 1.15, HEM + 0.012)], color, 1.0, 0.009, 0.017 * fold[2])
	if pattern > 0:
		_shell(k, accent if pattern == 1 else trim, [Vector2(0.187, HEM + 0.028), Vector2(0.185, HEM + 0.056)], 1.0, 0.8, half, half, true, middle, 11)
	for turn: float in [82.0, 126.0]: # soft pleats
		var a := deg_to_rad(turn)
		var drop := PackedVector3Array()
		for q: Array in [[0.146, -0.06], [0.164, -0.13], [0.183, HEM + 0.02]]:
			drop.append(Vector3(sin(a) * q[0], q[1], -cos(a) * q[0] * 0.8))
		k.tube(drop, [0.002, 0.01, 0.013], color.darkened(0.22), 0.75, Vector3(sin(a), 0, -cos(a)), 6, 3)
	var edge := PackedVector3Array()
	for p: Array in [[0.185, HEM + 0.004], [0.165, -0.13], [0.147, -0.05], [0.125, 0.0]]:
		var a := deg_to_rad(28.0)
		edge.append(Vector3(sin(a) * p[0], p[1], -cos(a) * p[0] * 0.8 - 0.002))
	k.tube(edge, [0.016, 0.016, 0.016, 0.012], trim, 0.55, Vector3(0.4, 0, -1).normalized(), 8, 3)
	_figure(k, build, first)
	var side := signf(k.base.basis.x.x)
	for i in range(first, k.verts.size()):
		k.verts[i] = (k.verts[i] * size.trunk + Vector3(-side * size.hip, 0.05, 0)) / size.leg


## The same half when seated: it lies over the top of the thigh and falls off its outer side.
static func _lap(k: MeshKit, color: Color, trim: Color) -> void:
	var cloth: PackedVector2Array = [Vector2(0.08, -0.225), Vector2(0.081, -0.15), Vector2(0.084, -0.05), Vector2(0.07, 0.02)]
	_shell(k, color, cloth, 1.0, 1.06, 62.0, 66.0, true, 136.0, 10)
	_shell(k, trim, [Vector2(0.0825, -0.232), Vector2(0.0835, -0.205)], 1.0, 1.06, 63.0, 63.0, true, 136.0, 10)


## Curved sheet with thickness. It covers `spread` degrees each side of its centre:
## the back for coats, the front for aprons, or `centre` degrees round from the back. Details painted on what it returns need a lift over 6 mm. Spread goes from `low` at the hem to `high` at the top.
static func _shell(k: MeshKit, color: Color, profile: PackedVector2Array, sx: float, sz: float, low: float, high: float, back := false, centre := 0.0, segs := 20) -> MeshKit.Surf:
	var ring := PackedVector2Array()
	var last := profile.size() - 1
	for i in last:
		for s in 3:
			ring.append(profile[i].cubic_interpolate(profile[i + 1], profile[maxi(i - 1, 0)], profile[mini(i + 2, last)], s / 3.0))
	ring.append(profile[last])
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
			var a := lerpf(-spread, spread, clampf(u, 0.0, 1.0)) + deg_to_rad(centre if back else 180.0)
			var out := Vector3(sin(a) / sx * t.y, -t.x, cos(a) / sz * t.y).normalized()
			var side := 1.0 if outer else -1.0
			var p := Vector3(sin(a) * ring[q].x * sx, ring[q].y, cos(a) * ring[q].x * sz)
			pts.append(p + out * half * side * (1.0 if edge == 0.0 else 0.0))
			nrm.append((out * side + Vector3.UP * edge * 2.0).normalized())
	k.grid(pts, nrm, rows + 2, 2 * segs + 3, color, Transform3D.IDENTITY)
	var surf := MeshKit.Surf.new()
	surf.ring = ring
	surf.sx = sx
	surf.sz = sz
	surf.xf = Transform3D.IDENTITY
	return surf


## Apron skirt on its own joint so it rides the leading leg.
static func _skirt(k: MeshKit, top: String, color: Color, kind: String, bottom: Color, lap := {}) -> void:
	if kind == "skirt":
		# Pleated skirt: alternating tones with a pale hem line.
		var cloth := k.lathe([Vector2(0.2, -0.262), Vector2(0.232, -0.268), Vector2(0.228, -0.245), Vector2(0.225, -0.235), Vector2(0.176, -0.11), Vector2(0.114, 0.0), Vector2(0.098, 0.03), Vector2(0, 0.03)], bottom, Transform3D.IDENTITY, 1.0, 0.86, 2, [bottom, bottom, bottom.lerp(CREAM, 0.7)], 24)
		for side: float in [-1.0, 1.0]:
			for i in 5:
				var x := (i - 2) * 0.055
				k.stroke(cloth, [Vector2(x * 0.72, -0.03), Vector2(x * 1.05, -0.13), Vector2(x * 1.35, -0.232)], 0.014, bottom.darkened(0.3), 0.003, 0.2, side)
	if top != "apron":
		return
	if not lap.is_empty():
		_apron_lap(k, color, lap)
		return
	var dark := color.darkened(0.22)
	_shell(k, color, [Vector2(0.19, -0.31), Vector2(0.165, -0.15), Vector2(0.12, 0.02)], 1.02, 0.86, 72.0, 80.0)
	k.plate([Vector2(-0.05, 0.03), Vector2(0.05, 0.03), Vector2(0.044, -0.035), Vector2(-0.044, -0.035)], 0.012, dark, MeshKit.at(Vector3(0, -0.09, -0.143), Vector3(-12, 0, 0)), 3, 0.004)


## Right half of an apron split for walking, on its thigh like a coat tail, see _tail(). The halves lap over each
## other in the middle, the left one outside.
static func _apron_half(k: MeshKit, color: Color, size: Dictionary) -> void:
	var first := k.verts.size()
	var side := signf(k.base.basis.x.x)
	var out := 0.0 if side > 0.0 else 0.008
	var dark := color.darkened(0.24)
	var cloth := _shell(k, color, [Vector2(0.186 + out, -0.31), Vector2(0.162 + out, -0.15), Vector2(0.124 + out, 0.0), Vector2(0.08, 0.05)], 1.02, 0.86, 46.0, 46.0, true, 147.0, 11)
	k.decal(cloth, [Vector2(0.038, -0.075), Vector2(0.108, -0.075), Vector2(0.106, -0.14), Vector2(0.092, -0.158), Vector2(0.054, -0.158), Vector2(0.04, -0.14)], dark, 0.0085)
	k.stroke(cloth, [Vector2(0.036, -0.079), Vector2(0.072, -0.081), Vector2(0.11, -0.079)], 0.015, color.lightened(0.2), 0.01, 1.0)
	k.stroke(cloth, [Vector2(-0.016, -0.293), Vector2(0.09, -0.293), Vector2(0.174, -0.293)], 0.018, dark, 0.0085, 1.0)
	_fold(k, cloth, [Vector2(0.018, -0.12), Vector2(0.024, -0.2), Vector2(0.02, -0.27)], color, -1.0, 0.0085)
	_fold(k, cloth, [Vector2(0.122, -0.16), Vector2(0.132, -0.22), Vector2(0.128, -0.272)], color, -1.0, 0.0085, 0.012)
	for i in range(first, k.verts.size()):
		k.verts[i] = (k.verts[i] * size.pelvis + Vector3(-side * size.hip, 0.05, 0)) / size.leg


## Apron of somebody seated, thighs level and forward: from the waist over both legs, sinking between them and
## falling a little at the sides and at the hem.
static func _apron_lap(k: MeshKit, color: Color, size: Dictionary) -> void:
	const COLUMNS := 16
	const ROWS := 9
	const THICK := 0.009
	var top: Array[PackedVector3Array] = []
	for i in ROWS:
		var v := float(i) / (ROWS - 1)
		var along := lerpf(0.09, 0.345, v)
		var hip: float = size.hip + along * 0.05
		var r: float = lerpf(0.078, 0.066, v) * size.leg.x + 0.007
		var line := PackedVector3Array()
		for j in COLUMNS + 1:
			var u := 2.0 * j / COLUMNS - 1.0
			var q := absf(u)
			var p := Vector2(hip * q / 0.45, r - 0.016 * (1.0 - smoothstep(0.0, 0.45, q)) * smoothstep(0.1, 0.6, v))
			if q > 0.45:
				var a := (q - 0.45) / 0.55 * deg_to_rad(82.0)
				p = Vector2(hip + r * sin(a), r * cos(a))
			var over := Vector3(p.x * signf(u), p.y - 0.05 - 0.02 * pow(v, 4.0), -along)
			# The first rows leave the waistband and turn at the hip.
			var round_ := deg_to_rad(74.0) * u
			var waist := Vector3(sin(round_) * 0.121 * size.trunk.x, 0.026, -cos(round_) * 0.1 * size.trunk.z)
			line.append(waist.lerp(over, smoothstep(-0.05, 0.3, v)))
		top.append(line)
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	for i in range(-1, ROWS + 1):
		var row := clampi(i, 0, ROWS - 1)
		var rim := -1.0 if i < 0 else 1.0 if i == ROWS else 0.0
		for j in 2 * COLUMNS + 3:
			var outer := j <= COLUMNS or j == 2 * COLUMNS + 2
			var c := 0 if j == 2 * COLUMNS + 2 else j if outer else 2 * COLUMNS + 1 - j
			var across := top[row][mini(c + 1, COLUMNS)] - top[row][maxi(c - 1, 0)]
			var down := top[mini(row + 1, ROWS - 1)][c] - top[maxi(row - 1, 0)][c]
			var out := across.cross(down).normalized()
			if out.y < 0.0 and absf(out.y) > 0.05:
				out = -out
			var lift := 0.0 if rim != 0.0 else 0.5 if outer else -0.5
			pts.append(top[row][c] + out * THICK * lift)
			nrm.append((out * (1.0 if outer else -1.0) + Vector3.FORWARD * rim * 2.0).normalized())
	k.grid(pts, nrm, ROWS + 2, 2 * COLUMNS + 3, color, Transform3D.IDENTITY)


static func _pelvis(k: MeshKit, bottom: Color) -> void:
	var seat := k.lathe([Vector2(0, -0.115), Vector2(0.07, -0.105), Vector2(0.128, -0.05), Vector2(0.122, 0.01), Vector2(0.106, 0.05), Vector2(0, 0.055)], bottom, Transform3D.IDENTITY, 1.04, 0.8, 4, [], 22)
	for s: float in [-1.0, 1.0]: # back pockets
		k.stroke(seat, [Vector2(s * 0.032, -0.004), Vector2(s * 0.035, -0.046), Vector2(s * 0.058, -0.056), Vector2(s * 0.081, -0.046), Vector2(s * 0.084, -0.004)], 0.005, bottom.darkened(0.34), 0.0025, 0.8, 1.0)
	_seam(k, seat, [Vector2(0, 0.045), Vector2(0, -0.02), Vector2(0, -0.09)], bottom)


# --- limbs (built for the right side) ---

static func _upper(k: MeshKit, top: String, color: Color, skin: Color, way := 0) -> void:
	var sleeve: MeshKit.Surf
	var cloth := color
	match top:
		"haori":
			sleeve = k.lathe([Vector2(0, -0.235), Vector2(0.055, -0.235), Vector2(0.068, -0.2), Vector2(0.058, -0.08), Vector2(0.05, 0.0), Vector2(0.034, 0.034), Vector2(0, 0.046)], color, Transform3D.IDENTITY, 0.9, 1.05, 4, [], 16)
		"jacket":
			sleeve = k.lathe([Vector2(0, -0.262), Vector2(0.032, -0.254), Vector2(0.051, -0.222), Vector2(0.053, -0.17), Vector2(0.058, -0.125), Vector2(0.059, -0.07), Vector2(0.058, -0.045), Vector2(0.053, 0.0), Vector2(0.034, 0.038), Vector2(0, 0.044)], color, Transform3D.IDENTITY, 1, 1.05, 4, [color, color, color, color, color, color.lerp(CREAM, 0.75), color.darkened(0.42), color.darkened(0.42), color.darkened(0.42)], 16)
		"tshirt":
			k.lathe([Vector2(0, -0.247), Vector2(0.024, -0.241), Vector2(0.033, -0.212), Vector2(0.036, -0.09)], skin, Transform3D.IDENTITY, 1, 1, 2, [], 14)
			sleeve = k.lathe([Vector2(0.03, -0.13), Vector2(0.056, -0.138), Vector2(0.059, -0.112), Vector2(0.052, 0.0), Vector2(0.034, 0.034), Vector2(0, 0.042)], color, Transform3D.IDENTITY, 1, 1.05, 3, [color.lerp(CREAM, 0.75), color.lerp(CREAM, 0.75)], 16)
		"apron":
			cloth = CREAM
			sleeve = k.lathe([Vector2(0, -0.258), Vector2(0.036, -0.248), Vector2(0.05, -0.205), Vector2(0.05, -0.05), Vector2(0.046, 0.0), Vector2(0.03, 0.036), Vector2(0, 0.04)], CREAM, Transform3D.IDENTITY, 1, 1.05, 4, [], 16)
		_:
			sleeve = k.lathe([Vector2(0, -0.258), Vector2(0.03, -0.249), Vector2(0.044, -0.215), Vector2(0.049, -0.05), Vector2(0.048, 0.0), Vector2(0.032, 0.038), Vector2(0, 0.043)], color, Transform3D.IDENTITY, 1, 1.05, 4, [], 16)
	var fit := Vector2(1.0, 0.55 if top == "tshirt" else 1.0)
	_drape(k, sleeve, [
		[ # Bunched where the elbow bends, taut along the back of the arm.
			[-1.0, 0.016, Vector2(-0.034, -0.2), Vector2(0.0, -0.178), Vector2(0.034, -0.132)],
			[-1.0, 0.011, Vector2(-0.036, -0.158), Vector2(-0.012, -0.146), Vector2(0.012, -0.118)],
			[1.0, 0.011, Vector2(0.03, -0.01), Vector2(0.028, -0.075), Vector2(0.004, -0.15)],
			[1.0, 0.012, Vector2(-0.034, -0.03), Vector2(-0.02, -0.062), Vector2(-0.016, -0.095)]],
		[ # Wound round the arm in one long twist.
			[-1.0, 0.015, Vector2(0.036, -0.015), Vector2(0.012, -0.08), Vector2(-0.032, -0.15)],
			[1.0, 0.015, Vector2(-0.036, -0.06), Vector2(0.0, -0.118), Vector2(0.034, -0.195)],
			[1.0, 0.01, Vector2(-0.028, -0.155), Vector2(-0.006, -0.182), Vector2(0.012, -0.2)],
			[-1.0, 0.01, Vector2(0.03, -0.14), Vector2(0.014, -0.17), Vector2(-0.008, -0.195)]],
		[ # Slack: pulled out of the armpit, rolled above the elbow.
			[-1.0, 0.013, Vector2(-0.03, 0.0), Vector2(-0.034, -0.045), Vector2(-0.018, -0.1)],
			[-1.0, 0.016, Vector2(-0.042, -0.182), Vector2(0.0, -0.2), Vector2(0.042, -0.186)],
			[1.0, 0.013, Vector2(0.036, -0.145), Vector2(0.002, -0.168), Vector2(-0.026, -0.162)],
			[1.0, 0.01, Vector2(0.03, -0.02), Vector2(0.012, -0.065), Vector2(0.016, -0.108)]],
	][way], cloth, fit)


## Lays a set of folds, each [side, width, points...], on a garment. The deep ones, at elbows and knees, also get
## a lit ridge, or they would be lost a few metres away.
static func _drape(k: MeshKit, surf: MeshKit.Surf, folds: Array, color: Color, fit := Vector2.ONE) -> void:
	for fold: Array in folds:
		var line := PackedVector2Array()
		for i in range(2, fold.size()):
			line.append(fold[i] * fit)
		if fold[1] >= 0.0145:
			_fold(k, surf, line, color, fold[0], 0.0025, fold[1] * 1.15)
		else:
			_crease(k, surf, line, color, fold[0], fold[1])


## Painted cloth fold: narrow ones are shallower and so paler.
static func _crease(k: MeshKit, surf: MeshKit.Surf, line: PackedVector2Array, color: Color, side := -1.0, width := 0.0135) -> void:
	var deep := smoothstep(0.007, 0.0155, width)
	k.stroke(surf, line, width, color.darkened(lerpf(0.16, 0.3, deep)).lerp(INK, 0.12 * deep), 0.0025, 0.0, side)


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


static func _fore(k: MeshKit, top: String, color: Color, skin: Color, accent: Color, way := 0, rolled := false) -> void:
	var dark := color.darkened(0.22)
	# Muscle below the elbow, flat narrow wrist with its bone.
	k.lathe([Vector2(0, -0.195), Vector2(0.0195, -0.193), Vector2(0.021, -0.165), Vector2(0.0275, -0.115), Vector2(0.0355, -0.055), Vector2(0.034, 0.0), Vector2(0, 0.034)], skin, Transform3D.IDENTITY, 0.94, 1.08, 4, [], 16)
	k.ball(Vector3(0.012, -0.168, 0.012), Vector3(0.0095, 0.011, 0.0095), skin, V, 8)
	var wrist := k.base
	k.base = wrist * MeshKit.at(Vector3(0, -0.034, 0), V, Vector3(0.86, 0.83, 0.82))
	_hand(k, skin)
	k.base = wrist
	var sleeve: MeshKit.Surf
	match "rolled" if rolled else top:
		"rolled": # turned up twice over the elbow, the lining showing
			k.lathe([Vector2(0.03, -0.074), Vector2(0.048, -0.08), Vector2(0.053, -0.068), Vector2(0.052, -0.046), Vector2(0.048, -0.042), Vector2(0.047, 0.0), Vector2(0.032, 0.032), Vector2(0, 0.044)], color, Transform3D.IDENTITY, 1, 1.05, 3, [color.lerp(CREAM, 0.6), color.lerp(CREAM, 0.6), color.lerp(CREAM, 0.6), dark], 16)
		"haori":
			sleeve = k.lathe([Vector2(0.03, -0.1), Vector2(0.078, -0.13), Vector2(0.094, -0.13), Vector2(0.09, -0.108), Vector2(0.078, -0.04), Vector2(0.06, 0.02), Vector2(0, 0.045)], color, Transform3D.IDENTITY, 0.72, 1.2, 3, [dark, color.lerp(CREAM, 0.75), color.lerp(CREAM, 0.75)], 20)
		"jacket":
			var knit := k.verts.size()
			sleeve = k.lathe([Vector2(0, -0.18), Vector2(0.036, -0.18), Vector2(0.04, -0.155), Vector2(0.057, -0.135), Vector2(0.05, -0.105), Vector2(0.055, -0.075), Vector2(0.052, -0.04), Vector2(0.052, 0.0), Vector2(0.036, 0.037), Vector2(0, 0.05)], color, Transform3D.IDENTITY, 1, 1.04, 4, [color.darkened(0.42), color.darkened(0.42), color.lerp(CREAM, 0.75)], 16)
			k.ribs(knit, 16, -0.181, -0.154, Color(0.5, 0.5, 0.55))
		"tshirt":
			k.lathe([Vector2(0, -0.186), Vector2(0.03, -0.186), Vector2(0.03, -0.166), Vector2(0, -0.166)], accent, Transform3D.IDENTITY, 1, 1, 1, [], 12)
		"apron":
			k.lathe([Vector2(0.03, -0.035), Vector2(0.05, -0.04), Vector2(0.056, -0.025), Vector2(0.052, 0.0), Vector2(0.034, 0.028), Vector2(0, 0.034)], CREAM, Transform3D.IDENTITY, 1, 1.05, 3, [], 16)
		"blazer": # a finger of shirt cuff under the hem, and a patch on the elbow
			sleeve = k.lathe([Vector2(0, -0.194), Vector2(0.034, -0.194), Vector2(0.035, -0.18), Vector2(0.041, -0.178), Vector2(0.0415, -0.155), Vector2(0.041, -0.09), Vector2(0.0455, 0.0), Vector2(0.032, 0.032), Vector2(0, 0.044)], color, Transform3D.IDENTITY, 1, 1.04, 3, [WHITE, WHITE, dark, dark], 16)
			k.decal(sleeve, MeshKit.oval(Vector2(0.004, -0.028), 0.026, 0.036, 0, 12), color.darkened(0.32), 0.0035, Color.TRANSPARENT, 1.0)
		_:
			sleeve = k.lathe([Vector2(0, -0.182), Vector2(0.039, -0.182), Vector2(0.041, -0.155), Vector2(0.041, -0.09), Vector2(0.0455, 0.0), Vector2(0.032, 0.032), Vector2(0, 0.044)], color, Transform3D.IDENTITY, 1, 1.04, 3, [dark, dark], 16)
	if sleeve:
		_drape(k, sleeve, [
			[ # Fanning out from the crook of the elbow; the cuff gathers.
				[-1.0, 0.015, Vector2(0.036, -0.008), Vector2(0.008, -0.034), Vector2(-0.012, -0.078)],
				[-1.0, 0.011, Vector2(-0.036, -0.014), Vector2(-0.016, -0.04), Vector2(-0.024, -0.075)],
				[1.0, 0.013, Vector2(-0.03, -0.132), Vector2(0.0, -0.148), Vector2(0.026, -0.14)]],
			[ # The twist of the upper arm carried on to the wrist.
				[-1.0, 0.014, Vector2(-0.034, -0.018), Vector2(0.004, -0.068), Vector2(0.03, -0.132)],
				[1.0, 0.01, Vector2(0.032, -0.045), Vector2(0.012, -0.066), Vector2(-0.01, -0.078)],
				[1.0, 0.014, Vector2(-0.028, -0.115), Vector2(0.0, -0.142), Vector2(0.03, -0.15)]],
			[ # Too long a sleeve: rolls piled up on the cuff.
				[-1.0, 0.015, Vector2(-0.034, -0.118), Vector2(0.0, -0.134), Vector2(0.024, -0.128)],
				[-1.0, 0.011, Vector2(0.034, -0.142), Vector2(0.01, -0.156), Vector2(-0.014, -0.154)],
				[1.0, 0.011, Vector2(0.022, -0.01), Vector2(0.028, -0.06), Vector2(0.01, -0.112)]],
		][way], color, Vector2(1.0, 0.72 if top == "haori" else 1.0))


static func _thigh(k: MeshKit, bottom: Color, kind: String, skin: Color, way := 0) -> void:
	if kind != "trousers":
		k.lathe([Vector2(0, -0.385), Vector2(0.036, -0.38), Vector2(0.041, -0.33), Vector2(0.052, -0.16), Vector2(0.056, -0.04), Vector2(0, 0.0)], skin, Transform3D.IDENTITY, 1, 1.06, 3, [], 16)
		if kind == "short":
			var hem := bottom.lerp(CREAM, 0.6)
			var short := k.lathe([Vector2(0.04, -0.23), Vector2(0.072, -0.24), Vector2(0.074, -0.215), Vector2(0.071, -0.1), Vector2(0.069, -0.03), Vector2(0.052, 0.015), Vector2(0, 0.04)], bottom, Transform3D.IDENTITY, 1, 1.08, 3, [hem, hem], 18)
			_pocket(k, short, bottom)
			_fold(k, short, [Vector2(-0.056, -0.075), Vector2(-0.02, -0.115), Vector2(0.024, -0.13)], bottom, -1.0)
			_fold(k, short, [Vector2(-0.05, -0.1), Vector2(0.0, -0.135), Vector2(0.046, -0.12)], bottom)
		return
	var leg := k.lathe([Vector2(0, -0.412), Vector2(0.036, -0.4), Vector2(0.053, -0.355), Vector2(0.058, -0.24), Vector2(0.069, -0.1), Vector2(0.069, -0.03), Vector2(0.052, 0.015), Vector2(0, 0.04)], bottom, Transform3D.IDENTITY, 1, 1.08, 4, [], 18)
	_drape(k, leg, [
		[ # Pulled out of the crotch in front and from under the seat behind; the back of the knee crushed.
			[-1.0, 0.014, Vector2(-0.058, -0.055), Vector2(-0.018, -0.096), Vector2(0.03, -0.116)],
			[-1.0, 0.012, Vector2(-0.056, -0.095), Vector2(-0.034, -0.135), Vector2(-0.016, -0.186)],
			[1.0, 0.014, Vector2(-0.05, -0.098), Vector2(0.0, -0.128), Vector2(0.046, -0.112)],
			[1.0, 0.015, Vector2(0.042, -0.296), Vector2(0.012, -0.326), Vector2(-0.024, -0.33)],
			[1.0, 0.01, Vector2(-0.04, -0.28), Vector2(-0.016, -0.306), Vector2(0.004, -0.31)]],
		[ # One long line from the hip to the knee.
			[-1.0, 0.014, Vector2(0.05, -0.05), Vector2(0.04, -0.165), Vector2(0.012, -0.29)],
			[-1.0, 0.013, Vector2(-0.058, -0.07), Vector2(-0.032, -0.105), Vector2(0.0, -0.118)],
			[1.0, 0.012, Vector2(0.05, -0.115), Vector2(0.016, -0.155), Vector2(-0.03, -0.17)],
			[1.0, 0.016, Vector2(-0.044, -0.3), Vector2(0.0, -0.332), Vector2(0.036, -0.322)]],
		[ # Loose cloth: a drape down the back, a break over the knee.
			[1.0, 0.013, Vector2(-0.044, -0.11), Vector2(-0.012, -0.2), Vector2(-0.016, -0.3)],
			[1.0, 0.013, Vector2(0.042, -0.285), Vector2(0.018, -0.318), Vector2(-0.006, -0.33)],
			[-1.0, 0.014, Vector2(-0.058, -0.06), Vector2(-0.036, -0.12), Vector2(0.0, -0.165)],
			[-1.0, 0.012, Vector2(-0.04, -0.3), Vector2(-0.008, -0.322), Vector2(0.026, -0.312)]],
	][way], bottom)
	_pocket(k, leg, bottom)


## Slanted front pocket at the hip, its edge stitched in a paler thread.
static func _pocket(k: MeshKit, leg: MeshKit.Surf, bottom: Color) -> void:
	k.stroke(leg, [Vector2(0.026, -0.03), Vector2(0.056, -0.095)], 0.012, bottom.darkened(0.38), 0.0025, 1.0)
	k.stroke(leg, [Vector2(0.018, -0.034), Vector2(0.047, -0.1)], 0.0055, bottom.lerp(CREAM, 0.35), 0.003, 1.0)


static func _shin(k: MeshKit, bottom: Color, shoes: Color, skin: Color, covered: bool, footwear: String, way := 0) -> void:
	if covered:
		_trouser(k, bottom, skin, way)
	else:
		# Bare leg with a ribbed sock.
		k.lathe([Vector2(0, -0.35), Vector2(0.032, -0.345), Vector2(0.034, -0.25), Vector2(0.041, -0.2), Vector2(0.0425, -0.185), Vector2(0.045, -0.11), Vector2(0.038, -0.02), Vector2(0.034, 0.02), Vector2(0, 0.036)], skin, Transform3D.IDENTITY, 1, 1.08, 3, [WHITE, WHITE, WHITE, VERMILION], 16)
	match footwear:
		"boots":
			_boot(k, shoes)
		"loafers":
			_loafer(k, shoes)
		_:
			_trainer(k, shoes)


static func _trouser(k: MeshKit, bottom: Color, skin: Color, way: int) -> void:
	k.lathe([Vector2(0, -0.35), Vector2(0.029, -0.345), Vector2(0.031, -0.26), Vector2(0, -0.25)], skin, MeshKit.at(Vector3(0, 0, 0.008)), 1, 1, 2, [], 12)
	# Tapered leg gathering in soft rolls above the cuff.
	var cuff := bottom.lerp(CREAM, 0.16) # turned up, so the paler inside of the cloth shows
	var leg := k.lathe([Vector2(0, -0.292), Vector2(0.036, -0.294), Vector2(0.044, -0.29), Vector2(0.044, -0.266), Vector2(0.041, -0.262), Vector2(0.048, -0.242), Vector2(0.043, -0.218), Vector2(0.049, -0.19), Vector2(0.056, -0.11), Vector2(0.053, -0.02), Vector2(0.04, 0.034), Vector2(0, 0.052)], bottom, Transform3D.IDENTITY, 1, 1.1, 3, [cuff, cuff, cuff, cuff], 18)
	_drape(k, leg, [
		[ # Stacked over the shoe.
			[-1.0, 0.015, Vector2(-0.038, -0.198), Vector2(0.0, -0.222), Vector2(0.038, -0.204)],
			[-1.0, 0.011, Vector2(0.042, -0.158), Vector2(0.018, -0.182), Vector2(-0.01, -0.188)],
			[1.0, 0.013, Vector2(-0.036, -0.022), Vector2(0.0, -0.046), Vector2(0.03, -0.042)]],
		[ # A line dropping from the knee, broken at the hem.
			[-1.0, 0.013, Vector2(0.03, -0.03), Vector2(0.034, -0.1), Vector2(0.01, -0.186)],
			[-1.0, 0.014, Vector2(-0.038, -0.206), Vector2(-0.008, -0.226), Vector2(0.018, -0.22)],
			[1.0, 0.011, Vector2(0.038, -0.045), Vector2(0.004, -0.075), Vector2(-0.018, -0.08)]],
		[ # Draped round the calf.
			[1.0, 0.014, Vector2(-0.036, -0.04), Vector2(-0.002, -0.12), Vector2(0.032, -0.196)],
			[-1.0, 0.013, Vector2(0.038, -0.2), Vector2(0.002, -0.222), Vector2(-0.026, -0.212)],
			[-1.0, 0.01, Vector2(-0.034, -0.034), Vector2(-0.004, -0.052), Vector2(0.024, -0.046)]],
	][way], bottom)


## Laced work boot: the shaft closes over the cuff.
static func _boot(k: MeshKit, shoes: Color) -> void:
	var sole := Color("6b4a34")
	var shaft := k.lathe([Vector2(0, -0.375), Vector2(0.046, -0.37), Vector2(0.047, -0.33), Vector2(0.05, -0.268), Vector2(0.054, -0.262), Vector2(0.054, -0.246), Vector2(0, -0.24)], shoes, MeshKit.at(Vector3(0, 0, 0.012)), 1.0, 1.12, 3, [shoes, shoes, shoes, shoes.lightened(0.2), shoes.lightened(0.2)], 18)
	_crease(k, shaft, [Vector2(-0.03, -0.33), Vector2(0.0, -0.34), Vector2(0.03, -0.33)], shoes, 1.0)
	k.rbox(Vector3(0, -0.375, -0.006), Vector3(0.086, 0.07, 0.17), 0.034, shoes, V, Vector2(0.84, 0.86))
	k.ball(Vector3(0.002, -0.382, -0.092), Vector3(0.0455, 0.036, 0.064), shoes.darkened(0.12), V, 14)
	_sole(k, 0.05, 0.018, sole, sole.darkened(0.2))
	for i in 4:
		k.tube([Vector3(-0.022, -0.284 - i * 0.02, -0.044 - i * 0.006), Vector3(0.022, -0.284 - i * 0.02, -0.044 - i * 0.006)], [0.0045, 0.0045], CREAM, 1.0, Vector3.UP, 6, 1)


## Low leather shoe with a strap across the instep.
static func _loafer(k: MeshKit, shoes: Color) -> void:
	k.rbox(Vector3(0, -0.385, -0.004), Vector3(0.076, 0.052, 0.166), 0.026, shoes, V, Vector2(0.84, 0.9))
	k.ball(Vector3(0, -0.372, 0.04), Vector3(0.037, 0.034, 0.044), shoes, V, 14)
	k.ball(Vector3(0.002, -0.39, -0.09), Vector3(0.0405, 0.026, 0.064), shoes.lightened(0.06), V, 14)
	_sole(k, 0.0445, 0.012, shoes.darkened(0.45), shoes.darkened(0.45))
	k.ball(Vector3(0, -0.352, 0.012), Vector3(0.036, 0.012, 0.046), INK, V, 12)
	k.tube([Vector3(-0.037, -0.378, -0.044), Vector3(0.0, -0.353, -0.05), Vector3(0.037, -0.378, -0.044)], [0.0125, 0.0125, 0.0125], shoes.darkened(0.2), 0.45, Vector3.UP, 8, 3)
	k.rbox(Vector3(0, -0.3505, -0.051), Vector3(0.024, 0.008, 0.018), 0.003, BRASS)


## What a hand carries, hanging from the elbow joint: with the forearm level, the front (-Z) of these points up.
static func _held(k: MeshKit, kind: String, accent: Color) -> void:
	match kind:
		"phone":
			k.rbox(Vector3(-0.012, -0.262, -0.036), Vector3(0.05, 0.096, 0.01), 0.004, INK)
			k.rbox(Vector3(-0.012, -0.262, -0.0415), Vector3(0.043, 0.084, 0.002), 0.001, Color("9fe3ea"))
			k.rbox(Vector3(-0.012, -0.262, -0.031), Vector3(0.0515, 0.0975, 0.004), 0.002, accent)
		"cup":
			k.lathe([Vector2(0, -0.045), Vector2(0.021, -0.044), Vector2(0.029, 0.045), Vector2(0.032, 0.046), Vector2(0.031, 0.056), Vector2(0, 0.058)], WHITE, MeshKit.at(Vector3(-0.034, -0.244, -0.012), Vector3(-90, 0, 0)), 1, 1, 1, [WHITE, WHITE, accent, accent, accent], 14)
			k.lathe([Vector2(0.0235, -0.018), Vector2(0.0265, -0.018), Vector2(0.0285, 0.018), Vector2(0.026, 0.018)], Color("cf9152"), MeshKit.at(Vector3(-0.034, -0.244, -0.012), Vector3(-90, 0, 0)), 1, 1, 1, [], 14)
		"bag":
			# Paper bag with cord handles, measured from the palm; a loaf and some greens stick out.
			var paper := Color("d9b98a")
			for z: float in [-0.026, 0.026]:
				k.tube([Vector3(0.012, -0.11, z - 0.05), Vector3(0.008, -0.027, z * 0.4 - 0.014), Vector3(0.008, -0.027, z * 0.4 + 0.014), Vector3(0.012, -0.11, z + 0.05)], [0.004, 0.004, 0.004, 0.004], accent.darkened(0.2), 1.0, Vector3.RIGHT, 6, 3)
			k.rbox(Vector3(0.014, -0.205, 0), Vector3(0.1, 0.2, 0.19), 0.008, paper, V, Vector2(1.06, 1.05))
			k.rbox(Vector3(0.014, -0.215, 0), Vector3(0.105, 0.05, 0.196), 0.006, accent)
			k.ball(Vector3(0.014, -0.1, -0.04), Vector3(0.026, 0.055, 0.03), Color("c98544"), Vector3(18, 0, 0), 10)
			for i in 3:
				k.ball(Vector3(0.004 + i * 0.012, -0.095 + 0.01 * (i % 2), 0.025 + i * 0.018), Vector3(0.018, 0.034, 0.018), Color("5f9a4e") if i % 2 else Color("7fb562"), Vector3(-12 - i * 8, 0, i * 9), 8)


static func _trainer(k: MeshKit, shoes: Color) -> void:
	# Trainer: chunky sole, toe cap, collar, tongue and ankle patch. Ground is at y -0.42.
	var old := k.base
	k.base = old * MeshKit.at(Vector3(0, -0.42 * -0.2, 0.004), V, Vector3(1.0, 1.2, 1.22))
	k.rbox(Vector3(0, -0.379, -0.011), Vector3(0.083, 0.066, 0.166), 0.032, shoes, V, Vector2(0.93, 0.8))
	k.ball(Vector3(0, -0.354, 0.02), Vector3(0.0445, 0.04, 0.052), shoes, V, 14)
	k.ball(Vector3(0.002, -0.389, -0.083), Vector3(0.0425, 0.022, 0.044), CREAM, V, 14)
	k.torus(MeshKit.at(Vector3(0, -0.326, 0.02), Vector3(-10, 0, 0)), 0.034, 0.0095, shoes.darkened(0.2), 1.0, 1.15, 16)
	k.plate([Vector2(-0.02, 0), Vector2(0.02, 0), Vector2(0.018, 0.045), Vector2(-0.018, 0.045)], 0.012, CREAM, MeshKit.at(Vector3(0, -0.348, -0.048), Vector3(24, 0, 0)), 2, 0.004)
	for i in 3:
		k.tube([Vector3(-0.026, -0.336 - i * 0.009, -0.045 - i * 0.017), Vector3(0.026, -0.336 - i * 0.009, -0.045 - i * 0.017)], [0.005, 0.005], WHITE, 1.0, Vector3.UP, 6, 1)
	for s: float in [-1.0, 1.0]:
		# Round ankle patch: plain on purpose, stripes read as a real brand.
		k.ball(Vector3(s * 0.0375, -0.348, 0.024), Vector3(0.008, 0.0135, 0.0135), CREAM, V, 10)
	k.base = old
	_sole(k, 0.0475, 0.02, CREAM, shoes.darkened(0.25))


## Outline of a right foot, `wide` metres from its middle to the ball: round heel, narrow waist, toes towards the
## big one. The heel stands on a lift of its own.
static func _sole(k: MeshKit, wide: float, thick: float, color: Color, heel: Color) -> void:
	var foot := PackedVector2Array()
	for p: Array in [[0.0, -0.092], [0.62, -0.08], [0.82, -0.045], [0.78, 0.0], [1.0, 0.07], [0.86, 0.12], [0.4, 0.15], [-0.2, 0.158], [-0.74, 0.132], [-0.96, 0.08], [-0.7, 0.0], [-0.8, -0.045], [-0.62, -0.08]]:
		foot.append(Vector2(p[0] * wide, p[1]))
	k.plate(foot, thick, color, MeshKit.at(Vector3(0, -0.42 + thick * 0.5, 0), Vector3(-90, 0, 0)), 2, 0.004)
	k.rbox(Vector3(0, -0.406, 0.055), Vector3(wide * 1.62, 0.022, 0.05), 0.009, heel)


## The brass of a small lantern that hangs from the fingers. Its glass is a kokoro of its own, see HumanModel.build().
static func lantern() -> ArrayMesh:
	return _once("lantern", func(k: MeshKit) -> void:
		k.tube([Vector3(0, -0.1, -0.045), Vector3(0, -0.045, -0.034), Vector3(0, -0.027, 0), Vector3(0, -0.045, 0.034), Vector3(0, -0.1, 0.045)], [0.0035, 0.0035, 0.0035, 0.0035, 0.0035], BRASS, 1.0, Vector3.RIGHT, 6, 4)
		k.lathe([Vector2(0, -0.112), Vector2(0.05, -0.112), Vector2(0.044, -0.098), Vector2(0.018, -0.086), Vector2(0, -0.082)], BRASS, Transform3D.IDENTITY, 1, 1, 2, [], 12)
		k.lathe([Vector2(0, -0.238), Vector2(0.046, -0.238), Vector2(0.046, -0.226), Vector2(0, -0.222)], BRASS.darkened(0.15), Transform3D.IDENTITY, 1, 1, 1, [], 12)
		for x: float in [-0.036, 0.036]:
			for z: float in [-0.036, 0.036]:
				k.tube([Vector3(x, -0.108, z), Vector3(x, -0.232, z)], [0.0028, 0.0028], BRASS, 1.0, Vector3.RIGHT, 5, 1))
