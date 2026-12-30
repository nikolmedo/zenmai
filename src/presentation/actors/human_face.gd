class_name HumanFace
extends RefCounted
## High-resolution procedural UV anime face texture generator (512x512 RGBA8, cached by face appearance).
## Produces studio-clean eyes (multi-stop iris, limbal ring, double catchlights), gender-differentiated eyelashes
## and brows, soft blush, crisp nose accent, and expressive anime mouths without polygon facets.

const SIZE := 512
const INK := Color("201824")
const WHITE := Color("fcfaf6")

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


static func _render(look: Dictionary) -> Image:
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var skin := Color(look.skin)
	var hair := Color(look.hair_color)
	var kind: int = look.face
	var build: String = look.build
	var fem: bool = HumanModel.body_of(look) == "f"
	var beard: String = look.beard
	var eyes_hex: String = look.get("eyes", "")
	var lined := build == "elder"

	var face_cfg: Array = HumanParts.FACES[kind]
	var open: float = face_cfg[0] * {"child": 1.08, "adult": 0.94, "sturdy": 0.90, "elder": 0.80}.get(build, 1.0)
	if fem:
		open *= 1.06
	var lift: float = face_cfg[1] - (1.0 - minf(open, 1.0)) * 0.012
	var tilt: float = face_cfg[2]

	var iris: Color = [
		Color("6e3e22"), Color("4c3022"), Color("7c4b24"), Color("385a7c"), Color("49663c")
	][absi((skin.to_html() + hair.to_html()).hash()) % 5]
	if eyes_hex != "":
		iris = Color(eyes_hex)

	var deep := skin.get_luminance() < 0.45
	var line_tone := skin.darkened(0.55) if deep else skin.lerp(Color("8a4236"), 0.48)
	var brow_col := INK if deep else (hair.darkened(0.48) if hair.get_luminance() > 0.72 else hair.darkened(0.32))
	var blush_col := skin.lerp(Color("f26e5c"), 0.36)

	# Coordinate mapping matching MeshKit.lathe(face_uv=true):
	# u = 0.5 + ((a - PI) / 1.30) * 0.46  (viewer left < 0.5, viewer right > 0.5)
	# v = 1.0 - (y - 0.004) / 0.220
	# Proportioned directly to Capture 2: large expressive anime eyes (~68% of face width), distinct brows above crease, lively mouths.
	var eye_y := 0.492 * SIZE
	var eye_dx := 0.156 * SIZE

	# 1. Soft warm anime cheek blush (airbrushed radial ovals under outer eyes).
	for s: float in [-1.0, 1.0]:
		_paint_blush(img, 0.5 * SIZE + s * (eye_dx + 22.0), eye_y + 76.0, 44.0, 22.0, blush_col, 0.42 if fem else 0.26)

	# 2. Expressive anime eyes (sclera, upper lash shadow, multi-stop iris, pupil, double catchlights, lashes, crease).
	for s: float in [-1.0, 1.0]:
		var cx := 0.5 * SIZE + s * eye_dx
		var eye_ry := (54.0 if fem else 48.0) * open
		_paint_eye(img, cx, eye_y, s, open, iris, fem, line_tone)
		# Eyebrow positioned cleanly ABOVE the upper eyelid crease (never colliding with crease or hidden high under bangs).
		var by := eye_y - eye_ry - (26.0 if fem else 22.0) - lift * 900.0
		var bt := tilt * 1200.0
		var bw := 10.5 if fem else (14.0 if kind == 4 else 12.2)
		_paint_curve(img, [
			Vector2(cx - s * 48.0, by + 8.0 - bt),
			Vector2(cx - s * 4.0, by - (12.0 if fem else 7.0)),
			Vector2(cx + s * 48.0, by + (7.0 if fem else 3.0) + bt),
		], bw, brow_col, 0.28)

		if kind in [2, 5]:
			for dot: Vector2 in [Vector2(14.0, 68.0), Vector2(30.0, 72.0), Vector2(22.0, 84.0)]:
				_paint_disc(img, cx + s * dot.x, eye_y + dot.y, 2.8, line_tone, 0.72)
		elif kind == 6:
			for dot: Vector2 in [Vector2(-14.0, 64.0), Vector2(6.0, 71.0), Vector2(24.0, 68.0), Vector2(14.0, 81.0), Vector2(34.0, 74.0)]:
				_paint_disc(img, cx + s * dot.x, eye_y + dot.y, 2.4, skin.lerp(line_tone, 0.65), 0.50)

		if lined:
			_paint_curve(img, [Vector2(cx - s * 26.0, eye_y + 54.0 * open), Vector2(cx + s * 2.0, eye_y + 60.0 * open), Vector2(cx + s * 32.0, eye_y + 52.0 * open)], 3.4, line_tone, 0.25, 0.58)
			_paint_curve(img, [Vector2(cx + s * 56.0, eye_y - 2.0), Vector2(cx + s * 72.0, eye_y - 8.0)], 2.8, line_tone, 0.2, 0.52)
			_paint_curve(img, [Vector2(cx + s * 56.0, eye_y + 6.0), Vector2(cx + s * 72.0, eye_y + 11.0)], 2.8, line_tone, 0.2, 0.52)
			_paint_curve(img, [Vector2(0.5 * SIZE + s * 48.0, 0.65 * SIZE), Vector2(0.5 * SIZE + s * 58.0, 0.715 * SIZE), Vector2(0.5 * SIZE + s * 60.0, 0.78 * SIZE)], 3.4, line_tone, 0.2, 0.52)

		if beard != "none":
			_paint_curve(img, [
				Vector2(0.5 * SIZE + s * 2.0, 0.71 * SIZE),
				Vector2(0.5 * SIZE + s * 28.0, 0.712 * SIZE),
				Vector2(0.5 * SIZE + s * 54.0, 0.75 * SIZE),
			], 14.0, hair, 0.35)

	# 3. Clean anime nose accent: crisp subtle directional shadow tick on the sculpted 3D nose tip.
	var nx := 0.5 * SIZE + 4.0
	var ny := 0.642 * SIZE
	_paint_curve(img, [Vector2(nx + 3.0, ny - 13.0), Vector2(nx + 6.5, ny + 3.0), Vector2(nx - 3.5, ny + 7.5)], 4.4, line_tone, 0.2, 0.86)
	_paint_disc(img, nx - 2.5, ny + 8.5, 3.2, line_tone, 0.45)

	# 4. Crisp expressive anime mouth (lively open smile on protagonist like Capture 2; serene warm curve on Luna).
	var my := 0.752 * SIZE
	var lip_col := skin.darkened(0.64) if deep else skin.lerp(Color("5c1e1c"), 0.72)
	var mouth_kind := kind
	if kind == 0 and not fem and build in ["young", "child"]:
		mouth_kind = 2 # energetic warm open smile matching the protagonist in Capture 2
	match mouth_kind:
		1: # Calm even line.
			_paint_curve(img, [Vector2(0.5 * SIZE - 40.0, my), Vector2(0.5 * SIZE, my + 2.5), Vector2(0.5 * SIZE + 40.0, my - 1.5)], 5.6, lip_col, 0.24)
		2, 5: # Clean open anime smile with warm coral mouth interior, soft tongue tint, and crisp upper teeth band.
			_paint_open_smile(img, 0.5 * SIZE, my - 12.0, 48.0, 36.0, lip_col)
		4: # Confident asymmetric smirk.
			_paint_curve(img, [Vector2(0.5 * SIZE - 40.0, my + 6.0), Vector2(0.5 * SIZE, my + 6.0), Vector2(0.5 * SIZE + 46.0, my - 10.0)], 5.8, lip_col, 0.24)
		6: # Serene knowing anime smile (Luna in Capture 2).
			_paint_curve(img, [Vector2(0.5 * SIZE - 44.0, my - 8.0), Vector2(0.5 * SIZE - 12.0, my + 8.0), Vector2(0.5 * SIZE + 14.0, my + 7.5), Vector2(0.5 * SIZE + 46.0, my - 10.5)], 5.8, lip_col, 0.22)
		_: # Natural gentle anime smile.
			_paint_curve(img, [Vector2(0.5 * SIZE - 44.0, my - 8.0), Vector2(0.5 * SIZE - 13.0, my + 7.5), Vector2(0.5 * SIZE + 13.0, my + 7.5), Vector2(0.5 * SIZE + 44.0, my - 8.0)], 5.8, lip_col, 0.22)

	if beard == "none" and mouth_kind not in [2, 5]:
		# Delicate lower-lip shadow accent.
		_paint_curve(img, [Vector2(0.5 * SIZE - 13.0, my + 20.0), Vector2(0.5 * SIZE + 13.0, my + 20.0)], 3.2, skin.lerp(line_tone, 0.45), 0.2, 0.62)

	return img


