class_name HumanHair
extends RefCounted
## Hair for people: a cap that lies close on the skull, and over it a few broad locks that end in points.
## Everything is placed on one volume, see on(): the head grown by the thickness of the hair, squarer than a ball
## and drawn in under the back of the skull as the head is. A style is a list of where its locks start and end;
## what hangs beside the face is laid against it with beside(), so no style stands off the head.
## Origin: the top of the neck, as for the head. Azimuth 0 is the nape and 180 the forehead; +X is the right ear.

const MIDDLE := Vector3(0, 0.150, 0.008)
const REACH := Vector3(0.118, 0.141, 0.129)
## How square the head is seen from above and from the side, as the exponents of its outline.
const SQUARE := Vector2(2.25, 2.4)
## Hats were cut for a bigger head of hair: what they are scaled by, and the hair under them with them.
const HAT := Vector3(0.92, 0.96, 0.92)
const STYLES: PackedStringArray = ["short", "spiky", "long", "wavy", "ponytail", "bun", "bob", "parted", "braid", "buzz", "curls", "twintails"]


## Point of the volume of the hair at an azimuth and an elevation in degrees, `reach` times as far from its middle.
static func on(azimuth: float, elevation: float, reach := 1.0) -> Vector3:
	return MIDDLE + _way(deg_to_rad(azimuth), deg_to_rad(elevation)) * REACH * reach


static func _way(a: float, e: float) -> Vector3:
	var level := _bent(cos(e), SQUARE.y)
	if e < 0.0: # under its widest the head goes in, most of all at the nape, and the hair with it
		level *= 1.0 - (0.15 + 0.75 * smoothstep(-0.1, 0.8, cos(a))) * pow(-sin(e), 1.3)
	return Vector3(_bent(sin(a), SQUARE.x) * level, _bent(sin(e), SQUARE.y), _bent(cos(a), SQUARE.x) * level)


static func _bent(v: float, n: float) -> float:
	return signf(v) * pow(absf(v), 2.0 / n)


## Half the width of the head at the height `y`, `z` from the middle of the neck: where a lock can lie against
## the temple, the cheek or the jaw. Read from HumanParts.SKULL.
static func beside(y: float, z: float) -> float:
	var rows: Array = HumanParts.SKULL
	var h := clampf(y, rows[1][0], rows[rows.size() - 2][0])
	var i := 2
	while float(rows[i][0]) < h:
		i += 1
	var t := inverse_lerp(rows[i - 1][0], rows[i][0], h)
	var wide := lerpf(rows[i - 1][1], rows[i][1], t)
	var n := lerpf(rows[i - 1][4], rows[i][4], t)
	var dz := z - lerpf(rows[i - 1][6], rows[i][6], t)
	var deep := lerpf(rows[i - 1][2], rows[i][2], t) if dz < 0.0 else lerpf(rows[i - 1][3], rows[i][3], t)
	return wide * pow(maxf(1.0 - pow(minf(absf(dz) / deep, 1.0), n), 0.0), 1.0 / n)


## A point `off` metres clear of the side of the head; under the jaw, of the neck.
static func _by(s: float, y: float, z: float, off: float) -> Vector3:
	return Vector3(s * (maxf(beside(y, z), 0.05) + off), y, z)


## `p` moved out of the head where it is in it: hair lies on the skull, never under it. The volume of the hair
## goes in at the nape more than the head does on its two sides, and skin would show through a close crop; a hat
## presses hair in, and must not press it through the scalp. `clear`: how far off the skull, as a ratio; left out,
## 1.035 that fades to nothing at `top`. What was deeper in stays deeper, so the two faces of a lock keep their order.
static func _over(p: Vector3, clear := 0.0, top := 0.2) -> Vector3:
	var rows: Array = HumanParts.SKULL
	if p.y < float(rows[1][0]) or p.y > top:
		return p
	var i := 2
	while float(rows[i][0]) < p.y:
		i += 1
	var t := inverse_lerp(rows[i - 1][0], rows[i][0], p.y)
	var n := lerpf(rows[i - 1][4], rows[i][4], t)
	var mid := lerpf(rows[i - 1][6], rows[i][6], t)
	var dz := p.z - mid
	var deep := lerpf(rows[i - 1][3], rows[i][3], t) if dz > 0.0 else lerpf(rows[i - 1][2], rows[i][2], t)
	var f := pow(pow(absf(p.x) / lerpf(rows[i - 1][1], rows[i][1], t), n) + pow(absf(dz) / deep, n), 1.0 / n)
	if clear <= 0.0:
		clear = lerpf(1.035, 1.0, smoothstep(top - 0.03, top, p.y))
	if f >= clear or f < 0.001:
		return p
	var to := clear * (0.985 + 0.015 * f / clear) / f
	return Vector3(p.x * to, p.y, mid + dz * to)


## Where a braid or a low tail is tied, at the nape.
static func nape() -> Vector3:
	return on(-22.0, -42.0, 1.02)


