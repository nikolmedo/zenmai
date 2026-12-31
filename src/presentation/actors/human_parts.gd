class_name HumanParts
extends RefCounted
## Meshes for people, cached by the options and colors that shape each part.

const INK := Color("2b2430")
const CREAM := Color("f8edd6")
const WHITE := Color("fdfaf4")
const BRASS := Color("d9a650")
const STRAW := Color("ecc877")
const VERMILION := Color("e2543b")
const V := Vector3.ZERO
static var _cache := {}
static var _cloth := {} ## the outermost cloth of every trunk made, which its sleeves are sewn to
static var _lock := Mutex.new() ## meshes are also built ahead of time on worker threads


static func meshes(look: Dictionary) -> Dictionary:
	var out := {}
	var seated: bool = look.get("seated", false)
	var legs: String = "short" if seated and look.bottom == "skirt" else look.bottom # cloth all the way under the skirt
	var skin := Color(look.skin)
	var top := Color(look.top_color)
	var bottom := Color(look.bottom_color)
	var shoes := Color(look.shoes_color)
	var hair := Color(look.hair_color)
	var accent := Color(look.accent)
	var style: int = look.pattern
	var tucked: bool = look.bottom == "skirt" # tops end at the waist, or their hems would cut through the pleats
	var size := HumanModel.proportions(look.merged({"girth": snappedf(look.girth, 0.05)}, true))
	# What few people have, and nobody drawn by chance: eyes of a chosen color, earrings, a dyed streak, rolled sleeves.
	var eyes: String = look.get("eyes", "")
	var rings: String = look.get("earrings", "")
	var streak := Color(look.get("streak", look.hair_color))
	var rolled: bool = look.get("cuffs", "") == "rolled"
	var watch: bool = look.get("watch", false)
	var body := HumanModel.body_of(look)
	var fem: bool = body == "f" and look.build != "child"
	var strong: bool = look.build in ["athletic", "sturdy"] and not fem
	# What only some wear, and no shop sells: a hood, a jacket cut at the waist, a belt with its bags, tights/stockings,
	# custom socks, techwear cargo pockets, a field pack or crossbody bag.
	var options := {
		"hood": look.get("hood", false), "crop": look.get("crop", false), "belt": look.get("belt", ""),
		"trim": look.get("trim", "fdfaf4"), "pack": look.get("pack", ""), "bag": look.get("bag", ""), "free": hangs_free(look),
	}
	var tights: String = look.get("tights", "")
	var stockings_hex: String = look.get("stockings", "")
	var socks_hex: String = look.get("socks", "")
	var stocking_col := Color(stockings_hex) if stockings_hex != "" else Color.TRANSPARENT
	var sock_col := Color(socks_hex) if socks_hex != "" else (stocking_col if stockings_hex != "" else Color.TRANSPARENT)
	var leg_skin := Color(tights) if tights != "" else skin
	var cargo: bool = look.get("cargo", false)
	var cargo_straps: bool = look.get("cargo_straps", false)
	var wristbands: bool = look.get("wristbands", false)
	var dark_watch: bool = look.get("watch_style", "") == "dark" or wristbands
	var show_watch: bool = watch and look.get("watch_style", "") != "none"
	out.head = _once("head|%s|%s|%s|%s|%s|%s|%s|%s" % [skin, hair, look.accessory == "glasses", look.face, look.beard, look.build, body, rings], func(k: MeshKit) -> void:
		_face(k, skin, hair, look.accessory == "glasses", look.face, look.beard, look.build, body)
		if rings != "":
			for s: float in [-1.0, 1.0]: # hung from the lobe of each ear
				k.torus(MeshKit.at(Vector3(s * (HumanHair.beside(0.09, 0.012) + 0.004), 0.068, 0.008), Vector3(90, s * 78, 0)), 0.0145, 0.003, Color(rings), 1.0, 1.0, 18))
	out.hair = _once("hair|%s|%s|%s|%s|%s|%s|%s" % [look.hair, look.hat, hair, top, accent, streak, look.face if MOLDS.has(look.face) else -1], func(k: MeshKit) -> void:
		HumanHair.build(k, look.hair, look.hat, hair, top, accent, streak)
		_mold(k, 0, look.face, 0.09 if look.hair != "buzz" else -1.0))
	var plait := " " + str(hair) if look.hair == "braid" else ""
	var cut_of := "torso|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [look.top, look.accessory, top, skin, bottom, seated, style, accent, tucked, look.build, body] + plait + str(options)
	out.torso = _once(cut_of, func(k: MeshKit) -> void:
		k.bare = skin
		var worn_over := _torso(k, look.top, look.accessory, top, skin, bottom, accent, style, seated, tucked, body, look.build, options)
		if plait != "":
			_plait(k, hair, accent, body, look.build, {"tshirt": 0.009, "jacket": 0.022, "blazer": 0.018, "hoodie": 0.021, "vest": 0.025, "haori": 0.03}.get(look.top, 0.014))
		_figure(k, look.build)
		if hangs_free(look):
			HumanBody.loosen_hem(k)
		_cut_as(k, Cut.TRUNK)
		if look.top == "haori":
			_cut_coat(k)
		_lock.lock()
		_cloth[cut_of] = worn_over
		_lock.unlock())
	out.pelvis = _once("pelvis|%s|%s|%s|%s" % [bottom, body, look.build, tucked], func(k: MeshKit) -> void:
		k.stuff = _trousers_of(look, bottom)
		HumanBody.pelvis(k, bottom, body, look.build, tucked)
		_cut_as(k, Cut.SEAT))
	var lap: bool = look.top == "apron" and sits(look) # over a skirt it goes with the skirt, and else with the thighs
	out.apron = _once("apron|%s|%s" % [top, size] if lap else "no apron", func(k: MeshKit) -> void:
		if lap:
			_apron_lap(k, top, size)
			_cut_as(k, Cut.HANGING))
	var over := top if look.top == "apron" else Color.TRANSPARENT
	var pleats := bottom if tucked else Color.TRANSPARENT
	var hangs: bool = tucked or (look.top == "apron" and not lap)
	out.skirt = _once("skirt|%s|%s|%s|%s|%s" % [pleats, over, body, look.build, size] if hangs else "no skirt", func(k: MeshKit) -> void:
		if hangs:
			HumanBody.skirt(k, pleats, body, look.build, size, over)
			_cut_as(k, Cut.PLEATS))
	if look.hold not in ["none", "lantern"]:
		out.held = _once("held|%s|%s" % [look.hold, accent], func(k: MeshKit) -> void: _held(k, look.hold, accent), look.hold == "bag")
	for side: String in ["r", "l"]:
		var left := side == "l"
		var arm := _limb("arm|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [side, "%s %s %s" % [look.build, tucked, options.crop], look.top, top, skin, accent, fem, options.trim, style, strong, rolled, left and show_watch, wristbands, dark_watch, body], func(k: MeshKit, end: MeshKit) -> void:
			k.bare = skin
			end.bare = skin
			var l := HumanBody.Limb.new(-0.215, 0.06)
			_lock.lock()
			l.trunk = _cloth[cut_of]
			_lock.unlock()
			if l.trunk.sleeve:
				l.trunk = l.trunk.sleeve
			l.socket = HumanModel.socket(fem)
			l.figure = _figured.bind(look.build)
			if look.top == "haori":
				_upper(k, l, top)
			else:
				HumanBody.upper(k, l, look.top, top, skin, accent, fem, Color(String(options.trim)), style, strong)
			var from := l.next(k)
			if look.top == "haori" and not rolled:
				_fore(k, look.top, top, skin, accent, rolled, left and show_watch, body)
			else:
				HumanBody.fore(end, l, look.top, top, skin, accent, rolled, left and show_watch, fem, style, wristbands or (left and dark_watch), strong)
			l.join(k, from)
			_cut_as(k, Cut.ARM)
			_cut_as(end, Cut.FORE), left)
		out["arm_" + side] = arm[0]
		out["hand_" + side] = arm[1]
		var leg := _limb("leg|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [side, bottom, legs, leg_skin, fem, cargo, stockings_hex, cargo_straps, shoes, leg_skin, look.bottom == "trousers", look.shoes, fem, tights, socks_hex + stockings_hex, cargo_straps, look.build in ["athletic", "sturdy"]], func(k: MeshKit, end: MeshKit) -> void:
			k.bare = skin
			end.bare = skin
			k.stuff = _trousers_of(look, bottom)
			var l := HumanBody.Limb.new(-0.36, 0.074)
			HumanBody.thigh(k, l, bottom, legs, leg_skin, fem, cargo, stocking_col, cargo_straps)
			var from := l.next(k)
			end.stuff = _trousers_of(look, bottom)
			HumanBody.shin(end, l, bottom, shoes, leg_skin, look.bottom == "trousers", look.shoes, fem, tights == "" and stockings_hex == "", sock_col, cargo_straps, stockings_hex != "", look.build in ["athletic", "sturdy"])
			l.join(k, from)
			_cut_as(k, Cut.LEG)
			_cut_as(end, Cut.SHIN), left)
		out["leg_" + side] = leg[0]
		out["foot_" + side] = leg[1]
	return out


