class_name CityBranches
extends RefCounted
## The shops of the other quarters: spares on the west street, fitters on the quay, a tuning pit by the stadium and
## a tailor on the east street; on the north road a teahouse and a scrap shop, and a dyer in the lane. Each stands open
## to the street, with a counter on the threshold and a room behind it that is seen from the pavement. Whoever keeps shop stands 1.2 m in, at the middle of the opening.

const INK := CityShops.INK
const CREAM := CityShops.CREAM
const BRASS := CityShops.BRASS
const WOOD := CityShops.WOOD
const OAK := CityShops.OAK
const STEEL := CityShops.STEEL
const CYAN := CityShops.CYAN
const FLOOR := CityShops.FLOOR
const GROUND := CityBuildings.GROUND_H
const STOREY := CityBuildings.FLOOR_H
const CLOTH: Array[Color] = [Color("2f9fa8"), Color("e2543b"), Color("fff4dc"), Color("f2b33d"), Color("34508c"), Color("7fd0cf"), Color("e58a72"), Color("6fae58")]

var _s: CityShops
var _b: CityBuildings


func _init(shops: CityShops, buildings: CityBuildings) -> void:
	_s = shops
	_b = buildings


func build(k: CityMesh, lot: CityLayout.Lot) -> void:
	match lot.kind:
		"tinker": _tinker(k, lot)
		"drydock": _drydock(k, lot)
		"pit": _pit(k, lot)
		"tailor": _tailor(k, lot)
		"teahouse": _teahouse(k, lot)
		"salvage": _salvage(k, lot)
		"dyer": _dyer(k, lot)


## The house over an open ground floor: flanks and rear from the ground, the front from the first storey up, a band
## under every storey, corner posts, a stone foot and a flat roof. Returns the height of the roof.
func _block(k: CityMesh, lot: CityLayout.Lot, wall: Color, trim: Color, skin: int) -> float:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := GROUND + (lot.floors - 1) * STOREY
	var low := CityMesh.shade(wall, -0.12)
	k.kind = skin
	var p: Array[Vector3] = [Vector3(-w / 2, 0, 0), Vector3(w / 2, 0, 0), Vector3(w / 2, 0, d), Vector3(-w / 2, 0, d)]
	for i in range(1, 4):
		k.quad2(t * p[(i + 1) % 4], t * p[i], t * (p[i] + Vector3(0, h, 0)), t * (p[(i + 1) % 4] + Vector3(0, h, 0)), low, wall)
	for f in range(1, lot.floors):
		_s._face(k, t, -w / 2, w / 2, GROUND + (f - 1) * STOREY, GROUND + f * STOREY, 0.0, wall, wall)
	k.kind = CityMesh.PAINT
	for f in range(1, lot.floors):
		k.box(t, 0, GROUND + (f - 1) * STOREY - 0.12, d / 2, w + 0.16, 0.2, d + 0.16, trim)
	for x: float in [-w / 2, w / 2]:
		k.box(t, x, 0, 0, 0.24, h, 0.24, trim)
		k.box(t, x, 0, d, 0.24, h, 0.24, trim)
		k.faced_box(t, x, 0, d / 2, 0.12, 0.55, d - 0.2, Color("a6a39f"), CityMesh.STONE)
	k.faced_box(t, 0, 0, d, w - 0.2, 0.55, 0.12, Color("a6a39f"), CityMesh.STONE)
	k.box(t, 0, h - 0.05, d / 2, w + 0.2, 0.3, d + 0.2, trim)
	k.box(t, 0, h + 0.22, d / 2, w - 0.3, 0.04, d - 0.3, Color("5d5964"))
	return h


## Frame of one wall of the house, looking out of it: 0 the front, 1 and -1 the flanks on +X and -X, 2 the rear.
func _wall(lot: CityLayout.Lot, face: int) -> Transform3D:
	var t := lot.transform()
	match face:
		0: return t
		2: return t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, lot.depth))
	return t * Transform3D(Basis(Vector3.UP, -face * PI / 2), Vector3(face * lot.width / 2, 0, 0))


## Windows on a wall, a row for each of `storeys` (1 is the one over the shop). `at` runs from the middle of the
## front or the rear, and from the front corner along a flank.
func _windows(k: CityMesh, lot: CityLayout.Lot, face: int, storeys: Array, at: Array[float], kind: String, accent: Color, trim: Color, sill := 1.0) -> void:
	var wall := _wall(lot, face)
	var stamp := _b._stamp(kind, accent, trim)
	var along := float(face) if absi(face) == 1 else 1.0
	for f: int in storeys:
		for u in at:
			k.add(stamp, wall.translated_local(Vector3(u * along, GROUND + (f - 1) * STOREY + sill, 0)))


## Stair hut and water tank, the least a flat roof carries.
func _roof_kit(k: CityMesh, t: Transform3D, w: float, d: float, h: float, accent: Color) -> void:
	k.box(t, w * 0.22, h + 0.25, d * 0.7, 2.2, 2.1, 2.6, Color("cfc8ba"))
	k.box(t, w * 0.22, h + 2.35, d * 0.7, 2.5, 0.14, 2.9, Color("5d5964"))
	k.trim_box(t, w * 0.22, h + 0.25, d * 0.7 - 1.32, 0.9, 1.8, 0.05, CityMesh.shade(accent, -0.2))
	var tank := t.translated_local(Vector3(-w * 0.24, h + 0.25, d * 0.55))
	for i in 4:
		k.box(tank, [-0.55, 0.55, 0.55, -0.55][i], 0, [-0.55, -0.55, 0.55, 0.55][i], 0.1, 0.8, 0.1, INK)
	k.cylinder(tank.translated_local(Vector3(0, 0.8, 0)), 0.85, 0.85, 1.3, 12, accent, false, CityMesh.shade(accent, 0.2))
	k.under(tank.translated_local(Vector3(0, 0.8, 0)), 0.85, accent, 12)
	k.cylinder(tank.translated_local(Vector3(0, 2.1, 0)), 0.9, 0.2, 0.35, 12, CityMesh.shade(accent, -0.25))
	k.under(tank.translated_local(Vector3(0, 2.1, 0)), 0.9, CityMesh.shade(accent, -0.25), 12)


## Moulding under the roof edge of a front, with a row of blocks under it and the gutter along the roof.
func _cornice(k: CityMesh, t: Transform3D, w: float, h: float, col: Color, pipe: Color) -> void:
	k.box(t, 0, h - 0.33, -0.05, w + 0.1, 0.14, 0.18, CityMesh.shade(col, -0.06))
	k.box(t, 0, h - 0.19, -0.1, w + 0.22, 0.14, 0.28, col)
	var n := int((w - 0.5) / 0.42)
	var f := k.fine()
	for i in n:
		f.trim_box(t, (i - (n - 1) / 2.0) * 0.42, h - 0.45, -0.05, 0.16, 0.12, 0.1, col)
	k.box(t, 0, h + 0.02, -0.2, w + 0.2, 0.12, 0.16, pipe)
	k.box(t, 0, h + 0.14, -0.2, w + 0.26, 0.03, 0.2, CityMesh.shade(pipe, -0.25))


## Board hung square to the wall from an iron arm, a spool of thread and a needle painted on both its faces.
func _spool_sign(k: CityMesh, t: Transform3D, x: float, y: float, back: Color, thread: Color) -> void:
	k.box(t, x, y, -0.7, 0.05, 0.05, 1.4, INK)
	k.strut(t * Vector3(x, y - 0.55, -0.03), t * Vector3(x, y, -0.62), 0.04, 0.04, INK)
	k.bead(t * Vector3(x, y + 0.025, -1.42), 0.05, BRASS, true)
	for z: float in [-0.52, -1.18]:
		k.box(t, x, y - 0.12, z, 0.025, 0.12, 0.025, INK)
	k.box(t, x, y - 1.24, -0.85, 0.05, 1.12, 0.92, BRASS)
	k.box(t, x, y - 1.2, -0.85, 0.08, 1.04, 0.84, back)
	for s: float in [-1.0, 1.0]:
		var face := t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x + s * 0.045, y - 0.68, -0.85))
		k.beam(face.translated_local(Vector3(0, 0.02, 0)), Vector3(0.42, 0.5, 0.012), thread)
		for i in 5:
			k.beam(face * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0, -0.17 + i * 0.095, 0)), Vector3(0.42, 0.018, 0.016), CityMesh.shade(thread, -0.25))
		for y2: float in [-0.27, 0.31]:
			k.beam(face.translated_local(Vector3(0, y2, 0)), Vector3(0.62, 0.085, 0.016), CREAM)
			k.beam(face.translated_local(Vector3(0, y2 + (0.058 if y2 > 0 else -0.058), 0)), Vector3(0.36, 0.03, 0.016), OAK)
		var needle := face * Transform3D(Basis(Vector3.BACK, -0.62 * s), Vector3(0, 0.02, 0))
		k.beam(needle, Vector3(0.035, 0.9, 0.022), Color("dfe6ee"))
		k.beam(needle.translated_local(Vector3(0, 0.36, 0)), Vector3(0.012, 0.1, 0.026), INK)


## Tailor on the east street: cloth by the bolt on the counter and the cutting room behind it, under a shop house
## with shuttered windows, a cornice and a spool hung out over the pavement.
func _tailor(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var indigo := Color("2f4a78")
	var sand := Color("e4d8c2")
	var coral := Color("e2543b")
	var o := Vector4(-3.9, 3.9, FLOOR, 3.05)
	var deep := 3.15
	var h := _block(k, lot, sand, indigo, CityMesh.PLASTER)
	var pipe := Color("5f6f8a")
	var storeys := range(1, lot.floors)
	var spread := minf(2.9, w / 2 - 2.3)
	_windows(k, lot, 0, storeys, [-spread, 0.0, spread], "shutter", indigo, CREAM, 0.95)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for f: int in storeys:
		var base := GROUND + (f - 1) * STOREY
		# A striped blind half down in the middle window; boxes of flowers where no board hangs under the sill.
		for i in 5:
			k.trim_box(t, -0.4 + i * 0.2, base + 1.72, -0.02, 0.2, 0.68, 0.04, coral if i % 2 == 0 else CREAM)
		k.trim_box(t, 0, base + 1.68, -0.025, 1.0, 0.05, 0.05, OAK)
		k.trim_box(t, 0.3, base + 1.52, -0.025, 0.015, 0.16, 0.05, OAK)
		if f > 1:
			for x: float in [-spread, spread]:
				_b._flower_box(k, t.translated_local(Vector3(x, base + 0.5, -0.32)), dice)
	# With no storey over the shop the board stands above the roof and there is no wall for eaves or a hung sign.
	var eaves := lot.floors > 1
	if eaves:
		_cornice(k, t, w, h, CREAM, pipe)
		_spool_sign(k, t, w / 2 - 0.55, GROUND + 2.3, indigo, coral)
	_s._downpipe(k, t, -(w / 2 - 0.3), h + (0.04 if eaves else -0.05), pipe)
	# The yard side: windows over a service door.
	var rear := _wall(lot, 2)
	_windows(k, lot, 2, storeys, [-w * 0.26, w * 0.26], "sash", indigo, CREAM)
	k.add(_b._stamp("small", indigo, CREAM), rear.translated_local(Vector3(w * 0.26, 1.85, 0)))
	_s._back_door(k, rear, -w * 0.24, indigo, CREAM)
	_b._ac_unit(k, rear.translated_local(Vector3(w * 0.03, 2.3, 0)))
	_s._downpipe(k, rear, w / 2 - 0.3, h - 0.05, pipe)
	_roof_kit(k, t, w, lot.depth, h, Color("7fa8b0"))
	_s._front(k, t, w, GROUND, [o], sand, CityMesh.PLASTER)
	_s._room(k, t, o, deep, Color("8d5f4c"), Color("e9c08a"), OAK, CityMesh.WOOD)
	_s._corners(k, t, o, deep)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 4.0, 0, -0.05, 0.2, 3.25, 0.24, indigo)
		# The foot is painted on: a block there would be a step under whatever stands by the post.
		_s._print(k, t, s * 4.0 - 0.105, s * 4.0 + 0.105, 0, 0.4, INK, -0.175)
		for side: float in [-1.0, 1.0]:
			_s._print(k, t * Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(s * 4.0 - side * 0.105, 0, -0.05)), -0.125, 0.125, 0, 0.4, INK, 0)
		# The pier beside each post narrows with the lot and leaves the corner to the downpipe on its side.
		var pier := minf(0.5, w / 2 - (0.42 if s < 0 else 0.14) - 4.12)
		if pier > 0.2:
			var mid := s * (4.12 + pier / 2)
			k.faced_box(t, mid, 0, -0.03, pier, 0.55, 0.1, Color("a6a39f"), CityMesh.STONE)
			k.trim_box(t, mid, 0.75, -0.015, pier - 0.2, 2.1, 0.03, CityMesh.shade(sand, -0.1))
	k.box(t, 0, 3.05, -0.05, 8.2, 0.2, 0.24, indigo)
	# Short curtain under the lintel, a ripple printed on every other cloth.
	for i in 9:
		var x := -3.44 + i * 0.86
		k.trim_box(t, x, 2.62, -0.02, 0.84, 0.43, 0.025, indigo if i % 2 == 0 else CREAM)
		if i % 2 == 0:
			for n in 3:
				_s._print(k, t, x - 0.27 + n * 0.19, x - 0.11 + n * 0.19, 2.78 + (n % 2) * 0.05, 2.815 + (n % 2) * 0.05, CREAM, -0.036)
	_tailor_counter(k, t, indigo, coral)
	_tailor_room(k, t, deep, indigo, coral)
	_s._board(k, t, 3.3, minf(8.3, w - 0.9), 0.98, indigo, CREAM, BRASS, "NEEDLE & TIDE", 0.66)


## What the customer leans on: bolts of cloth, shears, a tape and a pincushion, with the middle left clear.
func _tailor_counter(k: CityMesh, t: Transform3D, indigo: Color, coral: Color) -> void:
	k.box(t, 0, FLOOR, 0.02, 5.1, 0.1, 0.44, INK)
	k.box(t, 0, FLOOR + 0.1, 0, 5.2, 0.76, 0.5, indigo)
	for i in 5:
		var x := -2.08 + i * 1.04
		k.trim_box(t, x, 0.26, -0.265, 0.92, 0.56, 0.03, CityMesh.shade(indigo, 0.14))
		_s._print(k, t, x - 0.34, x + 0.34, 0.66, 0.685, BRASS, -0.283)
		for n in 3:
			_s._print(k, t, x - 0.24 + n * 0.17, x - 0.1 + n * 0.17, 0.44 + (n % 2) * 0.05, 0.475 + (n % 2) * 0.05, CREAM, -0.283)
	k.box(t, 0, 0.925, -0.02, 5.4, 0.06, 0.62, OAK)
	var top := 0.985
	for i in 3:
		var at := Vector3(-1.15, top + (0.245 if i == 2 else 0.09), -0.03 if i == 2 else -0.13 + i * 0.2)
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), at), 0.09, 0.09, 0.85 - i * 0.06, 8, CLOTH[[0, 3, 1][i]])
		k.under(t * Transform3D(Basis(Vector3.BACK, PI / 2), at), 0.09, CLOTH[[0, 3, 1][i]], 8)
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), at + Vector3(0.012, 0, 0)), 0.03, 0.03, 0.01, 6, OAK)
	for a: float in [-0.22, 0.22]:
		k.beam(t * Transform3D(Basis(Vector3.UP, a), Vector3(1.05, top + 0.012, -0.08)), Vector3(0.5, 0.014, 0.035), STEEL)
		k.cylinder(t.translated_local(Vector3(1.33, top, -0.08 - a * 0.36)), 0.05, 0.05, 0.016, 8, coral)
	k.box(t, 1.85, top, -0.2, 0.05, 0.008, 0.28, Color("f2b33d"))
	k.trim_box(t, 1.85, 0.6, -0.335, 0.05, 0.39, 0.008, Color("f2b33d"))
	k.cylinder(t.translated_local(Vector3(2.25, top, 0.02)), 0.075, 0.075, 0.03, 8, INK)
	k.bead(t * Vector3(2.25, top + 0.07, 0.02), 0.07, coral, true)
	_s._spool(k, t.translated_local(Vector3(2.5, top, -0.12)), 0.06, 0.15, Color("2f9fa8"))
	_s._under(k, t, -2.75, 2.75, -0.27)


