class_name CityShops
extends RefCounted
## The five named shops. Each one has a silhouette readable from across the plaza.

const INK := Color("1f2440")
const CREAM := Color("fff4dc")
const BRASS := Color("d9a854")
const WOOD := Color("7a4f38")

var _b: CityBuildings


func _init(buildings: CityBuildings) -> void:
	_b = buildings


func build(k: CityMesh, lot: CityLayout.Lot) -> void:
	match lot.kind:
		"taller": _taller(k, lot)
		"bazar": _bazar(k, lot)
		"boutique": _boutique(k, lot)
		"clinica": _clinica(k, lot)
		"ramen": _ramen(k, lot)
	if lot.floors > 1:
		_sides(k, lot)


## Side walls face alleys and the canal, so they get windows and a service box too.
func _sides(k: CityMesh, lot: CityLayout.Lot) -> void:
	for s: float in [-1.0, 1.0]:
		var side := lot.transform() * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * lot.width / 2, 0, 0))
		for z: float in [0.28, 0.7]:
			for y: float in [1.3, 4.7]:
				k.add(_b._stamp("sash", Color("34508c"), CREAM), side.translated_local(Vector3(s * lot.depth * z, y, 0)))
		_b._ac_unit(k, side.translated_local(Vector3(s * lot.depth * 0.49, 3.75, 0)))


func _board(k: CityMesh, t: Transform3D, y: float, w: float, h: float, back: Color, ink: Color, rim: Color, word: String, size: float) -> void:
	k.box(t, 0, y, -0.3, w, h, 0.2, rim)
	k.box(t, 0, y + 0.1, -0.4, w - 0.2, h - 0.2, 0.1, back)
	k.text(t.translated_local(Vector3(0, y + h / 2, -0.48)), word, size, ink, w - 0.7)


func _windows(k: CityMesh, t: Transform3D, kind: String, xs: Array[float], y: float, accent: Color, trim: Color) -> void:
	for x in xs:
		k.add(_b._stamp(kind, accent, trim), t.translated_local(Vector3(x, y, 0)))