static func build(k: MeshKit, style: String, hat: String, color: Color, cloth: Color, accent: Color, streak: Color) -> void:
	var covered := hat in ["cap", "straw_hat"]
	var dark := color.darkened(0.16)
	match style:
		"buzz":
			# A crew cut: close to the skull, or it reads as a helmet, with a high rounded hairline and shorter sides.
			_cap(k, color.lightened(0.06), 0.950, 0.38, -0.70)
			_cap(k, color, 0.960, 0.50, -0.50)
			for s: float in [-1.0, 1.0]:
				_lock(k, [on(s * 124.0, 38, 0.952), on(s * 112.0, 16, 0.958), _by(s, 0.110, -0.024, 0.0025)], [0.013, 0.013, 0.0], color.lightened(0.06), 0.3, Vector3(s, 0.1, -0.35))
		"curls":
			_curls(k, color, covered)
		"short":
			_cap(k, dark, 0.978)
			_bangs(k, color, [[-0.088, 0.120, 0.023], [-0.064, 0.114, 0.026], [-0.036, 0.105, 0.028], [-0.005, 0.120, 0.026], [0.024, 0.104, 0.028], [0.056, 0.115, 0.026], [0.086, 0.120, 0.023]], 0.008, covered)
			_sides(k, color, 0.062, 0.025)
			_layers(k, color, dark, -28.0, 0.078, 0.028, 11)
			if not covered:
				# Silhouette tufts strictly on sides & back (|az| <= 118 so no spikes poke out of the front forehead).
				_silhouette_spikes(k, color, [
					[-112, 26, 0.052, 0.35, 0.032], [-86, 38, 0.058, 0.55, 0.034], [-54, 30, 0.054, 0.42, 0.034],
					[-18, 28, 0.056, 0.38, 0.036], [18, 28, 0.056, 0.38, 0.036], [54, 32, 0.054, 0.42, 0.034],
					[86, 38, 0.058, 0.55, 0.034], [112, 26, 0.052, 0.35, 0.032],
					[-96, 58, 0.050, 0.72, 0.030], [-42, 62, 0.052, 0.78, 0.032], [42, 62, 0.052, 0.78, 0.032], [96, 58, 0.050, 0.72, 0.030],
				])
		"spiky":
			_cap(k, dark, 0.982)
			_bangs(k, color, [[-0.090, 0.114, 0.024], [-0.064, 0.120, 0.026], [-0.034, 0.098, 0.028], [-0.002, 0.105, 0.027], [0.030, 0.096, 0.028], [0.062, 0.118, 0.026], [0.090, 0.112, 0.024]], -0.006, covered)
			_sides(k, color, 0.044, 0.027)
			_layers(k, color, dark, -26.0, 0.096, 0.038, 11)
			if not covered:
				_silhouette_spikes(k, color, [
					[-116, 20, 0.068, 0.25, 0.034], [-94, 32, 0.076, 0.48, 0.038], [-68, 24, 0.070, 0.36, 0.038],
					[-36, 26, 0.074, 0.38, 0.040], [0, 24, 0.074, 0.35, 0.040], [36, 26, 0.074, 0.38, 0.040],
					[68, 24, 0.070, 0.36, 0.038], [94, 32, 0.076, 0.48, 0.038], [116, 20, 0.068, 0.25, 0.034],
					[-104, 54, 0.066, 0.68, 0.034], [-58, 58, 0.072, 0.78, 0.036], [0, 62, 0.068, 0.82, 0.036],
					[58, 58, 0.072, 0.78, 0.036], [104, 54, 0.066, 0.68, 0.034],
				])
				_lock(k, [on(12, 76, 0.99), on(-38, 80, 1.04), on(-68, 72, 1.04) + Vector3(-0.046, 0.052, 0.006)], [0.022, 0.034, 0.0], color.lightened(0.05), 0.36, Vector3(0, 0.4, -0.9))
		"parted":
			# Combed over from a parting above the right eye, short and neat behind.
			_cap(k, dark, 0.97)
			var part := on(152, 60)
			for i in 6:
				var x := 0.058 - i * 0.032
				var tip := Vector3(x - 0.022, 0.16 + 0.011 * absf(i - 2.5), _brow(x - 0.022) - 0.011)
				_lock(k, [part + Vector3(-i * 0.006, 0.004, 0.0), on(180.0 - x * 320.0, 44, 1.035), tip], [0.02, 0.031, 0.0], color if i % 2 else color.darkened(0.05), 0.4, Vector3(0.15, 0.4, -1))
			_lock(k, [part, on(138, 30, 1.03), _by(1.0, 0.142, -0.07, 0.004)], [0.018, 0.024, 0.0], color, 0.4, Vector3(0.6, 0.3, -0.7))
			_sides(k, color, 0.094, 0.021)
			_layers(k, color, dark, -30.0, 0.04, 0.004, 8)
			if not covered:
				for i in 5: # combed across the top, from the parting to above the left ear
					var lean := deg_to_rad(-30.0 + i * 17.0)
					var arc := []
					for g: Array in [[26.0, 1.0], [0.0, 1.04], [-38.0, 1.035], [-76.0, 1.0]]:
						var tilt := deg_to_rad(float(g[0]))
						var d := Vector3(sin(tilt), cos(tilt) * cos(lean), -cos(tilt) * sin(lean))
						arc.append(on(rad_to_deg(atan2(d.x, d.z)), rad_to_deg(asin(d.y)), g[1]))
					_lock(k, arc, [0.016, 0.036, 0.038, 0.0], color if i % 2 == 0 else color.lightened(0.04), 0.3, Vector3(-0.2, 1, 0))
		"bob":
			# Soft rounded anime chin-length bob framing the cheeks and jaw, smooth crown without center notch.
			_cap(k, color, 0.992)
			_fringe(k, color, 0.134, 9, 0.006)
			for s: float in [-1.0, 1.0]: # soft inward-curving cheek locks framing the face
				_lock(k, [on(s * 136.0, 56), on(s * 124.0, 20, 1.022), _by(s, 0.072, -0.054, 0.008), _by(s, 0.014, -0.048, 0.003)], [0.014, 0.025, 0.022, 0.0], color, 0.38, Vector3(s * 0.78, 0.2, -0.6))
			_curtain(k, color, dark, 0.016, 0.022, 118.0, 15, 0.007)
		"long":
			_cap(k, dark, 0.97)
			_fringe(k, color, 0.138, 7, 0.01)
			_sides(k, color, -0.02, 0.022)
			_curtain(k, color, dark, -0.2, 0.004, 108.0, 11, 0.02, 0.03, [], 0.035)
		"wavy":
			# Layered wavy hair with side-swept blue-streaked bangs in front and vibrant blue-tipped waves behind.
			k.sheen = Color("7d74ff")
			_cap(k, color.darkened(0.06), 0.990, 0.42)
			_parted_front(k, color, streak)
			_curtain(k, color, dark, -0.24, 0.008, 114.0, 13, 0.022, 0.034, [], 0.036, streak)
		"ponytail":
			_cap(k, color.darkened(0.07), 0.975)
			_bangs(k, color, [[-0.082, 0.13, 0.027], [-0.046, 0.146, 0.031], [-0.006, 0.136, 0.031], [0.04, 0.15, 0.031], [0.082, 0.132, 0.027]], 0.006, covered)
			_sides(k, color, 0.035, 0.019)
			var knot := on(0, 30, 1.0) if not covered else on(0, -8, 1.0)
			_gathered(k, color, knot)
			knot += Vector3(0, 0, 0.005)
			k.ball(knot, Vector3(0.026, 0.026, 0.021), accent, Vector3.ZERO, 12)
			for i in 3:
				var x := (i - 1) * 0.026
				_lock(k, [knot, knot + Vector3(x, 0.026, 0.05), knot + Vector3(x * 1.6, -0.08, 0.078), knot + Vector3(x * 1.8, -0.21, 0.064), knot + Vector3(x * 1.1, -0.32 - 0.03 * (i % 2), 0.082)],
					[0.018, 0.036, 0.04, 0.034, 0.0], color if i != 1 else dark, 0.55, Vector3.BACK)
		"bun":
			_cap(k, color.darkened(0.07), 0.975)
			_bangs(k, color, [[-0.082, 0.132, 0.027], [-0.044, 0.15, 0.031], [0.0, 0.142, 0.031], [0.044, 0.152, 0.031], [0.082, 0.132, 0.027]], 0.006, covered)
			_sides(k, color, 0.04, 0.018)
			var bun := on(0, 58, 1.17) if not covered else on(0, -10, 1.2)
			_gathered(k, color, bun)
			k.ball(bun, Vector3(0.046, 0.042, 0.045), color, Vector3.ZERO, 16)
			k.torus(MeshKit.at(bun - Vector3(0, 0.02, 0.01), Vector3(24, 0, 0)), 0.036, 0.011, accent)
			k.tube([bun + Vector3(-0.074, 0.026, 0.0), bun + Vector3(0.074, -0.004, 0.0)], [0.0055, 0.0055], HumanParts.BRASS, 1.0, Vector3.UP, 7, 2)
			k.ball(bun + Vector3(-0.08, 0.027, 0), Vector3.ONE * 0.012, accent, Vector3.ZERO, 10)
		"braid":
			# Gathered at the nape. The braid itself lies on the shoulder and belongs to the trunk, see HumanParts._plait().
			_cap(k, color.darkened(0.07), 0.975)
			_fringe(k, color, 0.146, 7, 0.012)
			_sides(k, color, 0.03, 0.02)
			_gathered(k, color, nape())
			k.ball(nape(), Vector3(0.027, 0.024, 0.022), dark, Vector3.ZERO, 10)
			# What leaves the knot goes down the back of the neck, where a turn of the head moves it least, and
			# meets the braid there: the two are of different joints.
			k.tube([nape(), nape() + Vector3(0.004, -0.03, 0.004), Vector3(nape().x * 0.7, -0.024, nape().z + 0.004)], [0.019, 0.019, 0.016], color.darkened(0.07), 0.8, Vector3.BACK, 8, 2)
		"twintails":
			_cap(k, color.darkened(0.08), 0.98)
			_bangs(k, color, [[-0.086, 0.118, 0.025], [-0.056, 0.128, 0.028], [-0.022, 0.116, 0.029], [0.016, 0.126, 0.028], [0.052, 0.118, 0.028], [0.084, 0.116, 0.025]], 0.004, covered)
			for s: float in [-1.0, 1.0]: # soft curved face-framing cheek locks
				_lock(k, [on(s * 130.0, 56), on(s * 116.0, 16, 1.035), _by(s, 0.064, -0.048, 0.009), _by(s, 0.004, -0.044, 0.004)], [0.014, 0.024, 0.020, 0.0], color, 0.42, Vector3(s * 0.85, 0.18, -0.52))
				_lock(k, [on(s * 148.0, 58), on(s * 136.0, 24, 1.03), _by(s, 0.118, -0.072, 0.005)], [0.013, 0.020, 0.0], color.darkened(0.04), 0.42, Vector3(s * 0.7, 0.3, -0.7))
				var tie := on(s * 66.0, 2.0 if not covered else -12.0, 1.01)
				# Smooth crown-to-tie sweeps meeting seamlessly at the crown parting.
				for j in 6:
					var az := lerpf(s * 8.0, s * 138.0, j / 5.0)
					var root := on(az * 0.45, 74.0 - j * 3.0, 1.002)
					var mid := on(lerpf(az, s * 66.0, 0.52), 36.0 - j * 3.0, 1.032)
					_lock(k, [root, mid, tie], [0.028, 0.044, 0.020], color if j % 2 == 0 else color.darkened(0.04), 0.24)
				# Cute ribbon/scrunchie tie set low behind the ear.
				k.torus(MeshKit.at(tie + Vector3(s * 0.006, -0.002, 0.004), Vector3(16, s * 26, -s * 54)), 0.021, 0.010, accent, 1.05, 0.95, 14)
				k.ball(tie + Vector3(s * 0.018, 0.010, 0.010), Vector3(0.012, 0.009, 0.008), accent.lightened(0.08), Vector3(0, 0, -s * 24), 8)
				# Voluminous bouncy wavy S-curved locks draping over & behind the shoulders with curled tips.
				var waves: Array = [
					[Vector3(s * 0.040, 0.010, 0.004), Vector3(s * 0.082, -0.072, 0.014), Vector3(s * 0.062, -0.168, 0.020), Vector3(s * 0.096, -0.248, 0.010), Vector3(s * 0.076, -0.302, -0.004)],
					[Vector3(s * 0.034, 0.006, 0.024), Vector3(s * 0.068, -0.082, 0.046), Vector3(s * 0.092, -0.178, 0.044), Vector3(s * 0.068, -0.258, 0.052), Vector3(s * 0.094, -0.316, 0.038)],
					[Vector3(s * 0.028, 0.004, -0.014), Vector3(s * 0.064, -0.078, -0.012), Vector3(s * 0.052, -0.166, -0.006), Vector3(s * 0.078, -0.238, -0.016), Vector3(s * 0.060, -0.286, -0.026)],
					[Vector3(s * 0.044, -0.008, 0.012), Vector3(s * 0.094, -0.092, 0.026), Vector3(s * 0.078, -0.184, 0.032), Vector3(s * 0.108, -0.252, 0.022), Vector3(s * 0.122, -0.282, 0.012)],
				]
				for i in waves.size():
					var pts := PackedVector3Array([tie])
					for step_v: Vector3 in waves[i]:
						pts.append(tie + step_v)
					var tone := color.lightened(0.03) if i == 0 else (color.darkened(0.07) if i == 1 else color)
					k.strand(pts, PackedFloat32Array([0.016, 0.034, 0.040, 0.036, 0.024, 0.0]), tone, 0.72,
						Vector3(s * 0.7, 0.18, 0.55 if i != 2 else -0.45).normalized(), 4, tie, Color.TRANSPARENT, 0.14)
		_:
			_cap(k, dark, 0.97)
	_press(k, hat)
	_hat(k, hat, cloth, accent)