## Bolts of cloth lying in a pigeonhole with their ends to the street: `across` of them on the board and one fewer
## in each row above. With `loose`, two have an end hanging over the edge.
func _rolls(k: CityMesh, t: Transform3D, at: Vector3, r: float, across: int, rows: int, pick: int, loose: bool) -> void:
	var out := Basis(Vector3.RIGHT, -PI / 2)
	for row in rows:
		for j in across - row:
			var col := CLOTH[(j * 3 + row * 5 + pick) % 8]
			var x := at.x + (j - (across - row - 1) / 2.0) * r * 2.04
			var roll := t * Transform3D(out, Vector3(x, at.y + r + row * r * 1.75, at.z))
			k.cylinder(roll, r, r, 0.28, 8, col, true, CityMesh.shade(col, -0.16))
			k.cylinder(roll.translated_local(Vector3(0, 0.28, 0)), r * 0.36, r * 0.36, 0.006, 6, CREAM)
			if loose and row == 0 and j % 2 == 1:
				k.trim_box(t, x, at.y - 0.3 + j * 0.03, at.z - 0.3, r * 1.7, 0.32 - j * 0.03, 0.012, col)


## The cutting room: shelves of cloth round a curtained fitting room, coats on two arms, a long glass and a sewing
## machine.
func _tailor_room(k: CityMesh, t: Transform3D, deep: float, indigo: Color, coral: Color) -> void:
	# Fitting room in the middle of the back wall.
	k.trim_box(t, 0, FLOOR, deep - 0.06, 1.52, 2.5, 0.12, indigo)
	for i in 6:
		k.trim_box(t, -0.525 + i * 0.21, FLOOR + 0.1, deep - 0.13, 0.21, 2.2, 0.05, CityMesh.shade(coral, 0.08 if i % 2 else -0.1))
	_s._print(k, t, -0.63, 0.63, 0.5, 0.58, CREAM, deep - 0.16)
	k.box(t, 0, 2.34, deep - 0.15, 1.4, 0.04, 0.04, BRASS)
	for unit: Vector2 in [Vector2(2.35, 2), Vector2(-1.65, 1)]:
		var mid := unit.x
		var bays := int(unit.y)
		var wide := bays * 1.4
		var base := 2.35 * signf(mid)
		k.trim_box(t, base, FLOOR, deep - 0.18, 2.84, 0.5, 0.36, indigo)
		for i in 4:
			k.trim_box(t, base - 1.05 + i * 0.7, FLOOR + 0.08, deep - 0.375, 0.62, 0.34, 0.03, CityMesh.shade(indigo, 0.14))
			k.trim_box(t, base - 1.05 + i * 0.7, FLOOR + 0.3, deep - 0.395, 0.14, 0.04, 0.03, BRASS)
		for u in bays + 1:
			k.trim_box(t, mid - wide / 2 + u * 1.4, FLOOR + 0.5, deep - 0.16, 0.05, 2.28, 0.32, OAK)
		for row in 5:
			k.trim_box(t, mid, 0.565 + row * 0.55, deep - 0.17, wide + 0.05, 0.04, 0.34, OAK)
		for b in bays:
			var bay := mid - wide / 2 + 0.7 + b * 1.4
			var n := b + (2 if mid > 0 else 0)
			for row in 4:
				var y := 0.605 + row * 0.55
				match row:
					0:
						_rolls(k, t, Vector3(bay, y, deep - 0.05), 0.09, 7, 3, n, false)
					1:
						for j in 3:
							for l in 3 + (j + n) % 2:
								k.trim_box(t, bay - 0.42 + j * 0.42, y + l * 0.09, deep - 0.2, 0.36, 0.085, 0.26, CLOTH[(j * 3 + l * 5 + n) % 8])
					2:
						_rolls(k, t, Vector3(bay, y, deep - 0.05), 0.125, 5, 2, n + 3, true)
					3:
						k.cylinder(t.translated_local(Vector3(bay - 0.38, y, deep - 0.2)), 0.17, 0.17, 0.2, 10, CLOTH[(n * 3 + 1) % 8])
						k.cylinder(t.translated_local(Vector3(bay - 0.38, y + 0.2, deep - 0.2)), 0.18, 0.18, 0.04, 10, CREAM)
						_s._hat(k, t.translated_local(Vector3(bay + 0.3, y, deep - 0.2)), CLOTH[(n * 3 + 4) % 8], BRASS)
	# Coats on two arms out of the back wall, clear of the shelves, under a shelf of hats.
	for i in 2:
		var x := -3.45 + i * 0.63
		k.trim_box(t, x, 1.95, deep - 0.012, 0.12, 0.2, 0.024, BRASS)
		k.box(t, x, 2.05, deep - 0.38, 0.03, 0.03, 0.76, BRASS)
		k.bead(t * Vector3(x, 2.065, deep - 0.77), 0.03, BRASS, true)
		for n in 2:
			_s._coat(k, t.translated_local(Vector3(x, 2.05, deep - 0.68 + n * 0.3)), CLOTH[[4, 0, 3, 6][i * 2 + n]], INK if i == 1 and n == 0 else CREAM)
	k.trim_box(t, -3.13, 2.215, deep - 0.17, 1.5, 0.04, 0.34, OAK)
	for x: float in [-3.75, -2.5]:
		k.strut(t * Vector3(x, 2.0, deep - 0.02), t * Vector3(x, 2.215, deep - 0.3), 0.03, 0.03, BRASS)
	k.cylinder(t.translated_local(Vector3(-3.5, 2.255, deep - 0.2)), 0.19, 0.19, 0.22, 10, CLOTH[5])
	k.cylinder(t.translated_local(Vector3(-3.5, 2.475, deep - 0.2)), 0.2, 0.2, 0.04, 10, CREAM)
	_s._hat(k, t.translated_local(Vector3(-2.85, 2.255, deep - 0.2)), CLOTH[2], BRASS)
	for i in 2:
		k.cylinder(t.translated_local(Vector3(-3.55, FLOOR + 0.5 + i * 0.2, deep - 0.2)), 0.2 - i * 0.03, 0.2 - i * 0.03, 0.2 - i * 0.03, 10, [CLOTH[1], CREAM][i], true, [CREAM, CLOTH[4]][i])
	# Long glass on the side wall for the fitting.
	k.box(t, -3.87, 0.42, 2.2, 0.05, 1.8, 0.78, BRASS)
	k.box(t, -3.84, 0.49, 2.2, 0.02, 1.66, 0.66, Color("d3eaec"))
	for i in 2:
		k.strut(t * Vector3(-3.826, 1.2 + i * 0.16, 2.02), t * Vector3(-3.826, 1.66 + i * 0.16, 2.3), 0.05 - i * 0.025, 0.004, Color.WHITE, t.basis.x)
	# Sewing table on the other side, the work still under the needle.
	k.box(t, 3.15, FLOOR + 0.7, 2.2, 1.15, 0.05, 0.6, OAK)
	for i in 4:
		k.box(t, 3.15 + (0.5 if i % 2 else -0.5), FLOOR, 2.2 + (0.24 if i < 2 else -0.24), 0.05, 0.7, 0.05, INK)
	k.box(t, 3.15, 0.815, 2.25, 0.56, 0.06, 0.22, INK)
	k.box(t, 3.36, 0.875, 2.25, 0.12, 0.28, 0.16, INK)
	k.box(t, 3.14, 1.085, 2.25, 0.56, 0.11, 0.16, INK)
	k.box(t, 2.92, 0.95, 2.25, 0.1, 0.14, 0.14, INK)
	k.box(t, 2.92, 0.875, 2.25, 0.012, 0.08, 0.012, STEEL)
	_s._print(k, t, 3.0, 3.3, 1.115, 1.165, BRASS, 2.168)
	k.cylinder(t * Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(3.42, 1.03, 2.25)), 0.1, 0.1, 0.03, 10, BRASS)
	k.cylinder(t.translated_local(Vector3(3.2, 1.195, 2.25)), 0.035, 0.035, 0.09, 8, coral)
	k.box(t, 2.86, 0.815, 2.12, 0.34, 0.012, 0.5, CLOTH[0])
	k.trim_box(t, 2.86, 0.47, 1.87, 0.34, 0.35, 0.012, CLOTH[0])
	k.cylinder(t.translated_local(Vector3(2.75, FLOOR, 1.5)), 0.03, 0.03, 0.44, 6, STEEL, false)
	k.cylinder(t.translated_local(Vector3(2.75, FLOOR + 0.44, 1.5)), 0.19, 0.17, 0.07, 10, coral)
	# The season's coats on a step at either end of the counter.
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 3.3, FLOOR, 0.3, 1.12, 0.2, 0.9, indigo)
		k.box(t, s * 3.3, FLOOR + 0.2, 0.3, 1.18, 0.04, 0.96, OAK)
	_s._bust(k, t.translated_local(Vector3(3.3, FLOOR + 0.24, 0.36)), CLOTH[4], CREAM, 0)
	_s._bust(k, t.translated_local(Vector3(-3.3, FLOOR + 0.24, 0.3)), CLOTH[3], Color("34508c"), 2)
	for z: float in [1.0, 2.3]:
		k.box(t, 0, 2.92, z, 7.8, 0.13, 0.14, WOOD)
	for x: float in [-2.4, 0.0, 2.4]:
		_s._globe(k, t, Vector3(x, 2.92, 1.6), 0.14, 0.26)


## Spare-parts stall on the west street: bins of second-hand parts on the threshold, limbs on the wall behind and
## a karakuri put together from what was left over.
func _tinker(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var straw := Color("d6bc8a")
	var teal := Color("2f7f86")
	var red := Color("d5573a")
	var o := Vector4(-4.2, 4.2, FLOOR, 3.0)
	var deep := 3.15
	var h := _block(k, lot, straw, teal, CityMesh.PLASTER)
	_windows(k, lot, 0, [1], [-3.1, 3.1], "shutter", red, CREAM)
	_windows(k, lot, 0, range(2, lot.floors), [-3.1, 0.0, 3.1], "shutter", red, CREAM)
	_windows(k, lot, 1, range(1, lot.floors), [2.6, 6.4], "sash", teal, CREAM)
	_windows(k, lot, -1, [lot.floors - 1], [2.6, 6.4], "sash", teal, CREAM)
	_windows(k, lot, 2, range(1, lot.floors), [-2.6, 2.6], "small", teal, CREAM)
	_b._ac_unit(k, _wall(lot, 1).translated_local(Vector3(4.5, 3.75, 0)))
	_s._downpipe(k, _wall(lot, 1), 0.5, h - 0.05, teal)
	_s._downpipe(k, _wall(lot, 2), w / 2 - 0.3, h - 0.05, teal)
	_s._cog(k, _wall(lot, 1).translated_local(Vector3(1.9, 2.2, -0.012)), 0.62, 10, 0.012, teal, straw)
	_roof_kit(k, t, w, lot.depth, h, Color("c98a58"))
	# A cog over the board, where the middle window of the first storey would be.
	_s._cog(k, t.translated_local(Vector3(0, 5.6, -0.03)), 0.8, 10, 0.12, BRASS, CREAM)
	_s._front(k, t, w, GROUND, [o], straw, CityMesh.PLASTER)
	_s._room(k, t, o, deep, Color("6a4a34"), Color("dba95e"), Color("a39d92"), CityMesh.SLAB)
	_s._corners(k, t, o, deep)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 4.3, 0, -0.05, 0.2, 3.2, 0.24, teal)
		k.box(t, s * 4.3, 0, -0.07, 0.28, 0.4, 0.3, INK)
		k.faced_box(t, s * 4.64, 0, -0.03, 0.46, 0.55, 0.1, Color("a6a39f"), CityMesh.STONE)
	k.box(t, 0, 3.0, -0.05, 8.8, 0.22, 0.24, teal)
	_b.awning(k, t.translated_local(Vector3(0, 3.42, -0.12)), w - 0.5, 1.0, red, CREAM)
	_s._board(k, t, 3.5, w - 0.7, 1.15, teal, CREAM, BRASS, "SECOND WIND SPARES", 0.66)
	_tinker_counter(k, t, teal, red)
	_tinker_room(k, t, deep, teal, red)


## A door laid on crates in the middle, with heads on it, and a sloping tray of small parts to either side.
func _tinker_counter(k: CityMesh, t: Transform3D, teal: Color, red: Color) -> void:
	var glow: Array[Color] = [Color("58d8ff"), Color("ffb347"), Color("7be06a"), Color("ff6f9a")]
	for i in 3:
		_s._crate(k, t.translated_local(Vector3(-1.05 + i * 1.05, FLOOR, 0.02)), 0.96, 0.83, 0.46, [Color("b8845a"), Color("9a6b48"), Color("c59a68")][i], [CREAM, red, CREAM][i])
	k.box(t, 0, FLOOR + 0.83, -0.02, 3.4, 0.07, 0.6, OAK)
	var top := FLOOR + 0.9
	for s: float in [-1.0, 1.0]:
		var at := t.translated_local(Vector3(s * 1.2, top, -0.02))
		k.cylinder(at, 0.17, 0.15, 0.06, 8, INK)
		k.cylinder(at.translated_local(Vector3(0, 0.06, 0)), 0.05, 0.05, 0.07, 6, STEEL)
		_s._show.head(at * Transform3D(Basis(Vector3.UP, s * 0.3), Vector3(0, 0.13, 0.02)), 1.25, "kitsune" if s > 0 else "namazu", glow[1 if s > 0 else 0])
		var card := at * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.05, -0.23))
		k.beam(card, Vector3(0.2, 0.11, 0.012), CREAM)
		_s._print(k, card, -0.07, 0.03, 0.01, 0.03, INK, -0.008)
		_s._print(k, card, 0.0, 0.08, -0.035, -0.015, Color("c9402f"), -0.008)
	k.cylinder(t.translated_local(Vector3(0.88, top, -0.16)), 0.12, 0.11, 0.03, 10, INK)
	k.cylinder(t.translated_local(Vector3(0.88, top + 0.03, -0.16)), 0.1, 0.03, 0.08, 10, BRASS)
	k.box(t, -0.6, top, -0.1, 0.42, 0.03, 0.3, teal)
	for i in 5:
		k.cylinder(t.translated_local(Vector3(-0.75 + i * 0.075, top + 0.03, -0.16 + (i % 2) * 0.12)), 0.04, 0.04, 0.02 + 0.015 * (i % 3), 8, [BRASS, STEEL][i % 2])
	# Trays tilted to the street: cogs on edge, springs, nuts and a forearm.
	for s: float in [-1.0, 1.0]:
		var mid := s * 2.92
		for i in 2:
			_s._crate(k, t.translated_local(Vector3(mid - 0.52 + i * 1.04, FLOOR, 0.05)), 0.94, 0.6, 0.42, [Color("a3754f"), Color("c08f62")][(i + int(s > 0)) % 2], teal if i == 0 else Color.TRANSPARENT)
		var tray := t * Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(mid, 0.82, 0.0))
		k.beam(tray, Vector3(2.3, 0.05, 0.64), Color("8a6448"))
		for z: float in [-0.31, 0.31]:
			k.beam(tray.translated_local(Vector3(0, 0.06, z)), Vector3(2.3, 0.12, 0.03), CityMesh.shade(red, -0.1) if z < 0 else Color("8a6448"))
		for i in 5:
			k.beam(tray.translated_local(Vector3(-1.135 + i * 0.5675, 0.06, 0)), Vector3(0.03, 0.12, 0.62), Color("8a6448"))
		for i in 4:
			var bin := tray.translated_local(Vector3(-0.851 + i * 0.5675, 0.03, 0))
			match (i + int(s > 0)) % 4:
				0:
					for n in 2:
						_s._cog(k, bin * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-0.1 + n * 0.2, 0.1, 0.05 - n * 0.14)), 0.105, 8, 0.03, [BRASS, STEEL][n], INK)
				1:
					for n in 6:
						k.cylinder(bin.translated_local(Vector3(-0.17 + (n % 3) * 0.17, 0, -0.12 + (n / 3) * 0.22)), 0.05, 0.05, 0.13 + 0.03 * (n % 2), 6, [STEEL, BRASS, Color("2f8f98")][n % 3], false)
				2:
					for n in 8:
						k.beam(bin * Transform3D(Basis(Vector3.UP, n * 0.8), Vector3(-0.17 + (n % 4) * 0.11, 0.03 + 0.02 * (n % 2), -0.14 + (n / 4) * 0.24)), Vector3(0.08, 0.05, 0.08), [BRASS, STEEL, INK][n % 3])
				3:
					k.add(CityTech.part(1 + int(s > 0) * 4, "arm_l"), bin * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3.ONE * 0.72), Vector3(0.22, 0.14, 0.02)))
			var card := bin.translated_local(Vector3(0, 0.03, -0.33))
			_s._print(k, card, -0.1, 0.1, -0.02, 0.07, CREAM, -0.002)
			_s._print(k, card, -0.07, 0.04, 0.02, 0.04, INK, -0.004)
	_s._under(k, t, -4.1, 4.1, -0.3)