## Which piece of clothing a mesh is, for the folds human.gdshader lays on it: each gathers in places of its own.
enum Cut { TRUNK, SEAT, UPPER, FORE, THIGH, SHIN, HANGING, PLEATS, ARM, LEG, COAT }


## Written where a face keeps its picture coordinates, with the side the piece was mirrored to.
static func _cut_as(k: MeshKit, cut: Cut) -> void:
	k.uvs.resize(k.verts.size())
	k.uvs.fill(Vector2(cut, signf(k.base.basis.x.x)))


## Blue trousers are jeans, and the rest are cotton.
static func _trousers_of(look: Dictionary, cloth: Color) -> float:
	var blue := cloth.b > cloth.r * 1.18 and cloth.get_luminance() > 0.045
	return MeshKit.DENIM if look.bottom != "skirt" and blue and not look.get("cargo_straps", false) else MeshKit.COTTON


## Whether the cloth over the lap is modeled bent for good.
static func sits(look: Dictionary) -> bool:
	return look.get("seated", false) and look.bottom != "skirt"


## Whether the hem of a shirt hangs over the thighs with nothing to hold it, and so has to go with them on a chair.
static func hangs_free(look: Dictionary) -> bool:
	return look.bottom != "skirt" and look.top not in ["haori", "apron"] and look.get("belt", "") == "" and not look.get("crop", false)


## By build, what _figured() does to the trunk: its width at the shoulders and at the hips, the belly, the hunch.
const FORMS := {"child": [0.95, 1.04, 0.07, 0.0], "athletic": [1.06, 1.01, 0.03, 0.0], "sturdy": [1.0, 1.06, 0.27, 0.0], "elder": [0.96, 1.2, 0.14, 0.022]}


## Ages and builds of the trunk, moved into the finished mesh so that all that is worn keeps its place on it:
## narrow or broad above, wide below, a belly in front, a rounded back. The neck stays as it was.
static func _figure(k: MeshKit, build: String, from := 0) -> void:
	if not FORMS.has(build):
		return
	for i in range(from, k.verts.size()):
		k.verts[i] = _figured(k.verts[i], build)


static func shoulder_of(build: String) -> float:
	return FORMS[build][0] if FORMS.has(build) else 1.0


static func _figured(p: Vector3, build: String) -> Vector3:
	var form: Array = FORMS.get(build, [])
	if form.is_empty():
		return p
	var free := 1.0 - smoothstep(0.36, 0.42, p.y)
	var wide := lerpf(1.0, lerpf(form[1], form[0], smoothstep(0.02, 0.3, p.y)), free)
	p.x *= wide
	if p.z < 0.0:
		p.z *= lerpf(1.0, wide + form[2] * exp(-pow((p.y - 0.07) / 0.13, 2.0)), free)
	else:
		p.z = p.z * wide + form[3] * exp(-pow((p.y - 0.29) / 0.1, 2.0)) * clampf(p.z / 0.06, 0.0, 1.0)
	return p


static func shadow_ball() -> ArrayMesh:
	return _once("shadow", func(k: MeshKit) -> void: k.ball(Vector3(0, 0.185, 0.04), Vector3(0.1, 0.115, 0.098), WHITE, V, 10))


## A limb that bends and what is rigid at the end of it, a hand or a shoe, in a mesh of its own on the lower joint: that
## is most of the vertices, which so are neither bent nor kept from their own levels of detail.
static func _limb(key: String, make: Callable, left: bool) -> Array[ArrayMesh]:
	_lock.lock()
	var known: Array[ArrayMesh] = [_cache.get(key), _cache.get(key + "|end")]
	_lock.unlock()
	if known[0] and known[1]:
		return known
	var k := MeshKit.mirrored() if left else MeshKit.new()
	var end := MeshKit.mirrored() if left else MeshKit.new()
	make.call(k, end)
	known = [k.to_mesh(), end.to_mesh()]
	_lock.lock()
	_cache[key] = known[0]
	_cache[key + "|end"] = known[1]
	_lock.unlock()
	return known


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

## The head as cross-sections from under the chin to the crown, see MeshKit.section(): a crisp anime jawline tapering
## forward to a clean chin (never receding in 3/4 view), with a smooth front plane for HumanFace.
const SKULL: Array = [
	[0.000, 0.000, 0.000, 0.000, 2.0, 0.0, -0.056],
	[0.004, 0.015, 0.018, 0.018, 2.0, 0.0, -0.062],
	[0.014, 0.040, 0.036, 0.038, 2.10, 0.0, -0.052],
	[0.032, 0.066, 0.052, 0.058, 2.18, 0.0, -0.040],
	[0.054, 0.086, 0.070, 0.075, 2.22, 0.0, -0.025],
	[0.078, 0.098, 0.087, 0.091, 2.27, 0.0, -0.013],
	[0.107, 0.101, 0.102, 0.104, 2.3, 0.0, 0.000],
	[0.140, 0.106, 0.108, 0.112, 2.3, 0.0, 0.004],
	[0.175, 0.109, 0.110, 0.117, 2.25, 0.0, 0.006],
	[0.210, 0.104, 0.104, 0.112, 2.15, 0.0, 0.008],
	[0.240, 0.089, 0.088, 0.095, 2.05, 0.0, 0.008],
	[0.262, 0.063, 0.062, 0.068, 2.0, 0.0, 0.008],
	[0.274, 0.033, 0.032, 0.035, 2.0, 0.0, 0.008],
	[0.279, 0.000, 0.000, 0.000, 2.0, 0.0, 0.008],
]


## The little that stands out of the face: the tip of the nose, and a hint of lips under it.
static func _features(p: Vector3) -> Vector3:
	if p.z >= 0.0:
		return p
	var y := p.y / HumanFace.TALL # measured on the picture of the face, as the features are
	var across := exp(-pow(p.x / 0.0105, 2.0))
	var nose := across * exp(-pow((y - 0.063) / (0.016 if y > 0.063 else 0.0075), 2.0))
	var lips := exp(-pow(p.x / 0.02, 2.0)) * exp(-pow((y - 0.037) / 0.011, 2.0))
	var side := absf(p.x)
	var socket := exp(-pow((side - 0.046) / 0.026, 2.0) - pow((y - 0.104) / 0.018, 2.0))
	var cheek := exp(-pow((side - 0.056) / 0.026, 2.0) - pow((y - 0.062) / 0.020, 2.0))
	var chin := exp(-pow(p.x / 0.018, 2.0) - pow((y - 0.012) / 0.012, 2.0))
	var bridge := exp(-pow(p.x / 0.009, 2.0) - pow((y - 0.084) / 0.017, 2.0))
	return Vector3(p.x, p.y, p.z - 0.0125 * nose - 0.0026 * lips - 0.0018 * bridge + 0.0022 * socket - 0.0020 * cheek - 0.0022 * chin)


## Kinds of face: how far the eyes open, how high and how tilted the brows are, how wide the jaw is.
## The first TOWN_FACES are dealt out by chance; the ones after them belong to one person each.
const TOWN_FACES := 6
const FACES: Array = [
	[0.96, 0.001, -0.002, 0.96],
	[0.86, -0.003, -0.004, 1.05],
	[0.98, 0.003, 0.003, 0.95],
	[0.76, 0.0, 0.004, 1.01],
	[0.84, -0.005, -0.007, 1.07],
	[0.94, 0.004, 0.0, 0.93],
	[0.76, 0.003, -0.0015, 0.93], # 6: Luna
	[0.66, 0.001, 0.002, 1.07],   # 7: Tobi (friendly masculine curved eyes, broad jaw)
	[1.00, 0.004, 0.003, 0.94],   # 8: Sora
	[1.00, 0.004, 0.002, 0.93],   # 9: Rin
	[0.60, -0.0035, -0.0055, 0.95], # 10: Pipo
]


## Whose head is not cut as everybody else's: how much wider it is at each height, how many meters lower the chin is, and
## how high the crown stands over the forehead. The features stay where the picture of the face has them. Head and hair
## go through the same mold, so one keeps to the other.
const MOLDS := {
	6: {"wide": [[-0.03, 1.0], [0.006, 0.80], [0.030, 0.855], [0.060, 0.915], [0.10, 0.935], [0.17, 0.955], [0.28, 0.99]], "chin": 0.003, "crown": 1.0, "ears": 1.0},
	7: {"wide": [[-0.03, 1.0], [0.004, 1.42], [0.016, 1.16], [0.036, 1.045], [0.062, 0.955], [0.10, 0.925], [0.17, 0.925], [0.28, 0.95]], "chin": 0.013, "crown": 0.93, "ears": 1.22},
}


