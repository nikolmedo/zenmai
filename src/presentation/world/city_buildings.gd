class_name CityBuildings
extends RefCounted
## Generates every ordinary building from its lot. Lot frame: facade at z = 0,
## street towards -Z, body towards +Z.

const GROUND_H := 3.5
const FLOOR_H := 3.05
const WALLS: Array[Color] = [
	Color("cfc8bc"), Color("bdb5a8"), Color("d9d2c4"), Color("b3b4b0"), Color("c4b39c"), Color("a9aca8"),
	Color("ddd8cd"), Color("b9a897"), Color("c2c5bd"), Color("a7b0ab"), Color("cbbda6"), Color("b2b79f")]
const BRICKS: Array[Color] = [Color("a5735f"), Color("946455"), Color("b18a70"), Color("8c6a60")]
const ROOFS: Array[Color] = [
	Color("4d5a66"), Color("5a6b74"), Color("96604c"), Color("565f68"), Color("4f6b6b"), Color("7a5146"), Color("66605f")]
const TRIMS: Array[Color] = [Color("5e4c41"), Color("e6e0d3"), Color("3f474e"), Color("475a55"), Color("48403f")]
const ACCENTS: Array[Color] = [Color("e2543b"), Color("2f9fa8"), Color("f2b33d"), Color("34508c"), Color("6fae58"), Color("f58f6c"), Color("b8568a")]
const SIGNS: Array[String] = ["BREAD", "FLOWERS", "BOOKS", "TEA", "PARTS", "ICE", "RADIO", "FABRICS", "SWEETS", "DRONES", "FRUIT",
	"CIRCUITS", "PAPER", "OPTICS", "COFFEE", "CLOCKS", "BATTERIES", "BIKES", "MOTORS", "WELDING"]
const GLASS_LOW := Color("2c6d92")
const GLASS_HIGH := Color("a8e0ee")

var _stamps := {}
## Shared translucent buffer for holographic signs.
var holo := CityMesh.new()


func build(k: CityMesh, lot: CityLayout.Lot) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([CityLayout.SEED, lot.front, lot.width])
	if lot.kind == "warehouse":
		_warehouse(k, lot, rng)
		return
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := GROUND_H + (lot.floors - 1) * FLOOR_H
	var style := rng.randi() % 4
	var wall := WALLS[rng.randi() % WALLS.size()]
	if style == 2:
		wall = BRICKS[rng.randi() % 4]
	var trim := TRIMS[rng.randi() % TRIMS.size()]
	if style == 0:
		trim = Color("504354")
	var accent := ACCENTS[rng.randi() % ACCENTS.size()]
	var roof := ROOFS[rng.randi() % ROOFS.size()]

	# Doors, shutters and kick panels stay quiet; awnings and signs keep the full accent.
	var quiet := Color.from_hsv(accent.h, accent.s * 0.55, accent.v * 0.72)

	body(k, t, w, d, h, wall, trim, style, lot.floors)
	var shop := lot.kind == "store"
	var word := SIGNS[rng.randi() % SIGNS.size()]
	# Arcade fronts stay clear above the board: the canopy springs from there.
	var covered := false
	for a in CityLayout.ARCADES:
		covered = covered or a.grow(0.5).has_point(lot.front)
	if shop:
		storefront(k, t, w, accent, trim, word, rng)
	else:
		_home_front(k, t, w, trim, quiet, rng)
	if lot.floors >= 5:
		_ribbons(k, t, w, d, lot.floors, wall, trim, style, rng)
	else:
		_openings(k, t, w, d, lot.floors, trim, quiet, style, rng, shop)
	if (shop and not covered and rng.randf() < 0.45) or lot.floors >= 6:
		_holo_sign(k, t, w, h, lot.floors, rng)
	_services(k, t, w, h, lot.floors, shop, accent, rng)
	if lot.floors >= 4 or rng.randf() < 0.55:
		_flat_roof(k, t, w, d, h, wall, trim, accent, rng)
	else:
		gable_roof(k, t, w, d, h, 2.0, 0.45, roof, wall, trim)
		if rng.randf() < 0.6:
			for s: float in [-1.0, 1.0]:
				var grade := atan2(2.0, d / 2)
				CityTech.solar(k, t * Transform3D(Basis(Vector3.RIGHT, s * grade), Vector3(0, h + 1.32, d / 2 + s * d * 0.23)), w * 0.6, d * 0.32)
	if shop and lot.floors > 1 and not covered:
		_blade_sign(k, t, w * (0.5 if rng.randf() < 0.5 else -0.5), accent, word)


func body(k: CityMesh, t: Transform3D, w: float, d: float, h: float, wall: Color, trim: Color, style: int, floors: int) -> void:
	var skin := CityMesh.BRICK if style == 2 else (CityMesh.PANEL if style == 0 else CityMesh.PLASTER)
	k.walls(t, 0, 0, d / 2, w, h, d, CityMesh.shade(wall, -0.10), wall, skin)
	occlude(k, t, w, d, h)
	for f in range(1, floors):
		_ring(k, t, w, d, 0.02, GROUND_H + (f - 1) * FLOOR_H - 0.6, GROUND_H + (f - 1) * FLOOR_H - 0.12, 0.0, 0.42)
	k.box(t, 0, 0, d / 2, w + 0.12, 0.55, d + 0.12, Color("a6a39f") if style != 0 else Color("807b74"))
	for f in range(1, floors):
		var y := GROUND_H + (f - 1) * FLOOR_H - 0.12
		k.box(t, 0, y, d / 2, w + 0.16, 0.2, d + 0.16, trim if style != 3 else CityMesh.shade(wall, 0.35))
	for x: float in [-w / 2, w / 2]:
		k.box(t, x, 0, 0.0, 0.24, h, 0.24, trim)
		k.box(t, x, 0, d, 0.24, h, 0.24, trim)
	if style == 0:
		# Modern cladding: a steel wainscot and a vertical light line.
		k.box(t, 0, 0.5, d / 2, w + 0.08, 1.3, d - 0.1, Color("8c8680"))
		k.box(t, -w / 2 + 0.55, 0.6, -0.03, 0.12, h - 1.0, 0.08, Color("8ff0ee"))
		_neon(k, t, -w / 2 + 0.55, 0.7, -0.08, 0.05, h - 1.2)