## Behind the counter: limbs on a board over a bench of boxed parts, a rack of bins and the house special.
func _tinker_room(k: CityMesh, t: Transform3D, deep: float, teal: Color, red: Color) -> void:
	var glow: Array[Color] = [Color("58d8ff"), Color("ffb347"), Color("7be06a"), Color("ff6f9a")]
	k.trim_box(t, 0.6, 1.35, deep - 0.025, 6.6, 1.6, 0.05, Color("8a6448"))
	k.box(t, 0.6, 2.86, deep - 0.1, 6.4, 0.04, 0.04, STEEL)
	for i in 8:
		_s._hung(k, t.translated_local(Vector3(-2.3 + i * 0.83, 2.86, deep - 0.12)), [3, 0, 6, 2, 5, 1, 7, 4][i], ["arm_r", "legs", "arm_l"][i % 3], 1.15, 0.1)
	for i in 9:
		_s._tool(k, t.translated_local(Vector3(-2.0 + i * 0.52, 1.62 + (i % 2) * 0.1, deep - 0.055)), i, 1.15)
	for i in 2:
		_s._cog(k, t.translated_local(Vector3(3.0 + i * 0.5, 2.3 - i * 0.42, deep - 0.06)), 0.3 - i * 0.08, 8, 0.05, [BRASS, STEEL][i], INK)
	# Bench along the back wall.
	k.kind = CityMesh.WOOD
	k.box(t, 0.6, FLOOR, deep - 0.3, 6.6, 0.85, 0.6, Color("6a4531"))
	k.kind = CityMesh.PAINT
	_s._drawers(k, t, 0.6, FLOOR + 0.1, deep - 0.6, 6.4, 0.7, 8, 2, Color("8a5a3c"))
	k.box(t, 0.6, FLOOR + 0.85, deep - 0.32, 6.7, 0.05, 0.66, OAK)
	var top := FLOOR + 0.9
	for i in 4:
		_s._boxed(k, t * Transform3D(Basis(Vector3.UP, (i % 3 - 1) * 0.12), Vector3(-1.9 + i * 0.6, top, deep - 0.3)), 0.44, 0.5, 0.3, [red, Color("2f8f98"), Color("f2b33d"), CREAM][i], i + 2)
	_s._show.torso(t.translated_local(Vector3(0.9, top + 0.02, deep - 0.34)), 1.0, "komainu", glow[2])
	for i in 3:
		_s._jar(k, t.translated_local(Vector3(1.75 + i * 0.36, top, deep - 0.3)), 1.1, glow[i])
	_s._crate(k, t.translated_local(Vector3(3.3, top, deep - 0.32)), 0.7, 0.45, 0.5, Color("b8845a"), teal)
	# Rack of bins along one wall.
	_s._rack(k, t, 3.85, 1.45, 0.6, 1.9, [0.55, 1.15, 1.75], Color("5a6670"))
	for row in 3:
		var y := 0.55 + row * 0.6
		for i in 4:
			var z := 0.72 + i * 0.47
			if (i + row) % 3 == 0:
				_s._tins(k, t, Vector3(3.68, y, z), 2, 0.2, 0.08, 0.2, [red, Color("f2b33d"), teal])
			else:
				k.box(t, 3.85, y, z, 0.46, 0.2 + 0.06 * ((i + row) % 2), 0.38, [Color("2f8f98"), Color("f2b33d"), red, Color("34508c"), CREAM][(i * 2 + row) % 5])
	# Put together from what nobody bought: no two parts of one make.
	_s._crate(k, t.translated_local(Vector3(-3.35, FLOOR, 1.9)), 1.2, 0.56, 1.1, Color("9a6b48"), red)
	_s._show.robot(t * Transform3D(Basis(Vector3.UP, -0.35), Vector3(-3.35, FLOOR + 0.57, 1.9)), 1.25, {"head": "kamado", "torso": "tsubame", "arm_r": "komainu", "arm_l": "hanabi", "legs": "namazu"}, glow[1])
	k.trim_box(t, -3.6, 1.55, deep - 0.02, 0.9, 1.1, 0.03, CREAM)
	for n in 4:
		_s._print(k, t, -3.9, -3.3 - (n % 2) * 0.15, 2.38 - n * 0.2, 2.44 - n * 0.2, INK if n else red, deep - 0.04)
	# Limbs on cords over the trays, clear of the middle: the rail hangs under the edge of the awning, so that
	# nothing on it is cut off from the pavement.
	k.box(t, 0, 2.58, 0.22, 8.2, 0.05, 0.05, STEEL)
	for x: float in [-4.0, -1.45, 1.45, 4.0]:
		k.box(t, x, 2.63, 0.22, 0.03, 0.4, 0.03, STEEL)
	for i in 6:
		var x := (-3.75 + i * 0.6) if i < 3 else (2.55 + (i - 3) * 0.6)
		_s._hung(k, t.translated_local(Vector3(x, 2.58, 0.22)), (i * 3 + 2) % 8, "legs" if i % 2 else "arm_l", 0.85, 0.18)
	for x: float in [-2.1, 2.1]:
		_s._lamp(k, t, Vector3(x, 3.0, 1.5), 0.32, teal)


## Fitters on the quay: a shed open to the water, a karakuri on the hoist and another on the stand.
func _drydock(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 6.2
	var wall := Color("7f9aa6")
	var trim := Color("fbf1da")
	var navy := Color("34508c")
	var amber := Color("f2b33d")
	var o := Vector4(-5.2, 5.2, FLOOR, 4.4)
	var deep := 4.95
	_s._shell(k, t, w, h, d, 4.7, wall, CityMesh.CLAD)
	_s._front(k, t, w, 4.7, [o], wall, CityMesh.CLAD)
	_b.gable_roof(k, t, w, d, h, 2.6, 0.6, Color("4d6782"), wall, trim, Vector2(0.11, 0.11))
	for x: float in [-w / 2, w / 2]:
		k.box(t, x, 0, 0, 0.24, h, 0.24, trim)
		k.box(t, x, 0, d, 0.24, h, 0.24, trim)
		k.faced_box(t, x, 0, d / 2, 0.12, 0.55, d - 0.2, Color("a6a39f"), CityMesh.STONE)
	k.faced_box(t, 0, 0, d, w - 0.2, 0.55, 0.12, Color("a6a39f"), CityMesh.STONE)
	_windows(k, lot, 2, [1], [-3.2, 3.2], "wide", wall, trim, -0.1)
	# The yard side: the house colours in a band, its cog painted between the windows, a door under it.
	var rear := _wall(lot, 2)
	k.trim_box(rear, 0, 0.55, -0.01, w - 0.5, 0.62, 0.02, navy)
	k.trim_box(rear, 0, 1.17, -0.01, w - 0.5, 0.08, 0.02, amber)
	_s._cog(k, rear.translated_local(Vector3(0, 4.05, -0.014)), 0.72, 10, 0.014, trim, wall)
	_s._back_door(k, rear, 0, navy, trim)
	_s._room(k, t, o, deep, Color("56686a"), Color("c2d3c8"), Color("9a968f"), CityMesh.SLAB)
	_s._corners(k, t, o, deep)
	# Steel portal with its shutter rolled up under the beam.
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 5.33, 0, -0.06, 0.26, 4.4, 0.3, navy)
		for i in 6:
			k.trim_box(t, s * 5.33, 0.05 + i * 0.15, -0.22, 0.27, 0.15, 0.02, amber if i % 2 == 0 else INK)
		k.faced_box(t, s * 5.8, 0, -0.03, 0.65, 0.55, 0.1, Color("a6a39f"), CityMesh.STONE)
	k.box(t, 0, 4.4, -0.06, 10.92, 0.3, 0.3, navy)
	k.box(t, 0, 4.04, 0.14, 10.3, 0.36, 0.34, Color("dfe6ee"))
	for i in 2:
		k.trim_box(t, 0, 4.14 + i * 0.12, -0.04, 10.3, 0.03, 0.02, Color("b5bcc4"))
	k.box(t, 0, 3.98, 0.14, 10.3, 0.06, 0.1, amber)
	_s._board(k, t, 4.74, 9.4, 1.0, navy, CREAM, amber, "SLIPWAY FITTERS", 0.62)
	for x: float in [-3.4, 3.4]:
		k.strut(t * Vector3(x, 5.76, -0.3), t * Vector3(x, 5.9, -0.95), 0.04, 0.04, INK)
		k.cylinder(t.translated_local(Vector3(x, 5.72, -0.95)), 0.2, 0.06, 0.16, 8, navy)
		k.under(t.translated_local(Vector3(x, 5.72, -0.95)), 0.2, navy, 8)
	_drydock_desk(k, t, navy, amber)
	_drydock_bays(k, t, navy, amber)
	_drydock_back(k, t, deep, navy, amber)


## Service desk in the mouth of the shed, and a chain from it to either post: nobody walks in under the hoist.
func _drydock_desk(k: CityMesh, t: Transform3D, navy: Color, amber: Color) -> void:
	k.box(t, 0, FLOOR, 0.02, 3.1, 0.1, 0.44, INK)
	k.kind = CityMesh.METAL
	k.box(t, 0, FLOOR + 0.1, 0, 3.2, 0.76, 0.5, navy)
	for i in 4:
		k.trim_box(t, -1.2 + i * 0.8, 0.26, -0.265, 0.7, 0.56, 0.03, CityMesh.shade(navy, 0.14))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 0.925, -0.02, 3.4, 0.06, 0.62, Color("c5ccd0"))
	_s._cog(k, t.translated_local(Vector3(0, 0.54, -0.282)), 0.2, 8, 0.03, amber, amber)
	var top := 0.985
	k.add(CityTech.part(2, "arm_r"), t * Transform3D(Basis(Vector3.BACK, PI / 2 - 0.05), Vector3(-0.85, top + 0.1, -0.03)))
	k.beam(t * Transform3D(Basis(Vector3.UP, 0.4), Vector3(-1.45, top + 0.02, -0.18)), Vector3(0.16, 0.012, 0.1), CREAM)
	k.beam(t * Transform3D(Basis(Vector3.UP, -0.2), Vector3(1.0, top + 0.012, -0.05)), Vector3(0.26, 0.02, 0.34), Color("8a6448"))
	k.beam(t * Transform3D(Basis(Vector3.UP, -0.2), Vector3(1.0, top + 0.026, -0.04)), Vector3(0.22, 0.008, 0.28), CREAM)
	k.cylinder(t.translated_local(Vector3(1.42, top, 0.05)), 0.055, 0.045, 0.11, 8, Color("e2543b"))
	k.cylinder(t.translated_local(Vector3(1.45, top, -0.2)), 0.1, 0.09, 0.025, 10, INK)
	k.cylinder(t.translated_local(Vector3(1.45, top + 0.025, -0.2)), 0.085, 0.03, 0.07, 10, BRASS)
	_s._under(k, t, -1.75, 1.75, -0.27)
	var f := k.fine()
	for s: float in [-1.0, 1.0]:
		for x: float in [1.95, 4.95]:
			var post := t.translated_local(Vector3(s * x, FLOOR, -0.02))
			k.cylinder(post, 0.16, 0.13, 0.05, 10, INK)
			k.cylinder(post.translated_local(Vector3(0, 0.05, 0)), 0.035, 0.035, 0.85, 8, amber, false)
			k.bead(post * Vector3(0, 0.93, 0), 0.055, amber, true)
		var last := t * Vector3(s * 1.95, 0.9, -0.02)
		for i in range(1, 9):
			var u := i / 8.0
			var next := t * Vector3(s * lerpf(1.95, 4.95, u), 0.9 - sin(u * PI) * 0.28, -0.02)
			f.strut(last, next, 0.03, 0.03, amber if i % 2 else INK)
			last = next
		var plate := t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(s * 3.45, 0.5, -0.045))
		k.cylinder(plate, 0.15, 0.15, 0.015, 12, Color("d8452f"))
		_s._print(k, t, s * 3.45 - 0.1, s * 3.45 + 0.1, 0.48, 0.52, CREAM, -0.064)
	for i in 26:
		var x := -5.2 + i * 0.4
		if absf(x + 0.2) > 1.75:
			_s._flat(k, t, x, x + 0.4, 0.03, 0.2, amber if i % 2 else INK)


## The work in hand: one karakuri slung from the hoist with its feet off the ground, one on the stand under the arm.
func _drydock_bays(k: CityMesh, t: Transform3D, navy: Color, amber: Color) -> void:
	for z: float in [1.0, 2.6, 4.2]:
		k.box(t, 0, 4.2, z, 10.4, 0.16, 0.16, INK)
		k.box(t, 3.05, 3.96, z, 0.08, 0.24, 0.08, INK)
	k.box(t, 3.05, 3.72, 2.5, 0.18, 0.24, 4.7, amber)
	k.box(t, 3.05, 3.46, 2.6, 0.36, 0.26, 0.46, INK)
	k.box(t, 3.05, 2.92, 2.6, 0.035, 0.54, 0.035, STEEL)
	k.box(t, 3.05, 2.86, 2.6, 0.9, 0.07, 0.07, amber)
	for s: float in [-1.0, 1.0]:
		k.strut(t * Vector3(3.05 + s * 0.42, 2.88, 2.6), t * Vector3(3.05 + s * 0.38, 2.2, 2.6), 0.05, 0.02, CREAM, t.basis.z)
	_s._show.robot(t * Transform3D(Basis(Vector3.UP, 0.3), Vector3(3.05, 0.95, 2.6)), 1.4, {"head": "namazu", "torso": "namazu", "arm_r": "komainu", "arm_l": "namazu", "legs": "shirasagi"}, Color("58d8ff"))
	k.box(t, 3.05, FLOOR, 2.6, 1.6, 0.05, 1.4, INK)
	for s: float in [-1.0, 1.0]:
		k.box(t, 3.05, FLOOR + 0.05, 2.6 + s * 0.66, 1.6, 0.03, 0.08, amber)
		k.box(t, 3.05 + s * 0.76, FLOOR + 0.05, 2.6, 0.08, 0.03, 1.24, amber)
	k.add(CityTech.part(3, "legs"), t * Transform3D(Basis(Vector3.UP, 0.5), Vector3(3.55, FLOOR + 0.05, 2.3)))
	_s._stand(k, t.translated_local(Vector3(-2.8, FLOOR, 3.0)), 0.62, 0.24, amber)
	_s._show.robot(t * Transform3D(Basis(Vector3.UP, -0.3), Vector3(-2.8, FLOOR + 0.28, 3.0)), 1.35, {"head": "komainu", "torso": "kamado", "arm_r": "kamado", "arm_l": "silent", "legs": "kamado"}, Color("ffb347"))
	CityTech.repair_arm(k, t.translated_local(Vector3(-4.72, FLOOR, 4.42)), Vector3(1.57, 1.55, -1.27), Color("f28a3c"), 0.8)
	# Drums by one wall, a rack of crates and reels by the other.
	for i in 2:
		var drum := t.translated_local(Vector3(-4.65, FLOOR, 0.85 + i * 0.75))
		var col: Color = [Color("2f8f98"), Color("d8452f")][i]
		k.cylinder(drum, 0.3, 0.3, 0.9, 12, col, true, CityMesh.shade(col, 0.2))
		for y: float in [0.28, 0.6]:
			k.cylinder(drum.translated_local(Vector3(0, y, 0)), 0.315, 0.315, 0.04, 12, CityMesh.shade(col, -0.25), false)
	_s._rack(k, t, 4.85, 1.3, 0.66, 1.9, [0.6, 1.4, 2.2], Color("5a6670"))
	for row in 3:
		var y := 0.6 + row * 0.8
		_s._crate(k, t.translated_local(Vector3(4.85, y, 0.8 + (row % 2) * 0.9)), 0.56, 0.42, 0.6, [Color("b8845a"), Color("c59a68"), Color("9a6b48")][row], navy if row == 1 else Color.TRANSPARENT)
		var reel := t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(5.1, y + 0.26, 1.75 - (row % 2) * 0.9))
		k.cylinder(reel, 0.26, 0.26, 0.05, 10, INK)
		k.cylinder(reel.translated_local(Vector3(0, 0.05, 0)), 0.2, 0.2, 0.4, 10, [amber, Color("2f8f98"), Color("d8452f")][row], false)
		k.cylinder(reel.translated_local(Vector3(0, 0.45, 0)), 0.26, 0.26, 0.05, 10, INK)
		k.under(reel.translated_local(Vector3(0, 0.45, 0)), 0.26, INK, 10)
	_s._lamp(k, t, Vector3(-2.8, 4.2, 1.6), 0.5, navy, 0.36)
	_s._lamp(k, t, Vector3(0, 4.2, 3.3), 0.5, navy, 0.36)
	_s._lamp(k, t, Vector3(4.4, 4.2, 3.9), 0.5, navy, 0.36)


