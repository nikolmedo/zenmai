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
## narrower than the hips, a bust, a waist drawn in and set higher.
const TRUNK := {
	"m": [
		[-0.062, 0.116, 0.076, 0.086, 2.3],
		[-0.030, 0.130, 0.082, 0.092, 2.5],
		[0.025, 0.123, 0.080, 0.084, 2.4],
		[0.080, 0.115, 0.076, 0.075, 2.3],
		[0.155, 0.125, 0.084, 0.080, 2.4],
		[0.235, 0.143, 0.095, 0.088, 2.6],
		[0.298, 0.152, 0.090, 0.090, 2.8],
		[0.345, 0.150, 0.076, 0.082, 3.0],
		[0.376, 0.122, 0.056, 0.070, 2.6, 0.0, 0.002],
		[0.404, 0.072, 0.042, 0.054, 2.2, 0.0, 0.006],
		[0.422, 0.035, 0.028, 0.036, 2.0, 0.0, 0.010]],
	"f": [
		[-0.062, 0.126, 0.078, 0.098, 2.3],
		[-0.030, 0.142, 0.082, 0.106, 2.4],
		[0.025, 0.126, 0.075, 0.092, 2.3],
		[0.092, 0.095, 0.062, 0.065, 2.2],
		[0.160, 0.104, 0.074, 0.070, 2.3],
		[0.215, 0.117, 0.097, 0.076, 2.6],
		[0.262, 0.123, 0.095, 0.080, 2.6],
		[0.305, 0.129, 0.078, 0.080, 2.7],
		[0.345, 0.127, 0.064, 0.072, 2.9],
		[0.376, 0.100, 0.048, 0.060, 2.5, 0.0, 0.002],
		[0.404, 0.058, 0.036, 0.046, 2.2, 0.0, 0.006],
		[0.422, 0.029, 0.024, 0.030, 2.0, 0.0, 0.010]],
}

## Limbs of the right side from their joint down: the outside is +X, the front -Z. Rows as in TRUNK, with where
## the middle of the section lies in x and z at the end. The top of an arm is low and leans in: the shoulder is the
## trunk's, and an arm that stood over it would read as a pad.
const UPPER := [[-0.246, 0.027, 0.028, 0.028], [-0.215, 0.031, 0.033, 0.033], [-0.16, 0.035, 0.037, 0.038],
	[-0.10, 0.039, 0.041, 0.042], [-0.04, 0.042, 0.044, 0.045, 2.0, 0.002], [-0.006, 0.041, 0.042, 0.043, 2.0, 0.001],
	[0.014, 0.030, 0.031, 0.032, 2.0, -0.003]]
const FORE := [[-0.212, 0.0155, 0.0205, 0.0205], [-0.185, 0.0165, 0.0212, 0.0212], [-0.13, 0.0245, 0.026, 0.0265],
	[-0.065, 0.032, 0.031, 0.033], [-0.01, 0.033, 0.032, 0.034], [0.022, 0.027, 0.028, 0.030]]
const THIGH := {
	"m": [[-0.400, 0.034, 0.036, 0.035], [-0.37, 0.041, 0.044, 0.041], [-0.33, 0.044, 0.047, 0.045],
		[-0.25, 0.051, 0.053, 0.054], [-0.15, 0.059, 0.061, 0.063], [-0.06, 0.064, 0.067, 0.072, 2.0, -0.003],
		[0.0, 0.065, 0.068, 0.075, 2.0, -0.004], [0.034, 0.052, 0.056, 0.062, 2.0, -0.004]],
	"f": [[-0.400, 0.032, 0.034, 0.033], [-0.37, 0.038, 0.041, 0.039], [-0.33, 0.041, 0.044, 0.043],
		[-0.25, 0.050, 0.052, 0.054], [-0.15, 0.061, 0.062, 0.067], [-0.06, 0.068, 0.068, 0.078, 2.0, -0.003],
		[0.0, 0.069, 0.068, 0.080, 2.0, -0.004], [0.034, 0.055, 0.056, 0.066, 2.0, -0.004]],
}
const SHIN := [[-0.378, 0.024, 0.026, 0.027], [-0.345, 0.0235, 0.025, 0.027], [-0.29, 0.026, 0.027, 0.032],
	[-0.21, 0.035, 0.032, 0.044, 2.0, 0.0, 0.002], [-0.13, 0.041, 0.037, 0.052, 2.0, 0.0, 0.003],
	[-0.06, 0.040, 0.040, 0.046], [0.0, 0.042, 0.045, 0.042], [0.028, 0.034, 0.036, 0.034]]


static func trunk(body: String, build: String) -> Array:
	return TRUNK.f if body == "f" and build != "child" else TRUNK.m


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
## sides and by `deep` in front and behind (the same when not given). `cuts` are heights where a colour changes.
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


## The colour of what follows each section: `color`, but for the heights that `marks` ([from, to, colour]) take.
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
static func _coat(k: MeshKit, t: Array, color: Color, hem: float, top: float, fit: Array, marks: Array, spread: Vector2, thick := 0.012, straight := false) -> MeshKit.LoftSurf:
	var s := worn(t, hem, top, _ease(hem, fit), null, 1.0, _cuts(marks))
	if straight:
		s = _hang(s)
	return k.shell(s, color, 0.0, spread, thick, 2, tones(s, color, marks), 24)


## Piping down both open edges of a coat.
static func _piping(k: MeshKit, coat: MeshKit.LoftSurf, spread: Vector2, tone: Color, radius := 0.0062) -> void:
	var last := coat.rows.size() - 1
	for s: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in range(0, last + 1, 2):
			var p := MeshKit.loft_point(coat.rows[i], s * deg_to_rad(lerpf(spread.x, spread.y, float(i) / last)))
			line.append(p + Vector3(0, 0, -0.003))
			radii.append(radius)
		k.tube(line, radii, tone, 0.62, Vector3(s * 0.4, 0, -1).normalized(), 7, 2)


## Round crew neck of a shirt: clean ribbed collar ring seated around the base of the real 3D skin neck.
static func _neckline(k: MeshKit, shirt: MeshKit.LoftSurf, skin: Color, trim: Color, nk: float) -> void:
	var w := nk + 0.008
	k.decal(shirt, [Vector2(-w * 0.92, 0.415), Vector2(w * 0.92, 0.415), Vector2(w * 0.64, 0.402), Vector2(0.0, 0.396), Vector2(-w * 0.64, 0.402)], skin, 0.0032)
	k.stroke(shirt, [Vector2(-w - 0.003, 0.413), Vector2(-w * 0.66, 0.398), Vector2(0.0, 0.392), Vector2(w * 0.66, 0.398), Vector2(w + 0.003, 0.413)], 0.0068, trim, 0.0042, 1.0)


## Collar standing round the neck, open in front as far as `spread` leaves it.
static func _stand(k: MeshKit, nk: float, tone: Color, spread: Vector2, high := 0.456, stripe := Color.TRANSPARENT) -> void:
	var bands := [tone, stripe] if stripe.a > 0.0 else []
	var rows := [[0.396, nk + 0.038, nk + 0.028, nk + 0.032, 2.2, 0.0, 0.006], [0.428, nk + 0.027, nk + 0.020, nk + 0.024, 2.1, 0.0, 0.008], [high, nk + 0.026, nk + 0.021, nk + 0.023, 2.0, 0.0, 0.008]]
	if stripe.a > 0.0:
		rows = [[0.396, nk + 0.038, nk + 0.028, nk + 0.032, 2.2, 0.0, 0.006], [0.432, nk + 0.027, nk + 0.020, nk + 0.024, 2.1, 0.0, 0.008], [0.442, nk + 0.0265, nk + 0.0205, nk + 0.0235, 2.05, 0.0, 0.008], [high, nk + 0.026, nk + 0.021, nk + 0.023, 2.0, 0.0, 0.008]]
		bands = [tone, WHITE, tone]
	k.shell(rows, tone, 0.0, spread, 0.011, 2, bands, 18)


