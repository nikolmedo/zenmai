class_name CityBuildings
extends RefCounted
## Generates every ordinary building from its lot. Lot frame: facade at z = 0,
## street towards -Z, body towards +Z.

const GROUND_H := 3.5
const FLOOR_H := 3.05
const WALLS: Array[Color] = [
	Color("f6ead2"), Color("f4d7ae"), Color("efc49a"), Color("dcebe4"), Color("a9d3cf"), Color("f3b59c"),
	Color("c9d8ee"), Color("fff7ea"), Color("e9b3ac"), Color("9ec0d2"), Color("f7de9b"), Color("c7d9a8")]
const ROOFS: Array[Color] = [
	Color("34508c"), Color("3d6f98"), Color("c9603f"), Color("4d6782"), Color("2f8086"), Color("8a4a3f"), Color("6b5b8c")]
const TRIMS: Array[Color] = [Color("6b4a38"), Color("fbf5e6"), Color("34508c"), Color("35655f"), Color("4a3b44")]
const ACCENTS: Array[Color] = [Color("e2543b"), Color("2f9fa8"), Color("f2b33d"), Color("34508c"), Color("6fae58"), Color("f58f6c"), Color("b8568a")]
const SIGNS: Array[String] = ["PAN", "FLORES", "LIBROS", "TÉ", "PIEZAS", "HIELO", "RADIO", "TELAS", "DULCES", "DRONES", "FRUTA",
	"CIRCUITOS", "PAPEL", "ÓPTICA", "CAFÉ", "RELOJES", "BATERÍAS", "BICIS", "MOTORES", "SOLDADURA"]
const GLASS_LOW := Color("2c6d92")
const GLASS_HIGH := Color("a8e0ee")

var _stamps := {}


func build(k: CityMesh, lot: CityLayout.Lot) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([CityLayout.SEED, lot.front, lot.width])
	if lot.kind == "galpon":
		_warehouse(k, lot, rng)
		return
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := GROUND_H + (lot.floors - 1) * FLOOR_H
	var style := rng.randi() % 4
	var wall := WALLS[rng.randi() % WALLS.size()]
	if style == 2:
		wall = [Color("c9745a"), Color("b8634f"), Color("d58f6a"), Color("a86a5c")][rng.randi() % 4]
	var trim := TRIMS[rng.randi() % TRIMS.size()]
	if style == 0:
		trim = Color("4b5674")
	var accent := ACCENTS[rng.randi() % ACCENTS.size()]
	var roof := ROOFS[rng.randi() % ROOFS.size()]

	body(k, t, w, d, h, wall, trim, style, lot.floors)
	var shop := lot.kind == "tienda"
	if shop:
		storefront(k, t, w, accent, trim, SIGNS[rng.randi() % SIGNS.size()], rng)
	else:
		_home_front(k, t, w, trim, accent, rng)
	_openings(k, t, w, d, lot.floors, trim, accent, style, rng)
	if lot.floors >= 4 or rng.randf() < 0.55:
		_flat_roof(k, t, w, d, h, wall, trim, accent, rng)
	else:
		gable_roof(k, t, w, d, h, 2.0, 0.45, roof, wall, trim)
		if rng.randf() < 0.6:
			for s: float in [-1.0, 1.0]:
				var grade := atan2(2.0, d / 2)
				CityTech.solar(k, t * Transform3D(Basis(Vector3.RIGHT, s * grade), Vector3(0, h + 1.32, d / 2 + s * d * 0.23)), w * 0.6, d * 0.32)
	if shop and lot.floors > 1:
		_blade_sign(k, t, w * (0.5 if rng.randf() < 0.5 else -0.5), accent, SIGNS[rng.randi() % SIGNS.size()], rng)


