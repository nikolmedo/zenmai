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
		"trim": look.get("trim", "fdfaf4"), "pack": look.get("pack", ""), "bag": look.get("bag", ""),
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
	out.hair = _once("hair|%s|%s|%s|%s|%s|%s" % [look.hair, look.hat, hair, top, accent, streak], func(k: MeshKit) -> void: HumanHair.build(k, look.hair, look.hat, hair, top, accent, streak))
	var plait := " " + str(hair) if look.hair == "braid" else ""
	out.torso = _once("torso|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [look.top, look.accessory, top, skin, bottom, seated, style, accent, tucked, look.build, body] + plait + str(options), func(k: MeshKit) -> void:
		k.bare = skin
		_torso(k, look.top, look.accessory, top, skin, bottom, accent, style, seated, tucked, folds, body, look.build, options)
		if plait != "":
			_plait(k, hair, accent, body, look.build, {"tshirt": 0.009, "jacket": 0.022, "blazer": 0.018, "hoodie": 0.021, "vest": 0.025, "haori": 0.03}.get(look.top, 0.014))
		_figure(k, look.build)
		_cut_as(k, Cut.TRUNK))
	out.pelvis = _once("pelvis|%s|%s|%s|%s" % [bottom, body, look.build, tucked], func(k: MeshKit) -> void:
		k.stuff = _trousers_of(look, bottom)
		HumanBody.pelvis(k, bottom, body, look.build, tucked)
		_cut_as(k, Cut.SEAT))
	var over: String = look.top if tails != "apron" else "none" # that one hangs from the thighs
	out.skirt = _once("skirt|%s|%s|%s|%s" % [over == "apron", top, look.bottom == "skirt", bottom] + (str(size) if sits(look) else ""), func(k: MeshKit) -> void:
		_skirt(k, over, top, look.bottom, bottom, size if sits(look) else {})
		_cut_as(k, Cut.HANGING))
	if look.hold not in ["none", "lantern"]:
		out.held = _once("held|%s|%s" % [look.hold, accent], func(k: MeshKit) -> void: _held(k, look.hold, accent), look.hold == "bag")
	for side: String in ["r", "l"]:
		var left := side == "l"
		out["upper_" + side] = _once("upper|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [side, look.top, top, skin, accent, fem, options.trim, style, strong], func(k: MeshKit) -> void:
			k.bare = skin
			if look.top == "haori":
				_upper(k, look.top, top, skin, (folds + int(left)) % 3)
			else:
				HumanBody.upper(k, look.top, top, skin, accent, fem, Color(String(options.trim)), style, strong)
			_cut_as(k, Cut.UPPER), left)
		out["fore_" + side] = _once("fore|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [side, look.top, top, skin, accent, rolled, left and show_watch, fem, style, wristbands, dark_watch, strong], func(k: MeshKit) -> void:
			k.bare = skin
			if look.top == "haori" and not rolled:
				_fore(k, look.top, top, skin, accent, (folds + int(left)) % 3, rolled, left and show_watch, body)
			else:
				HumanBody.fore(k, look.top, top, skin, accent, rolled, left and show_watch, fem, style, wristbands or (left and dark_watch), strong)
			_cut_as(k, Cut.FORE), left)
		out["thigh_" + side] = _once("thigh|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [side, bottom, legs, leg_skin, worn, fem, cargo, stockings_hex, cargo_straps], func(k: MeshKit) -> void:
			k.bare = skin
			k.stuff = _trousers_of(look, bottom)
			HumanBody.thigh(k, bottom, legs, leg_skin, fem, cargo, stocking_col, cargo_straps)
			if tails == "hanging":
				_tail(k, top, accent, style, look.build, size)
			elif tails == "lap":
				_lap(k, top, accent if style == 1 else top.lerp(CREAM, 0.75))
			elif tails == "apron":
				_apron_half(k, top, size)
			_cut_as(k, Cut.THIGH), left)
		out["shin_" + side] = _once("shin|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [side, bottom, shoes, leg_skin, look.bottom == "trousers", look.shoes, fem, tights, socks_hex + stockings_hex, cargo_straps, look.build in ["athletic", "sturdy"]], func(k: MeshKit) -> void:
			k.bare = skin
			k.stuff = _trousers_of(look, bottom)
			HumanBody.shin(k, bottom, shoes, leg_skin, look.bottom == "trousers", look.shoes, fem, tights == "" and stockings_hex == "", sock_col, cargo_straps, stockings_hex != "", look.build in ["athletic", "sturdy"])
			_cut_as(k, Cut.SHIN), left)
	return out