## Hair that hangs is under `free` as wide as there: it does not follow the jaw in.
static func _mold(k: MeshKit, from: int, face: int, free := -1.0) -> void:
	if not MOLDS.has(face):
		return
	var mold: Dictionary = MOLDS[face]
	var wide: Array = mold.wide
	for i in range(from, k.verts.size()):
		var p := k.verts[i]
		var y := maxf(p.y, free)
		var n := 1
		while n < wide.size() - 1 and y > wide[n][0]:
			n += 1
		var by := lerpf(wide[n - 1][1], wide[n][1], clampf(inverse_lerp(wide[n - 1][0], wide[n][0], y), 0.0, 1.0))
		p.x *= lerpf(by, minf(by, 1.0), smoothstep(-0.055, -0.005, p.z)) # a broad jaw is broad in front, not at the nape
		if p.y > 0.17:
			p.y = 0.17 + (p.y - 0.17) * float(mold.crown)
		else:
			p.y -= float(mold.chin) * (1.0 - smoothstep(0.0, 0.055, p.y)) * smoothstep(-0.08, 0.0, p.y)
		k.verts[i] = p


static func _face(k: MeshKit, skin: Color, hair: Color, glasses: bool, kind := 0, beard := "none", build := "young", body := "m") -> void:
	var fem := body == "f" and build != "child"
	var grown := build in ["adult", "sturdy", "athletic", "elder"]
	var skull: Array = []
	# The jaw is where faces differ: narrow and short on the young, broader and longer with the years.
	var jaw: float = FACES[kind][3] * (0.94 if fem else 1.0) * (1.04 if grown and not fem else 1.0)
	for given: Array in SKULL:
		var row := given.duplicate()
		var low := 1.0 - smoothstep(0.02, 0.10, float(row[0]))
		row[1] *= lerpf(1.0, jaw, low) * (0.965 if fem else 1.0)
		skull.append(row)
	var deep := skin.get_luminance() < 0.45
	var line_tone := skin.darkened(0.54) if deep else skin.lerp(Color("944c3d"), 0.42)
	var under := skin.darkened(0.20).lerp(Color("8a4448"), 0.16)
	# The neck, in the measure of the head (HumanModel scales both): a good third of the width of the face, more on
	# the broad, and hardly narrower under the jaw than at the collar. Thinner, and the head looks stuck on a stalk.
	var nr := 0.037 if fem else (0.058 if kind == 7 else 0.049 if build in ["sturdy", "athletic"] else (0.045 if grown else 0.042))
	var neck_from := k.verts.size()
	k.form([[-0.068, 0.0, 0.0, 0.0, 2.0, 0.0, 0.010], [-0.064, nr * 1.28, nr * 0.94, nr * 1.26, 2.0, 0.0, 0.009], # its front stays behind the low neck of a shirt
		[-0.034, nr * 1.08, nr * 1.0, nr * 1.10, 2.0, 0.0, 0.009], [-0.006, nr, nr * 0.96, nr * 1.02, 2.0, 0.0, 0.008],
		[0.024, nr * 0.96, nr * 0.93, nr * 0.99, 2.0, 0.0, 0.006], [0.052, nr * 0.90, nr * 0.86, nr * 0.94, 2.0, 0.0, 0.006],
		[0.056, 0.0, 0.0, 0.0, 2.0, 0.0, 0.006]], skin, Transform3D.IDENTITY, 3, [], 22)
	var under_lin := under.srgb_to_linear()
	var skin_lin := skin.srgb_to_linear()
	for vi in range(neck_from, k.cols.size()):
		k.cols[vi] = skin_lin.lerp(under_lin, smoothstep(-0.040, 0.004, k.verts[vi].y))
	var first := k.verts.size()
	var face := k.form(skull, skin, Transform3D.IDENTITY, 4, [], 52, _features, HumanFace.SPAN)
	k.anime_face_normals(first, k.verts.size(), Vector3(0.0, 0.130, 0.022), Vector3(0.115, 0.145, 0.13), 0.60)
	var ring := 0.040 if kind == 8 else 0.0342 # the lenses of glasses: Sora's are large and round
	for s: float in [-1.0, 1.0]:
		# Ears: whole under a crop, their lower half out of longer hair.
		var ear := Vector3(s * (face.radius_at(0.108) + 0.006), 0.106, 0.012)
		var big: float = MOLDS[kind].ears if MOLDS.has(kind) else 1.0
		k.ball(ear, Vector3(0.0115, 0.027, 0.018) * big, skin, Vector3(8, s * -18, s * -6), 12)
		k.ball(ear + Vector3(s * (0.004 if big == 1.0 else 0.0062), -0.001, -0.004) * big, Vector3(0.0045, 0.013, 0.008) * big, skin.lerp(line_tone, 0.5), Vector3(8, s * -18, s * -6), 8)
		if glasses:
			var lens := face.point(Vector2(s * HumanFace.EYE_X, HumanFace.EYE_Y + 0.001), -1.0) + Vector3(s * 0.002, 0, -0.012)
			k.torus(MeshKit.at(lens, Vector3(90, -s * 10, 0)), ring, 0.0022, INK, 1.02, 0.96, 28)
			k.tube([lens + Vector3(s * ring, 0.004, 0.004), Vector3(s * 0.102, 0.114, -0.048), ear + Vector3(s * 0.004, 0.02, -0.006)], [0.0018, 0.0018, 0.0018], INK, 1.0, Vector3.UP, 6)
	if glasses:
		var bridge := face.point(Vector2(0, HumanFace.EYE_Y + 0.004), -1.0).z - 0.015
		var gap := HumanFace.EYE_X + 0.0005 - ring
		k.tube([Vector3(-gap, HumanFace.EYE_Y + 0.003, bridge + 0.003), Vector3(0, HumanFace.EYE_Y + 0.007, bridge), Vector3(gap, HumanFace.EYE_Y + 0.003, bridge + 0.003)], [0.0019, 0.0019, 0.0019], INK, 1.0, Vector3.UP, 6)
	if beard == "full":
		# It lies on the jaw: under the lip in the middle, up to the hair before the ears. The mustache is HumanFace's.
		var rows: Array = []
		for n in 5:
			rows.append(HumanBody.row(skull, lerpf(0.005, 0.088, n / 4.0)))
		var on_jaw := func(p: Vector3) -> Vector3:
			var t := inverse_lerp(0.005, 0.088, p.y)
			var turn := atan2(p.x, p.z - float(HumanBody.row(skull, p.y)[6]))
			var side := smoothstep(0.38, 1.25, PI - absf(turn))
			var on := MeshKit.loft_point(HumanBody.row(skull, lerpf(0.005, lerpf(HumanFace.MOUTH_Y - 0.0125, 0.088, side), t)), turn)
			var out := Vector3(sin(turn), 0.0, cos(turn)) * lerpf(0.0045, 0.0012, t)
			return on + out - Vector3(0.0, 0.008 * (1.0 - t) * (1.0 - t), 0.0)
		k.shell(rows, hair.darkened(0.06), 180.0, Vector2(120.0, 100.0), 0.0045, 3, [], 32, on_jaw)
	_mold(k, first, kind)


# --- hair: see HumanHair ---

## Braid over the left shoulder. It is measured on the trunk and lies on what is worn there, `ease` meters of cloth,
## so it stays where it is when the head turns and ends above crossed arms. Two strands wound round each other.
static func _plait(k: MeshKit, color: Color, accent: Color, body: String, build: String, ease: float) -> void:
	const THICK := 0.013
	var t := HumanBody.trunk(body, build)
	# It starts behind the neck under the knot of the head (HumanHair, "braid"), with a root broad enough for the
	# knot to stay on when the head turns thirty degrees either way.
	var knot := HumanHair.nape() + Vector3(0, 0.424, 0)
	var root := Vector3(knot.x * 0.7, knot.y - 0.03, knot.z + 0.004)
	k.ball(root + Vector3(-0.006, -0.004, 0), Vector3(0.03, 0.022, 0.019), color.darkened(0.07), Vector3(0, 0, 0), 10)
	# Out over the collar, then down the chest: [degrees round the trunk from the back, height].
	var way := PackedVector3Array([root, root + Vector3(-0.034, 0.0, -0.01), Vector3(-0.084, 0.464, 0.012), Vector3(-0.096, 0.438, -0.02)])
	for spot: Array in [[-126.0, 0.402], [-138.0, 0.368], [-146.0, 0.335], [-151.0, 0.302], [-154.0, 0.272]]:
		var a := deg_to_rad(float(spot[0]))
		var p := MeshKit.loft_point(HumanBody.row(t, spot[1]), a) + Vector3(sin(a), 0, cos(a)) * (ease + THICK)
		var from_neck := Vector2(p.x, p.z - 0.016)
		if p.y > 0.38 and from_neck.length() < 0.09: # never inside a collar
			from_neck = from_neck.normalized() * 0.09
			p = Vector3(from_neck.x, p.y, from_neck.y + 0.016)
		way.append(p)
	var middle := PackedVector3Array()
	var last := way.size() - 1
	for i in last:
		for q in 5:
			middle.append(way[i].cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, last)], q / 5.0))
	middle.append(way[last])
	var strands: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var radii := PackedFloat32Array()
	var run := 0.0
	for i in middle.size():
		if i > 0:
			run += middle[i].distance_to(middle[i - 1])
		var along := (middle[mini(i + 1, middle.size() - 1)] - middle[maxi(i - 1, 0)]).normalized()
		var off := Vector3(middle[i].x, 0, middle[i].z - 0.016)
		off = (off - along * off.dot(along)).normalized()
		var across := along.cross(off)
		var turn := run / 0.046 * TAU
		var thin := 1.0 - 0.3 * i / float(middle.size())
		for strand in 2:
			var around := turn + PI * strand
			strands[strand].append(middle[i] + (off * cos(around) * 0.5 + across * sin(around)) * 0.0065 * thin)
		radii.append(0.0098 * thin)
	for strand in 2:
		k.tube(strands[strand], radii, color if strand == 0 else color.darkened(0.12), 1.0, Vector3.BACK, 7, 1)
	var end := middle[middle.size() - 1]
	k.torus(MeshKit.at(end + Vector3(0, -0.006, 0), Vector3(6, 0, 0)), 0.0105, 0.006, accent, 1.0, 1.0, 12)
	k.lock([end + Vector3(0, -0.006, 0), end + Vector3(0.002, -0.026, -0.003), end + Vector3(0.005, -0.05, -0.001)], [0.011, 0.015, 0.0], color, 0.7, Vector3.FORWARD, 7, 3)