## Workshop: white panels, indigo steel, a glazed work bay and three bells on a gantry.
func _taller(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 7.0
	var navy := Color("34508c")
	var panel := Color("fbf3e2")
	k.walls(t, 0, 0, d / 2, w, h, d, CityMesh.shade(panel, -0.2), panel)
	k.box(t, 0, 0, d / 2, w + 0.14, 0.6, d + 0.14, INK)
	for x: float in [-w / 2, -1.55, 1.55, w / 2]:
		k.box(t, x, 0, -0.05, 0.34, h, 0.4, navy)
	for i in 3:
		for x: float in [-3.3, 0.0, 3.3]:
			k.box(t, x, 3.7 + i * 1.05, -0.01, 3.0, 0.05, 0.05, CityMesh.shade(panel, -0.25))
	# Left bay: roller door half open over a bench with a robot under repair.
	k.box(t, -3.3, 0.15, 0.02, 2.9, 3.0, 0.08, Color("2f3a5c"))
	for i in 5:
		k.box(t, -3.3, 2.3 + i * 0.17, -0.1, 2.9, 0.14, 0.12, CityMesh.shade(Color("dfe6ee"), -0.1 if i % 2 else 0.0))
	k.box(t, -3.3, 0.15, -0.35, 2.3, 0.75, 0.6, Color("f28a3c"))
	k.box(t, -3.3, 0.9, -0.35, 2.5, 0.1, 0.75, Color("dfe6ee"))
	CityTech.spare(k, t.translated_local(Vector3(-3.75, 1.0, -0.4)), 3, navy, 1.3)
	CityTech.spare(k, t.translated_local(Vector3(-3.0, 1.0, -0.4)), 1, Color("e2543b"), 1.2)
	CityTech.spare(k, t.translated_local(Vector3(-2.4, 1.0, -0.4)), 0, CREAM, 1.1)
	k.add(_b._stamp("door", navy, CREAM), t.translated_local(Vector3(0, 0.02, 0)))
	_b._glass(k, t.translated_local(Vector3(3.3, 0.8, -0.06)), 2.8, 2.2)
	for i in 4:
		CityTech.spare(k, t.translated_local(Vector3(2.3 + i * 0.66, 0.85, -0.25)), i, [navy, CREAM, Color("e2543b"), Color("2f8f98")][i], 1.05)
	k.box(t, 3.3, 0.6, -0.2, 3.0, 0.18, 0.5, INK)
	_windows(k, t, "wide", [-3.3, 3.3], 4.95, navy, CREAM)
	_windows(k, t, "wide", [0.0], 4.95, navy, CREAM)
	k.box(t, 0, 3.3, -0.75, w + 0.4, 0.16, 1.5, navy)
	k.box(t, 0, 3.24, -1.48, w + 0.4, 0.28, 0.1, Color("8ff0ee"))
	_board(k, t.translated_local(Vector3(0, 0, -0.95)), 3.45, 8.2, 1.1, navy, CREAM, BRASS, "TRES CAMPANADAS", 0.66)
	k.box(t, 0, h - 0.05, d / 2, w + 0.6, 0.35, d + 0.6, navy)
	# Bell gantry: steel frame, three brass bells and their electric strikers.
	var top := t.translated_local(Vector3(0, h + 0.3, 1.3))
	for x: float in [-3.2, 3.2]:
		k.strut(top * Vector3(x, 0, -0.7), top * Vector3(x * 0.92, 2.9, 0), 0.24, 0.24, INK)
		k.strut(top * Vector3(x, 0, 0.7), top * Vector3(x * 0.92, 2.9, 0), 0.24, 0.24, INK)
	k.box(top, 0, 2.8, 0, 6.6, 0.34, 0.5, Color("e2543b"))
	for i in 3:
		var s := [0.95, 1.25, 0.95][i] as float
		var bell := top.translated_local(Vector3(-1.95 + i * 1.95, 2.75 - 1.3 * s, 0))
		k.cylinder(bell, 0.72 * s, 0.6 * s, 0.3 * s, 14, CityMesh.shade(BRASS, -0.1), false, BRASS)
		k.cylinder(bell.translated_local(Vector3(0, 0.3 * s, 0)), 0.6 * s, 0.38 * s, 0.75 * s, 14, BRASS, true, CityMesh.shade(BRASS, 0.35))
		k.box(bell, 0, 1.0 * s, 0, 0.14, 0.35 * s, 0.14, INK)
		k.ball(bell.translated_local(Vector3(0, -0.04, 0)), Vector3.ONE * 0.17, 14, 9, INK)
		k.box(bell, 0.85 * s, 0.3, 0, 0.34, 0.24, 0.24, Color("dfe6ee"))
	CityTech.solar(k, t * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-1.6, h + 0.95, 6.3)), 5.0, 3.2)
	CityTech.repair_arm(k, t.translated_local(Vector3(3.6, h + 0.3, 3.6)), Vector3(0.4, 1.9, -2.6), Color("f28a3c"), 1.1)
	k.wind_key(t.translated_local(Vector3(w / 2 - 0.9, h + 0.3, 7.5)), 2.6, BRASS)


