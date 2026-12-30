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
		[0.376, 0.122, 0.058, 0.070, 2.6],
		[0.404, 0.074, 0.046, 0.056, 2.2],
		[0.428, 0.046, 0.040, 0.046, 2.0]],
	"f": [
		[-0.062, 0.122, 0.078, 0.092, 2.3],
		[-0.030, 0.138, 0.082, 0.100, 2.4],
		[0.025, 0.124, 0.076, 0.088, 2.3],
		[0.088, 0.097, 0.064, 0.066, 2.2],
		[0.160, 0.105, 0.074, 0.070, 2.3],
		[0.215, 0.117, 0.097, 0.076, 2.6],
		[0.262, 0.123, 0.095, 0.080, 2.6],
		[0.305, 0.129, 0.078, 0.080, 2.7],
		[0.345, 0.127, 0.064, 0.072, 2.9],
		[0.376, 0.100, 0.050, 0.060, 2.5],
		[0.404, 0.060, 0.040, 0.048, 2.2],
		[0.428, 0.038, 0.035, 0.040, 2.0]],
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


## Round neck of a shirt: the skin it leaves bare and its ribbed edge.
static func _neckline(k: MeshKit, shirt: MeshKit.LoftSurf, skin: Color, trim: Color, nk: float) -> void:
	var w := nk - 0.012
	k.decal(shirt, [Vector2(-w, 0.428), Vector2(w, 0.428), Vector2(w * 0.66, 0.408), Vector2(0.0, 0.401), Vector2(-w * 0.66, 0.408)], skin, 0.0034)
	k.stroke(shirt, [Vector2(-w - 0.004, 0.425), Vector2(-w * 0.68, 0.404), Vector2(0.0, 0.397), Vector2(w * 0.68, 0.404), Vector2(w + 0.004, 0.425)], 0.0065, trim, 0.0042, 1.0)


## Collar standing round the neck, open in front as far as `spread` leaves it.
static func _stand(k: MeshKit, nk: float, tone: Color, spread: Vector2, high := 0.456) -> void:
	k.shell([[0.396, nk + 0.036, nk + 0.026, nk + 0.030, 2.2], [0.426, nk + 0.023, nk + 0.016, nk + 0.02, 2.1], [high, nk + 0.022, nk + 0.017, nk + 0.019, 2.0]],
			tone, 0.0, spread, 0.011, 3, [], 18)


## A hood thrown back: its edge stands round the neck as a soft collar, open at the throat, and the rest of it
## lies in a bag between the shoulder blades.
static func _hood(k: MeshKit, t: Array, color: Color, nk: float, ease: float) -> void:
	k.shell([[0.38, nk + 0.052, nk + 0.036, nk + 0.056, 2.2, 0.0, 0.012], [0.416, nk + 0.05, nk + 0.03, nk + 0.066, 2.1, 0.0, 0.014],
			[0.45, nk + 0.034, nk + 0.018, nk + 0.052, 2.0, 0.0, 0.016]], color, 0.0, Vector2(160, 124), 0.022, 3, [], 20)
	var back := row(t, 0.35)[3] + ease
	k.ball(Vector3(0, 0.36, back + 0.018), Vector3(0.078, 0.066, 0.034), color, Vector3(18, 0, 0), 14)
	k.ball(Vector3(0, 0.404, back + 0.03), Vector3(0.05, 0.022, 0.024), color.darkened(0.3), Vector3(24, 0, 0), 10)