## A lock from its root to its point. `face` is the way its broad side looks; left out, it looks away from the head.
static func _lock(k: MeshKit, points: Array, halves: Array, color: Color, thick := 0.42, face := Vector3.ZERO, under := Color.TRANSPARENT) -> void:
	var line := PackedVector3Array(points)
	if face == Vector3.ZERO:
		face = (line[line.size() / 2] - MIDDLE).normalized()
	k.strand(line, PackedFloat32Array(halves), color, thick, face.normalized(), 4, MIDDLE, under)


## How far forward the forehead reaches at `x`, so a lock can hang just in front of it.
static func _brow(x: float) -> float:
	return -0.106 * pow(maxf(1.0 - pow(absf(x) / 0.108, 2.3), 0.02), 1.0 / 2.3)


## The whole head of hair as one closed volume: `grow` times the size of the hair, open at the face. The hairline
## rises over the forehead by `high` and drops to `nape` behind, in radians of elevation.
static func _cap(k: MeshKit, color: Color, grow: float, high := 0.56, nape_ := -0.86) -> void:
	const ROWS := 10
	const SEGS := 32
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	for shell in 2:
		for i in ROWS + 1:
			for j in SEGS + 1:
				var a := TAU * j / SEGS
				var front := smoothstep(0.55, 0.96, -cos(a))
				var side := smoothstep(0.5, 1.0, absf(sin(a)))
				var low := lerpf(lerpf(lerpf(nape_, -0.34, side), 0.1, smoothstep(0.1, 0.5, -cos(a))), high, front)
				var step := i if shell == 0 else ROWS - i
				var el := lerpf(PI / 2, low, float(step) / ROWS)
				var d := Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el))
				var p := MIDDLE + _way(a, el) * REACH * (grow if shell == 0 else 0.85)
				pts.append(_over(p) if shell == 0 else p)
				if shell == 0:
					nrm.append(d if i > 0 else (d * 0.6 + Vector3.UP * 0.4).normalized())
				else:
					nrm.append(-d)
	k.grid(pts.slice(0, (ROWS + 1) * (SEGS + 1)), nrm.slice(0, (ROWS + 1) * (SEGS + 1)), ROWS + 1, SEGS + 1, color, Transform3D.IDENTITY)
	k.grid(pts.slice((ROWS + 1) * (SEGS + 1)), nrm.slice((ROWS + 1) * (SEGS + 1)), ROWS + 1, SEGS + 1, color.darkened(0.22), Transform3D.IDENTITY)