func body(k: CityMesh, t: Transform3D, w: float, d: float, h: float, wall: Color, trim: Color, style: int, floors: int) -> void:
	k.walls(t, 0, 0, d / 2, w, h, d, CityMesh.shade(wall, -0.22), wall)
	k.box(t, 0, 0, d / 2, w + 0.12, 0.55, d + 0.12, Color("8f8fa6") if style != 0 else Color("5b6480"))
	for f in range(1, floors):
		var y := GROUND_H + (f - 1) * FLOOR_H - 0.12
		k.box(t, 0, y, d / 2, w + 0.16, 0.2, d + 0.16, trim if style != 3 else CityMesh.shade(wall, 0.35))
	for x: float in [-w / 2, w / 2]:
		k.box(t, x, 0, 0.0, 0.24, h, 0.24, trim)
		k.box(t, x, 0, d, 0.24, h, 0.24, trim)
	if style == 0:
		# Modern cladding: a steel wainscot and a vertical light line.
		k.box(t, 0, 0.5, d / 2, w + 0.08, 1.3, d - 0.1, Color("66718c"))
		k.box(t, -w / 2 + 0.55, 0.6, -0.03, 0.12, h - 1.0, 0.08, Color("8ff0ee"))
	elif style == 2:
		# Staggered lighter bricks hint at the masonry without a texture.
		var rng := RandomNumberGenerator.new()
		rng.seed = int(w * 100 + h * 10)
		for i in int(w * h * 0.28):
			var side := i % 3
			var c := CityMesh.shade(wall, rng.randf_range(-0.16, 0.2))
			var y := snappedf(rng.randf_range(0.7, h - 0.3), 0.2)
			if side == 0:
				var x := rng.randf_range(-w / 2 + 0.5, w / 2 - 0.5)
				k.quad(t * Vector3(x + 0.21, y, -0.015), t * Vector3(x - 0.21, y, -0.015), t * Vector3(x - 0.21, y + 0.16, -0.015), t * Vector3(x + 0.21, y + 0.16, -0.015), c)
			else:
				var q := 1.0 if side == 1 else -1.0
				var x := q * (w / 2 + 0.015)
				var z := rng.randf_range(0.5, d - 0.5)
				k.quad(t * Vector3(x, y, z + q * 0.21), t * Vector3(x, y, z - q * 0.21), t * Vector3(x, y + 0.16, z - q * 0.21), t * Vector3(x, y + 0.16, z + q * 0.21), c)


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


func _openings(k: CityMesh, t: Transform3D, w: float, d: float, floors: int, trim: Color, accent: Color, style: int, rng: RandomNumberGenerator) -> void:
	var bays := maxi(2, int(w / 2.3))
	var step := (w - 0.8) / bays
	var kinds: Array[String] = ["sash", "shutter", "wide", "lattice"]
	for f in range(1, floors):
		var y := GROUND_H + (f - 1) * FLOOR_H
		var kind := kinds[(rng.randi() + style) % 4]
		var balcony := rng.randf() < 0.42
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
	k.box(t, pipe, 0.1, -0.09, 0.11, GROUND_H + (floors - 1) * FLOOR_H, 0.11, Color("7f8aa3"))
	if floors > 1 and rng.randf() < 0.4:
		_ac_unit(k, t.translated_local(Vector3(-pipe * 0.86, GROUND_H - 0.02, 0)))


func _balcony(k: CityMesh, t: Transform3D, w: float, trim: Color, accent: Color, rng: RandomNumberGenerator) -> void:
	k.box(t, 0, 0, -0.55, w, 0.16, 1.1, CityMesh.shade(trim, 0.15))
	k.box(t, 0, 1.02, -1.05, w, 0.08, 0.1, trim)
	k.box(t, 0, 0.22, -1.05, w, 0.05, 0.05, trim)
	var solid := rng.randf() < 0.3
	if solid:
		k.box(t, 0, 0.2, -1.05, w, 0.75, 0.05, accent.lerp(Color.WHITE, 0.25))
	else:
		var n := int(w / 0.34)
		for i in n + 1:
			k.box(t, -w / 2 + w * i / n, 0.16, -1.05, 0.045, 0.88, 0.045, trim)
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
	for i in 6:
		var x := -0.5 + i * 0.2
		k.box(t, x, 0.2, rng.randf_range(-0.08, 0.06), 0.22, rng.randf_range(0.14, 0.28), 0.24, Color("5fa552") if i % 2 else Color("83c25f"))
		k.box(t, x + 0.04, 0.38, rng.randf_range(-0.14, 0.0), 0.12, 0.1, 0.12, ACCENTS[(i + rng.randi() % 2) * 3 % ACCENTS.size()])


func _pot(k: CityMesh, t: Transform3D, s: float, rng: RandomNumberGenerator) -> void:
	k.box(t, 0, 0, 0, 0.3 * s, 0.3 * s, 0.3 * s, [Color("c9694a"), Color("3f7f96"), Color("e8dcc4")][rng.randi() % 3])
	for i in 3:
		k.beam(t * Transform3D(Basis.from_euler(Vector3(i * 0.7, i * 1.3, 0.4)), Vector3((i - 1) * 0.1 * s, (0.46 + i * 0.1) * s, 0)), Vector3.ONE * 0.36 * s, Color("5fa552").lerp(Color("9ad06a"), i * 0.4))