## Painted corner shade: wall foot, under the eave and on the pavement around.
static func occlude(k: CityMesh, t: Transform3D, w: float, d: float, h: float) -> void:
	_ring(k, t, w, d, 0.075, 0.05, 1.3, 0.6, 0.0)
	_ring(k, t, w, d, 0.02, h - 0.9, h, 0.0, 0.5)
	var o := 1.1
	var x := w / 2
	var y := 0.085
	var inner: Array[Vector3] = [Vector3(-x, y, 0), Vector3(x, y, 0), Vector3(x, y, d), Vector3(-x, y, d)]
	var outer: Array[Vector3] = [Vector3(-x - o, y, -o), Vector3(x + o, y, -o), Vector3(x + o, y, d + o), Vector3(-x - o, y, d + o)]
	for i in 4:
		var j := (i + 1) % 4
		k.dim(t * inner[j], t * inner[i], t * outer[i], t * outer[j], 0.7, 0.0)


static func _ring(k: CityMesh, t: Transform3D, w: float, d: float, out: float, y0: float, y1: float, low: float, high: float) -> void:
	var x := w / 2 + out
	var c: Array[Vector2] = [Vector2(x, -out), Vector2(-x, -out), Vector2(-x, d + out), Vector2(x, d + out)]
	for i in 4:
		var a := c[i]
		var b := c[(i + 1) % 4]
		k.dim(t * Vector3(a.x, y0, a.y), t * Vector3(b.x, y0, b.y), t * Vector3(b.x, y1, b.y), t * Vector3(a.x, y1, a.y), low, high)


func _face_dim(k: CityMesh, t: Transform3D, x: float, w: float, y0: float, y1: float, z: float, low: float, high: float) -> void:
	k.dim(t * Vector3(x + w / 2, y0, z), t * Vector3(x - w / 2, y0, z), t * Vector3(x - w / 2, y1, z), t * Vector3(x + w / 2, y1, z), low, high)


## Meter, conduits, vents, notices and lamps: the working side of every facade.
func _services(k: CityMesh, t: Transform3D, w: float, h: float, floors: int, shop: bool, accent: Color, rng: RandomNumberGenerator) -> void:
	var f := k.fine()
	var steel := Color("a9b4c2")
	var dark := Color("4d4151")
	var s := 1.0 if rng.randf() < 0.5 else -1.0
	# Conduit climbing beside the corner post, with clips and a junction box per storey.
	var x := s * (w / 2 - 0.2)
	f.box(t, x, 2.0, -0.17, 0.05, h - 2.4, 0.05, dark)
	f.box(t, x - s * 0.08, 2.4, -0.17, 0.04, h - 3.4, 0.04, steel)
	for i in int(h / 1.1):
		f.box(t, x - s * 0.04, 2.2 + i * 1.1, -0.16, 0.2, 0.04, 0.06, dark)
	for i in range(1, floors):
		f.box(t, x - s * 0.05, GROUND_H + (i - 1) * FLOOR_H + 0.12, -0.2, 0.26, 0.34, 0.14, steel)
	# Sagging cables between the junction boxes.
	for i in range(1, floors):
		var y := GROUND_H + (i - 1) * FLOOR_H + 0.3
		var last := t * Vector3(-w / 2 + 0.3, y + 0.05, -0.12)
		for q in range(1, 7):
			var u := q / 6.0
			var next := t * Vector3(lerpf(-w / 2 + 0.3, w / 2 - 0.3, u), y + 0.05 - sin(u * PI) * 0.16, -0.12)
			f.strut(last, next, 0.025, 0.025, dark)
			last = next
		if rng.randf() < 0.75:
			var vx := rng.randf_range(-w * 0.35, w * 0.35)
			var vy := y + 2.32
			f.box(t, vx, vy, -0.05, 0.36, 0.26, 0.1, steel)
			for q in 3:
				f.box(t, vx, vy + 0.05 + q * 0.07, -0.11, 0.3, 0.025, 0.04, dark)
	if not shop:
		var mx := -s * (w / 2 - 0.45)
		f.box(t, mx, 0.95, -0.1, 0.34, 0.46, 0.2, Color("dfe6ee"))
		f.box(t, mx, 1.14, -0.21, 0.2, 0.18, 0.02, Color("2f4a7c"))
		f.box(t, mx - 0.1, 0.1, -0.1, 0.05, 0.85, 0.05, steel)
		f.box(t, mx + 0.1, 0.1, -0.1, 0.05, 0.85, 0.05, accent)
		for q in 2:
			var paper: Color = [Color("fff6e2"), Color("ffd98a"), Color("bfe6e4"), Color("ffc3b4")][rng.randi() % 4]
			f.box(t, mx + s * (0.5 + q * 0.42), 1.25 + rng.randf() * 0.25, -0.07, 0.34, 0.46, 0.02, paper)
	else:
		# Brackets and a front bar carry the awning; a lamp lights the board.
		for q: float in [-1.0, 1.0]:
			f.strut(t * Vector3(q * (w / 2 - 0.25), 2.2, -0.1), t * Vector3(q * (w / 2 - 0.25), 2.42, -1.32), 0.045, 0.045, dark)
			f.strut(t * Vector3(q * (w * 0.28), 3.95, -0.1), t * Vector3(q * (w * 0.28), 4.05, -0.6), 0.04, 0.04, dark)
			f.box(t, q * w * 0.28, 3.92, -0.62, 0.34, 0.12, 0.2, accent)
		f.box(t, 0, 2.36, -1.34, w - 0.4, 0.045, 0.045, dark)
		# Hanging tab at walking height, seen when looking along the street.
		var hx := -s * (w / 2 - 0.55)
		f.box(t, hx, 2.0, -0.78, 0.05, 0.5, 0.5, accent)
		f.box(t, hx, 2.08, -0.78, 0.07, 0.34, 0.34, Color("fff6e2"))
		for q in 2:
			f.box(t, -w * 0.3 + q * w * 0.62, 1.9, -0.17, 0.3, 0.22, 0.02, [Color("ffd98a"), Color("ff9d86"), Color("9fe3df")][rng.randi() % 3])


func _home_front(k: CityMesh, t: Transform3D, w: float, trim: Color, accent: Color, rng: RandomNumberGenerator) -> void:
	var door_x := rng.randf_range(-w / 2 + 1.3, w / 2 - 1.3)
	k.add(_stamp("door", accent, trim), t.translated_local(Vector3(door_x, 0.06, 0)))
	var x := -w / 2 + 1.25
	while x < w / 2 - 1.0:
		if absf(x - door_x) > 1.7:
			k.add(_stamp("lattice" if rng.randf() < 0.45 else "wide", accent, trim), t.translated_local(Vector3(x, 1.0, 0)))
			x += 2.1
		else:
			x += 0.3
	# Small tiled canopy over the entrance.
	k.beam(t * Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(door_x, 2.95, -0.55)), Vector3(2.1, 0.1, 1.2), CityMesh.shade(trim, -0.1))
	k.box(t, door_x - 0.95, 2.5, -0.25, 0.08, 0.4, 0.5, trim)
	k.box(t, door_x + 0.95, 2.5, -0.25, 0.08, 0.4, 0.5, trim)
	k.box(t, w / 2 - 0.5, 1.2, -0.12, 0.45, 0.6, 0.22, Color("b9c3cf"))