# --- body (origin of the chest: waist; neck at y 0.455) ---

## Stitched line: crisp, thin, and even.
static func _seam(k: MeshKit, surf: MeshKit.Surf, line: PackedVector2Array, color: Color, side := 1.0, lift := 0.0025) -> void:
	k.stroke(surf, line, 0.0034, color.darkened(0.38).lerp(INK, 0.18), lift, 0.8, side)


static func _torso(k: MeshKit, top: String, accessory: String, color: Color, skin: Color, bottom: Color, accent: Color, pattern: int, seated := false, tucked := false, frame_body := "m", build := "young", options := {}) -> HumanBody.Outer:
	var outer: HumanBody.Outer = null
	var under_band := tucked or not seated # the bib of an apron on its feet
	match top:
		"haori":
			outer = _haori(k, HumanBody.trunk(frame_body, build), color, accent, bottom, skin, pattern, tucked)
		_:
			outer = HumanBody.top(k, top, color, skin, accent, pattern, tucked, frame_body, build, options.merged({"accessory": accessory, "tied": not under_band}))
	match accessory:
		"scarf":
			_scarf(k, outer, accent)
		"backpack":
			# It rests on the back of whatever is worn, and its straps lie on that cloth: see HumanBody.Outer.
			if options.get("pack", "") == "field": # an olive and orange rucksack for the field (Tobi)
				var khaki := Color("848255")
				var orange_p := Color("e87e28")
				var strap_dark := Color("4a4c4a")
				var depth := 0.106
				var pz := outer.back(0.08, 0.33) + depth * 0.5 + 0.001
				k.rbox(Vector3(0, 0.205, pz), Vector3(0.218, 0.286, depth), 0.036, khaki, V, Vector2(0.90, 0.88))
				k.rbox(Vector3(0, 0.310, pz + 0.005), Vector3(0.222, 0.084, depth + 0.006), 0.030, khaki.lightened(0.06))
				k.rbox(Vector3(0, 0.205, pz + depth * 0.5 - 0.004), Vector3(0.180, 0.150, 0.022), 0.010, orange_p.lightened(0.04))
				k.rbox(Vector3(0, 0.130, pz + depth * 0.5 + 0.016), Vector3(0.160, 0.112, 0.036), 0.012, orange_p)
				k.rbox(Vector3(0, 0.316, pz + depth * 0.5 + 0.009), Vector3(0.052, 0.022, 0.005), 0.002, strap_dark)
				k.rbox(Vector3(0, 0.176, pz + depth * 0.5 + 0.031), Vector3(0.158, 0.012, 0.010), 0.004, strap_dark)
				for s: float in [-1.0, 1.0]:
					k.rbox(Vector3(s * 0.115, 0.145, pz + 0.002), Vector3(0.034, 0.114, 0.074), 0.014, orange_p)
					k.rbox(Vector3(s * 0.054, 0.276, pz + depth * 0.5 + 0.006), Vector3(0.018, 0.074, 0.010), 0.003, strap_dark)
					k.rbox(Vector3(s * 0.054, 0.250, pz + depth * 0.5 + 0.010), Vector3(0.022, 0.016, 0.010), 0.003, Color("242420"))
					_pack_strap(k, outer, s, pz - depth * 0.5, strap_dark, 0.0165, Color("c4ccd6"))
				k.torus(MeshKit.at(Vector3(0, 0.358, pz - depth * 0.5 + 0.024), Vector3(72, 0, 0)), 0.022, 0.0055, strap_dark, 1.0, 1.0, 12)
			else: # a charcoal daypack
				var pack := Color("30343c")
				var trim_dark := Color("20232a")
				var depth := 0.096
				var pz := outer.back(0.08, 0.33) + depth * 0.5 + 0.001
				k.rbox(Vector3(0, 0.205, pz), Vector3(0.198, 0.268, depth), 0.046, pack, V, Vector2(0.84, 0.84))
				k.rbox(Vector3(0, 0.138, pz + depth * 0.5 + 0.014), Vector3(0.160, 0.114, 0.032), 0.016, pack.lightened(0.05))
				k.rbox(Vector3(0, 0.182, pz + depth * 0.5 + 0.025), Vector3(0.150, 0.012, 0.010), 0.004, trim_dark)
				k.rbox(Vector3(0, 0.260, pz + depth * 0.5 + 0.003), Vector3(0.054, 0.013, 0.009), 0.004, trim_dark)
				k.torus(MeshKit.at(Vector3(0, 0.348, pz - depth * 0.5 + 0.022), Vector3(72, 0, 0)), 0.021, 0.0055, trim_dark, 1.0, 1.0, 12)
				for s: float in [-1.0, 1.0]:
					_pack_strap(k, outer, s, pz - depth * 0.5, trim_dark, 0.013)
		"satchel":
			_crossbody_satchel(k, outer)
		"creel":
			# A fisher's basket: its strap over the left shoulder, the wicker resting behind the right hip.
			var wicker := Color("c9a25e")
			var behind := deg_to_rad(36.0)
			var hung := 0.03
			var pts := PackedVector3Array()
			var faces := PackedVector3Array()
			for t: float in [0.0, 0.5]:
				var a := lerpf(behind, PI * 0.5, t)
				pts.append(outer.at(a, lerpf(hung, 0.06, t), 0.004))
				faces.append(outer.out(a, lerpf(hung, 0.06, t)))
			var laid: Array = HumanBody.over_shoulder(outer, Vector2(outer.ring(0.07)[1] * 0.998, 0.07), -outer.strap_x(0.011),
				Vector2(MeshKit.loft_point(outer.ring(hung), behind).x, hung), 0.004, 7)
			pts.append_array(laid[0])
			faces.append_array(laid[1])
			k.band(pts, faces, 0.011, 0.006, wicker.darkened(0.45))
			var held := k.base
			k.base = held * HumanBody.hung(outer, behind, -0.04, 0.001)
			k.rbox(Vector3(0, 0, 0.05), Vector3(0.2, 0.17, 0.1), 0.03, wicker)
			for band: float in [-0.045, 0.0, 0.045]:
				k.rbox(Vector3(0, band, 0.052), Vector3(0.206, 0.012, 0.106), 0.005, wicker.darkened(0.2))
			k.rbox(Vector3(0, 0.092, 0.05), Vector3(0.21, 0.028, 0.11), 0.012, wicker.darkened(0.3))
			k.rbox(Vector3(0.015, 0.07, 0.105), Vector3(0.03, 0.05, 0.012), 0.004, Color("8a5a3c"))
			k.base = held
		"camera":
			# A box camera on a strap round the neck: it rests on the chest, and the strap lies on the cloth from one
			# side of it, behind the neck and down to the other.
			var box := Color("3a2e2a")
			var cz: float = outer.at(PI, 0.15).z - 0.04
			var x_top := outer.collar + 0.009
			var pts := PackedVector3Array([Vector3(-0.056, 0.196, cz)])
			var faces := PackedVector3Array([Vector3.FORWARD])
			var left: Array = HumanBody.over_shoulder(outer, Vector2(-0.052, 0.232), -x_top, Vector2(-0.024, 0.356), 0.004)
			var right: Array = HumanBody.over_shoulder(outer, Vector2(0.052, 0.232), x_top, Vector2(0.024, 0.356), 0.004)
			var back_pts: PackedVector3Array = right[0]
			var back_faces: PackedVector3Array = right[1]
			back_pts.reverse()
			back_faces.reverse()
			pts.append_array(left[0])
			faces.append_array(left[1])
			pts.append_array(back_pts)
			faces.append_array(back_faces)
			pts.append(Vector3(0.056, 0.196, cz))
			faces.append(Vector3.FORWARD)
			k.band(pts, faces, 0.0085, 0.005, Color("8a5a3c"))
			k.rbox(Vector3(0, 0.15, cz), Vector3(0.14, 0.1, 0.075), 0.012, box)
			k.rbox(Vector3(0, 0.15, cz - 0.042), Vector3(0.066, 0.066, 0.02), 0.01, BRASS)
			k.rbox(Vector3(0, 0.15, cz - 0.056), Vector3(0.04, 0.04, 0.012), 0.008, Color("1d2a33"))
			k.rbox(Vector3(0.042, 0.208, cz), Vector3(0.03, 0.02, 0.03), 0.006, BRASS)
		"register":
			_register(k, frame_body, build)
	if options.get("bag", "") == "satchel" and accessory != "satchel":
		_crossbody_satchel(k, outer)
	return outer


