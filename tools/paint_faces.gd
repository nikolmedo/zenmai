extends SceneTree
## Paints the faces of the six of the story into assets/faces/: eyes, lashes, brows, nose and mouth on a clear ground,
## as HumanFace.painted() wants them. Each face is a row of FACES, in meters of the head, so one can be changed and
## painted again:
##   tools/godot.sh --headless --path . --script res://tools/paint_faces.gd            (all six)
##   tools/godot.sh --headless --path . --script res://tools/paint_faces.gd -- rin     (one)
## and then `--import`, for the game reads the imported pictures. Drawn four times as large and brought down.
## What the head's shader moves has to stay where it expects it, see face_at() in human.gdshader: an eye within 28 mm
## of (HumanFace.EYE_X, EYE_Y) and its brow over HumanFace.LIDS, the upper lip of an open mouth at LIP or under it, a
## closed mouth on MOUTH_Y.

const WORK := 2048
const SIDE := 1024
const WHITE := Color("fbf8f4")
const LIP := 0.0505 ## an open mouth hangs from here when it talks

## x, y: of the corner-to-corner middle of an eye, from HumanFace's. a: half its width. up, low: how far it opens
## above and below. nu, nl: how square the two lids are. tilt: how much higher the outer corner is, as a slope.
## hood: the upper lid as a straight line [height at the middle, slope], both in `up`, where it is lower than the arch.
## iris: its two radii, `gaze` where it is. lid: half the thickness of the upper lash line. wing: how far it goes on.
const FACES := {
	"hero": {
		"skin": "f0c8a0",
		"eye": {"x": -0.0015, "a": 0.0208, "up": 0.0232, "low": 0.0208, "nu": 2.5, "nl": 2.1, "tilt": 0.03, "iris": [0.0176, 0.0246], "gaze": [0.0008, 0.0005],
			"top": "34180f", "bottom": "8f4c2e", "lid": 0.0028, "wing": 0.10, "ink": "2b1a16", "lower": 0.55},
		"brow": {"pts": [[-0.95, 0.0355], [-0.2, 0.0405], [0.55, 0.0400], [1.02, 0.0345]], "wide": [0.0024, 0.0036, 0.0033, 0.0009], "color": "3e2216"},
		"mouth": {"hw": 0.0285, "deep": 0.0235, "curl": 0.0030, "n": 2.1, "teeth": 0.0042, "tongue": 0.62},
		"blush": 0.16,
	},
	"rin": {
		"skin": "f7d5b8",
		"eye": {"x": -0.0015, "a": 0.0210, "up": 0.0240, "low": 0.0214, "nu": 2.5, "nl": 2.1, "tilt": 0.05, "iris": [0.0178, 0.0252], "gaze": [0.0008, 0.0005],
			"top": "1f3470", "bottom": "6c98e0", "lid": 0.0029, "wing": 0.16, "ink": "241c24", "lower": 0.5, "lashes": 2},
		"brow": {"pts": [[-0.90, 0.0375], [-0.1, 0.0425], [0.60, 0.0415], [1.00, 0.0370]], "wide": [0.0008, 0.0015, 0.0014, 0.0005], "color": "a88446"},
		"mouth": {"hw": 0.0265, "deep": 0.0245, "curl": 0.0030, "n": 2.0, "teeth": 0.0034, "tongue": 0.66},
		"blush": 0.30,
	},
	"sora": {
		"skin": "f6d4b6",
		"eye": {"x": -0.0015, "a": 0.0206, "up": 0.0236, "low": 0.0212, "nu": 2.4, "nl": 2.1, "tilt": 0.03, "iris": [0.0174, 0.0248], "gaze": [0.0008, 0.0005],
			"top": "2c2054", "bottom": "8a76cc", "lid": 0.0027, "wing": 0.12, "ink": "231c26", "lower": 0.5, "lashes": 1},
		"brow": {"pts": [[-0.85, 0.0380], [-0.1, 0.0420], [0.60, 0.0410], [0.98, 0.0372]], "wide": [0.0007, 0.0013, 0.0012, 0.0005], "color": "2c2830"},
		"mouth": {"hw": 0.0250, "deep": 0.0255, "curl": 0.0026, "n": 1.75, "teeth": 0.0030, "tongue": 0.68},
		"blush": 0.26,
	},
	"luna": {
		"skin": "f1c5a0",
		"eye": {"a": 0.0226, "up": 0.0150, "low": 0.0134, "nu": 2.3, "nl": 1.9, "tilt": 0.14, "hood": [0.92, 0.18], "iris": [0.0134, 0.0166], "gaze": [0.0010, 0.0006],
			"top": "2e1810", "bottom": "8e5430", "lid": 0.0032, "wing": 0.36, "ink": "1f181e", "lower": 0.5, "lashes": 1, "fold": 0.5},
		"brow": {"pts": [[-0.92, 0.0305], [-0.1, 0.0368], [0.62, 0.0364], [1.10, 0.0305]], "wide": [0.0014, 0.0025, 0.0021, 0.0005], "color": "1d1c26"},
		"mouth": {"hw": 0.0245, "deep": 0.0160, "curl": 0.0036, "n": 2.2, "teeth": 0.0032, "tongue": 0.60},
		"blush": 0.20, "lips": 0.35,
	},
	"pipo": {
		"skin": "f2caa6",
		"eye": {"a": 0.0212, "up": 0.0144, "low": 0.0128, "nu": 2.4, "nl": 2.1, "tilt": 0.07, "hood": [0.80, 0.24], "iris": [0.0126, 0.0150], "gaze": [0.0012, 0.0004],
			"top": "1a2036", "bottom": "56688f", "lid": 0.0026, "wing": 0.16, "ink": "17161f", "lower": 0.6},
		"brow": {"pts": [[-1.00, 0.0218], [-0.35, 0.0258], [0.45, 0.0298], [1.02, 0.0306]], "wide": [0.0024, 0.0033, 0.0028, 0.0007], "color": "171a2c"},
		"line": {"hw": 0.0135, "pts": [[-1.0, 0.0004], [-0.3, -0.0005], [0.45, -0.0004], [1.0, 0.0012]]},
		"blush": 0.0,
	},
	"tobi": {
		"skin": "cf955f",
		"eye": {"x": -0.0025, "y": 0.0045, "a": 0.0216, "up": 0.0128, "low": 0.0104, "nu": 2.2, "nl": 2.0, "tilt": 0.0, "hood": [0.92, 0.0], "iris": [0.0136, 0.0152], "gaze": [0.0008, 0.0004],
			"top": "24140e", "bottom": "7c4a28", "lid": 0.0026, "wing": 0.08, "ink": "20140f", "lower": 0.6, "fold": 0.6, "cheer": 0.5},
		"brow": {"pts": [[-1.04, 0.0262], [-0.35, 0.0322], [0.40, 0.0340], [1.16, 0.0252]], "wide": [0.0046, 0.0060, 0.0052, 0.0014], "color": "2a1a13"},
		"mouth": {"hw": 0.0400, "deep": 0.0325, "curl": 0.0058, "n": 2.2, "teeth": 0.0078, "tongue": 0.60},
		"blush": 0.10, "nose": 1.7, "chin": 0.6,
	},
}

