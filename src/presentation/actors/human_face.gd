class_name HumanFace
extends RefCounted
## Paints the face of a person as a picture seen from the front: eyes, lashes, brows, nose, mouth and blush on a
## clear ground. HumanParts lays it flat over the front of the head, so what is drawn here at (x, y) meters from the
## top of the neck lands on that very spot of the skin. Cached by what changes a face.
## A face painted by hand takes the place of the drawn one: see `painted_name`.

const SIZE := 512
## Meters of the head the picture covers each way, see MeshKit.form() `face_uv`. It is square and the face is not:
## from the chin to the eyes is more than half the width of the head, or the features crowd at the bottom of a wide
## blank ball. So what is drawn here is seen TALL times as high as it is wide.
const SPAN := Vector2(0.25, 0.295)
const TALL := SPAN.y / SPAN.x
const INK := Color("241a22")
const WHITE := Color("fdfbf7")
## Where the features sit on the head, in meters: the eyes, half the distance between them, brows, nose and mouth.
const EYE_Y := 0.098 * TALL
const EYE_X := 0.0475
const NOSE_Y := 0.059 * TALL
const MOUTH_Y := 0.0395 * TALL

## Where the faces painted by hand are kept: a square PNG on a clear ground each, named after whose it is.
## `tools/face_templates.gd` writes the drawn ones out to paint over.
const PAINTED_DIR := "res://assets/faces"
## Whose face each of the last rows of HumanParts.FACES is.
const PAINTED := {6: "luna", 7: "tobi", 8: "sora", 9: "rin", 10: "pipo"}
## Where the lash line of each painted face ends, see manner(): its brows begin above.
const LIDS := {"hero": 0.0247, "rin": 0.0258, "sora": 0.0249, "luna": 0.0206, "pipo": 0.0164, "tobi": 0.0180}
const HERO := "hero" ## who leaves the workshop having changed nothing a face is drawn from
const PAINTED_MAX := 1024 ## a larger picture is brought down to this

static var painted_dir := PAINTED_DIR ## tests look somewhere else
static var _hero_key := ""
static var _img_cache := {}
static var _tex_cache := {}
static var _lock := Mutex.new()


static func key_of(look: Dictionary) -> String:
	var body := HumanModel.body_of(look)
	return "f|%s|%s|%s|%s|%s|%s|%s" % [
		look.skin, look.hair_color, look.face, look.build, body,
		look.get("eyes", ""), look.beard
	]


## Pre-generates the CPU Image (safe on worker threads).
static func prepare(look: Dictionary) -> void:
	var k := key_of(look)
	_lock.lock()
	var has: bool = _img_cache.has(k)
	_lock.unlock()
	if has:
		return
	var img := painted(look)
	if img == null:
		img = _render(look)
	_lock.lock()
	if not _img_cache.has(k):
		_img_cache[k] = img
	_lock.unlock()


## Returns the cached GPU ImageTexture for this face (must be called on the main thread).
static func texture(look: Dictionary) -> ImageTexture:
	var k := key_of(look)
	if _tex_cache.has(k):
		return _tex_cache[k]
	prepare(look)
	_lock.lock()
	var img: Image = _img_cache[k]
	_lock.unlock()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[k] = tex
	return tex


## The file name of the painted face a look may have, or "" when its face is one of the many of the town.
## The hero's is for the look a new game starts with: another skin, hair color or body gets the drawn face, whose
## brows, lashes and tones follow what was chosen.
static func painted_name(look: Dictionary) -> String:
	var kind: int = look.face
	if PAINTED.has(kind):
		return PAINTED[kind]
	if _hero_key == "":
		_hero_key = key_of(HumanModel.complete(HumanModel.START_LOOK))
	return HERO if key_of(look) == _hero_key else ""