## A shoulder strap of a pack whose front stands `face` behind the middle of the body: from the top of the pack
## over the shoulder, down the chest outside the collar and inside the sleeve, round under the arm and back to the
## lower corner of the pack. It lies on the cloth all the way.
## `shine`: the color of a reflective band across it, on the chest, with the ladder of webbing under it.
static func _pack_strap(k: MeshKit, o: HumanBody.Outer, s: float, face: float, tone: Color, half: float, shine := Color.TRANSPARENT) -> void:
	const THICK := 0.007
	var off := THICK * 0.5 + 0.001
	var x_top := o.strap_x(half)
	var chest := Vector2(s * (x_top + 0.020), 0.192)
	var pts := PackedVector3Array([Vector3(s * 0.084, 0.108, face + 0.012)])
	var faces := PackedVector3Array([Vector3(s * 0.7, 0, 0.7)])
	var front := o.angle(chest.x, chest.y, true)
	var behind := o.angle(s * 0.088, 0.124, false)
	for t: float in [1.0, 0.74, 0.48, 0.22]:
		var a := lerpf(front, behind, t)
		var y := lerpf(chest.y, 0.118, pow(t, 0.55)) # it leaves the chest downward before it turns to the back
		pts.append(o.at(a, y, off))
		faces.append(o.out(a, y))
	var laid: Array = HumanBody.over_shoulder(o, chest, s * x_top, Vector2(s * (x_top - 0.010), 0.335), off)
	pts.append_array(laid[0])
	faces.append_array(laid[1])
	pts.append(Vector3(s * (x_top - 0.014), 0.322, face + 0.014))
	faces.append(Vector3(0, 0.5, 1).normalized())
	k.band(pts, faces, half, THICK, tone)
	if shine.a > 0.0:
		# What is sewn on it lies along the same line, a little further out.
		for mark: Array in [[0.30, 0.62, tone.darkened(0.34), 0.55], [0.17, 0.215, shine, 1.02], [0.44, 0.47, tone.darkened(0.45), 1.04], [0.56, 0.59, tone.darkened(0.45), 1.04]]:
			var line := PackedVector3Array()
			var out := PackedVector3Array()
			for end: float in [mark[0], (float(mark[0]) + float(mark[1])) * 0.5, mark[1]]:
				var at: float = end * (laid[0].size() - 1)
				var i := mini(int(at), laid[0].size() - 2)
				var way: Vector3 = (laid[1][i] as Vector3).lerp(laid[1][i + 1], at - i).normalized()
				line.append((laid[0][i] as Vector3).lerp(laid[0][i + 1], at - i) + way * (0.0024 if float(mark[3]) > 1.0 else 0.0014))
				out.append(way)
			k.band(line, out, half * float(mark[3]), THICK, mark[2])


## A leather satchel on a strap across the body: from the right shoulder down the chest and down the back to the
## bag, which rests behind the left hip, clear of the hand that hangs beside it. The strap lies on the cloth.
static func _crossbody_satchel(k: MeshKit, o: HumanBody.Outer) -> void:
	const HALF := 0.0105
	const THICK := 0.006
	var hide := Color("7d5135")
	var strap := hide.darkened(0.24)
	var off := THICK * 0.5 + 0.001
	var at_bag := deg_to_rad(-46.0)
	var hang := -0.004
	var pts := PackedVector3Array()
	var faces := PackedVector3Array()
	for t: float in [0.0, 0.5]: # from the bag round the side of the hip
		var a := lerpf(at_bag, -PI * 0.5, t)
		var y := lerpf(hang, 0.045, t)
		pts.append(o.at(a, y, off))
		faces.append(o.out(a, y))
	var side := Vector2(-o.ring(0.05)[1] * 0.998, 0.05)
	var laid: Array = HumanBody.over_shoulder(o, side, o.strap_x(HALF), Vector2(MeshKit.loft_point(o.ring(hang), at_bag).x, hang), off, 7)
	pts.append_array(laid[0])
	faces.append_array(laid[1])
	k.band(pts, faces, HALF, THICK, strap)
	# The bag, flat against the hip.
	var held := k.base
	k.base = held * HumanBody.hung(o, at_bag, hang - 0.04, 0.001)
	k.rbox(Vector3(0, -0.012, 0.031), Vector3(0.140, 0.124, 0.060), 0.018, hide)
	k.rbox(Vector3(0, 0.032, 0.034), Vector3(0.146, 0.052, 0.066), 0.014, hide.lightened(0.10))
	for along: float in [-0.034, 0.034]:
		k.rbox(Vector3(along, -0.022, 0.062), Vector3(0.050, 0.070, 0.016), 0.008, hide.darkened(0.10))
		k.rbox(Vector3(along, 0.002, 0.070), Vector3(0.014, 0.018, 0.008), 0.003, BRASS)
	k.base = held


## Luna's leather belt, under the hem of her cropped jacket and outside the tee, with the case of the Register behind
## the right hip.
static func _register(k: MeshKit, body := "f", build := "adult") -> void:
	var hide := Color("6a442b")
	k.stuff = MeshKit.HARD
	var t := HumanBody.trunk(body, build)
	var ring := HumanBody.closed(HumanBody.worn(t, -0.006, 0.020, 0.013))
	k.form(ring, hide, Transform3D.IDENTITY, 1, [], 26)
	var mid := HumanBody.row(t, 0.007)
	var front := mid[2] + 0.014
	var back := mid[3] + 0.014
	k.rbox(Vector3(0, 0.007, -front - 0.003), Vector3(0.032, 0.028, 0.010), 0.004, BRASS)
	k.rbox(Vector3(0, 0.007, -front - 0.007), Vector3(0.018, 0.015, 0.005), 0.002, hide.darkened(0.32))
	var held := k.base
	k.base = held * HumanBody.hung(HumanBody.plain(t, 0.014), deg_to_rad(38.0), 0.007, 0.001)
	k.rbox(Vector3(0, -0.026, 0.015), Vector3(0.074, 0.088, 0.030), 0.009, hide.lightened(0.05))
	k.rbox(Vector3(0, -0.006, 0.018), Vector3(0.077, 0.050, 0.031), 0.008, hide.darkened(0.10))
	k.rbox(Vector3(0, -0.028, 0.034), Vector3(0.013, 0.022, 0.005), 0.002, BRASS)
	k.base = held


