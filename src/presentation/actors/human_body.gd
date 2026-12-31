class_name HumanBody
extends RefCounted
## Bodies of people and what they wear, as forms drawn through cross-sections (MeshKit.form) and not as turned
## profiles: a chest is flat in front, a calf swells behind, a waist is not a hip made narrower. What makes one body
## differ from another is in the tables below; clothes are the same tables with ease added, so they fit whoever
## wears them.

const INK := Color("2b2430")
const CREAM := Color("f8edd6")
const WHITE := Color("fdfaf4")
const BRASS := Color("d9a650")
const NAVY := Color("2e3a52")
const VERMILION := Color("e2543b")
const V := Vector3.ZERO
const FLAT := Transform3D.IDENTITY

## Bare trunks from the seat to the base of the neck, in the space of the chest (its origin is the waist). Each row
## is a cross-section, see MeshKit.section(): height, half width, reach to the front, reach to the back, squareness.
## Masculine: shoulders wider than the hips, a flat chest, a waist that hardly narrows. Feminine: shoulders
## no wider than the hips, a bust, a waist drawn in and set higher. The lowest rows are the hips, and they are as
## wide as the thighs that start there (HumanModel.proportions, THIGH): make one wider and it shows as a step,
## and the thighs come through the hem of a coat.
const TRUNK := {
	"m": [
		[-0.062, 0.123, 0.076, 0.092, 2.2, 0.0, 0.004],
		[-0.030, 0.121, 0.076, 0.094, 2.25, 0.0, 0.002],
		[0.025, 0.107, 0.066, 0.080, 2.25, 0.0, -0.002],
		[0.090, 0.101, 0.064, 0.067, 2.3, 0.0, -0.005],
		[0.165, 0.110, 0.073, 0.073, 2.45, 0.0, -0.002],
		[0.240, 0.123, 0.082, 0.081, 2.55, 0.0, 0.002],
		[0.298, 0.127, 0.077, 0.083, 2.5, 0.0, 0.004],
		[0.336, 0.124, 0.066, 0.075, 2.4, 0.0, 0.005],
		[0.362, 0.109, 0.054, 0.065, 2.3, 0.0, 0.005],
		[0.386, 0.080, 0.042, 0.054, 2.2, 0.0, 0.004],
		[0.404, 0.054, 0.035, 0.044, 2.1, 0.0, 0.003],
		[0.418, 0.036, 0.029, 0.034, 2.0, 0.0, 0.003]],
	"f": [
		[-0.062, 0.135, 0.076, 0.100, 2.2, 0.0, 0.005],
		[-0.030, 0.133, 0.076, 0.101, 2.2, 0.0, 0.004],
		[0.025, 0.107, 0.062, 0.083, 2.15, 0.0, -0.003],
		[0.098, 0.081, 0.054, 0.060, 2.1, 0.0, -0.007],
		[0.165, 0.094, 0.072, 0.066, 2.2, 0.0, -0.003],
		[0.215, 0.103, 0.102, 0.071, 2.25, 0.0, 0.000],
		[0.256, 0.106, 0.096, 0.074, 2.3, 0.0, 0.002],
		[0.300, 0.107, 0.071, 0.072, 2.3, 0.0, 0.004],
		[0.336, 0.105, 0.058, 0.066, 2.3, 0.0, 0.004],
		[0.362, 0.090, 0.048, 0.057, 2.2, 0.0, 0.004],
		[0.386, 0.063, 0.037, 0.047, 2.1, 0.0, 0.003],
		[0.404, 0.043, 0.031, 0.039, 2.05, 0.0, 0.002],
		[0.418, 0.029, 0.025, 0.030, 2.0, 0.0, 0.003]],
}

## Limbs of the right side from their joint down: the outside is +X, the front -Z. Rows as in TRUNK, with where
## the middle of the section lies in x and z at the end. Matching radii across the elbow (-0.215 on UPPER vs 0.0 on
## FORE) keep bent bare or clothed arms seamless without a step.
const UPPER := [[-0.240, 0.028, 0.029, 0.029], [-0.215, 0.0315, 0.0325, 0.033], [-0.16, 0.034, 0.036, 0.036],
	[-0.10, 0.037, 0.039, 0.040], [-0.04, 0.039, 0.041, 0.042, 2.0, 0.001], [-0.008, 0.035, 0.037, 0.038, 2.0, -0.002],
	[0.010, 0.024, 0.026, 0.027, 2.0, -0.006]]
const FORE := [[-0.212, 0.0155, 0.020, 0.020], [-0.185, 0.0165, 0.0208, 0.0208], [-0.13, 0.0235, 0.025, 0.0255],
	[-0.065, 0.0305, 0.0295, 0.0315], [-0.01, 0.0315, 0.0305, 0.0325], [0.020, 0.0275, 0.0285, 0.030]]
## The palm, below FORE and in the same loft: thin and broad, it leaves the wrist without an edge.
const PALM := [[-0.2535, 0.0068, 0.0215, 0.0205, 2.3, 0.001], [-0.2465, 0.0094, 0.0250, 0.0238, 2.5, 0.001], [-0.2330, 0.0106, 0.0252, 0.0240, 2.4, 0.001],
	[-0.2180, 0.0120, 0.0230, 0.0214, 2.2], [-0.2040, 0.0142, 0.0204, 0.0198]]
const THIGH := {
	"m": [[-0.400, 0.031, 0.034, 0.030], [-0.372, 0.0372, 0.0408, 0.0375], [-0.345, 0.0385, 0.0425, 0.039], [-0.31, 0.0425, 0.045, 0.043],
		[-0.23, 0.0515, 0.057, 0.055, 2.0, 0.001, -0.002], [-0.135, 0.059, 0.065, 0.069, 2.0, 0.0, -0.001], [-0.055, 0.061, 0.065, 0.083, 2.0, -0.003, 0.003],
		[0.0, 0.061, 0.066, 0.081, 2.0, -0.004, 0.004], [0.032, 0.049, 0.054, 0.066, 2.0, -0.004, 0.003]],
	"f": [[-0.400, 0.028, 0.031, 0.028], [-0.372, 0.0338, 0.0370, 0.0342], [-0.345, 0.0350, 0.0385, 0.0355], [-0.31, 0.0395, 0.042, 0.040],
		[-0.23, 0.0505, 0.054, 0.055, 2.0, 0.001, -0.002], [-0.135, 0.0605, 0.063, 0.075, 2.0, 0.0, 0.0], [-0.055, 0.065, 0.065, 0.090, 2.0, -0.001, 0.005],
		[0.0, 0.065, 0.064, 0.087, 2.0, -0.002, 0.006], [0.032, 0.052, 0.052, 0.070, 2.0, -0.003, 0.004]],
}
## The calf is widest a third of the way down, higher outside than inside; the knee above it and the ankle are narrow.
const SHIN := [[-0.378, 0.0205, 0.0225, 0.0245], [-0.345, 0.0205, 0.0225, 0.0255], [-0.280, 0.0255, 0.0255, 0.033, 2.0, 0.0, 0.002],
	[-0.205, 0.0365, 0.0315, 0.049, 2.0, 0.001, 0.005], [-0.130, 0.0445, 0.0365, 0.059, 2.0, 0.002, 0.006],
	[-0.070, 0.0405, 0.0375, 0.051, 2.0, 0.001, 0.003], [-0.022, 0.0365, 0.0405, 0.040], [0.004, 0.0372, 0.0415, 0.038], [0.028, 0.031, 0.034, 0.031]]


static func trunk(body: String, build: String) -> Array:
	return TRUNK.f if body == "f" and build != "child" else TRUNK.m


## The outermost cloth of a trunk. Whatever is worn over it, a strap, a pack, a bag, asks it where the cloth is and
## lies there, so nothing floats and nothing sinks whoever wears it. Angles are those of MeshKit.loft_point(): 0 is
## the back, PI the front, positive on the side of +X.
class Outer:
	var surf: MeshKit.LoftSurf
	var body: Array = [] ## the bare trunk, for what hangs below the hem
	var lift := 0.0 ## from that surface to the face of the cloth
	var behind := NAN ## the same behind, where that is another cloth
	var bib := INF ## where a bib ends, above which there is only the shirt and the straps of the apron
	var ridge := 0.0 ## how much the thick edges of an open coat stand out in front: a strap goes over them
	var aside := 0.0 ## how far straps are moved out of the way of what is sewn on the chest
	var collar := 0.0 ## half the width of what stands round the neck, which a strap goes outside of
	var level: Array = [] ## its bands of color that go on round the sleeves, as [from, to, color]
	var sleeve: Outer ## the cloth the sleeves belong to, where that is not this one: the shirt under a vest

	## The cross-section at one height; below the hem, the hips in what they wear.
	func ring(y: float) -> PackedFloat32Array:
		var hem := surf.rows[0]
		if y >= hem[0] or body.is_empty():
			return surf.row_at(y)
		var r := HumanBody.row(body, y)
		for c: int in [1, 2, 3]:
			r[c] = maxf(r[c] + 0.012, lerpf(hem[c], r[c], clampf((hem[0] - y) / 0.05, 0.0, 1.0)))
		return r

	## The way the cloth faces at an angle and a height.
	func out(a: float, y: float) -> Vector3:
		var around := MeshKit.loft_point(ring(y), a + 0.06) - MeshKit.loft_point(ring(y), a - 0.06)
		var up := MeshKit.loft_point(ring(y + 0.004), a) - MeshKit.loft_point(ring(y - 0.004), a)
		var n := around.cross(up)
		return n.normalized() if n.length_squared() > 1e-12 else Vector3(sin(a), 0, cos(a))

	## A point `off` meters outside the cloth.
	func at(a: float, y: float, off := 0.0) -> Vector3:
		var face := lift if is_nan(behind) else lerpf(lift, behind, smoothstep(-0.25, 0.35, cos(a)))
		face = lerpf(face, 0.012, smoothstep(bib, bib + 0.05, y)) if bib < y else face
		face += ridge * (1.0 - smoothstep(0.55, 0.85, absf(wrapf(a - PI, -PI, PI))))
		return MeshKit.loft_point(ring(y), a) + out(a, y) * (face + off)

	## The angle at which the cloth is `x` from the middle, in front or behind.
	func angle(x: float, y: float, front: bool) -> float:
		var r := ring(y)
		var a := asin(pow(clampf(absf(x - r[5]) / maxf(r[1], 1e-5), 0.0, 1.0), r[4] * 0.5))
		return (1.0 if x >= r[5] else -1.0) * (PI - a if front else a)

	## How high a shoulder stands `x` from the middle.
	func crest(x: float) -> float:
		var low := 0.3
		var high: float = surf.rows[surf.rows.size() - 1][0]
		for i in 16:
			var mid := (low + high) * 0.5
			if ring(mid)[1] > absf(x):
				low = mid
			else:
				high = mid
		return low

	## How far the back stands out between two heights.
	func back(low: float, high: float) -> float:
		var most := 0.0
		for i in 9:
			var r := ring(lerpf(low, high, i / 8.0))
			most = maxf(most, r[6] + r[3])
		return most + lift

	## Half the width of the hips, or of anything else, at one height.
	func wide(y: float) -> float:
		return ring(y)[1] + lift

	## Where a shoulder strap may lie: outside the collar, inside the sleeve.
	func strap_x(half: float) -> float:
		return aside + maxf(wide(0.34) * 0.585, collar + half + 0.002)


## The cloth of a body that was not cut from these tables: its trunk with `ease` all round.
## A piece of cloth lying on another: a grid over `angles` and `heights` of `o`, off(i, j) meters above it.
static func _sheet(k: MeshKit, o: Outer, angles: Array, heights: Array, off: Callable, color: Color, tone := Callable()) -> void:
	var rows := heights.size()
	var columns := angles.size()
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var shades := PackedColorArray()
	for i in rows:
		for j in columns:
			pts.append(o.at(angles[j], heights[i], off.call(i, j)))
			shades.append(tone.call(i, j) if tone.is_valid() else color)
	for i in rows:
		for j in columns:
			var across := pts[i * columns + mini(j + 1, columns - 1)] - pts[i * columns + maxi(j - 1, 0)]
			var up := pts[mini(i + 1, rows - 1) * columns + j] - pts[maxi(i - 1, 0) * columns + j]
			var n := across.cross(up).normalized()
			nrm.append(n if n.dot(o.out(angles[j], heights[i])) >= 0.0 else -n)
	k.grid(pts, nrm, rows, columns, color, Transform3D.IDENTITY, shades)


## A patch sewn on `o`, `size` measured along the cloth and `deep` meters thick, with soft edges.
static func _patch(k: MeshKit, o: Outer, a: float, y: float, size: Vector2, deep: float, color: Color) -> void:
	const RISE := [0.0, 0.62, 0.92, 1.0, 1.0, 1.0, 0.92, 0.62, 0.0]
	var turn := (o.at(a + 0.02, y) - o.at(a - 0.02, y)).length() / 0.04 # meters a radian
	var angles := []
	var heights := []
	for t: float in [-1.0, -0.99, -0.95, -0.80, 0.0, 0.80, 0.95, 0.99, 1.0]:
		angles.append(a + t * size.x * 0.5 / turn)
		heights.append(y + t * size.y * 0.5)
	_sheet(k, o, angles, heights, func(i: int, j: int) -> float: return -0.001 + (deep + 0.001) * minf(RISE[i], RISE[j]), color,
		func(i: int, j: int) -> Color: return color.darkened(0.16 * (1.0 - minf(RISE[i], RISE[j]))))


## A pocket with its flap and button, sewn on the cloth `x` from the middle in front.
static func _flap_pocket(k: MeshKit, o: Outer, x: float, y: float, size: Vector2, color: Color, flap: Color, button: Color) -> void:
	var a := o.angle(x, y, true)
	var shut := size.y * 0.30
	var top_y := y + size.y * 0.5
	_patch(k, o, a, y, size, 0.0075, color)
	_patch(k, o, a, top_y - shut * 0.5 + 0.002, Vector2(size.x + 0.005, shut), 0.0110, flap)
	k.ball(o.at(a, top_y - shut * 0.62, 0.0112), Vector3(0.0042, 0.0042, 0.0026), button, Vector3.ZERO, 8)


static func plain(t: Array, ease: float) -> Outer:
	var o := Outer.new()
	o.body = t
	o.surf = MeshKit.LoftSurf.new()
	o.surf.rows = MeshKit.loft_rows(worn(t, -0.06, 0.416, ease), 2)
	o.collar = float(t[t.size() - 1][1]) + 0.03
	return o