func _openings(k: CityMesh, t: Transform3D, w: float, d: float, floors: int, trim: Color, accent: Color, style: int, rng: RandomNumberGenerator, shop: bool) -> void:
	var bays := maxi(2, int(w / 2.3))
	var step := (w - 0.8) / bays
	var kinds: Array[String] = ["sash", "shutter", "wide", "lattice"]
	for f in range(1, floors):
		var y := GROUND_H + (f - 1) * FLOOR_H
		var kind := kinds[(rng.randi() + style) % 4]
		var balcony := rng.randf() < 0.42 and not (shop and f <= 2)
		if balcony:
			_balcony(k, t.translated_local(Vector3(0, y - 0.06, 0)), w - 0.9, trim, accent, rng)
			kind = "tall"
		for i in bays:
			var x := -w / 2 + 0.4 + step * (i + 0.5)
			k.add(_stamp(kind, accent, trim), t.translated_local(Vector3(x, y + (0.12 if balcony else 0.85), 0)))
			if not balcony and rng.randf() < 0.22:
				_flower_box(k, t.translated_local(Vector3(x, y + 0.55, -0.32)), rng)
			elif not balcony and rng.randf() < 0.18:
				k.beam(t * Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(x, y + 2.35, -0.38)), Vector3(1.6, 0.05, 0.9), accent)
	# Side and rear walls get fewer, plainer windows plus services.
	for f in floors:
		var y := 1.2 if f == 0 else GROUND_H + (f - 1) * FLOOR_H + 0.85
		for s: float in [-1.0, 1.0]:
			var side := t * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * w / 2, y, 0))
			for z: float in [d * 0.3, d * 0.72]:
				if rng.randf() < 0.8:
					k.add(_stamp("small", accent, trim), side.translated_local(Vector3(-s * z * -1.0, 0, 0)))
			if rng.randf() < 0.35:
				_ac_unit(k, side.translated_local(Vector3(s * d * 0.5, -0.4, 0)))
		var back := t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, y, d))
		for i in bays:
			if rng.randf() < 0.7:
				k.add(_stamp("small" if i % 2 else "sash", accent, trim), back.translated_local(Vector3(-w / 2 + 0.4 + step * (i + 0.5), 0, 0)))
	var pipe := w / 2 - 0.28 if rng.randf() < 0.5 else -w / 2 + 0.28
	k.box(t, pipe, 0.1, -0.09, 0.11, GROUND_H + (floors - 1) * FLOOR_H, 0.11, Color("a39e97"))
	if floors > 1 and rng.randf() < 0.4:
		_ac_unit(k, t.translated_local(Vector3(-pipe * 0.86, GROUND_H - 0.02, 0)))


func _neon(k: CityMesh, t: Transform3D, x: float, y: float, z: float, w: float, h: float, col := Color("5fe0e6")) -> void:
	k.kind = CityMesh.NEON
	k.box(t, x, y, z, w, h, 0.05, col)
	k.kind = CityMesh.PAINT


## Mid-rise floors: long window bands on every side, one face each, with a sill and fins.
func _ribbons(k: CityMesh, t: Transform3D, w: float, d: float, floors: int, wall: Color, trim: Color, style: int, rng: RandomNumberGenerator) -> void:
	var faces: Array[Transform3D] = [t, t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, d)),
		t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(w / 2, 0, d / 2)), t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-w / 2, 0, d / 2))]
	for n in 4:
		var f := faces[n]
		var wide := (w if n < 2 else d) - 1.1
		var parts := 1 if style % 2 == 0 or n > 1 else 2
		var span := wide / parts
		for level in range(1, floors):
			var y := GROUND_H + (level - 1) * FLOOR_H + 0.95
			for i in parts:
				var x := -wide / 2 + span * (i + 0.5)
				var half := span / 2 - (0.0 if parts == 1 else 0.3)
				k.glass(f * Vector3(x + half, y, -0.03), f * Vector3(x - half, y, -0.03), f * Vector3(x - half, y + 1.5, -0.03), f * Vector3(x + half, y + 1.5, -0.03))
				k.trim_box(f, x, y - 0.14, -0.1, half * 2 + 0.16, 0.14, 0.2, trim)
				k.trim_box(f, x, y + 1.5, -0.08, half * 2 + 0.16, 0.1, 0.16, CityMesh.shade(wall, 0.12))
		if n == 0 and style == 3:
			for i in 3:
				k.trim_box(f, -wide / 2 + wide * i / 2.0, GROUND_H, -0.14, 0.22, (floors - 1) * FLOOR_H, 0.28, CityMesh.shade(wall, 0.1))
	for i in 1 + rng.randi() % 3:
		_ac_unit(k, t.translated_local(Vector3(rng.randf_range(-0.3, 0.3) * w, GROUND_H + (1 + rng.randi() % (floors - 2)) * FLOOR_H - 0.1, 0)))


## Translucent panel with one of the town's own symbols: wave, wind key, spark or gears.
func _holo_sign(k: CityMesh, t: Transform3D, w: float, h: float, floors: int, rng: RandomNumberGenerator) -> void:
	var tint: Color = [Color("5fe0e6"), Color("5fe0e6"), Color("58a8ff"), Color("ffb83d")][rng.randi() % 4]
	var icon := rng.randi() % 4
	var at := t.translated_local(Vector3((w * 0.25) * (1 if rng.randf() < 0.5 else -1), GROUND_H + 2.0, -0.75))
	var size := Vector2(2.0, 1.4)
	if floors >= 5:
		at = t.translated_local(Vector3(0, h + 2.1, 0.8))
		size = Vector2(3.6, 2.2)
		for s: float in [-1.4, 1.4]:
			k.box(at, s, -2.0, 0.1, 0.12, 2.0, 0.12, Color("4a4d52"))
	else:
		k.box(at, 0, -0.9, 0.4, 0.08, 0.08, 0.7, Color("4a4d52"))
	holo_panel(k, holo, at, size, tint, icon)