var _img: Image
var _skin: Color
var _line: Color ## thin lines on the skin: its own color, deeper
var _px := Vector2(HumanFace.SPAN.x / WORK, HumanFace.SPAN.y / WORK) ## meters in a pixel


func _initialize() -> void:
	var names := OS.get_cmdline_user_args()
	for name: String in (names if not names.is_empty() else PackedStringArray(FACES.keys())):
		_paint(FACES[name])
		_img.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
		_img.save_png("%s/%s.png" % [HumanFace.PAINTED_DIR, name])
		print("painted ", name)
	quit()


func _paint(f: Dictionary) -> void:
	_skin = Color(f.skin)
	_line = _skin.lerp(Color("7a3428"), 0.62)
	_img = Image.create_empty(WORK, WORK, false, Image.FORMAT_RGBA8)
	_img.fill(Color(_skin.r, _skin.g, _skin.b, 0.0))
	for side: float in [-1.0, 1.0]:
		if f.blush > 0.0:
			_soft(Vector2(side * 0.060, HumanFace.EYE_Y - 0.036), Vector2(0.021, 0.011), _skin.lerp(Color("f0705c"), 0.5), f.blush)
		_eye(f.eye, side)
		_brow(f.eye, f.brow, side)
	_nose(f.get("nose", 1.0))
	if f.has("mouth"):
		_mouth(f.mouth, f.get("lips", 0.0))
	else:
		var pts: Array = []
		for p: Array in f.line.pts:
			pts.append(Vector2(p[0] * f.line.hw, HumanFace.MOUTH_Y + p[1]))
		_stroke(pts, [0.0004, 0.0010, 0.0010, 0.0004], _skin.lerp(Color("3b1414"), 0.82))
		_stroke([Vector2(-0.0050, HumanFace.MOUTH_Y - 0.0085), Vector2(0.0, HumanFace.MOUTH_Y - 0.0092), Vector2(0.0050, HumanFace.MOUTH_Y - 0.0085)], [0.0002, 0.0006, 0.0002], _line, 0.55)
	if f.has("chin"):
		_stroke([Vector2(-0.006, 0.0165), Vector2(0.0, 0.0155), Vector2(0.006, 0.0165)], [0.0002, 0.0007, 0.0002], _line, f.chin)