## A strap from `from` up the front, over the shoulder and down the back to `to`, both [x, height]; it is `x_top`
## from the middle where it crosses the shoulder. Returns the points and the way each faces, see MeshKit.band().
static func over_shoulder(o: Outer, from: Vector2, x_top: float, to: Vector2, off: float, steps := 4) -> Array:
	var pts := PackedVector3Array()
	var faces := PackedVector3Array()
	var s := signf(x_top)
	var crest := o.crest(x_top)
	for front: bool in [true, false]:
		var end := from if front else to
		var low: Array = []
		for i in steps:
			var t := float(i) / steps
			low.append([lerpf(end.x, x_top, t), lerpf(end.y, crest - 0.03, t)])
		low.append_array([[x_top, crest - 0.03], [x_top, crest - 0.012], [x_top, crest - 0.004]])
		if not front:
			low.reverse()
		for given: Array in low:
			var a := o.angle(given[0], given[1], front)
			pts.append(o.at(a, given[1], off))
			faces.append(o.out(a, given[1]))
		if front:
			pts.append(o.at(s * PI * 0.5, crest, off))
			faces.append(o.out(s * PI * 0.5, crest))
	return [pts, faces]


# --- cutting cloth ---

## A table read at one height.
static func row(table: Array, y: float) -> PackedFloat32Array:
	var last := table.size() - 1
	if y <= table[0][0]:
		return MeshKit.section(table[0])
	for i in range(1, table.size()):
		if y <= table[i][0]:
			var a := MeshKit.section(table[i - 1])
			var b := MeshKit.section(table[i])
			var t := inverse_lerp(a[0], b[0], y)
			for c in 7:
				a[c] = lerpf(a[c], b[c], t)
			return a
	return MeshKit.section(table[last])


## A number, or a curve of [height, value] pairs, read at one height.
static func _value(curve: Variant, y: float) -> float:
	if not curve is Array:
		return curve
	var pairs: Array = curve
	if y <= pairs[0][0]:
		return pairs[0][1]
	for i in range(1, pairs.size()):
		if y <= pairs[i][0]:
			return lerpf(pairs[i - 1][1], pairs[i][1], inverse_lerp(pairs[i - 1][0], pairs[i][0], y))
	return pairs[pairs.size() - 1][1]


## The sections of something worn on a body between two heights: the body made `slim`, then grown by `ease` at the
## sides and by `deep` in front and behind (the same when not given). `cuts` are heights where a color changes.
static func worn(table: Array, low: float, high: float, ease: Variant = 0.0, deep: Variant = null, slim := 1.0, cuts: Array = []) -> Array:
	var heights: Array = [low, high]
	for given: Array in table:
		heights.append(given[0])
	heights.append_array(cuts)
	heights.sort()
	var out := []
	var before := -INF
	for y: float in heights:
		if y < low or y > high or y - before < 0.004 or (y != high and high - y < 0.004):
			continue
		before = y
		var r := row(table, y)
		var e := _value(ease, y)
		var d := e if deep == null else _value(deep, y)
		out.append([y, r[1] * slim + e, r[2] * slim + d, r[3] * slim + d, r[4], r[5], r[6]])
	return out


## Sections with both ends closed in a point, so far below the first and above the last.
static func closed(sections: Array, below := 0.004, above := 0.004) -> Array:
	var first: Array = sections[0]
	var last: Array = sections[sections.size() - 1]
	var out := [[first[0] - below, 0.0, 0.0, 0.0, _or(first, 4, 2.0), _or(first, 5, 0.0), _or(first, 6, 0.0)]]
	out.append_array(sections)
	out.append([last[0] + above, 0.0, 0.0, 0.0, _or(last, 4, 2.0), _or(last, 5, 0.0), _or(last, 6, 0.0)])
	return out


static func _or(given: Array, i: int, fallback: float) -> float:
	return given[i] if i < given.size() else fallback


## The color of what follows each section: `color`, but for the heights that `marks` ([from, to, color]) take.
static func tones(sections: Array, color: Color, marks: Array) -> Array:
	var out := []
	for i in sections.size() - 1:
		var y: float = (sections[i][0] + sections[i + 1][0]) * 0.5
		var tone := color
		for mark: Array in marks:
			if y >= mark[0] and y < mark[1]:
				tone = mark[2]
		out.append(tone)
	return out


static func _cuts(marks: Array) -> Array:
	var out := []
	for mark: Array in marks:
		out.append(mark[0])
		out.append(mark[1])
	return out


## How loose a garment hangs on a trunk: at the hem, round the waist, over the chest and on the shoulders.
static func _ease(hem: float, fit: Array) -> Array:
	return [[hem, fit[0]], [hem + 0.036, fit[1]], [0.10, fit[1]], [0.25, fit[2]], [0.345, fit[3]], [0.43, 0.005]]


## A garment closed all round, from its hem to the neck.
static func _garment(k: MeshKit, t: Array, color: Color, hem: float, top: float, fit: Array, marks: Array = [], segs := 26, straight := false) -> MeshKit.LoftSurf:
	var cut := worn(t, hem, top, _ease(hem, fit), null, 1.0, _cuts(marks))
	var s := closed(_hang(cut) if straight else cut)
	return k.form(s, color, FLAT, 2, tones(s, color, marks), segs)


## What a top is made of.
static func stuff_of(kind: String, pattern: int) -> float:
	match kind:
		"jacket":
			return MeshKit.COTTON if pattern == 3 else MeshKit.NYLON
		"blazer":
			return MeshKit.LEATHER if pattern == 3 else MeshKit.COTTON
		"hoodie":
			return MeshKit.KNIT
		"vest":
			return MeshKit.NYLON
	return MeshKit.COTTON


## The cotton shirt under something else.
static func _shirt(k: MeshKit, t: Array, skin: Color, color: Color, hem: float, top_: float, fit: Array) -> MeshKit.LoftSurf:
	var outer := k.stuff
	k.stuff = MeshKit.COTTON
	var shirt := _garment(k, t, color, hem, top_, fit, [_bared(skin)], 24)
	k.stuff = outer
	return shirt


## What has no band at its hem does not turn in under the hips: below their widest it hangs straight and opens
## a little, clear of the thighs when a leg stands out.
static func _hang(sections: Array) -> Array:
	var widest := -1
	for i in sections.size():
		if sections[i][0] <= 0.0 and (widest < 0 or sections[i][1] > sections[widest][1]):
			widest = i
	for i in maxi(widest, 0):
		var down: float = (sections[widest][0] - sections[i][0]) / maxf(sections[widest][0] - sections[0][0], 0.001)
		for c: int in [1, 2, 3]:
			sections[i][c] = maxf(sections[i][c], sections[widest][c]) + (0.008 if c == 1 else 0.004) * down
	return sections


## A garment open down the front: `spread` degrees of it each side of the back, at the hem and at the collar.
static func _coat(k: MeshKit, t: Array, color: Color, hem: float, top: float, fit: Array, marks: Array, spread: Variant, thick := 0.012, straight := false) -> MeshKit.LoftSurf:
	var s := worn(t, hem, top, _ease(hem, fit), null, 1.0, _cuts(marks))
	if straight:
		s = _hang(s)
	return k.shell(s, color, 0.0, spread, thick, 2, tones(s, color, marks), 24)


## Piping down both open edges of a coat.
static func _piping(k: MeshKit, coat: MeshKit.LoftSurf, tone: Color, radius := 0.0062) -> void:
	var last := coat.rows.size() - 1
	for s: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in range(0, last + 1, 2):
			var p := MeshKit.loft_point(coat.rows[i], s * MeshKit.reach_of(coat.rows[i], coat.spread, float(i) / last))
			line.append(p + Vector3(0, 0, -0.003))
			radii.append(radius)
		k.tube(line, radii, tone, 0.62, Vector3(s * 0.4, 0, -1).normalized(), 7, 2)


## Where a crew neck is cut, and how much lower it is in front than behind.
const NECK := 0.399
const DIP := 0.017


## Whose neck a shirt leaves bare: above this the cloth is skin, the slope of the shoulders into the neck.
static func _bared(skin: Color) -> Array:
	return [NECK, 9.0, skin]


## Bends the top of a shirt drawn since `from` down in front, and lays a ribbed collar round the cut. The neck itself
## comes out of the middle of it: nothing has to be painted over anything.
static func _neckline(k: MeshKit, shirt: MeshKit.LoftSurf, trim: Color, from: int) -> void:
	var sag := func(p: Vector3) -> Vector3:
		return p - Vector3(0, DIP * smoothstep(0.335, NECK, p.y) * clampf(-p.z / 0.03, 0.0, 1.0), 0)
	for i in range(from, k.verts.size()):
		k.verts[i] = sag.call(k.verts[i])
	const TURNS := 22
	var row := shirt.row_at(NECK)
	var line := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in TURNS + 1:
		line.append(sag.call(MeshKit.loft_point(row, TAU * i / TURNS)) + Vector3(0, 0.0015, 0))
		radii.append(0.0056)
	k.tube(line, radii, trim, 1.0, Vector3.UP, 7, 1)


## Collar standing round the neck, open in front as far as `spread` leaves it.
static func _stand(k: MeshKit, nk: float, tone: Color, spread: Variant, high := 0.440, stripe := Color.TRANSPARENT, lean := 0.0, low := 0.392) -> void:
	var bands := [tone, stripe] if stripe.a > 0.0 else []
	var rows := [[0.392, nk + 0.036, nk + 0.026, nk + 0.030, 2.2, 0.0, 0.006], [0.420, nk + 0.025, nk + 0.019, nk + 0.023, 2.1, 0.0, 0.008], [high, nk + 0.024, nk + 0.019, nk + 0.022, 2.0, 0.0, 0.008]]
	if stripe.a > 0.0:
		rows = [[0.392, nk + 0.036, nk + 0.026, nk + 0.030, 2.2, 0.0, 0.006], [0.420, nk + 0.025, nk + 0.019, nk + 0.023, 2.1, 0.0, 0.008], [0.430, nk + 0.0245, nk + 0.019, nk + 0.0225, 2.05, 0.0, 0.008], [high, nk + 0.024, nk + 0.019, nk + 0.022, 2.0, 0.0, 0.008]]
		bands = [tone, WHITE, tone]
	for r: Array in rows: # it leans away from the neck, more the higher
		for side in [1, 2, 3]:
			r[side] += lean * smoothstep(0.392, high, r[0])
	if low < 0.392: # down inside the coat, for one that is buttoned to the chin
		for r: Array in rows: # and outside the top of that coat
			r[2] += 0.011
		rows.insert(0, [low, nk + 0.044, nk + 0.036, nk + 0.036, 2.2, 0.0, 0.004])
	k.shell(rows, tone, 0.0, spread, 0.010, 2, bands, 18)


## Collar of an open coat: it stands round the neck and ends where the coat's own edges begin, so that one runs
## into the other instead of standing somewhere beside it.
static func _collar(k: MeshKit, nk: float, tone: Color, coat: MeshKit.LoftSurf, high := 0.440, stripe := Color.TRANSPARENT) -> void:
	var at := coat.edge(coat.rows[coat.rows.size() - 1][0])
	_stand(k, nk, tone, [[0.392, at + 0.002], [0.412, at + 0.012], [high, at + 0.030]], high, stripe, 0.009)


## Lapels of an open coat, turned back over its fronts from the open edge: `cut` rows are [height, width] from the
## collar down. Laid in short pieces so that they follow the chest, with a line along their free edge.
static func _lapels(k: MeshKit, coat: MeshKit.LoftSurf, cut: Array, tone: Color, line: Color, lift := 0.0085) -> void:
	for s: float in [-1.0, 1.0]:
		var rim := PackedVector2Array()
		for i in cut.size():
			var from := coat.edge(cut[i][0])
			rim.append(Vector2(s * (from + cut[i][1]), cut[i][0]))
			if i == cut.size() - 1:
				break
			var steps := ceili((cut[i][0] - cut[i + 1][0]) / 0.022) # a longer piece would sink into the chest
			for n in steps:
				var y := Vector2(lerpf(cut[i][0], cut[i + 1][0], float(n) / steps), lerpf(cut[i][0], cut[i + 1][0], (n + 1.0) / steps))
				var wide := Vector2(lerpf(cut[i][1], cut[i + 1][1], float(n) / steps), lerpf(cut[i][1], cut[i + 1][1], (n + 1.0) / steps))
				var across := ceili(maxf(wide.x, wide.y) / 0.026)
				for m in across:
					var a := lerpf(-0.003, wide.x, float(m) / across)
					var b := lerpf(-0.003, wide.x, (m + 1.0) / across)
					var c := lerpf(-0.003, maxf(wide.y, 0.002), (m + 1.0) / across)
					var d := lerpf(-0.003, maxf(wide.y, 0.002), float(m) / across)
					var piece: PackedVector2Array = [Vector2(coat.edge(y.x) + a, y.x), Vector2(coat.edge(y.x) + b, y.x), Vector2(coat.edge(y.y) + c, y.y), Vector2(coat.edge(y.y) + d, y.y)]
					k.decal(coat, piece if s > 0.0 else MeshKit.flip(piece), tone, lift)
		k.stroke(coat, rim, 0.0036, line, lift + 0.001, 0.8)


## A hood thrown back: its soft cowl wraps the collar, open at the throat, and drapes in a tapered cloth fold
## down between the shoulder blades (no round balls).
static func _hood(k: MeshKit, t: Array, color: Color, nk: float, ease: float, bag_ := true) -> void:
	k.shell([[0.380, nk + 0.052, nk + 0.035, nk + 0.052, 2.2, 0.0, 0.011], [0.412, nk + 0.049, nk + 0.031, nk + 0.060, 2.1, 0.0, 0.013],
			[0.442, nk + 0.037, nk + 0.021, nk + 0.050, 2.0, 0.0, 0.015]], color, 0.0, Vector2(156, 122), 0.020, 3, [], 20)
	if not bag_:
		return
	var b28 := row(t, 0.28)[3] + ease
	var b34 := row(t, 0.34)[3] + ease
	var b39 := row(t, 0.39)[3] + ease
	var bag := closed([
		[0.258, 0.034, 0.010, 0.018, 2.1, 0.0, b28 + 0.010],
		[0.305, 0.072, 0.014, 0.028, 2.2, 0.0, b34 + 0.012],
		[0.356, 0.096, 0.016, 0.034, 2.3, 0.0, b34 + 0.014],
		[0.398, 0.088, 0.016, 0.032, 2.2, 0.0, b39 + 0.015],
		[0.424, 0.064, 0.013, 0.020, 2.0, 0.0, b39 + 0.011],
	], 0.008, 0.006)
	var drape := k.form(bag, color, FLAT, 2, [], 18)
	HumanParts._seam(k, drape, [Vector2(0.0, 0.415), Vector2(0.0, 0.342), Vector2(0.0, 0.268)], color, 1.0, 0.0025)