## Parts bazaar: turquoise metal front with a half gear sun rising over it.
func _bazar(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 7.2
	var teal := Color("3fa9ad")
	k.walls(t, 0, 0, d / 2, w, h, d, CityMesh.shade(teal, -0.25), teal)
	k.box(t, 0, 0, d / 2, w + 0.14, 0.5, d + 0.14, Color("4a4f6a"))
	for i in int(w / 0.5):
		k.box(t, -w / 2 + 0.25 + i * 0.5, 4.9, -0.03, 0.14, 2.2, 0.1, CityMesh.shade(teal, 0.22))
	k.box(t, 0, h - 0.1, d / 2, w + 0.4, 0.35, d + 0.4, CREAM)
	k.gear(t.translated_local(Vector3(0, h + 0.2, 0.1)), 3.6, 9, 0.6, Color("f2724f"), Color("ffd27a"), 0.0, PI)
	k.gear(t.translated_local(Vector3(0, h + 0.2, 0.0)), 1.45, 7, 0.75, Color("ffc95c"), CREAM, 0.0, PI)
	k.gear(t.translated_local(Vector3(4.0, h + 1.2, 0.4)), 1.15, 8, 0.4, Color("34508c"), Color("8fb4e0"))
	k.box(t, 4.0, h, 0.6, 0.25, 1.2, 0.25, INK)
	_board(k, t, 3.55, w - 0.6, 1.3, Color("ffd766"), INK, CREAM, "BAZAR ENGRANAJE", 0.72)
	# Open front: deep shelves full of colourful part crates.
	k.box(t, 0, 0.1, -0.02, w - 0.8, 3.3, 0.12, Color("3a3f63"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for side: float in [-1.0, 1.0]:
		for row in 3:
			k.box(t, side * 3.35, 0.35 + row * 0.95, -0.35, 3.4, 0.08, 0.7, Color("c99a63"))
			for i in 6:
				var c := CityBuildings.ACCENTS[rng.randi() % 7].lerp(Color.WHITE, 0.15)
				var x := side * 3.35 - 1.4 + i * 0.56
				if row < 2:
					CityTech.spare(k, t.translated_local(Vector3(x, 0.43 + row * 0.95, -0.45)), (i + row) % 4, c, 1.15)
				elif (i + row) % 3 == 0:
					k.gear(t.translated_local(Vector3(x, 0.72 + row * 0.95, -0.45)), 0.28, 6, 0.12, c, CREAM)
				elif (i + row) % 3 == 1:
					k.cylinder(t.translated_local(Vector3(x, 0.43 + row * 0.95, -0.4)), 0.17, 0.2, 0.5, 8, c)
				else:
					k.box(t, x, 0.43 + row * 0.95, -0.4, 0.42, rng.randf_range(0.3, 0.58), 0.45, c)
	_b._glass(k, t.translated_local(Vector3(0, 0.12, -0.12)), 2.2, 2.9)
	k.box(t, 0, 0.12, -0.16, 0.1, 2.9, 0.08, CREAM)
	_b.awning(k, t.translated_local(Vector3(0, 3.5, -0.2)), w - 0.4, 1.7, Color("f2724f"), CREAM)
	_windows(k, t, "wide", [-3.4, 0.0, 3.4], 5.3, teal, CREAM)
	k.cylinder(t.translated_local(Vector3(-w / 2 + 0.9, h, 1.6)), 0.35, 0.35, 1.8, 8, Color("8f97ad"))
	k.cylinder(t.translated_local(Vector3(-w / 2 + 0.9, h + 1.8, 1.6)), 0.6, 0.1, 0.4, 8, INK)


## Boutique: rose plaster, arched displays and a giant threaded needle.
func _boutique(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 7.0
	var rose := Color("f3aeb0")
	var plum := Color("7d3f6d")
	k.walls(t, 0, 0, d / 2, w, h, d, CityMesh.shade(rose, -0.2), rose)
	k.box(t, 0, 0, d / 2, w + 0.14, 0.6, d + 0.14, CREAM)
	k.box(t, 0, 3.55, d / 2, w + 0.3, 0.22, d + 0.3, CREAM)
	k.box(t, 0, h - 0.1, d / 2, w + 0.6, 0.35, d + 0.6, CREAM)
	for i in 14:
		k.box(t, -w / 2 + 0.35 + i * (w - 0.7) / 13.0, h - 0.4, -0.18, 0.3, 0.3, 0.3, CREAM)
	for x: float in [-3.2, 3.2]:
		_arch_window(k, t.translated_local(Vector3(x, 0.6, -0.06)), 2.5, 2.7, CREAM)
		# Display busts wearing the season's coats.
		for n in 2:
			var c: Color = [Color("34508c"), Color("f2b33d"), Color("2f9fa8"), Color("e2543b")][n + (2 if x > 0 else 0)]
			var bust := t.translated_local(Vector3(x - 0.55 + n * 1.1, 0.75, -0.3))
			k.cylinder(bust, 0.05, 0.05, 0.6, 6, INK)
			k.cylinder(bust.translated_local(Vector3(0, 0.5, 0)), 0.34, 0.2, 0.75, 8, c)
			k.ball(bust.translated_local(Vector3(0, 1.38, 0)), Vector3(0.12, 0.15, 0.12), 14, 9, CREAM)
	k.add(_b._stamp("door", plum, CREAM), t.translated_local(Vector3(0, 0.02, 0)))
	_b.awning(k, t.translated_local(Vector3(0, 3.3, -0.1)), 2.4, 1.1, plum, CREAM)
	_board(k, t, 3.75, 7.6, 1.05, plum, CREAM, BRASS, "HILO & VAPOR", 0.68)
	_windows(k, t, "tall", [-3.0, 0.0, 3.0], 4.75, plum, CREAM)
	# Rooftop spool, needle and the thread that ties them together.
	var s := t.translated_local(Vector3(-1.6, h + 0.25, 1.6))
	k.cylinder(s, 1.35, 1.35, 0.3, 14, Color("d9a06a"))
	k.cylinder(s.translated_local(Vector3(0, 0.3, 0)), 1.0, 1.0, 1.9, 14, Color("2f9fa8"))
	for i in 6:
		k.cylinder(s.translated_local(Vector3(0, 0.42 + i * 0.3, 0)), 1.07, 1.07, 0.12, 14, Color("7fd0cf"), false)
	k.cylinder(s.translated_local(Vector3(0, 2.2, 0)), 1.35, 1.35, 0.3, 14, Color("e3b07a"))
	var a := t * Vector3(0.2, h + 0.3, 1.2)
	var b := t * Vector3(3.6, h + 4.4, 1.2)
	k.strut(a, a.lerp(b, 0.86), 0.2, 0.2, Color("dfe6ee"), t.basis.z)
	var side := t.basis.x.cross(Vector3.UP).cross((b - a).normalized()).normalized() * 0.16
	for q: float in [-1.0, 1.0]:
		k.strut(a.lerp(b, 0.84) + side * q, b + side * q, 0.12, 0.12, Color("dfe6ee"), t.basis.z)
	k.strut(b - side * 1.6, b + side * 1.6, 0.14, 0.14, Color("dfe6ee"), t.basis.z)
	var last := t * Vector3(-0.6, h + 1.6, 1.0)
	for i in range(1, 11):
		var u := i / 10.0
		var p := (t * Vector3(-0.6, h + 1.6, 1.0)).lerp(a.lerp(b, 0.93), u) - Vector3.UP * sin(u * PI) * 0.9
		k.strut(last, p, 0.09, 0.09, Color("2f9fa8"))
		last = p
	# Steam stack.
	k.cylinder(t.translated_local(Vector3(w / 2 - 0.8, h, 4)), 0.3, 0.3, 2.2, 8, BRASS)
	for i in 4:
		k.ball(t.translated_local(Vector3(w / 2 - 0.8 + i * 0.35, h + 2.6 + i * 0.6, 4)), Vector3.ONE * (0.4 + i * 0.16), 14, 9, Color("d5dcf0"), Color.WHITE)


func _arch_window(k: CityMesh, t: Transform3D, w: float, h: float, frame: Color) -> void:
	var r := w / 2
	_b._glass(k, t, w, h - r)
	var c := Vector3(0, h - r, 0)
	for i in 10:
		var a := PI * i / 10
		var b := PI * (i + 1) / 10
		var pa := c + Vector3(cos(a), sin(a), 0) * r
		var pb := c + Vector3(cos(b), sin(b), 0) * r
		k.tri(t * c, t * pb, t * pa, CityBuildings.GLASS_HIGH)
		k.strut(t * pa, t * pb, 0.16, 0.24, frame, t.basis.z)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * r, 0, 0, 0.18, h - r, 0.24, frame)
	k.box(t, 0, -0.1, -0.12, w + 0.4, 0.16, 0.5, frame)
	k.box(t, 0, h - r, -0.02, w, 0.08, 0.1, frame)


## Clinic: white and mint, round window, with the winding key as its emblem.
func _clinica(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 7.0
	var white := Color("f7fbf6")
	var mint := Color("6cc3ab")
	k.walls(t, 0, 0, d / 2, w, h, d, CityMesh.shade(white, -0.16), white)
	k.box(t, 0, 0, d / 2, w + 0.14, 0.9, d + 0.14, mint)
	k.box(t, 0, 3.4, d / 2, w + 0.3, 0.2, d + 0.3, mint)
	k.box(t, 0, h - 0.1, d / 2, w + 0.5, 0.4, d + 0.5, mint)
	k.box(t, 0, h + 0.3, d / 2, w + 0.1, 0.3, d + 0.1, white)
	# Glass vestibule under a rounded canopy.
	k.box(t, 0, 0.05, -0.1, 3.4, 3.0, 0.3, mint)
	for x: float in [-0.76, 0.76]:
		_b._glass(k, t.translated_local(Vector3(x, 0.15, -0.28)), 1.4, 2.7)
		k.box(t, x * 0.25, 1.0, -0.32, 0.07, 0.6, 0.07, BRASS)
	k.box(t, 0, 3.02, -0.9, 4.2, 0.2, 1.9, white)
	k.box(t, 0, 2.94, -1.82, 4.2, 0.34, 0.12, mint)
	for x: float in [-1.9, 1.9]:
		k.box(t, x, 0, -1.7, 0.14, 3.0, 0.14, white)
	_windows(k, t, "wide", [-4.0, 4.0], 1.6, mint, white)
	_board(k, t, 3.7, w - 0.8, 1.05, white, Color("1f6f66"), mint, "CLÍNICA DE CUERDA", 0.66)
	_windows(k, t, "sash", [-4.2, -2.6, 2.6, 4.2], 5.1, mint, white)
	# Round emblem breaking the roof line.
	var c := t.translated_local(Vector3(0, h + 0.75, -0.1)) * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
	k.cylinder(c, 1.95, 1.95, 0.4, 20, mint)
	k.cylinder(c.translated_local(Vector3(0, 0.1, 0)), 1.65, 1.65, 0.4, 20, Color("fffdf2"))
	k.wind_key(t.translated_local(Vector3(0, h - 0.45, -0.68)), 2.3, Color("e2543b"))
	# Twin repair arms working over an open bay beside the door.
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 4.0, 0, -0.75, 2.4, 0.16, 1.3, INK)
		k.box(t, s * 4.0, 0.16, -0.75, 2.1, 0.05, 1.05, Color("8ff0ee"))
		CityTech.spare(k, t.translated_local(Vector3(s * 4.0, 0.21, -0.75)), 2, Color("dfe6ee"), 1.3)
		CityTech.spare(k, t.translated_local(Vector3(s * 4.0, 0.95, -0.72)), 3, mint if s > 0 else Color("f28a3c"), 1.3)
		CityTech.repair_arm(k, t.translated_local(Vector3(s * 5.0, 3.6, -0.35)), Vector3(-s * 0.7, -0.9, -0.6), mint, 0.7)
	for s: float in [-1.0, 1.0]:
		CityTech.solar(k, t * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(s * 3.4, h + 1.0, 4.6)), 3.4, 2.6)


## Ramen counter: vermilion stall with a steaming bowl the size of a cart.
func _ramen(k: CityMesh, lot: CityLayout.Lot) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 4.2
	var red := Color("d94f38")
	k.walls(t, 0, 0, d / 2 + 0.6, w, h, d - 1.2, CityMesh.shade(red, -0.25), red)
	k.box(t, 0, 0, d / 2, w + 0.1, 0.25, d, Color("6b6a86"))
	for x: float in [-w / 2 + 0.15, -1.7, 1.7, w / 2 - 0.15]:
		k.box(t, x, 0, 0.1, 0.26, h, 0.26, WOOD)
	# Kitchen glimpsed behind the counter.
	k.box(t, 0, 1.0, 1.12, w - 0.8, 2.4, 0.06, Color("ffdf9c"))
	for i in 4:
		var x := -3.4 + i * 2.27
		k.box(t, x, 2.3, 0.98, 1.7, 0.85, 0.05, INK)
		k.box(t, x - 0.4, 2.45, 0.94, 0.55, 0.5, 0.03, Color("ffb14a"))
		for n in 3:
			k.box(t, x + 0.4, 2.45 + n * 0.2, 0.94, 0.6, 0.08, 0.03, Color("9ff4f0"))
	for i in 8:
		k.cylinder(t.translated_local(Vector3(-4.0 + i * 1.1, 1.2, 0.3)), 0.13, 0.24, 0.2, 8, Color("34508c") if i % 2 else CREAM)
	CityTech.repair_arm(k, t.translated_local(Vector3(-0.6, 1.15, 0.85)), Vector3(0.9, 0.6, -0.4), red, 0.5)
	k.box(t, 0, 0.1, 0.25, w - 0.7, 0.95, 0.5, WOOD)
	k.box(t, 0, 1.05, 0.05, w - 0.5, 0.12, 0.95, Color("e0a868"))
	for i in 6:
		var stool := t.translated_local(Vector3(-3.6 + i * 1.44, 0, -0.95))
		k.cylinder(stool, 0.09, 0.09, 0.6, 6, INK)
		k.cylinder(stool.translated_local(Vector3(0, 0.6, 0)), 0.26, 0.26, 0.13, 10, red)
	_b.awning(k, t.translated_local(Vector3(0, 3.55, -0.05)), w - 0.3, 1.3, red, CREAM)
	_board(k, t.translated_local(Vector3(0, 0, -0.35)), 3.6, w - 0.8, 1.15, CREAM, red, WOOD, "RAMEN HAMADA", 0.76)
	for i in 5:
		var row := t * Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 4.75 + i * 0.27, 0.2 + i * 1.45))
		k.beam(row, Vector3(w + 1.2, 0.16, 1.6), CityMesh.shade(Color("3b4270"), 0.08 if i % 2 else -0.05))
	var bowl := t.translated_local(Vector3(0, 5.3, 2.6))
	k.cylinder(bowl, 0.9, 0.9, 0.35, 16, CREAM)
	k.cylinder(bowl.translated_local(Vector3(0, 0.35, 0)), 1.0, 2.5, 1.5, 16, Color("e2543b"), false, Color("f58f6c"))
	k.cylinder(bowl.translated_local(Vector3(0, 1.85, 0)), 2.6, 2.6, 0.22, 16, CREAM)
	k.cylinder(bowl.translated_local(Vector3(0, 2.0, 0)), 2.3, 2.3, 0.12, 16, Color("e8a24a"))
	for i in 9:
		var a := i * 0.7
		k.ball(bowl.translated_local(Vector3(cos(a) * 1.0, 2.1, sin(a) * 1.0)), Vector3(0.75, 0.22, 0.3), 14, 9, Color("ffe29a"))
	for s: float in [-1.0, 1.0]:
		k.ball(bowl.translated_local(Vector3(s * 1.0, 2.2, -1.1)), Vector3(0.5, 0.26, 0.4), 14, 9, Color.WHITE)
		k.ball(bowl.translated_local(Vector3(s * 1.0, 2.36, -1.16)), Vector3(0.26, 0.18, 0.22), 14, 9, Color("ffb02e"))
	k.box(bowl, 0.1, 2.0, 1.0, 1.3, 1.1, 0.1, Color("2f5a4a"))
	k.strut(bowl * Vector3(-0.4, 2.0, 0), bowl * Vector3(2.9, 4.3, 0.6), 0.16, 0.16, WOOD)
	k.strut(bowl * Vector3(-0.2, 2.0, 0.5), bowl * Vector3(3.2, 4.0, 1.0), 0.16, 0.16, WOOD)
	for i in 5:
		k.ball(bowl.translated_local(Vector3(-0.9 + sin(i * 1.7) * 0.5, 2.9 + i * 0.75, 0.3)), Vector3.ONE * (0.32 + i * 0.13), 14, 9, Color("d5dcf0"), Color.WHITE)