## The upper lid of an eye at `t`, -1 at the inner corner and 1 at the outer, above the line between the two.
func _lid(e: Dictionary, t: float) -> float:
	var top: float = e.up * pow(maxf(1.0 - pow(absf(t), e.nu), 0.0), 1.0 / e.nu)
	if e.has("hood"):
		top = minf(top, e.up * (float(e.hood[0]) + float(e.hood[1]) * t))
	return top


func _eye(e: Dictionary, side: float) -> void:
	var c := Vector2(side * (HumanFace.EYE_X + e.get("x", 0.0)), HumanFace.EYE_Y + e.get("y", 0.0))
	var a: float = e.a
	var ink := Color(e.ink)
	var top_col := Color(e.top)
	var low_col := Color(e.bottom)
	var rim := top_col.darkened(0.45)
	var iris := Vector2(e.iris[0], e.iris[1])
	var at := c + Vector2(-side * float(e.gaze[0]), float(e.gaze[1]) + (float(e.up) - float(e.low)) * 0.5)
	var shade := Color("c9c5d8")
	var box := _box(c - Vector2(a, e.low + a * absf(e.tilt)) - Vector2(0.001, 0.001), c + Vector2(a, e.up + a * absf(e.tilt)) + Vector2(0.001, 0.001))
	for py in range(box.position.y, box.end.y):
		for px in range(box.position.x, box.end.x):
			var p := _at(px, py)
			var t := (p.x - c.x) * side / a
			if absf(t) >= 1.0:
				continue
			var y: float = p.y - c.y - e.tilt * t * a
			var top := _lid(e, t)
			var bot: float = -e.low * pow(1.0 - pow(absf(t), e.nl), 1.0 / e.nl)
			var inside := clampf(minf(top - y, y - bot) / _px.y + 0.5, 0.0, 1.0)
			if inside <= 0.0:
				continue
			# The white, in the shade of the lid along its top.
			var col := WHITE.lerp(shade, 0.85 * smoothstep(0.34, 0.0, (top - y) / (e.up + e.low)))
			var d := (p - at) / iris
			var far := d.length()
			var on := clampf((1.0 - far) * iris.x / _px.x + 0.5, 0.0, 1.0)
			if on > 0.0:
				var tone := top_col.lerp(low_col, smoothstep(0.45, -0.75, d.y))
				tone = tone.lerp(low_col.lightened(0.18), 0.40 * smoothstep(0.75, 0.2, Vector2(d.x, d.y + 0.55).length())) # light gathers low in it
				tone = tone.lerp(rim, smoothstep(0.80, 0.98, far))
				var pupil := Vector2(d.x / 0.42, (d.y - 0.04) / 0.42).length()
				tone = tone.lerp(rim.darkened(0.5), clampf((1.0 - pupil) * 9.0, 0.0, 1.0))
				tone = tone.darkened(0.42 * smoothstep(0.30, 0.0, (top - y) / (e.up + e.low)))
				col = col.lerp(tone, on)
				# The light of the sky, on the same side of both eyes, and a smaller one across from it.
				var one := Vector2((d.x + 0.36) / 0.30, (d.y - 0.40) / 0.26).length()
				var two := Vector2((d.x - 0.40) / 0.14, (d.y + 0.46) / 0.13).length()
				col = col.lerp(WHITE, maxf(clampf((1.0 - one) * 8.0, 0.0, 1.0), 0.85 * clampf((1.0 - two) * 6.0, 0.0, 1.0)))
			_blend(px, py, col, inside)
	# The lash line: thin at the nose, heavy over the iris and out to a point past the outer corner.
	var pts: Array = []
	var wide: Array = []
	for i in 13:
		var t := -1.0 + i / 6.0
		pts.append(c + Vector2(side * t * a, e.tilt * t * a + _lid(e, t)))
		wide.append(float(e.lid) * (0.42 + 0.58 * smoothstep(-1.0, 0.1, t)) * (1.0 if i > 0 else 0.5))
	var wing: float = e.wing
	pts.append(c + Vector2(side * (1.0 + wing) * a, e.tilt * a + a * wing * 0.75))
	wide.append(0.0002)
	_stroke(pts, wide, ink, 1.0, Vector2(0.0, 0.55 * float(e.lid)))
	for i in int(e.get("lashes", 0)):
		var from := c + Vector2(side * (0.90 - 0.26 * i) * a, e.tilt * a * 0.8 + _lid(e, 0.90 - 0.26 * i))
		_stroke([from, from + Vector2(side * (0.26 - 0.06 * i) * a, 0.0052 - 0.0008 * i)], [float(e.lid) * 0.62, 0.0002], ink)
	if e.has("fold"):
		var fold: Array = []
		for t: float in [-0.7, 0.0, 0.8]:
			fold.append(c + Vector2(side * t * a, e.tilt * t * a + _lid(e, t) + 0.0040 + float(e.lid)))
		_stroke(fold, [0.0002, 0.0006, 0.0002], _line, e.fold)
	# The lower lid shows only toward its outer end.
	var under: Array = []
	for t: float in [0.05, 0.45, 0.80, 1.0]:
		under.append(c + Vector2(side * t * a, e.tilt * t * a - float(e.low) * pow(1.0 - pow(absf(t), e.nl), 1.0 / float(e.nl))))
	_stroke(under, [0.0002, 0.0007, 0.0009, 0.0005], ink.lerp(_line, 0.35), e.lower)
	if e.has("cheer"): # cheeks that a grin pushes up
		_stroke([c + Vector2(side * -0.6 * a, -float(e.low) - 0.0062), c + Vector2(side * 0.1 * a, -float(e.low) - 0.0082), c + Vector2(side * 0.85 * a, -float(e.low) - 0.0052)], [0.0002, 0.0007, 0.0002], _line, e.cheer)