## Where something hangs on that cloth at an angle and a height: its +Z is away from the body, its X along it.
static func hung(o: Outer, a: float, y: float, off := 0.0) -> Transform3D:
	var n := o.out(a, y)
	return MeshKit.at(o.at(a, y, off), Vector3(0, rad_to_deg(atan2(n.x, n.z)), 0))


## A belt outside what is worn, with what hangs from it: "pouch" is a courier's hip pouch, "tools" a belt with a
## holster on each side and two pouches behind. All of it lies on the belt, and in front of the hip or behind it:
## beside the hip is where the hands hang.
static func belt(k: MeshKit, t: Array, kind: String, accent: Color, girth: float, high := -0.02) -> void:
	var hide := Color("2d3347") if kind == "pouch" else Color("5c4433")
	var cloth := k.stuff
	k.stuff = MeshKit.HARD
	k.form(closed(worn(t, high - 0.024, high, girth)), hide, FLAT, 1, [], 26)
	var o := plain(t, girth)
	var y := high - 0.012
	var held := k.base
	k.base = held * hung(o, PI, y)
	if kind == "pouch":
		var pouch_col := accent.darkened(0.24) if accent.get_luminance() > 0.5 else accent
		k.rbox(Vector3(0, 0, 0.003), Vector3(0.026, 0.024, 0.009), 0.003, Color("cfd6e2"))
		k.base = held * hung(o, -(PI - 0.92), y)
		k.rbox(Vector3(0, -0.028, 0.028), Vector3(0.092, 0.080, 0.050), 0.016, pouch_col, V, Vector2(0.92, 0.92))
		k.rbox(Vector3(0, -0.003, 0.030), Vector3(0.096, 0.032, 0.054), 0.012, pouch_col.darkened(0.18))
		k.rbox(Vector3(0, -0.020, 0.057), Vector3(0.022, 0.018, 0.008), 0.003, Color("d4dbe6"))
	else:
		k.rbox(Vector3(0, 0, 0.003), Vector3(0.032, 0.030, 0.010), 0.004, BRASS)
		for s: float in [-1.0, 1.0]:
			k.base = held * hung(o, s * (PI - 1.02), y)
			k.rbox(Vector3(0, -0.042, 0.023), Vector3(0.072, 0.092, 0.042), 0.012, hide.lightened(0.12))
			k.rbox(Vector3(0, -0.011, 0.025), Vector3(0.076, 0.028, 0.046), 0.010, hide.darkened(0.15))
			if s > 0.0: # two handles stand out of the right one
				k.tube([Vector3(-0.014, -0.012, 0.024), Vector3(-0.016, 0.038, 0.022)], [0.0052, 0.0052], Color("98a5b2"), 1.0, Vector3.BACK, 6, 1)
				k.tube([Vector3(0.014, -0.012, 0.024), Vector3(0.016, 0.032, 0.022)], [0.0070, 0.0075], Color("c96a2b"), 1.0, Vector3.BACK, 7, 1)
			k.base = held * hung(o, s * 0.52, y)
			k.rbox(Vector3(0, -0.022, 0.017), Vector3(0.054, 0.058, 0.032), 0.010, hide.lightened(0.08))
			k.rbox(Vector3(0, -0.003, 0.018), Vector3(0.056, 0.020, 0.034), 0.008, hide.darkened(0.14))
	k.base = held
	k.stuff = cloth


# --- tops ---

## Where jackets and the like end over a skirt: just above its waist, the band of skirt().
const OVER_SKIRT := 0.029


## Presses what was made between two vertices flat to the waist: the bib of an apron, under the band that ties it.
static func tuck_flat(k: MeshKit, first: int, end: int, t: Array) -> void:
	for i in range(first, end):
		var v := k.verts[i]
		var near := 1.0 - smoothstep(0.045, 0.085, v.y)
		if near <= 0.0:
			continue
		var r := row(t, maxf(v.y, 0.0))
		var from := Vector2(v.x - r[5], v.z - r[6])
		var reach := Vector2(r[1], r[3] if from.y > 0.0 else r[2]) + Vector2.ONE * 0.006
		var out := pow(pow(absf(from.x) / reach.x, r[4]) + pow(absf(from.y) / reach.y, r[4]), 1.0 / r[4])
		if out > 1.0:
			from *= lerpf(1.0, 1.0 / out, near)
			k.verts[i] = Vector3(r[5] + from.x, v.y, r[6] + from.y)


## Shirts go into the skirt: whatever was made since vertex `first` lies closer to the trunk `t` as it comes down to
## the waist, a shirt inside skirt() and a jacket still outside it.
static func _tuck(k: MeshKit, first: int, t: Array) -> void:
	for i in range(first, k.verts.size()):
		var v := k.verts[i]
		var near := 1.0 - smoothstep(0.062, 0.115, v.y)
		if near <= 0.0:
			continue
		var r := row(t, v.y)
		var from := Vector2(v.x - r[5], v.z - r[6])
		var reach := Vector2(r[1], r[3] if from.y > 0.0 else r[2])
		var out := pow(pow(absf(from.x) / reach.x, r[4]) + pow(absf(from.y) / reach.y, r[4]), 1.0 / r[4])
		var size := (reach.x + reach.y) * 0.5
		var ease_ := (out - 1.0) * size
		if ease_ <= 0.0:
			continue
		var fit := (1.0 + ease_ * lerpf(1.0, lerpf(0.45, 0.95, smoothstep(0.0155, 0.0195, ease_)), near) / size) / out
		k.verts[i] = Vector3(r[5] + from.x * fit, v.y, r[6] + from.y * fit)


## A pleated skirt cut on the trunk it is worn over: a band at the waist, smooth over the hips, and pleats that open
## towards the hem. It bends with whoever wears it (HumanModel._hang_skirt): the band goes with the chest (bone 5), as
## the shirt in it does, the hips are bone 0, and below them each vertex belongs to the right thigh (1) or the left one
## (2), and near the hem to the same thighs again (3, 4), where the cloth lies down on a lap. `size`:
## HumanModel.proportions.
static func skirt(k: MeshKit, color: Color, body: String, build: String, size: Dictionary, apron := Color.TRANSPARENT) -> void:
	const PLEATS := 26
	const STEPS := [0.0, 0.34, 0.68, 0.92] # across a pleat, which rises slowly and falls at once
	const RISE := [0.0, 0.42, 0.86, 1.0]
	const HIP := -0.062
	const HEM := -0.225
	const EASES := [[HIP, 0.021], [-0.03, 0.0145], [0.010, 0.0100], [0.0315, 0.0095], [0.0320, 0.0118], [0.056, 0.0105]]
	var t := trunk(body, build)
	var broad := row(t, HIP)
	var heights := [HEM, -0.2135, -0.2130, -0.2030, -0.2025, -0.170, -0.130, -0.092, HIP, -0.03, 0.010, 0.0315, 0.0320, 0.056, 0.0565]
	for inside in (2 if color.a > 0.0 else 0): # an apron over trousers hangs in the same way, with nothing under it
		var pts := PackedVector3Array()
		var tones_ := PackedColorArray()
		var columns := PLEATS * 4 + 1
		for i in heights.size():
			var y: float = heights[i]
			var flare := clampf((HIP - y) / (HIP - HEM), 0.0, 1.0)
			var r: Array = (broad if y < HIP else row(t, y)).duplicate()
			var e := _value(EASES, maxf(y, HIP)) - (0.010 if i == heights.size() - 1 else 0.0)
			var section := MeshKit.section([y, r[1] + e + flare * 0.026, r[2] + e + flare * 0.044, r[3] + e + flare * 0.032, r[4], r[5], r[6]])
			var open := smoothstep(0.024, HEM, y) * 0.0125
			var tone := color
			if y >= 0.0320:
				tone = color.darkened(0.12)
			elif y <= -0.2030 and y >= -0.2130:
				tone = WHITE
			for j in columns:
				var step := j % 4
				var a: float = TAU * (floorf(j / 4.0) + STEPS[step]) / PLEATS
				var p := MeshKit.loft_point(section, a)
				var away := Vector3(p.x - r[5], 0.0, p.z - r[6]).normalized()
				pts.append(p + away * (open * (RISE[step] - 0.5) - 0.005 * inside))
				var groove := 0.30 * smoothstep(0.0, 0.010, open) if step == 0 else 0.0
				tones_.append(tone.darkened(0.45) if inside == 1 else tone.darkened(groove))
		var nrm := MeshKit._sheet_normals(pts, heights.size(), columns, true)
		if inside == 1:
			for i in nrm.size():
				nrm[i] = -nrm[i]
		k.grid(pts, nrm, heights.size(), columns, color, Transform3D.IDENTITY, tones_)
	if apron.a > 0.0: # it lies on the skirt and goes with it, tied over the end of the bib
		k.form(closed(worn(t, 0.030, 0.064, 0.022)), apron.darkened(0.22), Transform3D.IDENTITY, 1, [], 28)
		var o := Outer.new()
		var sections := []
		var longer: Array = [] if color.a > 0.0 else [-0.262, -0.240]
		var down: Array = longer + [-0.212, -0.196, -0.170, -0.130, -0.092, HIP, -0.03, 0.010, 0.050]
		for y: float in down:
			var flare := clampf((HIP - y) / (HIP - HEM), 0.0, 1.25)
			var r: Array = broad if y < HIP else row(t, y)
			var e := _value(EASES, maxf(y, HIP)) + 0.006 + 0.006 * smoothstep(0.024, HEM, y)
			sections.append([y, r[1] + e + flare * 0.026, r[2] + e + flare * 0.044, r[3] + e + flare * 0.032, r[4], r[5], r[6]])
		o.surf = MeshKit.LoftSurf.new()
		o.surf.rows = MeshKit.loft_rows(sections, 2)
		var around := []
		for i in 25:
			around.append(PI + (i - 12) * 0.105)
		var dark := apron.darkened(0.20)
		_sheet(k, o, around, down, func(_i: int, _j: int) -> float: return 0.0, apron, func(i: int, _j: int) -> Color: return dark if i == 0 else apron)
		var first := k.verts.size()
		_sheet(k, o, around, down, func(_i: int, _j: int) -> float: return -0.002, dark)
		for i in range(first, k.norms.size()): # the other face of it
			k.norms[i] = -k.norms[i]
		for tri in range(k.idx.size() - (down.size() - 1) * (around.size() - 1) * 6, k.idx.size(), 3):
			var swap := k.idx[tri + 1]
			k.idx[tri + 1] = k.idx[tri + 2]
			k.idx[tri + 2] = swap
		for s: float in [-1.0, 1.0]:
			_patch(k, o, o.angle(s * 0.066, -0.105, true), -0.105, Vector2(0.066, 0.062), 0.004, apron.darkened(0.10))
			_patch(k, o, o.angle(s * 0.066, -0.077, true), -0.077, Vector2(0.069, 0.010), 0.006, dark)
	HumanParts._figure(k, build)
	for i in k.verts.size():
		var p := k.verts[i]
		var leg := smoothstep(0.004, -0.085, p.y)
		var right := smoothstep(-0.075, 0.075, p.x)
		var chest := smoothstep(-0.026, 0.020, p.y)
		var low := smoothstep(-0.085, -0.20, p.y)
		if low > 0.0:
			k.bones.append_array([1, 2, 3, 4])
			k.weights.append_array([(1.0 - low) * right, (1.0 - low) * (1.0 - right), low * right, low * (1.0 - right)])
		else:
			k.bones.append_array([0, 1, 2, 5])
			k.weights.append_array([1.0 - leg - chest, leg * right, leg * (1.0 - right), chest])
		k.verts[i] = p * (size.pelvis as Vector3).lerp(size.trunk, smoothstep(-0.03, 0.03, p.y))