## How the shader is to show the face of a look, see human.gdshader: where the lid of a painted eye ends, in meters
## of the picture over the middle of the eye, and whether the mouth is open when it says nothing.
static func manner(look: Dictionary) -> Dictionary:
	return {
		"lid_top": LIDS.get(painted_name(look), 0.0335),
		"open_mouth": _mouth_of(look) in [2, 5, 6, 7, 8, 9] and look.beard != "full",
	}


## The kind of mouth a face has, by the number of the face whose it is.
static func _mouth_of(look: Dictionary) -> int:
	if look.face == 0 and HumanModel.body_of(look) != "f" and look.build in ["young", "child"]:
		return 2 # whoever sets out from the workshop does it smiling
	return look.face


## The face as the code draws it, whether or not a painted one exists.
static func drawn(look: Dictionary) -> Image:
	return _render(look)


## The painted face of a look, or null when it has none. Clear pixels take the color of the skin, as in a drawn
## face, so that no dark edge shows where the picture is seen small.
static func painted(look: Dictionary) -> Image:
	var name := painted_name(look)
	if name == "":
		return null
	var path := "%s/%s.png" % [painted_dir, name]
	var given: Image = null
	if ResourceLoader.exists(path, "Texture2D"):
		var tex := load(path) as Texture2D
		given = tex.get_image() if tex != null else null
	elif FileAccess.file_exists(path): # not imported yet: a run without the editor having seen the file
		given = Image.load_from_file(ProjectSettings.globalize_path(path))
	if given == null or given.is_empty():
		return null
	if given.is_compressed():
		given.decompress()
	given.convert(Image.FORMAT_RGBA8)
	var side := mini(maxi(given.get_width(), given.get_height()), PAINTED_MAX)
	if given.get_width() != side or given.get_height() != side:
		given.resize(side, side, Image.INTERPOLATE_LANCZOS)
	var skin := Color(look.skin)
	var img := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	img.fill(Color(skin.r, skin.g, skin.b, 0.0))
	img.blit_rect_mask(given, given, Rect2i(0, 0, side, side), Vector2i.ZERO)
	img.generate_mipmaps()
	return img


## Pixel of a point of the head given in meters.
static func px(x: float, y: float) -> Vector2:
	return Vector2((0.5 + x / SPAN.x) * SIZE, (1.0 - y / SPAN.y) * SIZE)