## A haori over a shirt with crossed collars and a sash. The coat is one shell from the shoulders to the hem, cut on the
## trunk `t` like every other garment and open in front, with one band all along its edge: up a front, round the neck and
## down the other. Over a skirt it is a short one, which ends above the pleats. It bends with whoever wears it, see
## _loosen_coat().
static func _haori(k: MeshKit, t: Array, color: Color, accent: Color, bottom: Color, skin: Color, pattern: int, short: bool) -> HumanBody.Outer:
	const HIPS := -0.045
	const CHEST := 0.25 # the coat hangs from here
	const TOP := 0.408
	var light := color.lerp(CREAM, 0.75)
	var shirt := HumanBody._shirt(k, t, skin, CREAM, 0.030 if short else 0.004, 0.414, [0.008, 0.008, 0.004, 0.004])
	k.decal(shirt, [Vector2(-0.034, 0.402), Vector2(0.034, 0.402), Vector2(0.0, 0.325)], skin, 0.002)
	k.stroke(shirt, [Vector2(-0.040, 0.402), Vector2(-0.018, 0.352), Vector2(0.03, 0.27)], 0.012, bottom.lightened(0.15), 0.004, 1.0)
	k.stroke(shirt, [Vector2(0.040, 0.402), Vector2(0.018, 0.352), Vector2(0.0, 0.316)], 0.012, bottom.lightened(0.15), 0.004, 1.0)
	k.form(HumanBody.closed(HumanBody.worn(t, 0.026 if short else 0.0, 0.080, 0.0165)), color.darkened(0.22), Transform3D.IDENTITY, 1, [], 26)
	# The coat.
	var hem := -0.112 if short else -0.27
	var band := Vector2(hem + 0.014, hem + 0.036) if short else Vector2(hem + 0.028, hem + 0.056)
	var fit := [[CHEST, 0.022], [0.345, 0.017], [TOP, 0.019]]
	var sections := HumanBody.worn(t, CHEST, TOP, fit)
	while sections[1][0] < CHEST + 0.03: # two sections side by side would be a crease
		sections.remove_at(1)
	# From the chest it falls to the hem in one line, and goes in at the waist much less than a body does.
	var chest: Array = sections[0]
	var broad := HumanBody.row(t, HIPS)
	var ease_ := Vector3(0.056, 0.060, 0.056) if short else Vector3(0.051, 0.063, 0.057) # at the sides, in front, behind
	var down := [hem, band.x, band.y, -0.045, 0.0] if short else [hem, band.x, band.y, -0.175, -0.13, -0.085, -0.045, 0.0]
	down.append_array([0.05, 0.10, 0.15, 0.20])
	down.reverse()
	for y: float in down:
		var fall := pow((CHEST - y) / (CHEST - hem), 1.25)
		var body := HumanBody.row(t, y)
		var row := [y]
		for c in range(1, 7):
			var at := lerpf(chest[c], broad[c] + (ease_[c - 1] if c < 4 else 0.0), fall)
			row.append(lerpf(at, body[c] + (0.030 if c < 4 else 0.0), 0.4 * exp(-pow((y - 0.11) / 0.07, 2.0))))
		sections.push_front(row)
	var marks := [[band.x, band.y, accent if pattern == 1 else light]] if pattern > 0 else []
	var open_ := [[hem, 0.074], [0.0, 0.062], [0.2, 0.058], [0.33, 0.052], [TOP, 0.036]]
	_stay(k)
	var coat := k.shell(sections, color, 0.0, open_, 0.012, 2, HumanBody.tones(sections, color, marks), 28)
	_seam(k, coat, [Vector2(0, 0.40), Vector2(0, 0.15), Vector2(0, hem + 0.004)], color, 1.0, 0.0072)
	if pattern == 2: # a round mark between the shoulders
		k.decal(coat, MeshKit.oval(Vector2(0, 0.31), 0.034, 0.034), light, 0.0078, Color.TRANSPARENT, 1.0)
		k.decal(coat, MeshKit.oval(Vector2(0, 0.31), 0.021, 0.021, 0, 5), color.darkened(0.2), 0.0092, Color.TRANSPARENT, 1.0)
	var o := HumanBody.Outer.new()
	o.body = t
	o.surf = coat
	o.lift = 0.006
	o.ridge = 0.006
	o.collar = coat.rows[coat.rows.size() - 1][1] + 0.010
	var line := PackedVector3Array()
	var faces := PackedVector3Array()
	var last := coat.rows.size() - 1
	for i in last + 1:
		var row := coat.rows[i]
		var a := MeshKit.reach_of(row, open_, float(i) / last) - 0.006 / maxf(row[1], 0.01)
		var out := o.out(a, clampf(row[0], hem + 0.006, TOP - 0.006))
		line.append(MeshKit.loft_point(row, a) + out * 0.002)
		faces.append(out)
	var neck := coat.rows[last]
	var turn := MeshKit.reach_of(neck, open_, 1.0)
	for i in range(1, 7): # up round the neck, where it stands
		var a := turn * (1.0 - i / 6.0)
		line.append(MeshKit.loft_point(neck, a) + Vector3(0, 0.017 * smoothstep(0.0, 0.6, i / 6.0), 0))
		faces.append(Vector3(sin(a), 0.25, cos(a)).normalized())
	for i in range(line.size() - 2, -1, -1):
		line.append(line[i] * Vector3(-1, 1, 1))
		faces.append(faces[i] * Vector3(-1, 1, 1))
	var halves := PackedFloat32Array()
	halves.resize(line.size())
	halves.fill(0.0165)
	_ribbon(k, line, faces, halves, 0.017, light, 1)
	_loosen_coat(k)
	# Braided tie: a cord from each front into a bow with two tassels.
	var z := -shirt.row_at(0.208)[2] - 0.012
	for s: float in [-1.0, 1.0]:
		var sewn := coat.point(Vector2(s * (coat.edge(0.225) + 0.008), 0.225), -1.0) + Vector3(0, 0, -0.012)
		k.tube([sewn, sewn.lerp(Vector3(0, 0.208, z), 0.5) + Vector3(0, -0.004, -0.004), Vector3(0, 0.208, z)], [0.0055, 0.0055, 0.0055], accent, 1.0, Vector3.UP, 7)
		k.tube([Vector3(0, 0.208, z - 0.002), Vector3(s * 0.026, 0.226, z - 0.011), Vector3(s * 0.04, 0.208, z - 0.010), Vector3(s * 0.022, 0.196, z - 0.008), Vector3(0, 0.206, z - 0.004)], [0.005, 0.007, 0.007, 0.006, 0.005], accent, 0.8, Vector3.BACK, 7)
		k.tube([Vector3(0, 0.204, z - 0.002), Vector3(s * 0.012, 0.17, z - 0.005), Vector3(s * 0.016, 0.125, z)], [0.005, 0.005, 0.010], accent, 0.8, Vector3.BACK, 7)
	k.ball(Vector3(0, 0.207, z - 0.006), Vector3(0.012, 0.011, 0.009), accent.darkened(0.12), V, 10)
	return o


## What was made since the last call goes with the chest alone, bone 5 of HumanModel._hanging().
static func _stay(k: MeshKit) -> void:
	for i in k.verts.size() - k.bones.size() / 4:
		k.bones.append_array([5, 0, 0, 0])
		k.weights.append_array([1.0, 0.0, 0.0, 0.0])


## What was made since then is a coat: it goes with the chest down to the waist, and below it with the thighs, as a skirt
## does and on the same bones (HumanBody.skirt), but for its back, which has four of its own: 6 and 7 on the right thigh
## and the left one, 8 and 9 on them again near the hem. See HumanModel._hang().
static func _loosen_coat(k: MeshKit) -> void:
	var chest_bone := PackedInt32Array([5, 0, 0, 0])
	var whole_weight := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	for i in range(k.bones.size() / 4, k.verts.size()):
		var p := k.verts[i]
		if p.y > 0.021: # all the chest's, as most of it is
			k.bones.append_array(chest_bone)
			k.weights.append_array(whole_weight)
			continue
		var late := 0.05 * smoothstep(0.0, 0.06, p.z) # behind it goes round the seat of the trousers first
		var leg := smoothstep(0.004 - late * 0.7, -0.085 - late * 1.3, p.y)
		var low := smoothstep(-0.085 - late, -0.20 - late * 0.4, p.y)
		var chest := (1.0 - leg) * smoothstep(-0.05, 0.02, p.y)
		var behind := smoothstep(-0.05, 0.05, p.z)
		var shared := lerpf(0.06, 0.13, behind) # there both legs pull at one cloth
		var right := smoothstep(-shared, shared, p.x)
		# Only four at a time: the sides belong to one leg, and the front and the back to one kind of bone.
		var pulls := PackedFloat32Array([1.0 - leg - chest, # by bone
			leg * right * (1.0 - behind) * (1.0 - low), leg * (1.0 - right) * (1.0 - behind) * (1.0 - low),
			leg * right * (1.0 - behind) * low, leg * (1.0 - right) * (1.0 - behind) * low, chest,
			leg * right * behind * (1.0 - low), leg * (1.0 - right) * behind * (1.0 - low),
			leg * right * behind * low, leg * (1.0 - right) * behind * low])
		var whole := 0.0
		var from := k.weights.size()
		for n in 4:
			var most := 0
			for bone in range(1, 10):
				if pulls[bone] > pulls[most]:
					most = bone
			k.bones.append(most)
			k.weights.append(maxf(pulls[most], 0.0))
			whole += maxf(pulls[most], 0.0)
			pulls[most] = -1.0
		for n in range(from, from + 4):
			k.weights[n] /= whole


## The folds of a coat are measured on it as it hangs before it bends, as those of a limb are (MeshKit.bend).
static func _cut_coat(k: MeshKit) -> void:
	_stay(k)
	for i in k.verts.size():
		var p := k.verts[i]
		if k.bones[i * 4] != 5:
			k.uvs[i].x = Cut.COAT
		k.before_bend.append_array([p.x, p.y, p.z, k.norms[i].y])