## What is worn on the trunk. "jacket", "tshirt", "blazer", "hoodie", "vest", and a buttoned uniform for anything
## else. `options`: "hood" for a hood on a jacket, "crop" to end a jacket at the waist, "trim" for the color of a
## jacket's shoulders, "belt" for what is worn round the hips, see belt().
static func top(k: MeshKit, kind: String, color: Color, skin: Color, accent: Color, pattern: int, tucked: bool,
		body: String, build: String, options: Dictionary) -> Outer:
	var first := k.verts.size()
	var up := 0.058 if tucked else 0.0 # pockets stay above a hem that ends at the skirt
	var t := trunk(body, build)
	var o := Outer.new()
	o.body = t
	var packed: bool = options.get("accessory", "") == "backpack" # a hood lies flat under a pack
	var dark := color.darkened(0.22)
	var light := color.lerp(CREAM, 0.75)
	var yoke := NAVY if color.get_luminance() > 0.2 else color.darkened(0.35)
	var short: bool = tucked or options.get("crop", false)
	var hood: bool = options.get("hood", false)
	var trim := Color(String(options.get("trim", "fdfaf4")))
	var nk: float = t[t.size() - 1][1]
	o.collar = nk + (0.046 if hood or kind == "hoodie" else (0.012 if kind == "tshirt" else 0.037))
	k.stuff = stuff_of(kind, pattern)
	match kind:
		"jacket":
			if pattern == 4: # zipped hooded techwear windbreaker with watertight V-chevron yoke & dark inner tee (Pipo)
				var inner := Color("1f232b")
				var sewn := k.verts.size()
				var tee := _shirt(k, t, skin, inner, -0.02 if short else -0.045, 0.415, [0.010, 0.010, 0.003, 0.003])
				_neckline(k, tee, inner.darkened(0.25), sewn)
				var hem := OVER_SKIRT if tucked else (-0.004 if short else -0.084)
				var rib := Color("1e222a")
				var anorak_start := k.verts.size()
				var from := k.idx.size()
				var anorak := _garment(k, t, color, hem, 0.408, [0.015, 0.030, 0.020, 0.013],
					[[-9.0, hem + 0.034, rib], [0.286, 9.0, trim]], 32)
				# Bend the y=0.286 yoke seam downward toward x=0 on both chest and back for a crisp watertight V-chevron.
				for vi in range(anorak_start, k.verts.size()):
					var vp := k.verts[vi]
					var band_w := exp(-pow((vp.y - 0.286) / 0.068, 2.0))
					var center_w := 1.0 - clampf(absf(vp.x) / 0.145, 0.0, 1.0)
					var was := anorak.row_at(vp.y)
					if minf(was[1], minf(was[2], was[3])) < 0.0001: # it closes at both ends in a row of no width
						continue
					vp.y -= 0.088 * center_w * band_w
					var now := anorak.row_at(vp.y)
					vp.x *= now[1] / was[1]
					vp.z *= (now[2] / was[2]) if vp.z < 0.0 else (now[3] / was[3])
					k.verts[vi] = vp
				k.dye(from, [Plane(0, 0, 1, 0), Plane(Vector3(1.0, -0.10, 0.0), 0.0), Plane(Vector3(-1.0, -0.10, 0.0), 0.0)], trim, color)
				k.decal(anorak, [Vector2(-0.044, 0.408), Vector2(0.044, 0.408), Vector2(0.0, 0.300)], inner, 0.0038)
				for side_z: float in [-1.0, 1.0]:
					k.stroke(anorak, [Vector2(-0.142, 0.284), Vector2(-0.068, 0.240), Vector2(0.0, 0.198), Vector2(0.068, 0.240), Vector2(0.142, 0.284)], 0.0048, rib.darkened(0.32), 0.0036, 0.8, side_z)
				k.stroke(anorak, [Vector2(0, 0.300), Vector2(0, 0.16), Vector2(0, hem + 0.008)], 0.0105, color.darkened(0.30), 0.0036, 0.6)
				k.stroke(anorak, [Vector2(0, 0.300), Vector2(0, 0.16), Vector2(0, hem + 0.008)], 0.0046, Color("aeb8bf"), 0.0052, 1.0)
				k.ball(anorak.point(Vector2(0, 0.290), -1.0) + Vector3(0, 0, -0.007), Vector3(0.0045, 0.011, 0.004), Color("c9d2d8"), V, 8)
				for s: float in [-1.0, 1.0]:
					k.stroke(anorak, [Vector2(s * 0.064, 0.085 + up), Vector2(s * 0.104, 0.018 + up)], 0.010, color.darkened(0.34), 0.0036, 1.0)
					var d_from := anorak.point(Vector2(s * 0.032, 0.388), -1.0) + Vector3(0, 0, -0.006)
					var d_to := anorak.point(Vector2(s * 0.036, 0.292), -1.0) + Vector3(0, 0, -0.008)
					k.tube([d_from, d_from.lerp(d_to, 0.5) + Vector3(0, 0, -0.003), d_to], [0.0034, 0.0034, 0.0034], Color("dfe5e8"), 1.0, Vector3.BACK, 6, 2)
				o.surf = anorak
				o.level = [[0.264, 9.0, trim]] # where the chevron reaches the armhole
				if hood:
					_hood(k, t, color, nk, 0.016, not packed)
				else:
					_stand(k, nk, rib, Vector2(162, 150), 0.446)
			elif pattern == 3: # open cropped white-body & pastel-sleeve varsity bomber over white tee (Rin)
				var sewn := k.verts.size()
				var tee := _shirt(k, t, skin, WHITE, 0.002 if short else -0.056, 0.414, [0.012, 0.012, 0.004, 0.004])
				_neckline(k, tee, Color("d8dce8"), sewn)
				var hem := 0.032 if short else -0.068
				var spread := Vector2(149, 145)
				var body_white := Color("f6f5f9")
				var from := k.idx.size()
				var coat := _coat(k, t, body_white, hem, 0.410, [0.018, 0.024, 0.017, 0.012],
					[[-9.0, hem + 0.022, color], [hem + 0.022, hem + 0.030, WHITE], [hem + 0.030, hem + 0.036, color]], spread)
				# The sleeves run up to the collar, and in front the white is only a yoke.
				k.dye(from, [Plane(0, 0, 1, 0), Plane(0, 1, 0, 0.232)], body_white, color)
				for s: float in [-1.0, 1.0]:
					var seam := Vector3(s * 0.165, 0.050, 0.0).normalized()
					k.dye(from, [Plane(-seam, -seam.dot(Vector3(s * 0.068, 0.400, 0.0)))], body_white, color)
				_piping(k, coat, color, 0.0065)
				# Cute round lavender emblem on left chest.
				k.decal(coat, MeshKit.oval(Vector2(-0.088, 0.268), 0.013, 0.013, 0, 14), trim, 0.0080)
				k.decal(coat, MeshKit.oval(Vector2(-0.088, 0.268), 0.0065, 0.0055, 15, 10), WHITE, 0.0088)
				o.surf = coat
				o.lift = 0.006
				_collar(k, nk, color, coat, 0.438, WHITE)
			elif pattern == 2: # zipped to the chin: a track top
				var hem := OVER_SKIRT if tucked else (-0.004 if short else -0.082)
				var track := _garment(k, t, color, hem, 0.418, [0.012, 0.026, 0.016, 0.011], [[-9.0, hem + 0.032, yoke], [0.3, 9.0, trim]])
				k.stroke(track, [Vector2(0, 0.412), Vector2(0, 0.2), Vector2(0, hem + 0.006)], 0.0075, color.darkened(0.34), 0.0034, 1.0)
				k.ball(track.point(Vector2(0, 0.388), -1.0) + Vector3(0, 0, -0.006), Vector3(0.006, 0.012, 0.005), BRASS, V, 8)
				for s: float in [-1.0, 1.0]:
					k.stroke(track, [Vector2(s * 0.052, 0.1 + up), Vector2(s * 0.09, 0.036 + up)], 0.012, yoke, 0.0034, 1.0)
					k.stroke(track, [Vector2(s * 0.046, 0.097 + up), Vector2(s * 0.084, 0.033 + up)], 0.005, WHITE, 0.0042, 1.0)
					k.stroke(track, [Vector2(0, 0.299), Vector2(s * 0.13, 0.3)], 0.0055, yoke, 0.0030, 1.0)
				o.surf = track
				o.level = [[0.297, 0.303, yoke], [0.303, 9.0, trim]]
				if hood:
					_hood(k, t, color, nk, 0.012, not packed)
				else:
					_stand(k, nk, yoke, Vector2(176, 172), 0.446)
			else: # open varsity windbreaker over a crisp white crew-neck tee (Player & townspeople)
				var varsity_col := Color("cf2d28") if color.to_html(false) == "e2543b" else color
				var sewn := k.verts.size()
				var tee := _shirt(k, t, skin, WHITE, -0.016 if short else -0.054, 0.414, [0.013, 0.013, 0.004, 0.004])
				_neckline(k, tee, Color("cfd6e2"), sewn)
				var hem := OVER_SKIRT if tucked else (-0.002 if short else -0.082)
				var spread := Vector2(152, 144)
				var cap_dark := Color("262c48")
				var rib_navy := Color("23304a")
				var from := k.idx.size()
				var coat := _coat(k, t, varsity_col, hem, 0.410, [0.019, 0.028, 0.019, 0.013],
					[[-9.0, hem + 0.018, rib_navy], [hem + 0.018, hem + 0.027, WHITE], [hem + 0.027, hem + 0.038, rib_navy],
					[0.246, 9.0, cap_dark]], spread)
				o.level = [[0.246, 9.0, trim]] # the sleeves are white where the body is dark
				o.surf = coat
				for s: float in [-1.0, 1.0]: # and so is what a raised arm uncovers inside the armhole
					k.dye(from, _armhole(o, s, Vector2.ONE), cap_dark, trim)
				_piping(k, coat, WHITE, 0.0056)
				for s: float in [-1.0, 1.0]:
					k.stroke(coat, [Vector2(s * 0.074, 0.072 + up), Vector2(s * 0.112, 0.012 + up)], 0.011, varsity_col.darkened(0.32), 0.0085, 1.0)
					k.stroke(coat, [Vector2(s * 0.069, 0.07 + up), Vector2(s * 0.107, 0.01 + up)], 0.005, WHITE, 0.0095, 1.0)
				if pattern == 1: # three bars across the back
					for i in 3:
						k.stroke(coat, [Vector2(-0.056 + i * 0.042, 0.135), Vector2(-0.038 + i * 0.042, 0.195 + i * 0.01)], 0.016, accent if i == 1 else WHITE, 0.0070, 0.9, 1.0)
				o.surf = coat
				o.lift = 0.006
				if hood:
					_hood(k, t, varsity_col, nk, 0.015, not packed)
				else:
					_collar(k, nk, varsity_col, coat, 0.440, WHITE)
		"tshirt":
			var hem := 0.014 if short else -0.084 # inside the waist of a skirt, above where the hips open
			var cloth := CREAM if pattern == 3 else color
			var marks := []
			if pattern == 1:
				for i in 7:
					marks.append([hem + 0.03 + i * 0.066, hem + 0.063 + i * 0.066, light])
				o.level = marks.duplicate()
			elif pattern == 3:
				marks = [[0.3, NECK, color]]
			marks.append(_bared(skin))
			var sewn := k.verts.size()
			var tee := _garment(k, t, cloth, hem, 0.415, [0.002, 0.012, 0.01, 0.006] if short else [0.02, 0.022, 0.01, 0.006], marks, 26, not short)
			_neckline(k, tee, (color if pattern == 3 else cloth).darkened(0.3), sewn)
			o.surf = tee
			if pattern == 0: # crisp chest pocket with topstitching on solid tees
				var in_ := 0.016 if packed else 0.0 # clear of the strap
				var pkt: PackedVector2Array = [Vector2(-0.082 + in_, 0.270), Vector2(-0.044 + in_, 0.270), Vector2(-0.046 + in_, 0.228), Vector2(-0.063 + in_, 0.220), Vector2(-0.080 + in_, 0.228)]
				k.decal(tee, pkt, cloth.darkened(0.08), 0.0028)
				k.stroke(tee, [pkt[0] - Vector2(0, 0.002), pkt[1] - Vector2(0, 0.002)], 0.0042, cloth.darkened(0.32), 0.0038, 0.9)
				k.stroke(tee, [pkt[0], pkt[4], pkt[3], pkt[2], pkt[1]], 0.0026, cloth.darkened(0.28), 0.0036, 0.85)
			elif pattern == 2: # a sun over two waves
				k.decal(tee, MeshKit.oval(Vector2(0, 0.238), 0.034, 0.034), accent, 0.003)
				for i in 2:
					k.stroke(tee, [Vector2(-0.054, 0.21 - i * 0.02), Vector2(-0.028, 0.221 - i * 0.02), Vector2(0.0, 0.208 - i * 0.02), Vector2(0.028, 0.221 - i * 0.02), Vector2(0.054, 0.21 - i * 0.02)], 0.0085, light, 0.0048, 0.4)
			elif pattern == 3: # colorblock chest stripe accent
				k.stroke(tee, [Vector2(-0.118, 0.296), Vector2(0.0, 0.292), Vector2(0.118, 0.296)], 0.006, accent, 0.0036, 0.95)
			for side: float in [-1.0, 1.0]:
				if not short:
					HumanParts._seam(k, tee, [Vector2(-0.126, hem + 0.02), Vector2(0.0, hem + 0.017), Vector2(0.126, hem + 0.02)], cloth, side)
					HumanParts._seam(k, tee, [Vector2(-0.126, hem + 0.011), Vector2(0.0, hem + 0.008), Vector2(0.126, hem + 0.011)], cloth, side)
		"blazer":
			if pattern == 3: # cropped biker/denim jacket over fitted matte crew-neck tee (Luna)
				var sewn := k.verts.size()
				var tee := _shirt(k, t, skin, accent, -0.008 if short else -0.048, 0.413, [0.009, 0.009, 0.004, 0.004])
				_neckline(k, tee, accent.darkened(0.28), sewn)
				var hem := 0.046 if short else -0.08
				var steel := Color("c3c9d6")
				var thread := color.lightened(0.20)
				# Open all the way down, and its two fronts as far apart as the tee is wide at the neck.
				var coat := _coat(k, t, color, hem, 0.408, [0.019, 0.020, 0.016, 0.012],
					[[hem, hem + 0.024, color.darkened(0.14)]], [[hem, 0.036], [0.16, 0.042], [0.27, 0.045], [0.36, 0.042], [0.408, 0.038]], 0.012)
				# Wide notched lapels turned back from those edges, and a collar that runs into them.
				_lapels(k, coat, [[0.402, 0.022], [0.378, 0.044], [0.358, 0.054], [0.348, 0.028], [0.338, 0.040], [0.318, 0.060], [0.262, 0.038],
					[0.195, 0.018], [0.130, 0.006], [0.105, 0.002]], color.lightened(0.07), color.darkened(0.42))
				for s: float in [-1.0, 1.0]:
					for stud: Array in [[0.362, 0.038], [0.318, 0.044], [0.300, 0.034]]: # a snap at each point
						k.ball(coat.point(Vector2(s * (coat.edge(stud[0]) + float(stud[1])), stud[0]), -1.0) + Vector3(0, 0, -0.0105), Vector3(0.0046, 0.0046, 0.0035), Color("e4e9f1"), V, 8)
					# A slanted zip over each pocket, with its pull, and the seams down the back.
					k.stroke(coat, [Vector2(s * 0.074, 0.118), Vector2(s * 0.096, 0.168)], 0.0062, color.darkened(0.42), 0.0082, 1.0)
					k.stroke(coat, [Vector2(s * 0.074, 0.118), Vector2(s * 0.096, 0.168)], 0.0030, steel, 0.0094, 1.0)
					k.ball(coat.point(Vector2(s * 0.074, 0.114), -1.0) + Vector3(0, 0, -0.0095), Vector3(0.0036, 0.0058, 0.0028), steel, V, 8)
					k.stroke(coat, [Vector2(s * 0.058, 0.318), Vector2(s * 0.050, 0.18), Vector2(s * 0.044, hem + 0.026)], 0.0028, thread, 0.0085, 0.8, 1.0)
					k.ball(coat.point(Vector2(s * 0.074, hem + 0.012), 1.0) + Vector3(0, 0, 0.0085), Vector3(0.0050, 0.0050, 0.0032), Color("9a8f7c"), V, 8)
				k.stroke(coat, [Vector2(-0.112, 0.328), Vector2(0.0, 0.320), Vector2(0.112, 0.328)], 0.0030, thread, 0.0088, 0.8, 1.0)
				o.surf = coat
				o.lift = 0.006
				_collar(k, nk, color.lightened(0.09), coat, 0.432)
			else:
				var knitted := accent if pattern == 2 else accent.lerp(CREAM, 0.35)
				var plain_ := WHITE if pattern == 0 else knitted # closed to the throat, so no skin shows
				var shirt := _shirt(k, t, plain_, plain_, -0.02 if short else -0.058, 0.416, [0.012, 0.012, 0.003, 0.003])
				if pattern == 0:
					k.decal(shirt, [Vector2(-0.03, 0.416), Vector2(0.03, 0.416), Vector2(0.0, 0.376)], skin, 0.0034)
					k.stroke(shirt, [Vector2(0, 0.376), Vector2(0, 0.25), Vector2(0, 0.07)], 0.03, accent.darkened(0.15), 0.0042, 0.5)
					for s: float in [-1.0, 1.0]:
						k.decal(shirt, [Vector2(s * 0.034, 0.418), Vector2(s * 0.05, 0.396), Vector2(s * 0.006, 0.372)], WHITE, 0.006)
				else: # a roll neck up to the chin
					var roll := closed([[0.4, nk + 0.016, nk + 0.01, nk + 0.014, 2.0, 0.0, 0.006], [0.424, nk + 0.011, nk + 0.007, nk + 0.011, 2.0, 0.0, 0.008], [0.446, nk + 0.0105, nk + 0.007, nk + 0.011, 2.0, 0.0, 0.008]], 0.004, 0.003)
					k.form(roll, knitted, FLAT, 2, [], 18)
				var hem := OVER_SKIRT if tucked else (0.004 if short else -0.105)
				# Buttoned once at the waist: its fronts meet there, part a little below and open in a V up to the collar.
				var coat := _coat(k, t, color, hem, 0.412, [0.018, 0.019, 0.013, 0.01], [],
					[[hem, 0.014], [0.03, 0.006], [0.075, 0.003], [0.16, 0.013], [0.26, 0.025], [0.34, 0.033], [0.412, 0.037]], 0.012, true)
				_lapels(k, coat, [[0.406, 0.015], [0.38, 0.022], [0.354, 0.029], [0.336, 0.034], [0.322, 0.019], [0.302, 0.028],
					[0.26, 0.024], [0.21, 0.018], [0.16, 0.012], [0.115, 0.006], [0.084, 0.0]], color.lightened(0.07), color.darkened(0.4))
				for s: float in [-1.0, 1.0]:
					k.stroke(coat, [Vector2(s * 0.066, hem + 0.108), Vector2(s * 0.12, hem + 0.112)], 0.02, color.darkened(0.3), 0.0085, 1.0)
					k.stroke(coat, [Vector2(s * 0.064, hem + 0.123), Vector2(s * 0.12, hem + 0.127)], 0.0045, color.lightened(0.12), 0.0095, 1.0)
				k.ball(coat.point(Vector2(0.004, 0.072), -1.0) + Vector3(0, 0, -0.009), Vector3(0.009, 0.009, 0.005), BRASS, V, 8)
				HumanParts._seam(k, coat, [Vector2(0, 0.408), Vector2(0.002, 0.2), Vector2(0, hem + 0.09)], color, 1.0, 0.009)
				o.surf = coat
				o.lift = 0.006
				if not short:
					k.stroke(coat, [Vector2(0, hem + 0.09), Vector2(0.002, hem + 0.04), Vector2(0.004, hem)], 0.009, dark.darkened(0.35), 0.0095, 0.35, 1.0)
				if options.get("accessory", "") != "register":
					k.stroke(coat, [Vector2(-0.104, 0.262), Vector2(-0.068, 0.258)], 0.012, color.darkened(0.34), 0.0085, 0.9)
					k.decal(coat, [Vector2(-0.1, 0.266), Vector2(-0.09, 0.285), Vector2(-0.083, 0.272), Vector2(-0.076, 0.281), Vector2(-0.071, 0.264)], WHITE, 0.0095)
				_collar(k, nk, color.lightened(0.07), coat, 0.432)
		"hoodie":
			var hem := OVER_SKIRT if tucked else (-0.008 if short else -0.074)
			var body_ := _garment(k, t, color, hem, 0.415, [0.016, 0.034, 0.022, 0.015], [[-9.0, hem + 0.030, color.darkened(0.07)]])
			if not short:
				var pocket: PackedVector2Array = [Vector2(-0.066, 0.075), Vector2(0.066, 0.075), Vector2(0.094, -0.002), Vector2(0.086, -0.038), Vector2(-0.086, -0.038), Vector2(-0.094, -0.002)]
				k.decal(body_, pocket, color.darkened(0.06), 0.003)
				for s: float in [-1.0, 1.0]:
					k.stroke(body_, [Vector2(s * 0.066, 0.075), Vector2(s * 0.094, -0.002)], 0.0055, color.darkened(0.28), 0.004, 0.8)
					k.stroke(body_, [Vector2(s * 0.070, 0.072), Vector2(s * 0.096, -0.004)], 0.0026, color.lightened(0.14), 0.0044, 0.7)
				k.stroke(body_, [Vector2(-0.066, 0.075), Vector2(0.066, 0.075)], 0.004, color.darkened(0.24), 0.004, 0.8)
				HumanParts._seam(k, body_, [Vector2(-0.118, hem + 0.031), Vector2(0.0, hem + 0.029), Vector2(0.118, hem + 0.031)], color, -1.0)
				HumanParts._seam(k, body_, [Vector2(-0.118, hem + 0.031), Vector2(0.0, hem + 0.029), Vector2(0.118, hem + 0.031)], color, 1.0)
			for s: float in [-1.0, 1.0]:
				var eyelet := body_.point(Vector2(s * 0.026, 0.390), -1.0) + Vector3(0, 0, -0.0035)
				k.ball(eyelet, Vector3(0.0042, 0.0042, 0.003), Color("c4ccd6"), V, 6)
				var from := body_.point(Vector2(s * 0.026, 0.390), -1.0) + Vector3(0, 0, -0.006)
				var to := body_.point(Vector2(s * 0.030, 0.320), -1.0) + Vector3(0, 0, -0.008)
				k.tube([from, from.lerp(to, 0.5) + Vector3(0, 0, -0.003), to], [0.0038, 0.0038, 0.0038], color.lightened(0.38), 1.0, Vector3.BACK, 6, 2)
				k.ball(to, Vector3(0.0048, 0.009, 0.0048), Color("cfd6e0"), V, 8)
			o.surf = body_
			_hood(k, t, color, nk, 0.02, not packed)
		"apron": # over a white shirt that is tucked in: a bib, and straps that cross on the back
			var sewn := k.verts.size()
			var shirt := _garment(k, t, CREAM, 0.008, 0.415, [0.003, 0.013, 0.012, 0.007], [_bared(skin)], 26)
			_neckline(k, shirt, CREAM.darkened(0.22), sewn)
			o.surf = shirt
			o.sleeve = plain(t, 0.0)
			o.sleeve.surf = shirt
			for s: float in [-1.0, 1.0]:
				var laid := over_shoulder(o, Vector2(s * 0.074, 0.258), s * 0.078, Vector2(-s * 0.062, 0.036), 0.0045, 6)
				k.band(laid[0], laid[1], 0.012, 0.007, color)
			var bib := k.shell(worn(t, 0.030, 0.272, 0.0215), color, 180.0, Vector2(52, 40), 0.010, 2, [], 20)
			k.stroke(bib, [Vector2(-0.036, 0.185), Vector2(-0.034, 0.128), Vector2(0.034, 0.128), Vector2(0.036, 0.185)], 0.0055, dark, 0.007, 0.8)
			HumanParts._seam(k, bib, [Vector2(-0.064, 0.254), Vector2(0, 0.254), Vector2(0.064, 0.254)], color, -1.0, 0.007)
			if options.get("tied", false): # else the band comes with the lower half: see skirt()
				k.form(closed(worn(t, 0.002, 0.046, 0.026)), dark, FLAT, 1, [], 28)
			else:
				tuck_flat(k, sewn, k.verts.size(), t)
			var behind := row(t, 0.03)[3] + 0.026
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 0.030, behind), Vector3(s * 0.045, 0.048, behind + 0.014), Vector3(s * 0.064, 0.026, behind + 0.006)], [0.009, 0.021, 0.014], dark, 0.5, Vector3.BACK, 8)
				k.tube([Vector3(0, 0.026, behind + 0.004), Vector3(s * 0.016, -0.020, behind + 0.010), Vector3(s * 0.028, -0.064, behind + 0.012)], [0.007, 0.010, 0.013], dark, 0.35, Vector3.BACK, 8)
			o.lift = 0.027 # the bib stands out of the shirt
			o.behind = 0.0
			o.bib = 0.272
		"vest":
			var sewn := k.verts.size()
			var tee := _shirt(k, t, skin, accent, -0.02 if short else -0.052, 0.413, [0.012, 0.013, 0.005, 0.004])
			_neckline(k, tee, accent.darkened(0.25), sewn)
			# A print in worn inks, half behind the vest.
			var ink := accent.lerp(Color("c9a56a"), 0.52)
			var faded := accent.lerp(color, 0.62)
			var middle := Vector2(0, 0.222)
			for way: float in [1.0, -1.0]: # three bars each way, woven into a diamond
				for bar in 3:
					var off := (bar - 1) * 0.0145
					var along := Vector2(0.7071, 0.7071 * way)
					var across := Vector2(-along.y, along.x) * off
					var reach := 0.031 - absf(off) * 0.55
					k.stroke(tee, [middle + across - along * reach, middle + across, middle + across + along * reach], 0.0058, faded if bar == 2 and way > 0.0 else ink, 0.0034 + 0.0004 * way, 1.0)
			for chip: Array in [[-0.024, 0.274, 0.012], [0.006, 0.281, 0.017], [0.028, 0.270, 0.008]]:
				k.stroke(tee, [Vector2(float(chip[0]) - float(chip[2]), float(chip[1]) - 0.004), Vector2(float(chip[0]) + float(chip[2]), float(chip[1]) + 0.004)], 0.0068, faded, 0.0034, 1.0)
			for letter in 5: # what was once the name of a workshop
				k.stroke(tee, [Vector2(-0.030 + letter * 0.015, 0.166), Vector2(-0.021 + letter * 0.015, 0.166)], 0.0062 if letter % 2 else 0.0042, ink.lerp(accent, 0.25), 0.0034, 1.0)
			# Its hem ends above the tool belt, so that neither cuts the other.
			var hem := OVER_SKIRT if tucked else -0.004
			var trim_ := Color(String(options.trim)) if options.trim != "fdfaf4" else accent.lightened(0.08)
			var open: Array = [[hem, 0.050], [0.12, 0.047], [0.26, 0.046], [0.36, 0.052], [0.408, 0.060]]
			o.sleeve = Outer.new()
			o.sleeve.body = t
			o.sleeve.surf = tee
			var from_ := k.idx.size()
			var coat := _coat(k, t, color, hem, 0.408, [0.020, 0.022, 0.017, 0.009],
				[[-9.0, hem + 0.024, trim_], [0.283, 0.305, trim_], [0.384, 9.0, trim_]], open, 0.012)
			_piping(k, coat, Color("c3c5c6"), 0.0040)
			o.surf = coat
			o.lift = 0.006
			for rib in 24: # the knitted band at its waist
				var a := deg_to_rad(-148.0 + rib * 296.0 / 23.0)
				var line := PackedVector3Array([o.at(a, hem + 0.003, 0.0010), o.at(a, hem + 0.012, 0.0016), o.at(a, hem + 0.021, 0.0010)])
				k.tube(line, [0.0016, 0.0020, 0.0016], trim_.darkened(0.20), 1.0, Vector3.UP, 5, 1)
			for s: float in [-1.0, 1.0]: # the binding of the armholes
				var loop: Array[Vector3] = []
				var widths := PackedFloat32Array()
				widths.resize(25)
				widths.fill(0.0042)
				var inside := _armhole(o, s, Vector2(0.80, 0.96), loop) # what it encloses is the sleeve, not the vest
				k.dye(from_, inside, color, accent, trim_)
				k.tube(PackedVector3Array(loop), widths, trim_, 1.0, Vector3.UP, 6, 1)
			_collar(k, nk, trim_, coat, 0.438)
			o.surf = coat
			o.lift = 0.006
			o.aside = 0.012 # the chest pockets lie between the zipper and the straps of a pack
			var clip := Color("3a352e")
			for s: float in [-1.0, 1.0]:
				_flap_pocket(k, o, s * 0.078, 0.236, Vector2(0.046, 0.060), trim_ if s < 0.0 else color.lightened(0.04), trim_.darkened(0.12) if s < 0.0 else color.darkened(0.10), clip)
				_flap_pocket(k, o, s * 0.088, 0.082 + up * 0.4, Vector2(0.062, 0.076 - up * 0.3), color.lightened(0.04), color.darkened(0.10), BRASS)
			o.surf = coat
			o.lift = 0.006
		_:
			var hem := -0.008 if short else -0.086
			var coat := _garment(k, t, color, hem, 0.415, [0.032, 0.024, 0.014, 0.011], [], 26, true)
			var sash := OVER_SKIRT if tucked else -0.002
			k.form(closed(worn(t, sash, sash + 0.040, 0.0390 if tucked else 0.0290)), INK, FLAT, 1, [], 26)
			k.ball(coat.point(Vector2(0, sash + 0.020), -1.0) + Vector3(0, 0, -0.010), Vector3(0.018, 0.015, 0.008), BRASS, V, 10)
			k.stroke(coat, [Vector2(0, 0.405), Vector2(0, 0.2), Vector2(0, 0.045)], 0.009, dark, 0.003, 1.0)
			HumanParts._seam(k, coat, [Vector2(-0.118, 0.318), Vector2(-0.05, 0.298), Vector2(0.05, 0.298), Vector2(0.118, 0.318)], color)
			o.surf = coat
			for i in 4:
				k.ball(coat.point(Vector2(0.022, 0.355 - i * 0.078), -1.0) + Vector3(0, 0, -0.002), Vector3.ONE * 0.009, BRASS, V, 8)
			k.stroke(coat, [Vector2(-0.092, 0.27), Vector2(-0.05, 0.268)], 0.019, light, 0.004, 1.0)
			_stand(k, nk, dark, Vector2(178.5, 176), 0.440, Color.TRANSPARENT, 0.0, 0.374)
			_stand(k, nk - 0.0045, WHITE, Vector2(179.5, 179), 0.444, Color.TRANSPARENT, 0.0, 0.374) # the band inside it
	if tucked:
		_tuck(k, first, t)
	var worn_belt: String = options.get("belt", "")
	if worn_belt != "":
		var loose := {"jacket": 0.034, "hoodie": 0.04, "vest": 0.020, "blazer": 0.026, "tshirt": 0.028}
		var b_girth := 0.018 if (short and worn_belt == "pouch") else (0.014 if short else float(loose.get(kind, 0.026)))
		var b_high := 0.026 if (short and worn_belt == "pouch") else (0.020 if short else (-0.012 if kind == "vest" else -0.026))
		belt(k, t, worn_belt, accent, b_girth, b_high)
	return o