## Locks over the forehead, each [x of its point, height of its point, half width]. They fall from the crown and
## `sweep` carries their points to one side. Under a hat they start at its edge.
static func _bangs(k: MeshKit, color: Color, locks: Array, sweep: float, covered := false) -> void:
	for i in locks.size():
		var l: Array = locks[i]
		var x: float = l[0]
		var az := 180.0 - rad_to_deg(asin(clampf(x / (REACH.x * 1.08), -0.95, 0.95)))
		var tip := Vector3(x + sweep, l[1], _brow(x + sweep) - 0.012)
		var root := on(lerpf(180.0, az, 0.55), 66.0 if not covered else 40.0, 1.0)
		var over := on(az, 33.0, 1.04)
		_lock(k, [root, over, tip.lerp(over, 0.38) + Vector3(0, 0, -0.006), tip], [0.016, l[2], l[2] * 0.82, 0.0], color if i % 2 == 0 else color.darkened(0.05), 0.4, Vector3(x * 2.0, 0.45, -1.0))


## A fringe cut straight across at `height`: flat locks side by side, the outer ones a little longer.
static func _fringe(k: MeshKit, color: Color, height: float, count: int, uneven := 0.0) -> void:
	for i in count:
		var u := (i - (count - 1) * 0.5) / ((count - 1) * 0.5)
		var x := u * 0.086
		var az := 180.0 - rad_to_deg(asin(clampf(x / (REACH.x * 1.08), -0.95, 0.95)))
		var tip := Vector3(x, height - 0.014 * u * u - uneven * (i % 2), _brow(x) - 0.012)
		var over := on(az, 34.0, 1.04)
		_lock(k, [on(lerpf(180.0, az, 0.6), 68.0, 0.995), over, tip.lerp(over, 0.4) + Vector3(0, 0, -0.006), tip], [0.014, 0.024, 0.022, 0.005], color if i % 2 == 0 else color.darkened(0.04), 0.32, Vector3(x * 2.0, 0.4, -1.0))