static func _paint_eye(img: Image, cx: float, cy: float, s: float, open: float, iris: Color, fem: bool, line_tone: Color) -> void:
	# s = -1 viewer-left eye, s = +1 viewer-right eye (so +s points outward toward the ear/temple!).
	var rx := 60.0 if fem else 56.0
	var ry := (54.0 if fem else 48.0) * open
	var irx := 39.5 if fem else 37.0
	var iry := (45.0 if fem else 41.0) * open
	var ix := cx - s * 3.0 # subtle natural inward gaze convergence
	var iy := cy + 2.5

	var iris_rim := iris.darkened(0.74)
	var iris_top := iris.darkened(0.50)
	var iris_glow := iris.lightened(0.46).lerp(Color("ffe085"), 0.32)
	var sclera_shade := Color("cdd3e6")

	var x0 := maxi(int(floor(cx - rx - 24.0)), 0)
	var x1 := mini(int(ceil(cx + rx + 26.0)), SIZE - 1)
	var y0 := maxi(int(floor(cy - ry - 30.0)), 0)
	var y1 := mini(int(ceil(cy + ry + 22.0)), SIZE - 1)

	for py in range(y0, y1 + 1):
		var dy := float(py) - cy
		for px in range(x0, x1 + 1):
			var dx := float(px) - cx
			# Almond-shaped anime eye aperture (flatter lower lid, softly lifted outer upper corner).
			var nx := dx / rx
			var arch_y := dy + (6.0 * nx * s if fem else 2.6 * nx * s) - 5.5 * maxf(0.0, 1.0 - nx * nx)
			var ny := arch_y / ry
			var eye_d := sqrt(nx * nx + ny * ny)
			if ny > 0.0:
				eye_d = maxf(eye_d, (ny + 0.14 * nx * nx) / 0.93)
			var sclera_a := clampf((1.0 - eye_d) * 18.0, 0.0, 1.0)
			if sclera_a <= 0.001:
				continue

			# Base sclera with cool upper shadow cast under the upper lash.
			var top_shadow := smoothstep(-0.14, -0.78, ny)
			var col := WHITE.lerp(sclera_shade, top_shadow * 0.74)

			# Multi-stop anime iris inside the sclera aperture.
			var inx := (float(px) - ix) / irx
			var iny := (float(py) - iy) / iry
			var id := sqrt(inx * inx + iny * iny)
			var iris_a := clampf((1.0 - id) * 18.0, 0.0, 1.0)
			if iris_a > 0.001:
				var grad_t := clampf((iny + 0.85) / 1.65, 0.0, 1.0)
				var icol := iris_top.lerp(iris, smoothstep(0.08, 0.56, grad_t))
				# Luminous warm lower crescent glow inside the bottom half of the iris.
				var glow_mask := smoothstep(0.18, 0.76, iny) * (1.0 - smoothstep(0.55, 0.95, id))
				icol = icol.lerp(iris_glow, glow_mask * 0.88)
				# Crisp dark outer limbal ring.
				var rim_mask := smoothstep(0.74, 0.96, id)
				icol = icol.lerp(iris_rim, rim_mask * 0.94)
				# Defined dark central pupil.
				var pd := sqrt(inx * inx * 1.15 + (iny + 0.04) * (iny + 0.04))
				var pupil_a := clampf((0.40 - pd) * 20.0, 0.0, 1.0)
				icol = icol.lerp(INK, pupil_a * 0.96)
				# Subtle upper cast shadow over the top 25% of the iris.
				icol = icol.darkened(0.24 * smoothstep(-0.35, -0.90, ny))
				col = col.lerp(icol, iris_a)

			# Crisp double white specular catchlights (primary upper-right + secondary lower-left).
			var h1x := (float(px) - (ix + 16.5)) / 12.2
			var h1y := (float(py) - (iy - 17.5 * open)) / (13.4 * open)
			var h1 := clampf((1.0 - sqrt(h1x * h1x + h1y * h1y)) * 14.0, 0.0, 1.0)
			var h2x := (float(px) - (ix - 15.0)) / 6.2
			var h2y := (float(py) - (iy + 18.2 * open)) / (6.2 * open)
			var h2 := clampf((1.0 - sqrt(h2x * h2x + h2y * h2y)) * 12.0, 0.0, 1.0)
			col = col.lerp(WHITE, maxf(h1, h2 * 0.94))

			_blend_px(img, px, py, Color(col.r, col.g, col.b, sclera_a))

	# Upper eyelashes: thicker curved + delicate winged outer flick for feminine; bold clean flatter arch for masculine.
	var lash_w := 18.0 if fem else 14.5
	var wing_x := cx + s * (rx + (14.5 if fem else 6.5))
	var wing_y := cy - (9.0 if fem else 2.0) * open
	_paint_curve(img, [
		Vector2(cx - s * (rx + 2.5), cy - 8.5 * open),
		Vector2(cx - s * rx * 0.42, cy - ry * 0.94),
		Vector2(cx + s * rx * 0.36, cy - ry * 0.96),
		Vector2(cx + s * (rx + 2.0), cy - 15.0 * open),
		Vector2(wing_x, wing_y),
	], lash_w, INK, 0.24)

	if fem:
		# Extra delicate feminine outer lash tip flick.
		_paint_curve(img, [
			Vector2(cx + s * (rx - 2.0), cy - 19.0 * open),
			Vector2(cx + s * (rx + 15.5), cy - 20.0 * open),
		], 7.8, INK, 0.14)

	# Delicate double-eyelid crease cleanly tucked just above upper lash.
	_paint_curve(img, [
		Vector2(cx - s * rx * 0.58, cy - ry * 1.15),
		Vector2(cx + s * rx * 0.10, cy - ry * 1.24),
		Vector2(cx + s * rx * 0.76, cy - ry * 1.04),
	], 3.8, line_tone, 0.18, 0.80)

	# Subtle lower lash accent along outer lower rim.
	_paint_curve(img, [
		Vector2(cx - s * rx * 0.22, cy + ry * 0.88),
		Vector2(cx + s * rx * 0.60, cy + ry * 0.74),
	], 4.6 if fem else 3.2, INK.lerp(line_tone, 0.28), 0.18, 0.80 if fem else 0.58)