# --- hips ---

## Smooth teardropped hip-to-thigh pelvis: continuous from waist to trochanter without a horizontal shelf,
## and strictly inside inner tees (+0.004 ease) so trousers never poke through shirts.
static func pelvis(k: MeshKit, bottom: Color, body: String, build: String, under := false) -> void:
	var fem := body == "f" and build != "child"
	var t := trunk(body, build)
	var rows := [
		[-0.112, 0.030, 0.030, 0.046, 2.0, 0.0, 0.004],
		[-0.084, row(t, -0.062)[1] * 0.74, 0.056, 0.090 if fem else 0.083, 2.2, 0.0, 0.004],
		[-0.048, row(t, -0.062)[1] * 0.95, 0.072, 0.108 if fem else 0.099, 2.3, 0.0, 0.004],
	]
	for given: Array in worn(t, -0.03, 0.03, 0.004):
		given[0] += 0.03
		rows.append(given)
	if under:
		for given: Array in rows:
			given[1] *= 0.88
			given[2] *= 0.86
			given[3] *= 0.82
	var s := closed(rows, 0.006, 0.004)
	var seat := k.form(s, bottom, FLAT, 2, tones(s, bottom, [[0.038, 9.0, bottom.darkened(0.14)]]), 24)
	for side: float in [-1.0, 1.0]: # back pockets
		k.stroke(seat, [Vector2(side * 0.032, -0.006), Vector2(side * 0.036, -0.044), Vector2(side * 0.056, -0.052), Vector2(side * 0.078, -0.044), Vector2(side * 0.082, -0.006)], 0.0034, bottom.darkened(0.36), 0.0024, 0.8, 1.0)
	HumanParts._seam(k, seat, [Vector2(0, 0.042), Vector2(0, -0.02), Vector2(0, -0.07)], bottom)
	k.stroke(seat, [Vector2(0.004, 0.028), Vector2(0.011, -0.01), Vector2(0.006, -0.04)], 0.003, bottom.darkened(0.3), 0.0024, 0.8)