## The lock in front of each ear, down to `low` along the cheek, and the one between it and the fringe.
static func _sides(k: MeshKit, color: Color, low: float, wide: float) -> void:
	for s: float in [-1.0, 1.0]:
		var mid := lerpf(0.125, low, 0.5)
		_lock(k, [on(s * 122.0, 58), on(s * 112.0, 16, 1.03), _by(s, mid, -0.044, 0.008), _by(s, low, -0.052, 0.005)], [0.014, wide, wide * 0.8, 0.0], color, 0.42, Vector3(s, 0.2, -0.45))
		_lock(k, [on(s * 146.0, 60), on(s * 134.0, 26, 1.03), _by(s, 0.128, -0.074, 0.004)], [0.014, wide * 0.85, 0.0], color.darkened(0.04), 0.42, Vector3(s * 0.7, 0.3, -0.7))


## Short hair behind: a ring of locks from the crown that end at elevation `to` with a flick of `flick` metres
## outwards, and a shorter ring under it that covers the nape and drops `fall` more. Over the ears it is cut
## shorter, so the head is no wider there than the hair on top of it.
static func _layers(k: MeshKit, color: Color, dark: Color, to: float, fall: float, flick: float, count: int) -> void:
	for i in count:
		var az := (i - (count - 1) * 0.5) * (250.0 / count)
		var out := Vector3(sin(deg_to_rad(az)), 0, cos(deg_to_rad(az)))
		var ear := smoothstep(48.0, 96.0, absf(az))
		var end := on(az, to + 10.0 + 24.0 * ear, 1.03 - 0.01 * ear)
		_lock(k, [on(az * 0.5, 74), on(az, 36, 1.035), end, end + Vector3(0, lerpf(-0.03, -0.016, ear), 0) + out * flick * (1.0 - 0.6 * ear)], [0.02, 0.042, lerpf(0.038, 0.03, ear), 0.0], color if i % 2 else color.darkened(0.05), 0.32)
	for i in count - 2:
		var az := (i - (count - 3) * 0.5) * (190.0 / (count - 2))
		var out := Vector3(sin(deg_to_rad(az)), 0, cos(deg_to_rad(az)))
		var from := on(az, to + 16.0, 0.99)
		var under := on(az, to - 8.0, 1.0)
		_lock(k, [from, under, under + Vector3(0, -fall * 0.6, 0) + out * (flick * 0.6 - 0.006)], [0.028, 0.03, 0.0], dark, 0.34)


## Broad flat anime spikes oriented so their wide blade reads cleanly in front and rear silhouettes.
## Each entry: [azimuth, root_elevation, length, upward_rise, half_width].
static func _silhouette_spikes(k: MeshKit, color: Color, spikes: Array) -> void:
	for i in spikes.size():
		var sp: Array = spikes[i]
		var az: float = sp[0]
		var el: float = sp[1]
		var len_m: float = sp[2]
		var rise: float = sp[3]
		var hw: float = sp[4]
		var out := Vector3(sin(deg_to_rad(az)), 0, cos(deg_to_rad(az)))
		var root := on(az * 0.85, el + 22.0, 0.985)
		var base_pt := on(az, el, 1.025)
		var dir := (out + Vector3.UP * rise).normalized()
		var tip := base_pt + dir * len_m
		# Orient broad blade towards front/back when on the sides (|sin(az)| large), or radially behind.
		var face := Vector3(out.x * 0.25, 0.35, -0.9 if absf(az) > 65.0 else out.z).normalized()
		_lock(k, [root, base_pt, base_pt.lerp(tip, 0.55) + Vector3(0, 0.004, 0), tip],
			[hw * 0.55, hw, hw * 0.72, 0.0], color if i % 2 == 0 else color.lightened(0.04), 0.36, face)