static func _render(look: Dictionary) -> Image:
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var skin := Color(look.skin)
	img.fill(Color(skin.r, skin.g, skin.b, 0.0)) # clear, but skin where a soft edge blends into it
	var hair := Color(look.hair_color)
	var kind: int = look.face
	var build: String = look.build
	var fem: bool = HumanModel.body_of(look) == "f"
	var beard: String = look.beard
	var lined := build == "elder"
	var face_cfg: Array = HumanParts.FACES[kind]
	var open: float = face_cfg[0] * {"child": 1.06, "adult": 0.9, "sturdy": 0.86, "elder": 0.74}.get(build, 1.0)
	if fem:
		open *= 1.05
	var lift: float = face_cfg[1]
	var tilt: float = face_cfg[2]
	var iris: Color = [Color("8a4f24"), Color("5c3a26"), Color("a0652c"), Color("3d6f9a"), Color("4f7a42")][absi((skin.to_html() + hair.to_html()).hash()) % 5]
	if look.get("eyes", "") != "":
		iris = Color(look.eyes)
	var deep := skin.get_luminance() < 0.45
	var line_tone := skin.darkened(0.55) if deep else skin.lerp(Color("8a4236"), 0.5)
	var brow_col := INK if deep else (hair.darkened(0.55).lerp(INK, 0.25) if hair.get_luminance() > 0.6 else hair.darkened(0.28).lerp(INK, 0.30))
	var blush_col := skin.lerp(Color("f2705e"), 0.42)
	var s := SIZE / SPAN.x # pixels in a meter

	# Blush under the outer half of each eye.
	for side: float in [-1.0, 1.0]:
		var c := px(side * 0.058, 0.072 * TALL)
		_paint_blush(img, c.x, c.y, 0.023 * s, 0.0105 * s, blush_col, 0.42 if fem else (0.18 if kind in [7, 10] else 0.28))

	# Eyes. Half sizes of the opening and of the iris, in pixels.
	# Crisp anime proportions: slightly sleeker than tall circles so procedural NPCs match the painted heroes.
	var rx := (0.0246 if fem else 0.0236) * s
	var ry := (0.0232 if fem else 0.0212) * s * open
	for side: float in [-1.0, 1.0]:
		var c := px(side * EYE_X, EYE_Y)
		_paint_eye(img, c.x, c.y, side, rx, ry, iris, fem, line_tone, open, kind)
		if kind == 7: # Tobi's cheeks push up under his eyes when he grins
			_paint_curve(img, [Vector2(c.x - side * rx * 0.6, c.y + ry + 0.0050 * s), Vector2(c.x + side * rx * 0.1, c.y + ry + 0.0072 * s), Vector2(c.x + side * rx * 0.8, c.y + ry + 0.0044 * s)], 2.6, line_tone, 0.2, 0.6)
		# Brows well clear of the lashes, in the tone of the hair.
		var by := c.y - ry - (0.0115 + lift) * s - 0.0045 * s
		var bt := tilt * s
		var bw := (0.0044 if fem else (0.0078 if kind == 7 else (0.0066 if kind in [4, 10] else 0.0061))) * s
		_paint_curve(img, [
			Vector2(c.x - side * rx * 0.94, by + 0.0024 * s - bt),
			Vector2(c.x - side * rx * 0.08, by - (0.0040 if fem else 0.0026) * s - bt * 0.25),
			Vector2(c.x + side * rx * 1.04, by + (0.0038 if fem else 0.0020) * s + bt),
		], bw, brow_col, 0.24)
		if kind in [2, 5]: # freckles
			for dot: Vector2 in [Vector2(0.006, 0.03), Vector2(0.013, 0.033), Vector2(0.0095, 0.038)]:
				_paint_disc(img, c.x + side * dot.x * s, c.y + dot.y * s, 2.6, line_tone, 0.6)
		if lined:
			_paint_curve(img, [Vector2(c.x - side * rx * 0.5, c.y + ry * 1.25), Vector2(c.x, c.y + ry * 1.42), Vector2(c.x + side * rx * 0.62, c.y + ry * 1.22)], 3.2, line_tone, 0.25, 0.55)
			_paint_curve(img, [Vector2(c.x + side * rx * 1.15, c.y - 2.0), Vector2(c.x + side * rx * 1.42, c.y - 7.0)], 2.8, line_tone, 0.2, 0.5)
			_paint_curve(img, [Vector2(c.x + side * rx * 1.15, c.y + 6.0), Vector2(c.x + side * rx * 1.42, c.y + 12.0)], 2.8, line_tone, 0.2, 0.5)
			var fold := px(side * 0.021, 0.054 * TALL)
			_paint_curve(img, [fold, fold + Vector2(side * 9.0, 22.0), fold + Vector2(side * 11.0, 44.0)], 3.2, line_tone, 0.2, 0.5)
		if beard != "none":
			var lip := px(0.0, 0.049 * TALL)
			_paint_curve(img, [lip + Vector2(side * 2.0, 0), lip + Vector2(side * 26.0, 2.0), lip + Vector2(side * 50.0, 22.0)], 13.0, hair, 0.35)

	# Nose: crisp anime vertical-angled shadow tick and subtle bridge highlight.
	var nose := px(0.0, NOSE_Y)
	_paint_curve(img, [nose + Vector2(4.6, -2.5), nose + Vector2(5.4, 3.0), nose + Vector2(-2.4, 5.4)], 3.1, line_tone, 0.18, 0.9)
	_paint_disc(img, nose.x - 2.6, nose.y - 6.5, 2.4, skin.lerp(WHITE, 0.5), 0.4)

	# Mouth.
	var mouth := px(0.0, MOUTH_Y)
	var lip_col := skin.darkened(0.68) if deep else skin.lerp(Color("3b1414"), 0.84)
	var wide := 0.0185 * s
	var mouth_kind := _mouth_of(look)
	match mouth_kind:
		1: # a clear calm line
			_paint_curve(img, [mouth + Vector2(-wide * 1.05, -0.5), mouth + Vector2(0, 2.2), mouth + Vector2(wide * 1.05, -1.2)], 5.2, lip_col, 0.24)
		2, 5: # an open smile, as wide as an eye
			_paint_open_smile(img, mouth.x, mouth.y - 9.0, wide * 1.42, 0.0185 * s, lip_col, false)
		7: # Tobi: a laugh from ear to ear
			_paint_open_smile(img, mouth.x, mouth.y - 13.0, wide * 1.78, 0.0240 * s, lip_col, true)
		8, 9: # Sora and Rin: open and cheerful
			_paint_open_smile(img, mouth.x, mouth.y - 9.0, wide * 1.36, 0.0190 * s, lip_col, false)
		6: # Luna: half open, in the middle of a sentence
			_paint_open_smile(img, mouth.x, mouth.y - 5.0, wide * 1.16, 0.0130 * s, lip_col, false)
		4, 10: # a cool subtle smirk on one side
			_paint_curve(img, [mouth + Vector2(-wide * 0.96, 2.5), mouth + Vector2(wide * 0.1, 3.2), mouth + Vector2(wide * 1.08, -5.0)], 5.0, lip_col, 0.22)
		_:
			_paint_curve(img, [mouth + Vector2(-wide * 1.12, -5.5), mouth + Vector2(-wide * 0.32, 5.2), mouth + Vector2(wide * 0.32, 5.2), mouth + Vector2(wide * 1.12, -5.5)], 5.2, lip_col, 0.22)
	if beard == "none" and mouth_kind not in [2, 5, 6, 7, 8, 9]:
		_paint_curve(img, [mouth + Vector2(-9.0, 15.0), mouth + Vector2(9.0, 15.0)], 3.2, skin.lerp(line_tone, 0.55), 0.2, 0.65)
		if fem: # a little color on the lower lip
			_paint_blush(img, mouth.x, mouth.y + 8.0, 15.0, 6.0, skin.lerp(Color("e0605c"), 0.55), 0.52)
	img.generate_mipmaps()
	return img