## The back wall: bench, vice and tool board, a roller cabinet under a ship's screw on its board, the clock, the
## week's jobs on a chart over the gas bottles, and a pipe the length of it.
func _drydock_back(k: CityMesh, t: Transform3D, deep: float, navy: Color, amber: Color) -> void:
	var red := Color("d8452f")
	k.kind = CityMesh.WOOD
	k.box(t, -2.45, FLOOR, deep - 0.32, 3.5, 0.86, 0.64, Color("6a4531"))
	k.kind = CityMesh.PAINT
	_s._drawers(k, t, -2.45, FLOOR + 0.1, deep - 0.64, 3.3, 0.7, 4, 2, Color("8a5a3c"))
	k.box(t, -2.45, FLOOR + 0.86, deep - 0.34, 3.6, 0.06, 0.7, OAK)
	var top := FLOOR + 0.92
	k.box(t, -1.2, top, deep - 0.5, 0.3, 0.08, 0.24, INK)
	k.box(t, -1.2, top + 0.08, deep - 0.5, 0.12, 0.16, 0.3, STEEL)
	k.box(t, -1.2, top + 0.2, deep - 0.66, 0.34, 0.03, 0.03, STEEL)
	_s._tins(k, t, Vector3(-3.9, top, deep - 0.3), 4, 0.26, 0.1, 0.24, [amber, Color("2f8f98"), CREAM, red])
	k.trim_box(t, -2.55, 1.45, deep - 0.025, 3.1, 1.3, 0.05, Color("8a6448"))
	for i in 10:
		_s._tool(k, t.translated_local(Vector3(-3.86 + i * 0.29, 1.78 + (i % 2) * 0.16, deep - 0.06)), i, 1.15)
	k.box(t, -2.55, 2.95, deep - 0.16, 3.3, 0.04, 0.3, OAK)
	_s._tins(k, t, Vector3(-3.95, 2.99, deep - 0.16), 7, 0.46, 0.11, 0.26, [red, CREAM, navy, amber, Color("2f8f98")])
	# Roller cabinet.
	k.kind = CityMesh.METAL
	k.box(t, 0.6, FLOOR + 0.12, deep - 0.34, 1.6, 1.0, 0.6, red)
	k.kind = CityMesh.PAINT
	_s._drawers(k, t, 0.6, FLOOR + 0.16, deep - 0.64, 1.5, 0.92, 1, 5, Color("e2664f"))
	for x: float in [-0.1, 1.3]:
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x + 0.03, FLOOR + 0.07, deep - 0.34)), 0.07, 0.07, 0.06, 8, INK)
	k.add(CityTech.part(6, "head"), t * Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3.ONE * 1.3), Vector3(0.6, FLOOR + 1.12, deep - 0.36)))
	# Ship's screw on a stub of shaft, bolted through a board on the wall over the cabinet.
	var screw := Vector2(0.72, 2.85)
	var out := Basis(Vector3.RIGHT, -PI / 2)
	k.kind = CityMesh.WOOD
	k.trim_box(t, screw.x, screw.y - 0.64, deep - 0.02, 1.28, 1.28, 0.04, Color("6a4531"))
	k.kind = CityMesh.PAINT
	for i in 4:
		k.bead(t * Vector3(screw.x + [-0.54, 0.54, 0.54, -0.54][i], screw.y + [-0.54, -0.54, 0.54, 0.54][i], deep - 0.045), 0.035, BRASS, true)
	k.cylinder(t * Transform3D(out, Vector3(screw.x, screw.y, deep - 0.04)), 0.2, 0.2, 0.04, 12, INK)
	k.cylinder(t * Transform3D(out, Vector3(screw.x, screw.y, deep - 0.08)), 0.07, 0.07, 0.12, 8, STEEL, false)
	k.cylinder(t * Transform3D(out, Vector3(screw.x, screw.y, deep - 0.18)), 0.15, 0.1, 0.2, 10, BRASS)
	k.bead(t * Vector3(screw.x, screw.y, deep - 0.39), 0.05, STEEL, true)
	for i in 3:
		var a := TAU * i / 3 + 0.3
		k.beam(t * Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.UP, 0.45), Vector3(screw.x - sin(a) * 0.33, screw.y + cos(a) * 0.33, deep - 0.28)), Vector3(0.3, 0.46, 0.04), CityMesh.shade(BRASS, 0.1 * (i - 1)))
	# Clock, ticks and hands only.
	var clock := Vector2(-0.5, 3.05)
	var dial := t * Transform3D(out, Vector3(clock.x, clock.y, deep))
	k.cylinder(dial, 0.28, 0.28, 0.06, 16, navy)
	k.cylinder(dial.translated_local(Vector3(0, 0.06, 0)), 0.235, 0.235, 0.006, 16, CREAM)
	for i in 12:
		var a := TAU * i / 12
		k.beam(t * Transform3D(Basis(Vector3.BACK, a), Vector3(clock.x - sin(a) * 0.19, clock.y + cos(a) * 0.19, deep - 0.07)), Vector3(0.018 if i % 3 else 0.032, 0.045 if i % 3 else 0.07, 0.006), INK)
	for i in 2:
		var a: float = [1.0, -0.55][i]
		var long: float = [0.13, 0.19][i]
		k.beam(t * Transform3D(Basis(Vector3.BACK, a), Vector3(clock.x - sin(a) * long / 2, clock.y + cos(a) * long / 2, deep - 0.074)), Vector3(0.026 - i * 0.008, long, 0.006), INK)
	k.bead(t * Vector3(clock.x, clock.y, deep - 0.08), 0.022, amber, true)
	# The week's jobs, a bar for each boat.
	var sheet := 2.3
	var foot := 1.74
	k.trim_box(t, sheet, foot, deep - 0.012, 1.56, 1.1, 0.024, CREAM)
	_s._print(k, t, sheet - 0.7, sheet + 0.7, foot + 0.92, foot + 1.02, navy, deep - 0.027)
	for i in 6:
		_s._print(k, t, sheet + 0.5 - i * 0.22 - 0.004, sheet + 0.5 - i * 0.22 + 0.004, foot + 0.08, foot + 0.88, Color("b9ad98"), deep - 0.026)
	for row in 5:
		var y := foot + 0.72 - row * 0.15
		var from: float = [0.0, 0.2, 0.42, 0.1, 0.62][row]
		var long: float = [0.46, 0.5, 0.56, 0.86, 0.34][row]
		_s._print(k, t, sheet + 0.57, sheet + 0.67, y, y + 0.09, INK, deep - 0.027)
		_s._print(k, t, sheet + 0.5 - from - long, sheet + 0.5 - from, y, y + 0.09, [amber, Color("2f8f98"), red, navy, Color("6fae58")][row], deep - 0.028)
	_s._print(k, t, sheet - 0.06, sheet - 0.045, foot + 0.06, foot + 0.9, red, deep - 0.03)
	for i in 4:
		k.bead(t * Vector3(sheet + [-0.72, 0.72, 0.72, -0.72][i], foot + [0.06, 0.06, 1.04, 1.04][i], deep - 0.03), 0.025, red, true)
	# Gas bottles chained to the wall under the chart, and a pipe the length of the wall under the beams.
	for i in 2:
		var bottle := t.translated_local(Vector3(1.9 + i * 0.44, FLOOR, deep - 0.3))
		var col: Color = [Color("6fae58"), red][i]
		k.cylinder(bottle, 0.17, 0.17, 1.35, 10, col, false)
		k.cylinder(bottle.translated_local(Vector3(0, 1.35, 0)), 0.17, 0.06, 0.16, 10, CityMesh.shade(col, -0.15))
		k.cylinder(bottle.translated_local(Vector3(0, 1.51, 0)), 0.05, 0.05, 0.12, 6, BRASS)
	k.box(t, 2.12, 1.0, deep - 0.5, 0.95, 0.04, 0.02, STEEL)
	var pipe := Color("c9a53a")
	k.box(t, 0, 3.62, deep - 0.075, 10.3, 0.07, 0.07, pipe)
	for i in 7:
		k.box(t, -4.8 + i * 1.6, 3.59, deep - 0.06, 0.06, 0.13, 0.12, INK)
	k.box(t, 4.9, FLOOR, deep - 0.075, 0.05, 3.62 - FLOOR, 0.05, pipe)
	k.box(t, 4.9, 1.3, deep - 0.09, 0.16, 0.14, 0.1, BRASS)
	k.box(t, 3.5, 3.58, deep - 0.09, 0.16, 0.15, 0.1, BRASS)
	k.cylinder(t * Transform3D(out, Vector3(3.5, 3.655, deep - 0.14)), 0.15, 0.15, 0.03, 8, red)
	k.bead(t * Vector3(3.5, 3.655, deep - 0.18), 0.03, INK, true)
	_drydock_sides(k, t, navy, amber)


## The side walls: an oar and a boat hook on pegs, a coil of line and the tide on a chart by the rack; across the
## shed the life ring over the drums, a shelf of tins and the water pipe with its tap.
func _drydock_sides(k: CityMesh, t: Transform3D, navy: Color, amber: Color) -> void:
	var red := Color("d8452f")
	var left := t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(5.2, 0, 0))
	var right := t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-5.2, 0, 0))
	# Oar and boat hook.
	for i in 2:
		var y := 3.2 + i * 0.3
		k.box(left, -2.3 - i * 0.15, y, -0.07, 2.7 + i * 0.3, 0.05, 0.05, OAK if i == 0 else Color("c59a68"))
		for u: float in [-1.4, -3.2]:
			k.box(left, u, y - 0.05, -0.06, 0.05, 0.05, 0.12, INK)
	k.box(left, -3.75, 3.14, -0.07, 0.62, 0.17, 0.03, CityMesh.shade(OAK, 0.12))
	k.box(left, -3.75, 3.19, -0.086, 0.5, 0.05, 0.005, red)
	k.box(left, -0.95, 3.5, -0.07, 0.16, 0.05, 0.05, BRASS)
	k.box(left, -0.9, 3.4, -0.07, 0.04, 0.12, 0.04, BRASS)
	# Coil of line on a peg.
	k.box(left, -3.4, 2.84, -0.07, 0.06, 0.06, 0.14, INK)
	for ring in 2:
		for i in 10:
			var a := TAU * i / 10
			var c := TAU * (i + 1) / 10
			var r := 0.27 - ring * 0.06
			k.strut(left * Vector3(-3.4 + cos(a) * r, 2.6 + sin(a) * r * 1.15, -0.06 - ring * 0.03), left * Vector3(-3.4 + cos(c) * r, 2.6 + sin(c) * r * 1.15, -0.06 - ring * 0.03), 0.06, 0.05, Color("d8c08a") if ring == 0 else Color("c4a872"), left.basis.z)
	# The tide through the week.
	k.trim_box(left, -3.4, 1.25, -0.012, 1.1, 0.86, 0.024, CREAM)
	_s._print(k, left, -3.87, -2.93, 1.36, 1.375, INK, -0.027)
	_s._print(k, left, -2.945, -2.93, 1.36, 2.0, INK, -0.027)
	for i in 5:
		_s._print(k, left, -3.87, -2.93, 1.5 + i * 0.12, 1.506 + i * 0.12, Color("b9ad98"), -0.026)
	for line in 2:
		var last := Vector3.ZERO
		for i in 9:
			var at := Vector3(-2.96 - i * 0.11, 1.68 + sin(i * 1.5 + line * 2.0) * (0.2 - line * 0.08) + line * 0.05, -0.03)
			if i > 0:
				k.strut(left * last, left * at, 0.022, 0.006, [navy, red][line], left.basis.z)
			last = at
	for i in 4:
		k.bead(left * Vector3(-3.4 + [-0.5, 0.5, 0.5, -0.5][i], [1.3, 1.3, 2.06, 2.06][i], -0.03), 0.025, navy, true)
	# Life ring on its hook, over the drums.
	k.box(right, 1.25, 2.72, -0.07, 0.06, 0.06, 0.14, INK)
	for i in 8:
		var a := TAU * i / 8
		var c := TAU * (i + 1) / 8
		k.strut(right * Vector3(1.25 + cos(a) * 0.4, 2.3 + sin(a) * 0.4, -0.08), right * Vector3(1.25 + cos(c) * 0.4, 2.3 + sin(c) * 0.4, -0.08), 0.15, 0.1, CREAM if i % 2 else red, right.basis.z)
	# Shelf of tins.
	k.box(right, 2.9, 1.9, -0.13, 1.3, 0.04, 0.26, OAK)
	for u: float in [2.35, 3.45]:
		k.strut(right * Vector3(u, 1.66, -0.02), right * Vector3(u, 1.9, -0.24), 0.04, 0.04, INK)
	_s._tins(k, right, Vector3(2.4, 1.94, -0.13), 5, 0.25, 0.1, 0.24, [navy, amber, CREAM, Color("2f8f98"), red])
	# Water pipe under the beams, a valve on it and a tap by the door.
	var pipe := Color("8fa3ad")
	k.box(right, 2.6, 3.62, -0.075, 4.6, 0.07, 0.07, pipe)
	for i in 4:
		k.box(right, 0.5 + i * 1.4, 3.59, -0.06, 0.06, 0.13, 0.12, INK)
	k.box(right, 2.2, 3.58, -0.09, 0.16, 0.15, 0.1, BRASS)
	k.cylinder(right * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(2.2, 3.655, -0.14)), 0.15, 0.15, 0.03, 8, navy)
	k.box(right, 0.3, 1.5, -0.075, 0.05, 2.15, 0.05, pipe)
	k.box(right, 0.3, 1.42, -0.1, 0.1, 0.1, 0.14, BRASS)
	k.box(right, 0.3, 1.34, -0.17, 0.04, 0.1, 0.04, BRASS)
	k.box(right, 0.3, 1.52, -0.1, 0.16, 0.025, 0.03, red)


## Tuning pit across from the stadium: a workbench on the threshold, the rolling road and the timing board behind.
func _pit(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var grey := Color("d6d2c8")
	var coal := Color("3a3f4c")
	var red := Color("d8452f")
	var o := Vector4(-3.3, 3.3, FLOOR, 3.05)
	var deep := 4.15
	var h := _block(k, lot, grey, coal, CityMesh.PANEL)
	var storeys := range(1, lot.floors)
	_windows(k, lot, 0, storeys, [-2.45, 0.0, 2.45], "wide", coal, CREAM, 1.45)
	_windows(k, lot, 2, storeys, [-2.0, 2.0], "sash", coal, CREAM)
	for face: int in [-1, 1, 2]:
		var run := w if face == 2 else d
		if face != 2:
			_windows(k, lot, face, storeys, [2.4, 6.6], "sash", coal, CREAM)
		# A racing stripe runs round the house.
		var side := _wall(lot, face)
		var mid := 0.0 if face == 2 else face * run / 2
		k.trim_box(side, mid, 1.15, -0.01, run - 0.5, 0.34, 0.02, red)
		k.trim_box(side, mid, 1.55, -0.01, run - 0.5, 0.06, 0.02, CREAM)
		if face == 2:
			_s._back_door(k, side, -w * 0.22, coal, CREAM)
			_s._downpipe(k, side, w / 2 - 0.3, h - 0.05, coal)
		else:
			_s._downpipe(k, side, face * (d - 0.32), h - 0.05, coal)
			k.add(_b._stamp("small", coal, CREAM), side.translated_local(Vector3(face * 6.6, 1.95, 0)))
			# A chequered flag painted by the corner.
			k.trim_box(side, face * 1.45, 1.86, -0.01, 1.62, 1.12, 0.02, coal)
			k.trim_box(side, face * 1.45, 1.92, -0.015, 1.5, 1.0, 0.03, CREAM)
			for i in 24:
				if (i % 6 + i / 6) % 2 == 0:
					var x := face * 1.45 - 0.75 + (i % 6) * 0.25
					_s._print(k, side, x, x + 0.25, 1.92 + (i / 6) * 0.25, 2.17 + (i / 6) * 0.25, INK, -0.032)
	_b._ac_unit(k, _wall(lot, -1).translated_local(Vector3(-4.5, 3.75, 0)))
	_roof_kit(k, t, w, d, h, red)
	_s._front(k, t, w, GROUND, [o], grey, CityMesh.PANEL)
	_s._room(k, t, o, deep, Color("1d2f44"), Color("3f8fa6"), Color("74747c"), CityMesh.SLAB)
	_s._corners(k, t, o, deep)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 3.4, 0, -0.05, 0.2, 3.2, 0.24, coal)
		k.box(t, s * 3.4, 0, -0.07, 0.28, 0.4, 0.3, INK)
		k.faced_box(t, s * 3.69, 0, -0.03, 0.36, 0.55, 0.1, Color("a6a39f"), CityMesh.STONE)
	k.box(t, 0, 3.05, -0.05, 7.0, 0.14, 0.24, coal)
	# Chequered band under the board.
	k.trim_box(t, 0, 3.19, -0.02, 7.0, 0.32, 0.04, CREAM)
	for i in 44:
		for row in 2:
			if (i + row) % 2 == 0:
				_s._print(k, t, -3.5 + i * 0.159, -3.5 + (i + 1) * 0.159, 3.19 + row * 0.16, 3.35 + row * 0.16, INK, -0.044)
	_s._board(k, t, 3.56, w - 0.7, 1.05, red, CREAM, INK, "THE PIT STOP", 0.7)
	k.kind = CityMesh.NEON
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 3.24, FLOOR + 0.02, 0.03, 0.035, 2.94, 0.05, CYAN)
	k.box(t, 0, 2.98, 0.03, 6.44, 0.035, 0.05, CYAN)
	k.kind = CityMesh.PAINT
	# A stopwatch on the hanging sign.
	var sign_at := _s._bracket(k, t, w / 2 - 0.2, 2.45, CREAM, red)
	for x: float in [-0.066, 0.066]:
		var face := sign_at * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0, 0))
		k.box(face, 0, 0.2, 0, 0.08, 0.06, 0.02, INK)
		for n in 4:
			k.beam(face * Transform3D(Basis(Vector3.BACK, n * PI / 2), Vector3(sin(n * PI / 2) * 0.2, -cos(n * PI / 2) * 0.2, 0)), Vector3(0.03, 0.06, 0.02), INK)
		k.beam(face * Transform3D(Basis(Vector3.BACK, -0.7), Vector3(0.05, 0.06, 0)), Vector3(0.03, 0.2, 0.02), red)
	_pit_bench(k, t, coal, red)
	_pit_room(k, t, deep, coal, red)