## A belt outside what is worn, with what hangs from it: "pouch" is a courier's bag on the hip, "tools" a row of
## holsters.
static func belt(k: MeshKit, t: Array, kind: String, accent: Color, girth: float, high := -0.03) -> void:
	var hide := Color("5a4636")
	var ring := closed(worn(t, high - 0.026, high, girth))
	k.form(ring, hide, FLAT, 1, [], 26)
	var mid := row(t, high - 0.013)
	var front := mid[2] + girth
	k.rbox(Vector3(0, high - 0.013, -front - 0.002), Vector3(0.03, 0.032, 0.01), 0.004, BRASS)
	if kind == "pouch":
		k.rbox(Vector3(-(mid[1] + girth) * 0.72, high - 0.05, -front * 0.62), Vector3(0.094, 0.082, 0.05), 0.02, accent, Vector3(0, 38, 0), Vector2(0.9, 0.9))
		k.rbox(Vector3(-(mid[1] + girth) * 0.76, high - 0.03, -front * 0.66), Vector3(0.098, 0.036, 0.054), 0.014, accent.darkened(0.16), Vector3(0, 38, 0))
		k.rbox(Vector3(-(mid[1] + girth) * 0.86, high - 0.044, -front * 0.82), Vector3(0.02, 0.016, 0.01), 0.003, BRASS, Vector3(0, 38, 0))
	else:
		for s: float in [-1.0, 1.0]:
			var x: float = s * (mid[1] + girth) * 0.9
			k.rbox(Vector3(x, high - 0.062, 0.012), Vector3(0.04, 0.092, 0.07), 0.012, hide.lightened(0.1), Vector3(0, 0, s * 4))
			k.rbox(Vector3(x + s * 0.004, high - 0.032, 0.012), Vector3(0.042, 0.03, 0.074), 0.01, hide.darkened(0.15), Vector3(0, 0, s * 4))
		# A wrench and a screwdriver in the holster of the right hip.
		var hx: float = (mid[1] + girth) * 0.9 + 0.008
		k.tube([Vector3(hx, high - 0.03, -0.006), Vector3(hx + 0.004, high + 0.034, -0.008)], [0.006, 0.006], Color("8a97a3"), 1.0, Vector3.BACK, 6, 1)
		k.tube([Vector3(hx, high - 0.03, 0.026), Vector3(hx + 0.004, high + 0.026, 0.03)], [0.008, 0.0085], accent, 1.0, Vector3.BACK, 7, 1)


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
			if pattern == 2: # zipped to the chin: a track top
				var hem := -0.004 if short else -0.082
				var track := _garment(k, t, color, hem, 0.428, [0.012, 0.026, 0.016, 0.011], [[-9.0, hem + 0.032, yoke], [0.3, 9.0, trim]])
				k.stroke(track, [Vector2(0, 0.42), Vector2(0, 0.2), Vector2(0, hem + 0.006)], 0.0075, color.darkened(0.34), 0.0034, 1.0)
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
			else: # open over a white tee
				var tee := _garment(k, t, WHITE, -0.02 if short else -0.058, 0.428, [0.012, 0.012, 0.003, 0.003], [], 24)
				_neckline(k, tee, skin, yoke.lerp(WHITE, 0.18), nk)
				HumanParts._crease(k, tee, [Vector2(-0.03, 0.15), Vector2(0.004, 0.133), Vector2(0.034, 0.145)], Color("dfe4ee"), -1.0, 0.0065)
				var hem := -0.002 if short else -0.086
				var spread := Vector2(158, 150)
				var coat := _coat(k, t, color, hem, 0.414, [0.014, 0.028, 0.017, 0.012], [[-9.0, hem + 0.034, yoke], [0.3, 9.0, trim]], spread)
				_piping(k, coat, spread, WHITE)
				for s: float in [-1.0, 1.0]:
					k.stroke(coat, [Vector2(s * 0.078, 0.072), Vector2(s * 0.12, 0.012)], 0.011, color.darkened(0.32), 0.0085, 1.0)
					k.stroke(coat, [Vector2(s * 0.073, 0.07), Vector2(s * 0.115, 0.01)], 0.005, WHITE, 0.0095, 1.0)
					k.stroke(coat, [Vector2(s * 0.062, 0.302), Vector2(s * 0.132, 0.3)], 0.0055, yoke, 0.0085, 0.6)
				HumanParts._back(k, coat, color, 0.009, folds, 0.3)
				k.stroke(coat, [Vector2(-0.136, 0.3), Vector2(0, 0.298), Vector2(0.136, 0.3)], 0.0055, yoke, 0.0085, 0.6, 1.0)
				if pattern == 1: # three bars across the back
					for i in 3:
						k.stroke(coat, [Vector2(-0.056 + i * 0.042, 0.135), Vector2(-0.038 + i * 0.042, 0.195 + i * 0.01)], 0.016, accent if i == 1 else WHITE, 0.0095, 0.9, 1.0)
				if hood:
					_hood(k, t, color, nk, 0.014)
				else:
					_stand(k, nk, yoke, Vector2(150, 138))
		"tshirt":
			var hem := -0.012 if short else -0.084
			var cloth := CREAM if pattern == 3 else color
			var marks := []
			if pattern == 1:
				for i in 7:
					marks.append([hem + 0.03 + i * 0.066, hem + 0.063 + i * 0.066, light])
			elif pattern == 3:
				marks = [[0.3, 9.0, color]]
			var tee := _garment(k, t, cloth, hem, 0.428, [0.02, 0.022, 0.01, 0.006], marks, 26, true)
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
			var knitted := accent if pattern == 2 else accent.lerp(CREAM, 0.35)
			var shirt := _garment(k, t, WHITE if pattern == 0 else knitted, -0.02 if short else -0.058, 0.428, [0.012, 0.012, 0.003, 0.003], [], 24)
			if pattern == 0:
				k.decal(shirt, [Vector2(-0.03, 0.428), Vector2(0.03, 0.428), Vector2(0.0, 0.378)], skin, 0.0034)
				k.stroke(shirt, [Vector2(0, 0.376), Vector2(0, 0.25), Vector2(0, 0.07)], 0.03, accent.darkened(0.15), 0.0042, 0.5)
				for s: float in [-1.0, 1.0]:
					k.decal(shirt, [Vector2(s * 0.034, 0.43), Vector2(s * 0.05, 0.4), Vector2(s * 0.006, 0.372)], WHITE, 0.006)
			else: # a roll neck up to the chin
				var roll := closed([[0.4, nk + 0.016, nk + 0.01, nk + 0.014], [0.424, nk + 0.008, nk + 0.004, nk + 0.008], [0.452, nk + 0.0075, nk + 0.004, nk + 0.008]], 0.004, 0.003)
				k.form(roll, knitted, MeshKit.at(Vector3(0, 0, 0.004)), 2, [], 18)
				HumanParts._crease(k, shirt, [Vector2(-0.03, 0.2), Vector2(0.0, 0.185), Vector2(0.032, 0.196)], knitted)
			var hem := 0.004 if short else -0.105
			var spread := Vector2(166, 147)
			var coat := _coat(k, t, color, hem, 0.414, [0.018, 0.019, 0.013, 0.01], [], spread, 0.012, true)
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
			HumanParts._seam(k, coat, [Vector2(0, 0.41), Vector2(0.002, 0.2), Vector2(0, hem + 0.09)], color, 1.0, 0.009)
			if not short:
				k.stroke(coat, [Vector2(0, hem + 0.09), Vector2(0.002, hem + 0.04), Vector2(0.004, hem)], 0.009, dark.darkened(0.35), 0.0095, 0.35, 1.0)
			if options.get("accessory", "") != "register": # a pocket square, where that one wears her pin
				k.stroke(coat, [Vector2(-0.104, 0.262), Vector2(-0.068, 0.258)], 0.012, color.darkened(0.34), 0.0085, 0.9)
				k.decal(coat, [Vector2(-0.1, 0.266), Vector2(-0.09, 0.285), Vector2(-0.083, 0.272), Vector2(-0.076, 0.281), Vector2(-0.071, 0.264)], WHITE, 0.0095)
			_stand(k, nk, dark, Vector2(130, 116), 0.444)
		"hoodie":
			var hem := -0.008 if short else -0.076
			var body_ := _garment(k, t, color, hem, 0.428, [0.016, 0.034, 0.022, 0.015], [[-9.0, hem + 0.032, dark]])
			if not short:
				var pocket: PackedVector2Array = [Vector2(-0.066, 0.08), Vector2(0.066, 0.08), Vector2(0.094, 0.0), Vector2(0.086, -0.036), Vector2(-0.086, -0.036), Vector2(-0.094, 0.0)]
				k.decal(body_, pocket, color.darkened(0.07), 0.003)
				for s: float in [-1.0, 1.0]:
					k.stroke(body_, [Vector2(s * 0.066, 0.08), Vector2(s * 0.094, 0.0)], 0.006, color.darkened(0.3), 0.004, 0.8)
				k.stroke(body_, [Vector2(-0.066, 0.08), Vector2(0.066, 0.08)], 0.004, color.darkened(0.26), 0.004, 0.8)
			for s: float in [-1.0, 1.0]:
				var from := body_.point(Vector2(s * 0.03, 0.392), -1.0) + Vector3(0, 0, -0.006)
				var to := body_.point(Vector2(s * 0.036, 0.29), -1.0) + Vector3(0, 0, -0.008)
				k.tube([from, from.lerp(to, 0.5) + Vector3(0, 0, -0.004), to], [0.0042, 0.0042, 0.0042], WHITE, 1.0, Vector3.BACK, 6, 2)
				k.ball(to, Vector3(0.006, 0.01, 0.006), WHITE, V, 8)
				HumanParts._crease(k, body_, [Vector2(s * 0.13, 0.225), Vector2(s * 0.1, 0.17), Vector2(s * 0.09, 0.105)], color)
			HumanParts._back(k, body_, color, 0.003, folds)
			_hood(k, t, color, nk, 0.02)
		"vest":
			var tee := _garment(k, t, accent, -0.02 if short else -0.066, 0.428, [0.012, 0.014, 0.005, 0.004], [], 24)
			_neckline(k, tee, skin, accent.darkened(0.25), nk)
			var hem := -0.034
			var spread := Vector2(163, 151)
			var coat := _coat(k, t, color, hem, 0.412, [0.026, 0.028, 0.019, 0.012], [[-9.0, hem + 0.02, dark]], spread, 0.014)
			_piping(k, coat, spread, dark, 0.006)
			_stand(k, nk, dark, Vector2(146, 134), 0.45)
			for s: float in [-1.0, 1.0]:
				for pocket: Array in [[0.082, 0.25, 0.06, 0.058, 0.016], [0.086, 0.068, 0.074, 0.076, 0.022]]:
					var p: Vector3 = coat.point(Vector2(s * pocket[0], pocket[1]), -1.0) + Vector3(0, 0, -0.013)
					var turn := Vector3(0, s * -15.0, 0)
					k.rbox(p, Vector3(pocket[2], pocket[3], pocket[4]), 0.006, color.lightened(0.05), turn)
					k.rbox(p + Vector3(0, pocket[3] * 0.38, -0.006), Vector3(pocket[2] + 0.005, pocket[3] * 0.32, 0.009), 0.004, dark, turn)
					k.ball(p + Vector3(0, pocket[3] * 0.3, -0.013), Vector3(0.0055, 0.0055, 0.004), BRASS, V, 6)
			HumanParts._back(k, coat, color, 0.01, folds)
			for y: float in [0.2, 0.17]:
				k.stroke(coat, [Vector2(-0.13, y), Vector2(0, y - 0.002), Vector2(0.13, y)], 0.011, CREAM if y > 0.18 else dark, 0.0105, 0.5, 1.0)
		_:
			var hem := -0.008 if short else -0.1
			var coat := _garment(k, t, color, hem, 0.428, [0.022, 0.02, 0.014, 0.011], [], 26, true)
			k.form(closed(worn(t, -0.002, 0.038, 0.0245)), INK, FLAT, 1, [], 26)
			k.ball(coat.point(Vector2(0, 0.018), -1.0) + Vector3(0, 0, -0.007), Vector3(0.018, 0.015, 0.008), BRASS, V, 10)
			k.stroke(coat, [Vector2(0, 0.41), Vector2(0, 0.2), Vector2(0, 0.045)], 0.009, dark, 0.003, 1.0)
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
				k.stroke(coat, [Vector2(s * 0.012, 0.416), Vector2(s * 0.04, 0.412)], 0.011, light, 0.0145, 1.0)
	var worn_belt: String = options.get("belt", "")
	if worn_belt != "":
		var loose := {"jacket": 0.034, "hoodie": 0.04, "vest": 0.034, "blazer": 0.026, "tshirt": 0.028}
		belt(k, t, worn_belt, accent, 0.012 if short else float(loose.get(kind, 0.028)), 0.018 if short else -0.03)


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