## A hood thrown back: its soft cowl wraps the collar, open at the throat, and drapes in a tapered cloth fold
## down between the shoulder blades (no round balls).
static func _hood(k: MeshKit, t: Array, color: Color, nk: float, ease: float) -> void:
	k.shell([[0.382, nk + 0.056, nk + 0.038, nk + 0.056, 2.2, 0.0, 0.012], [0.416, nk + 0.052, nk + 0.032, nk + 0.064, 2.1, 0.0, 0.014],
			[0.448, nk + 0.038, nk + 0.020, nk + 0.052, 2.0, 0.0, 0.016]], color, 0.0, Vector2(158, 122), 0.020, 3, [], 20)
	var b28 := row(t, 0.28)[3] + ease
	var b34 := row(t, 0.34)[3] + ease
	var b39 := row(t, 0.39)[3] + ease
	var bag := closed([
		[0.258, 0.034, 0.010, 0.018, 2.1, 0.0, b28 + 0.010],
		[0.305, 0.072, 0.014, 0.030, 2.2, 0.0, b34 + 0.012],
		[0.356, 0.098, 0.016, 0.036, 2.3, 0.0, b34 + 0.015],
		[0.402, 0.092, 0.018, 0.034, 2.2, 0.0, b39 + 0.016],
		[0.432, 0.066, 0.014, 0.022, 2.0, 0.0, b39 + 0.012],
	], 0.008, 0.006)
	var drape := k.form(bag, color, FLAT, 2, [], 18)
	for s: float in [-1.0, 1.0]:
		HumanParts._fold(k, drape, [Vector2(s * 0.056, 0.395), Vector2(s * 0.042, 0.335), Vector2(s * 0.018, 0.282)], color, 1.0, 0.0024, 0.0065)
	HumanParts._seam(k, drape, [Vector2(0.0, 0.422), Vector2(0.0, 0.345), Vector2(0.0, 0.268)], color, 1.0, 0.0025)


## A belt outside what is worn, with what hangs from it: "pouch" is a courier's hip pouch (visible front & back),
## "tools" is a full utility belt with side holsters and rear pouches.
static func belt(k: MeshKit, t: Array, kind: String, accent: Color, girth: float, high := -0.03) -> void:
	var hide := Color("30364a") if kind == "pouch" else Color("5c4433")
	var ring := closed(worn(t, high - 0.024, high, girth))
	k.form(ring, hide, FLAT, 1, [], 26)
	var mid := row(t, high - 0.012)
	var front := mid[2] + girth
	var back := mid[3] + girth
	if kind == "pouch":
		var pouch_col := accent.darkened(0.24) if accent.get_luminance() > 0.5 else accent
		k.rbox(Vector3(0, high - 0.012, -front - 0.002), Vector3(0.026, 0.026, 0.009), 0.003, Color("cfd6e2"))
		# Compact tech pouch seated cleanly on the left outer hip so it reads from both front and behind.
		var px := -(mid[1] + girth) * 0.96
		var pz := 0.014
		k.rbox(Vector3(px, high - 0.044, pz), Vector3(0.056, 0.084, 0.102), 0.016, pouch_col, Vector3(0, -10, -5), Vector2(0.92, 0.92))
		k.rbox(Vector3(px - 0.003, high - 0.018, pz), Vector3(0.060, 0.034, 0.106), 0.012, pouch_col.darkened(0.18), Vector3(0, -10, -5))
		k.rbox(Vector3(px - 0.028, high - 0.034, pz - 0.004), Vector3(0.010, 0.018, 0.024), 0.003, Color("d4dbe6"), Vector3(0, -10, -5))
	else:
		k.rbox(Vector3(0, high - 0.012, -front - 0.002), Vector3(0.032, 0.032, 0.010), 0.004, BRASS)
		for s: float in [-1.0, 1.0]:
			var x: float = s * (mid[1] + girth) * 0.94
			k.rbox(Vector3(x, high - 0.058, 0.006), Vector3(0.046, 0.096, 0.076), 0.012, hide.lightened(0.12), Vector3(0, 0, s * 4))
			k.rbox(Vector3(x + s * 0.004, high - 0.026, 0.006), Vector3(0.048, 0.030, 0.080), 0.010, hide.darkened(0.15), Vector3(0, 0, s * 4))
			# Rear utility belt pouches visible from behind.
			k.rbox(Vector3(s * (mid[1] + girth) * 0.46, high - 0.038, back * 0.92), Vector3(0.056, 0.062, 0.034), 0.010, hide.lightened(0.08), Vector3(0, s * -16, 0))
			k.rbox(Vector3(s * (mid[1] + girth) * 0.46, high - 0.018, back * 0.93), Vector3(0.058, 0.022, 0.036), 0.008, hide.darkened(0.14), Vector3(0, s * -16, 0))
		# Tool handles peeking cleanly from the right hip holster.
		var hx: float = (mid[1] + girth) * 0.94 + 0.006
		k.tube([Vector3(hx, high - 0.026, -0.010), Vector3(hx + 0.004, high + 0.030, -0.012)], [0.0055, 0.0055], Color("98a5b2"), 1.0, Vector3.BACK, 6, 1)
		k.tube([Vector3(hx, high - 0.026, 0.020), Vector3(hx + 0.004, high + 0.024, 0.024)], [0.0075, 0.008], Color("c96a2b"), 1.0, Vector3.BACK, 7, 1)


# --- tops ---