## What the armhole of the side `s` encloses on the trunk `o`, for MeshKit.dye(). `loop` takes the 25 points of its edge.
static func _armhole(o: Outer, s: float, size: Vector2, loop: Array[Vector3] = []) -> Array[Plane]:
	for i in 25:
		var a := TAU * i / 24.0
		loop.append(o.at(s * (PI * 0.5 - cos(a) * Limb.ARMHOLE.x * size.x), Limb.SEAM_Y + sin(a) * Limb.ARMHOLE.y * size.y, 0.0))
	var inside: Array[Plane] = [Plane(-s, 0, 0, 0)]
	var middle := (loop[0] + loop[12]) * 0.5
	for i in range(0, 24, 2):
		var out := (loop[i + 2] - loop[i]).cross(Vector3.RIGHT).normalized()
		inside.append(Plane(out * signf(out.dot(loop[i] - middle)), loop[i]))
	return inside


## The front and the sides of a hem that hangs free go with the thighs of somebody seated (HumanModel._hang_hem): bone 0
## is the chest, 1 and 2 the legs.
static func loosen_hem(k: MeshKit) -> void:
	for p in k.verts:
		var leg := smoothstep(0.035, -0.085, p.y) * smoothstep(0.03, -0.075, p.z)
		var right := smoothstep(-0.03, 0.03, p.x)
		k.bones.append_array([0, 1, 2, 0])
		k.weights.append_array([1.0 - leg, leg * right, leg * (1.0 - right), 0.0])


# --- limbs ---

## An arm or a leg is one skin from the shoulder to the hand, and one sleeve over it. Its two halves are still written
## apart, each measured on its own joint (UPPER and FORE, THIGH and SHIN): what they form() waits here until join()
## draws both as a single loft that bends (HumanModel._bend_limbs), with no end and no ball at the elbow or the knee.
class Limb:
	const GAP := 0.012 ## how near to the joint a half gives way to the curve that joins both
	const RINGS := [-0.06, -0.04, -0.02, 0.0, 0.02, 0.04, 0.06] ## about the joint, where it has to bend; loft_rows() adds one between each two
	const CUFF := -0.07 ## from here up a sleeve leaves the arm for the trunk, see _shoulder()
	const STEPS := 7
	const SEAM_Y := 0.306 ## the armhole: its middle, and half its size round the trunk and up it
	const ARMHOLE := Vector2(0.72, 0.062)
	var joint := 0.0 ## height of the lower joint on the upper one
	var reach := 0.05 ## how far from the joint the bend spreads
	var lower := false ## which half is being made
	var trunk: Outer ## the cloth a sleeve grows out of; without it the sleeve ends in a cap
	var socket := Vector3.ZERO ## the joint of the shoulder on that trunk
	var figure := Callable() ## what the build does to a point of the trunk
	var _halves := {}
	var stripe: Array = [] ## the color a sleeve has and that of the stripe down its outside
	var _yoke := [] ## the vertices of _shoulder(): the first, and what MeshKit.sew() wants

	func _init(joint_: float, reach_: float) -> void:
		joint = joint_
		reach = reach_

	## As MeshKit.form(), for the skin or the cloth of one half. What it returns can be drawn on at once.
	## `marks` are the heights that another color takes, see tones().
	func form(k: MeshKit, layer: String, sections: Array, color: Color, marks: Array, segs: int) -> MeshKit.LoftSurf:
		if not _halves.has(layer):
			_halves[layer] = [null, null]
		var tones_ := HumanBody.tones(sections, color, marks)
		while tones_.size() < sections.size():
			tones_.append(color)
		_halves[layer][int(lower)] = {"at": sections, "tones": tones_, "color": color, "marks": marks, "segs": segs, "stuff": k.stuff}
		var surf := MeshKit.LoftSurf.new()
		surf.rows = MeshKit.loft_rows(sections, 2)
		surf.sx = 1.0
		surf.sz = 1.0
		return surf

	## Goes on to the lower half, and gives where its vertices begin.
	func next(k: MeshKit) -> int:
		lower = true
		return k.verts.size()

	## Draws what waits, and says how all of it bends. The lower half begins at vertex `from`.
	func join(k: MeshKit, from: int) -> void:
		for i in range(from, k.verts.size()):
			k.verts[i].y += joint
		for layer: String in _halves:
			var up: Variant = _halves[layer][0]
			var low: Variant = _halves[layer][1]
			var one: Dictionary = up if up else low
			var at := []
			var tones_ := []
			if low:
				for i: int in low.at.size():
					var row: Array = low.at[i].duplicate()
					if up == null or row[0] <= -GAP:
						row[0] += joint
						at.append(row)
						tones_.append(low.tones[i])
			if up:
				for i: int in up.at.size():
					if low == null or up.at[i][0] >= joint + GAP:
						at.append(up.at[i])
						tones_.append(up.tones[i])
			if up and low:
				_ring(at, tones_)
			k.stuff = one.stuff
			if trunk and layer == "cloth" and up:
				_shoulder(k, at, tones_, one.color, one.marks, one.segs)
			else:
				k.form(at, one.color, Transform3D.IDENTITY, 2, tones_, one.segs)
		if not stripe.is_empty():
			var out := signf(k.base.basis.x.x)
			k.dye(0, [Plane(-out, 0, 0, 0), Plane(0, 0, 1, 0.0055), Plane(0, 0, -1, 0.0055), Plane(0, 1, 0, CUFF - 0.002)], stripe[0], stripe[1])
		k.bend(joint, reach)
		if trunk:
			k.sew(_yoke[0], _yoke[1][0], _yoke[1][1])

	## A sleeve is sewn to its garment: above CUFF its rings open into an armhole on the trunk, leave the arm and meet the
	## cloth there in its own direction, so that no line shows where one ends and the other begins, whatever the arm does
	## (MeshKit.sew). The colors go by height, level with those of the trunk.
	func _shoulder(k: MeshKit, at: Array, tones_: Array, color: Color, marks: Array, segs: int) -> void:
		var smooth := MeshKit.LoftSurf.new()
		smooth.rows = MeshKit.loft_rows(at, 6)
		var low := []
		var low_tones := []
		for i in at.size():
			if at[i][0] < CUFF - 0.004:
				low.append(at[i])
				low_tones.append(tones_[i])
		var edges := [-INF] # from what height, which color
		for mark: Array in marks:
			for y: float in [mark[0], mark[1]]:
				if y > CUFF and y < 1.0:
					edges.append(y)
		edges.sort()
		var bands := []
		for y: float in edges:
			var tone := color
			for mark: Array in marks:
				if maxf(y, CUFF) + 0.0005 >= mark[0] and maxf(y, CUFF) + 0.0005 < mark[1]:
					tone = mark[2]
			bands.append([y, tone])
		low.append(Array(smooth.row_at(CUFF)))
		k.form(low, color, Transform3D.IDENTITY, 2, low_tones, segs)
		var cols := segs + 1
		var seam := k.verts.size() - cols
		var before := smooth.row_at(CUFF - 0.012)
		var last := smooth.row_at(CUFF)
		var pts := PackedVector3Array()
		var ends := PackedVector3Array()
		var own := PackedVector4Array()
		for j in cols: # one ring under the seam, for the normals there
			pts.append(MeshKit.loft_point(before, TAU * (j % segs) / segs))
		# Of each column, once: where it leaves the arm and where it reaches the trunk, with the way it goes at both ends.
		var froms := PackedVector3Array()
		var tos := PackedVector3Array()
		var rises := PackedVector3Array()
		var ways := PackedVector3Array()
		var outs := PackedVector3Array()
		for j in cols:
			var a := TAU * (j % segs) / segs
			var from := MeshKit.loft_point(last, a)
			var hole := Vector2(-cos(a) * ARMHOLE.x, sin(a) * ARMHOLE.y)
			var on := _on_trunk(hole, 0.0)
			var to := _on_trunk(hole, 0.0014) # proud of the trunk by less than can be seen, or the two would cross at random
			var far := from.distance_to(to)
			froms.append(from)
			tos.append(to)
			rises.append((from - pts[j]).normalized() * far)
			# A little downward, for the trunk swells inside the armhole; on top it leaves sooner, or a raised arm leaves a dip.
			ways.append((_on_trunk(hole * 1.25, -0.004) - on).normalized() * far * lerpf(1.0, 0.35, maxf(sin(a), 0.0)))
			outs.append((_on_trunk(hole, 0.01) - on).normalized())
		for i in STEPS + 1:
			var t := float(i) / STEPS
			var t2 := t * t
			var t3 := t2 * t
			var share := 3.0 * t2 - 2.0 * t3
			for j in cols:
				var part := share * tos[j] + (t3 - t2) * ways[j]
				pts.append((1.0 - share) * froms[j] + (t3 - 2.0 * t2 + t) * rises[j] + part)
				own.append(Vector4(part.x, part.y, part.z, share))
			ends.append_array(outs)
		var nrm := PackedVector3Array()
		for i in STEPS + 1:
			for j in cols:
				var n := (pts[cols + (j + 1) % segs] - pts[cols + (j - 1 + segs) % segs]).cross(pts[2 * cols + j] - pts[j])
				nrm.append(n.normalized()) # as at the seam: the share of the trunk brings in its own
		var turn := k.base.basis.inverse().transposed()
		for j in cols:
			k.norms[seam + j] = (turn * nrm[j]).normalized()
		_yoke = [k.verts.size(), k.banded(pts.slice(cols), nrm, own, ends, cols, bands)]

	## A point of the armhole, as far from its middle as `off` says (round the trunk, and up it), on the arm's own joint.
	func _on_trunk(off: Vector2, out: float) -> Vector3:
		var p := trunk.at(PI * 0.5 + off.x, SEAM_Y + off.y, out)
		return (figure.call(p) if figure.is_valid() else p) - socket

	func _ring(at: Array, tones_: Array) -> void:
		var smooth := MeshKit.LoftSurf.new()
		smooth.rows = MeshKit.loft_rows(at, 6)
		for off: float in RINGS:
			var y := joint + off
			for i in range(1, at.size()):
				if y < at[i][0]:
					if minf(y - at[i - 1][0], at[i][0] - y) > 0.005:
						at.insert(i, Array(smooth.row_at(y)))
						tones_.insert(i, tones_[i - 1])
					break


# --- arms ---

## Where a sleeve gathers above the elbow. Folds are in the cut of the cloth, as rolls a hand could feel: a few
## sections that stand out and go in again, which show in the outline and take the light, and cost a ring each.
const ROLLS: Array = [-0.19, -0.172, -0.154]