## One eye, `side` -1 for the one on the left of the picture: the outer corner is toward `side`.
static func _paint_eye(img: Image, cx: float, cy: float, side: float, rx: float, ry: float, iris: Color, fem: bool, line_tone: Color, open: float, kind := 0) -> void:
	var sharp := kind in [6, 10]
	# The iris nearly fills the height of an open eye; in a narrow one it stays round and the lids hide part of it.
	var irx := rx * 0.80
	var iry := maxf(ry, irx * 1.12)
	var ix := cx - side * rx * 0.05 # the two look a little inwards
	var iy := cy - ry * 0.08 # upper lash slightly hoods the top of the iris for focused anime expression
	var iris_rim := iris.darkened(0.78).lerp(INK, 0.42)
	var iris_top := iris.darkened(0.68).lerp(INK, 0.22)
	var iris_glow := iris.lightened(0.34).lerp(Color("fff0ba"), 0.16)
	var shade := Color("c4cce4")
	var slant := 0.14 if sharp else (0.09 if fem else 0.04)
	var x0 := maxi(int(floor(cx - rx - 4.0)), 0)
	var x1 := mini(int(ceil(cx + rx + 4.0)), SIZE - 1)
	var y0 := maxi(int(floor(cy - ry - 6.0)), 0)
	var y1 := mini(int(ceil(cy + ry + 4.0)), SIZE - 1)
	for py in range(y0, y1 + 1):
		for px_ in range(x0, x1 + 1):
			# Modern anime eye opening: broader flatter-crowned upper arch, clean shallow lower curve, raised outer corner.
			var nx := (float(px_) - cx) / rx
			var dy := float(py) - cy + slant * ry * nx * side
			var ny := dy / (ry * 0.96) if dy < 0.0 else dy / (ry * 0.84)
			var corner := pow(absf(nx), 2.9 if dy < 0.0 else 2.3)
			var inside := 1.0 - (corner + pow(absf(ny), 2.15 if dy < 0.0 else 2.0))
			var a := clampf(inside * 14.0, 0.0, 1.0)
			if a <= 0.001:
				continue
			# White of the eye, shaded cleanly under the upper lash.
			var col := WHITE.lerp(shade, smoothstep(-0.1, -0.92, ny) * 0.82)
			var inx := (float(px_) - ix) / irx
			var iny := (float(py) - iy) / iry
			var id := sqrt(inx * inx + iny * iny * 0.94)
			var iris_a := clampf((1.0 - id) * 15.0, 0.0, 1.0)
			if iris_a > 0.001:
				var icol := iris_top.lerp(iris, smoothstep(-0.42, 0.22, iny))
				# Luminous anime crescent in the lower half of the iris.
				icol = icol.lerp(iris_glow, smoothstep(0.08, 0.82, iny) * (1.0 - smoothstep(0.48, 0.96, id)) * 0.92)
				icol = icol.lerp(iris_rim, smoothstep(0.76, 0.97, id) * 0.96)
				var pd := sqrt(inx * inx * 1.38 + (iny + 0.04) * (iny + 0.04))
				icol = icol.lerp(INK.lerp(iris_rim, 0.22), clampf((0.38 - pd) * 16.0, 0.0, 1.0) * 0.96)
				icol = icol.darkened(0.32 * smoothstep(-0.22, -0.85, ny))
				col = col.lerp(icol, iris_a)
			# Crisp anime catchlights: one clear upper-left highlight and one smaller lower-right gem dot.
			var h1 := Vector2((float(px_) - (ix - irx * 0.36)) / (irx * 0.30), (float(py) - (iy - iry * 0.30)) / (iry * 0.26))
			var h2 := Vector2((float(px_) - (ix + irx * 0.38)) / (irx * 0.14), (float(py) - (iy + iry * 0.44)) / (iry * 0.13))
			col = col.lerp(WHITE, maxf(clampf((1.0 - h1.length()) * 10.0, 0.0, 1.0), clampf((1.0 - h2.length()) * 9.0, 0.0, 1.0) * 0.9))
			_blend_px(img, px_, py, Color(col.r, col.g, col.b, a))
	# Upper lashes: bold crisp anime arch, flatter across the top and winged cleanly at the outer corner.
	var lash := (0.0066 if fem else 0.0056) * SIZE / SPAN.x
	var tip := Vector2(cx + side * rx * (1.22 if fem else 1.10), cy - ry * (0.46 if sharp else (0.38 if fem else 0.20)))
	_paint_curve(img, [
		Vector2(cx - side * rx * 1.02, cy - ry * 0.20),
		Vector2(cx - side * rx * 0.62, cy - ry * 0.88),
		Vector2(cx + side * rx * 0.08, cy - ry * 0.99),
		Vector2(cx + side * rx * 0.74, cy - ry * 0.84),
		Vector2(cx + side * rx * 1.02, cy - ry * 0.34),
		tip,
	], lash, INK, 0.28)
	_paint_curve(img, [Vector2(cx + side * rx * 0.48, cy - ry * 0.94), Vector2(cx + side * rx * 0.92, cy - ry * 0.58), Vector2(cx + side * rx * 1.04, cy + ry * 0.04)], lash * 0.85, INK, 0.24)
	if fem:
		_paint_curve(img, [Vector2(cx + side * rx * 0.82, cy - ry * 0.74), Vector2(cx + side * rx * 1.28, cy - ry * 0.82)], lash * 0.58, INK, 0.12)
	# Crisp anime eyelid fold above the lashes.
	_paint_curve(img, [
		Vector2(cx - side * rx * 0.64, cy - ry * 1.16 - lash * 0.46),
		Vector2(cx + side * rx * 0.08, cy - ry * 1.25 - lash * 0.52),
		Vector2(cx + side * rx * 0.80, cy - ry * 1.08 - lash * 0.46),
	], 2.8, line_tone, 0.16, 0.74)
	# Subtle lower lash rim.
	_paint_curve(img, [Vector2(cx - side * rx * 0.22, cy + ry * 0.82), Vector2(cx + side * rx * 0.52, cy + ry * 0.72), Vector2(cx + side * rx * 0.96, cy + ry * 0.24)],
			3.6 if fem else 3.0, INK.lerp(line_tone, 0.28), 0.16, 0.82)
	if open < 0.82:
		_paint_curve(img, [Vector2(cx - side * rx * 0.72, cy - ry * 0.72), Vector2(cx, cy - ry * 0.93), Vector2(cx + side * rx * 0.82, cy - ry * 0.74)], lash * 0.48, INK, 0.2, 0.5)