static func holo_panel(k: CityMesh, veil: CityMesh, t: Transform3D, size: Vector2, tint: Color, icon: int) -> void:
	var a := size * 0.5
	veil.quad(t * Vector3(a.x, -a.y, 0), t * Vector3(-a.x, -a.y, 0), t * Vector3(-a.x, a.y, 0), t * Vector3(a.x, a.y, 0), tint)
	var u := size.y * 0.3
	var lines: Array[PackedVector2Array] = []
	match icon:
		0:
			for y: float in [-0.5, 0.35]:
				lines.append(PackedVector2Array([Vector2(-1.3, y), Vector2(-0.65, y + 0.5), Vector2(0, y), Vector2(0.65, y + 0.5), Vector2(1.3, y)]))
		1:
			lines.append(PackedVector2Array([Vector2(0, -1), Vector2(0, 0.1), Vector2(-0.9, 0.2), Vector2(-0.9, 0.9), Vector2(0, 0.1), Vector2(0.9, 0.9), Vector2(0.9, 0.2), Vector2(0, 0.1)]))
		2:
			lines.append(PackedVector2Array([Vector2(0.3, 1), Vector2(-0.5, -0.05), Vector2(0.4, 0.05), Vector2(-0.3, -1)]))
		3:
			for r: float in [0.95, 0.4]:
				var ring := PackedVector2Array()
				for i in 9:
					ring.append(Vector2.from_angle(TAU * i / 8.0 + 0.39) * r)
				lines.append(ring)
	k.kind = CityMesh.NEON
	for line in lines:
		for i in line.size() - 1:
			k.strut(t * Vector3(line[i].x * u, line[i].y * u, 0), t * Vector3(line[i + 1].x * u, line[i + 1].y * u, 0), 0.07, 0.07, tint.lerp(Color.WHITE, 0.25), t.basis.z)
	k.kind = CityMesh.PAINT


func _balcony(k: CityMesh, t: Transform3D, w: float, trim: Color, accent: Color, rng: RandomNumberGenerator) -> void:
	k.box(t, 0, 0, -0.55, w, 0.16, 1.1, CityMesh.shade(trim, 0.15))
	_face_dim(k, t, 0, w, -1.3, 0.0, -0.03, 0.0, 0.75)
	var props := maxi(2, int(w / 2.0))
	for i in props + 1:
		var bx := -w / 2 + 0.12 + (w - 0.24) * i / props
		k.fine().strut(t * Vector3(bx, -0.55, -0.04), t * Vector3(bx, -0.02, -0.8), 0.06, 0.06, trim)
	k.box(t, 0, 1.02, -1.05, w, 0.08, 0.1, trim)
	k.box(t, 0, 0.22, -1.05, w, 0.05, 0.05, trim)
	var solid := rng.randf() < 0.3
	if solid:
		k.box(t, 0, 0.2, -1.05, w, 0.75, 0.05, accent.lerp(Color.WHITE, 0.25))
	else:
		var n := int(w / 0.34)
		for i in n + 1:
			k.fine().box(t, -w / 2 + w * i / n, 0.16, -1.05, 0.045, 0.88, 0.045, trim)
	for x: float in [-w / 2, w / 2]:
		k.box(t, x, 0.16, -0.55, 0.05, 0.94, 1.0, trim)
	for i in rng.randi_range(1, 3):
		_pot(k, t.translated_local(Vector3(rng.randf_range(-w / 2 + 0.3, w / 2 - 0.3), 0.16, -0.8)), 0.8, rng)
	if rng.randf() < 0.45:
		# Laundry day: a pole with cloths of different lengths.
		k.box(t, 0, 2.05, -0.95, w * 0.9, 0.04, 0.04, Color("d8d2c4"))
		var x := -w * 0.38
		while x < w * 0.38:
			var cw := rng.randf_range(0.4, 0.75)
			var ch := rng.randf_range(0.5, 0.95)
			var c := Color("fdfaf0") if rng.randf() < 0.5 else ACCENTS[rng.randi() % ACCENTS.size()].lerp(Color.WHITE, 0.35)
			k.box(t, x + cw / 2, 2.06 - ch, -0.95, cw, ch, 0.03, c)
			x += cw + rng.randf_range(0.08, 0.3)


func _flower_box(k: CityMesh, t: Transform3D, rng: RandomNumberGenerator) -> void:
	k.box(t, 0, 0, 0, 1.2, 0.24, 0.3, Color("9a6243"))
	greens(k.fine(), t.translated_local(Vector3(-0.3, 0.22, 0)), 0.3, 11, rng.randi() % 4)
	greens(k.fine(), t.translated_local(Vector3(0.3, 0.22, 0)), 0.3, 11, rng.randi() % 4)


func _pot(k: CityMesh, t: Transform3D, s: float, rng: RandomNumberGenerator) -> void:
	var c: Color = [Color("c9694a"), Color("3f7f96"), Color("e8dcc4")][rng.randi() % 3]
	k.cylinder(t, 0.11 * s, 0.17 * s, 0.3 * s, 8, c)
	greens(k.fine(), t.translated_local(Vector3(0, 0.28 * s, 0)), 0.3 * s, 14, rng.randi() % 6)


## Tuft of bent leaves around a point; blooms 0-3 also flower.
static func greens(k: CityMesh, t: Transform3D, r: float, n: int, bloom: int) -> void:
	var tints: Array[Color] = [Color("ff7f8f"), Color("ffc94a"), Color("fff3f0"), Color("b98be0")]
	for i in n:
		var a := i * 2.399
		var u := float(i) / n
		var d := Vector3(cos(a) * lerpf(0.35, 1.0, 1.0 - u), lerpf(0.55, 1.5, u), sin(a) * lerpf(0.35, 1.0, 1.0 - u)).normalized()
		var root := t * Vector3(cos(a) * r * 0.25, 0, sin(a) * r * 0.25)
		var c := Color("2f7f4c").lerp(Color("62b04c"), fmod(i * 0.37, 1.0))
		k.leaf(root, t.basis * d, r * (1.0 + 0.35 * fmod(i * 0.61, 1.0)), r * 0.46, c, c.lerp(Color("c4e86a"), 0.55))
		if bloom < 4 and i % 3 == 1:
			k.flower(root + t.basis * d * r * 1.12, r * 0.27, tints[bloom] if i % 2 else tints[bloom].lerp(Color.WHITE, 0.35))


func _ac_unit(k: CityMesh, t: Transform3D) -> void:
	k.box(t, 0, 0, -0.26, 0.86, 0.6, 0.36, Color("e6eaec"))
	k.box(t, -0.14, 0.07, -0.45, 0.46, 0.46, 0.02, Color("5c6b80"))
	k.box(t, -0.14, 0.27, -0.465, 0.46, 0.05, 0.02, Color("c5ced6"))
	k.box(t, 0, -0.08, -0.22, 0.7, 0.08, 0.4, Color("88847f"))