## Which piece of clothing a mesh is, for the folds human.gdshader lays on it: each gathers in places of its own.
enum Cut { TRUNK, SEAT, UPPER, FORE, THIGH, SHIN, HANGING }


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
	var form: Array = {"child": [0.95, 1.04, 0.07, 0.0], "athletic": [1.06, 1.01, 0.03, 0.0], "sturdy": [1.0, 1.06, 0.27, 0.0], "elder": [0.96, 1.2, 0.14, 0.034]}.get(build, [])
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
	return _once("shadow", func(k: MeshKit) -> void: k.ball(Vector3(0, 0.185, 0.04), Vector3(0.1, 0.115, 0.098), WHITE, V, 10))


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
	[0.014, 0.034, 0.034, 0.038, 2.05, 0.0, -0.052],
	[0.032, 0.058, 0.050, 0.058, 2.12, 0.0, -0.040],
	[0.054, 0.079, 0.069, 0.075, 2.18, 0.0, -0.025],
	[0.078, 0.095, 0.087, 0.091, 2.25, 0.0, -0.013],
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
	var across := exp(-pow(p.x / 0.0105, 2.0))
	var nose := across * exp(-pow((p.y - 0.063) / (0.016 if p.y > 0.063 else 0.0075), 2.0))
	var lips := exp(-pow(p.x / 0.02, 2.0)) * exp(-pow((p.y - 0.037) / 0.011, 2.0))
	return Vector3(p.x, p.y, p.z - 0.0125 * nose - 0.0022 * lips)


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
	[0.66, 0.001, 0.002, 1.10],   # 7: Tobi (friendly masculine curved eyes, broad jaw)
	[1.00, 0.004, 0.003, 0.94],   # 8: Sora
	[1.00, 0.004, 0.002, 0.93],   # 9: Rin
	[0.60, -0.0035, -0.0055, 0.95], # 10: Pipo
]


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
	var nr := 0.037 if fem else (0.049 if build in ["sturdy", "athletic"] else (0.045 if grown else 0.042))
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
	var face := k.form(skull, skin, Transform3D.IDENTITY, 4, [], 40, _features, HumanFace.SPAN)
	k.anime_face_normals(first, k.verts.size())
	for s: float in [-1.0, 1.0]:
		# Ears: whole under a crop, their lower half out of longer hair.
		var ear := Vector3(s * (face.radius_at(0.108) + 0.006), 0.106, 0.012)
		k.ball(ear, Vector3(0.0115, 0.027, 0.018), skin, Vector3(8, s * -18, s * -6), 12)
		k.ball(ear + Vector3(s * 0.004, -0.001, -0.004), Vector3(0.0045, 0.013, 0.008), skin.lerp(line_tone, 0.5), Vector3(8, s * -18, s * -6), 8)
		if glasses:
			var lens := face.point(Vector2(s * HumanFace.EYE_X, HumanFace.EYE_Y + 0.001), -1.0) + Vector3(s * 0.002, 0, -0.012)
			k.torus(MeshKit.at(lens, Vector3(90, -s * 10, 0)), 0.0342, 0.0022, INK, 1.02, 0.96, 28)
			k.tube([lens + Vector3(s * 0.034, 0.004, 0.004), Vector3(s * 0.102, 0.114, -0.048), ear + Vector3(s * 0.004, 0.02, -0.006)], [0.0018, 0.0018, 0.0018], INK, 1.0, Vector3.UP, 6)
	if glasses:
		var bridge := face.point(Vector2(0, HumanFace.EYE_Y + 0.004), -1.0).z - 0.015
		k.tube([Vector3(-0.0135, HumanFace.EYE_Y + 0.003, bridge + 0.003), Vector3(0, HumanFace.EYE_Y + 0.007, bridge), Vector3(0.0135, HumanFace.EYE_Y + 0.003, bridge + 0.003)], [0.0019, 0.0019, 0.0019], INK, 1.0, Vector3.UP, 6)
	if beard == "full":
		# Sculpted chin & lower-jaw beard strictly below the mouth (MOUTH_Y=0.0395); mustache is painted on HumanFace.
		var rows: Array = []
		for i in range(1, 4):
			var row: Array = skull[i].duplicate()
			row[1] = float(row[1]) + 0.004
			row[2] = float(row[2]) + 0.005
			rows.append(row)
		rows[0][0] = -0.006
		k.shell(rows, hair.darkened(0.06), 180.0, Vector2(128.0, 92.0), 0.007, 3, [], 22)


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

const _TRUNK: Array[Vector2] = [Vector2(0, -0.055), Vector2(0.118, -0.05), Vector2(0.114, 0.04), Vector2(0.128, 0.16), Vector2(0.152, 0.295), Vector2(0.148, 0.352), Vector2(0.098, 0.394), Vector2(0.046, 0.426), Vector2(0, 0.432)]


## Organic anatomical shaping with feminine/masculine dimorphism applied to trunk garments before accessories:
## converts circular lathe tubes into realistic human ribcage / tailored jacket silhouettes:
## - Feminine: narrower rounded shoulders, subtle natural bust contour, tapered hourglass waist, curved hips.
## - Masculine: broader straighter athletic shoulders, straighter V-taper torso, leaner hips.
static func _sculpt_trunk(k: MeshKit, from := 0, body := "m", build := "young") -> void:
	var fem := body == "f" and build != "child"
	var bust_amp := 0.026 if (fem and build != "elder") else (0.016 if fem else 0.0)
	for i in range(from, k.verts.size()):
		var p := k.verts[i]
		# Keep the neck and very top collar untouched so heads always seat cleanly.
		var mask := 1.0 - smoothstep(0.382, 0.430, p.y)
		if mask <= 0.001:
			continue
		# Superellipse anatomical cross-section: flattens front chest & back planes and fills shoulder corners naturally.
		var r_xz := Vector2(p.x, p.z).length()
		if r_xz > 0.02:
			var nx := absf(p.x) / r_xz
			var nz := absf(p.z) / r_xz
			var corner := nx * nz
			var chest_band := smoothstep(-0.04, 0.34, p.y) * (1.0 - 0.35 * smoothstep(0.33, 0.39, p.y))
			var boost := ((0.105 if fem else 0.135) * corner * chest_band) * mask
			p.x *= 1.0 + boost
			p.z *= 1.0 + boost * 0.58
		var waist := exp(-pow((p.y - 0.095) / 0.072, 2.0))
		var chest := exp(-pow((p.y - 0.265) / 0.078, 2.0))
		var hip := exp(-pow((p.y + 0.035) / 0.078, 2.0))
		if fem:
			# Feminine dimorphism: softer narrower shoulders, subtle natural bust swell, cinched waist, curved hips.
			var sh_soft := exp(-pow((p.y - 0.35) / 0.048, 2.0)) * smoothstep(0.055, 0.14, absf(p.x))
			p.x *= 1.0 - (0.045 * sh_soft + 0.125 * waist - 0.075 * hip) * mask
			if p.z < 0.0:
				var bust_y := exp(-pow((p.y - 0.252) / 0.052, 2.0))
				var bust_x := exp(-pow((absf(p.x) - 0.042) / 0.056, 2.0)) + 0.42 * exp(-pow(p.x / 0.042, 2.0))
				var under_bust := exp(-pow((p.y - 0.180) / 0.032, 2.0))
				var front_f := smoothstep(-0.015, -0.068, p.z)
				p.z -= bust_amp * bust_y * bust_x * front_f * mask
				p.z *= 1.0 - (0.055 * under_bust + 0.085 * waist) * mask
			else:
				p.z *= 1.0 + (0.02 * chest - 0.11 * waist + 0.055 * hip) * mask
		else:
			# Masculine athletic dimorphism: broader straighter shoulders, straighter athletic torso, lean hips.
			var sh := exp(-pow((p.y - 0.342) / 0.052, 2.0)) * smoothstep(0.06, 0.145, absf(p.x))
			p.x *= 1.0 + (0.05 * sh - 0.02 * waist) * mask
			if p.z < 0.0:
				p.z *= 1.0 + (0.045 * chest - 0.045 * waist) * mask
			else:
				p.z *= 1.0 + (0.035 * chest - 0.075 * waist) * mask
		k.verts[i] = p