static func upper(k: MeshKit, kind: String, color: Color, skin: Color, accent: Color, fem: bool, trim := WHITE) -> void:
	var slim := 0.84 if fem else 1.0
	var sleeve: MeshKit.LoftSurf
	var cloth := color
	match kind:
		"tshirt", "vest":
			cloth = accent if kind == "vest" else color
			k.form(closed(worn(UPPER, -0.246, -0.07, 0.0, null, slim), 0.004, 0.004), skin, FLAT, 2, [], 14)
			var s := closed(worn(UPPER, -0.114, 0.014, [[-0.114, 0.013], [-0.02, 0.008], [0.014, 0.004]], null, slim, [-0.1]), 0.003, 0.008)
			k.form(s, cloth, FLAT, 2, tones(s, cloth, [[-9.0, -0.1, cloth.lerp(CREAM, 0.6) if kind == "tshirt" else cloth.darkened(0.2)]]), 16)
			return
		"jacket":
			var yoke := NAVY if color.get_luminance() > 0.2 else color.darkened(0.35)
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


static func fore(k: MeshKit, kind: String, color: Color, skin: Color, accent: Color, rolled: bool, watch: bool, fem: bool) -> void:
	var slim := 0.84 if fem else 1.0
	var dark := color.darkened(0.22)
	k.form(closed(worn(FORE, -0.212, 0.022, 0.0, null, slim), 0.003, 0.01), skin, FLAT, 2, [], 14)
	var wrist := k.base
	k.base = wrist * MeshKit.at(Vector3(0, -0.032, 0), V, Vector3(0.86, 0.86, 0.84))
	HumanParts._hand(k, skin, fem)
	k.base = wrist
	if watch:
		HumanParts._watch_band(k)
	var cuff := -0.15 if watch else -0.186
	var sleeve: MeshKit.LoftSurf
	var cloth := color
	match "rolled" if rolled or kind == "apron" else kind:
		"rolled": # turned up over the elbow, the lining showing
			cloth = CREAM if kind == "apron" else color
			var lining := cloth.lerp(CREAM, 0.6) if kind != "apron" else cloth.darkened(0.08)
			var s := closed(worn(FORE, -0.076, 0.022, [[-0.076, 0.016], [-0.046, 0.0175], [-0.04, 0.012], [0.022, 0.011]], null, slim, [-0.043]), 0.003, 0.01)
			k.form(s, cloth, FLAT, 2, tones(s, cloth, [[-9.0, -0.043, lining]]), 16)
		"tshirt":
			if not watch:
				k.form(closed(worn(FORE, -0.186, -0.166, 0.0045, null, slim), 0.002, 0.002), accent, FLAT, 1, [], 12)
		"vest":
			pass
		"jacket", "hoodie": # full above a ribbed cuff
			var rib := color.darkened(0.3) if kind == "jacket" else dark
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
static func thigh(k: MeshKit, bottom: Color, kind: String, skin: Color, fem: bool, cargo: bool) -> void:
	var table: Array = THIGH.f if fem else THIGH.m
	if kind != "trousers":
		k.form(closed(worn(table, -0.4, 0.034, 0.0), 0.004, 0.012), skin, FLAT, 2, [], 18)
		if kind == "short":
			var hem := -0.215 if not fem else -0.15
			var s := closed(worn(table, hem, 0.034, [[hem, 0.024], [-0.05, 0.016], [0.034, 0.006]], null, 1.0, [hem + 0.02]), 0.004, 0.012)
			var short := k.form(s, bottom, FLAT, 2, tones(s, bottom, [[-9.0, hem + 0.02, bottom.darkened(0.14)]]), 18)
			HumanParts._pocket(k, short, bottom)
			HumanParts._crease(k, short, [Vector2(-0.046, -0.07), Vector2(-0.012, -0.108), Vector2(0.024, -0.12)], bottom, -1.0)
			if cargo:
				_cargo(k, row(table, hem + 0.07)[1] + 0.02, hem + 0.07, bottom)
		return
	var s := closed(worn(table, -0.4, 0.034, [[-0.4, 0.014], [-0.2, 0.013], [0.0, 0.011], [0.034, 0.005]]), 0.004, 0.012)
	var leg := k.form(s, bottom, FLAT, 2, [], 18)
	HumanParts._pocket(k, leg, bottom)
	HumanParts._crease(k, leg, [Vector2(-0.05, -0.055), Vector2(-0.016, -0.094), Vector2(0.026, -0.11)], bottom, -1.0, 0.0075)
	HumanParts._crease(k, leg, [Vector2(0.036, -0.3), Vector2(0.01, -0.328), Vector2(-0.02, -0.332)], bottom, 1.0, 0.0075)
	HumanParts._crease(k, leg, [Vector2(-0.03, -0.325), Vector2(0.0, -0.345), Vector2(0.03, -0.335)], bottom, -1.0, 0.006)
	if cargo:
		_cargo(k, row(table, -0.2)[1] + 0.012, -0.2, bottom)
		for y: float in [-0.3, -0.32]: # a strap round the leg under the pocket
			k.form(closed(worn(table, y - 0.012, y, 0.0165), 0.002, 0.002), bottom.lightened(0.16), FLAT, 1, [], 14)