## Glazed shop front with awning and lettered board. Reused by the arcade.
func storefront(k: CityMesh, t: Transform3D, w: float, accent: Color, trim: Color, word: String, rng: RandomNumberGenerator) -> void:
	var inner := w - 0.7
	k.box(t, 0, 0.1, 0.0, inner + 0.2, 2.75, 0.14, CityMesh.shade(trim, -0.1))
	var door := rng.randi_range(0, 2)
	var pane := inner / 3.0
	for i in 3:
		var x := -inner / 2 + pane * (i + 0.5)
		var low := 0.18 if i == door else 0.75
		_glass(k, t.translated_local(Vector3(x, low, -0.08)), pane - 0.16, 2.7 - low)
		if i == door:
			k.box(t, x, 0.18, -0.09, 0.07, 2.5, 0.05, trim)
			k.box(t, x + 0.12, 1.0, -0.12, 0.05, 0.4, 0.05, Color("e3c274"))
			k.box(t, x, 2.5, -0.14, pane - 0.2, 0.12, 0.08, Color("9ff4f0"))
		else:
			k.box(t, x, 0.12, -0.1, pane - 0.1, 0.6, 0.1, Color.from_hsv(accent.h, accent.s * 0.5, accent.v * 0.6))
			_goods(k, t.translated_local(Vector3(x, 0.76, -0.1)), pane - 0.3, word, i, rng)
	_face_dim(k, t, 0, inner, 1.5, 2.85, -0.2, 0.0, 0.8)
	awning(k, t.translated_local(Vector3(0, 2.95, -0.05)), w - 0.3, 1.35, accent, Color("fff8e8"))
	var board := accent if rng.randf() < 0.5 else Color("fdf3dc")
	k.box(t, 0, 3.02, -0.12, w - 0.5, 0.78, 0.18, trim)
	k.box(t, 0, 3.1, -0.2, w - 0.7, 0.62, 0.08, board)
	if rng.randf() < 0.4:
		_neon(k, t, 0, 3.8, -0.24, w - 0.7, 0.05)
	k.text(t.translated_local(Vector3(0, 3.41, -0.27)), word, 0.42, Color("fff8e8") if board == accent else Color("2f2730"), w - 1.1)
	if rng.randf() < 0.6:
		for i in 3:
			var x := -w / 2 + 0.7 + i * 0.62
			produce(k, t.translated_local(Vector3(x, 0, -0.75)), 0.56, 0.42, 0.5, i + rng.randi() % 5, rng)


## Window display on the glass line, matched to the trade on the board. `w` is the clear width.
func _goods(k: CityMesh, t: Transform3D, w: float, word: String, slot: int, rng: RandomNumberGenerator) -> void:
	var tone := func() -> Color: return ACCENTS[rng.randi() % ACCENTS.size()].lerp(Color.WHITE, 0.2)
	if word in ["PARTS", "MOTORS", "DRONES", "CIRCUITS", "WELDING", "BATTERIES"]:
		if slot % 2:
			_shelf(k, t, w, 0.95)
			for n in 3:
				CityTech.spare(k, t.translated_local(Vector3((n - 1) * w * 0.3, 0.99, -0.12)), (n + 1) % 4, tone.call(), 0.8)
		for n in 4:
			CityTech.spare(k, t.translated_local(Vector3((n - 1.5) * w * 0.25, 0, -0.12)), (n + slot) % 4, tone.call(), 1.1)
	elif word in ["FABRICS", "PAPER"]:
		# Hanging lengths of cloth over folded stacks.
		k.box(t, 0, 1.72, -0.06, w, 0.05, 0.05, Color("48403f"))
		for n in 4:
			var h := rng.randf_range(0.55, 1.0)
			k.box(t, (n - 1.5) * w * 0.24, 1.72 - h, -0.06, w * 0.2, h, 0.03, tone.call())
		for n in 6:
			k.box(t, (n / 3 - 0.5) * w * 0.55, (n % 3) * 0.13, -0.05, w * 0.36, 0.12, 0.1, tone.call())
	elif word in ["BOOKS", "OPTICS", "RADIO", "CLOCKS"]:
		for row in 2:
			_shelf(k, t, w, 0.62 + row * 0.62)
		for row in 3:
			var x := -w * 0.46
			while x < w * 0.4:
				var step := rng.randf_range(0.07, 0.15) if word == "BOOKS" else rng.randf_range(0.26, 0.4)
				var h := rng.randf_range(0.26, 0.42)
				if word == "CLOCKS":
					var dial := t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x + step * 0.5, row * 0.62 + 0.2, -0.02))
					k.cylinder(dial, 0.13, 0.13, 0.06, 10, tone.call(), true, Color("fdf6e4"))
				else:
					k.box(t, x + step * 0.5, row * 0.62 + 0.03, -0.05, step * 0.86, h if word == "BOOKS" else h * 0.75, 0.1, tone.call())
				x += step + 0.02
	elif word in ["FLOWERS", "FRUIT", "TEA"]:
		for n in 3:
			_pot(k, t.translated_local(Vector3((n - 1) * w * 0.31, 0.0, -0.14)), 1.25, rng)
		_shelf(k, t, w, 1.0)
		for n in 5:
			k.cylinder(t.translated_local(Vector3((n - 2) * w * 0.19, 1.04, -0.08)), 0.08, 0.06, rng.randf_range(0.2, 0.34), 7, tone.call())
	elif word in ["BREAD", "SWEETS", "COFFEE", "ICE"]:
		_shelf(k, t, w, 0.55)
		for row in 2:
			for n in 5:
				var at := t.translated_local(Vector3((n - 2) * w * 0.2, row * 0.59, -0.08))
				if word == "BREAD":
					k.box(at, 0, 0.02, 0, w * 0.17, 0.14, 0.14, Color("d99a55") if n % 2 else Color("c17f3e"))
				else:
					k.cylinder(at, 0.1, 0.08, 0.16, 8, tone.call())
					k.cylinder(at.translated_local(Vector3(0, 0.16, 0)), 0.09, 0.03, 0.1, 8, Color("fff3e2"))
		# Painted menu card at eye level.
		k.box(t, 0, 1.24, -0.04, w * 0.6, 0.5, 0.03, Color("3f474e"))
		for n in 3:
			k.box(t, 0, 1.6 - n * 0.13, -0.06, w * (0.44 - n * 0.08), 0.04, 0.02, Color("fdf3dc"))
	else:
		# One large item on a stand, with boxes beside it.
		k.box(t, 0, 0, -0.08, w * 0.4, 0.3, 0.12, Color("fdf3dc"))
		k.box(t, 0, 0.3, -0.08, w * 0.28, 0.75, 0.12, tone.call())
		k.box(t, 0, 0.55, -0.15, w * 0.28, 0.16, 0.02, Color("fdf3dc"))
		for s: float in [-1.0, 1.0]:
			k.box(t, s * w * 0.36, 0, -0.06, w * 0.2, rng.randf_range(0.3, 0.6), 0.1, tone.call())
			k.box(t, s * w * 0.36, 0.62, -0.06, w * 0.15, 0.2, 0.1, tone.call())