## What is worn on the trunk. "jacket", "tshirt", "blazer", "hoodie", "vest", and a buttoned uniform for anything
## else. `options`: "hood" for a hood on a jacket, "crop" to end a jacket at the waist, "trim" for the colour of a
## jacket's shoulders, "belt" for what is worn round the hips, see belt().
static func top(k: MeshKit, kind: String, color: Color, skin: Color, accent: Color, pattern: int, tucked: bool,
		folds: int, body: String, build: String, options: Dictionary) -> void:
	var t := trunk(body, build)
	var dark := color.darkened(0.22)
	var light := color.lerp(CREAM, 0.75)
	var yoke := NAVY if color.get_luminance() > 0.2 else color.darkened(0.35)
	var short: bool = tucked or options.get("crop", false)
	var hood: bool = options.get("hood", false)
	var trim := Color(String(options.get("trim", "fdfaf4")))
	var nk: float = t[t.size() - 1][1]
	match kind:
		"jacket":
			if pattern == 4: # zipped hooded techwear windbreaker with watertight V-chevron yoke & dark inner tee (Pipo)
				var inner := Color("1f232b")
				var tee := _garment(k, t, inner, -0.02 if short else -0.045, 0.415, [0.010, 0.010, 0.003, 0.003], [], 22)
				_neckline(k, tee, skin, inner.darkened(0.25), nk)
				var hem := -0.004 if short else -0.084
				var rib := Color("1e222a")
				var anorak_start := k.verts.size()
				var anorak := _garment(k, t, color, hem, 0.408, [0.015, 0.030, 0.020, 0.013],
					[[-9.0, hem + 0.034, rib], [0.286, 9.0, trim]], 32)
				# Bend the y=0.286 yoke seam downward towards x=0 on both chest and back for a crisp watertight V-chevron.
				for vi in range(anorak_start, k.verts.size()):
					var vp := k.verts[vi]
					var band_w := exp(-pow((vp.y - 0.286) / 0.068, 2.0))
					var center_w := 1.0 - clampf(absf(vp.x) / 0.145, 0.0, 1.0)
					vp.y -= 0.088 * center_w * band_w
					k.verts[vi] = vp
				k.decal(anorak, [Vector2(-0.036, 0.408), Vector2(0.036, 0.408), Vector2(0.0, 0.316)], inner, 0.0038)
				for side_z: float in [-1.0, 1.0]:
					k.stroke(anorak, [Vector2(-0.142, 0.284), Vector2(-0.068, 0.240), Vector2(0.0, 0.198), Vector2(0.068, 0.240), Vector2(0.142, 0.284)], 0.0048, rib.darkened(0.32), 0.0036, 0.8, side_z)
				k.stroke(anorak, [Vector2(0, 0.316), Vector2(0, 0.16), Vector2(0, hem + 0.008)], 0.0058, rib.darkened(0.32), 0.0038, 1.0)
				for s: float in [-1.0, 1.0]:
					k.stroke(anorak, [Vector2(s * 0.064, 0.085), Vector2(s * 0.104, 0.018)], 0.010, color.darkened(0.34), 0.0036, 1.0)
					var d_from := anorak.point(Vector2(s * 0.032, 0.388), -1.0) + Vector3(0, 0, -0.006)
					var d_to := anorak.point(Vector2(s * 0.036, 0.292), -1.0) + Vector3(0, 0, -0.008)
					k.tube([d_from, d_from.lerp(d_to, 0.5) + Vector3(0, 0, -0.003), d_to], [0.0036, 0.0036, 0.0036], rib, 1.0, Vector3.BACK, 6, 2)
				HumanParts._back(k, anorak, color, 0.0032, folds, 0.18)
				if hood:
					_hood(k, t, color, nk, 0.016)
				else:
					_stand(k, nk, rib, Vector2(162, 150), 0.452)
			elif pattern == 3: # open cropped white-body & pastel-sleeve varsity bomber over white tee (Rin)
				var tee := _garment(k, t, WHITE, -0.018 if short else -0.056, 0.415, [0.011, 0.011, 0.003, 0.003], [], 24)
				_neckline(k, tee, skin, Color("d8dce8"), nk)
				HumanParts._crease(k, tee, [Vector2(-0.028, 0.155), Vector2(0.004, 0.140), Vector2(0.030, 0.152)], Color("dfe4ee"), -1.0, 0.006)
				var hem := 0.008 if short else -0.068
				var spread := Vector2(138, 132)
				var body_white := Color("f6f5f9")
				var coat := _coat(k, t, body_white, hem, 0.412, [0.014, 0.024, 0.016, 0.011],
					[[-9.0, hem + 0.026, color], [hem + 0.026, hem + 0.034, WHITE]], spread)
				_piping(k, coat, spread, color, 0.0068)
				# Cute round lavender emblem on left chest.
				k.decal(coat, MeshKit.oval(Vector2(-0.078, 0.256), 0.016, 0.016, 0, 14), trim, 0.0085)
				k.decal(coat, MeshKit.oval(Vector2(-0.078, 0.256), 0.008, 0.007, 15, 10), WHITE, 0.0095)
				HumanParts._back(k, coat, body_white, 0.009, folds, 0.34)
				_stand(k, nk, color, Vector2(138, 128), 0.448, WHITE)
			elif pattern == 2: # zipped to the chin: a track top
				var hem := -0.004 if short else -0.082
				var track := _garment(k, t, color, hem, 0.418, [0.012, 0.026, 0.016, 0.011], [[-9.0, hem + 0.032, yoke], [0.3, 9.0, trim]])
				k.stroke(track, [Vector2(0, 0.412), Vector2(0, 0.2), Vector2(0, hem + 0.006)], 0.0075, color.darkened(0.34), 0.0034, 1.0)
				k.ball(track.point(Vector2(0, 0.388), -1.0) + Vector3(0, 0, -0.006), Vector3(0.006, 0.012, 0.005), BRASS, V, 8)
				for s: float in [-1.0, 1.0]:
					k.stroke(track, [Vector2(s * 0.052, 0.1), Vector2(s * 0.09, 0.036)], 0.012, yoke, 0.0034, 1.0)
					k.stroke(track, [Vector2(s * 0.046, 0.097), Vector2(s * 0.084, 0.033)], 0.005, WHITE, 0.0042, 1.0)
					k.stroke(track, [Vector2(s * 0.02, 0.298), Vector2(s * 0.13, 0.3)], 0.0055, yoke, 0.0034, 0.6)
				HumanParts._back(k, track, color, 0.003, folds, 0.3)
				if hood:
					_hood(k, t, color, nk, 0.012)
				else:
					_stand(k, nk, yoke, Vector2(176, 172), 0.452)
			else: # open varsity windbreaker over a crisp white crew-neck tee (Player & townspeople)
				var varsity_col := Color("cf2d28") if color.to_html(false) == "e2543b" else color
				var tee := _garment(k, t, WHITE, -0.02 if short else -0.058, 0.415, [0.011, 0.011, 0.003, 0.003], [], 24)
				_neckline(k, tee, skin, Color("cfd6e2"), nk)
				HumanParts._crease(k, tee, [Vector2(-0.03, 0.15), Vector2(0.004, 0.133), Vector2(0.034, 0.145)], Color("dfe4ee"), -1.0, 0.0065)
				var hem := -0.002 if short else -0.086
				var spread := Vector2(154, 146)
				var cap_dark := Color("222733")
				var rib_navy := Color("23304a")
				var coat := _coat(k, t, varsity_col, hem, 0.412, [0.014, 0.028, 0.017, 0.012],
					[[-9.0, hem + 0.018, rib_navy], [hem + 0.018, hem + 0.027, WHITE], [hem + 0.027, hem + 0.038, rib_navy],
					[0.232, 0.324, trim], [0.324, 9.0, cap_dark]], spread)
				_piping(k, coat, spread, WHITE, 0.0058)
				for s: float in [-1.0, 1.0]:
					k.stroke(coat, [Vector2(s * 0.078, 0.072), Vector2(s * 0.12, 0.012)], 0.011, varsity_col.darkened(0.32), 0.0085, 1.0)
					k.stroke(coat, [Vector2(s * 0.073, 0.07), Vector2(s * 0.115, 0.01)], 0.005, WHITE, 0.0095, 1.0)
				HumanParts._back(k, coat, varsity_col, 0.009, folds, 0.23)
				if pattern == 1: # three bars across the back
					for i in 3:
						k.stroke(coat, [Vector2(-0.056 + i * 0.042, 0.135), Vector2(-0.038 + i * 0.042, 0.195 + i * 0.01)], 0.016, accent if i == 1 else WHITE, 0.0095, 0.9, 1.0)
				if hood:
					_hood(k, t, varsity_col, nk, 0.014)
				else:
					_stand(k, nk, varsity_col, Vector2(148, 136), 0.452, WHITE)
		"tshirt":
			var hem := -0.012 if short else -0.084
			var cloth := CREAM if pattern == 3 else color
			var marks := []
			if pattern == 1:
				for i in 7:
					marks.append([hem + 0.03 + i * 0.066, hem + 0.063 + i * 0.066, light])
			elif pattern == 3:
				marks = [[0.3, 9.0, color]]
			var tee := _garment(k, t, cloth, hem, 0.415, [0.02, 0.022, 0.01, 0.006], marks, 26, true)
			_neckline(k, tee, skin, (color if pattern == 3 else cloth).darkened(0.3), nk)
			if pattern == 2: # a sun over two waves
				k.decal(tee, MeshKit.oval(Vector2(0, 0.238), 0.034, 0.034), accent, 0.003)
				for i in 2:
					k.stroke(tee, [Vector2(-0.054, 0.21 - i * 0.02), Vector2(-0.028, 0.221 - i * 0.02), Vector2(0.0, 0.208 - i * 0.02), Vector2(0.028, 0.221 - i * 0.02), Vector2(0.054, 0.21 - i * 0.02)], 0.0085, light, 0.0048, 0.4)
			for side: float in [-1.0, 1.0]:
				if not short:
					HumanParts._seam(k, tee, [Vector2(-0.126, hem + 0.02), Vector2(0.0, hem + 0.017), Vector2(0.126, hem + 0.02)], cloth, side)
				HumanParts._crease(k, tee, [Vector2(0.112, 0.118), Vector2(0.084, 0.078), Vector2(0.044, 0.064)], cloth, side)
				HumanParts._crease(k, tee, [Vector2(-0.116, 0.1), Vector2(-0.08, 0.06), Vector2(-0.062, 0.012)], cloth, side)
		"blazer":
			if pattern == 3: # cropped biker/denim jacket over fitted matte crew-neck tee (Luna)
				var tee := _garment(k, t, accent, 0.002 if short else -0.048, 0.414, [0.009, 0.009, 0.003, 0.003], [], 24)
				_neckline(k, tee, skin, accent.darkened(0.28), nk)
				HumanParts._crease(k, tee, [Vector2(-0.026, 0.185), Vector2(0.0, 0.172), Vector2(0.028, 0.182)], accent.lightened(0.08))
				var hem := 0.022 if short else -0.08
				var spread := Vector2(150, 140)
				var coat := _coat(k, t, color, hem, 0.410, [0.014, 0.015, 0.012, 0.010],
					[[hem, hem + 0.024, color.darkened(0.14)]], spread, 0.012)
				# Wide notched biker lapels with silver snap studs & tailored vertical seams.
				var edge: Array = [[0.402, 0.056], [0.372, 0.074], [0.338, 0.088], [0.320, 0.064], [0.296, 0.080], [0.245, 0.064], [0.185, 0.050], [0.115, 0.038], [hem + 0.015, 0.030]]
				for s: float in [-1.0, 1.0]:
					for i in edge.size() - 1:
						var inner := 0.022 + 0.006 * i / (edge.size() - 1.0)
						var piece: PackedVector2Array = [Vector2(inner, edge[i][0]), Vector2(edge[i][1], edge[i][0]), Vector2(maxf(edge[i + 1][1], inner + 0.002), edge[i + 1][0]), Vector2(inner + 0.001, edge[i + 1][0])]
						k.decal(coat, piece if s > 0.0 else MeshKit.flip(piece), color.lightened(0.09), 0.0085)
					k.stroke(coat, [Vector2(s * 0.056, 0.40), Vector2(s * 0.088, 0.338), Vector2(s * 0.064, 0.320), Vector2(s * 0.080, 0.296), Vector2(s * 0.032, hem + 0.02)], 0.0038, color.darkened(0.42), 0.0095, 0.8)
					for stud: Vector2 in [Vector2(s * 0.074, 0.346), Vector2(s * 0.068, 0.296)]:
						k.ball(coat.point(stud, -1.0) + Vector3(0, 0, -0.0095), Vector3(0.0045, 0.0045, 0.0035), Color("d6dde8"), V, 8)
					HumanParts._seam(k, coat, [Vector2(s * 0.078, 0.26), Vector2(s * 0.072, 0.14), Vector2(s * 0.068, hem + 0.024)], color.lightened(0.18), -1.0, 0.0085)
					HumanParts._seam(k, coat, [Vector2(s * 0.074, 0.34), Vector2(s * 0.062, 0.18), Vector2(s * 0.058, hem + 0.024)], color.lightened(0.15), 1.0, 0.0085)
				HumanParts._seam(k, coat, [Vector2(-0.118, 0.335), Vector2(0.0, 0.322), Vector2(0.118, 0.335)], color.lightened(0.15), 1.0, 0.0088)
				HumanParts._back(k, coat, color, 0.0088, folds, 0.32)
				_stand(k, nk, color.darkened(0.15), Vector2(134, 120), 0.442)
			else:
				var knitted := accent if pattern == 2 else accent.lerp(CREAM, 0.35)
				var shirt := _garment(k, t, WHITE if pattern == 0 else knitted, -0.02 if short else -0.058, 0.416, [0.012, 0.012, 0.003, 0.003], [], 24)
				if pattern == 0:
					k.decal(shirt, [Vector2(-0.03, 0.416), Vector2(0.03, 0.416), Vector2(0.0, 0.376)], skin, 0.0034)
					k.stroke(shirt, [Vector2(0, 0.376), Vector2(0, 0.25), Vector2(0, 0.07)], 0.03, accent.darkened(0.15), 0.0042, 0.5)
					for s: float in [-1.0, 1.0]:
						k.decal(shirt, [Vector2(s * 0.034, 0.418), Vector2(s * 0.05, 0.396), Vector2(s * 0.006, 0.372)], WHITE, 0.006)
				else: # a roll neck up to the chin
					var roll := closed([[0.4, nk + 0.016, nk + 0.01, nk + 0.014, 2.0, 0.0, 0.006], [0.424, nk + 0.008, nk + 0.004, nk + 0.008, 2.0, 0.0, 0.008], [0.452, nk + 0.0075, nk + 0.004, nk + 0.008, 2.0, 0.0, 0.008]], 0.004, 0.003)
					k.form(roll, knitted, FLAT, 2, [], 18)
					HumanParts._crease(k, shirt, [Vector2(-0.03, 0.2), Vector2(0.0, 0.185), Vector2(0.032, 0.196)], knitted)
				var hem := 0.004 if short else -0.105
				var spread := Vector2(166, 147)
				var coat := _coat(k, t, color, hem, 0.412, [0.018, 0.019, 0.013, 0.01], [], spread, 0.012, true)
				# Lapels, laid in short pieces so that they follow the chest: [height, outer edge].
				var edge: Array = [[0.404, 0.05], [0.38, 0.056], [0.356, 0.062], [0.332, 0.068], [0.318, 0.05], [0.3, 0.058], [0.26, 0.05], [0.22, 0.041], [0.18, 0.033], [0.14, 0.024], [0.1, 0.016]]
				for s: float in [-1.0, 1.0]:
					for i in edge.size() - 1:
						var inner := 0.008 + 0.008 * i / (edge.size() - 1.0)
						var piece: PackedVector2Array = [Vector2(inner, edge[i][0]), Vector2(edge[i][1], edge[i][0]), Vector2(maxf(edge[i + 1][1], inner + 0.002), edge[i + 1][0]), Vector2(inner + 0.001, edge[i + 1][0])]
						k.decal(coat, piece if s > 0.0 else MeshKit.flip(piece), color.lightened(0.07), 0.0085)
					k.stroke(coat, [Vector2(s * 0.05, 0.4), Vector2(s * 0.068, 0.332), Vector2(s * 0.05, 0.318), Vector2(s * 0.058, 0.3), Vector2(s * 0.016, 0.1)], 0.0036, color.darkened(0.4), 0.0095, 0.8)
					k.stroke(coat, [Vector2(s * 0.066, hem + 0.108), Vector2(s * 0.12, hem + 0.112)], 0.02, color.darkened(0.3), 0.0085, 1.0)
					k.stroke(coat, [Vector2(s * 0.064, hem + 0.123), Vector2(s * 0.12, hem + 0.127)], 0.0045, color.lightened(0.12), 0.0095, 1.0)
					HumanParts._fold(k, coat, [Vector2(s * 0.126, 0.225), Vector2(s * 0.1, 0.176), Vector2(s * 0.09, 0.1)], color, -1.0, 0.0085)
				k.ball(coat.point(Vector2(0.012, 0.072), -1.0) + Vector3(0, 0, -0.009), Vector3(0.009, 0.009, 0.005), BRASS, V, 8)
				HumanParts._back(k, coat, color, 0.009, folds)
				HumanParts._seam(k, coat, [Vector2(0, 0.408), Vector2(0.002, 0.2), Vector2(0, hem + 0.09)], color, 1.0, 0.009)
				if not short:
					k.stroke(coat, [Vector2(0, hem + 0.09), Vector2(0.002, hem + 0.04), Vector2(0.004, hem)], 0.009, dark.darkened(0.35), 0.0095, 0.35, 1.0)
				if options.get("accessory", "") != "register":
					k.stroke(coat, [Vector2(-0.104, 0.262), Vector2(-0.068, 0.258)], 0.012, color.darkened(0.34), 0.0085, 0.9)
					k.decal(coat, [Vector2(-0.1, 0.266), Vector2(-0.09, 0.285), Vector2(-0.083, 0.272), Vector2(-0.076, 0.281), Vector2(-0.071, 0.264)], WHITE, 0.0095)
				_stand(k, nk, dark, Vector2(130, 116), 0.444)
		"hoodie":
			var hem := -0.008 if short else -0.074
			var body_ := _garment(k, t, color, hem, 0.415, [0.016, 0.034, 0.022, 0.015], [[-9.0, hem + 0.030, color.darkened(0.14)]])
			if not short:
				var pocket: PackedVector2Array = [Vector2(-0.066, 0.075), Vector2(0.066, 0.075), Vector2(0.094, -0.002), Vector2(0.086, -0.038), Vector2(-0.086, -0.038), Vector2(-0.094, -0.002)]
				k.decal(body_, pocket, color.darkened(0.06), 0.003)
				for s: float in [-1.0, 1.0]:
					k.stroke(body_, [Vector2(s * 0.066, 0.075), Vector2(s * 0.094, -0.002)], 0.0055, color.darkened(0.28), 0.004, 0.8)
				k.stroke(body_, [Vector2(-0.066, 0.075), Vector2(0.066, 0.075)], 0.004, color.darkened(0.24), 0.004, 0.8)
			for s: float in [-1.0, 1.0]:
				var from := body_.point(Vector2(s * 0.026, 0.390), -1.0) + Vector3(0, 0, -0.006)
				var to := body_.point(Vector2(s * 0.030, 0.320), -1.0) + Vector3(0, 0, -0.008)
				k.tube([from, from.lerp(to, 0.5) + Vector3(0, 0, -0.003), to], [0.0038, 0.0038, 0.0038], color.lightened(0.38), 1.0, Vector3.BACK, 6, 2)
				k.ball(to, Vector3(0.005, 0.008, 0.005), color.lightened(0.45), V, 8)
				HumanParts._crease(k, body_, [Vector2(s * 0.13, 0.225), Vector2(s * 0.1, 0.17), Vector2(s * 0.09, 0.105)], color)
			HumanParts._back(k, body_, color, 0.003, folds)
			_hood(k, t, color, nk, 0.02)
		"vest":
			var tee := _garment(k, t, accent, -0.02 if short else -0.062, 0.415, [0.012, 0.014, 0.005, 0.004], [], 24)
			_neckline(k, tee, skin, accent.darkened(0.25), nk)
			# Subtle muted olive chest emblem on the inner tee.
			for row_y: float in [0.248, 0.228]:
				k.stroke(tee, [Vector2(-0.022, row_y), Vector2(0.022, row_y)], 0.005, accent.darkened(0.18), 0.0034, 0.8)
			var hem := -0.032
			var spread := Vector2(154, 144)
			var olive_trim := accent.lightened(0.08)
			var coat := _coat(k, t, color, hem, 0.410, [0.024, 0.026, 0.018, 0.012],
				[[-9.0, hem + 0.022, dark], [0.345, 9.0, olive_trim]], spread, 0.014)
			_piping(k, coat, spread, Color("3c362e"), 0.0058)
			_stand(k, nk, olive_trim, Vector2(146, 134), 0.448)
			for s: float in [-1.0, 1.0]:
				for pocket: Array in [[0.086, 0.252, 0.062, 0.060, 0.016, olive_trim], [0.090, 0.068, 0.076, 0.080, 0.022, dark]]:
					var p: Vector3 = coat.point(Vector2(s * pocket[0], pocket[1]), -1.0) + Vector3(0, 0, -0.013)
					var turn := Vector3(0, s * -16.0, 0)
					k.rbox(p, Vector3(pocket[2], pocket[3], pocket[4]), 0.006, color.lightened(0.04), turn)
					k.rbox(p + Vector3(0, pocket[3] * 0.36, -0.005), Vector3(pocket[2] + 0.005, pocket[3] * 0.32, 0.009), 0.004, pocket[5], turn)
					k.ball(p + Vector3(0, pocket[3] * 0.28, -0.012), Vector3(0.005, 0.005, 0.004), Color("3a352e"), V, 6)
			HumanParts._back(k, coat, color, 0.01, folds, 0.34)
			HumanParts._seam(k, coat, [Vector2(-0.13, 0.32), Vector2(0, 0.312), Vector2(0.13, 0.32)], color, 1.0, 0.010)
		_:
			var hem := -0.008 if short else -0.1
			var coat := _garment(k, t, color, hem, 0.418, [0.022, 0.02, 0.014, 0.011], [], 26, true)
			k.form(closed(worn(t, -0.002, 0.038, 0.0245)), INK, FLAT, 1, [], 26)
			k.ball(coat.point(Vector2(0, 0.018), -1.0) + Vector3(0, 0, -0.007), Vector3(0.018, 0.015, 0.008), BRASS, V, 10)
			k.stroke(coat, [Vector2(0, 0.405), Vector2(0, 0.2), Vector2(0, 0.045)], 0.009, dark, 0.003, 1.0)
			for s: float in [-1.0, 1.0]:
				HumanParts._crease(k, coat, [Vector2(s * 0.108, 0.086), Vector2(s * 0.07, 0.062), Vector2(s * 0.03, 0.067)], color)
				HumanParts._crease(k, coat, [Vector2(s * 0.128, 0.22), Vector2(s * 0.1, 0.18), Vector2(s * 0.085, 0.12)], color)
			HumanParts._back(k, coat, color, 0.0025, folds)
			HumanParts._seam(k, coat, [Vector2(-0.118, 0.318), Vector2(-0.05, 0.298), Vector2(0.05, 0.298), Vector2(0.118, 0.318)], color)
			for i in 4:
				k.ball(coat.point(Vector2(0.022, 0.355 - i * 0.078), -1.0) + Vector3(0, 0, -0.002), Vector3.ONE * 0.009, BRASS, V, 8)
			k.stroke(coat, [Vector2(-0.092, 0.27), Vector2(-0.05, 0.268)], 0.019, light, 0.004, 1.0)
			_stand(k, nk, dark, Vector2(172, 166), 0.45)
			for s: float in [-1.0, 1.0]:
				k.stroke(coat, [Vector2(s * 0.012, 0.412), Vector2(s * 0.04, 0.408)], 0.011, light, 0.0145, 1.0)
	var worn_belt: String = options.get("belt", "")
	if worn_belt != "":
		var loose := {"jacket": 0.034, "hoodie": 0.04, "vest": 0.026, "blazer": 0.026, "tshirt": 0.028}
		belt(k, t, worn_belt, accent, 0.012 if short else float(loose.get(kind, 0.028)), 0.018 if short else (-0.044 if kind == "vest" else -0.03))


