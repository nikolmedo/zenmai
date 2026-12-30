class_name HumanFace
extends RefCounted
## Paints the face of a person as a picture seen from the front: eyes, lashes, brows, nose, mouth and blush on a
## clear ground. HumanParts lays it flat over the front of the head, so what is drawn here at (x, y) metres from the
## top of the neck lands on that very spot of the skin. Cached by what changes a face.

const SIZE := 512
## Metres the picture covers each way, see MeshKit.form() `face_uv`.
const SPAN := Vector2(0.25, 0.25)
const INK := Color("241a22")
const WHITE := Color("fdfbf7")
## Where the features sit on the head, in metres: the eyes, half the distance between them, brows, nose and mouth.
const EYE_Y := 0.103
const EYE_X := 0.046
const NOSE_Y := 0.064
const MOUTH_Y := 0.0385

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
	var img := _render(look)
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


## Pixel of a point of the head given in metres.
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
	var brow_col := INK if deep else (hair.darkened(0.45) if hair.get_luminance() > 0.6 else hair.darkened(0.25).lerp(INK, 0.25))
	var blush_col := skin.lerp(Color("f2705e"), 0.42)
	var s := SIZE / SPAN.x # pixels in a metre

	# Blush under the outer half of each eye.
	for side: float in [-1.0, 1.0]:
		var c := px(side * 0.058, 0.073)
		_paint_blush(img, c.x, c.y, 0.024 * s, 0.0115 * s, blush_col, 0.5 if fem else 0.34)

	# Eyes. Half sizes of the opening and of the iris, in pixels.
	var rx := (0.0295 if fem else 0.0285) * s
	var ry := (0.027 if fem else 0.0245) * s * open
	for side: float in [-1.0, 1.0]:
		var c := px(side * EYE_X, EYE_Y)
		_paint_eye(img, c.x, c.y, side, rx, ry, iris, fem, line_tone, open)
		# Brows well clear of the lashes, in the tone of the hair.
		var by := c.y - ry - (0.0125 + lift) * s - 0.006 * s
		var bt := tilt * s
		var bw := (0.0038 if fem else (0.0058 if kind == 4 else 0.0048)) * s
		_paint_curve(img, [
			Vector2(c.x - side * rx * 0.92, by + 0.0028 * s - bt),
			Vector2(c.x - side * rx * 0.1, by - (0.0042 if fem else 0.003) * s),
			Vector2(c.x + side * rx * 1.02, by + (0.004 if fem else 0.0022) * s + bt),
		], bw, brow_col, 0.22)
		if kind in [2, 5]: # freckles
			for dot: Vector2 in [Vector2(0.006, 0.03), Vector2(0.013, 0.033), Vector2(0.0095, 0.038)]:
				_paint_disc(img, c.x + side * dot.x * s, c.y + dot.y * s, 2.6, line_tone, 0.6)
		if lined:
			_paint_curve(img, [Vector2(c.x - side * rx * 0.5, c.y + ry * 1.25), Vector2(c.x, c.y + ry * 1.42), Vector2(c.x + side * rx * 0.62, c.y + ry * 1.22)], 3.2, line_tone, 0.25, 0.55)
			_paint_curve(img, [Vector2(c.x + side * rx * 1.15, c.y - 2.0), Vector2(c.x + side * rx * 1.42, c.y - 7.0)], 2.8, line_tone, 0.2, 0.5)
			_paint_curve(img, [Vector2(c.x + side * rx * 1.15, c.y + 6.0), Vector2(c.x + side * rx * 1.42, c.y + 12.0)], 2.8, line_tone, 0.2, 0.5)
			var fold := px(side * 0.021, 0.054)
			_paint_curve(img, [fold, fold + Vector2(side * 9.0, 22.0), fold + Vector2(side * 11.0, 44.0)], 3.2, line_tone, 0.2, 0.5)
		if beard != "none":
			var lip := px(0.0, 0.049)
			_paint_curve(img, [lip + Vector2(side * 2.0, 0), lip + Vector2(side * 26.0, 2.0), lip + Vector2(side * 50.0, 22.0)], 13.0, hair, 0.35)

	# Nose: the shadow under its tip and a touch of light on it, no more.
	var nose := px(0.0, NOSE_Y)
	_paint_curve(img, [nose + Vector2(3.0, -4.0), nose + Vector2(5.5, 4.0), nose + Vector2(-3.0, 7.5)], 3.6, line_tone, 0.2, 0.8)
	_paint_disc(img, nose.x - 3.5, nose.y - 9.0, 3.0, skin.lerp(WHITE, 0.55), 0.5)

	# Mouth.
	var mouth := px(0.0, MOUTH_Y)
	var lip_col := skin.darkened(0.62) if deep else skin.lerp(Color("5c1e1c"), 0.74)
	var wide := 0.0155 * s
	var mouth_kind := kind
	if kind == 0 and not fem and build in ["young", "child"]:
		mouth_kind = 2 # whoever sets out from the workshop does it smiling
	match mouth_kind:
		1: # an even line
			_paint_curve(img, [mouth + Vector2(-wide, 0), mouth + Vector2(0, 2.0), mouth + Vector2(wide, -1.0)], 4.6, lip_col, 0.22)
		2, 5: # open, the teeth showing
			_paint_open_smile(img, mouth.x, mouth.y - 9.0, wide * 1.05, 0.0125 * s, lip_col)
		4: # a smile on one side only
			_paint_curve(img, [mouth + Vector2(-wide, 5.0), mouth + Vector2(0, 5.0), mouth + Vector2(wide * 1.15, -8.0)], 4.8, lip_col, 0.22)
		6: # closed, and knowing
			_paint_curve(img, [mouth + Vector2(-wide * 1.1, -6.0), mouth + Vector2(-wide * 0.3, 5.5), mouth + Vector2(wide * 0.35, 5.0), mouth + Vector2(wide * 1.15, -8.0)], 4.8, lip_col, 0.2)
		_:
			_paint_curve(img, [mouth + Vector2(-wide * 1.05, -6.0), mouth + Vector2(-wide * 0.3, 5.5), mouth + Vector2(wide * 0.3, 5.5), mouth + Vector2(wide * 1.05, -6.0)], 4.8, lip_col, 0.2)
	if beard == "none" and mouth_kind not in [2, 5]:
		_paint_curve(img, [mouth + Vector2(-9.0, 17.0), mouth + Vector2(9.0, 17.0)], 3.0, skin.lerp(line_tone, 0.5), 0.2, 0.6)
		if fem: # a little colour on the lower lip
			_paint_blush(img, mouth.x, mouth.y + 9.0, 15.0, 6.0, skin.lerp(Color("e0605c"), 0.6), 0.55)
	img.generate_mipmaps()
	return img