## A bellows pocket on the outside of a leg.
static func _cargo(k: MeshKit, out: float, y: float, bottom: Color) -> void:
	k.rbox(Vector3(out, y, 0.004), Vector3(0.022, 0.088, 0.074), 0.007, bottom.lightened(0.05))
	k.rbox(Vector3(out + 0.003, y + 0.034, 0.004), Vector3(0.022, 0.03, 0.08), 0.006, bottom.darkened(0.16))
	k.ball(Vector3(out + 0.014, y + 0.026, 0.004), Vector3(0.004, 0.006, 0.006), BRASS, V, 6)


## `covered`: by a trouser leg. `sock`: a short sock on a bare leg.
static func shin(k: MeshKit, bottom: Color, shoes: Color, skin: Color, covered: bool, footwear: String, fem: bool, sock: bool) -> void:
	var slim := 0.93 if fem else 1.0
	if covered:
		k.form(closed(worn(SHIN, -0.378, -0.3, 0.0, null, slim), 0.003, 0.003), skin, FLAT, 1, [], 12)
		# The leg breaks over the shoe: two rolls of cloth above the hem.
		var s := closed(worn(SHIN, -0.338, 0.028, [[-0.338, 0.019], [-0.318, 0.021], [-0.298, 0.0135], [-0.276, 0.0185], [-0.254, 0.012], [-0.13, 0.008], [0.0, 0.012], [0.028, 0.006]], null, slim, [-0.324, -0.318, -0.298, -0.276, -0.254]), 0.004, 0.012)
		var leg := k.form(s, bottom, FLAT, 2, tones(s, bottom, [[-9.0, -0.324, bottom.darkened(0.12)]]), 18)
		HumanParts._crease(k, leg, [Vector2(-0.034, -0.262), Vector2(0.0, -0.282), Vector2(0.034, -0.266)], bottom, -1.0, 0.0075)
		HumanParts._crease(k, leg, [Vector2(0.03, -0.03), Vector2(0.0, -0.05), Vector2(-0.028, -0.044)], bottom, 1.0, 0.007)
	else:
		var s := closed(worn(SHIN, -0.378, 0.028, 0.0, null, slim, [-0.302, -0.294]), 0.003, 0.012)
		k.form(s, skin, FLAT, 2, tones(s, skin, [[-9.0, -0.302, WHITE], [-0.302, -0.294, VERMILION]]) if sock else [], 16)
	match footwear:
		"boots":
			_boot(k, shoes)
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