# --- hips ---

## The seat of trousers, shorts or what is under a skirt, in the space of the hips: the trunk carried on down
## to the crotch. `under` a skirt it is drawn in, so that it never shows through the pleats.
static func pelvis(k: MeshKit, bottom: Color, body: String, build: String, under := false) -> void:
	var fem := body == "f" and build != "child"
	var t := trunk(body, build)
	var rows := [[-0.09, 0.062, 0.046, 0.06, 2.2], [-0.058, 0.114, 0.072, 0.097 if fem else 0.09, 2.5]]
	for given: Array in worn(t, -0.03, 0.03, 0.007):
		given[0] += 0.03
		rows.append(given)
	if under:
		for given: Array in rows:
			for c: int in [1, 2, 3]:
				given[c] *= 0.88
	var s := closed(rows, 0.006, 0.004)
	var seat := k.form(s, bottom, FLAT, 2, tones(s, bottom, [[0.036, 9.0, bottom.darkened(0.14)]]), 24)
	for side: float in [-1.0, 1.0]: # back pockets
		k.stroke(seat, [Vector2(side * 0.032, -0.004), Vector2(side * 0.036, -0.042), Vector2(side * 0.058, -0.05), Vector2(side * 0.08, -0.042), Vector2(side * 0.084, -0.004)], 0.0034, bottom.darkened(0.36), 0.0024, 0.8, 1.0)
	HumanParts._seam(k, seat, [Vector2(0, 0.045), Vector2(0, -0.02), Vector2(0, -0.07)], bottom)
	k.stroke(seat, [Vector2(0.004, 0.03), Vector2(0.012, -0.01), Vector2(0.006, -0.04)], 0.003, bottom.darkened(0.3), 0.0024, 0.8)