static func _paint_open_smile(img: Image, cx: float, cy: float, rx: float, ry: float, outline: Color) -> void:
	var mouth_bg := Color("9c4a4c")
	var tongue := Color("de8a82")
	var x0 := maxi(int(floor(cx - rx - 6.0)), 0)
	var x1 := mini(int(ceil(cx + rx + 6.0)), SIZE - 1)
	var y0 := maxi(int(floor(cy - 10.0)), 0)
	var y1 := mini(int(ceil(cy + ry + 10.0)), SIZE - 1)

	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var nx := (float(px) - cx) / rx
			if absf(nx) > 1.08:
				continue
			# D-shaped cheerful anime open mouth: gentle upper arc, rounded lower lip curve.
			var top_y := cy - 2.5 + 3.2 * nx * nx
			var bot_y := cy + ry * maxf(1.0 - nx * nx, 0.0)
			var dy_top := float(py) - top_y
			var dy_bot := bot_y - float(py)
			var inside := minf(dy_top, dy_bot)
			var fill_a := clampf(inside * 1.15, 0.0, 1.0) * clampf((1.0 - absf(nx)) * 8.0, 0.0, 1.0)
			if fill_a > 0.001:
				var col := mouth_bg
				# Crisp upper teeth band (clear cheerful anime smile like Capture 2).
				if dy_top < 9.5:
					col = col.lerp(WHITE, clampf((9.5 - dy_top) * 0.65, 0.0, 1.0))
				# Soft lower tongue warmth.
				elif dy_bot < 11.0:
					col = col.lerp(tongue, clampf((11.0 - dy_bot) * 0.14, 0.0, 0.85))
				_blend_px(img, px, py, Color(col.r, col.g, col.b, fill_a))

	# Clean crisp upper lip line and delicate lower curve.
	_paint_curve(img, [
		Vector2(cx - rx - 1.5, cy - 0.5),
		Vector2(cx, cy - 2.5),
		Vector2(cx + rx + 1.5, cy - 0.5),
	], 3.4, outline, 0.28)
	_paint_curve(img, [
		Vector2(cx - rx * 0.78, cy + ry * 0.42),
		Vector2(cx, cy + ry + 0.5),
		Vector2(cx + rx * 0.78, cy + ry * 0.42),
	], 2.4, outline, 0.22, 0.78)