## Low trainer: a toe cap, a padded collar, a tongue under four laces.
static func _trainer(k: MeshKit, shoes: Color) -> void:
	var trim := shoes.darkened(0.28) if shoes.get_luminance() > 0.35 else VERMILION
	var cap := shoes.lightened(0.14) if shoes.get_luminance() < 0.6 else shoes.darkened(0.08)
	var s := closed([[-0.086, 0.024, 0.024, 0.03, 2.4, 0, 0.046], [-0.055, 0.034, 0.03, 0.034, 2.6, 0, 0.046],
		[-0.005, 0.038, 0.03, 0.037, 2.6, 0, 0.046], [0.04, 0.04, 0.028, 0.034, 2.5, -0.001, 0.044],
		[0.085, 0.043, 0.026, 0.024, 2.5, -0.003, 0.04], [0.118, 0.041, 0.023, 0.019, 2.5, -0.005, 0.037],
		[0.144, 0.029, 0.018, 0.012, 2.3, -0.007, 0.032]], 0.006, 0.012)
	var upper_ := k.form(s, shoes, _last(), 2, tones(s, shoes, [[-9.0, -0.06, shoes.darkened(0.16)], [0.1, 9.0, cap]]), 16)
	k.torus(MeshKit.at(Vector3(0, -0.338, 0.014), Vector3(-10, 0, 0)), 0.031, 0.0085, trim, 1.0, 1.22, 16)
	k.plate([Vector2(-0.017, 0), Vector2(0.017, 0), Vector2(0.015, 0.042), Vector2(-0.015, 0.042)], 0.01, WHITE, MeshKit.at(Vector3(0, -0.352, -0.036), Vector3(34, 0, 0)), 2, 0.0035)
	_laces(k, upper_, 0.036, 0.017, 4, WHITE)
	HumanParts._sole(k, 0.045, 0.02, WHITE, shoes.darkened(0.25))