# --- arms ---

## Where a sleeve gathers above the elbow. Folds are in the cut of the cloth, as rolls a hand could feel: a few
## sections that stand out and go in again, which show in the outline and take the light, and cost a ring each.
const ROLLS: Array = [-0.19, -0.172, -0.154]


static func upper(k: MeshKit, kind: String, color: Color, skin: Color, accent: Color, fem: bool, trim := WHITE, pattern := 0) -> void:
	var slim := 0.84 if fem else 1.0
	var sleeve: MeshKit.LoftSurf
	var cloth := color
	match kind:
		"tshirt", "vest":
			cloth = accent if kind == "vest" else color
			k.form(closed(worn(UPPER, -0.246, -0.08, 0.0, null, slim), 0.004, 0.004), skin, FLAT, 2, [], 14)
			var s := closed(worn(UPPER, -0.126, 0.014, [[-0.126, 0.014], [-0.02, 0.009], [0.014, 0.004]], null, slim, [-0.11]), 0.003, 0.008)
			k.form(s, cloth, FLAT, 2, tones(s, cloth, [[-9.0, -0.11, cloth.lerp(CREAM, 0.6) if kind == "tshirt" else cloth.darkened(0.18)]]), 16)
			return
		"jacket":
			var yoke := NAVY if color.get_luminance() > 0.2 else color.darkened(0.35)
			if pattern == 3: # Rin's pastel-pink bomber sleeve with lavender-purple upper-arm band
				var s := closed(worn(UPPER, -0.246, 0.014, [[-0.246, 0.015], [-0.205, 0.015], [-0.19, 0.0205], [-0.172, 0.0135], [-0.154, 0.018], [-0.1, 0.016], [-0.02, 0.009], [0.014, 0.005]], null, slim, [-0.132, -0.124, -0.072, -0.064] + ROLLS), 0.004, 0.008)
				sleeve = k.form(s, color, FLAT, 2, tones(s, color, [[-0.132, -0.124, WHITE], [-0.124, -0.072, trim], [-0.072, -0.064, WHITE]]), 16)
			elif pattern == 4: # Pipo's charcoal upper sleeve meeting deep petrol-teal mid-arm
				var s := closed(worn(UPPER, -0.246, 0.014, [[-0.246, 0.016], [-0.205, 0.016], [-0.19, 0.021], [-0.172, 0.014], [-0.154, 0.019], [-0.1, 0.017], [-0.02, 0.010], [0.014, 0.005]], null, slim, [-0.118] + ROLLS), 0.004, 0.008)
				sleeve = k.form(s, color, FLAT, 2, tones(s, color, [[-0.118, 9.0, trim]]), 16)
			elif pattern in [0, 1]: # Varsity three-block sleeve: dark shoulder cap -> white mid-upper band -> main colour
				cloth = Color("cf2d28") if color.to_html(false) == "e2543b" else color
				var cap_dark := Color("222733")
				var s := closed(worn(UPPER, -0.246, 0.014, [[-0.246, 0.015], [-0.205, 0.015], [-0.19, 0.0205], [-0.172, 0.0135], [-0.154, 0.018], [-0.1, 0.016], [-0.02, 0.009], [0.014, 0.005]], null, slim, [-0.130, -0.044] + ROLLS), 0.004, 0.008)
				sleeve = k.form(s, cloth, FLAT, 2, tones(s, cloth, [[-0.130, -0.044, trim], [-0.044, 9.0, cap_dark]]), 16)
			else:
				var s := closed(worn(UPPER, -0.246, 0.014, [[-0.246, 0.015], [-0.205, 0.015], [-0.19, 0.0205], [-0.172, 0.0135], [-0.154, 0.018], [-0.1, 0.016], [-0.02, 0.009], [0.014, 0.005]], null, slim, [-0.066, -0.045] + ROLLS), 0.004, 0.008)
				sleeve = k.form(s, color, FLAT, 2, tones(s, color, [[-0.066, -0.045, yoke], [-0.045, 9.0, trim]]), 16)
		_:
			cloth = CREAM if kind == "apron" else color
			var loose: float = {"hoodie": 0.016, "blazer": 0.009}.get(kind, 0.011)
			var s := closed(worn(UPPER, -0.246, 0.014, [[-0.246, loose], [-0.205, loose], [-0.19, loose * 1.3], [-0.172, loose * 0.85], [-0.154, loose * 1.15], [-0.02, loose * 0.85], [0.014, 0.005]], null, slim, ROLLS), 0.004, 0.008)
			sleeve = k.form(s, cloth, FLAT, 2, [], 16)
	# The crook of the elbow and one pull from the armpit: few folds, drawn clean.
	HumanParts._crease(k, sleeve, [Vector2(-0.03, -0.196), Vector2(0.0, -0.18), Vector2(0.03, -0.192)], cloth, -1.0, 0.007)
	HumanParts._crease(k, sleeve, [Vector2(-0.028, -0.02), Vector2(-0.03, -0.06), Vector2(-0.016, -0.1)], cloth, -1.0, 0.006)
	HumanParts._crease(k, sleeve, [Vector2(0.026, -0.15), Vector2(0.004, -0.172), Vector2(-0.02, -0.168)], cloth, 1.0, 0.006)