## The workbench: vice, a forearm waiting for its spring, a gauge and a tray of cogs, with a toolbox on the shelf under it.
func _pit_bench(k: CityMesh, t: Transform3D, coal: Color, red: Color) -> void:
	for x: float in [-2.95, -1.0, 1.0, 2.95]:
		k.box(t, x, FLOOR, 0.0, 0.1, 0.84, 0.46, coal)
	k.box(t, 0, 0.3, 0.02, 5.9, 0.05, 0.44, coal)
	k.box(t, 0, 0.9, -0.02, 6.1, 0.08, 0.62, OAK)
	k.box(t, 0, 0.78, -0.25, 5.9, 0.12, 0.03, red)
	for i in 3:
		_s._print(k, t, -0.14 + i * 0.1, -0.08 + i * 0.1, 0.8, 0.88, CREAM, -0.268)
	var top := 0.98
	k.box(t, -1.95, 0.35, 0.0, 0.72, 0.32, 0.36, red)
	k.box(t, -1.95, 0.67, 0.0, 0.3, 0.05, 0.05, CREAM)
	_s._crate(k, t.translated_local(Vector3(2.0, 0.35, 0.02)), 0.8, 0.36, 0.38, Color("b8845a"), coal)
	for i in 4:
		k.cylinder(t.translated_local(Vector3(0.1 + i * 0.2, 0.35, 0.0)), 0.07, 0.07, 0.2 + 0.05 * (i % 2), 8, [STEEL, BRASS][i % 2], false)
	k.box(t, 2.45, top, 0.0, 0.3, 0.08, 0.24, INK)
	k.box(t, 2.45, top + 0.08, 0.02, 0.12, 0.16, 0.3, STEEL)
	k.box(t, 2.45, top + 0.2, -0.16, 0.34, 0.03, 0.03, STEEL)
	k.add(CityTech.part(5, "arm_r"), t * Transform3D(Basis(Vector3.BACK, PI / 2 - 0.05), Vector3(1.9, top + 0.11, -0.04)))
	k.box(t, -2.3, top, 0.05, 0.2, 0.06, 0.16, INK)
	k.box(t, -2.3, top + 0.06, 0.05, 0.05, 0.1, 0.05, STEEL)
	var dial := t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(-2.3, top + 0.3, 0.02))
	k.cylinder(dial, 0.16, 0.16, 0.06, 12, coal)
	k.cylinder(dial.translated_local(Vector3(0, 0.06, 0)), 0.13, 0.13, 0.01, 12, CREAM)
	k.beam(t * Transform3D(Basis(Vector3.BACK, 0.8), Vector3(-2.3, top + 0.3, -0.055)), Vector3(0.016, 0.2, 0.008), red)
	k.beam(t * Transform3D(Basis(Vector3.UP, 0.25), Vector3(-1.35, top + 0.02, -0.1)), Vector3(0.6, 0.03, 0.04), STEEL)
	k.beam(t * Transform3D(Basis(Vector3.UP, 0.25), Vector3(-1.1, top + 0.025, -0.165)), Vector3(0.2, 0.05, 0.06), red)
	k.box(t, 1.05, top, -0.08, 0.42, 0.03, 0.3, coal)
	for i in 5:
		k.cylinder(t.translated_local(Vector3(0.9 + i * 0.075, top + 0.03, -0.14 + (i % 2) * 0.12)), 0.04, 0.04, 0.02 + 0.015 * (i % 3), 8, [BRASS, STEEL][i % 2])
	_s._under(k, t, -3.1, 3.1, -0.33)


## Behind the bench: a karakuri on the rolling road wired to the console, the timing board, the tool chest.
func _pit_room(k: CityMesh, t: Transform3D, deep: float, coal: Color, red: Color) -> void:
	var amber := Color("ffb83d")
	# Rolling road with its painted box.
	for i in 2:
		_s._flat(k, t, -2.6, -0.7, 2.1 + i * 1.72, 2.18 + i * 1.72, amber)
		_s._flat(k, t, -2.6 + i * 1.82, -2.52 + i * 1.82, 2.1, 3.9, amber)
	k.box(t, -1.7, FLOOR, 3.0, 1.5, 0.16, 1.5, coal)
	for z: float in [2.72, 3.28]:
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-1.05, FLOOR + 0.12, z)), 0.09, 0.09, 1.3, 8, STEEL)
	_s._show.robot(t * Transform3D(Basis(Vector3.UP, -0.25), Vector3(-1.7, FLOOR + 0.21, 3.0)), 1.35, {"head": "tsubame", "torso": "hanabi", "arm_r": "tsubame", "arm_l": "tsubame", "legs": "hanabi"}, Color("ffb347"))
	# Console.
	k.box(t, -2.8, FLOOR, 3.7, 0.7, 1.0, 0.5, Color("e9ecea"))
	k.beam(t * Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(-2.8, 1.32, 3.72)), Vector3(0.74, 0.5, 0.08), INK)
	k.kind = CityMesh.NEON
	k.beam(t * Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(-2.8, 1.335, 3.672)), Vector3(0.66, 0.42, 0.01), Color("0d3a3c"))
	var last := Vector3(-3.08, 1.3, 3.655)
	for p: Vector2 in [Vector2(0.12, 0), Vector2(0.2, 0.1), Vector2(0.27, -0.1), Vector2(0.34, 0.14), Vector2(0.42, 0), Vector2(0.56, 0)]:
		var next := Vector3(-3.08 + p.x, 1.3 + p.y, 3.655 + p.y * 0.36)
		k.strut(t * last, t * next, 0.018, 0.005, Color("8dffb0"), t.basis.z)
		last = next
	k.kind = CityMesh.PAINT
	for i in 2:
		var a := Vector3(-2.5, 0.9 - i * 0.14, 3.5)
		var b := Vector3(-1.85, 1.1 - i * 0.1, 3.1)
		var m := (a + b) / 2 - Vector3(0, 0.45, 0)
		k.strut(t * a, t * m, 0.025, 0.025, [red, INK][i])
		k.strut(t * m, t * b, 0.025, 0.025, [red, INK][i])
	# Timing board on the back wall, five lights over it, all of it under the line of the pennants.
	k.trim_box(t, 1.6, 1.42, deep - 0.04, 2.7, 1.04, 0.08, INK)
	k.kind = CityMesh.NEON
	k.trim_box(t, 1.6, 1.47, deep - 0.085, 2.6, 0.94, 0.01, Color("10202c"))
	for row in 5:
		var y := 2.24 - row * 0.17
		var long: float = [1.7, 1.45, 1.52, 1.1, 0.8][row]
		_face_lit(k, t, 2.75, 2.63, y, y + 0.09, deep - 0.095, [amber, CYAN, CYAN, Color("ff6f9a"), CYAN][row])
		_face_lit(k, t, 2.5, 2.5 - long, y, y + 0.09, deep - 0.095, Color("bdf6f4") if row else amber)
	for i in 5:
		k.cylinder(t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0.8 + i * 0.4, 2.67, deep - 0.02)), 0.11, 0.11, 0.05, 10, [Color("7be06a"), amber, red, red, red][i])
	k.kind = CityMesh.PAINT
	k.trim_box(t, 1.6, 2.52, deep - 0.03, 2.2, 0.3, 0.06, coal)
	# Tools and keys over the rolling road.
	k.trim_box(t, -1.6, 1.75, deep - 0.025, 2.6, 1.1, 0.05, Color("8a6448"))
	for i in 5:
		_s._tool(k, t.translated_local(Vector3(-2.7 + i * 0.32, 2.0 + (i % 2) * 0.14, deep - 0.06)), i, 1.1)
	k.wind_key(t.translated_local(Vector3(-0.75, 1.9, deep - 0.12)), 0.62, BRASS)
	# Tool chest.
	k.kind = CityMesh.METAL
	k.box(t, 2.2, FLOOR + 0.12, 3.75, 1.4, 0.95, 0.56, red)
	k.kind = CityMesh.PAINT
	_s._drawers(k, t, 2.2, FLOOR + 0.16, 3.47, 1.3, 0.88, 1, 4, Color("e2664f"))
	for x: float in [1.6, 2.75]:
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x + 0.03, FLOOR + 0.07, 3.75)), 0.07, 0.07, 0.06, 8, INK)
	for i in 3:
		k.cylinder(t.translated_local(Vector3(1.8 + i * 0.3, FLOOR + 1.07, 3.75)), 0.09, 0.09, 0.22 + 0.06 * (i % 2), 8, [STEEL, BRASS, STEEL][i], false)
	# Tins of oil on a rack, a hose reel across from it.
	_s._rack(k, t, 2.98, 1.7, 0.56, 1.7, [0.6, 1.3, 2.0], Color("5a6670"))
	for row in 3:
		_s._tins(k, t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(2.98, 0.6 + row * 0.7, 1.05)), Vector3.ZERO, 5, 0.3, 0.1, 0.26, [red, amber, Color("2f8f98"), CREAM])
	var reel := t * Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(-3.28, 2.2, 1.5))
	k.cylinder(reel, 0.34, 0.34, 0.05, 12, red)
	k.cylinder(reel.translated_local(Vector3(0, 0.05, 0)), 0.24, 0.24, 0.2, 10, INK, false)
	k.cylinder(reel.translated_local(Vector3(0, 0.25, 0)), 0.34, 0.34, 0.05, 12, red)
	k.strut(t * Vector3(-3.1, 2.0, 1.5), t * Vector3(-3.1, 1.2, 1.55), 0.04, 0.04, INK)
	k.box(t, -3.1, 1.08, 1.55, 0.05, 0.14, 0.05, BRASS)
	for i in 3:
		_s._crate(k, t.translated_local(Vector3(-2.85, FLOOR + (0.5 if i == 2 else 0.0), 0.75 + (0.25 if i == 2 else i * 0.62))), 0.6, 0.5, 0.56, [Color("b8845a"), Color("9a6b48"), Color("c59a68")][i], red if i == 2 else Color.TRANSPARENT)
	# Pennants across the mouth on a cord, short enough to leave the lights in view from across the street.
	k.box(t, 0, 2.965, 0.3, 6.5, 0.02, 0.02, INK)
	for i in 14:
		var x := -2.99 + i * 0.46
		var c: Color = [red, CREAM, coal][i % 3]
		k.tri(t * Vector3(x + 0.2, 2.97, 0.3), t * Vector3(x - 0.2, 2.97, 0.3), t * Vector3(x, 2.73, 0.3), c)
		k.tri(t * Vector3(x - 0.2, 2.97, 0.3), t * Vector3(x + 0.2, 2.97, 0.3), t * Vector3(x, 2.73, 0.3), c)
	# Strip lights by either wall: a batten on the ceiling, the tube under it, a cap at each end.
	for x: float in [-2.45, 2.45]:
		k.box(t, x, 2.985, 2.2, 0.2, 0.065, 2.3, coal)
		for z: float in [1.15, 3.25]:
			k.box(t, x, 2.925, z, 0.1, 0.06, 0.07, STEEL)
	k.kind = CityMesh.NEON
	for x: float in [-2.45, 2.45]:
		k.box(t, x, 2.94, 2.2, 0.06, 0.045, 2.03, Color("cfeee6"))
	k.kind = CityMesh.PAINT


## Lit patch on a wall that looks towards the street.
func _face_lit(k: CityMesh, t: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float, col: Color) -> void:
	_s._face(k, t, minf(x0, x1), maxf(x0, x1), y0, y1, z, col, col)


## Dial on a wall that looks towards the street, its middle at `at` and its back on the wall there. Every clock in
## town shows the same hour.
func _stopped_clock(k: CityMesh, t: Transform3D, at: Vector3, r: float, rim: Color, face: Color) -> void:
	var dial := t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), at)
	k.cylinder(dial, r, r, 0.08, 16, rim)
	k.cylinder(dial.translated_local(Vector3(0, 0.08, 0)), r * 0.84, r * 0.84, 0.006, 16, face)
	for i in 12:
		var a := TAU * i / 12
		var long := r * (0.12 if i % 3 else 0.2)
		k.beam(t * Transform3D(Basis(Vector3.BACK, a), at + Vector3(-sin(a) * r * 0.68, cos(a) * r * 0.68, -0.09)), Vector3(r * (0.05 if i % 3 else 0.09), long, 0.006), INK)
	for hand: Vector3 in [Vector3(TAU * 11.18 / 12, 0.42, 0.1), Vector3(TAU * 11 / 60, 0.64, 0.065)]:
		k.beam(t * Transform3D(Basis(Vector3.BACK, hand.x), at + Vector3(-sin(hand.x) * r * hand.y / 2, cos(hand.x) * r * hand.y / 2, -0.096)), Vector3(r * hand.z, r * hand.y, 0.006), INK)
	k.bead(t * (at + Vector3(0, 0, -0.1)), r * 0.09, BRASS, true)


## Iron kettle standing on the origin of `t`, its spout to +X.
func _kettle(k: CityMesh, t: Transform3D, s: float, iron: Color) -> void:
	k.cylinder(t, 0.15 * s, 0.21 * s, 0.09 * s, 12, iron, false)
	k.under(t, 0.15 * s, iron, 12)
	k.cylinder(t.translated_local(Vector3(0, 0.09 * s, 0)), 0.21 * s, 0.2 * s, 0.07 * s, 12, CityMesh.shade(iron, 0.08), false)
	k.cylinder(t.translated_local(Vector3(0, 0.16 * s, 0)), 0.2 * s, 0.1 * s, 0.07 * s, 12, CityMesh.shade(iron, 0.14))
	k.cylinder(t.translated_local(Vector3(0, 0.23 * s, 0)), 0.1 * s, 0.085 * s, 0.025 * s, 10, CityMesh.shade(iron, -0.2))
	k.bead(t * Vector3(0, 0.275 * s, 0), 0.03 * s, BRASS, true)
	k.strut(t * Vector3(0.17 * s, 0.09 * s, 0), t * Vector3(0.33 * s, 0.22 * s, 0), 0.06 * s, 0.055 * s, iron, t.basis.z)
	for i in 6:
		var a := PI * i / 6
		var c := PI * (i + 1) / 6
		k.strut(t * Vector3(cos(a) * 0.17 * s, (0.19 + sin(a) * 0.23) * s, 0), t * Vector3(cos(c) * 0.17 * s, (0.19 + sin(c) * 0.23) * s, 0), 0.025 * s, 0.03 * s, CityMesh.shade(iron, 0.2), t.basis.z)