## Laced work boot: the shaft closes over the cuff.
static func _boot(k: MeshKit, shoes: Color) -> void:
	var sole := Color("6b4a34")
	var s := closed([[-0.09, 0.026, 0.026, 0.034, 2.4, 0, 0.052], [-0.055, 0.038, 0.032, 0.058, 2.6, 0, 0.052],
		[0.0, 0.041, 0.032, 0.068, 2.6, 0, 0.052], [0.045, 0.043, 0.03, 0.048, 2.5, -0.001, 0.05],
		[0.09, 0.046, 0.028, 0.032, 2.6, -0.003, 0.048], [0.128, 0.044, 0.026, 0.026, 2.6, -0.005, 0.046],
		[0.152, 0.032, 0.022, 0.018, 2.4, -0.007, 0.042]], 0.006, 0.012)
	var foot := k.form(s, shoes, _last(), 2, tones(s, shoes, [[0.1, 9.0, shoes.darkened(0.14)]]), 16)
	var shaft := closed([[-0.335, 0.042, 0.046, 0.043, 2.3, 0, 0.004], [-0.29, 0.044, 0.046, 0.045, 2.3, 0, 0.004],
		[-0.252, 0.049, 0.05, 0.05, 2.3, 0, 0.004], [-0.236, 0.051, 0.052, 0.052, 2.3, 0, 0.004]], 0.004, 0.003)
	k.form(shaft, shoes, FLAT, 2, tones(shaft, shoes, [[-0.26, 9.0, shoes.lightened(0.2)]]), 16)
	_laces(k, foot, 0.03, 0.02, 3, CREAM)
	for i in 3:
		var y := -0.272 - i * 0.022
		k.tube([Vector3(-0.02, y, -0.047), Vector3(0, y - 0.004, -0.051), Vector3(0.02, y, -0.047)], [0.0036, 0.0038, 0.0036], CREAM, 1.0, Vector3.UP, 6, 2)
	HumanParts._sole(k, 0.05, 0.024, sole, sole.darkened(0.2))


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