## A flat strip of cloth through `points`, `halves` wide each way at each of them and with its broad side turned the way
## of `faces`. It goes thin at its edges; `crease` meters deep are the folds that run along it, and `tip` is the color of a
## stripe near its end. A strip that ends where it began is closed.
static func _ribbon(k: MeshKit, points: PackedVector3Array, faces: PackedVector3Array, halves: PackedFloat32Array, thick: float, color: Color, div := 3, crease := 0.0, tip := Color.TRANSPARENT) -> void:
	const ACROSS := 8
	var line := PackedVector3Array()
	var wide := PackedFloat32Array()
	var ups := PackedVector3Array()
	var last := points.size() - 1
	var ring := points[0].is_equal_approx(points[last])
	for i in last * div + 1:
		var a := mini(i / div, last - 1)
		var t := float(i - a * div) / div
		var before := points[a - 1] if a > 0 else (points[last - 1] if ring else points[0])
		var after := points[a + 2] if a + 2 <= last else (points[1] if ring else points[last])
		line.append(points[a].cubic_interpolate(points[a + 1], before, after, t))
		wide.append(lerpf(halves[a], halves[a + 1], t))
		ups.append(faces[a].lerp(faces[a + 1], t))
	var count := line.size()
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var tones := PackedColorArray()
	for q in (range(count) if ring else range(-1, count + 1)): # one row more at each end closes it
		var i := clampi(q, 0, count - 1)
		var next := line[i + 1] if i < count - 1 else (line[1] if ring else line[i])
		var past := line[i - 1] if i > 0 else (line[count - 2] if ring else line[i])
		var along := (next - past).normalized()
		var up := (ups[i] - along * ups[i].dot(along)).normalized()
		var side := along.cross(up)
		var at := float(i) / (count - 1)
		var tone := tip if tip.a > 0.0 and at > 0.84 and at < 0.93 else color
		for j in 2 * ACROSS + 3:
			var outer := j <= ACROSS or j == 2 * ACROSS + 2
			var c := j if j <= ACROSS else (2 * ACROSS + 1 - j if j < 2 * ACROSS + 2 else 0)
			var u := 2.0 * c / ACROSS - 1.0
			var turn := u * 5.2 + 1.3 * sin(at * TAU) # the folds wander a little across it
			var rise := crease * sin(turn) * (1.0 - u * u)
			var slope := crease * (cos(turn) * 5.2 * (1.0 - u * u) - 2.0 * u * sin(turn)) / wide[i]
			var face := 1.0 if outer else -1.0
			var edge := pow(absf(u), 6.0)
			tones.append(tone)
			if q != i:
				pts.append(line[i] + side * u * wide[i] + up * rise)
				nrm.append(-along if q < 0 else along)
				continue
			pts.append(line[i] + side * u * wide[i] + up * (rise + face * thick * 0.5 * sqrt(1.0 - 0.82 * edge)))
			nrm.append(((up - side * slope) * face * (1.0 - 0.6 * edge) + side * signf(u) * edge).normalized())
	k.grid(pts, nrm, pts.size() / (2 * ACROSS + 3), 2 * ACROSS + 3, color, Transform3D.IDENTITY, tones)


## A thin knitted scarf, wound twice round the neck outside of whatever collar is worn, its ends hanging side by side down
## the right of the chest: the braid lies on the left. All of it rests on the cloth of `o`.
static func _scarf(k: MeshKit, o: HumanBody.Outer, color: Color) -> void:
	const TURNS := 20
	var cloth := k.stuff
	k.stuff = MeshKit.KNIT
	# The ends first: [x, height] down the chest, the longer one under the other.
	for end: Array in [[0.011, 0.008, [[0.034, 0.385], [0.050, 0.345], [0.057, 0.29], [0.060, 0.23], [0.061, 0.165]]],
			[0.004, 0.0, [[0.046, 0.385], [0.070, 0.35], [0.079, 0.305], [0.082, 0.25]]]]:
		var pts := PackedVector3Array()
		var faces := PackedVector3Array()
		var halves := PackedFloat32Array()
		for at: Array in end[2]:
			var a := o.angle(at[0], at[1], true)
			var p := o.at(a, at[1], 0.004 + end[0] + (0.009 if o.aside > 0.0 else 0.0)) # over the pockets of a vest
			if not pts.is_empty(): # it hangs straight down from a bust, and does not follow it in
				p.z = minf(p.z, pts[pts.size() - 1].z + 0.004)
			pts.append(p)
			faces.append(o.out(a, at[1]))
			halves.append(0.019 + 0.006 * smoothstep(0.38, 0.20, at[1]))
		_ribbon(k, pts, faces, halves, 0.006, color.darkened(0.05) if end[1] > 0.0 else color, 4, 0.0014, CREAM)
	# Then the turns, the lower one first: each lies from its outer edge, on the shoulders, up to its inner one, on the neck.
	for wound: Array in [[0.026, 0.006, 0.0, 0.034, -0.010], [0.015, -0.001, 0.013, 0.033, 0.008]]: # reach of both edges, lift, height, slant
		var pts := PackedVector3Array()
		var faces := PackedVector3Array()
		var halves := PackedFloat32Array()
		for i in TURNS + 1:
			var a := TAU * (i % TURNS) / TURNS
			var way := Vector3(sin(a), 0, cos(a) * 0.94)
			var front := smoothstep(0.1, -1.0, cos(a))
			var low: Vector3 = way * (o.collar + wound[0]) + Vector3(0, 0, 0.004)
			var high: Vector3 = way * (o.collar + wound[1]) + Vector3(0, 0, 0.004)
			low.y = maxf(lerpf(0.392, 0.366, front), _rests(o, a, Vector2(low.x, low.z).length())) + wound[2] + wound[4] * sin(a) + 0.003
			high.y = low.y + wound[3] - 0.006 * front
			pts.append((low + high) * 0.5)
			var up: Vector3 = (high - low).normalized()
			faces.append((way - up * way.dot(up)).normalized())
			halves.append(low.distance_to(high) * 0.5)
		_ribbon(k, pts, faces, halves, 0.008, color, 2, 0.0022)
	k.stuff = cloth


## How high the cloth of `o` is `far` from the middle, at an angle: where something laid round the neck comes to rest.
static func _rests(o: HumanBody.Outer, a: float, far: float) -> float:
	var low := 0.30
	var high := 0.42
	for i in 12:
		var mid := (low + high) * 0.5
		var p := o.at(a, mid)
		if Vector2(p.x, p.z).length() > far:
			low = mid
		else:
			high = mid
	return low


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


# --- limbs (built for the right side) ---

## The wide sleeve of a haori, in one piece from the shoulder to its hem below the elbow, with its lining. It bends as an arm
## does (MeshKit.bend). Broad from front to back at the hem, and round where it joins the coat.
static func _upper(k: MeshKit, l: HumanBody.Limb, color: Color) -> void:
	var light := color.lerp(CREAM, 0.75)
	k.lathe([Vector2(0.028, -0.315), Vector2(0.074, -0.345), Vector2(0.088, -0.345), Vector2(0.086, -0.334)], light, Transform3D.IDENTITY, 0.72, 1.18, 3, [color.darkened(0.22), light], 20) # what shows inside it
	var rows := []
	for at: Vector2 in [Vector2(0.087, -0.340), Vector2(0.0845, -0.3231), Vector2(0.0840, -0.3230), Vector2(0.076, -0.275), Vector2(0.069, -0.235), Vector2(0.063, -0.20), Vector2(0.058, -0.16), Vector2(0.054, -0.09), Vector2(0.052, -0.05), Vector2(0.046, 0.0), Vector2(0.034, 0.02)]:
		var low := smoothstep(-0.08, -0.32, at.y)
		var deep := at.x * 1.02 * lerpf(1.0, 1.157, low)
		rows.append([at.y, at.x * 0.9 * lerpf(1.0, 0.8, low), deep, deep, 2.0, 0.0, 0.0])
	l.form(k, "cloth", rows, color, [[-9.0, -0.32305, light]], 20)