static func upper(k: MeshKit, l: Limb, kind: String, color: Color, skin: Color, accent: Color, fem: bool, trim := WHITE, pattern := 0, strong := false) -> void:
	var slim := 0.84 if fem else (1.17 if strong else 1.0)
	var cloth := color
	k.stuff = MeshKit.COTTON if kind == "vest" else stuff_of(kind, pattern)
	var level := [] # the bands of the trunk, seen from the joint
	var edges := []
	for band: Array in l.trunk.level if l.trunk else []:
		level.append([band[0] - l.socket.y, band[1] - l.socket.y, band[2]])
		edges.append_array([band[0] - l.socket.y, band[1] - l.socket.y])
	match kind:
		"tshirt", "vest":
			cloth = accent if kind == "vest" else color
			l.form(k, "skin", domed(worn(UPPER, -0.236, -0.08, 0.0, null, slim), 0.014), skin, [], 14)
			var hem_tone := cloth.lerp(CREAM, 0.6) if kind == "tshirt" else cloth.darkened(0.18)
			var s := worn(UPPER, -0.128, 0.010, [[-0.128, 0.013], [-0.03, 0.009], [0.010, 0.004]], null, slim, [-0.112] + edges)
			l.form(k, "cloth", closed(s, 0.003, 0.006), cloth, level + [[-9.0, -0.112, hem_tone]], 16)
		"jacket":
			cloth = Color("cf2d28") if pattern not in [2, 3, 4] and color.to_html(false) == "e2543b" else color
			var marks := level
			if pattern == 3: # a lavender band between two white ones round the upper arm
				marks = [[-0.130, -0.074, trim]]
				edges = [-0.130, -0.074]
				l.stripe = [color, WHITE]
			var s := worn(UPPER, -0.246, 0.014, [[-0.246, -0.004], [-0.228, 0.009], [-0.205, 0.015], [-0.19, 0.0170], [-0.172, 0.0152], [-0.154, 0.0166], [-0.1, 0.016], [-0.02, 0.009], [0.014, 0.005]], null, slim, edges + ROLLS)
			l.form(k, "cloth", closed(s, 0.004, 0.008), cloth, marks, 16)
		_:
			cloth = CREAM if kind == "apron" else color
			var loose: float = {"hoodie": 0.016, "blazer": 0.009}.get(kind, 0.011)
			var s := closed(worn(UPPER, -0.246, 0.014, [[-0.246, -0.004], [-0.228, loose * 0.6], [-0.205, loose], [-0.19, loose * 1.12], [-0.172, loose * 0.98], [-0.154, loose * 1.06], [-0.02, loose * 0.85], [0.014, 0.005]], null, slim, ROLLS), 0.004, 0.008)
			l.form(k, "cloth", s, cloth, [], 16)


## The lower end of a bare limb as a round cap, which is what an elbow and a knee show when they bend.
static func domed(sections: Array, deep: float) -> Array:
	var out := closed(sections, deep, 0.004)
	var ring: Array = sections[0].duplicate()
	ring[0] -= deep * 0.62
	for c in [1, 2, 3]:
		ring[c] *= 0.70
	out.insert(1, ring)
	return out


## Forearm, wrist and palm down to where the fingers begin, both ends closed.
static func bare_fore(fem: bool, slim: float) -> Array:
	var out := [[-0.2565, 0.0, 0.0, 0.0, 2.3, 0.001]]
	for row: Array in PALM:
		var one := row.duplicate()
		for c in [1, 2, 3]:
			one[c] *= 0.88 if fem else 1.0
		out.append(one)
	return out + closed(worn(FORE, -0.185, 0.022, [[-0.04, 0.0], [-0.012, 0.0012], [0.022, -0.002]], null, slim), 0.003, 0.01).slice(1)


static func fore(k: MeshKit, l: Limb, kind: String, color: Color, skin: Color, accent: Color, rolled: bool, watch: bool, fem: bool, pattern := 0, wristband := false, strong := false) -> void:
	var slim := 0.84 if fem else (1.14 if strong else 1.0)
	var dark := color.darkened(0.22)
	l.form(k, "skin", bare_fore(fem, slim), skin, [], 14)
	var wrist := k.base
	k.base = wrist * MeshKit.at(Vector3(0, -0.032, 0), V, Vector3(0.86, 0.86, 0.84))
	HumanParts._hand(k, skin, fem)
	k.base = wrist
	if watch:
		HumanParts._watch_band(k, wristband)
	elif wristband:
		k.form(closed(worn(FORE, -0.184, -0.164, 0.0042, null, slim), 0.002, 0.002), Color("22252e"), FLAT, 1, [], 14)
	k.stuff = stuff_of(kind, pattern)
	var cuff := -0.15 if watch else -0.186
	var cloth := color
	match "rolled" if rolled or kind == "apron" else kind:
		"rolled": # turned up over the elbow, the lining showing
			cloth = CREAM if kind == "apron" else color
			var lining := Color("8496b8") if (kind == "blazer" and pattern == 3) else (cloth.lerp(CREAM, 0.6) if kind != "apron" else cloth.darkened(0.08))
			var s := closed(worn(FORE, -0.088, 0.022, [[-0.088, 0.017], [-0.052, 0.019], [-0.044, 0.012], [0.022, 0.011]], null, slim, [-0.050]), 0.003, 0.01)
			l.form(k, "cloth", s, cloth, [[-9.0, -0.050, lining]], 16)
		"tshirt":
			if not watch and not wristband:
				k.form(closed(worn(FORE, -0.186, -0.166, 0.0045, null, slim), 0.002, 0.002), accent, FLAT, 1, [], 12)
		"vest":
			pass
		"jacket": # full above a varsity or dark ribbed cuff
			cloth = Color("cf2d28") if (pattern in [0, 1] and color.to_html(false) == "e2543b") else color
			var rib := Color("1e222a") if pattern == 4 else (cloth if pattern == 3 else (Color("23304a") if pattern in [0, 1] else cloth.darkened(0.3)))
			var cuts := [cuff + 0.011, cuff + 0.019, cuff + 0.028, cuff + 0.036, cuff + 0.056, cuff + 0.074, cuff + 0.094]
			var marks := [[-9.0, cuff + 0.028, rib]]
			if pattern in [0, 1, 3]:
				marks = [[-9.0, cuff + 0.011, rib], [cuff + 0.011, cuff + 0.019, WHITE], [cuff + 0.019, cuff + 0.028, rib]]
			var s := closed(worn(FORE, cuff, 0.022, [[cuff, 0.006], [cuff + 0.024, 0.007], [cuff + 0.036, 0.0215], [cuff + 0.056, 0.0145], [cuff + 0.074, 0.0195], [cuff + 0.094, 0.015], [-0.03, 0.016], [0.022, 0.012]], null, slim, cuts), 0.003, 0.01)
			l.form(k, "cloth", s, cloth, marks, 16)
		"hoodie":
			var rib := color.darkened(0.14)
			var s := closed(worn(FORE, cuff, 0.022, [[cuff, 0.006], [cuff + 0.024, 0.007], [cuff + 0.036, 0.0215], [cuff + 0.056, 0.0145], [cuff + 0.074, 0.0195], [cuff + 0.094, 0.015], [-0.03, 0.016], [0.022, 0.012]], null, slim, [cuff + 0.027, cuff + 0.036, cuff + 0.056, cuff + 0.074, cuff + 0.094]), 0.003, 0.01)
			l.form(k, "cloth", s, color, [[-9.0, cuff + 0.027, rib]], 16)
		"blazer": # a finger of shirt cuff under the hem
			var s := closed(worn(FORE, cuff, 0.022, [[cuff, 0.005], [cuff + 0.012, 0.0055], [cuff + 0.015, 0.011], [0.022, 0.0095]], null, slim, [cuff + 0.0135]), 0.003, 0.01)
			l.form(k, "cloth", s, color, [[-9.0, cuff + 0.0135, WHITE]], 16)
		_:
			var s := closed(worn(FORE, cuff, 0.022, [[cuff, 0.0115], [0.022, 0.0105]], null, slim, [cuff + 0.024]), 0.003, 0.01)
			l.form(k, "cloth", s, color, [[-9.0, cuff + 0.024, dark]], 16)


# --- legs ---

## `kind`: "trousers", "short", or bare for a skirt. `skin` is what the leg shows where it is not covered.
## `stocking`: optional thigh-high stocking color leaving bare mid-thigh skin above it (zettai ryouiki).
static func thigh(k: MeshKit, l: Limb, bottom: Color, kind: String, skin: Color, fem: bool, cargo: bool, stocking := Color.TRANSPARENT, tech_straps := false) -> void:
	var table: Array = THIGH.f if fem else THIGH.m
	if kind != "trousers":
		var cloth := k.stuff
		var work := cargo and not fem # wide ones, down to the knee
		var hem := -0.292 if work else (-0.232 if not fem else -0.132)
		# Under shorts the skin ends well inside the leg, or its top comes out at the hip when somebody walks.
		var top := hem + 0.09 if kind == "short" else 0.034
		k.stuff = MeshKit.SHEER
		if stocking.a > 0.0:
			var s_leg := domed(worn(table, -0.392, top, 0.0, null, 1.0, [-0.255, -0.242]), 0.018)
			l.form(k, "skin", s_leg, skin, [[-9.0, -0.255, stocking], [-0.255, -0.242, stocking.darkened(0.22)]], 18)
		else:
			l.form(k, "skin", domed(worn(table, -0.392, top, 0.0), 0.018), skin, [], 18)
		k.stuff = cloth
		if kind == "short":
			var short_ease := 0.025 if work else (0.021 if not fem else 0.016)
			var s := closed(worn(table, hem, 0.032, [[hem, short_ease], [-0.05, 0.015 if not fem else 0.012], [0.032, 0.005]], null, 1.0, [hem + 0.02]), 0.004, 0.012)
			var short := k.form(s, bottom, FLAT, 2, tones(s, bottom, [[-9.0, hem + 0.02, bottom.darkened(0.14)]]), 18)
			HumanParts._pocket(k, short, bottom)
			if fem and not cargo: # turned up once
				k.form(closed(worn(table, hem - 0.003, hem + 0.024, short_ease + 0.0045), 0.004, 0.003), bottom.lightened(0.09), FLAT, 1, [], 18)
			if cargo:
				# Placed flush on the outer face of the flared short leg so the pocket is never half-swallowed.
				_cargo(k, row(table, hem + 0.085)[1] + short_ease - (0.007 if work else -0.006), hem + (0.105 if work else 0.085), bottom, false, 1.22 if work else 1.0)
		return
	var baggy := 0.021 if tech_straps else (0.009 if fem else 0.014)
	var s := closed(worn(table, -0.4, 0.034, [[-0.4, baggy * 0.6], [-0.372, baggy * 1.1], [-0.345, baggy], [-0.2, baggy * 1.05], [0.0, 0.010 if fem else 0.012], [0.034, 0.005]]), 0.004, 0.012)
	var leg := l.form(k, "cloth", s, bottom, [], 18)
	HumanParts._pocket(k, leg, bottom)
	# Tailored outer leg seam stitching.
	HumanParts._seam(k, leg, [Vector2(0.058, -0.04), Vector2(0.054, -0.18), Vector2(0.042, -0.36)], bottom, -1.0, 0.0024)
	if cargo:
		var out_x: float = row(table, -0.21)[1] + baggy * 0.92
		_cargo(k, out_x, -0.21, bottom, tech_straps)
		if tech_straps:
			# Front vertical techwear webbing strap with silver buckle + dangling outer cargo strap ribbon.
			var strap_col := bottom.darkened(0.42)
			k.stroke(leg, [Vector2(0.008, -0.02), Vector2(0.010, -0.15), Vector2(0.012, -0.26)], 0.013, strap_col, 0.0034, 0.95)
			var b_pt := leg.point(Vector2(0.010, -0.115), -1.0) + Vector3(0, 0, -0.005)
			k.rbox(b_pt, Vector3(0.020, 0.024, 0.006), 0.002, Color("c8d0dc"))
			k.rbox(b_pt + Vector3(0, 0, -0.001), Vector3(0.012, 0.015, 0.006), 0.001, strap_col)
			# And one round the thigh, that holds the pocket.
			k.form(closed(worn(table, -0.222, -0.204, baggy + 0.0055), 0.002, 0.002), strap_col, FLAT, 1, [], 18)
			k.rbox(leg.point(Vector2(-0.022, -0.213), -1.0) + Vector3(0, 0, -0.007), Vector3(0.024, 0.021, 0.006), 0.002, strap_col.lightened(0.22))
			k.tube([Vector3(out_x + 0.008, -0.245, 0.006), Vector3(out_x + 0.020, -0.325, 0.010), Vector3(out_x + 0.016, -0.395, 0.016)],
				[0.0075, 0.0075, 0.0065], strap_col, 0.25, Vector3.RIGHT, 6, 2)
		else:
			for y: float in [-0.3, -0.32]:
				k.form(closed(worn(table, y - 0.012, y, 0.0165), 0.002, 0.002), bottom.lightened(0.16), FLAT, 1, [], 14)


## A bellows pocket on the outside of a leg.
static func _cargo(k: MeshKit, out: float, y: float, bottom: Color, tech := false, big := 1.0) -> void:
	k.rbox(Vector3(out, y, 0.004), Vector3(0.026, 0.098 * big, 0.082 * big), 0.007, bottom.lightened(0.05))
	k.rbox(Vector3(out + 0.003, y + 0.036 * big, 0.004), Vector3(0.026, 0.032 * big, 0.086 * big), 0.006, bottom.darkened(0.10))
	k.ball(Vector3(out + 0.015, y + 0.028 * big, 0.004), Vector3(0.004, 0.006, 0.006), Color("c4ccd8") if tech else BRASS, V, 6)