static func fore(k: MeshKit, kind: String, color: Color, skin: Color, accent: Color, rolled: bool, watch: bool, fem: bool, pattern := 0, wristband := false) -> void:
	var slim := 0.84 if fem else 1.0
	var dark := color.darkened(0.22)
	k.form(closed(worn(FORE, -0.212, 0.022, 0.0, null, slim), 0.003, 0.01), skin, FLAT, 2, [], 14)
	var wrist := k.base
	k.base = wrist * MeshKit.at(Vector3(0, -0.032, 0), V, Vector3(0.86, 0.86, 0.84))
	HumanParts._hand(k, skin, fem)
	k.base = wrist
	if watch:
		HumanParts._watch_band(k, wristband)
	elif wristband:
		k.form(closed(worn(FORE, -0.184, -0.164, 0.0042, null, slim), 0.002, 0.002), Color("22252e"), FLAT, 1, [], 14)
	var cuff := -0.15 if watch else -0.186
	var sleeve: MeshKit.LoftSurf
	var cloth := color
	match "rolled" if rolled or kind == "apron" else kind:
		"rolled": # turned up over the elbow, the lining showing
			cloth = CREAM if kind == "apron" else color
			var lining := Color("8496b8") if (kind == "blazer" and pattern == 3) else (cloth.lerp(CREAM, 0.6) if kind != "apron" else cloth.darkened(0.08))
			var s := closed(worn(FORE, -0.088, 0.022, [[-0.088, 0.017], [-0.052, 0.019], [-0.044, 0.012], [0.022, 0.011]], null, slim, [-0.050]), 0.003, 0.01)
			k.form(s, cloth, FLAT, 2, tones(s, cloth, [[-9.0, -0.050, lining]]), 16)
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
			sleeve = k.form(s, cloth, FLAT, 2, tones(s, cloth, marks), 16)
		"hoodie":
			var rib := color.darkened(0.14)
			var s := closed(worn(FORE, cuff, 0.022, [[cuff, 0.006], [cuff + 0.024, 0.007], [cuff + 0.036, 0.0215], [cuff + 0.056, 0.0145], [cuff + 0.074, 0.0195], [cuff + 0.094, 0.015], [-0.03, 0.016], [0.022, 0.012]], null, slim, [cuff + 0.027, cuff + 0.036, cuff + 0.056, cuff + 0.074, cuff + 0.094]), 0.003, 0.01)
			sleeve = k.form(s, color, FLAT, 2, tones(s, color, [[-9.0, cuff + 0.027, rib]]), 16)
		"blazer": # a finger of shirt cuff under the hem
			var s := closed(worn(FORE, cuff, 0.022, [[cuff, 0.005], [cuff + 0.012, 0.0055], [cuff + 0.015, 0.011], [0.022, 0.0095]], null, slim, [cuff + 0.0135]), 0.003, 0.01)
			sleeve = k.form(s, color, FLAT, 2, tones(s, color, [[-9.0, cuff + 0.0135, WHITE]]), 16)
		_:
			var s := closed(worn(FORE, cuff, 0.022, [[cuff, 0.0115], [0.022, 0.0105]], null, slim, [cuff + 0.024]), 0.003, 0.01)
			sleeve = k.form(s, color, FLAT, 2, tones(s, color, [[-9.0, cuff + 0.024, dark]]), 16)
	if sleeve:
		HumanParts._crease(k, sleeve, [Vector2(0.03, -0.008), Vector2(0.008, -0.034), Vector2(-0.01, -0.07)], cloth, -1.0, 0.0065)
		HumanParts._crease(k, sleeve, [Vector2(-0.024, cuff + 0.066), Vector2(0.0, cuff + 0.054), Vector2(0.022, cuff + 0.062)], cloth, 1.0, 0.006)