func _brow(e: Dictionary, b: Dictionary, side: float) -> void:
	var c := Vector2(side * (HumanFace.EYE_X + e.get("x", 0.0)), HumanFace.EYE_Y + e.get("y", 0.0))
	var pts: Array = []
	for p: Array in b.pts:
		pts.append(c + Vector2(side * float(p[0]) * float(e.a), p[1]))
	_stroke(pts, b.wide, Color(b.color))


## Hardly a nose: the shade under its tip. The tip itself is in the mesh, and lit.
func _nose(much: float) -> void:
	var n := Vector2(0.0, HumanFace.NOSE_Y - 0.0050)
	_stroke([n + Vector2(-0.0034 * much, 0.0006), n + Vector2(0.0, -0.0006), n + Vector2(0.0034 * much, 0.0006)], [0.0002, 0.0008, 0.0002], _line, 0.75)
	if much > 1.2:
		for s: float in [-1.0, 1.0]:
			_stroke([n + Vector2(s * 0.0074, 0.0050), n + Vector2(s * 0.0092, 0.0018), n + Vector2(s * 0.0066, -0.0002)], [0.0002, 0.0006, 0.0002], _line, 0.55)


## An open, smiling mouth: the upper lip a line whose corners turn up, the jaw a bowl under it, with the upper teeth
## and the tongue in it.
func _mouth(m: Dictionary, lips: float) -> void:
	var hw: float = m.hw
	var inside_col := Color("6e2a2c")
	var tongue := Color("e58a80")
	var outline := _skin.lerp(Color("3b1414"), 0.86)
	var box := _box(Vector2(-hw - 0.002, LIP - m.deep - 0.004), Vector2(hw + 0.002, LIP + m.curl + 0.002))
	for py in range(box.position.y, box.end.y):
		for px in range(box.position.x, box.end.x):
			var p := _at(px, py)
			var u := p.x / hw
			if absf(u) >= 1.0:
				continue
			var top: float = LIP + m.curl * u * u
			var bot: float = top - m.deep * pow(1.0 - pow(absf(u), m.n), 1.0 / m.n)
			var inside := clampf(minf(top - p.y, p.y - bot) / _px.y + 0.5, 0.0, 1.0)
			if inside <= 0.0:
				continue
			var col := inside_col
			var lick := Vector2(u / float(m.tongue), (p.y - (LIP - m.deep * 1.04)) / (m.deep * 0.56)).length()
			col = col.lerp(tongue, clampf((1.0 - lick) * 7.0, 0.0, 1.0))
			col = col.lerp(WHITE, clampf((float(m.teeth) - (top - p.y)) / _px.y + 0.5, 0.0, 1.0) * clampf((0.90 - absf(u)) * 14.0, 0.0, 1.0))
			_blend(px, py, col, inside)
	var upper: Array = []
	var lower: Array = []
	var w_up: Array = []
	var w_low: Array = []
	for i in 13:
		var u := -1.0 + i / 6.0
		var top: float = LIP + m.curl * u * u
		upper.append(Vector2(u * hw * 1.03, top + (0.0006 if absf(u) > 0.99 else 0.0)))
		lower.append(Vector2(u * hw, top - m.deep * pow(maxf(1.0 - pow(absf(u), m.n), 0.0), 1.0 / m.n)))
		w_up.append(0.0010 if absf(u) < 0.99 else 0.0004)
		w_low.append(0.0008 if absf(u) < 0.99 else 0.0004)
	_stroke(lower, w_low, outline, 0.95)
	_stroke(upper, w_up, outline)
	if lips > 0.0:
		_soft(Vector2(0.0, LIP - m.deep - 0.0030), Vector2(hw * 0.62, 0.0036), _skin.lerp(Color("d8605c"), 0.6), lips)
	_stroke([Vector2(-0.0050, LIP - m.deep - 0.0060), Vector2(0.0, LIP - m.deep - 0.0068), Vector2(0.0050, LIP - m.deep - 0.0060)], [0.0002, 0.0006, 0.0002], _line, 0.5)