## An open mouth: a flat upper lip with its corners turned up, a row of teeth under it, the tongue at the bottom,
## and a line all round so that it reads from across the street. `cy` is its upper lip, `ry` how far it opens.
static func _paint_open_smile(img: Image, cx: float, cy: float, rx: float, ry: float, outline: Color, toothy := false) -> void:
	var inside := Color("7a2e34")
	var tongue := Color("e8847c")
	var teeth := ry * (0.30 if toothy else 0.22)
	var x0 := maxi(int(floor(cx - rx - 6.0)), 0)
	var x1 := mini(int(ceil(cx + rx + 6.0)), SIZE - 1)
	var y0 := maxi(int(floor(cy - 6.0)), 0)
	var y1 := mini(int(ceil(cy + ry + 8.0)), SIZE - 1)
	for py in range(y0, y1 + 1):
		for px_ in range(x0, x1 + 1):
			var nx := (float(px_) - cx) / rx
			if absf(nx) > 1.0:
				continue
			var top_y := cy + ry * 0.10 * (1.0 - nx * nx)
			var bot_y := cy + ry * pow(1.0 - nx * nx, 0.62)
			var dy_top := float(py) - top_y
			var dy_bot := bot_y - float(py)
			var fill_a := clampf(minf(dy_top, dy_bot) * 1.2 + 0.5, 0.0, 1.0)
			if fill_a <= 0.001:
				continue
			var col := inside
			var lick := Vector2(nx / 0.66, (float(py) - (cy + ry * 1.02)) / (ry * 0.52)).length()
			col = col.lerp(tongue, clampf((1.0 - lick) * 6.0, 0.0, 1.0))
			col = col.lerp(WHITE, clampf((teeth - dy_top) * 0.9, 0.0, 1.0) * clampf((0.90 - absf(nx)) * 9.0, 0.0, 1.0))
			_blend_px(img, px_, py, Color(col.r, col.g, col.b, fill_a))
	var upper: Array = []
	var lower: Array = []
	for i in 9:
		var nx := -1.0 + i * 0.25
		upper.append(Vector2(cx + nx * rx * 1.04, cy + ry * 0.10 * (1.0 - nx * nx) - (1.6 if absf(nx) > 0.99 else 0.0)))
		lower.append(Vector2(cx + nx * rx, cy + ry * pow(maxf(1.0 - nx * nx, 0.0), 0.62)))
	_paint_curve(img, upper, 3.6, outline, 0.3)
	_paint_curve(img, lower, 3.0, outline, 0.3, 0.92)