# --- legs ---

## `kind`: "trousers", "short", or bare for a skirt. `skin` is what the leg shows where it is not covered.
## `stocking`: optional thigh-high stocking colour leaving bare mid-thigh skin above it (zettai ryouiki).
static func thigh(k: MeshKit, bottom: Color, kind: String, skin: Color, fem: bool, cargo: bool, stocking := Color.TRANSPARENT, tech_straps := false) -> void:
	var table: Array = THIGH.f if fem else THIGH.m
	if kind != "trousers":
		if stocking.a > 0.0:
			var s_leg := closed(worn(table, -0.4, 0.034, 0.0, null, 1.0, [-0.255, -0.242]), 0.004, 0.012)
			k.form(s_leg, skin, FLAT, 2, tones(s_leg, skin, [[-9.0, -0.255, stocking], [-0.255, -0.242, stocking.darkened(0.22)]]), 18)
		else:
			k.form(closed(worn(table, -0.4, 0.034, 0.0), 0.004, 0.012), skin, FLAT, 2, [], 18)
		if kind == "short":
			var hem := -0.232 if not fem else -0.132
			var s := closed(worn(table, hem, 0.034, [[hem, 0.025 if not fem else 0.018], [-0.05, 0.017 if not fem else 0.013], [0.034, 0.006]], null, 1.0, [hem + 0.02]), 0.004, 0.012)
			var short := k.form(s, bottom, FLAT, 2, tones(s, bottom, [[-9.0, hem + 0.02, bottom.darkened(0.14)]]), 18)
			HumanParts._pocket(k, short, bottom)
			HumanParts._crease(k, short, [Vector2(-0.046, -0.07), Vector2(-0.012, -0.108), Vector2(0.024, -0.12)], bottom, -1.0)
			if cargo:
				_cargo(k, row(table, hem + 0.08)[1] + 0.022, hem + 0.08, bottom, false)
		return
	var baggy := 0.021 if tech_straps else (0.009 if fem else 0.014)
	var s := closed(worn(table, -0.4, 0.034, [[-0.4, baggy], [-0.2, baggy * 1.05], [0.0, 0.010 if fem else 0.012], [0.034, 0.005]]), 0.004, 0.012)
	var leg := k.form(s, bottom, FLAT, 2, [], 18)
	HumanParts._pocket(k, leg, bottom)
	HumanParts._crease(k, leg, [Vector2(-0.05, -0.055), Vector2(-0.016, -0.094), Vector2(0.026, -0.11)], bottom, -1.0, 0.0075)
	HumanParts._crease(k, leg, [Vector2(0.036, -0.3), Vector2(0.01, -0.328), Vector2(-0.02, -0.332)], bottom, 1.0, 0.0075)
	HumanParts._crease(k, leg, [Vector2(-0.03, -0.325), Vector2(0.0, -0.345), Vector2(0.03, -0.335)], bottom, -1.0, 0.006)
	if cargo:
		var out_x: float = row(table, -0.21)[1] + baggy * 0.92
		_cargo(k, out_x, -0.21, bottom, tech_straps)
		if tech_straps:
			# Front vertical techwear webbing strap with silver buckle + dangling outer cargo strap ribbon.
			var strap_col := bottom.darkened(0.28)
			k.stroke(leg, [Vector2(0.008, -0.02), Vector2(0.010, -0.15), Vector2(0.012, -0.26)], 0.013, strap_col, 0.0034, 0.95)
			var b_pt := leg.point(Vector2(0.010, -0.115), -1.0) + Vector3(0, 0, -0.005)
			k.rbox(b_pt, Vector3(0.020, 0.024, 0.006), 0.002, Color("c8d0dc"))
			k.rbox(b_pt + Vector3(0, 0, -0.001), Vector3(0.012, 0.015, 0.006), 0.001, strap_col)
			k.tube([Vector3(out_x + 0.008, -0.245, 0.006), Vector3(out_x + 0.020, -0.325, 0.010), Vector3(out_x + 0.016, -0.395, 0.016)],
				[0.0075, 0.0075, 0.0065], strap_col, 0.25, Vector3.RIGHT, 6, 2)
		else:
			for y: float in [-0.3, -0.32]:
				k.form(closed(worn(table, y - 0.012, y, 0.0165), 0.002, 0.002), bottom.lightened(0.16), FLAT, 1, [], 14)