## Folds of a garment seen from behind: pulls from the armpits and shoulder blades, and cloth gathering at the waist.
## `top`: where a yoke of another color begins, which the folds of this one stop under.
static func _back(k: MeshKit, surf: MeshKit.Surf, color: Color, lift := 0.0025, way := 0, top := 9.0) -> void:
	var m := 1.0 if way == 1 else -1.0 # nobody's coat hangs the same on both sides
	var cropped: bool = surf is MeshKit.LoftSurf and surf.rows[0][0] > 0.02
	var up := Vector2(0, 0.034 if cropped else 0.0) # what ends at the waist gathers above its band, not across it
	if top < 9.0:
		var lines: Array = []
		match way:
			0:
				for s: float in [-1.0, 1.0]:
					var skew := 0.012 * s
					lines.append([[Vector2(s * 0.126, 0.268 + skew), Vector2(s * 0.094, 0.215), Vector2(s * 0.074, 0.14 + skew)], 0.0075])
					lines.append([[Vector2(s * 0.062, top - 0.012), Vector2(s * 0.068, 0.262 + skew), Vector2(s * 0.058, 0.21)], 0.007])
			_:
				lines.append([[Vector2(m * 0.108, top - 0.01), Vector2(m * 0.09, 0.225), Vector2(m * 0.036, 0.15), Vector2(m * -0.05, 0.11)], 0.01])
				lines.append([[Vector2(m * 0.126, 0.2), Vector2(m * 0.106, 0.145), Vector2(m * 0.06, 0.098)], 0.007])
				lines.append([[Vector2(m * -0.124, 0.262), Vector2(m * -0.106, 0.2), Vector2(m * -0.104, 0.125)], 0.008])
		for line: Array in lines:
			_fold(k, surf, PackedVector2Array(line[0]), color, 1.0, lift, line[1])
		for s: float in [-1.0, 1.0]: # the slack caught by the band at the hem
			_fold(k, surf, [Vector2(s * 0.108, 0.07 - 0.012 * s) + up, Vector2(s * 0.066, 0.044) + up, Vector2(s * 0.022, 0.052 + 0.012 * s) + up], color, 1.0, lift)
		return
	match way:
		0: # Pulled between the shoulder blades, gathered at the waist.
			for s: float in [-1.0, 1.0]:
				var skew := 0.012 * s
				_fold(k, surf, [Vector2(s * 0.126, 0.268 + skew), Vector2(s * 0.094, 0.215), Vector2(s * 0.074, 0.14 + skew)], color, 1.0, lift)
				_fold(k, surf, [Vector2(s * 0.046, 0.335), Vector2(s * 0.066, 0.29 + skew), Vector2(s * 0.058, 0.228)], color, 1.0, lift, 0.007)
				_fold(k, surf, [Vector2(s * 0.108, 0.075 - skew) + up, Vector2(s * 0.066, 0.046) + up, Vector2(s * 0.022, 0.054 + skew) + up], color, 1.0, lift)
				if not cropped:
					_fold(k, surf, [Vector2(s * 0.112, 0.024), Vector2(s * 0.08, 0.004 + skew), Vector2(s * 0.044, 0.01)], color, 1.0, lift, 0.007)
		1, 2: # One long pull from a shoulder to the other hip, a shorter one beside it, the slack caught at the waist.
			_fold(k, surf, [Vector2(m * 0.112, 0.31), Vector2(m * 0.09, 0.225), Vector2(m * 0.036, 0.15), Vector2(m * -0.05, 0.11)], color, 1.0, lift, 0.01)
			_fold(k, surf, [Vector2(m * 0.126, 0.2), Vector2(m * 0.106, 0.145), Vector2(m * 0.06, 0.098)], color, 1.0, lift, 0.007)
			_fold(k, surf, [Vector2(m * -0.124, 0.262), Vector2(m * -0.106, 0.2), Vector2(m * -0.104, 0.125)], color, 1.0, lift, 0.008)
			_fold(k, surf, [Vector2(m * -0.114, 0.05) + up, Vector2(m * -0.07, 0.026) + up, Vector2(m * -0.012, 0.03) + up], color, 1.0, lift, 0.009)
			if not cropped:
				_fold(k, surf, [Vector2(m * 0.112, 0.03), Vector2(m * 0.085, 0.012), Vector2(m * 0.05, 0.02)], color, 1.0, lift, 0.007)


## Clean anime ink cloth fold: crisp dark crease line with a subtle lit ridge beside it.
static func _fold(k: MeshKit, surf: MeshKit.Surf, line: PackedVector2Array, color: Color, side := 1.0, lift := 0.0025, width := 0.0075) -> void:
	k.stroke(surf, line, width * 0.85, color.darkened(0.30).lerp(INK, 0.18), lift, 0.0, side)
	var ridge := PackedVector2Array()
	for p in line:
		ridge.append(p + Vector2(signf(line[0].x) * width * 0.28, width * 0.45))
	k.stroke(surf, ridge, width * 0.30, color.lightened(0.08), lift + 0.0008, 0.0, side)


## Stitched line: crisp, thin, and even.
static func _seam(k: MeshKit, surf: MeshKit.Surf, line: PackedVector2Array, color: Color, side := 1.0, lift := 0.0025) -> void:
	k.stroke(surf, line, 0.0034, color.darkened(0.38).lerp(INK, 0.18), lift, 0.8, side)