static func _paint_blush(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color, alpha: float) -> void:
	var x0 := maxi(int(floor(cx - rx)), 0)
	var x1 := mini(int(ceil(cx + rx)), SIZE - 1)
	var y0 := maxi(int(floor(cy - ry)), 0)
	var y1 := mini(int(ceil(cy + ry)), SIZE - 1)
	for py in range(y0, y1 + 1):
		var ny := (float(py) - cy) / ry
		for px in range(x0, x1 + 1):
			var nx := (float(px) - cx) / rx
			var d := sqrt(nx * nx + ny * ny)
			if d < 1.0:
				var a := pow(1.0 - d, 1.7) * alpha
				_blend_px(img, px, py, Color(col.r, col.g, col.b, a))


static func _paint_disc(img: Image, cx: float, cy: float, r: float, col: Color, alpha := 1.0) -> void:
	var x0 := maxi(int(floor(cx - r - 1.5)), 0)
	var x1 := mini(int(ceil(cx + r + 1.5)), SIZE - 1)
	var y0 := maxi(int(floor(cy - r - 1.5)), 0)
	var y1 := mini(int(ceil(cy + r + 1.5)), SIZE - 1)
	for py in range(y0, y1 + 1):
		var dy := float(py) - cy
		for px in range(x0, x1 + 1):
			var dx := float(px) - cx
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf((r - d + 0.7) * 0.9, 0.0, 1.0) * alpha
			if a > 0.001:
				_blend_px(img, px, py, Color(col.r, col.g, col.b, a))