## A line through `pts` in meters, as thick as twice `wide` at each. `up` moves its middle off the points, so that
## a lash line can lie on the eye it closes.
func _stroke(pts: Array, wide: Array, color: Color, alpha := 1.0, up := Vector2.ZERO) -> void:
	var line := PackedVector2Array()
	var half := PackedFloat32Array()
	var n := pts.size() - 1
	for i in n:
		for step in 8:
			var t := step / 8.0
			line.append((pts[i] as Vector2).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, n)], t) + up)
			half.append(lerpf(wide[i], wide[i + 1], t))
	line.append((pts[n] as Vector2) + up)
	half.append(wide[n])
	var low := line[0]
	var high := line[0]
	for p in line:
		low = low.min(p)
		high = high.max(p)
	var box := _box(low - Vector2(0.006, 0.006), high + Vector2(0.006, 0.006))
	var cover := PackedFloat32Array()
	cover.resize(box.size.x * box.size.y)
	for i in line.size() - 1:
		var a := line[i]
		var ab := line[i + 1] - a
		var reach := maxf(half[i], half[i + 1]) + 2.0 * _px.y
		var part := _box(a.min(line[i + 1]) - Vector2(reach, reach), a.max(line[i + 1]) + Vector2(reach, reach)).intersection(box)
		for py in range(part.position.y, part.end.y):
			for px in range(part.position.x, part.end.x):
				var p := _at(px, py)
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-12), 0.0, 1.0)
				var c := clampf((lerpf(half[i], half[i + 1], t) - p.distance_to(a + ab * t)) / _px.y + 0.5, 0.0, 1.0)
				var k := (py - box.position.y) * box.size.x + px - box.position.x
				cover[k] = maxf(cover[k], c)
	for k in cover.size():
		if cover[k] > 0.0:
			_blend(box.position.x + k % box.size.x, box.position.y + k / box.size.x, color, cover[k] * alpha)


## A patch of color that fades to nothing at its edge.
func _soft(c: Vector2, r: Vector2, color: Color, alpha: float) -> void:
	var box := _box(c - r, c + r)
	for py in range(box.position.y, box.end.y):
		for px in range(box.position.x, box.end.x):
			var d := ((_at(px, py) - c) / r).length()
			if d < 1.0:
				_blend(px, py, color, pow(1.0 - d, 1.6) * alpha)


## The pixels between two points of the head, the first under and left of the second.
func _box(low: Vector2, high: Vector2) -> Rect2i:
	var from := Vector2i(int((0.5 + low.x / HumanFace.SPAN.x) * WORK), int((1.0 - high.y / HumanFace.SPAN.y) * WORK))
	var to := Vector2i(int((0.5 + high.x / HumanFace.SPAN.x) * WORK) + 2, int((1.0 - low.y / HumanFace.SPAN.y) * WORK) + 2)
	return Rect2i(from, to - from).intersection(Rect2i(0, 0, WORK, WORK))


## The point of the head a pixel is at, in meters.
func _at(px: int, py: int) -> Vector2:
	return Vector2((px + 0.5) * _px.x - HumanFace.SPAN.x * 0.5, HumanFace.SPAN.y - (py + 0.5) * _px.y)


func _blend(x: int, y: int, color: Color, alpha: float) -> void:
	if alpha <= 0.001:
		return
	var dst := _img.get_pixel(x, y)
	var out := alpha + dst.a * (1.0 - alpha)
	_img.set_pixel(x, y, Color(
		(color.r * alpha + dst.r * dst.a * (1.0 - alpha)) / out,
		(color.g * alpha + dst.g * dst.a * (1.0 - alpha)) / out,
		(color.b * alpha + dst.b * dst.a * (1.0 - alpha)) / out, out))