static func _torso(k: MeshKit, top: String, accessory: String, color: Color, skin: Color, bottom: Color, accent: Color, pattern: int, seated := false, tucked := false, folds := 0, frame_body := "m", build := "young", options := {}) -> void:
	var dark := color.darkened(0.22)
	var light := color.lerp(CREAM, 0.75)
	var trunk := PackedVector2Array(_TRUNK)
	var garment_start := k.verts.size()
	var outer: HumanBody.Outer = null
	match top:
		"haori":
			var shirt := k.lathe(trunk, CREAM, Transform3D.IDENTITY, 1.0, 0.74, 4, [bottom, bottom], 24)
			k.decal(shirt, [Vector2(-0.034, 0.425), Vector2(0.034, 0.425), Vector2(0.0, 0.325)], skin, 0.002)
			k.stroke(shirt, [Vector2(-0.046, 0.42), Vector2(-0.02, 0.36), Vector2(0.03, 0.27)], 0.012, bottom.lightened(0.15), 0.004, 1.0)
			k.stroke(shirt, [Vector2(0.046, 0.42), Vector2(0.02, 0.36), Vector2(0.0, 0.32)], 0.012, bottom.lightened(0.15), 0.004, 1.0)
			k.lathe([Vector2(0.1, 0.0), Vector2(0.116, 0.005), Vector2(0.117, 0.07), Vector2(0.105, 0.075)], dark, Transform3D.IDENTITY, 1, 0.78, 2, [], 24)
			_coat(k, color, light, accent if pattern == 1 else light, pattern, folds, "short" if tucked else "seat" if seated else "tails")
			# Braided tie: a cord from each lapel into a bow with two tassels.
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.062, 0.232, -0.124), Vector3(s * 0.034, 0.214, -0.135), Vector3(0, 0.208, -0.138)], [0.0065, 0.0065, 0.0065], accent, 1.0, Vector3.UP, 7)
				k.tube([Vector3(0, 0.208, -0.140), Vector3(s * 0.026, 0.226, -0.149), Vector3(s * 0.04, 0.208, -0.148), Vector3(s * 0.022, 0.196, -0.146), Vector3(0, 0.206, -0.142)], [0.006, 0.008, 0.008, 0.007, 0.006], accent, 0.8, Vector3.BACK, 7)
				k.tube([Vector3(0, 0.204, -0.140), Vector3(s * 0.012, 0.17, -0.143), Vector3(s * 0.016, 0.125, -0.138)], [0.006, 0.006, 0.012], accent, 0.8, Vector3.BACK, 7)
			k.ball(Vector3(0, 0.207, -0.144), Vector3(0.013, 0.012, 0.01), accent.darkened(0.12), V, 10)
		"apron":
			var shirt := k.lathe(trunk, CREAM, Transform3D.IDENTITY, 1.0, 0.74, 4, [bottom, bottom], 24) # tucked in
			k.decal(shirt, [Vector2(-0.032, 0.414), Vector2(0, 0.418), Vector2(0.032, 0.414), Vector2(0.018, 0.382), Vector2(0.0, 0.358), Vector2(-0.018, 0.382)], skin, 0.0048)
			k.stroke(shirt, [Vector2(-0.034, 0.414), Vector2(-0.018, 0.38), Vector2(0.0, 0.356), Vector2(0.018, 0.38), Vector2(0.034, 0.414)], 0.006, CREAM.darkened(0.22), 0.0055, 1.0)
			# Cross-back apron straps routed cleanly outside the sculpted shirt back and into the waist tie.
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.074, 0.26, -0.114), Vector3(s * 0.082, 0.345, -0.104), Vector3(s * 0.084, 0.396, -0.048), Vector3(s * 0.082, 0.410, 0.01), Vector3(s * 0.074, 0.38, 0.084), Vector3(s * 0.03, 0.25, 0.122), Vector3(-s * 0.045, 0.12, 0.104), Vector3(-s * 0.072, 0.034, 0.098)], [0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013], color, 0.48, Vector3.BACK, 8)
			_back(k, shirt, CREAM, 0.0025, folds)
			for s: float in [-1.0, 1.0]:
				_fold(k, shirt, [Vector2(s * 0.132, 0.25), Vector2(s * 0.106, 0.2), Vector2(s * 0.1, 0.13)], CREAM, -1.0)
			# Bib and skirt of the apron as shells over the shirt.
			var bib := _shell(k, color, [Vector2(0.118, 0.02), Vector2(0.128, 0.12), Vector2(0.148, 0.27)], 1.05, 0.80, 50.0, 38.0)
			k.stroke(bib, [Vector2(-0.036, 0.185), Vector2(-0.034, 0.128), Vector2(0.034, 0.128), Vector2(0.036, 0.185)], 0.0055, dark, 0.009, 0.8)
			_seam(k, bib, [Vector2(-0.07, 0.252), Vector2(0, 0.252), Vector2(0.07, 0.252)], color, -1.0, 0.009)
			_fold(k, bib, [Vector2(-0.082, 0.1), Vector2(-0.048, 0.082), Vector2(-0.012, 0.088)], color, -1.0, 0.009, 0.011)
			k.lathe([Vector2(0.105, 0.0), Vector2(0.126, 0.005), Vector2(0.126, 0.045), Vector2(0.11, 0.05)], dark, Transform3D.IDENTITY, 1, 0.82, 2, [], 24)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 0.025, 0.102), Vector3(s * 0.05, 0.045, 0.128), Vector3(s * 0.07, 0.02, 0.122)], [0.01, 0.024, 0.016], dark, 0.5, Vector3.BACK, 8)
		_:
			outer = HumanBody.top(k, top, color, skin, accent, pattern, tucked, folds, frame_body, build, options.merged({"accessory": accessory}))
	if outer == null:
		# Neither was cut from the tables of HumanBody: their cloth is where their own outline says.
		var slim := 0.9 if frame_body == "f" and build != "child" else 1.0
		if top == "haori":
			outer = HumanBody.turned(HumanBody.trunk(frame_body, build), [Vector2(0.156, -0.06), Vector2(0.144, 0.05), Vector2(0.148, 0.18),
				Vector2(0.152, 0.30), Vector2(0.146, 0.354), Vector2(0.096, 0.398), Vector2(0.074, 0.426)], 0.86, slim, 0.016)
		else:
			outer = HumanBody.turned(HumanBody.trunk(frame_body, build), _TRUNK.slice(1, _TRUNK.size() - 1), 0.84, slim, 0.024) # the bib stands out of the shirt
	if top in ["haori", "apron"]:
		_sculpt_trunk(k, garment_start, frame_body, build)
		if frame_body == "f" and build != "child": # that shaping was made for a trunk drawn narrower
			for i in range(garment_start, k.verts.size()):
				var p := k.verts[i]
				p.x *= 0.9
				k.verts[i] = p
	match accessory:
		"scarf": # wound round the neck, one end down the back and one down the chest, both lying on the cloth
			k.torus(MeshKit.at(Vector3(0, 0.414, 0.0), Vector3(6, 0, 0)), 0.076, 0.032, accent, 1.1, 1.0, 26, 0.12, 5)
			var tail := PackedVector3Array([Vector3(-0.05, 0.40, 0.072)])
			for at: Array in [[-0.072, 0.30], [-0.062, 0.15], [-0.084, 0.03]]:
				tail.append(outer.at(outer.angle(at[0], at[1], false), at[1], 0.013))
			k.tube(tail, [0.022, 0.034, 0.038, 0.042], accent, 0.3, Vector3.BACK, 10)
			k.tube([tail[2].lerp(tail[3], 0.5) + Vector3(0, 0, 0.002), tail[3].lerp(tail[2], 0.2) + Vector3(0, 0, 0.002)], [0.043, 0.044], CREAM, 0.33, Vector3.BACK, 10, 2)
			var end := PackedVector3Array([Vector3(0.045, 0.405, -0.07)])
			for at: Array in [[0.062, 0.33], [0.056, 0.22]]:
				end.append(outer.at(outer.angle(at[0], at[1], true), at[1], 0.013))
			k.tube(end, [0.022, 0.032, 0.036], accent, 0.32, Vector3.BACK, 10)
		"backpack":
			# It rests on the back of whatever is worn, and its straps lie on that cloth: see HumanBody.Outer.
			if options.get("pack", "") == "field": # an olive and orange rucksack for the field (Tobi)
				var khaki := Color("848255")
				var orange_p := Color("e87e28")
				var strap_dark := Color("3b392e")
				var depth := 0.106
				var pz := outer.back(0.08, 0.33) + depth * 0.5 + 0.001
				k.rbox(Vector3(0, 0.205, pz), Vector3(0.218, 0.286, depth), 0.036, khaki, V, Vector2(0.90, 0.88))
				k.rbox(Vector3(0, 0.310, pz + 0.005), Vector3(0.222, 0.084, depth + 0.006), 0.030, khaki.lightened(0.06))
				k.rbox(Vector3(0, 0.132, pz + depth * 0.5 + 0.016), Vector3(0.174, 0.122, 0.036), 0.016, orange_p)
				k.rbox(Vector3(0, 0.176, pz + depth * 0.5 + 0.031), Vector3(0.158, 0.012, 0.010), 0.004, strap_dark)
				for s: float in [-1.0, 1.0]:
					k.rbox(Vector3(s * 0.115, 0.145, pz + 0.002), Vector3(0.034, 0.114, 0.074), 0.014, orange_p)
					k.rbox(Vector3(s * 0.054, 0.276, pz + depth * 0.5 + 0.006), Vector3(0.018, 0.074, 0.010), 0.003, strap_dark)
					k.rbox(Vector3(s * 0.054, 0.250, pz + depth * 0.5 + 0.010), Vector3(0.022, 0.016, 0.010), 0.003, Color("242420"))
					_pack_strap(k, outer, s, pz - depth * 0.5, strap_dark, 0.014)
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