func _ac_unit(k: CityMesh, t: Transform3D) -> void:
	k.box(t, 0, 0, -0.26, 0.86, 0.6, 0.36, Color("e6eaec"))
	k.box(t, -0.14, 0.07, -0.45, 0.46, 0.46, 0.02, Color("5c6b80"))
	k.box(t, -0.14, 0.27, -0.465, 0.46, 0.05, 0.02, Color("c5ced6"))
	k.box(t, 0, -0.08, -0.22, 0.7, 0.08, 0.4, Color("6d7688"))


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
			k.box(t, x, 0.12, -0.1, pane - 0.1, 0.6, 0.1, accent.lerp(trim, 0.35))
			# Goods on display just behind the glass line.
			for n in 4:
				var c := ACCENTS[rng.randi() % ACCENTS.size()].lerp(Color.WHITE, 0.2)
				if word in ["PIEZAS", "MOTORES", "DRONES", "CIRCUITOS", "SOLDADURA", "BATERÍAS"]:
					CityTech.spare(k, t.translated_local(Vector3(x - pane * 0.33 + n * pane * 0.22, 0.76, -0.22)), (n + i) % 4, c, 1.1)
					continue
				k.box(t, x - pane * 0.33 + n * pane * 0.22, 0.78, -0.12, pane * 0.17, rng.randf_range(0.2, 0.55), 0.08, c)
	awning(k, t.translated_local(Vector3(0, 2.95, -0.05)), w - 0.3, 1.35, accent, Color("fff8e8"))
	var board := accent if rng.randf() < 0.5 else Color("fdf3dc")
	k.box(t, 0, 3.02, -0.12, w - 0.5, 0.78, 0.18, trim)
	k.box(t, 0, 3.1, -0.2, w - 0.7, 0.62, 0.08, board)
	k.text(t.translated_local(Vector3(0, 3.41, -0.27)), word, 0.42, Color("fff8e8") if board == accent else Color("1f2440"), w - 1.1)
	if rng.randf() < 0.6:
		for i in 3:
			var x := -w / 2 + 0.7 + i * 0.62
			k.box(t, x, 0, -0.75, 0.56, 0.42, 0.5, Color("a8764c"))
			for n in 5:
				k.box(t, x - 0.18 + (n % 3) * 0.18, 0.4, -0.85 + int(n / 3) * 0.2, 0.15, 0.13, 0.15, ACCENTS[(i * 2 + rng.randi() % 2) % ACCENTS.size()])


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


func _blade_sign(k: CityMesh, t: Transform3D, x: float, col: Color, word: String, rng: RandomNumberGenerator) -> void:
	var y := GROUND_H + 0.7
	var inset := x - signf(x) * 0.3
	var letters := word
	while letters.length() > 6:
		letters = SIGNS[rng.randi() % SIGNS.size()]
	var h := letters.length() * 0.44 + 0.3
	var side := t.translated_local(Vector3(inset, y, -0.62))
	k.box(side, 0, 0, 0, 0.16, h, 0.62, Color("fff6e2"))
	k.box(side, 0, -0.06, 0, 0.2, 0.08, 0.7, col)
	k.box(side, 0, h, 0, 0.2, 0.08, 0.7, col)
	k.box(side, 0, h * 0.75, 0.42, 0.06, 0.06, 0.4, Color("4a4f6a"))
	k.box(side, 0, h * 0.2, 0.42, 0.06, 0.06, 0.4, Color("4a4f6a"))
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
	k.box(t, 0, y - 0.05, d / 2, w, 0.1, d, Color("a9a7bd"))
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
		k.box(t, tx + (0.65 if a % 2 else -0.65), y, d * 0.65 + (0.65 if a < 2 else -0.65), 0.12, 1.3, 0.12, Color("5a5f78"))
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
	k.box(t, side * w * 0.4, y, 0.8, 0.06, 3.2, 0.06, Color("4a4f6a"))
	for i in 3:
		k.box(t, side * w * 0.4, y + 2.3 + i * 0.35, 0.8, 1.1 - i * 0.25, 0.04, 0.04, Color("4a4f6a"))