## Teahouse by the park: a low timber house under a tiled roof, with paper windows over the shop and tatami in it.
## Whoever comes in broken is mended while the tea is poured.
func _teahouse(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var clay := Color("e6d3a8")
	var timber := Color("5a3a2c")
	var moss := Color("55784a")
	var tile := Color("4f6468")
	var o := Vector4(-3.9, 3.9, FLOOR, 2.95)
	var deep := 3.15
	var h := GROUND + (lot.floors - 1) * STOREY
	_s._shell(k, t, w, h, d, GROUND, clay, CityMesh.PLASTER)
	_s._front(k, t, w, GROUND, [o], clay, CityMesh.PLASTER)
	_b.gable_roof(k, t, w, d, h, 2.3, 0.75, tile, clay, timber, Vector2(0.11, 0.11))
	for x: float in [-w / 2, w / 2]:
		k.box(t, x, 0, 0, 0.24, h, 0.24, timber)
		k.box(t, x, 0, d, 0.24, h, 0.24, timber)
		k.faced_box(t, x, 0, d / 2, 0.12, 0.55, d - 0.2, Color("a6a39f"), CityMesh.STONE)
	k.faced_box(t, 0, 0, d, w - 0.2, 0.55, 0.12, Color("a6a39f"), CityMesh.STONE)
	k.box(t, 0, h - 0.2, -0.03, w, 0.2, 0.2, timber)
	# Upper storey: one long row of paper windows, some lit, behind a rail of slats.
	var lit := Color("ffe3a6")
	var foot := h - 1.62
	k.trim_box(t, 0, foot, -0.02, 7.6, 1.36, 0.04, timber)
	for i in 6:
		var x := -3.12 + i * 1.248
		k.kind = CityMesh.NEON
		k.trim_box(t, x, foot + 0.09, -0.045, 1.14, 1.18, 0.02, lit if i in [1, 2, 4] else Color("e9e0c8"))
		k.kind = CityMesh.PAINT
		for n in 3:
			k.trim_box(t, x - 0.29 + n * 0.29, foot + 0.09, -0.061, 0.025, 1.18, 0.016, timber)
			k.trim_box(t, x, foot + 0.36 + n * 0.29, -0.065, 1.14, 0.025, 0.02, timber)
	k.box(t, 0, foot + 0.42, -0.3, 7.9, 0.06, 0.07, timber)
	k.box(t, 0, foot - 0.02, -0.18, 7.9, 0.07, 0.34, timber)
	for i in 27:
		k.trim_box(t, -3.9 + i * 0.3, foot + 0.05, -0.3, 0.04, 0.37, 0.04, CityMesh.shade(timber, 0.12))
	# Tiled eaves over the shop, on brackets, under the board.
	var fall := Basis(Vector3.RIGHT, -0.36)
	for i in 3:
		k.beam(t * Transform3D(fall, Vector3(0, 3.54 - i * 0.118, -0.16 - i * 0.315)), Vector3(w - 0.1, 0.09, 0.38), CityMesh.shade(tile, 0.06 if i % 2 else -0.05))
	var ribs := int((w - 0.3) / 0.5)
	for i in ribs + 1:
		k.beam(t * Transform3D(fall, Vector3((i / float(ribs) - 0.5) * (w - 0.3), 3.49, -0.47)), Vector3(0.1, 0.09, 1.04), CityMesh.shade(tile, 0.16))
	k.box(t, 0, 3.14, -0.93, w - 0.06, 0.09, 0.07, timber)
	for x: float in [-4.1, -1.4, 1.4, 4.1]:
		k.strut(t * Vector3(x, 2.98, -0.1), t * Vector3(x, 3.15, -0.86), 0.09, 0.09, timber)
	_s._board(k, t, 3.76, 6.7, 0.84, moss, CREAM, timber, "THE STOPPED KETTLE", 0.52)
	# The yard side.
	var rear := _wall(lot, 2)
	_windows(k, lot, 2, [1], [-2.4, 2.4], "small", timber, CREAM, 0.7)
	_s._back_door(k, rear, 0.4, timber, clay)
	_s._downpipe(k, rear, w / 2 - 0.3, h - 0.05, tile)
	# Posts of the mouth, and bamboo blinds rolled up under the lintel.
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 4.0, 0, -0.05, 0.2, 3.1, 0.24, timber)
		k.faced_box(t, s * 4.3, 0, -0.03, 0.38, 0.55, 0.1, Color("a6a39f"), CityMesh.STONE)
		k.trim_box(t, s * 4.3, 0.75, -0.015, 0.26, 2.0, 0.03, CityMesh.shade(clay, -0.12))
	k.box(t, 0, 2.95, -0.05, 8.2, 0.18, 0.24, timber)
	for i in 3:
		var mid := -2.6 + i * 2.6
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(mid + 1.2, 2.82, 0.12)), 0.1, 0.1, 2.4, 8, Color("c9b06a"))
		for u: float in [-0.75, 0.75]:
			k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(mid + u + 0.03, 2.82, 0.12)), 0.112, 0.112, 0.06, 8, moss, false)
			k.box(t, mid + u, 2.46, 0.02, 0.02, 0.28, 0.02, moss)
			k.bead(t * Vector3(mid + u, 2.45, 0.02), 0.035, Color("d5573a"), true)
	# The kettle on the sign: iron, as big as a head, hung out over the pavement.
	var hook := t * Vector3(w / 2 - 0.75, 3.14, -0.93)
	k.strut(hook, hook - Vector3.UP * 0.26, 0.025, 0.025, INK, t.basis.x)
	_kettle(k, t * Transform3D(Basis(Vector3.UP, PI), Vector3(w / 2 - 0.75, 2.36, -0.93)), 1.25, Color("3c3a42"))
	_s._room(k, t, o, deep, Color("7d5a38"), Color("f0d59a"), Color("bdb277"))
	_s._corners(k, t, o, deep)
	_teahouse_counter(k, t, timber, moss)
	_teahouse_room(k, t, deep, timber, moss)


## A low cypress board on slats: cups on a tray, a kettle that is not for sale and a wrist waiting for its screws.
func _teahouse_counter(k: CityMesh, t: Transform3D, timber: Color, moss: Color) -> void:
	k.box(t, 0, FLOOR, 0.02, 5.3, 0.86, 0.42, CityMesh.shade(timber, -0.12))
	for i in 23:
		k.trim_box(t, -2.53 + i * 0.23, FLOOR + 0.06, -0.21, 0.1, 0.76, 0.05, CityMesh.shade(timber, 0.18))
	k.kind = CityMesh.WOOD
	k.box(t, 0, 0.925, -0.02, 5.6, 0.075, 0.64, Color("dcb77e"))
	k.kind = CityMesh.PAINT
	var top := 1.0
	# Tea for whoever waits.
	k.box(t, 1.1, top, -0.08, 0.62, 0.025, 0.36, Color("a8432f"))
	for i in 3:
		var cup := t.translated_local(Vector3(0.92 + i * 0.18, top + 0.025, -0.14 + (i % 2) * 0.12))
		k.cylinder(cup, 0.045, 0.058, 0.08, 8, CREAM if i != 1 else moss, false)
		k.cylinder(cup.translated_local(Vector3(0, 0.06, 0)), 0.05, 0.05, 0.004, 8, Color("8aa34a"))
	_kettle(k, t * Transform3D(Basis(Vector3.UP, 0.35), Vector3(1.95, top, -0.02)), 0.95, Color("3c3a42"))
	_s._tins(k, t, Vector3(2.38, top, 0.05), 2, 0.2, 0.08, 0.2, [moss, Color("a8432f")])
	# A forearm on a folded cloth, with the driver beside it.
	k.box(t, -1.55, top, -0.05, 1.0, 0.03, 0.4, CREAM)
	k.box(t, -1.55, top + 0.03, -0.05, 0.92, 0.02, 0.34, moss)
	k.add(CityTech.part(3, "arm_r"), t * Transform3D(Basis(Vector3.BACK, PI / 2 - 0.05), Vector3(-1.25, top + 0.14, -0.05)))
	k.beam(t * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-2.3, top + 0.015, -0.12)), Vector3(0.16, 0.03, 0.04), Color("d5573a"))
	k.beam(t * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-2.44, top + 0.015, -0.045)), Vector3(0.16, 0.014, 0.014), STEEL)
	_s._under(k, t, -2.8, 2.8, -0.25)


## Tatami, a sunken hearth with its kettle on a hook, tins of leaf up the wall, and a corner for the patients.
func _teahouse_room(k: CityMesh, t: Transform3D, deep: float, timber: Color, moss: Color) -> void:
	var red := Color("a8432f")
	var iron := Color("3c3a42")
	# Mats of 1.3 m by twice that, their cloth borders laid in turns.
	for i in 7:
		_s._flat(k, t, maxf(-3.9 + i * 1.3 - 0.035, -3.9), minf(-3.9 + i * 1.3 + 0.035, 3.9), 0.45, deep, Color("4a6040"))
	for i in 6:
		_s._flat(k, t, -3.865 + i * 1.3, -2.635 + i * 1.3, 1.1 + (i % 2) * 0.9, 1.17 + (i % 2) * 0.9, Color("4a6040"))
	_s._flat(k, t, -3.9, 3.9, 0.4, 0.45, Color("4a6040"))
	# Dark beams, the wall divided by posts.
	for z: float in [0.9, 2.2]:
		k.box(t, 0, 2.8, z, 7.8, 0.15, 0.15, timber)
	for x: float in [-3.84, -1.02, 1.02, 3.84]:
		k.trim_box(t, x, FLOOR, deep - 0.05, 0.12, 2.88, 0.1, timber)
	k.trim_box(t, 0, 2.62, deep - 0.05, 7.8, 0.12, 0.1, timber)
	# The clock everybody asks about, over whoever pours.
	k.trim_box(t, 0, 1.62, deep - 0.015, 1.7, 0.98, 0.03, Color("f3e6c4"))
	_stopped_clock(k, t, Vector3(0, 2.14, deep - 0.03), 0.36, timber, CREAM)
	# Leaf by the tin: four shelves of them between the posts, over a chest of small drawers.
	for row in 4:
		var y := 0.95 + row * 0.44
		k.trim_box(t, 2.43, y - 0.04, deep - 0.15, 2.7, 0.04, 0.3, OAK)
		for i in 8:
			if (i * 3 + row * 5) % 11 == 0:
				continue
			var col: Color = [moss, red, CREAM, Color("2f7f86"), Color("d6a23c"), Color("6b4a63")][(i + row * 2) % 6]
			var tall := 0.22 + 0.03 * ((i + row) % 3)
			var tin := t.translated_local(Vector3(1.28 + i * 0.33, y, deep - 0.16))
			k.cylinder(tin, 0.115, 0.115, tall, 10, col)
			k.cylinder(tin.translated_local(Vector3(0, tall, 0)), 0.1, 0.1, 0.045, 10, CityMesh.shade(col, -0.25))
			_s._print(k, t, 1.28 + i * 0.33 - 0.045, 1.28 + i * 0.33 + 0.045, y + 0.06, y + 0.15, CREAM if col != CREAM else red, deep - 0.279)
	k.trim_box(t, 2.43, FLOOR, deep - 0.18, 2.7, 0.56, 0.36, timber)
	_s._drawers(k, t, 2.43, FLOOR + 0.04, deep - 0.36, 2.6, 0.48, 6, 2, Color("8a5a3c"))
	# Hearth, coals and the big kettle on a hook from the beam.
	var fire := Vector3(2.75, FLOOR, 1.55)
	k.box(t, fire.x, FLOOR, fire.z, 1.25, 0.3, 1.1, timber)
	k.box(t, fire.x, FLOOR + 0.3, fire.z, 1.32, 0.05, 1.17, OAK)
	k.box(t, fire.x, FLOOR + 0.31, fire.z, 0.98, 0.045, 0.84, Color("9a948e"))
	k.kind = CityMesh.NEON
	for i in 7:
		k.beam(t * Transform3D(Basis(Vector3.UP, i * 0.9), Vector3(fire.x + cos(i * 0.9) * 0.15 * (i % 3), FLOOR + 0.375, fire.z + sin(i * 0.9) * 0.15 * (i % 3))), Vector3(0.13, 0.06, 0.09), Color("ff7a35") if i % 2 else Color("d8452f"))
	k.kind = CityMesh.PAINT
	k.box(t, fire.x, 1.18, fire.z, 0.05, 1.62, 0.05, Color("8a6448"))
	k.box(t, fire.x, 1.55, fire.z, 0.42, 0.07, 0.05, red)
	k.box(t, fire.x, 0.98, fire.z, 0.025, 0.2, 0.025, INK)
	_kettle(k, t * Transform3D(Basis(Vector3.UP, 0.5), Vector3(fire.x, FLOOR + 0.46, fire.z)), 1.3, iron)
	# A round brazier for the second kettle.
	var pot := t.translated_local(Vector3(1.72, FLOOR, 2.35))
	k.cylinder(pot, 0.16, 0.24, 0.4, 12, Color("3f6f78"), true, Color("5a96a0"))
	k.cylinder(pot.translated_local(Vector3(0, 0.4, 0)), 0.2, 0.2, 0.01, 12, Color("9a948e"))
	_kettle(k, pot * Transform3D(Basis(Vector3.UP, 2.6), Vector3(0, 0.42, 0)), 0.9, Color("55515a"))
	# Hanging scrolls: a wave, and a coil that has run down.
	for i in 2:
		var x := -1.72 - i * 1.32
		k.trim_box(t, x, 1.12, deep - 0.02, 0.74, 1.42, 0.03, [moss, red][i])
		k.trim_box(t, x, 1.24, deep - 0.04, 0.58, 1.12, 0.02, Color("f6eed8"))
		for y: float in [1.1, 2.5]:
			k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x + 0.43, y + 0.02, deep - 0.05)), 0.03, 0.03, 0.86, 6, timber)
	for n in 3:
		for i in 6:
			var a := Vector3(-1.48 - i * 0.08, 1.5 + n * 0.16 + sin(i * 1.1 + n) * 0.05, deep - 0.056)
			var b := Vector3(-1.56 - i * 0.08, 1.5 + n * 0.16 + sin((i + 1) * 1.1 + n) * 0.05, deep - 0.056)
			k.strut(t * a, t * b, 0.028, 0.006, Color("2f5f8a"), t.basis.z)
	var heart := Vector3(-3.04, 1.84, deep - 0.056)
	for i in 22:
		var a := i * 0.62
		var c := (i + 1) * 0.62
		var r := 0.03 + i * 0.0095
		k.strut(t * (heart + Vector3(cos(a) * r, sin(a) * r, 0)), t * (heart + Vector3(cos(c) * (r + 0.0095), sin(c) * (r + 0.0095), 0)), 0.026, 0.006, INK, t.basis.z)
	# Low chest under them, with bowls and a kokoro kept warm.
	k.trim_box(t, -2.43, FLOOR, deep - 0.2, 2.7, 0.7, 0.4, timber)
	_s._drawers(k, t, -2.43, FLOOR + 0.05, deep - 0.4, 2.6, 0.6, 5, 2, Color("8a5a3c"))
	for i in 3:
		k.cylinder(t.translated_local(Vector3(-1.35 - i * 0.24, FLOOR + 0.7, deep - 0.2)), 0.05, 0.1, 0.08, 10, [CREAM, Color("2f7f86"), moss][i], false)
	_s._jar(k, t.translated_local(Vector3(-2.2, FLOOR + 0.7, deep - 0.2)), 0.95, Color("ffb347"))
	# A patient on a cushion, and an arm that is not to be moved for a week: it lies in a sling from its own stand.
	k.box(t, -3.0, FLOOR, 1.95, 1.0, 0.1, 0.9, red)
	k.box(t, -3.0, FLOOR + 0.1, 1.95, 0.9, 0.05, 0.8, CityMesh.shade(red, 0.12))
	_s._show.robot(t * Transform3D(Basis(Vector3.UP, -0.35), Vector3(-3.0, FLOOR + 0.16, 1.95)), 1.15, {"head": "shirasagi", "torso": "shirasagi", "arm_r": "shirasagi", "arm_l": "namazu", "legs": "shirasagi"}, Color("7fe0ff"))
	var rest := t * Transform3D(Basis(Vector3.UP, -0.2), Vector3(-1.72, FLOOR, 1.35))
	for s: float in [-1.0, 1.0]:
		k.box(rest, s * 0.44, 0, 0, 0.05, 1.78, 0.05, timber)
		k.box(rest, s * 0.44, 0, 0, 0.07, 0.05, 0.46, timber)
		k.strut(rest * Vector3(s * 0.3, 1.78, 0), rest * Vector3(s * 0.3, 1.38, 0), 0.025, 0.025, CREAM, rest.basis.z)
	k.box(rest, 0, 1.76, 0, 1.02, 0.05, 0.05, timber)
	for i in 6:
		var a := Vector3(-0.3 + i * 0.1, 1.38 - sin(PI * i / 6) * 0.16, 0)
		var b := Vector3(-0.3 + (i + 1) * 0.1, 1.38 - sin(PI * (i + 1) / 6) * 0.16, 0)
		k.strut(rest * a, rest * b, 0.3, 0.025, CREAM if i % 2 else Color("e9dcc0"), rest.basis.z)
	k.add(CityTech.part(7, "arm_l"), rest * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.26, 1.37, 0)))
	# Paper lamps in wooden frames.
	for x: float in [-1.9, 1.9]:
		var lamp := t.translated_local(Vector3(x, 2.28, 0.9))
		k.box(lamp, 0, 0.36, 0, 0.02, 0.2, 0.02, INK)
		k.kind = CityMesh.NEON
		k.box(lamp, 0, 0.02, 0, 0.27, 0.32, 0.27, Color("ffe7b4"))
		k.kind = CityMesh.PAINT
		for y: float in [0.0, 0.33]:
			k.box(lamp, 0, y, 0, 0.32, 0.03, 0.32, timber)
		for i in 4:
			k.box(lamp, 0.145 if i % 2 else -0.145, 0, 0.145 if i < 2 else -0.145, 0.025, 0.35, 0.025, timber)