## A shoulder strap of a pack whose front stands `face` behind the middle of the body: from the top of the pack
## over the shoulder, down the chest outside the collar and inside the sleeve, round under the arm and back to the
## lower corner of the pack. It lies on the cloth all the way.
static func _pack_strap(k: MeshKit, o: HumanBody.Outer, s: float, face: float, tone: Color, half: float) -> void:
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


## Sleek high-waisted brown leather belt seated strictly below Luna's cropped jacket (hem 0.028) and outside jeans/tee.
static func _register(k: MeshKit, body := "f", build := "adult") -> void:
	var hide := Color("6a442b")
	var t := HumanBody.trunk(body, build)
	var ring := HumanBody.closed(HumanBody.worn(t, -0.006, 0.020, 0.013))
	k.form(ring, hide, Transform3D.IDENTITY, 1, [], 26)
	var mid := HumanBody.row(t, 0.007)
	var front := mid[2] + 0.014
	var back := mid[3] + 0.014
	k.rbox(Vector3(0, 0.007, -front - 0.003), Vector3(0.032, 0.028, 0.010), 0.004, BRASS)
	k.rbox(Vector3(0, 0.007, -front - 0.007), Vector3(0.018, 0.015, 0.005), 0.002, hide.darkened(0.32))
	var px := (mid[1] + 0.014) * 0.48
	var pz := back * 0.94
	k.rbox(Vector3(px, -0.004, pz + 0.012), Vector3(0.066, 0.046, 0.028), 0.009, hide.lightened(0.06), Vector3(0, -22, 0))
	k.rbox(Vector3(px, 0.010, pz + 0.014), Vector3(0.068, 0.019, 0.031), 0.007, hide.darkened(0.14), Vector3(0, -22, 0))
	k.rbox(Vector3(px + 0.005, 0.002, pz + 0.027), Vector3(0.014, 0.012, 0.006), 0.002, BRASS, Vector3(0, -22, 0))


## Open coat: a shell with a gap at the front and a contrasting lapel. It ends in a flared hem at the seat, or at
## the waist over a skirt; with "tails" its edge turns in under the panels that hang from the thighs, see _tail().
static func _coat(k: MeshKit, color: Color, trim: Color, band: Color, pattern: int, folds: int, end: String) -> void:
	var hem: float = {"short": -0.075, "seat": -0.11, "tails": -0.086}[end]
	var profile: PackedVector2Array = [Vector2(0.172, hem), Vector2(0.158, hem * 0.45)]
	if end == "tails":
		profile = [Vector2(0.152, hem), Vector2(0.156, -0.068), Vector2(0.154, -0.035)]
	profile.append_array([Vector2(0.144, 0.05), Vector2(0.148, 0.18), Vector2(0.152, 0.30), Vector2(0.146, 0.354), Vector2(0.096, 0.398), Vector2(0.074, 0.426)])
	var cloth := _shell(k, color, profile, 1.0, 0.86, 152.0, 158.0, true)
	_back(k, cloth, color, 0.009, folds)
	_seam(k, cloth, [Vector2(0, 0.41), Vector2(0.002, 0.15), Vector2(0, -0.03)], color, 1.0, 0.009)
	if pattern > 0 and end != "tails": # a band woven round the hem
		_shell(k, band, [Vector2(0.174, hem + 0.028), Vector2(0.170, hem + 0.056)], 1.0, 0.89, 152.0, 152.0, true)
	if pattern == 2: # a round mark between the shoulders
		k.decal(cloth, MeshKit.oval(Vector2(0, 0.31), 0.034, 0.034), trim, 0.0095, Color.TRANSPARENT, 1.0)
		k.decal(cloth, MeshKit.oval(Vector2(0, 0.31), 0.021, 0.021, 0, 5), color.darkened(0.2), 0.0115, Color.TRANSPARENT, 1.0)
	for s: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		for p: Array in [[profile[0].x, hem + 0.004, 28.0], [profile[1].x, profile[1].y, 27.5], [0.142, 0.05, 26.5], [0.146, 0.18, 25.0], [0.158, 0.3, 23.5], [0.135, 0.385, 24.0], [0.075, 0.44, 48.0], [0.069, 0.446, 115.0], [0.074, 0.447, 178.0]]:
			var a := deg_to_rad(p[2])
			line.append(Vector3(s * sin(a) * p[0], p[1], -cos(a) * p[0] * 0.86 - 0.002))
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
	var cloth := _shell(k, color, [Vector2(0.192, HEM), Vector2(0.174, -0.13), Vector2(0.158, -0.05), Vector2(0.140, 0.03), Vector2(0.06, 0.068)], 1.0, 0.86, half, half, true, middle, 11)
	for fold: Array in [[0.045, -0.06, 0.8], [0.1, -0.04, 1.0]]:
		_fold(k, cloth, [Vector2(fold[0] * 0.8, fold[1]), Vector2(fold[0] * 0.95, HEM * 0.55), Vector2(fold[0] * 1.15, HEM + 0.012)], color, 1.0, 0.009, 0.017 * fold[2])
	if pattern > 0:
		_shell(k, accent if pattern == 1 else trim, [Vector2(0.194, HEM + 0.028), Vector2(0.192, HEM + 0.056)], 1.0, 0.86, half, half, true, middle, 11)
	for turn: float in [82.0, 126.0]: # soft pleats
		var a := deg_to_rad(turn)
		var drop := PackedVector3Array()
		for q: Array in [[0.157, -0.06], [0.173, -0.13], [0.190, HEM + 0.02]]:
			drop.append(Vector3(sin(a) * q[0], q[1], -cos(a) * q[0] * 0.86))
		k.tube(drop, [0.002, 0.01, 0.013], color.darkened(0.22), 0.75, Vector3(sin(a), 0, -cos(a)), 6, 3)
	var edge := PackedVector3Array()
	for p: Array in [[0.192, HEM + 0.004], [0.174, -0.13], [0.158, -0.05], [0.140, 0.0]]:
		var a := deg_to_rad(28.0)
		edge.append(Vector3(sin(a) * p[0], p[1], -cos(a) * p[0] * 0.86 - 0.002))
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