## Graceful anime hand, palm toward the body: articulated tapered fingers, the natural curve of the thumb and the mounds
## at its root. The palm itself is HumanBody.PALM, in one piece with the arm.
static func _hand(k: MeshKit, skin: Color, fem := false) -> void:
	var tuck := skin.lerp(Color("7d3a32"), 0.38)
	var nail := skin.lerp(Color("fff0ea"), 0.42)
	var fw := 0.86 if fem else 0.96
	var cloth := k.stuff
	k.stuff = MeshKit.SKIN
	k.ball(Vector3(-0.008, -0.222, -0.015 * fw), Vector3(0.010 * fw, 0.020, 0.013 * fw), skin, Vector3(12, 0, 0), 10)
	k.ball(Vector3(-0.006, -0.224, 0.017 * fw), Vector3(0.0085 * fw, 0.021, 0.010 * fw), skin, V, 10)
	for i in 4:
		# Index to little finger: slender articulated anime fingers tapering cleanly to the tips.
		var z: float = (-0.0225 + i * 0.0152) * fw
		var l: float = ([0.95, 1.08, 1.01, 0.80][i]) * (1.02 if fem else 1.0)
		var curl := 0.22 + i * 0.11
		var line := PackedVector3Array([Vector3(0.003, -0.246, z * 0.98)])
		for j in 3:
			var tilt := -curl * (0.35 + j * 0.85)
			line.append(line[j] + Vector3(sin(tilt), -cos(tilt), signf(z) * -0.025) * [0.027, 0.022, 0.017][j] * l)
		var thick: float = ([1.0, 1.02, 0.96, 0.82][i]) * (0.76 if fem else 0.86)
		k.tube(line, [0.0086 * thick, 0.0078 * thick, 0.0068 * thick, 0.0048 * thick], skin, 0.94, Vector3.BACK, 8, 3)
		k.ball(Vector3((0.0072 if i in [1, 2] else 0.0050) * fw, -0.246, z), Vector3(0.0042 * fw, 0.0085, 0.0054 * fw), skin, V, 8)
		var tip := line[3].lerp(line[2], 0.14)
		k.ball(tip + Vector3(0.0042 * thick, -0.0005, 0), Vector3(0.0018, 0.0050, 0.0036 * thick), nail, Vector3(0, 0, rad_to_deg(-curl * 2.0)), 8)
		if i > 0:
			k.tube([Vector3(0.0062 * fw, -0.244, z - 0.0076 * fw), Vector3(0.0046 * fw, -0.264, z - 0.0076 * fw)], [0.0016, 0.0014], tuck, 1.0, Vector3.BACK, 5, 1)
	k.tube([Vector3(-0.005, -0.208, -0.019 * fw), Vector3(-0.010, -0.228, -0.036 * fw), Vector3(-0.014, -0.247, -0.042 * fw), Vector3(-0.018, -0.263, -0.040 * fw)], [0.011 * fw, 0.0095 * fw, 0.0080 * fw, 0.0055 * fw], skin, 0.96, Vector3.BACK, 9, 3)
	k.ball(Vector3(-0.013, -0.258, -0.046 * fw), Vector3(0.0034, 0.0052, 0.0022), nail, Vector3(14, 0, -16), 8)
	k.stuff = cloth


## The bare forearm in that sleeve.
static func _fore(k: MeshKit, _top: String, _color: Color, skin: Color, _accent: Color, _rolled := false, watch := false, body := "m") -> void:
	var fem := body == "f"
	k.form(HumanBody.bare_fore(fem, 0.84 if fem else 1.0), skin, Transform3D.IDENTITY, 2, [], 14)
	var wrist := k.base
	k.base = wrist * MeshKit.at(Vector3(0, -0.032, 0), V, Vector3(0.86, 0.86, 0.84))
	_hand(k, skin, fem)
	k.base = wrist
	if watch:
		_watch_band(k)


## Slanted front pocket at the hip, its edge stitched in a paler thread.
static func _pocket(k: MeshKit, leg: MeshKit.Surf, bottom: Color) -> void:
	k.stroke(leg, [Vector2(0.024, -0.03), Vector2(0.051, -0.092)], 0.0085, bottom.darkened(0.35), 0.0022, 1.0)
	k.stroke(leg, [Vector2(0.018, -0.034), Vector2(0.044, -0.096)], 0.004, bottom.lerp(CREAM, 0.28), 0.0026, 1.0)


## What a hand carries, hanging from the elbow joint: with the forearm level, the front (-Z) of these points up.
static func _held(k: MeshKit, kind: String, accent: Color) -> void:
	match kind:
		"phone":
			k.rbox(Vector3(-0.012, -0.262, -0.036), Vector3(0.05, 0.096, 0.01), 0.004, INK)
			k.rbox(Vector3(-0.012, -0.262, -0.0415), Vector3(0.043, 0.084, 0.002), 0.001, Color("9fe3ea"))
			k.rbox(Vector3(-0.012, -0.262, -0.031), Vector3(0.0515, 0.0975, 0.004), 0.002, accent)
		"tablet":
			k.rbox(Vector3(-0.02, -0.262, -0.036), Vector3(0.138, 0.186, 0.010), 0.008, Color("8692a2"))
			k.rbox(Vector3(-0.02, -0.262, -0.0420), Vector3(0.126, 0.172, 0.002), 0.004, Color("a9e2ec"))
			k.rbox(Vector3(-0.02, -0.262, -0.0302), Vector3(0.142, 0.190, 0.004), 0.006, Color("939faf"))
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


## Outline of a right foot, `wide` meters from its middle to the ball: round heel, narrow waist, toes toward the
## big one. It comes up round the shoe, so no gap shows between them; `tread` is what touches the ground.
static func _sole(k: MeshKit, wide: float, thick: float, color: Color, tread: Color) -> void:
	var foot := PackedVector2Array()
	for p: Array in [[0.0, -0.092], [0.62, -0.08], [0.82, -0.045], [0.78, 0.0], [1.0, 0.07], [0.86, 0.12], [0.4, 0.15], [-0.2, 0.158], [-0.74, 0.132], [-0.96, 0.08], [-0.7, 0.0], [-0.8, -0.045], [-0.62, -0.08]]:
		foot.append(Vector2(p[0] * wide, p[1]))
	const UP := 0.009
	const SUNK := 0.003 # the sole ends inside the tread: with both on one plane they would flicker, seen from below
	var high := thick + UP - SUNK
	k.plate(foot, high, color, MeshKit.at(Vector3(0, -0.42 + SUNK + high * 0.5, 0), Vector3(-90, 0, 0)), 2, 0.004)
	k.plate(foot, 0.007, tread, MeshKit.at(Vector3(0, -0.4165, -0.0005), Vector3(-90, 0, 0), Vector3(1.03, 1.012, 1.0)), 2, 0.002)


## Command watch strap and bezel built onto the left forearm (in right-hand space before mirroring: +X is outer wrist).
static func _watch_band(k: MeshKit, matte_dark := false) -> void:
	var band := Color("22252e") if matte_dark else Color("2b384c")
	var rim := Color("2d313d") if matte_dark else Color("436888")
	k.lathe([Vector2(0.019, -0.186), Vector2(0.0285, -0.185), Vector2(0.0305, -0.172), Vector2(0.0285, -0.159), Vector2(0.019, -0.158)], band, Transform3D.IDENTITY, 0.96, 1.08, 2, [band, rim, rim, band], 18)
	# Round armored bezel housing on the outer side of the wrist + side crown nub.
	k.torus(MeshKit.at(Vector3(0.0255, -0.172, 0.0), Vector3(0, 0, 90)), 0.017, 0.005, band.lightened(0.1), 1.0, 1.0, 18)
	k.rbox(Vector3(0.021, -0.172, 0.0), Vector3(0.014, 0.034, 0.034), 0.006, band)
	if not matte_dark:
		k.ball(Vector3(0.026, -0.154, -0.01), Vector3(0.004, 0.005, 0.004), BRASS, V, 8)


## Glowing cyan holographic dial and wrist-band light ring for the command watch on fore_l.
static func watch_glow() -> ArrayMesh:
	return _once("watch_glow", func(k: MeshKit) -> void:
		var core := Color("c8fbff")
		var cyan := Color("5fe0e6")
		# Luminous dial face on the outer side of the left wrist (-X after mirroring).
		k.ball(Vector3(-0.0295, -0.172, 0.0), Vector3(0.0055, 0.0165, 0.0165), core, V, 16)
		k.torus(MeshKit.at(Vector3(-0.0305, -0.172, 0.0), Vector3(0, 0, 90)), 0.0165, 0.0028, cyan, 1.0, 1.0, 18)
		# Crisp glowing cyan trim line encircling the strap so the watch reads from behind too.
		k.torus(MeshKit.at(Vector3(0, -0.172, 0), V), 0.0295, 0.0026, cyan, 0.98, 1.08, 20))


## The brass of a small lantern that hangs from the fingers. Its glass is a kokoro of its own, see HumanModel.build().
static func lantern() -> ArrayMesh:
	return _once("lantern", func(k: MeshKit) -> void:
		k.tube([Vector3(0, -0.1, -0.045), Vector3(0, -0.045, -0.034), Vector3(0, -0.027, 0), Vector3(0, -0.045, 0.034), Vector3(0, -0.1, 0.045)], [0.0035, 0.0035, 0.0035, 0.0035, 0.0035], BRASS, 1.0, Vector3.RIGHT, 6, 4)
		k.lathe([Vector2(0, -0.112), Vector2(0.05, -0.112), Vector2(0.044, -0.098), Vector2(0.018, -0.086), Vector2(0, -0.082)], BRASS, Transform3D.IDENTITY, 1, 1, 2, [], 12)
		k.lathe([Vector2(0, -0.238), Vector2(0.046, -0.238), Vector2(0.046, -0.226), Vector2(0, -0.222)], BRASS.darkened(0.15), Transform3D.IDENTITY, 1, 1, 1, [], 12)
		for x: float in [-0.036, 0.036]:
			for z: float in [-0.036, 0.036]:
				k.tube([Vector3(x, -0.108, z), Vector3(x, -0.232, z)], [0.0028, 0.0028], BRASS, 1.0, Vector3.RIGHT, 5, 1))