func _warehouse(k: CityMesh, lot: CityLayout.Lot, rng: RandomNumberGenerator) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 6.2
	var wall: Color = [Color("b8634f"), Color("5d8fa3"), Color("d9b98a"), Color("7a9b86"), Color("c9745a")][rng.randi() % 5]
	var trim := Color("fbf1da")
	k.walls(t, 0, 0, d / 2, w, h, d, CityMesh.shade(wall, -0.25), wall)
	k.box(t, 0, 0, d / 2, w + 0.14, 0.7, d + 0.14, Color("7f8098"))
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
	k.box(t, 0, 4.15, -0.35, 5.4, 0.14, 0.2, Color("4a4f6a"))
	k.box(t, 0, 4.55, -0.16, 2.2, 1.1, 0.12, trim)
	k.text(t.translated_local(Vector3(0, 5.1, -0.25)), "Nº %d" % (lot.id % 90 + 1), 0.7, Color("1f2440"))
	for s: float in [-1.0, 1.0]:
		k.add(_stamp("wide", wall, trim), t.translated_local(Vector3(s * (w / 2 - 1.6), 3.3, 0)))
		for z: float in [d * 0.3, d * 0.7]:
			k.add(_stamp("wide", wall, trim), t * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * w / 2, 3.4, z)))
	gable_roof(k, t, w, d, h, 2.6, 0.6, [Color("4d6782"), Color("8a4a3f"), Color("3d6f98")][rng.randi() % 3], wall, trim)
	k.box(t, w * 0.25, h + 1.6, d * 0.5, 1.2, 2.2, 1.2, trim)
	k.box(t, w * 0.25, h + 3.8, d * 0.5, 1.5, 0.2, 1.5, Color("4a4f6a"))


func _glass(k: CityMesh, t: Transform3D, w: float, h: float) -> void:
	var a := w / 2
	k.quad2(t * Vector3(a, 0, 0), t * Vector3(-a, 0, 0), t * Vector3(-a, h, 0), t * Vector3(a, h, 0), GLASS_LOW, GLASS_HIGH)
	# Diagonal glint, the usual cel shorthand for glass.
	var z := -0.012
	k.quad(t * Vector3(a * 0.5, 0.02, z), t * Vector3(a * 0.05, 0.02, z), t * Vector3(-a * 0.75, h - 0.02, z), t * Vector3(-a * 0.3, h - 0.02, z), Color("8fd0e6"))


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
					k.trim_box(t, s * 0.8, 0.14 + i * 0.26, -0.13, 0.4, 0.07, 0.04, CityMesh.shade(accent, -0.2))
		"lattice":
			_window(k, 1.6, 1.35, 1, 1, frame)
			for i in 5:
				k.trim_box(t, 0, 0.82 + i * 0.11, -0.13, 1.5, 0.05, 0.12, Color("dfe6ee"))
			k.trim_box(t, 0, 1.38, -0.2, 1.7, 0.08, 0.3, accent)
		"tall":
			_window(k, 1.35, 2.15, 2, 2, frame)
		"door":
			k.trim_box(t, 0, 0, -0.04, 1.4, 2.4, 0.14, frame)
			k.trim_box(t, 0, 0, -0.1, 1.12, 2.24, 0.1, accent)
			_glass(k, t.translated_local(Vector3(0, 1.25, -0.16)), 0.72, 0.75)
			k.trim_box(t, 0, 0.25, -0.16, 0.72, 0.75, 0.04, CityMesh.shade(accent, -0.18))
			k.trim_box(t, 0.44, 1.05, -0.19, 0.08, 0.2, 0.08, Color("e3c274"))
			k.trim_box(t, 0, -0.06, -0.4, 1.7, 0.12, 0.8, Color("b4b3c6"))
			k.trim_box(t, 0, 0.06, -0.55, 1.0, 0.03, 0.5, Color("b8674a"))
	_stamps[key] = k
	return k


func _window(k: CityMesh, w: float, h: float, cols: int, rows: int, frame: Color) -> void:
	var t := Transform3D.IDENTITY
	_glass(k, t.translated_local(Vector3(0, 0, -0.03)), w, h)
	# Curtain strips behind the mullions give life to the panes.
	for s: float in [-1.0, 1.0]:
		k.trim_box(t, s * w * 0.41, 0.03, -0.035, w * 0.15, h - 0.06, 0.02, Color("fdf0d8"))
		k.trim_box(t, s * (w / 2 + 0.05), -0.02, -0.06, 0.12, h + 0.12, 0.16, frame)
	k.trim_box(t, 0, h, -0.08, w + 0.34, 0.14, 0.24, frame)
	k.trim_box(t, 0, -0.14, -0.13, w + 0.4, 0.14, 0.32, CityMesh.shade(frame, 0.2))
	k.trim_box(t, 0, h - 0.07, -0.05, w, 0.07, 0.05, Color("3b4a72"))
	for i in range(1, cols):
		k.trim_box(t, -w / 2 + w * i / cols, 0, -0.07, 0.06, h, 0.06, frame)
	for i in range(1, rows):
		k.trim_box(t, 0, h * 0.62, -0.07, w, 0.06, 0.06, frame)