## Curved sheet with thickness. It covers `spread` degrees each side of its center:
## the back for coats, the front for aprons, or `center` degrees round from the back. Details painted on what it returns need a lift over 6 mm. Spread goes from `low` at the hem to `high` at the top.
static func _shell(k: MeshKit, color: Color, profile: PackedVector2Array, sx: float, sz: float, low: float, high: float, back := false, center := 0.0, segs := 20) -> MeshKit.Surf:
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
			var a := lerpf(-spread, spread, clampf(u, 0.0, 1.0)) + deg_to_rad(center if back else 180.0)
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
		# High-waisted anime box-pleated mini-skirt proportioned to the slimmed feminine waist/hip with crisp white hem stripe.
		var cloth := k.lathe([Vector2(0.160, -0.172), Vector2(0.182, -0.176), Vector2(0.180, -0.160), Vector2(0.178, -0.150), Vector2(0.175, -0.140), Vector2(0.154, -0.072), Vector2(0.134, -0.014), Vector2(0.122, 0.026), Vector2(0, 0.026)], bottom, Transform3D.IDENTITY, 1.0, 0.92, 2, [bottom, bottom, WHITE, bottom], 26)
		for side: float in [-1.0, 1.0]:
			for i in 7:
				var x := (i - 3) * 0.033
				k.stroke(cloth, [Vector2(x * 0.74, -0.016), Vector2(x * 1.00, -0.082), Vector2(x * 1.22, -0.148)], 0.0072, bottom.darkened(0.30), 0.0028, 0.25, side)
	if top != "apron":
		return
	if not lap.is_empty():
		_apron_lap(k, color, lap)
		return
	var dark := color.darkened(0.22)
	_shell(k, color, [Vector2(0.198, -0.31), Vector2(0.174, -0.15), Vector2(0.132, 0.02)], 1.05, 0.96, 72.0, 80.0)
	k.plate([Vector2(-0.05, 0.03), Vector2(0.05, 0.03), Vector2(0.044, -0.035), Vector2(-0.044, -0.035)], 0.012, dark, MeshKit.at(Vector3(0, -0.09, -0.162), Vector3(-12, 0, 0)), 3, 0.004)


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


# --- limbs (built for the right side) ---