static func _paint_blush(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color, alpha: float) -> void:
	var x0 := maxi(int(floor(cx - rx)), 0)
	var x1 := mini(int(ceil(cx + rx)), SIZE - 1)
	var y0 := maxi(int(floor(cy - ry)), 0)
	var y1 := mini(int(ceil(cy + ry)), SIZE - 1)
	for py in range(y0, y1 + 1):
		var ny := (float(py) - cy) / ry
		for px_ in range(x0, x1 + 1):
			var nx := (float(px_) - cx) / rx
			var d := sqrt(nx * nx + ny * ny)
			if d < 1.0:
				_blend_px(img, px_, py, Color(col.r, col.g, col.b, pow(1.0 - d, 1.7) * alpha))


static func _paint_disc(img: Image, cx: float, cy: float, r: float, col: Color, alpha := 1.0) -> void:
	var x0 := maxi(int(floor(cx - r - 1.5)), 0)
	var x1 := mini(int(ceil(cx + r + 1.5)), SIZE - 1)
	var y0 := maxi(int(floor(cy - r - 1.5)), 0)
	var y1 := mini(int(ceil(cy + r + 1.5)), SIZE - 1)
	for py in range(y0, y1 + 1):
		var dy := float(py) - cy
		for px_ in range(x0, x1 + 1):
			var dx := float(px_) - cx
			var a := clampf((r - sqrt(dx * dx + dy * dy) + 0.7) * 0.9, 0.0, 1.0) * alpha
			if a > 0.001:
				_blend_px(img, px_, py, Color(col.r, col.g, col.b, a))