## `covered`: by a trouser leg. `sock`: a short sock on a bare leg (`sock_tone` overrides default white-with-stripe; `full_stocking` covers the whole shin up into the thigh-high).
static func shin(k: MeshKit, l: Limb, bottom: Color, shoes: Color, skin: Color, covered: bool, footwear: String, fem: bool, sock: bool, sock_tone := Color.TRANSPARENT, baggy := false, full_stocking := false, muscular := false) -> void:
	var slim := 0.91 if fem else (1.16 if muscular else 1.0)
	if covered:
		k.form(closed(worn(SHIN, -0.378, -0.3, 0.0, null, slim), 0.003, 0.003), skin, FLAT, 1, [], 12)
		# Tapered cinched cuff above high-tops for techwear cargo pants, into the shaft of a boot, or over a low shoe.
		var booted := footwear == "boots"
		var low := -0.305 if footwear in ["hightops", "boots"] else -0.338
		var ease_w := 0.018 if baggy else (0.006 if fem else 0.011)
		var eases: Array = [[low, 0.011 if footwear == "hightops" else 0.016], [low + 0.020, 0.018 + ease_w * 0.4], [low + 0.042, 0.012 + ease_w * 0.5], [low + 0.066, 0.016 + ease_w * 0.5], [-0.13, ease_w], [-0.022, ease_w + 0.0025], [0.0, ease_w + 0.003], [0.012, ease_w + 0.003], [0.028, 0.009]]
		var cuts: Array = [low + 0.015, low + 0.020, low + 0.042, low + 0.066]
		if booted: # tight inside the shaft, a little full where it comes out
			var top := -0.262 if fem else -0.246
			eases = [[low, 0.002], [top + 0.002, 0.004], [top + 0.018, 0.010 + ease_w * 0.5], [top + 0.040, 0.007 + ease_w * 0.6]] + eases.slice(4)
			cuts = [top + 0.002, top + 0.010, top + 0.018, top + 0.040]
		var s := closed(worn(SHIN, low, 0.028, eases, null, slim, cuts), 0.004, 0.012)
		l.form(k, "cloth", s, bottom, [[-9.0, low + 0.015, bottom.darkened(0.14)]], 18)
	else:
		k.stuff = MeshKit.SHEER
		var knee := (1.0 - slim) * 0.037 # however strong the calf, the knee is as wide as the thigh that ends in it
		if full_stocking and sock_tone.a > 0.0:
			l.form(k, "skin", closed(worn(SHIN, -0.378, 0.028, [[-0.10, 0.0], [-0.012, knee], [0.028, knee + 0.001]], null, slim), 0.003, 0.012), sock_tone, [], 16)
		elif sock_tone.a > 0.0:
			var top_y := -0.212 if footwear == "boots" else -0.288
			var s := closed(worn(SHIN, -0.378, 0.028, [[top_y - 0.004, 0.0025], [top_y + 0.004, 0.0], [-0.10, 0.0], [-0.012, knee], [0.028, knee + 0.001]], null, slim, [top_y - 0.010, top_y]), 0.003, 0.012)
			l.form(k, "skin", s, skin, [[-9.0, top_y - 0.010, sock_tone], [top_y - 0.010, top_y, sock_tone.darkened(0.12)]], 16)
		else:
			var s := closed(worn(SHIN, -0.378, 0.028, [[-0.10, 0.0], [-0.012, knee], [0.028, knee + 0.001]], null, slim, [-0.302, -0.294]), 0.003, 0.012)
			l.form(k, "skin", s, skin, [[-9.0, -0.302, WHITE], [-0.302, -0.294, VERMILION]] if sock else [], 16)
	k.stuff = MeshKit.HARD
	var shoe := k.verts.size()
	match footwear:
		"boots":
			_boot(k, shoes, slim, fem and covered)
		"hightops":
			_hightop(k, shoes)
		"loafers":
			_loafer(k, shoes)
		_:
			_trainer(k, shoes)
	# Shoes were cut a size too large for the feet that anybody this tall has.
	for i in range(shoe, k.verts.size()):
		k.verts[i] *= Vector3(0.90, 1.0, 0.92)


# --- shoes (the ground is 0.42 under the knee; a shoe is drawn from heel to toe, its sections standing) ---

static func _last() -> Transform3D:
	return MeshKit.at(Vector3(0, -0.42, 0), Vector3(-90, 0, 0))


static func _laces(k: MeshKit, upper_: MeshKit.LoftSurf, from: float, step: float, count: int, tone: Color) -> void:
	var xf := _last()
	for i in count:
		var along := from + i * step
		var a: Vector3 = xf * upper_.point(Vector2(-0.017, along), 1.0) + Vector3(0, 0.0025, 0)
		var b: Vector3 = xf * upper_.point(Vector2(0.017, along), 1.0) + Vector3(0, 0.0025, 0)
		k.tube([a, a.lerp(b, 0.5) + Vector3(0, 0.003, 0), b], [0.0032, 0.0034, 0.0032], tone, 1.0, Vector3.UP, 6, 2)


## Low trainer: a crisp rubber toe cap, padded collar, tongue under four laces, and clean athletic sole.
static func _trainer(k: MeshKit, shoes_in: Color) -> void:
	var shoes := Color("f4f5f8") if shoes_in.to_html(false) == "f6ead2" else shoes_in
	var dark_shoe := shoes.get_luminance() < 0.22
	var light_shoe := shoes.get_luminance() > 0.72
	var trim := shoes.darkened(0.18) if dark_shoe else (Color("c8ced8") if light_shoe else shoes.darkened(0.26))
	var cap := WHITE if dark_shoe else (WHITE if shoes.get_luminance() > 0.45 else shoes.lightened(0.18))
	var s := closed([[-0.086, 0.024, 0.024, 0.03, 2.4, 0, 0.046], [-0.055, 0.034, 0.03, 0.034, 2.6, 0, 0.046],
		[-0.005, 0.038, 0.03, 0.037, 2.6, 0, 0.046], [0.04, 0.04, 0.028, 0.034, 2.5, -0.001, 0.044],
		[0.085, 0.043, 0.026, 0.024, 2.5, -0.003, 0.04], [0.118, 0.041, 0.023, 0.019, 2.5, -0.005, 0.037],
		[0.144, 0.029, 0.018, 0.012, 2.3, -0.007, 0.032]], 0.006, 0.012)
	var upper_ := k.form(s, shoes, _last(), 2, tones(s, shoes, [[-9.0, -0.06, shoes.darkened(0.14)], [0.095, 9.0, cap]]), 16)
	k.torus(MeshKit.at(Vector3(0, -0.338, 0.014), Vector3(-10, 0, 0)), 0.031, 0.0082, trim, 1.0, 1.22, 16)
	k.plate([Vector2(-0.017, 0), Vector2(0.017, 0), Vector2(0.015, 0.042), Vector2(-0.015, 0.042)], 0.01, WHITE if not dark_shoe else shoes.lightened(0.06), MeshKit.at(Vector3(0, -0.352, -0.036), Vector3(34, 0, 0)), 2, 0.0035)
	_laces(k, upper_, 0.036, 0.017, 4, WHITE)
	HumanParts._sole(k, 0.045, 0.02, WHITE, Color("cfd4de") if light_shoe else (WHITE.darkened(0.12) if dark_shoe else shoes.darkened(0.22)))


## Streetwear high-top sneaker: dark ankle cuff, contrast quarter panels, crisp white rubber toe cap and sole.
static func _hightop(k: MeshKit, shoes: Color) -> void:
	var dark_panel := Color("20242c")
	var s := closed([[-0.088, 0.025, 0.025, 0.032, 2.4, 0, 0.048], [-0.055, 0.036, 0.031, 0.042, 2.6, 0, 0.048],
		[-0.002, 0.039, 0.031, 0.046, 2.6, 0, 0.048], [0.042, 0.041, 0.029, 0.038, 2.5, -0.001, 0.045],
		[0.086, 0.044, 0.027, 0.026, 2.5, -0.003, 0.041], [0.120, 0.042, 0.024, 0.020, 2.5, -0.005, 0.038],
		[0.146, 0.030, 0.019, 0.013, 2.3, -0.007, 0.033]], 0.006, 0.012)
	var upper_ := k.form(s, shoes, _last(), 2, tones(s, shoes, [[-9.0, -0.055, dark_panel], [0.105, 9.0, WHITE]]), 16)
	var shaft := closed([[-0.352, 0.036, 0.040, 0.038, 2.3, 0, 0.006], [-0.312, 0.038, 0.042, 0.040, 2.3, 0, 0.006],
		[-0.286, 0.040, 0.043, 0.042, 2.3, 0, 0.006]], 0.004, 0.003)
	k.form(shaft, shoes, FLAT, 2, tones(shaft, shoes, [[-0.302, 9.0, dark_panel]]), 16)
	k.plate([Vector2(-0.018, 0), Vector2(0.018, 0), Vector2(0.016, 0.058), Vector2(-0.016, 0.058)], 0.010, dark_panel, MeshKit.at(Vector3(0, -0.344, -0.034), Vector3(26, 0, 0)), 2, 0.0035)
	_laces(k, upper_, 0.032, 0.016, 4, WHITE)
	for i in 2:
		var y := -0.316 - i * 0.018
		k.tube([Vector3(-0.018, y, -0.040), Vector3(0, y - 0.003, -0.044), Vector3(0.018, y, -0.040)], [0.0032, 0.0034, 0.0032], WHITE, 1.0, Vector3.UP, 6, 2)
	HumanParts._sole(k, 0.046, 0.021, WHITE, dark_panel)


## Sections of a boot from its sole up to `top`: the foot and the shaft are one piece, so nothing shows between them.
## `slim` is that of the leg inside, which the shaft always clears.
static func _boot_rows(top: float, slim: float) -> Array:
	var rows: Array = [[-0.404, 0.0375, 0.103, 0.108, 2.7, -0.001, -0.042], [-0.391, 0.0405, 0.107, 0.112, 2.6, -0.001, -0.042],
		[-0.377, 0.0400, 0.104, 0.111, 2.5, -0.001, -0.041], [-0.364, 0.0385, 0.092, 0.104, 2.4, 0.0, -0.036],
		[-0.352, 0.0370, 0.078, 0.092, 2.3, 0.0, -0.026], [-0.340, 0.0355, 0.066, 0.078, 2.2, 0.0, -0.015],
		[-0.326, 0.0345, 0.056, 0.066, 2.2, 0.0, -0.006], [-0.310, 0.0340, 0.049, 0.058, 2.15, 0.0, 0.0]]
	for y: float in [-0.290, (top - 0.290) * 0.5, top]:
		var leg := row(SHIN, y)
		rows.append([y, maxf(0.0340, leg[1] * slim + 0.0075), maxf(0.0420, leg[2] * slim + 0.0085), maxf(0.0480, leg[3] * slim + 0.0085), 2.1, 0.0, leg[6]])
	return rows


## Laced work boot, or with `sleek` an ankle boot closed by two straps.
static func _boot(k: MeshKit, shoes: Color, slim: float, sleek := false) -> void:
	var sole := Color("3b291d")
	var dark := shoes.darkened(0.26)
	var top := -0.262 if sleek else -0.246
	var rows := _boot_rows(top, slim)
	var s := closed(worn(rows, -0.404, top, 0.0, null, 1.0, [top - 0.013]), 0.002, 0.002)
	var boot := k.form(s, shoes, FLAT, 2, tones(s, shoes, [[top - 0.013, 9.0, dark]]), 24)
	# The welt goes all round; under it the tread, cut away between the ball of the foot and the heel.
	k.form(closed(worn(rows, -0.404, -0.391, 0.0030), 0.003, 0.002), sole.lightened(0.10), FLAT, 1, [], 24)
	k.form(closed([[-0.4175, 0.038, 0.060, 0.066, 2.7, -0.001, -0.086], [-0.402, 0.0395, 0.064, 0.070, 2.7, -0.001, -0.086]], 0.0025, 0.002), sole, FLAT, 1, [], 20)
	k.form(closed([[-0.4175, 0.033, 0.032, 0.033, 2.8, 0.0, 0.036], [-0.402, 0.0345, 0.036, 0.0355, 2.8, 0.0, 0.036]], 0.0025, 0.002), sole, FLAT, 1, [], 16)
	# Seams: the cap over the toes and the piece that holds the heel.
	k.stroke(boot, [Vector2(-0.036, -0.386), Vector2(-0.025, -0.367), Vector2(0.0, -0.3605), Vector2(0.025, -0.367), Vector2(0.036, -0.386)], 0.0032, dark, 0.0012, 0.8)
	k.stroke(boot, [Vector2(-0.033, -0.388), Vector2(-0.022, -0.352), Vector2(0.0, -0.342), Vector2(0.022, -0.352), Vector2(0.033, -0.388)], 0.0032, dark, 0.0012, 0.8, 1.0)
	if sleek:
		for y: float in [-0.316, -0.286]:
			var strap := worn(rows, y, y, 0.0036)
			strap = [strap[0].duplicate(), strap[0].duplicate()] # as wide above as below, or it would show an edge on the instep
			strap[0][0] -= 0.0055
			strap[1][0] += 0.0055
			k.form(closed(strap, 0.0015, 0.0015), dark, FLAT, 1, [], 24)
			k.rbox(boot.point(Vector2(0.021, y), -1.0) + Vector3(0.0015, 0, -0.0035), Vector3(0.013, 0.015, 0.005), 0.002, BRASS, Vector3(0, -34, 0))
			k.rbox(boot.point(Vector2(0.021, y), -1.0) + Vector3(0.0024, 0, -0.0050), Vector3(0.007, 0.008, 0.005), 0.001, dark, Vector3(0, -34, 0))
	else:
		k.stroke(boot, [Vector2(0, -0.352), Vector2(0, -0.31), Vector2(0, top - 0.016)], 0.027, shoes.darkened(0.16), 0.0012, 0.85)
		var lace := Color("4a3525") if shoes.get_luminance() > 0.25 else CREAM
		for i in 5:
			var y := -0.350 + i * 0.019
			var way := 0.0035 if i % 2 else -0.0035
			k.stroke(boot, [Vector2(-0.016, y - way), Vector2(0.0, y - 0.001), Vector2(0.016, y + way)], 0.0052, lace, 0.0034, 0.85)


## Low leather shoe with a strap across the instep.
static func _loafer(k: MeshKit, shoes: Color) -> void:
	var s := closed([[-0.088, 0.024, 0.022, 0.022, 2.4, 0, 0.036], [-0.055, 0.034, 0.024, 0.03, 2.6, 0, 0.036],
		[0.0, 0.037, 0.024, 0.027, 2.6, 0, 0.036], [0.045, 0.039, 0.023, 0.026, 2.5, -0.001, 0.035],
		[0.09, 0.042, 0.021, 0.02, 2.5, -0.003, 0.033], [0.124, 0.039, 0.019, 0.014, 2.5, -0.005, 0.03],
		[0.147, 0.027, 0.015, 0.01, 2.3, -0.007, 0.027]], 0.006, 0.012)
	var upper_ := k.form(s, shoes, _last(), 2, tones(s, shoes, [[0.1, 9.0, shoes.lightened(0.06)]]), 16)
	k.decal(upper_, MeshKit.oval(Vector2(0, -0.022), 0.025, 0.042), INK, 0.0018, Color.TRANSPARENT, 1.0)
	var xf := _last()
	var a: Vector3 = xf * upper_.point(Vector2(-0.034, 0.05), 1.0)
	var b: Vector3 = xf * upper_.point(Vector2(0.034, 0.05), 1.0)
	var mid: Vector3 = xf * upper_.point(Vector2(0, 0.05), 1.0) + Vector3(0, 0.004, 0)
	k.tube([a, mid, b], [0.011, 0.0115, 0.011], shoes.darkened(0.2), 0.4, Vector3.UP, 8, 3)
	k.rbox(mid + Vector3(0, 0.003, 0), Vector3(0.022, 0.007, 0.016), 0.003, BRASS)
	HumanParts._sole(k, 0.0445, 0.014, shoes.darkened(0.45), shoes.darkened(0.45))