static func _upper(k: MeshKit, top: String, color: Color, skin: Color, way := 0) -> void:
	var sleeve: MeshKit.Surf
	var cloth := color
	var start := k.verts.size()
	match top:
		"haori":
			sleeve = k.lathe([Vector2(0, -0.235), Vector2(0.052, -0.235), Vector2(0.064, -0.2), Vector2(0.054, -0.08), Vector2(0.046, -0.01), Vector2(0.034, 0.018), Vector2(0, 0.026)], color, Transform3D.IDENTITY, 0.9, 1.02, 4, [], 16)
		"jacket":
			# Varsity/street two-tone sleeve: relaxed fuller anime sleeve flowing naturally from the broad torso shoulder.
			var cap_tone := Color("2e3a52") if color.get_luminance() > 0.2 else color.darkened(0.35)
			sleeve = k.lathe([Vector2(0, -0.244), Vector2(0.040, -0.236), Vector2(0.051, -0.212), Vector2(0.053, -0.165), Vector2(0.055, -0.115), Vector2(0.054, -0.06), Vector2(0.051, -0.015), Vector2(0.043, 0.008), Vector2(0.027, 0.022), Vector2(0, 0.027)], color, Transform3D.IDENTITY, 0.96, 1.02, 4, [color, color, color, color, WHITE, WHITE, WHITE, cap_tone, cap_tone], 16)
		"tshirt":
			k.lathe([Vector2(0, -0.242), Vector2(0.026, -0.236), Vector2(0.032, -0.212), Vector2(0.035, -0.09)], skin, Transform3D.IDENTITY, 0.95, 1.02, 2, [], 14)
			sleeve = k.lathe([Vector2(0.03, -0.128), Vector2(0.049, -0.134), Vector2(0.05, -0.108), Vector2(0.045, -0.01), Vector2(0.033, 0.018), Vector2(0, 0.026)], color, Transform3D.IDENTITY, 0.96, 1.02, 3, [color.lerp(CREAM, 0.75), color.lerp(CREAM, 0.75)], 16)
		"apron":
			cloth = CREAM
			sleeve = k.lathe([Vector2(0, -0.244), Vector2(0.036, -0.234), Vector2(0.045, -0.206), Vector2(0.046, -0.05), Vector2(0.044, -0.006), Vector2(0.034, 0.020), Vector2(0, 0.031)], CREAM, Transform3D.IDENTITY, 0.96, 1.02, 4, [], 16)
		_:
			sleeve = k.lathe([Vector2(0, -0.244), Vector2(0.034, -0.236), Vector2(0.043, -0.212), Vector2(0.047, -0.05), Vector2(0.045, -0.006), Vector2(0.034, 0.021), Vector2(0, 0.032)], color, Transform3D.IDENTITY, 0.96, 1.02, 4, [], 16)
	var fit := Vector2(1.0, 0.55 if top == "tshirt" else 1.0)
	_drape(k, sleeve, [
		[ # Bunched where the elbow bends, taut along the back of the arm.
			[-1.0, 0.015, Vector2(-0.032, -0.2), Vector2(0.0, -0.178), Vector2(0.032, -0.132)],
			[-1.0, 0.01, Vector2(-0.034, -0.158), Vector2(-0.011, -0.146), Vector2(0.011, -0.118)],
			[1.0, 0.01, Vector2(0.028, -0.01), Vector2(0.026, -0.075), Vector2(0.004, -0.15)],
			[1.0, 0.011, Vector2(-0.032, -0.03), Vector2(-0.018, -0.062), Vector2(-0.015, -0.095)]],
		[ # Wound round the arm in one long twist.
			[-1.0, 0.014, Vector2(0.034, -0.015), Vector2(0.011, -0.08), Vector2(-0.03, -0.15)],
			[1.0, 0.014, Vector2(-0.034, -0.06), Vector2(0.0, -0.118), Vector2(0.032, -0.195)],
			[1.0, 0.009, Vector2(-0.026, -0.155), Vector2(-0.006, -0.182), Vector2(0.011, -0.2)],
			[-1.0, 0.009, Vector2(0.028, -0.14), Vector2(0.013, -0.17), Vector2(-0.008, -0.195)]],
		[ # Slack: pulled out of the armpit, rolled above the elbow.
			[-1.0, 0.012, Vector2(-0.028, 0.0), Vector2(-0.032, -0.045), Vector2(-0.017, -0.1)],
			[-1.0, 0.015, Vector2(-0.038, -0.182), Vector2(0.0, -0.2), Vector2(0.038, -0.186)],
			[1.0, 0.012, Vector2(0.034, -0.145), Vector2(0.002, -0.168), Vector2(-0.024, -0.162)],
			[1.0, 0.009, Vector2(0.028, -0.02), Vector2(0.011, -0.065), Vector2(0.015, -0.108)]],
	][way], cloth, fit)
	# Taper the top of the sleeve gently inward into the torso shoulder socket (respecting left-side mirroring).
	var side_sign := signf(k.base.basis.x.x)
	for i in range(start, k.verts.size()):
		var p := k.verts[i]
		var top_blend := smoothstep(-0.085, 0.026, p.y)
		p.x -= 0.015 * side_sign * top_blend
		k.verts[i] = p


## Lays a set of folds, each [side, width, points...], on a garment. Clean anime creases rather than thick stripes.
static func _drape(k: MeshKit, surf: MeshKit.Surf, folds: Array, color: Color, fit := Vector2.ONE) -> void:
	for fold: Array in folds:
		var line := PackedVector2Array()
		for i in range(2, fold.size()):
			line.append(fold[i] * fit)
		var w: float = fold[1] * 0.62
		if fold[1] >= 0.0145:
			_fold(k, surf, line, color, fold[0], 0.0022, w)
		else:
			_crease(k, surf, line, color, fold[0], w)


## Painted cloth fold: clean crisp anime ink line, narrower ones shallower and softer.
static func _crease(k: MeshKit, surf: MeshKit.Surf, line: PackedVector2Array, color: Color, side := -1.0, width := 0.0072) -> void:
	var deep := smoothstep(0.004, 0.010, width)
	k.stroke(surf, line, width * 0.85, color.darkened(lerpf(0.20, 0.34, deep)).lerp(INK, 0.18 * deep), 0.0022, 0.0, side)


## Graceful anime hand, palm toward the body: slender palm, clearly articulated tapered fingers, natural thumb curve.
static func _hand(k: MeshKit, skin: Color, fem := false) -> void:
	var tuck := skin.lerp(Color("7d3a32"), 0.38)
	var nail := skin.lerp(Color("fff0ea"), 0.42)
	var fw := 0.86 if fem else 0.96
	var cloth := k.stuff
	k.stuff = MeshKit.SKIN
	k.ball(Vector3(0, -0.200, 0), Vector3(0.0185 * fw, 0.022, 0.0225 * fw), skin, V, 12)
	# Slender sculpted palm: trim at wrist, natural anatomical taper across knuckles.
	k.rbox(Vector3(0.001, -0.228, 0.001), Vector3(0.0225 * fw, 0.056, 0.060 * fw), 0.0105 * fw, skin, V, Vector2(0.92, 0.74))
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
		k.ball(Vector3(0.0085 * fw, -0.246, z), Vector3(0.0042 * fw, 0.0064, 0.0054 * fw), skin, V, 8)
		var tip := line[3].lerp(line[2], 0.14)
		k.ball(tip + Vector3(0.0042 * thick, -0.0005, 0), Vector3(0.0018, 0.0050, 0.0036 * thick), nail, Vector3(0, 0, rad_to_deg(-curl * 2.0)), 8)
		if i > 0:
			k.tube([Vector3(0.0062 * fw, -0.244, z - 0.0076 * fw), Vector3(0.0046 * fw, -0.264, z - 0.0076 * fw)], [0.0016, 0.0014], tuck, 1.0, Vector3.BACK, 5, 1)
	k.tube([Vector3(-0.005, -0.208, -0.019 * fw), Vector3(-0.010, -0.228, -0.036 * fw), Vector3(-0.014, -0.247, -0.042 * fw), Vector3(-0.018, -0.263, -0.040 * fw)], [0.011 * fw, 0.0095 * fw, 0.0080 * fw, 0.0055 * fw], skin, 0.96, Vector3.BACK, 9, 3)
	k.ball(Vector3(-0.013, -0.258, -0.046 * fw), Vector3(0.0034, 0.0052, 0.0022), nail, Vector3(14, 0, -16), 8)
	k.stuff = cloth