func _shelf(k: CityMesh, t: Transform3D, w: float, y: float) -> void:
	k.box(t, 0, y, -0.06, w, 0.04, 0.14, Color("d8cbb4"))


## Slatted crate heaped with round fruit or leafy greens.
static func produce(k: CityMesh, t: Transform3D, w: float, h: float, d: float, crop: int, rng: RandomNumberGenerator) -> void:
	var f := k.fine()
	var wood := Color("bd8a58")
	k.box(t, 0, 0.02, 0, w - 0.05, h - 0.1, d - 0.05, Color("7d5438"))
	for i in 3:
		var y := 0.03 + i * (h - 0.04) / 3
		for s: float in [-1.0, 1.0]:
			f.box(t, 0, y, s * d / 2, w, h / 3 - 0.045, 0.025, CityMesh.shade(wood, rng.randf_range(-0.1, 0.1)))
			f.box(t, s * w / 2, y, 0, 0.025, h / 3 - 0.045, d, CityMesh.shade(wood, rng.randf_range(-0.1, 0.1)))
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			f.box(t, a * (w / 2 - 0.02), 0, b * (d / 2 - 0.02), 0.06, h + 0.03, 0.06, Color("93633f"))
	var tones: Array[Color] = [Color("e8543f"), Color("ffab3d"), Color("a7cf4f"), Color("8a5aa8"), Color("ffd95a")]
	var c := tones[crop % 5]
	for i in 12:
		var p := Vector3((i % 4 - 1.5) * w * 0.22, h - 0.03 + (0.07 if i % 4 in [1, 2] else 0.0), (int(i / 4) - 1) * d * 0.28)
		p += Vector3(rng.randf_range(-0.02, 0.02), 0, rng.randf_range(-0.02, 0.02))
		f.bead(t * p, w * 0.125, CityMesh.shade(c, rng.randf_range(-0.14, 0.12)), true)
		if i % 3 == 0:
			f.leaf(t * (p + Vector3(0, w * 0.11, 0)), Vector3(cos(i), 0.5, sin(i)), 0.11, 0.06, Color("3f8a4c"), Color("8fcf5c"))


func awning(k: CityMesh, t: Transform3D, w: float, out: float, a: Color, b: Color) -> void:
	var n := maxi(4, int(w / 0.5))
	var s := w / n
	for i in n:
		var c := a if i % 2 == 0 else b
		var x0 := -w / 2 + i * s
		var x1 := x0 + s
		var y := -out * 0.42
		k.quad(t * Vector3(x1, y, -out), t * Vector3(x0, y, -out), t * Vector3(x0, 0, 0), t * Vector3(x1, 0, 0), c)
		k.quad(t * Vector3(x0, y - 0.02, -out), t * Vector3(x1, y - 0.02, -out), t * Vector3(x1, -0.03, 0), t * Vector3(x0, -0.03, 0), CityMesh.shade(c, -0.3))
		k.quad(t * Vector3(x1, y - 0.26, -out), t * Vector3(x0, y - 0.26, -out), t * Vector3(x0, y, -out), t * Vector3(x1, y, -out), CityMesh.shade(c, -0.08))
		k.tri(t * Vector3(x1, y - 0.26, -out), t * Vector3((x0 + x1) / 2, y - 0.38, -out), t * Vector3(x0, y - 0.26, -out), CityMesh.shade(c, -0.08))


func _blade_sign(k: CityMesh, t: Transform3D, x: float, col: Color, word: String) -> void:
	var y := GROUND_H + 0.7
	var inset := x - signf(x) * 0.3
	# Long trades do not fit upright, so those shops hang a plain one.
	var letters := word if word.length() <= 6 else "WORKSHOP"
	var h := letters.length() * 0.44 + 0.3
	var side := t.translated_local(Vector3(inset, y, -0.62))
	k.box(side, 0, 0, 0, 0.16, h, 0.62, Color("fff6e2"))
	k.box(side, 0, -0.06, 0, 0.2, 0.08, 0.7, col)
	k.box(side, 0, h, 0, 0.2, 0.08, 0.7, col)
	k.box(side, 0, h * 0.75, 0.42, 0.06, 0.06, 0.4, Color("493d4c"))
	k.box(side, 0, h * 0.2, 0.42, 0.06, 0.06, 0.4, Color("493d4c"))
	for i in letters.length():
		for s: float in [-1.0, 1.0]:
			k.text(side * Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(-s * 0.09, h - 0.36 - i * 0.44, 0)), letters[i], 0.36, col)


## Tiled gable, ridge parallel to the facade. Rows overlap like real tiles.
func gable_roof(k: CityMesh, t: Transform3D, w: float, d: float, y: float, rise: float, over: float, col: Color, wall: Color, trim: Color) -> void:
	var half := d / 2
	var grade := rise / half
	for s: float in [-1.0, 1.0]:
		var run := half + over
		var dir := Vector3(0, -grade, s).normalized()
		var n := Vector3(0, 1, s * grade).normalized()
		var length := run * sqrt(1.0 + grade * grade)
		var frame := Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))
		var ridge := Vector3(0, y + rise + 0.05, half)
		for i in 6:
			var c := CityMesh.shade(col, 0.06 if i % 2 else -0.05)
			var tilt := frame * Basis(Vector3.RIGHT, 0.045 * signf(frame.z.dot(dir)))
			k.beam(t * Transform3D(tilt, ridge + dir * (length * (i + 0.5) / 6.0) + n * 0.05), Vector3(w + over * 1.2, 0.13, length / 6.0 + 0.1), c)
		var ribs := int((w + over) / 0.75)
		for i in ribs + 1:
			var x := -(w + over) / 2 + (w + over) * i / ribs
			k.beam(t * Transform3D(frame, ridge + Vector3(x, 0, 0) + dir * length * 0.5 + n * 0.14), Vector3(0.13, 0.1, length + 0.06), CityMesh.shade(col, 0.16))
		var eave := ridge + dir * length
		k.box(t, 0, eave.y - 0.16, eave.z - s * 0.06, w + over * 1.2, 0.16, 0.12, trim)
	k.box(t, 0, y + rise + 0.08, half, w + over * 1.3, 0.26, 0.36, CityMesh.shade(col, -0.18))
	for s: float in [-1.0, 1.0]:
		k.box(t, s * (w + over * 1.3) / 2, y + rise + 0.02, half, 0.16, 0.5, 0.5, CityMesh.shade(col, -0.3))
		var x := s * w / 2
		var a := t * Vector3(x, y - 0.01, 0)
		var b := t * Vector3(x, y - 0.01, d)
		var c := t * Vector3(x, y + rise, half)
		if s > 0:
			k.tri(b, a, c, wall)
		else:
			k.tri(a, b, c, wall)
		k.box(t, x, y + rise * 0.28, half, 0.12, 0.6, 0.6, trim)
	k.box(t, 0, y - 0.14, half, w + 0.3, 0.2, d + 0.3, trim)