## A bellows pocket on the outside of a leg.
static func _cargo(k: MeshKit, out: float, y: float, bottom: Color, tech := false) -> void:
	k.rbox(Vector3(out, y, 0.004), Vector3(0.026, 0.098, 0.082), 0.007, bottom.lightened(0.05))
	k.rbox(Vector3(out + 0.003, y + 0.036, 0.004), Vector3(0.026, 0.032, 0.086), 0.006, bottom.darkened(0.16))
	k.ball(Vector3(out + 0.015, y + 0.028, 0.004), Vector3(0.004, 0.006, 0.006), Color("c4ccd8") if tech else BRASS, V, 6)


## `covered`: by a trouser leg. `sock`: a short sock on a bare leg (`sock_tone` overrides default white-with-stripe; `full_stocking` covers the whole shin up into the thigh-high).
static func shin(k: MeshKit, bottom: Color, shoes: Color, skin: Color, covered: bool, footwear: String, fem: bool, sock: bool, sock_tone := Color.TRANSPARENT, baggy := false, full_stocking := false) -> void:
	var slim := 0.93 if fem else 1.0
	if covered:
		k.form(closed(worn(SHIN, -0.378, -0.3, 0.0, null, slim), 0.003, 0.003), skin, FLAT, 1, [], 12)
		# Tapered cinched cuff above high-tops for techwear cargo pants, or natural break over trainers/boots.
		var low := -0.305 if footwear == "hightops" else -0.338
		var ease_w := 0.018 if baggy else (0.007 if fem else 0.012)
		var s := closed(worn(SHIN, low, 0.028, [[low, 0.011 if footwear == "hightops" else 0.017], [low + 0.020, 0.019 + ease_w * 0.4], [low + 0.042, 0.013 + ease_w * 0.5], [low + 0.066, 0.017 + ease_w * 0.5], [-0.13, ease_w], [0.0, ease_w + 0.003], [0.028, 0.006]], null, slim, [low + 0.015, low + 0.020, low + 0.042, low + 0.066]), 0.004, 0.012)
		var leg := k.form(s, bottom, FLAT, 2, tones(s, bottom, [[-9.0, low + 0.015, bottom.darkened(0.14)]]), 18)
		HumanParts._crease(k, leg, [Vector2(-0.034, low + 0.072), Vector2(0.0, low + 0.052), Vector2(0.034, low + 0.068)], bottom, -1.0, 0.0075)
		HumanParts._crease(k, leg, [Vector2(0.03, -0.03), Vector2(0.0, -0.05), Vector2(-0.028, -0.044)], bottom, 1.0, 0.007)
	else:
		if full_stocking and sock_tone.a > 0.0:
			k.form(closed(worn(SHIN, -0.378, 0.028, 0.0, null, slim), 0.003, 0.012), sock_tone, FLAT, 2, [], 16)
		elif sock_tone.a > 0.0:
			var top_y := -0.205 if footwear == "boots" else -0.288
			var s := closed(worn(SHIN, -0.378, 0.028, [[top_y - 0.004, 0.003], [top_y + 0.004, 0.0]], null, slim, [top_y - 0.010, top_y]), 0.003, 0.012)
			k.form(s, skin, FLAT, 2, tones(s, skin, [[-9.0, top_y - 0.010, sock_tone], [top_y - 0.010, top_y, sock_tone.darkened(0.12)]]), 16)
		else:
			var s := closed(worn(SHIN, -0.378, 0.028, 0.0, null, slim, [-0.302, -0.294]), 0.003, 0.012)
			k.form(s, skin, FLAT, 2, tones(s, skin, [[-9.0, -0.302, WHITE], [-0.302, -0.294, VERMILION]]) if sock else [], 16)
	match footwear:
		"boots":
			_boot(k, shoes, fem and covered)
		"hightops":
			_hightop(k, shoes)
		"loafers":
			_loafer(k, shoes)
		_:
			_trainer(k, shoes)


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


## Laced work/hiking boot, or sleek strapped ankle boot when `sleek` is true.
static func _boot(k: MeshKit, shoes: Color, sleek := false) -> void:
	var sole := Color("3b291d")
	var s := closed([[-0.09, 0.026, 0.026, 0.034, 2.4, 0, 0.052], [-0.055, 0.037, 0.031, 0.056, 2.6, 0, 0.052],
		[0.0, 0.040, 0.031, 0.064, 2.6, 0, 0.052], [0.045, 0.042, 0.029, 0.046, 2.5, -0.001, 0.05],
		[0.09, 0.045, 0.027, 0.031, 2.6, -0.003, 0.048], [0.128, 0.043, 0.025, 0.025, 2.6, -0.005, 0.046],
		[0.152, 0.031, 0.021, 0.017, 2.4, -0.007, 0.042]], 0.006, 0.012)
	var foot := k.form(s, shoes, _last(), 2, tones(s, shoes, [[0.1, 9.0, shoes.darkened(0.14)]]), 16)
	var top_y := -0.278 if sleek else -0.238
	var shaft := closed([[-0.335, 0.041, 0.044, 0.042, 2.3, 0, 0.004], [-0.295, 0.043, 0.045, 0.044, 2.3, 0, 0.004],
		[top_y - 0.014, 0.046, 0.048, 0.047, 2.3, 0, 0.004], [top_y, 0.047, 0.049, 0.048, 2.3, 0, 0.004]], 0.004, 0.003)
	k.form(shaft, shoes, FLAT, 2, tones(shaft, shoes, [[top_y - 0.018, 9.0, shoes.darkened(0.28)]]), 16)
	if sleek:
		for y: float in [-0.318, -0.292]:
			k.torus(MeshKit.at(Vector3(0, y, 0.004), V), 0.044, 0.0045, shoes.darkened(0.24), 0.96, 1.04, 16)
			k.rbox(Vector3(0.043, y, 0.004), Vector3(0.006, 0.012, 0.012), 0.002, BRASS)
	else:
		var lace_col := Color("4a3525") if shoes.get_luminance() > 0.25 else CREAM
		_laces(k, foot, 0.03, 0.02, 3, lace_col)
		for i in 3:
			var y := -0.272 - i * 0.022
			k.tube([Vector3(-0.02, y, -0.046), Vector3(0, y - 0.004, -0.050), Vector3(0.02, y, -0.046)], [0.0034, 0.0036, 0.0034], lace_col, 1.0, Vector3.UP, 6, 2)
	HumanParts._sole(k, 0.049 if not sleek else 0.045, 0.024 if not sleek else 0.020, sole, sole.darkened(0.2))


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