static func _fore(k: MeshKit, top: String, color: Color, skin: Color, accent: Color, way := 0, rolled := false, watch := false, body := "m") -> void:
	var fem := body == "f"
	var dark := color.darkened(0.22)
	# Sleek forearm tapering cleanly into the hand wrist with seamless overlap (no doll-joint cut).
	var wr := 0.0175 if fem else 0.0205
	k.lathe([Vector2(0, -0.210), Vector2(wr - 0.001, -0.205), Vector2(wr + 0.001, -0.188), Vector2(wr + 0.002, -0.162), Vector2(0.0255 if fem else 0.0275, -0.112), Vector2(0.032 if fem else 0.034, -0.055), Vector2(0.031 if fem else 0.0325, 0.0), Vector2(0, 0.032)], skin, Transform3D.IDENTITY, 0.94, 1.06, 4, [], 16)
	k.ball(Vector3(0.0095, -0.168, 0.010), Vector3(0.0072, 0.009, 0.0072), skin, V, 8)
	var wrist := k.base
	k.base = wrist * MeshKit.at(Vector3(0, -0.032, 0), V, Vector3(0.86, 0.86, 0.84))
	_hand(k, skin, fem)
	k.base = wrist
	if watch:
		_watch_band(k)
	var sleeve: MeshKit.Surf
	match "rolled" if rolled else top:
		"rolled": # turned up twice over the elbow, the lining showing
			k.lathe([Vector2(0.028, -0.074), Vector2(0.045, -0.08), Vector2(0.05, -0.068), Vector2(0.049, -0.046), Vector2(0.045, -0.042), Vector2(0.044, 0.0), Vector2(0.03, 0.032), Vector2(0, 0.042)], color, Transform3D.IDENTITY, 1, 1.04, 3, [color.lerp(CREAM, 0.6), color.lerp(CREAM, 0.6), color.lerp(CREAM, 0.6), dark], 16)
		"haori":
			sleeve = k.lathe([Vector2(0.028, -0.1), Vector2(0.074, -0.13), Vector2(0.088, -0.13), Vector2(0.084, -0.108), Vector2(0.074, -0.04), Vector2(0.056, 0.02), Vector2(0, 0.043)], color, Transform3D.IDENTITY, 0.72, 1.18, 3, [dark, color.lerp(CREAM, 0.75), color.lerp(CREAM, 0.75)], 20)
		"jacket":
			# Relaxed anime varsity sleeve blousing gently into a crisp tapered ribbed cuff.
			var knit := k.verts.size()
			sleeve = k.lathe([Vector2(0, -0.15), Vector2(0.032, -0.15), Vector2(0.036, -0.128), Vector2(0.052, -0.112), Vector2(0.050, -0.082), Vector2(0.052, -0.048), Vector2(0.051, 0.0), Vector2(0.038, 0.028), Vector2(0, 0.038)], color, Transform3D.IDENTITY, 0.96, 1.02, 4, [color.darkened(0.32), color.darkened(0.32), color], 16)
			k.ribs(knit, 16, -0.151, -0.127, Color(0.65, 0.65, 0.7))
		"tshirt":
			if not watch:
				k.lathe([Vector2(0, -0.184), Vector2(0.027, -0.184), Vector2(0.027, -0.166), Vector2(0, -0.166)], accent, Transform3D.IDENTITY, 1, 1, 1, [], 12)
		"apron":
			k.lathe([Vector2(0.028, -0.035), Vector2(0.047, -0.04), Vector2(0.052, -0.025), Vector2(0.048, 0.0), Vector2(0.032, 0.028), Vector2(0, 0.033)], CREAM, Transform3D.IDENTITY, 1, 1.04, 3, [], 16)
		"blazer": # a finger of shirt cuff under the hem, pulled slightly back when wearing a command watch
			var cuff_y := -0.152 if watch else -0.19
			sleeve = k.lathe([Vector2(0, cuff_y), Vector2(0.031, cuff_y), Vector2(0.032, cuff_y + 0.012), Vector2(0.0375, cuff_y + 0.014), Vector2(0.038, cuff_y + 0.034), Vector2(0.0385, -0.09), Vector2(0.043, 0.0), Vector2(0.03, 0.032), Vector2(0, 0.042)], color, Transform3D.IDENTITY, 1, 1.03, 3, [WHITE, WHITE, dark, dark], 16)
			k.decal(sleeve, MeshKit.oval(Vector2(0.004, -0.028), 0.024, 0.032, 0, 12), color.darkened(0.3), 0.003, Color.TRANSPARENT, 1.0)
		_:
			var cuff_y := -0.15 if watch else -0.18
			sleeve = k.lathe([Vector2(0, cuff_y), Vector2(0.035, cuff_y), Vector2(0.038, cuff_y + 0.026), Vector2(0.0385, -0.09), Vector2(0.043, 0.0), Vector2(0.03, 0.032), Vector2(0, 0.042)], color, Transform3D.IDENTITY, 1, 1.03, 3, [dark, dark], 16)
	if sleeve:
		_drape(k, sleeve, [
			[ # Fanning out from the crook of the elbow; the cuff gathers.
				[-1.0, 0.014, Vector2(0.032, -0.008), Vector2(0.008, -0.034), Vector2(-0.011, -0.075)],
				[-1.0, 0.01, Vector2(-0.032, -0.014), Vector2(-0.015, -0.04), Vector2(-0.022, -0.072)],
				[1.0, 0.012, Vector2(-0.026, -0.108), Vector2(0.0, -0.122), Vector2(0.024, -0.114)]],
			[ # The twist of the upper arm carried on to the wrist.
				[-1.0, 0.013, Vector2(-0.03, -0.018), Vector2(0.004, -0.064), Vector2(0.026, -0.112)],
				[1.0, 0.009, Vector2(0.028, -0.045), Vector2(0.011, -0.064), Vector2(-0.009, -0.076)],
				[1.0, 0.012, Vector2(-0.026, -0.102), Vector2(0.0, -0.12), Vector2(0.026, -0.126)]],
			[ # Rolled softly above the cuff.
				[-1.0, 0.013, Vector2(-0.03, -0.102), Vector2(0.0, -0.116), Vector2(0.022, -0.11)],
				[-1.0, 0.01, Vector2(0.03, -0.12), Vector2(0.009, -0.132), Vector2(-0.012, -0.13)],
				[1.0, 0.01, Vector2(0.02, -0.01), Vector2(0.025, -0.056), Vector2(0.009, -0.104)]],
		][way], color, Vector2(1.0, 0.72 if top == "haori" else 1.0))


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