func hip_roof(k: CityMesh, t: Transform3D, w: float, d: float, y: float, rise: float, over: float, col: Color) -> void:
	var levels := 6
	for i in levels:
		var f0 := float(i) / levels
		var f1 := float(i + 1) / levels
		var y0 := y + rise * (f0 * 0.75 + 0.25 * f0 * f0) + 0.02
		var y1 := y + rise * (f1 * 0.75 + 0.25 * f1 * f1) + 0.12
		var ridge := maxf(w - d, 0.8)
		var a := Vector2(lerpf(w + over * 2, ridge, f0), lerpf(d + over * 2, 0.5, f0)) * 0.5
		var b := Vector2(lerpf(w + over * 2, ridge, f1), lerpf(d + over * 2, 0.5, f1)) * 0.5
		var c := CityMesh.shade(col, 0.07 if i % 2 else -0.04)
		var lo: Array[Vector3] = [Vector3(-a.x, y0, -a.y), Vector3(a.x, y0, -a.y), Vector3(a.x, y0, a.y), Vector3(-a.x, y0, a.y)]
		var hi: Array[Vector3] = [Vector3(-b.x, y1, -b.y), Vector3(b.x, y1, -b.y), Vector3(b.x, y1, b.y), Vector3(-b.x, y1, b.y)]
		for q in 4:
			var off := Vector3(0, 0, d / 2)
			var p := (q + 1) % 4
			k.quad(t * (lo[p] + off), t * (lo[q] + off), t * (hi[q] + off), t * (hi[p] + off), c)
			var drop := Vector3(0, -0.12, 0)
			k.quad(t * (lo[p] + off + drop), t * (lo[q] + off + drop), t * (lo[q] + off), t * (lo[p] + off), CityMesh.shade(col, -0.35))
			k.strut(t * (lo[q] + off), t * (hi[q] + off), 0.2, 0.2, CityMesh.shade(col, -0.15))
	k.box(t, 0, y + rise + 0.05, d / 2, maxf(w - d, 0.8) + 0.5, 0.3, 0.4, CityMesh.shade(col, -0.2))
	k.box(t, 0, y - 0.12, d / 2, w + over * 1.9, 0.14, d + over * 1.9, Color("6b4a38"))


func _flat_roof(k: CityMesh, t: Transform3D, w: float, d: float, y: float, wall: Color, trim: Color, accent: Color, rng: RandomNumberGenerator) -> void:
	k.box(t, 0, y - 0.05, d / 2, w, 0.1, d, Color("bdbab6"))
	for s: float in [-1.0, 1.0]:
		k.box(t, 0, y - 0.1, d / 2 + s * d / 2, w + 0.3, 0.75, 0.24, CityMesh.shade(wall, 0.2))
		k.box(t, s * w / 2, y - 0.1, d / 2, 0.24, 0.75, d + 0.3, CityMesh.shade(wall, 0.2))
		k.box(t, 0, y + 0.62, d / 2 + s * d / 2, w + 0.42, 0.12, 0.36, trim)
		k.box(t, s * w / 2, y + 0.62, d / 2, 0.36, 0.12, d + 0.42, trim)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var hut := Vector3(side * w * 0.24, 0, d * 0.7)
	k.walls(t, hut.x, y, hut.z, 2.4, 2.3, 2.4, CityMesh.shade(wall, -0.2), wall)
	k.box(t, hut.x, y + 2.3, hut.z, 2.8, 0.16, 2.8, trim)
	k.box(t, hut.x, y, hut.z - 1.22, 0.9, 1.9, 0.06, accent)
	# Water tank on legs, the town's typical skyline silhouette.
	var tx := -side * w * 0.22
	for a in 4:
		k.box(t, tx + (0.65 if a % 2 else -0.65), y, d * 0.65 + (0.65 if a < 2 else -0.65), 0.12, 1.3, 0.12, Color("534556"))
	var tank := Color("d9e3e4") if rng.randf() < 0.5 else accent.lerp(Color.WHITE, 0.3)
	k.cylinder(t.translated_local(Vector3(tx, y + 1.3, d * 0.65)), 1.0, 1.0, 1.7, 10, tank)
	k.cylinder(t.translated_local(Vector3(tx, y + 3.0, d * 0.65)), 1.08, 0.15, 0.5, 10, CityMesh.shade(tank, -0.2))
	k.cylinder(t.translated_local(Vector3(tx, y + 1.9, d * 0.65)), 1.04, 1.04, 0.12, 10, CityMesh.shade(tank, -0.3), false)
	if rng.randf() < 0.65:
		for i in 2:
			CityTech.solar(k, t * Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(-side * w * 0.05, y + 0.65, 1.3 + i * 1.7)), w * 0.5, 1.35)
	for i in 2:
		_pot(k, t.translated_local(Vector3(rng.randf_range(-w * 0.4, w * 0.4), y + 0.05, rng.randf_range(0.7, 1.6))), 1.5, rng)
	if rng.randf() < 0.5:
		_ac_unit(k, t.translated_local(Vector3(0, y + 0.1, d * 0.4)))
	k.box(t, side * w * 0.4, y, 0.8, 0.06, 3.2, 0.06, Color("493d4c"))
	for i in 3:
		k.box(t, side * w * 0.4, y + 2.3 + i * 0.35, 0.8, 1.1 - i * 0.25, 0.04, 0.04, Color("493d4c"))