## Locks that stand off the crown: each [azimuth, how far it sticks out, half width], rooted at elevation `from`.
static func _tufts(k: MeshKit, color: Color, tufts: Array, from: float, rise := 0.35) -> void:
	for i in tufts.size():
		var t: Array = tufts[i]
		var az: float = t[0]
		var out := Vector3(sin(deg_to_rad(az)), 0, cos(deg_to_rad(az)))
		var twist := 16.0 if i % 2 else -12.0
		var end := on(az + twist, from - 26.0, 1.035)
		_lock(k, [on(az - twist, from + 22.0, 0.99), on(az, from, 1.04), end, end + (out + Vector3.UP * rise).normalized() * float(t[1])], [0.018, t[2], float(t[2]) * 0.8, 0.0], color if i % 2 else color.darkened(0.04), 0.42)


## Hair that hangs all round to the height `low` (metres over the neck), `spread` degrees each side of the nape.
## Under the ears it comes in as the head does. The ends turn `curl` metres in (or out, when negative); `wave` sways
## every lock on its way down, and long hair clears the shoulders by `back`.
static func _curtain(k: MeshKit, color: Color, dark: Color, low: float, curl: float, spread: float, count: int, uneven := 0.0, wave := 0.0, tones: Array = [], back := 0.026, streak := Color.TRANSPARENT) -> void:
	var long := low < -0.06
	for layer in 2:
		var n := count - layer
		for i in n:
			var u := (i - (n - 1) * 0.5) / ((n - 1) * 0.5)
			var az := u * spread * (1.0 if layer == 0 else 0.86)
			var out := Vector3(sin(deg_to_rad(az)), 0, cos(deg_to_rad(az)))
			var side := Vector3(out.z, 0, -out.x)
			var lift := 1.03 - 0.035 * layer
			var ear := on(az, 6, lift)
			# The locks nearest the face are narrow, so that it shows from the side.
			var slim := 1.0 - 0.42 * pow(absf(u), 3.0)
			var end_y := low + uneven * ((i * 3 + layer) % 3) + (0.012 if layer == 1 else 0.0)
			var line: Array = [on(az * 0.6, 72, 1.0 - 0.02 * layer), on(az, 38, lift + 0.005), ear]
			var sizes: Array = [0.018, 0.042 * slim, 0.046 * slim]
			var steps := 3 if long else 2
			for q in steps:
				var t := float(q + 1) / steps
				var y := lerpf(ear.y, end_y, t)
				var close := lerpf(1.0, 0.8 if long else 0.72, smoothstep(ear.y, 0.0, y))
				var p := Vector3(ear.x * close, y, MIDDLE.z + (ear.z - MIDDLE.z) * close)
				if long: # below the shoulders it lies on the back: the sides gather behind them
					var behind := smoothstep(0.02, -0.1, y)
					p.x = lerpf(p.x, clampf(p.x, -0.1, 0.1) * 0.92, behind)
					p.z = lerpf(p.z, maxf(p.z, 0.07 + back + 0.022 * (1.0 - absf(u))), behind)
				p += side * wave * [1.0, -1.0, 0.6][q % 3] * (1.0 if (i + layer) % 2 else -1.0)
				if q == steps - 1:
					p -= out * curl
				line.append(p)
				sizes.append(0.044 * slim if q < steps - 1 else (0.0 if long else 0.028 * slim))
			var tone: Color = tones[i % tones.size()] if not tones.is_empty() and layer == 0 else (color if i % 2 == 0 else color.darkened(0.05))
			_lock(k, line, sizes, dark if layer == 1 else tone, 0.3, out + Vector3(0, 0.15, 0))
			if streak.a > 0.0 and streak != color and layer == 0 and line.size() >= 5:
				# Smooth ombré/balayage blue lower locks emerging underneath an upper dark overhang lock (Luna's back hair).
				var mid_col := color.lerp(streak, 0.52)
				var p2: Vector3 = line[2]
				var p3: Vector3 = line[3]
				var dyed_tip: Array = [p2.lerp(p3, 0.15) + out * 0.0015]
				var tip_sizes: Array = [0.008]
				for q in range(3, line.size()):
					var flare := side * (0.006 if i % 2 == 0 else -0.006) * float(q - 2)
					dyed_tip.append(line[q] + out * 0.0025 + flare)
					tip_sizes.append(float(sizes[q]) * (0.78 if q < line.size() - 1 else 0.0))
				_lock(k, dyed_tip, tip_sizes, streak if i % 2 == 0 else mid_col, 0.30, out + Vector3(0, 0.15, 0))
				# Overlapping shorter dark upper lock feathering cleanly over the top of the blue transition.
				_lock(k, [line[0], line[1], p2 + out * 0.003, p2.lerp(p3, 0.55) + out * 0.004],
					[sizes[0], sizes[1], float(sizes[2]) * 0.92, 0.0], tone, 0.28, out + Vector3(0, 0.15, 0))