## Lost and wound, behind the stadium: a brick front hung with every clock that was brought in, all of them right
## twice a day, over a yard's worth of parts with a ticket on each.
func _salvage(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var brick := Color("b5684a")
	var iron := Color("44555c")
	var amber := Color("f2a23a")
	var mint := Color("7fb8a0")
	var o := Vector4(-3.65, 3.65, FLOOR, 3.05)
	var deep := 4.15
	var h := _block(k, lot, brick, iron, CityMesh.BRICK)
	_windows(k, lot, 0, range(2, lot.floors), [-2.6, 0.0, 2.6], "wide", iron, CREAM)
	_windows(k, lot, 2, range(1, lot.floors), [-2.5, 2.5], "sash", iron, CREAM)
	for face: int in [-1, 1]:
		_windows(k, lot, face, [lot.floors - 1], [2.6, 6.4], "sash", iron, CREAM)
	var rear := _wall(lot, 2)
	_s._back_door(k, rear, 0, iron, CREAM)
	_s._downpipe(k, rear, w / 2 - 0.3, h - 0.05, iron)
	_s._downpipe(k, t, w / 2 - 0.28, h - 0.05, iron)
	_roof_kit(k, t, w, lot.depth, h, amber)
	# Stopped clocks where the windows of the first storey would be: x, y, radius and which rim.
	var clocks: Array[Vector4] = [Vector4(-0.1, 5.55, 0.72, 0), Vector4(1.55, 5.95, 0.42, 1), Vector4(1.5, 4.98, 0.36, 2), Vector4(2.7, 5.42, 0.52, 3),
		Vector4(-1.6, 5.0, 0.4, 1), Vector4(-1.55, 5.95, 0.36, 3), Vector4(-2.65, 5.5, 0.56, 2)]
	for one in clocks:
		_stopped_clock(k, t, Vector3(one.x, one.y, -0.005), one.z, [amber, iron, BRASS, mint][int(one.w)], CREAM if int(one.w) != 1 else Color("bfe0e6"))
	_s._front(k, t, w, GROUND, [o], brick, CityMesh.BRICK)
	_s._room(k, t, o, deep, Color("4c4038"), Color("d9a860"), Color("8f8a82"), CityMesh.SLAB)
	_s._corners(k, t, o, deep)
	for s: float in [-1.0, 1.0]:
		k.kind = CityMesh.METAL
		k.box(t, s * 3.76, 0, -0.05, 0.22, 3.2, 0.24, iron)
		k.kind = CityMesh.PAINT
		for i in 5:
			k.bead(t * Vector3(s * 3.76, 0.5 + i * 0.6, -0.18), 0.03, BRASS, true)
		k.faced_box(t, s * 4.06, 0, -0.03, 0.36, 0.55, 0.1, Color("a6a39f"), CityMesh.STONE)
	k.box(t, 0, 3.05, -0.05, 7.74, 0.2, 0.24, iron)
	# Roofing of whatever sheet there was, no two alike.
	var x := -w / 2 + 0.12
	for i in 7:
		var wide: float = [1.3, 1.05, 1.45, 1.1, 1.35, 1.0, 1.26][i]
		var sheet := t * Transform3D(Basis(Vector3.BACK, [0.012, -0.02, 0.0, 0.015, -0.012, 0.02, 0.0][i]) * Basis(Vector3.RIGHT, -0.3), Vector3(x + wide / 2, 3.26 + 0.015 * (i % 2), -0.52))
		var col: Color = [mint, Color("a65b3c"), Color("9fb0b4"), amber, Color("5f86a0"), Color("c8553d"), Color("b9b4a4")][i]
		k.kind = CityMesh.METAL
		k.beam(sheet, Vector3(wide + 0.05, 0.035, 1.0), col)
		k.kind = CityMesh.PAINT
		for n in int(wide / 0.17):
			k.beam(sheet.translated_local(Vector3(-wide / 2 + 0.1 + n * 0.17, 0.025, 0)), Vector3(0.05, 0.03, 0.98), CityMesh.shade(col, 0.14))
		x += wide
	k.box(t, 0, 3.02, -0.95, w - 0.3, 0.05, 0.05, iron)
	_s._board(k, t, 3.5, 7.4, 0.92, iron, amber, BRASS, "LOST & WOUND", 0.62)
	_salvage_counter(k, t, iron, amber, mint)
	_salvage_room(k, t, deep, iron, amber, mint)


## Ticket on a string: whose it was, and nobody came.
func _ticket(k: CityMesh, t: Transform3D, at: Vector3, col: Color) -> void:
	_s._print(k, t, at.x - 0.005, at.x + 0.005, at.y, at.y + 0.06, INK, at.z)
	_s._print(k, t, at.x - 0.06, at.x + 0.06, at.y - 0.13, at.y, col, at.z - 0.002)
	_s._print(k, t, at.x - 0.035, at.x + 0.035, at.y - 0.06, at.y - 0.045, INK, at.z - 0.004)
	_s._print(k, t, at.x - 0.035, at.x + 0.01, at.y - 0.095, at.y - 0.08, INK, at.z - 0.004)


## Counter plated with odd sheets: the scale it is all weighed on, a tray of lost keys and a bell.
func _salvage_counter(k: CityMesh, t: Transform3D, iron: Color, amber: Color, mint: Color) -> void:
	k.box(t, 0, FLOOR, 0.02, 6.4, 0.86, 0.46, iron)
	k.kind = CityMesh.METAL
	for i in 6:
		k.trim_box(t, -2.65 + i * 1.06, FLOOR + 0.05, -0.225, 1.02, 0.74, 0.04, [Color("a65b3c"), mint, Color("9fb0b4"), amber, Color("5f86a0"), Color("b9b4a4")][i])
	k.kind = CityMesh.PAINT
	for i in 6:
		for n in 4:
			k.bead(t * Vector3(-2.65 + i * 1.06 + (0.43 if n % 2 else -0.43), FLOOR + (0.13 if n < 2 else 0.71), -0.25), 0.022, INK, true)
	_s._cog(k, t.translated_local(Vector3(-0.53, 0.5, -0.262)), 0.24, 9, 0.03, INK, amber)
	k.box(t, 0, 0.925, -0.02, 6.6, 0.06, 0.62, Color("b7a894"))
	var top := 0.985
	# Scale: a beam a little off level, a cog on one pan, a weight on the other.
	var scale := t.translated_local(Vector3(1.75, top, -0.02))
	k.box(scale, 0, 0, 0, 0.36, 0.05, 0.2, INK)
	k.cylinder(scale.translated_local(Vector3(0, 0.05, 0)), 0.03, 0.022, 0.42, 8, BRASS)
	k.strut(scale * Vector3(-0.36, 0.49, 0), scale * Vector3(0.36, 0.43, 0), 0.035, 0.03, BRASS, scale.basis.z)
	for s: float in [-1.0, 1.0]:
		var pan := scale.translated_local(Vector3(s * 0.35, 0.17 - s * 0.03, 0))
		for q: float in [-1.0, 1.0]:
			k.strut(pan * Vector3(q * 0.13, 0, 0), pan * Vector3(0, 0.29, 0), 0.01, 0.01, INK, scale.basis.z)
		k.cylinder(pan.translated_local(Vector3(0, -0.02, 0)), 0.09, 0.15, 0.025, 10, BRASS)
		if s > 0:
			_s._cog(k, pan * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, 0.11, 0.0)), 0.1, 8, 0.04, STEEL, INK)
		else:
			k.cylinder(pan, 0.055, 0.055, 0.09, 8, INK)
	# Keys nobody came back for.
	k.box(t, -1.45, top, -0.06, 0.86, 0.07, 0.4, Color("8a6448"))
	k.box(t, -1.45, top + 0.055, -0.06, 0.78, 0.02, 0.33, INK)
	for i in 6:
		k.wind_key(t * Transform3D(Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, -1.35), Vector3(-1.75 + i * 0.12, top + 0.09, -0.06 + (0.07 if i % 2 else -0.07))), 0.17, [BRASS, STEEL, Color("c98a58")][i % 3])
	k.cylinder(t.translated_local(Vector3(-2.3, top, -0.12)), 0.1, 0.09, 0.025, 10, INK)
	k.cylinder(t.translated_local(Vector3(-2.3, top + 0.025, -0.12)), 0.085, 0.03, 0.07, 10, BRASS)
	_s._show.head(t * Transform3D(Basis(Vector3.UP, 0.35), Vector3(2.75, top + 0.02, -0.02)), 1.2, "komainu", Color("7be06a"))
	_ticket(k, t, Vector3(2.75, top - 0.06, -0.34), CREAM)
	_ticket(k, t, Vector3(-1.45, top - 0.06, -0.34), amber)
	_s._under(k, t, -3.3, 3.3, -0.3)


## Bins, ticketed shelves, limbs and lamps on a rail, a magnet with its catch and somebody half put back together.
func _salvage_room(k: CityMesh, t: Transform3D, deep: float, iron: Color, amber: Color, mint: Color) -> void:
	var glow: Array[Color] = [Color("58d8ff"), Color("ffb347"), Color("7be06a"), Color("ff6f9a")]
	var rust := Color("a65b3c")
	# Shelves the length of the back wall, tickets under what is on them.
	for i in 5:
		k.box(t, -3.5 + i * 1.75, FLOOR, deep - 0.22, 0.06, 2.75, 0.4, iron)
	for row in 5:
		var y := 0.42 + row * 0.52
		k.trim_box(t, 0, y - 0.04, deep - 0.22, 7.0, 0.045, 0.44, Color("8a6448"))
		for i in 12:
			var x := -3.2 + i * 0.58
			var spot := t.translated_local(Vector3(x, y, deep - 0.24))
			match (i * 5 + row * 7) % 8:
				0:
					_s._crate(k, spot, 0.46, 0.32, 0.34, [Color("b8845a"), Color("9a6b48")][i % 2], [CREAM, rust][row % 2])
				1:
					_s._cog(k, spot.translated_local(Vector3(0, 0.2, -0.04)), 0.19, 9, 0.06, [BRASS, STEEL, rust][i % 3], INK)
				2:
					_stopped_clock(k, spot, Vector3(0, 0.2, 0.02), 0.19, [amber, mint, iron][(i + row) % 3], CREAM)
				3:
					k.add(CityTech.part((i + row) % 8, "head"), spot * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0, 0, 0)))
				4:
					_s._tins(k, t, Vector3(x - 0.13, y, deep - 0.24), 2, 0.24, 0.1, 0.24, [rust, mint, amber])
				5:
					k.box(spot, 0, 0, 0, 0.42, 0.28, 0.3, [mint, amber, Color("5f86a0")][i % 3])
					k.cylinder(spot * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0.08, 0.15, -0.15)), 0.09, 0.09, 0.02, 10, INK)
					k.box(spot, -0.13, 0.08, -0.16, 0.06, 0.14, 0.02, CREAM)
				6:
					_s._spool(k, spot, 0.14, 0.26, [BRASS, Color("c8553d")][i % 2])
				7:
					_s._jar(k, spot, 0.95, glow[i % 4])
			if (i + row) % 2 == 0:
				_ticket(k, t, Vector3(x + 0.02, y - 0.03, deep - 0.45), [CREAM, amber, mint][i % 3])
	# Bins of gears to one side of the keeper, each a step higher than the one before it.
	for i in 3:
		var bin := t.translated_local(Vector3(2.95, FLOOR, 0.95 + i * 0.82))
		var lip := 0.5 + i * 0.16
		k.kind = CityMesh.METAL
		k.box(bin, 0, 0, 0, 1.15, lip, 0.74, [Color("5f86a0"), rust, mint][i])
		k.kind = CityMesh.PAINT
		k.box(bin, 0, lip, 0, 1.02, 0.02, 0.6, INK)
		for s: float in [-1.0, 1.0]:
			k.box(bin, 0, lip, s * 0.35, 1.18, 0.07, 0.05, iron)
			k.box(bin, s * 0.56, lip, 0, 0.05, 0.07, 0.74, iron)
		for n in 7:
			_s._cog(k, bin * Transform3D(Basis(Vector3.UP, n * 0.7 - 2.0) * Basis(Vector3.RIGHT, 0.5 + (n % 3) * 0.3), Vector3(-0.38 + n * 0.125, lip + 0.1 + (n % 2) * 0.05, 0.12 - (n % 3) * 0.12)), 0.13 + 0.03 * (n % 3), 8, 0.04, [BRASS, STEEL, rust, Color("6d7478")][n % 4], INK)
		_ticket(k, bin, Vector3(0, lip - 0.12, -0.378), CREAM)
	# Magnet on a rail across the ceiling, with what jumped at it.
	for z: float in [1.6, 3.2]:
		k.box(t, 0, 2.93, z, 7.3, 0.12, 0.14, INK)
	k.box(t, 2.95, 2.76, 2.35, 0.16, 0.17, 2.3, amber)
	k.box(t, 2.95, 2.55, 2.0, 0.34, 0.22, 0.4, iron)
	for q: float in [-0.08, 0.08]:
		k.box(t, 2.95 + q, 2.24, 2.0, 0.022, 0.32, 0.022, INK)
	var magnet := t.translated_local(Vector3(2.95, 2.02, 2.0))
	k.cylinder(magnet, 0.34, 0.3, 0.2, 14, Color("c8553d"))
	k.cylinder(magnet.translated_local(Vector3(0, -0.05, 0)), 0.35, 0.35, 0.05, 14, STEEL)
	k.under(magnet.translated_local(Vector3(0, -0.05, 0)), 0.35, STEEL, 14)
	for i in 6:
		var a := i * 1.05
		_s._cog(k, magnet * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.25 * (i % 3)), Vector3(cos(a) * 0.17, -0.15 - 0.05 * (i % 2), sin(a) * 0.17)), 0.12, 8, 0.03, [BRASS, STEEL][i % 2], INK)
	k.beam(magnet * Transform3D(Basis(Vector3.BACK, 0.4), Vector3(0.05, -0.24, -0.12)), Vector3(0.05, 0.36, 0.03), STEEL)
	k.wind_key(magnet * Transform3D(Basis(Vector3.BACK, 2.7), Vector3(-0.12, -0.2, -0.15)), 0.26, BRASS)
	# Half mended: a body on the stand with its head on, one arm bolted back, the other on the crate among its wires.
	var bay := t * Transform3D(Basis(Vector3.UP, -0.3), Vector3(-2.65, FLOOR, 2.3))
	k.box(bay, 0, 0, 0, 1.1, 0.1, 0.9, iron)
	for i in 6:
		k.trim_box(bay, -0.46 + i * 0.184, 0.01, -0.455, 0.092, 0.08, 0.012, amber)
	k.box(bay, 0, 0.1, 0.12, 0.12, 0.86, 0.12, iron)
	k.box(bay, 0, 0.92, 0.02, 0.34, 0.06, 0.3, STEEL)
	_s._show.torso(bay.translated_local(Vector3(0, 0.99, 0)), 1.35, "kamado", glow[1])
	_s._show.head(bay * Transform3D(Basis(Vector3.BACK, 0.12) * Basis(Vector3.UP, 0.25), Vector3(0, 1.36, 0)), 1.25, "tsubame", glow[1])
	for i in 4:
		var col: Color = [Color("d8452f"), amber, Color("58d8ff"), INK][i]
		var way := bay * Vector3(-0.42 - i * 0.03, 1.12 - i * 0.05, -0.05 + i * 0.03)
		k.strut(bay * Vector3(-0.27, 1.3 - i * 0.04, -0.02 + i * 0.02), way, 0.018, 0.018, col)
		k.strut(way, bay * Vector3(-0.38 - i * 0.05, 0.86 - i * 0.03, -0.04 + i * 0.03), 0.018, 0.018, col)
	k.add(CityTech.part(1, "arm_r"), bay * Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3(0.33, 0.7, 0)))
	_s._crate(k, t.translated_local(Vector3(-2.9, FLOOR, 1.15)), 0.95, 0.52, 0.6, Color("b8845a"), rust)
	k.add(CityTech.part(4, "arm_l"), t * Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3.ONE * 1.2), Vector3(-2.6, FLOOR + 0.64, 1.1)))
	k.add(CityTech.part(1, "legs"), t * Transform3D(Basis(Vector3.UP, 0.4) * Basis.from_scale(Vector3.ONE * 1.2), Vector3(-1.75, FLOOR, 2.95)))
	# Limbs and lamps on a rail over either end of the counter, the middle left open.
	k.box(t, 0, 2.62, 0.3, 7.25, 0.05, 0.05, STEEL)
	for x: float in [-3.5, -1.3, 1.3, 3.5]:
		k.box(t, x, 2.67, 0.3, 0.03, 0.38, 0.03, STEEL)
	for i in 3:
		_s._hung(k, t.translated_local(Vector3(-3.3 + i * 0.82, 2.62, 0.3)), [2, 6, 4][i], ["arm_l", "legs", "arm_r"][i], 0.9, 0.12)
		_s._hung(k, t.translated_local(Vector3(1.7 + i * 0.82, 2.62, 0.3)), [0, 5, 3][i], ["legs", "arm_r", "legs"][i], 0.9, 0.12)
	for i in 2:
		_s._lamp(k, t, Vector3(-2.88 + i * 0.82, 2.62, 0.3), 0.2, [mint, Color("c8553d")][i], 0.17)
		_s._lamp(k, t, Vector3(2.12 + i * 0.82, 2.62, 0.3), 0.2, [amber, Color("5f86a0")][i], 0.17)
	for x: float in [-1.6, 1.2]:
		_s._lamp(k, t, Vector3(x, 2.93, 1.6), 0.24, iron, 0.32)