## Anti-aliased tapered spline stroke painted directly into the face texture.
static func _paint_curve(img: Image, pts: Array, width: float, col: Color, end_taper := 0.25, alpha := 1.0) -> void:
	var samples := PackedVector2Array()
	var n := pts.size() - 1
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p3: Vector2 = pts[mini(i + 2, n)]
		for s in 8:
			samples.append(a.cubic_interpolate(b, p0, p3, s / 8.0))
	samples.append(pts[n])

	var min_x := float(SIZE)
	var max_x := 0.0
	var min_y := float(SIZE)
	var max_y := 0.0
	for p in samples:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)

	var pad := width * 0.65 + 2.0
	var x0 := maxi(int(floor(min_x - pad)), 0)
	var x1 := mini(int(ceil(max_x + pad)), SIZE - 1)
	var y0 := maxi(int(floor(min_y - pad)), 0)
	var y1 := mini(int(ceil(max_y + pad)), SIZE - 1)
	var total := float(maxi(samples.size() - 1, 1))

	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var p := Vector2(px, py)
			var best_cov := 0.0
			for i in samples.size() - 1:
				var a := samples[i]
				var b := samples[i + 1]
				var ab := b - a
				var len2 := ab.length_squared()
				var t := clampf((p - a).dot(ab) / maxf(len2, 1e-6), 0.0, 1.0)
				var d := p.distance_to(a + ab * t)
				var u := (float(i) + t) / total
				var half_w := width * 0.5 * lerpf(end_taper, 1.0, sin(PI * u))
				var cov := clampf((half_w - d + 0.85) * 0.85, 0.0, 1.0)
				if cov > best_cov:
					best_cov = cov
			if best_cov > 0.001:
				_blend_px(img, px, py, Color(col.r, col.g, col.b, best_cov * alpha))


static func _blend_px(img: Image, x: int, y: int, src: Color) -> void:
	if src.a <= 0.001:
		return
	var dst := img.get_pixel(x, y)
	var out_a := src.a + dst.a * (1.0 - src.a)
	if out_a <= 0.001:
		return
	var inv := 1.0 / out_a
	var r := (src.r * src.a + dst.r * dst.a * (1.0 - src.a)) * inv
	var g := (src.g * src.a + dst.g * dst.a * (1.0 - src.a)) * inv
	var b := (src.b * src.a + dst.b * dst.a * (1.0 - src.a)) * inv
	img.set_pixel(x, y, Color(r, g, b, out_a))