## One eye, `side` -1 for the one on the left of the picture: the outer corner is towards `side`.
static func _paint_eye(img: Image, cx: float, cy: float, side: float, rx: float, ry: float, iris: Color, fem: bool, line_tone: Color, open: float) -> void:
	var irx := rx * 0.66
	var iry := ry * 0.98
	var ix := cx - side * rx * 0.05 # the two look a little inwards
	var iy := cy - ry * 0.02
	var iris_rim := iris.darkened(0.72).lerp(INK, 0.3)
	var iris_top := iris.darkened(0.55)
	var iris_glow := iris.lightened(0.42).lerp(Color("ffe9a8"), 0.3)
	var shade := Color("c2c9e2")
	var x0 := maxi(int(floor(cx - rx - 4.0)), 0)
	var x1 := mini(int(ceil(cx + rx + 4.0)), SIZE - 1)
	var y0 := maxi(int(floor(cy - ry - 6.0)), 0)
	var y1 := mini(int(ceil(cy + ry + 4.0)), SIZE - 1)
	for py in range(y0, y1 + 1):
		for px_ in range(x0, x1 + 1):
			# The opening: a high arch above, a shallower curve below, the outer corner a little raised.
			var nx := (float(px_) - cx) / rx
			var dy := float(py) - cy + (0.1 if fem else 0.05) * ry * nx * side
			var ny := dy / ry if dy < 0.0 else dy / (ry * 0.86)
			var corner := pow(absf(nx), 2.5 if dy < 0.0 else 2.1)
			var inside := 1.0 - (corner + pow(absf(ny), 2.0))
			var a := clampf(inside * 14.0, 0.0, 1.0)
			if a <= 0.001:
				continue
			# White of the eye, in the shadow of the lid above.
			var col := WHITE.lerp(shade, smoothstep(-0.05, -0.95, ny) * 0.8)
			var inx := (float(px_) - ix) / irx
			var iny := (float(py) - iy) / iry
			var id := sqrt(inx * inx + iny * iny)
			var iris_a := clampf((1.0 - id) * 14.0, 0.0, 1.0)
			if iris_a > 0.001:
				var icol := iris_top.lerp(iris, smoothstep(-0.55, 0.25, iny))
				# Light gathers in the lower half.
				icol = icol.lerp(iris_glow, smoothstep(0.1, 0.85, iny) * (1.0 - smoothstep(0.5, 0.98, id)) * 0.9)
				icol = icol.lerp(iris_rim, smoothstep(0.78, 0.97, id) * 0.95)
				var pd := sqrt(inx * inx * 1.3 + (iny + 0.08) * (iny + 0.08))
				icol = icol.lerp(INK.lerp(iris_rim, 0.25), clampf((0.4 - pd) * 16.0, 0.0, 1.0) * 0.95)
				icol = icol.darkened(0.3 * smoothstep(-0.25, -0.85, ny))
				col = col.lerp(icol, iris_a)
			# Two catchlights, on the same side of both eyes: the light comes from one place.
			var h1 := Vector2((float(px_) - (ix - irx * 0.36)) / (irx * 0.36), (float(py) - (iy - iry * 0.42)) / (iry * 0.3))
			var h2 := Vector2((float(px_) - (ix + irx * 0.42)) / (irx * 0.17), (float(py) - (iy + iry * 0.46)) / (iry * 0.14))
			col = col.lerp(WHITE, maxf(clampf((1.0 - h1.length()) * 9.0, 0.0, 1.0), clampf((1.0 - h2.length()) * 8.0, 0.0, 1.0) * 0.92))
			_blend_px(img, px_, py, Color(col.r, col.g, col.b, a))
	# Upper lashes: one bold line, thickest over the outer half, turning down round the outer corner.
	var lash := (0.0062 if fem else 0.005) * SIZE / SPAN.x
	var tip := Vector2(cx + side * rx * (1.2 if fem else 1.1), cy - ry * (0.42 if fem else 0.2))
	_paint_curve(img, [
		Vector2(cx - side * rx * 1.02, cy - ry * 0.16),
		Vector2(cx - side * rx * 0.6, cy - ry * 0.86),
		Vector2(cx + side * rx * 0.1, cy - ry * 1.05),
		Vector2(cx + side * rx * 0.72, cy - ry * 0.84),
		Vector2(cx + side * rx * 1.02, cy - ry * 0.28),
		tip,
	], lash, INK, 0.3)
	_paint_curve(img, [Vector2(cx + side * rx * 0.5, cy - ry * 0.98), Vector2(cx + side * rx * 0.9, cy - ry * 0.6), Vector2(cx + side * rx * 1.04, cy + ry * 0.05)], lash * 0.9, INK, 0.25)
	if fem:
		_paint_curve(img, [Vector2(cx + side * rx * 0.8, cy - ry * 0.74), Vector2(cx + side * rx * 1.3, cy - ry * 0.78)], lash * 0.6, INK, 0.12)
	# The fold of the lid above them.
	_paint_curve(img, [
		Vector2(cx - side * rx * 0.62, cy - ry * 1.2 - lash * 0.5),
		Vector2(cx + side * rx * 0.1, cy - ry * 1.3 - lash * 0.6),
		Vector2(cx + side * rx * 0.8, cy - ry * 1.1 - lash * 0.5),
	], 3.0, line_tone, 0.15, 0.7)
	# And the lower lid, only where it meets the outer corner.
	_paint_curve(img, [Vector2(cx - side * rx * 0.15, cy + ry * 0.84), Vector2(cx + side * rx * 0.55, cy + ry * 0.72), Vector2(cx + side * rx * 0.96, cy + ry * 0.22)],
			3.8 if fem else 3.2, INK.lerp(line_tone, 0.25), 0.15, 0.85)
	if open < 0.8: # heavy lids
		_paint_curve(img, [Vector2(cx - side * rx * 0.7, cy - ry * 0.7), Vector2(cx, cy - ry * 0.95), Vector2(cx + side * rx * 0.8, cy - ry * 0.72)], lash * 0.5, INK, 0.2, 0.5)