## Anti-aliased tapered spline stroke painted directly into the face texture.
static func _paint_curve(img: Image, pts: Array, width: float, col: Color, end_taper := 0.25, alpha := 1.0) -> void:
	var samples := PackedVector2Array()
	var n := pts.size() - 1
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p3: Vector2 = pts[mini(i + 2, n)]
		for step in 6:
			samples.append(a.cubic_interpolate(b, p0, p3, step / 6.0))
	samples.append(pts[n])
	var low := Vector2(SIZE, SIZE)
	var high := Vector2.ZERO
	for p in samples:
		low = low.min(p)
		high = high.max(p)
	var pad := width * 0.65 + 2.0
	var x0 := maxi(int(floor(low.x - pad)), 0)
	var x1 := mini(int(ceil(high.x + pad)), SIZE - 1)
	var y0 := maxi(int(floor(low.y - pad)), 0)
	var y1 := mini(int(ceil(high.y + pad)), SIZE - 1)
	var total := float(maxi(samples.size() - 1, 1))
	for py in range(y0, y1 + 1):
		for px_ in range(x0, x1 + 1):
			var p := Vector2(px_, py)
			var best_cov := 0.0
			for i in samples.size() - 1:
				var a := samples[i]
				var ab := samples[i + 1] - a
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
				var d := p.distance_to(a + ab * t)
				if d > pad:
					continue
				var half_w := width * 0.5 * lerpf(end_taper, 1.0, sin(PI * (float(i) + t) / total))
				best_cov = maxf(best_cov, clampf((half_w - d + 0.85) * 0.85, 0.0, 1.0))
			if best_cov > 0.001:
				_blend_px(img, px_, py, Color(col.r, col.g, col.b, best_cov * alpha))


static func _blend_px(img: Image, x: int, y: int, src: Color) -> void:
	if src.a <= 0.001:
		return
	var dst := img.get_pixel(x, y)
	var out_a := src.a + dst.a * (1.0 - src.a)
	if out_a <= 0.001:
		return
	var inv := 1.0 / out_a
	img.set_pixel(x, y, Color(
		(src.r * src.a + dst.r * dst.a * (1.0 - src.a)) * inv,
		(src.g * src.a + dst.g * dst.a * (1.0 - src.a)) * inv,
		(src.b * src.a + dst.b * dst.a * (1.0 - src.a)) * inv, out_a))