## Dyer in the lane: a white front with eleven cloths over the street, each one dip bluer than the last, and the
## vats they come from in the room under it.
func _dyer(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var lime := Color("f0ece0")
	var deep_blue := Color("24407c")
	var pale := Color("dcecf2")
	var pole := Color("c9a96a")
	var o := Vector4(-4.35, 4.35, FLOOR, 3.05)
	var deep := 4.15
	var h := _block(k, lot, lime, deep_blue, CityMesh.PLASTER)
	_windows(k, lot, 0, range(2, lot.floors), [-3.3, 0.0, 3.3], "shutter", deep_blue, CREAM)
	_windows(k, lot, 2, range(1, lot.floors), [-3.0, 3.0], "sash", deep_blue, CREAM)
	for face: int in [-1, 1]:
		_windows(k, lot, face, range(1, lot.floors), [2.4, 5.6], "small", deep_blue, CREAM)
	var rear := _wall(lot, 2)
	_s._back_door(k, rear, 0, deep_blue, CREAM)
	_s._downpipe(k, rear, w / 2 - 0.3, h - 0.05, deep_blue)
	_cornice(k, t, w, h, CREAM, deep_blue)
	_roof_kit(k, t, w, lot.depth, h, Color("5f8fc0"))
	_s._front(k, t, w, GROUND, [o], lime, CityMesh.PLASTER)
	_s._room(k, t, o, deep, Color("56707c"), Color("d9e2cf"), Color("8d979c"), CityMesh.SLAB)
	_s._corners(k, t, o, deep)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 4.45, 0, -0.05, 0.2, 3.25, 0.24, deep_blue)
		k.faced_box(t, s * 4.8, 0, -0.03, 0.46, 0.55, 0.1, Color("a6a39f"), CityMesh.STONE)
	k.box(t, 0, 3.05, -0.05, 9.1, 0.2, 0.24, deep_blue)
	# Eleven dips on a pole along the first storey.
	var line := GROUND + STOREY - 0.42
	k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(w / 2 - 0.15, line, -0.55)), 0.045, 0.045, w - 0.3, 8, pole)
	for x: float in [-4.6, -1.62, 1.62, 4.6]:
		k.box(t, x, line - 0.03, -0.29, 0.06, 0.06, 0.58, INK)
	for i in 11:
		var x := 4.05 - i * 0.81
		var col := pale.lerp(deep_blue, i / 10.0)
		var long := 1.36 + 0.1 * sin(i * 1.9)
		k.box(t, x, line - long, -0.55, 0.7, long + 0.03, 0.05, col)
		k.box(t, x, line - 0.02, -0.55, 0.72, 0.075, 0.11, CityMesh.shade(col, -0.1))
		_s._print(k, t, x - 0.35, x + 0.35, line - long + 0.08, line - long + 0.11, CityMesh.shade(col, 0.35), -0.58)
		_resist(k, t, Vector3(x, line - long * 0.52, -0.581), 0.24, i, CREAM if i > 3 else deep_blue)
	_s._board(k, t, 3.36, 7.0, 0.98, deep_blue, CREAM, pole, "BLUE VAT", 0.66)
	_dyer_counter(k, t, deep_blue, pale)
	_dyer_room(k, t, deep, deep_blue, pale, pole)


## Pattern left white where the cloth was tied or folded: rings, waves, a check or a scatter of dots.
func _resist(k: CityMesh, t: Transform3D, at: Vector3, r: float, n: int, col: Color) -> void:
	match n % 4:
		0:
			for i in 12:
				var a := TAU * i / 12
				var c := TAU * (i + 1) / 12
				for q: float in [1.0, 0.5]:
					k.strut(t * (at + Vector3(cos(a), sin(a), 0) * r * q), t * (at + Vector3(cos(c), sin(c), 0) * r * q), r * 0.13, 0.004, col, t.basis.z)
		1:
			for row in 3:
				for i in 4:
					var x := (i - 2) * r * 0.5
					var y := (row - 1) * r * 0.7
					k.strut(t * (at + Vector3(x, y, 0)), t * (at + Vector3(x + r * 0.25, y + r * 0.26, 0)), r * 0.13, 0.004, col, t.basis.z)
					k.strut(t * (at + Vector3(x + r * 0.25, y + r * 0.26, 0)), t * (at + Vector3(x + r * 0.5, y, 0)), r * 0.13, 0.004, col, t.basis.z)
		2:
			for i in 16:
				if (i + i / 4) % 2 == 0:
					var p := at + Vector3((i % 4 - 1.5) * r * 0.5, (i / 4 - 1.5) * r * 0.5, 0)
					_s._print(k, t, p.x - r * 0.21, p.x + r * 0.21, p.y - r * 0.21, p.y + r * 0.21, col, p.z)
		3:
			for i in 13:
				var a := i * 2.4
				var p := at + Vector3(cos(a), sin(a), 0) * r * sqrt(i / 13.0)
				_s._print(k, t, p.x - r * 0.09, p.x + r * 0.09, p.y - r * 0.09, p.y + r * 0.09, col, p.z)


## Cloth folded and laid in a pile, the folds to the street.
func _folded(k: CityMesh, t: Transform3D, n: int, w: float, d: float, from: Color, to: Color) -> void:
	for i in n:
		var col := from.lerp(to, i / maxf(n - 1.0, 1.0))
		var slip := 0.012 * ((i * 5) % 3 - 1)
		k.box(t, slip, i * 0.075, 0, w, 0.07, d, col)
		_s._print(k, t, slip - w / 2 + 0.02, slip + w / 2 - 0.02, i * 0.075 + 0.03, i * 0.075 + 0.037, CityMesh.shade(col, -0.3), -d / 2 - 0.002)


## Limewashed counter with a wave of tiles: folded cloth at the ends, a bowl of the blue and a sampler to choose from.
func _dyer_counter(k: CityMesh, t: Transform3D, deep_blue: Color, pale: Color) -> void:
	k.box(t, 0, FLOOR, 0.02, 6.1, 0.1, 0.42, INK)
	k.box(t, 0, FLOOR + 0.1, 0, 6.2, 0.76, 0.48, Color("e9e4d6"))
	for row in 3:
		for i in 26:
			var tone := 0.5 + 0.5 * sin(i * 0.72 + row * 1.3)
			k.trim_box(t, -3.0 + i * 0.24, 0.24 + row * 0.215, -0.245, 0.225, 0.2, 0.02, pale.lerp(deep_blue, tone))
	k.kind = CityMesh.WOOD
	k.box(t, 0, 0.925, -0.02, 6.4, 0.06, 0.62, Color("d8bd8e"))
	k.kind = CityMesh.PAINT
	var top := 0.985
	_folded(k, t.translated_local(Vector3(2.7, top, -0.03)), 5, 0.52, 0.42, deep_blue, Color("6f9fd0"))
	_folded(k, t.translated_local(Vector3(2.05, top, -0.05)), 3, 0.5, 0.4, pale, Color("8fb8dc"))
	_folded(k, t.translated_local(Vector3(-2.75, top, -0.03)), 4, 0.52, 0.42, Color("3f66ac"), CREAM)
	# A length of it hung over the edge.
	k.box(t, -2.05, top, -0.03, 0.46, 0.014, 0.66, Color("3f66ac"))
	k.trim_box(t, -2.05, 0.42, -0.365, 0.46, 0.58, 0.014, Color("3f66ac"))
	_resist(k, t, Vector3(-2.05, 0.7, -0.375), 0.17, 0, CREAM)
	var bowl := t.translated_local(Vector3(1.2, top, -0.04))
	k.cylinder(bowl, 0.11, 0.19, 0.12, 12, CREAM, false)
	k.cylinder(bowl.translated_local(Vector3(0, 0.09, 0)), 0.165, 0.165, 0.004, 12, deep_blue)
	k.strut(bowl * Vector3(0.05, 0.1, 0.02), bowl * Vector3(0.24, 0.27, 0.05), 0.022, 0.022, OAK)
	# Eleven swatches on a ring.
	for i in 11:
		var a := 0.5 - i * 0.1
		k.beam(t * Transform3D(Basis(Vector3.UP, a), Vector3(-1.35 - sin(a) * 0.12, top + 0.008 + i * 0.006, -0.02 - cos(a) * 0.12)), Vector3(0.09, 0.005, 0.27), pale.lerp(deep_blue, i / 10.0))
	k.cylinder(t.translated_local(Vector3(-1.35, top, 0.0)), 0.03, 0.03, 0.09, 8, BRASS)
	_s._under(k, t, -3.2, 3.2, -0.26)


## Staved vat, hooped with rope, full to a hand under the rim: blue, with the coppery froth that says it is alive.
func _vat(k: CityMesh, t: Transform3D, r: float, h: float, dye: Color) -> void:
	k.kind = CityMesh.WOOD
	k.cylinder(t, r * 0.92, r, h, 16, Color("a87a4e"), false, Color("c1935f"))
	k.kind = CityMesh.PAINT
	for y: float in [0.16, 0.74]:
		k.cylinder(t.translated_local(Vector3(0, h * y, 0)), r * (0.94 + 0.08 * y), r * (0.945 + 0.08 * y), 0.06, 16, Color("d8c08a"), false)
	k.cylinder(t.translated_local(Vector3(0, h - 0.004, 0)), r, r, 0.012, 16, CityMesh.shade(Color("a87a4e"), -0.2))
	k.cylinder(t.translated_local(Vector3(0, h + 0.004, 0)), r * 0.9, r * 0.9, 0.008, 16, dye)
	for i in 7:
		var a := i * 0.95
		var out := r * 0.5 * (0.4 + 0.2 * (i % 3))
		k.cylinder(t.translated_local(Vector3(cos(a) * out, h + 0.012, sin(a) * out)), r * 0.1, r * 0.07, 0.012, 7, [Color("8a6f9c"), Color("6f8fd0")][i % 2])


## Cloth over a pole that runs along x, both halves hanging, patterned on the side to the street.
func _draped(k: CityMesh, t: Transform3D, at: Vector3, w: float, long: float, col: Color, n: int, mark: Color) -> void:
	k.box(t, at.x, at.y - 0.02, at.z, w, 0.07, 0.13, col)
	k.box(t, at.x, at.y - long, at.z - 0.05, w, long, 0.025, col)
	k.box(t, at.x, at.y - long * 0.8, at.z + 0.05, w, long * 0.8, 0.025, CityMesh.shade(col, -0.15))
	for i in range(1, 3):
		_s._print(k, t, at.x - w / 2 + w * i / 3.0 - 0.006, at.x - w / 2 + w * i / 3.0 + 0.006, at.y - long, at.y, CityMesh.shade(col, -0.14), at.z - 0.064)
	_resist(k, t, Vector3(at.x, at.y - long * 0.5, at.z - 0.067), w * 0.34, n, mark)


## The wet side: vats at both hands of the dyer, wrung cloth on the poles, a karakuri at the paddle and the dry
## stock on the shelves at the back.
func _dyer_room(k: CityMesh, t: Transform3D, deep: float, deep_blue: Color, pale: Color, pole: Color) -> void:
	var mid_blue := Color("3f66ac")
	_vat(k, t.translated_local(Vector3(1.95, FLOOR, 1.35)), 0.56, 0.72, Color("1f3570"))
	_vat(k, t.translated_local(Vector3(3.35, FLOOR, 1.5)), 0.62, 0.72, Color("2f55a4"))
	_vat(k, t.translated_local(Vector3(2.6, FLOOR, 2.65)), 0.56, 0.72, Color("4a86c4"))
	_vat(k, t.translated_local(Vector3(-2.05, FLOOR, 1.5)), 0.6, 0.72, Color("1a2c5c"))
	# Splashes between the vats.
	for i in 9:
		var a := i * 2.4
		var drop := 0.05 + 0.03 * (i % 3)
		k.cylinder(t.translated_local(Vector3([2.6, -2.4][i % 2] + cos(a) * 0.75, FLOOR + 0.004, 1.6 + sin(a) * 0.7)), drop, drop, 0.004, 8, Color("4f74a8"))
	# Poles on ropes from the beams, wet cloth over them; the middle stays open to the back wall.
	for z: float in [0.95, 2.1, 3.3]:
		k.box(t, 0, 2.9, z, 8.7, 0.15, 0.15, Color("d8cdb4"))
	for one: Vector4 in [Vector4(2.75, 2.66, 2.1, 2.9), Vector4(-2.85, 2.66, 2.1, 2.6)]:
		k.cylinder(t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(one.x + one.w / 2, one.y, one.z)), 0.035, 0.035, one.w, 8, pole)
		for s: float in [-1.0, 1.0]:
			k.box(t, one.x + s * (one.w / 2 - 0.15), one.y, one.z, 0.025, 0.25, 0.025, Color("d8c08a"))
	for i in 4:
		_draped(k, t, Vector3(3.8 - i * 0.7, 2.66, 2.1), 0.58, [0.95, 1.2, 0.85, 1.1][i], pale.lerp(deep_blue, [0.35, 0.95, 0.15, 0.7][i]), i, CREAM if i % 2 or i == 0 else mid_blue)
	for i in 3:
		_draped(k, t, Vector3(-2.05 - i * 0.78, 2.66, 2.1), 0.62, [0.8, 0.65, 0.95][i], pale.lerp(deep_blue, [1.0, 0.25, 0.6][i]), i + 1, [CREAM, mid_blue, CREAM][i])
	# Somebody has to stir.
	_s._show.robot(t * Transform3D(Basis(Vector3.UP, -1.0), Vector3(-3.25, FLOOR + 0.02, 1.5)), 1.2, {"head": "tsubame", "torso": "shirasagi", "arm_r": "tsubame", "arm_l": "shirasagi", "legs": "tsubame"}, Color("58d8ff"))
	k.strut(t * Vector3(-1.95, 0.7, 1.4), t * Vector3(-2.75, 1.45, 1.2), 0.045, 0.045, OAK)
	k.box(t, -2.82, 1.44, 1.18, 0.05, 0.05, 0.26, OAK)
	# The card of dips on the back wall, behind the dyer: three stuffs, eleven blues.
	k.trim_box(t, 0, 1.45, deep - 0.02, 2.5, 1.12, 0.04, pole)
	k.trim_box(t, 0, 1.5, deep - 0.045, 2.4, 1.02, 0.02, CREAM)
	for row in 3:
		var from: Color = [pale, Color("d6ead8"), Color("ecdfe8")][row]
		var to: Color = [deep_blue, Color("1f4f5c"), Color("3a2f6c")][row]
		for i in 11:
			_s._print(k, t, 1.08 - i * 0.212 - 0.088, 1.08 - i * 0.212 + 0.088, 2.2 - row * 0.32, 2.45 - row * 0.32, from.lerp(to, i / 10.0), deep - 0.058)
	# Shelves of folded stock to either side of it.
	for s: float in [-1.0, 1.0]:
		var mid := s * 2.86
		for u: float in [-1.42, 1.42]:
			k.trim_box(t, mid + u, FLOOR, deep - 0.22, 0.06, 2.5, 0.42, OAK)
		for row in 4:
			var y := 0.36 + row * 0.6
			k.trim_box(t, mid, y - 0.04, deep - 0.22, 2.84, 0.045, 0.42, OAK)
			for i in 5:
				var n := 3 + (i * 2 + row + int(s > 0)) % 4
				var a := ((i + row * 2) % 5) / 5.0
				_folded(k, t.translated_local(Vector3(mid - 1.1 + i * 0.55, y, deep - 0.24)), n, 0.46, 0.34, pale.lerp(deep_blue, a), pale.lerp(deep_blue, minf(a + 0.35, 1.0)))
	# Sacks of leaf by the wall.
	for i in 2:
		var sack := t.translated_local(Vector3(4.0, FLOOR, 2.75 + i * 0.58))
		k.cylinder(sack, 0.26, 0.23, 0.5, 10, Color("cdb98c"), false)
		k.cylinder(sack.translated_local(Vector3(0, 0.5, 0)), 0.23, 0.15, 0.08, 10, Color("5f7f4a"))
	for x: float in [-1.5, 1.5]:
		_s._lamp(k, t, Vector3(x, 2.9, 0.95), 0.2, deep_blue, 0.3)