## Side-swept layered front waves framing the forehead, cheeks, and collarbones, with dyed inner & sweeping highlights.
static func _parted_front(k: MeshKit, color: Color, streak: Color) -> void:
	# Seamless side-parted forehead drape closing any gap against the hairline cap while framing the right brow.
	var part := on(172.0, 62.0, 0.996)
	for j in 3:
		var y_off := j * 0.012
		_lock(k, [part + Vector3(-0.005 * j, 0.001 * j, 0), on(176.0 - j * 10.0, 42.0 + j * 3.0, 1.018), Vector3(0.024 + j * 0.014, 0.156 + y_off, _brow(0.024 + j * 0.014) - 0.009), _by(1.0, 0.122 + y_off * 0.5, -0.070, 0.008), _by(1.0, 0.060, -0.050, 0.007)],
			[0.018, 0.032, 0.030, 0.021, 0.0], color if j % 2 == 0 else color.darkened(0.04), 0.32, Vector3(0.35, 0.36, -0.86))
	if streak != color:
		_lock(k, [part + Vector3(0.002, -0.002, -0.002), on(184.0, 42.0, 1.030), Vector3(0.030, 0.152, _brow(0.030) - 0.012), _by(1.0, 0.114, -0.072, 0.012), _by(1.0, 0.048, -0.050, 0.010)],
			[0.005, 0.012, 0.012, 0.009, 0.0], streak, 0.42, Vector3(0.32, 0.36, -0.88))
	for s: float in [-1.0, 1.0]:
		var face := Vector3(s * 0.5, 0.4, -0.8)
		var beside_ := Vector3(s, 0.1, -0.5)
		var sweep := [on(172.0 - s * 6.0, 66.0, 1.0), on(180.0 - s * 20.0, 42.0, 1.028), _by(s, 0.150, -0.082, 0.010), _by(s, 0.088, -0.058, 0.010), _by(s, 0.020, -0.044, 0.009)]
		var fall := [on(s * 134.0, 60.0, 1.0), on(s * 118.0, 18.0, 1.032), _by(s, 0.055, -0.032, 0.012), Vector3(s * 0.090, -0.025, -0.052), Vector3(s * 0.094, -0.095, -0.084), Vector3(s * 0.080, -0.155, -0.096)]
		_lock(k, sweep, [0.020, 0.038, 0.033, 0.022, 0.0], color, 0.38, face)
		_lock(k, [on(176.0 - s * 10.0, 72.0), on(180.0 - s * 38.0, 44.0, 1.03), _by(s, 0.148, -0.062, 0.011), _by(s, 0.062, -0.036, 0.012)], [0.020, 0.034, 0.029, 0.0], color.darkened(0.05), 0.38, face)
		_lock(k, fall, [0.018, 0.032, 0.028, 0.024, 0.018, 0.0], color, 0.40, beside_)
		if streak != color:
			var inner_fall := [on(s * 126.0, 34.0, 1.008), _by(s, 0.072, -0.040, 0.008), Vector3(s * 0.078, -0.018, -0.058), Vector3(s * 0.082, -0.088, -0.088), Vector3(s * 0.070, -0.148, -0.098)]
			_lock(k, inner_fall, [0.006, 0.014, 0.016, 0.013, 0.0], streak, 0.44, beside_)
			if s < 0.0:
				var streak_sweep := [on(176.0, 60.0, 1.008), on(196.0, 40.0, 1.034), _by(-1.0, 0.146, -0.078, 0.012), _by(-1.0, 0.082, -0.056, 0.012), _by(-1.0, 0.022, -0.042, 0.010)]
				_lock(k, streak_sweep, [0.005, 0.011, 0.012, 0.009, 0.0], streak.darkened(0.05), 0.44, face)


## Hair combed back to where it is tied: flat locks from the hairline to `knot`, all round `towards` degrees.
static func _gathered(k: MeshKit, color: Color, knot: Vector3, towards := 0.0) -> void:
	for i in 9:
		var az := towards + 180.0 + (i - 4) * 38.0
		var from := on(az, 30.0 - 30.0 * absf(cos(deg_to_rad(az - towards))), 1.0)
		var over := on(lerp_angle(deg_to_rad(az), deg_to_rad(towards), 0.5) * 180.0 / PI, 52, 1.025)
		_lock(k, [from, over, knot], [0.03, 0.046, 0.02], color if i % 2 == 0 else color.darkened(0.05), 0.22)


## Tight curls: small round clumps in two tones, close on the head.
static func _curls(k: MeshKit, color: Color, covered: bool) -> void:
	_cap(k, color.darkened(0.16), 0.97)
	for ring: Array in [[-24.0, 7, 28.0], [-8.0 if covered else 2.0, 11, 27.0], [28.0, 12, 30.0], [54.0, 9, 40.0], [78.0, 4, 90.0]]:
		if covered and ring[0] > 10.0:
			break
		for i in int(ring[1]):
			var az: float = (i - (int(ring[1]) - 1) * 0.5) * float(ring[2]) + (9.0 if i % 2 else 0.0)
			if covered and absf(az) > 112.0: # under a hat the curls stay behind the ears
				continue
			var size := 0.027 + 0.005 * ((i * 5 + int(ring[1])) % 3) * 0.5
			k.ball(on(az, float(ring[0]) + (6.0 if i % 2 else -4.0), 0.975), Vector3(size, size * 0.9, size), color if (i + int(ring[1])) % 3 else color.lightened(0.06), Vector3(i * 40, i * 70, 0), 8)
	for x: float in [-0.076, -0.027, 0.027, 0.076]:
		if covered: # peeking out under the brim, not through it
			k.ball(Vector3(x, 0.192 - absf(x) * 0.2, _brow(x) - 0.01), Vector3(0.024, 0.018, 0.016), color.darkened(0.16), Vector3.ZERO, 8)
		else:
			k.ball(Vector3(x, 0.222 - absf(x) * 0.3, _brow(x) - 0.012), Vector3(0.028, 0.024, 0.02), color, Vector3.ZERO, 8)