func _warehouse(k: CityMesh, lot: CityLayout.Lot, rng: RandomNumberGenerator) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 6.2
	var wall: Color = [Color("b8634f"), Color("5d8fa3"), Color("d9b98a"), Color("7a9b86"), Color("c9745a")][rng.randi() % 5]
	var trim := Color("fbf1da")
	k.walls(t, 0, 0, d / 2, w, h, d, CityMesh.shade(wall, -0.25), wall)
	k.box(t, 0, 0, d / 2, w + 0.14, 0.7, d + 0.14, Color("989490"))
	for i in int(w / 0.8):
		k.box(t, -w / 2 + 0.4 + i * 0.8, 0.7, -0.02, 0.08, h - 0.8, 0.08, CityMesh.shade(wall, -0.18))
	for x: float in [-w / 2, w / 2]:
		k.box(t, x, 0, 0, 0.45, h, 0.45, trim)
		k.box(t, x, 0, d, 0.45, h, 0.45, trim)
	# Sliding door with a painted cross brace and the lot number.
	var door := Color("34508c") if rng.randf() < 0.5 else Color("2f8086")
	k.box(t, 0, 0.05, -0.1, 4.8, 4.0, 0.2, trim)
	k.box(t, 0, 0.05, -0.2, 4.4, 3.8, 0.12, door)
	for s: float in [-1.0, 1.0]:
		k.beam(t * Transform3D(Basis(Vector3.BACK, s * 0.7), Vector3(0, 1.95, -0.28)), Vector3(5.2, 0.2, 0.06), CityMesh.shade(door, 0.35))
	k.box(t, 0, 0.1, -0.3, 0.12, 3.7, 0.08, CityMesh.shade(door, -0.3))
	k.box(t, 0, 4.15, -0.35, 5.4, 0.14, 0.2, Color("493d4c"))
	k.box(t, 0, 4.55, -0.16, 2.2, 1.1, 0.12, trim)
	k.text(t.translated_local(Vector3(0, 5.1, -0.25)), "No. %d" % (lot.id % 90 + 1), 0.7, Color("2f2730"))
	for s: float in [-1.0, 1.0]:
		k.add(_stamp("wide", wall, trim), t.translated_local(Vector3(s * (w / 2 - 1.6), 3.3, 0)))
		for z: float in [d * 0.3, d * 0.7]:
			k.add(_stamp("wide", wall, trim), t * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * w / 2, 3.4, z)))
	gable_roof(k, t, w, d, h, 2.6, 0.6, [Color("4d6782"), Color("8a4a3f"), Color("3d6f98")][rng.randi() % 3], wall, trim)
	k.box(t, w * 0.25, h + 1.6, d * 0.5, 1.2, 2.2, 1.2, trim)
	k.box(t, w * 0.25, h + 3.8, d * 0.5, 1.5, 0.2, 1.5, Color("493d4c"))


func _glass(k: CityMesh, t: Transform3D, w: float, h: float) -> void:
	var a := w / 2
	k.glass(t * Vector3(a, 0, 0), t * Vector3(-a, 0, 0), t * Vector3(-a, h, 0), t * Vector3(a, h, 0))


## Openings are baked once per colour pair, then stamped with native transforms.
func _stamp(kind: String, accent: Color, trim: Color) -> CityMesh:
	var key := [kind, accent, trim]
	if _stamps.has(key):
		return _stamps[key]
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var frame := trim if trim.get_luminance() > 0.5 else trim.lerp(Color("fbf5e6"), 0.12)
	match kind:
		"sash":
			_window(k, 1.15, 1.45, 2, 2, frame)
		"wide":
			_window(k, 1.65, 1.3, 3, 1, frame)
		"small":
			_window(k, 0.95, 1.1, 2, 1, frame)
		"shutter":
			_window(k, 1.0, 1.45, 2, 2, frame)
			for s: float in [-1.0, 1.0]:
				k.trim_box(t, s * 0.8, 0, -0.08, 0.5, 1.45, 0.08, accent)
				for i in 5:
					k.fine().trim_box(t, s * 0.8, 0.14 + i * 0.26, -0.13, 0.4, 0.07, 0.04, CityMesh.shade(accent, -0.2))
		"lattice":
			_window(k, 1.6, 1.35, 1, 1, frame)
			for i in 5:
				k.fine().trim_box(t, 0, 0.82 + i * 0.11, -0.13, 1.5, 0.05, 0.12, Color("dfe6ee"))
			k.trim_box(t, 0, 1.38, -0.2, 1.7, 0.08, 0.3, accent)
		"tall":
			_window(k, 1.35, 2.15, 2, 2, frame)
		"door":
			k.trim_box(t, 0, 0, -0.04, 1.4, 2.4, 0.14, frame)
			k.trim_box(t, 0, 0, -0.1, 1.12, 2.24, 0.1, accent)
			_glass(k, t.translated_local(Vector3(0, 1.25, -0.16)), 0.72, 0.75)
			k.trim_box(t, 0, 0.25, -0.16, 0.72, 0.75, 0.04, CityMesh.shade(accent, -0.18))
			k.trim_box(t, 0.44, 1.05, -0.19, 0.08, 0.2, 0.08, Color("e3c274"))
			k.trim_box(t, 0, -0.06, -0.4, 1.7, 0.12, 0.8, Color("c6c3c0"))
			k.trim_box(t, 0, 0.06, -0.55, 1.0, 0.03, 0.5, Color("b8674a"))
	_stamps[key] = k
	return k


func _window(k: CityMesh, w: float, h: float, cols: int, rows: int, frame: Color) -> void:
	var t := Transform3D.IDENTITY
	_glass(k, t.translated_local(Vector3(0, 0, -0.03)), w, h)
	# Curtain strips behind the mullions give life to the panes.
	for s: float in [-1.0, 1.0]:
		k.fine().trim_box(t, s * w * 0.41, 0.03, -0.035, w * 0.15, h - 0.06, 0.02, Color("fdf0d8"))
		k.trim_box(t, s * (w / 2 + 0.05), -0.02, -0.06, 0.12, h + 0.12, 0.16, frame)
	k.trim_box(t, 0, h, -0.08, w + 0.34, 0.14, 0.24, frame)
	k.trim_box(t, 0, -0.14, -0.13, w + 0.4, 0.14, 0.32, CityMesh.shade(frame, 0.2))
	_face_dim(k, t, 0, w, h * 0.55, h, -0.06, 0.0, 0.6)
	_face_dim(k, t, 0, w * 0.96, -0.85, -0.14, -0.02, 0.0, 0.5)
	k.fine().trim_box(t, 0, h - 0.07, -0.05, w, 0.07, 0.05, Color("4f4252"))
	for i in range(1, cols):
		k.fine().trim_box(t, -w / 2 + w * i / cols, 0, -0.07, 0.06, h, 0.06, frame)
	for i in range(1, rows):
		k.fine().trim_box(t, 0, h * 0.62, -0.07, w, 0.06, 0.06, frame)