static func _paint_open_smile(img: Image, cx: float, cy: float, rx: float, ry: float, outline: Color) -> void:
	var mouth_bg := Color("9c4a4c")
	var tongue := Color("e08a82")
	var x0 := maxi(int(floor(cx - rx - 6.0)), 0)
	var x1 := mini(int(ceil(cx + rx + 6.0)), SIZE - 1)
	var y0 := maxi(int(floor(cy - 10.0)), 0)
	var y1 := mini(int(ceil(cy + ry + 10.0)), SIZE - 1)
	for py in range(y0, y1 + 1):
		for px_ in range(x0, x1 + 1):
			var nx := (float(px_) - cx) / rx
			if absf(nx) > 1.08:
				continue
			# A cheerful D: nearly straight above, round below.
			var top_y := cy - 2.0 + 3.0 * nx * nx
			var bot_y := cy + ry * maxf(1.0 - nx * nx, 0.0)
			var dy_top := float(py) - top_y
			var dy_bot := bot_y - float(py)
			var fill_a := clampf(minf(dy_top, dy_bot) * 1.15, 0.0, 1.0) * clampf((1.0 - absf(nx)) * 8.0, 0.0, 1.0)
			if fill_a > 0.001:
				var col := mouth_bg
				if dy_top < 7.5:
					col = col.lerp(WHITE, clampf((7.5 - dy_top) * 0.7, 0.0, 1.0))
				elif dy_bot < 10.0:
					col = col.lerp(tongue, clampf((10.0 - dy_bot) * 0.15, 0.0, 0.85))
				_blend_px(img, px_, py, Color(col.r, col.g, col.b, fill_a))
	_paint_curve(img, [Vector2(cx - rx - 1.5, cy - 0.5), Vector2(cx, cy - 2.0), Vector2(cx + rx + 1.5, cy - 0.5)], 3.4, outline, 0.28)
	_paint_curve(img, [Vector2(cx - rx * 0.78, cy + ry * 0.42), Vector2(cx, cy + ry + 0.5), Vector2(cx + rx * 0.78, cy + ry * 0.42)], 2.4, outline, 0.22, 0.78)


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