## Presses hair flat under a hat: what is above its edge goes inside the crown, and what would come up through a
## brim stays below it. A headband ties the hair in where it runs.
static func _press(k: MeshKit, hat: String) -> void:
	if hat not in ["cap", "straw_hat", "headband"]:
		return
	var worn := MeshKit.at(Vector3(0, 0, 0.008), Vector3(5, 0, 0)) if hat == "straw_hat" else MeshKit.at(Vector3(0, 0, 0.005), Vector3(7, 0, 0) if hat == "headband" else Vector3.ZERO)
	worn = Transform3D(Basis.from_scale(HAT), Vector3.ZERO) * worn
	var into := worn.affine_inverse()
	for i in k.verts.size():
		var p := into * k.verts[i]
		var r := Vector2(p.x, p.z / 1.06).length()
		var most := INF
		match hat:
			"cap":
				if p.y > 0.17 and (r < 0.17 or p.y > 0.22): # inside the rim before it reaches it
					p.y = minf(p.y, 0.336)
					most = lerpf(0.138, 0.124, smoothstep(0.17, 0.204, p.y)) if p.y < 0.25 else 0.124 * sqrt(maxf(1.0 - pow((p.y - 0.25) / 0.092, 2.0), 0.0))
			"straw_hat":
				var brim := lerpf(0.232, 0.208, clampf((r - 0.11) / 0.15, 0.0, 1.0)) - 0.006
				if p.y > brim + 0.022:
					p.y = minf(p.y, 0.348)
					most = 0.12 if p.y < 0.31 else 0.12 * sqrt(maxf(1.0 - pow((p.y - 0.31) / 0.046, 2.0), 0.0))
				elif p.y > brim:
					p.y = brim
			"headband":
				if r < 0.165: # a tail or spike clear of the band keeps its thickness
					most = 0.126 + 0.55 * maxf(absf(p.y - 0.222) - 0.016, 0.0)
		# Eased, not cut off: the two faces of a lock must keep their order or its edge comes out in front.
		const GIVE := 0.022
		if r > most - GIVE:
			var kept := most - GIVE * exp(-(r - most + GIVE) / GIVE)
			p.x *= kept / r
			p.z *= kept / r
		k.verts[i] = _over(worn * p, 1.024, 0.212)


static func _hat(k: MeshKit, hat: String, cloth: Color, accent: Color) -> void:
	var CREAM := HumanParts.CREAM
	var STRAW := HumanParts.STRAW
	var first := k.verts.size()
	match hat:
		"cap":
			var tone := cloth.lerp(accent, 0.75)
			k.lathe([Vector2(0.128, 0.208), Vector2(0.14, 0.212), Vector2(0.14, 0.252), Vector2(0.11, 0.316), Vector2(0.048, 0.344), Vector2(0, 0.348)], tone, MeshKit.at(Vector3(0, 0, 0.007)), 1, 1.06, 4, [CREAM], 28)
			k.ball(Vector3(0, 0.348, 0.007), Vector3(0.012, 0.008, 0.012), CREAM, Vector3.ZERO, 10)
			k.plate([Vector2(-0.108, 0), Vector2(-0.094, 0.07), Vector2(-0.044, 0.112), Vector2(0.044, 0.112), Vector2(0.094, 0.07), Vector2(0.108, 0)], 0.015, tone.darkened(0.12), MeshKit.at(Vector3(0, 0.228, -0.118), Vector3(-106, 0, 0), Vector3(1.05, 1.08, 1)), 4, 0.006, -2.2)
		"straw_hat":
			k.lathe([Vector2(0.112, 0.232), Vector2(0.192, 0.222), Vector2(0.264, 0.208), Vector2(0.27, 0.216), Vector2(0.192, 0.236), Vector2(0.138, 0.246), Vector2(0.136, 0.28), Vector2(0.13, 0.33), Vector2(0.086, 0.356), Vector2(0, 0.36)], STRAW, MeshKit.at(Vector3(0, 0, 0.008), Vector3(5, 0, 0)), 1, 1.06, 3, [STRAW, STRAW, STRAW, STRAW, STRAW, cloth.darkened(0.25)], 32)
			for r: float in [0.176, 0.224]:
				k.torus(MeshKit.at(Vector3(0, 0.239 - (r - 0.138) * 0.22, 0.008), Vector3(5, 0, 0)), r, 0.0032, STRAW.darkened(0.16), 1, 1.06, 30)
		"headband":
			# A ribbon tied flat round the head, not a ring standing off it.
			k.torus(MeshKit.at(Vector3(0, 0.222, 0.006), Vector3(7, 0, 0), Vector3(1, 2.2, 1)), 0.122, 0.0072, accent, 1.0, 1.08, 30)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 0.206, 0.14), Vector3(s * 0.03, 0.176, 0.176), Vector3(s * 0.046, 0.09, 0.188)], [0.011, 0.016, 0.019], accent, 0.35, Vector3.BACK, 8)
			k.ball(Vector3(0, 0.206, 0.142), Vector3(0.017, 0.015, 0.013), accent, Vector3.ZERO, 10)
	for i in range(first, k.verts.size()):
		k.verts[i] *= HAT
