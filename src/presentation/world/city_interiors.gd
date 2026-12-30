class_name CityInteriors
extends RefCounted
## The room behind a store whose front stands open. Nobody walks in, so it is three metres of floor, walls,
## shelves and a counter, stocked after the trade on the board and seen from the street.
## Lot frame: the front at z = 0, the room towards +Z.

const DEPTH := 2.9
const FLOOR := 0.16
const CEILING := 2.84
## Where the wall over the opening starts, behind the head beam.
const HEAD := 2.8
## Top of the worktop and of the two shelves over it.
const ROWS: Array[float] = [1.01, 1.46, 1.88]
## The centre is the heaviest view of the town: stores there open onto a sparser room.
const CENTRE := Rect2(13.5, 6.5, 53, 67)
const FAMILY := {
	"PARTS": "tech", "MOTORS": "tech", "DRONES": "tech", "CIRCUITS": "tech", "WELDING": "tech", "BATTERIES": "tech",
	"FABRICS": "cloth", "PAPER": "paper", "BOOKS": "paper", "CLOCKS": "clocks", "OPTICS": "optics", "RADIO": "radio",
	"FLOWERS": "flowers", "TEA": "tea", "FRUIT": "fruit", "BREAD": "bread", "SWEETS": "sweets", "ICE": "ice",
	"COFFEE": "coffee", "BIKES": "bikes"}
## Wall, dado, floor and joinery of a room, and how the floor is laid: 0 boards, 1 tiles, 2 screed.
const LOOKS := {
	"tech": [Color("dfe3e4"), Color("77899a"), Color("9b9ea3"), Color("767c86"), 2],
	"cloth": [Color("f6ead2"), Color("c79a8c"), Color("b98a5e"), Color("8a5a3c"), 0],
	"paper": [Color("f0e8d4"), Color("8fa08a"), Color("a97c50"), Color("7a5136"), 0],
	"clocks": [Color("ece1c8"), Color("6c5a4e"), Color("a97c50"), Color("6a4632"), 0],
	"optics": [Color("e8f0f1"), Color("7fa0b4"), Color("dfe5e8"), Color("93a9b8"), 1],
	"radio": [Color("f3e6c8"), Color("d39a44"), Color("b98a5e"), Color("8a5a3c"), 0],
	"flowers": [Color("f5f1e4"), Color("a6cda7"), Color("ddd8ca"), Color("b98a5e"), 1],
	"tea": [Color("f0e3c4"), Color("5c7a5c"), Color("9a6f4a"), Color("6a4632"), 0],
	"fruit": [Color("f8eed4"), Color("eaa844"), Color("e6decd"), Color("bd8a58"), 1],
	"bread": [Color("f6e8ca"), Color("cf9462"), Color("ead9bc"), Color("bd8a58"), 1],
	"sweets": [Color("fdecee"), Color("f4b6c2"), Color("f6f0e8"), Color("f1e6d6"), 1],
	"ice": [Color("ecf7f8"), Color("9fdcdc"), Color("f2f6f6"), Color("e9eef0"), 1],
	"coffee": [Color("eedfc4"), Color("66483e"), Color("9a6f4a"), Color("6a4632"), 0],
	"bikes": [Color("e9e9e3"), Color("477a99"), Color("a3a6a8"), Color("767c86"), 2],
	"goods": [Color("f0e8d4"), Color("9a8f86"), Color("a97c50"), Color("7a5136"), 0]}
const STEEL := Color("a9b4c2")
const INK := Color("3b313d")
const CREAM := Color("fdf3dc")
const KRAFT := Color("c9a877")
const BRASS := Color("e3c274")
const GLOW := Color("ffe9b8")


## 0 for a glazed front, 1 for an open one, 2 for an open one onto a sparse room. Dice of the lot's own decide,
## so a store stays as it is for as long as its plot does.
static func opens(lot: CityLayout.Lot) -> int:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([CityLayout.SEED + 198, lot.front])
	if dice.randf() >= 0.36:
		return 0
	return 2 if CENTRE.has_point(lot.front) else 1


## Frame of an open front `inner` wide: posts between the three bays, a head beam with the shutters rolled up
## under it, a sill wall with a board under the two bays that keep their display, and the leaves of the door
## folded back into the room.
static func front(k: CityMesh, t: Transform3D, inner: float, door: int, frame: Color, trim: Color) -> void:
	var f := k.fine()
	var pane := inner / 3.0
	for j in 4:
		var edge := 0.0 if j in [1, 2] else (0.01 if j == 3 else -0.01)
		k.box(t, -inner / 2 + pane * j + edge, 0.1, 0.03, 0.16 if edge == 0.0 else 0.18, 2.4, 0.2, frame)
	k.box(t, 0, 2.5, 0.03, inner + 0.2, 0.35, 0.2, frame)
	for i in 3:
		var x := -inner / 2 + pane * (i + 0.5)
		k.box(t, x, 2.3, 0.0, pane - 0.2, 0.2, 0.2, Color("8f99a6"))
		f.trim_box(t, x, 2.23, -0.06, pane - 0.24, 0.07, 0.06, Color("5c6672"))
		for n in 3:
			_mark(f, t, x, 2.335 + n * 0.055, -0.103, pane - 0.24, 0.012, Color("5c6672"))
		_mark(f, t, x, 2.19, -0.092, 0.16, 0.04, BRASS)
		if i == door:
			k.faced_box(t, x, 0.1, 0.03, pane - 0.16, 0.07, 0.2, Color("b9b6b1"), CityMesh.STONE)
			_mark(f, t, x, 0.172, -0.068, pane - 0.2, -0.03, BRASS)
		else:
			k.box(t, x, 0.1, 0.03, pane - 0.16, 0.62, 0.2, frame)
			k.box(t, x, 0.72, 0.12, pane - 0.16, 0.05, 0.46, Color("b98a5e"))
	var mid := -inner / 2 + pane * (door + 0.5)
	var leaf := minf(pane / 2 - 0.14, 1.15)
	for s: float in [-1.0, 1.0]:
		var hinge := t * Transform3D(Basis(Vector3.UP, -PI / 2 - s * 0.14), Vector3(mid + s * (pane / 2 - 0.11), FLOOR, 0.15))
		for x: float in [0.04, leaf - 0.04]:
			k.box(hinge, x, 0, 0, 0.08, 2.2, 0.05, trim)
		k.box(hinge, leaf / 2, 0, 0, leaf - 0.16, 0.24, 0.05, trim)
		k.box(hinge, leaf / 2, 2.1, 0, leaf - 0.16, 0.1, 0.05, trim)
		f.box(hinge, leaf / 2, 1.02, 0, leaf - 0.16, 0.05, 0.04, trim)
		for way: float in [-1.0, 1.0]:
			var a := Vector3(leaf / 2 + way * (leaf / 2 - 0.08), 0.24, 0)
			var b := Vector3(leaf / 2 - way * (leaf / 2 - 0.08), 0.24, 0)
			k.glass(hinge * a, hinge * b, hinge * (b + Vector3(0, 1.86, 0)), hinge * (a + Vector3(0, 1.86, 0)))
			f.box(hinge, leaf - 0.14, 1.0, way * 0.045, 0.04, 0.3, 0.03, BRASS)


## Everything behind the front: the shell, two lamps, the wall of shelves with its stock, the counter and what
## hangs on the wall behind it. `inner` is the clear width and `door` the bay left open to the floor; `sparse` halves
## the stock.
static func room(k: CityMesh, t: Transform3D, inner: float, door: int, word: String, accent: Color, sparse: bool) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([CityLayout.SEED + 61, t.origin, word])
	var family: String = FAMILY.get(word, "goods")
	var look: Array = LOOKS[family]
	var wall: Color = look[0]
	var dado: Color = look[1]
	var timber: Color = look[3]
	var a := inner / 2
	var f := k.fine()
	_shell(k, t, a, wall, dado, look[2], look[4], sparse)
	# The counter stands clear of the door.
	var side := 1.0 if door == 0 else (-1.0 if door == 2 else (1.0 if dice.randf() < 0.5 else -1.0))
	var pane := inner / 3.0
	var mid := -a + pane * (door + 0.5)
	_mark(f, t, mid, FLOOR + 0.006, 0.25, pane * 0.62, -0.7, CityMesh.shade(accent, -0.35))
	_mark(f, t, mid, FLOOR + 0.008, 0.31, pane * 0.62 - 0.12, -0.58, CityMesh.shade(accent, -0.18))
	for x: float in [-a * 0.45, a * 0.45]:
		_lamp(k, t.translated_local(Vector3(x, 0, 1.25)), accent)
	_counter(k, t.translated_local(Vector3(side * (a - 1.0), FLOOR, 1.5)), word, accent, timber, family, sparse)
	_art(k, t * Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(side * (a - 0.012), 0, 1.5)), family, word, accent, dice)
	# The wall of shelves: a cupboard under a worktop and two boards over it, in bays between uprights.
	var u := inner - 0.24
	var bays := maxi(2, roundi(u / 1.3))
	var bay := u / bays
	var hung := family == "bikes"
	k.box(t, 0, FLOOR, DEPTH - 0.24, u, 0.8, 0.46, CityMesh.shade(timber, -0.12))
	k.box(t, 0, FLOOR + 0.8, DEPTH - 0.26, u + 0.04, 0.05, 0.52, CityMesh.shade(timber, 0.22))
	k.dim(t * Vector3(a, FLOOR, DEPTH - 0.5), t * Vector3(-a, FLOOR, DEPTH - 0.5), t * Vector3(-a, FLOOR, DEPTH - 0.95), t * Vector3(a, FLOOR, DEPTH - 0.95), 0.6, 0.0)
	for n in bays:
		var x := -u / 2 + bay * (n + 0.5)
		# Doors of the cupboard, or the small drawers of a tea merchant.
		if family == "tea":
			for q in 6:
				var dx := x + (q % 3 - 1) * bay * 0.31
				var dy := FLOOR + 0.1 + (q / 3) * 0.36
				_mark(f, t, dx, dy, DEPTH - 0.474, bay * 0.27, 0.3, CityMesh.shade(timber, 0.12))
				_mark(f, t, dx, dy + 0.17, DEPTH - 0.477, 0.1, 0.06, CREAM)
				_mark(f, t, dx, dy + 0.07, DEPTH - 0.477, 0.04, 0.04, BRASS)
		else:
			for s: float in [-1.0, 1.0]:
				_mark(f, t, x + s * bay * 0.235, FLOOR + 0.08, DEPTH - 0.474, bay * 0.43, 0.66, CityMesh.shade(timber, 0.06))
				_mark(f, t, x + s * 0.06, FLOOR + 0.5, DEPTH - 0.477, 0.03, 0.12, BRASS)
	if not hung:
		for n in bays + 1:
			k.box(t, -u / 2 + bay * n, ROWS[0], DEPTH - 0.16, 0.05, 1.25, 0.3, timber)
		for y: float in [ROWS[1] - 0.04, ROWS[2] - 0.04, 2.26]:
			k.box(t, 0, y, DEPTH - 0.16, u, 0.04, 0.28, CityMesh.shade(timber, 0.1))
			k.dim(t * Vector3(u / 2, y - 0.22, DEPTH - 0.012), t * Vector3(-u / 2, y - 0.22, DEPTH - 0.012), t * Vector3(-u / 2, y, DEPTH - 0.012), t * Vector3(u / 2, y, DEPTH - 0.012), 0.0, 0.6)
	else:
		_bikes(k, t, u, accent, dice, sparse)
	for n in bays:
		var x := -u / 2 + bay * (n + 0.5)
		for row in 1 if hung else 3:
			var at := t.translated_local(Vector3(x, ROWS[row], DEPTH - (0.3 if row == 0 else 0.17)))
			if sparse and row > 0:
				_flat_stock(f, at, bay - 0.16, family, word, dice)
			else:
				_stock(f, at, bay - 0.16, row, n, family, word, dice, sparse)
	_floor_stock(k, t, a, side, family, word, dice, sparse)


## Floor, three walls with a dado and the ceiling, `a` to either side of the middle. Painted shade deepens the corners.
static func _shell(k: CityMesh, t: Transform3D, a: float, wall: Color, dado: Color, ground: Color, laid: int, sparse: bool) -> void:
	var z0 := 0.13
	if laid == 0:
		k.kind = CityMesh.WOOD
	k.quad(t * Vector3(a, FLOOR, -0.07), t * Vector3(-a, FLOOR, -0.07), t * Vector3(-a, FLOOR, DEPTH), t * Vector3(a, FLOOR, DEPTH), ground)
	k.kind = CityMesh.PAINT
	var f := k.fine()
	if laid == 0:
		for n in 5:
			_mark(f, t, 0, FLOOR + 0.004, 0.5 + n * 0.5, a * 2, -0.02, CityMesh.shade(ground, -0.3))
	elif laid == 1 and not sparse:
		var n := maxi(2, int(a * 2 / 0.6))
		var tile := a * 2 / n
		for i in n:
			for j in 5:
				if (i + j) % 2 == 0:
					_mark(f, t, -a + tile * (i + 0.5), FLOOR + 0.004, 0.13 + (j + 1) * 0.554, tile, -0.554, CityMesh.shade(ground, -0.16))
	else:
		_mark(f, t, 0, FLOOR + 0.004, 0.42, a * 2, -0.07, Color("e6b93d") if laid == 2 else CityMesh.shade(ground, -0.2))
	var low := CityMesh.shade(wall, -0.08)
	_panel(k, t, Vector3(a, FLOOR, DEPTH), Vector3(-a, FLOOR, DEPTH), CEILING - FLOOR, low, wall)
	for s: float in [-1.0, 1.0]:
		var from := Vector3(s * a, FLOOR, DEPTH if s < 0.0 else z0)
		var to := Vector3(s * a, FLOOR, z0 if s < 0.0 else DEPTH)
		_panel(k, t, from, to, 0.9, CityMesh.shade(dado, -0.1), dado)
		_panel(k, t, from + Vector3(0, 0.9, 0), to + Vector3(0, 0.9, 0), CEILING - FLOOR - 0.9, wall, wall)
		k.box(t, s * (a - 0.015), FLOOR + 0.9, (z0 + DEPTH) / 2, 0.03, 0.05, DEPTH - z0, CityMesh.shade(dado, -0.25))
		# Corners gather shade, and so does the wall under the ceiling.
		k.dim(t * Vector3(s * (a - 0.012), FLOOR, DEPTH), t * Vector3(s * (a - 0.012), FLOOR, DEPTH - 0.7), t * Vector3(s * (a - 0.012), CEILING, DEPTH - 0.7), t * Vector3(s * (a - 0.012), CEILING, DEPTH), 0.55, 0.0)
		k.dim(t * Vector3(s * (a - 0.012), 2.3, z0), t * Vector3(s * (a - 0.012), 2.3, DEPTH), t * Vector3(s * (a - 0.012), CEILING, DEPTH), t * Vector3(s * (a - 0.012), CEILING, z0), 0.0, 0.6)
	k.dim(t * Vector3(a, 2.3, DEPTH - 0.012), t * Vector3(-a, 2.3, DEPTH - 0.012), t * Vector3(-a, CEILING, DEPTH - 0.012), t * Vector3(a, CEILING, DEPTH - 0.012), 0.0, 0.6)
	k.quad(t * Vector3(-a, CEILING, z0), t * Vector3(a, CEILING, z0), t * Vector3(a, CEILING, DEPTH), t * Vector3(-a, CEILING, DEPTH), CityMesh.shade(wall, -0.12))


## Upright face from `a` to `b` on the ground line, looking to the left of that walk.
static func _panel(k: CityMesh, t: Transform3D, a: Vector3, b: Vector3, h: float, low: Color, high: Color) -> void:
	var up := Vector3(0, h, 0)
	k.quad2(t * a, t * b, t * (b + up), t * (a + up), low, high)


## Flat print towards -Z, standing on `y`; with a negative height it lies on the floor instead and runs back
## from `z` by that much.
static func _mark(k: CityMesh, t: Transform3D, x: float, y: float, z: float, w: float, h: float, col: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	if h > 0.0:
		CityProps._plate(k, t, x, y, z, w, h, col)
	else:
		k.quad(t * Vector3(x + w / 2, y, z), t * Vector3(x - w / 2, y, z), t * Vector3(x - w / 2, y, z - h), t * Vector3(x + w / 2, y, z - h), col)
	k.kind = was


## Enamel shade on a cord, low enough to show under the awning, with its bulb alight.
static func _lamp(k: CityMesh, t: Transform3D, col: Color) -> void:
	var f := k.fine()
	f.box(t, 0, 2.2, 0, 0.02, CEILING - 2.2, 0.02, INK)
	k.cylinder(t.translated_local(Vector3(0, 2.06, 0)), 0.22, 0.05, 0.15, 7, CityMesh.shade(col, -0.1), true, col)
	k.under(t.translated_local(Vector3(0, 2.06, 0)), 0.22, CityMesh.shade(col, -0.1), 7)
	f.kind = CityMesh.NEON
	f.cylinder(t.translated_local(Vector3(0, 2.02, 0)), 0.1, 0.19, 0.04, 7, GLOW, false)
	f.under(t.translated_local(Vector3(0, 2.02, 0)), 0.1, GLOW, 7)
	f.bead(t * Vector3(0, 2.03, 0), 0.07, GLOW, true)
	f.kind = CityMesh.PAINT


## Counter with a panelled front that carries the mark of the house, a till and something of the trade on top.
static func _counter(k: CityMesh, t: Transform3D, word: String, accent: Color, timber: Color, family: String, sparse: bool) -> void:
	var f := k.fine()
	var quiet := Color.from_hsv(accent.h, accent.s * 0.6, accent.v * 0.8)
	k.box(t, 0, 0, 0, 1.5, 0.9, 0.55, CityMesh.shade(timber, -0.05))
	k.box(t, 0, 0.9, -0.02, 1.62, 0.05, 0.66, CityMesh.shade(timber, 0.25))
	_mark(f, t, 0, 0.1, -0.279, 1.34, 0.7, quiet)
	_mark(f, t, 0, 0.13, -0.282, 1.28, 0.02, CREAM)
	_mark(f, t, 0, 0.75, -0.282, 1.28, 0.02, CREAM)
	CityArena._crest(f, t.translated_local(Vector3(0, 0.45, -0.283)), 0.15, hash(word) % 4, CREAM)
	k.dim(t * Vector3(0.9, 0.002, -0.28), t * Vector3(-0.9, 0.002, -0.28), t * Vector3(-0.9, 0.002, -0.75), t * Vector3(0.9, 0.002, -0.75), 0.6, 0.0)
	# The till: a sloped keyboard, a lit window with the sum and a drawer.
	var till := t.translated_local(Vector3(0.42, 0.95, 0.02))
	f.box(till, 0, 0, 0, 0.34, 0.14, 0.32, Color("4a4d52"))
	f.box(till, 0, 0.14, 0.07, 0.3, 0.14, 0.16, Color("5c6672"))
	_mark(f, till, 0, 0.04, -0.163, 0.28, 0.06, Color("3b3f45"))
	f.kind = CityMesh.NEON
	CityProps._plate(f, till, 0, 0.17, -0.012, 0.2, 0.07, Color("9ff4c8"))
	f.kind = CityMesh.PAINT
	var at := t.translated_local(Vector3(-0.35, 0.95, -0.02))
	match family:
		"tea":
			f.add(CityBuildings._ware("teapot", Color("3f7f96")), at)
			f.add(CityBuildings._ware("cup", CREAM), at.translated_local(Vector3(0.3, 0, -0.14)))
		"coffee":
			for n in 1 if sparse else 3:
				f.add(CityBuildings._ware("cup", [CREAM, accent.lerp(Color.WHITE, 0.3), CREAM][n]), at.translated_local(Vector3(n * 0.16 - 0.16, 0, -0.1 + 0.05 * (n % 2))))
		"ice":
			for n in 1 if sparse else 3:
				f.add(CityBuildings._ware("cone", [Color("f4a9b8"), Color("fff3d0"), Color("9fdcc0")][n]), at.translated_local(Vector3(n * 0.17 - 0.17, 0.0, -0.08)))
		"sweets", "bread":
			f.cylinder(at, 0.06, 0.03, 0.07, 7, Color("e9e4da"))
			f.add(CityBuildings._ware("cake", Color("f4c9c4") if family == "sweets" else Color("c98740")), at.translated_local(Vector3(0, 0.07, 0)))
		"fruit", "flowers":
			# Scales with a pan.
			f.box(at, 0, 0, 0, 0.26, 0.07, 0.2, Color("b0473d"))
			f.box(at, 0, 0.07, 0.04, 0.05, 0.2, 0.05, Color("b0473d"))
			f.cylinder(at.translated_local(Vector3(0, 0.27, 0.04)), 0.09, 0.09, 0.02, 8, CREAM)
			f.cylinder(at.translated_local(Vector3(0, 0.09, -0.03)), 0.08, 0.15, 0.05, 8, STEEL)
		_:
			# Paper, string and a parcel made up.
			f.box(at, 0, 0, 0, 0.3, 0.12, 0.22, KRAFT)
			_mark(f, at, 0, 0.122, -0.012, 0.3, -0.024, Color("b0473d"))
			_mark(f, at, 0, 0.03, -0.113, 0.02, 0.09, Color("b0473d"))
			f.cylinder(at.translated_local(Vector3(0.28, 0, 0)), 0.05, 0.05, 0.1, 6, Color("b0473d"), true, CREAM)


## What hangs on the wall behind the counter, at the origin of `t` and looking into the room.
static func _art(k: CityMesh, t: Transform3D, family: String, word: String, accent: Color, dice: RandomNumberGenerator) -> void:
	var f := k.fine()
	match family:
		"clocks":
			for n in 3:
				_dial(f, t.translated_local(Vector3((n - 1) * 0.62, 1.55 + (n % 2) * 0.32, 0)), 0.2 - 0.04 * (n % 2), [Color("b0793f"), Color("2f6d78"), Color("8a3f3a")][n], dice.randi() % 12)
		"optics":
			# Test card: rows of marks that shrink towards the foot.
			_mark(f, t, 0, 1.2, 0, 0.62, 0.95, Color("fdfaf0"))
			_mark(f, t, 0, 1.2, -0.004, 0.62, 0.03, INK)
			_mark(f, t, 0, 2.12, -0.004, 0.62, 0.03, INK)
			for row in 5:
				var size := 0.13 - row * 0.022
				var n := 2 + row
				for i in n:
					_mark(f, t, (i - (n - 1) * 0.5) * (0.5 / n), 1.94 - row * 0.165 - size * 0.5, -0.004, size * (0.5 if (i + row) % 2 else 0.8), size * 0.8, INK)
		"cloth":
			f.box(t, 0, 2.08, -0.08, 1.5, 0.035, 0.035, BRASS)
			for n in 4:
				var c: Color = CityBuildings.ACCENTS[dice.randi() % CityBuildings.ACCENTS.size()].lerp(Color.WHITE, 0.2)
				var long := dice.randf_range(0.8, 1.15)
				_mark(f, t, (n - 1.5) * 0.36, 2.08 - long, -0.1, 0.3, long, c)
				CityBuildings._print_cloth(f, t.translated_local(Vector3((n - 1.5) * 0.36, 2.12 - long, -0.104)), 0.28, long - 0.1, n % 3, c)
		"bikes":
			for n in 2:
				var hub := t.translated_local(Vector3((n - 0.5) * 0.8, 1.6 + n * 0.12, -0.02))
				CityProps._ring(f, hub, 0.33, 0.045, 0.0, 12, INK)
				CityProps._ring(f, hub, 0.05, 0.05, 0.0, 6, STEEL)
				for q in 6:
					var out := Vector3(cos(q * PI / 3), sin(q * PI / 3), 0)
					f.strut(hub * (out * 0.05), hub * (out * 0.29), 0.008, 0.008, STEEL, t.basis.z)
		"tech":
			# Pegboard with the outline of every tool painted behind it.
			_mark(f, t, 0, 1.2, 0, 1.4, 0.9, Color("c7b08a"))
			for n in 5:
				var x := (n - 2) * 0.26
				f.box(t, x, 1.5 + (n % 2) * 0.08, -0.03, 0.05, 0.42, 0.03, [STEEL, Color("b0473d"), Color("e6b93d")][n % 3])
				f.box(t, x, 1.86 + (n % 2) * 0.08, -0.03, 0.13 if n % 2 else 0.05, 0.08, 0.03, Color("4a4d52"))
			_mark(f, t, 0, 1.28, -0.004, 1.2, 0.03, INK)
		_:
			# Slate with the prices of the day, or a framed print of the house.
			var slate := family in ["fruit", "bread", "coffee", "ice", "sweets", "tea", "flowers"]
			_mark(f, t, 0, 1.25, 0, 1.0, 0.8, Color("6a4632"))
			_mark(f, t, 0, 1.3, -0.004, 0.9, 0.7, Color("3f4a4a") if slate else CREAM)
			CityArena._crest(f, t.translated_local(Vector3(-0.28, 1.8, -0.008)), 0.09, hash(word) % 4, accent.lerp(Color.WHITE, 0.3) if slate else accent)
			for n in 4:
				_mark(f, t, -0.08 - (0.07 if n % 2 else 0.0), 1.4 + n * 0.1, -0.008, 0.5 if n % 2 else 0.64, 0.025, CREAM if slate else INK)
				_mark(f, t, 0.36, 1.4 + n * 0.1, -0.008, 0.1, 0.025, accent.lerp(Color.WHITE, 0.3) if slate else Color("b0473d"))


## Clock face on a wall: the origin of `t` is its middle.
static func _dial(f: CityMesh, t: Transform3D, r: float, rim: Color, hour: int) -> void:
	f.cylinder(t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO), r, r, 0.05, 10, rim, true, Color("fdf6e4"))
	for q in 4:
		var out := Vector3(sin(q * PI / 2), cos(q * PI / 2), 0) * r * 0.78
		_mark(f, t, out.x, out.y - r * 0.06, -0.053, r * 0.12, r * 0.12, Color("4a4d52"))
	for hand: Vector2 in [Vector2(hour * TAU / 12, 0.5), Vector2(hour * 2.7, 0.75)]:
		var tip := Vector3(sin(hand.x), cos(hand.x), 0) * r * hand.y
		var wide := Vector3(tip.y, -tip.x, 0).normalized() * r * 0.05
		f.quad(t * (wide + Vector3(0, 0, -0.055)), t * (-wide + Vector3(0, 0, -0.055)), t * (tip - wide + Vector3(0, 0, -0.055)), t * (tip + wide + Vector3(0, 0, -0.055)), INK)


## Tin, jar or can on a shelf: the half that shows, its top, a lid and a label.
static func _can(f: CityMesh, t: Transform3D, r: float, h: float, col: Color, lid: Color, label := true) -> void:
	CityProps._half_round(f, t, 0, h, r, r, col)
	CityProps._half_round(f, t, h, h * 0.14, r * 1.05, r * 0.92, lid)
	_cap(f, t, h * 1.14, r * 0.92, CityMesh.shade(lid, 0.15))
	if label:
		_mark(f, t, 0, h * 0.24, -r * 0.87 - 0.004, r * 0.86, h * 0.42, CREAM)
		_mark(f, t, 0, h * 0.4, -r * 0.87 - 0.007, r * 0.6, h * 0.08, CityMesh.shade(col, -0.4))


## Lid of a half round, seen from above.
static func _cap(f: CityMesh, t: Transform3D, y: float, r: float, col: Color) -> void:
	var p: Array[Vector3] = []
	for i in 4:
		p.append(t * (Vector3(cos(PI + i * PI / 3), 0, sin(PI + i * PI / 3)) * r + Vector3(0, y, 0)))
	f.quad(p[3], p[2], p[1], p[0], col)
	CityProps._ink_last(f, 0, 0)


## Carton with a label and a strip of tape over its lid.
static func _carton(f: CityMesh, t: Transform3D, x: float, size: Vector3, col: Color, tag: Color) -> void:
	f.trim_box(t, x, 0, 0, size.x, size.y, size.z, col)
	_mark(f, t, x, size.y * 0.3, -size.z / 2 - 0.004, size.x * 0.55, size.y * 0.4, CREAM)
	_mark(f, t, x - size.x * 0.1, size.y * 0.42, -size.z / 2 - 0.007, size.x * 0.25, size.y * 0.12, tag)
	_mark(f, t, x, size.y * 0.86, -size.z / 2 - 0.004, size.x * 0.16, size.y * 0.14, CityMesh.shade(col, 0.3))


## Places along a run `w` wide, about `step` apart, counted from its middle.
static func _spread(w: float, step: float) -> PackedFloat32Array:
	var n := maxi(1, int(w / step))
	var out := PackedFloat32Array()
	for i in n:
		out.append((i - (n - 1) * 0.5) * w / n)
	return out


static func _tone(dice: RandomNumberGenerator, light := 0.2) -> Color:
	return CityBuildings.ACCENTS[dice.randi() % CityBuildings.ACCENTS.size()].lerp(Color.WHITE, light)


## Stock of one bay of one shelf, standing on the origin of `t` with `w` of clear board; `row` 0 is the worktop.
static func _stock(f: CityMesh, t: Transform3D, w: float, row: int, bay: int, family: String, word: String, dice: RandomNumberGenerator, sparse: bool) -> void:
	var thin := 1.3 if sparse else 1.0
	match family:
		"tech":
			if row == 1 and not sparse and bay % 2 == 0:
				CityTech.spare(f, t, (bay / 2 + int(word.length())) % 4, _tone(dice), 0.95)
			elif row == 0:
				for x in _spread(w, 0.44 * thin):
					if dice.randf() < 0.3:
						f.add(CityBuildings._ware("wheel", Color("c5a25c") if dice.randf() < 0.5 else STEEL), t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x, 0.13, 0.02)))
					else:
						_carton(f, t, x, Vector3(dice.randf_range(0.26, 0.36), dice.randf_range(0.18, 0.34), 0.26), KRAFT if dice.randf() < 0.6 else _tone(dice, 0.35), Color("b0473d"))
			else:
				for x in _spread(w, 0.27 * thin):
					if word == "CIRCUITS" and row == 1:
						f.trim_box(t, x, 0.02, 0, 0.2, 0.24, 0.02, Color("2f7a5c"))
						_mark(f, t, x + 0.03, 0.1, -0.014, 0.07, 0.07, Color("2f2730"))
						_mark(f, t, x - 0.06, 0.06, -0.014, 0.025, 0.14, BRASS)
					else:
						_can(f, t.translated_local(Vector3(x, 0, 0)), 0.07, dice.randf_range(0.16, 0.26), _tone(dice), Color("4a4d52"))
		"cloth":
			if row == 0 or (sparse and row == 2):
				for x in _spread(w, 0.52 * thin):
					for n in dice.randi_range(2, 5 if row == 0 else 3):
						var c := _tone(dice)
						f.trim_box(t, x, n * 0.055, 0, 0.42, 0.05, 0.3, c)
						_mark(f, t, x, n * 0.055 + 0.02, -0.154, 0.42, 0.012, CityMesh.shade(c, -0.3))
			else:
				for x in _spread(w, 0.23 * thin):
					var c := _tone(dice)
					f.cylinder(t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x, 0.1, 0.12)), 0.095, 0.095, 0.26, 6, CityMesh.shade(c, -0.18), true, c)
					_mark(f, t, x, 0.065, -0.143, 0.07, 0.07, CREAM)
					_mark(f, t, x, 0.082, -0.146, 0.036, 0.036, Color("5a4038"))
		"paper":
			if row == 0:
				for x in _spread(w, 0.5 * thin):
					for n in dice.randi_range(2, 5):
						var c: Color = _tone(dice, 0.55) if word == "PAPER" else _tone(dice)
						f.trim_box(t, x + dice.randf_range(-0.02, 0.02), n * 0.062, 0, 0.34, 0.058, 0.26, c)
						_mark(f, t, x, n * 0.062 + 0.012, -0.134, 0.3, 0.012, CREAM)
			else:
				var x := -w / 2
				var stop := w / 2 - (w * 0.35 if sparse else 0.0)
				while x < stop - 0.14:
					var thick := dice.randf_range(0.07, 0.13)
					var tall := dice.randf_range(0.24, 0.35)
					var c := _tone(dice)
					f.trim_box(t, x + thick / 2, 0, 0, thick * 0.92, tall, 0.2, c)
					_mark(f, t, x + thick / 2, tall * 0.7, -0.104, thick * 0.8, tall * 0.1, CREAM)
					_mark(f, t, x + thick / 2, tall * 0.12, -0.104, thick * 0.8, tall * 0.03, CityMesh.shade(c, -0.45))
					x += thick + 0.006
				if sparse:
					_carton(f, t, w * 0.32, Vector3(0.3, 0.2, 0.22), KRAFT, Color("34508c"))
		"clocks":
			for x in _spread(w, (0.62 if row == 0 else 0.46) * thin):
				var big := 1.3 if row == 0 else 1.0
				var wood: Color = [Color("8a5a3c"), Color("5e4638"), Color("b0793f")][dice.randi() % 3]
				f.trim_box(t, x, 0, 0, 0.24 * big, 0.3 * big, 0.14, wood)
				f.trim_box(t, x, 0.3 * big, 0, 0.28 * big, 0.03, 0.16, CityMesh.shade(wood, -0.25))
				_dial(f, t.translated_local(Vector3(x, 0.17 * big, -0.07)), 0.085 * big, BRASS, dice.randi() % 12)
		"optics":
			if row == 0:
				for x in _spread(w, 0.55 * thin):
					_carton(f, t, x, Vector3(0.3, 0.09, 0.2), [Color("34508c"), Color("3b313d"), Color("8a3f3a")][dice.randi() % 3], BRASS)
					f.trim_box(t, x, 0.09, 0, 0.3, 0.02, 0.2, CREAM)
			else:
				for x in _spread(w, 0.36 * thin):
					var c := _tone(dice, 0.0)
					f.trim_box(t, x, 0, 0, 0.05, 0.12, 0.05, Color("dfe6ee"))
					for s: float in [-1.0, 1.0]:
						_lens(f, t.translated_local(Vector3(x + s * 0.085, 0.17, -0.03)), 0.075, c)
					_mark(f, t, x, 0.175, -0.03, 0.05, 0.02, c)
		"radio":
			for x in _spread(w, (0.72 if row == 0 else 0.5) * thin):
				var size := Vector3(0.52, 0.34, 0.22) if row == 0 else Vector3(0.36, 0.24, 0.18)
				var c := _tone(dice)
				f.trim_box(t, x, 0, 0, size.x, size.y, size.z, c)
				_mark(f, t, x + size.x * 0.16, size.y * 0.18, -size.z / 2 - 0.004, size.x * 0.5, size.y * 0.62, CREAM)
				for q in 3:
					_mark(f, t, x + size.x * 0.16, size.y * (0.28 + q * 0.17), -size.z / 2 - 0.007, size.x * 0.42, size.y * 0.06, Color("4a4d52"))
				_lens(f, t.translated_local(Vector3(x - size.x * 0.3, size.y * 0.62, -size.z / 2 - 0.004)), size.y * 0.16, BRASS)
				_mark(f, t, x - size.x * 0.3, size.y * 0.16, -size.z / 2 - 0.004, size.x * 0.2, size.y * 0.16, Color("4a4d52"))
				if row > 0 and dice.randf() < 0.5:
					_mark(f, t, x + size.x * 0.38, size.y, 0, 0.012, 0.16, STEEL)
		"flowers":
			for x in _spread(w, (0.5 if row else 0.42) * thin):
				var pot := t.translated_local(Vector3(x, 0, 0))
				var c: Color = [Color("c9694a"), Color("3f7f96"), Color("e8dcc4"), Color("a9b4c2")][dice.randi() % 4]
				var tall := 0.26 if row == 0 else 0.16
				CityProps._half_round(f, pot, 0, tall, 0.085, 0.12, c)
				_cap(f, pot, tall - 0.01, 0.11, Color("5a4038"))
				CityBuildings.greens(f, pot.translated_local(Vector3(0, tall - 0.02, -0.02)), 0.27 if row == 0 else 0.2, 4 if sparse else 7, dice.randi() % (5 if row else 4))
		"tea":
			for x in _spread(w, (0.5 if row == 0 else 0.3) * thin):
				var c: Color = [Color("2f6d58"), Color("8a3f3a"), Color("34508c"), Color("3b313d"), Color("c98a2e")][dice.randi() % 5]
				if row == 0:
					_can(f, t.translated_local(Vector3(x, 0, 0)), 0.14, 0.3, c, BRASS)
				else:
					_can(f, t.translated_local(Vector3(x, 0, 0)), 0.095, 0.22, c, CityMesh.shade(c, -0.3))
		"fruit":
			if row == 0:
				# Slanted tray heaped with one crop.
				var tray := t * Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0, 0.14, 0.02))
				f.beam(tray, Vector3(w, 0.04, 0.5), Color("bd8a58"))
				f.beam(tray.translated_local(Vector3(0, 0.04, -0.24)), Vector3(w, 0.07, 0.03), Color("93633f"))
				var crop := (bay + dice.randi() % 2) % 5
				for z: float in [-0.13] if sparse else [-0.13, 0.1]:
					for x in _spread(w - 0.1, 0.21 * thin):
						f.add(CityBuildings._fruit(crop, dice.randi() % 3), tray * Transform3D(Basis(Vector3.UP, dice.randf() * 2.0).scaled(Vector3.ONE * 0.088), Vector3(x + (0.05 if z > 0.0 else 0.0), 0.02, z)))
				_mark(f, tray, w * 0.3, 0.045, -0.257, 0.16, 0.1, CREAM)
				_mark(f, tray, w * 0.3, 0.085, -0.26, 0.1, 0.02, Color("c9402f"))
			else:
				for x in _spread(w, 0.3 * thin):
					_can(f, t.translated_local(Vector3(x, 0, 0)), 0.075, 0.17, CityBuildings.CROPS[dice.randi() % 5].lerp(Color("7a3b2a"), 0.25), BRASS)
		"bread":
			for x in _spread(w, (0.5 if row == 0 else 0.4) * thin):
				var crust := Color("c98740") if dice.randf() < 0.5 else Color("dda35c")
				if row == 0:
					f.trim_box(t, x, 0, 0, 0.36, 0.2, 0.26, Color("c9a877"))
					for n in 4:
						f.beam(t * Transform3D(Basis(Vector3.BACK, (n - 1.5) * 0.1) * Basis(Vector3.RIGHT, -0.15), Vector3(x + (n - 1.5) * 0.075, 0.36, 0.03)), Vector3(0.07, 0.56, 0.07), crust if n % 2 else Color("d99a55"))
				else:
					f.ball(t.translated_local(Vector3(x, 0.08, -0.02)), Vector3(0.15, 0.085, 0.11), 6, 3, CityMesh.shade(crust, -0.2), crust)
					_mark(f, t, x, 0.09, -0.125, 0.12, 0.015, Color("f6dcae"))
		"sweets", "ice", "coffee":
			if family == "coffee" and row == 0 and bay < 2:
				if bay == 0:
					_machine(f, t)
				else:
					# Grinder: a hopper of beans over the mill.
					f.trim_box(t, 0, 0, 0, 0.2, 0.26, 0.22, Color("4a4d52"))
					CityProps._half_round(f, t, 0.26, 0.2, 0.05, 0.13, Color("a9c4c9"))
					_cap(f, t, 0.46, 0.13, Color("5a4038"))
					for x: float in [-w * 0.34, w * 0.34]:
						f.add(CityBuildings._ware("cup", CREAM), t.translated_local(Vector3(x, 0, 0)))
			elif row == 0 and family != "coffee":
				for x in _spread(w, 0.62 * thin):
					if family == "ice":
						# Wafer cones stacked point up, and a tub of scoops.
						for n in 3:
							CityProps._half_round(f, t.translated_local(Vector3(x - 0.14, n * 0.07, 0)), 0, 0.2, 0.07, 0.01, Color("d9a45c") if n % 2 else Color("c98f48"))
						_can(f, t.translated_local(Vector3(x + 0.12, 0, 0)), 0.12, 0.16, CREAM, [Color("f4a9b8"), Color("9fdcc0"), Color("7a4f38")][dice.randi() % 3], false)
					elif sparse and bay % 2 == 1:
						_can(f, t.translated_local(Vector3(x, 0, 0)), 0.11, 0.26, _tone(dice).lerp(Color.WHITE, 0.2), BRASS)
					else:
						f.cylinder(t.translated_local(Vector3(x, 0, 0)), 0.06, 0.03, 0.07, 7, Color("e9e4da"))
						f.add(CityBuildings._ware("cake", [Color("f4c9c4"), Color("6a4638"), Color("fdf3dc")][dice.randi() % 3]), t.translated_local(Vector3(x, 0.07, 0)))
			else:
				for x in _spread(w, 0.28 * thin):
					var c := _tone(dice)
					if family == "coffee":
						# Bags of beans with a folded top.
						f.trim_box(t, x, 0, 0, 0.18, 0.24, 0.1, Color("7a4f38") if dice.randf() < 0.5 else KRAFT)
						f.trim_box(t, x, 0.24, 0, 0.19, 0.035, 0.03, c)
						_mark(f, t, x, 0.07, -0.054, 0.12, 0.1, CREAM)
						_mark(f, t, x, 0.1, -0.057, 0.08, 0.02, c)
					else:
						_can(f, t.translated_local(Vector3(x, 0, 0)), 0.085, 0.2, c.lerp(Color.WHITE, 0.2), BRASS)
		"bikes":
			for x in _spread(w, 0.5 * thin):
				if dice.randf() < 0.55:
					f.add(CityBuildings._ware("helmet", _tone(dice, 0.05)), t.translated_local(Vector3(x, 0, 0)))
				else:
					_carton(f, t, x, Vector3(0.3, 0.2, 0.24), KRAFT, Color("34508c"))
		_:
			for x in _spread(w, 0.44 * thin):
				_carton(f, t, x, Vector3(dice.randf_range(0.26, 0.36), dice.randf_range(0.18, 0.32), 0.24), KRAFT if dice.randf() < 0.5 else _tone(dice, 0.35), Color("b0473d"))


## Stock of an upper shelf drawn flat: one inked card to a tin, a spine or a set, for rooms that have to be cheap.
static func _flat_stock(f: CityMesh, t: Transform3D, w: float, family: String, word: String, dice: RandomNumberGenerator) -> void:
	match family:
		"paper":
			var x := -w / 2
			while x < w / 2 - 0.12:
				var thick := dice.randf_range(0.08, 0.14)
				var tall := dice.randf_range(0.24, 0.34)
				CityProps._plate(f, t, x + thick / 2, 0, -0.1, thick, tall, _tone(dice, 0.55 if word == "PAPER" else 0.2))
				x += thick
		"cloth":
			for x in _spread(w, 0.24):
				var c := _tone(dice)
				CityProps._plate(f, t, x, 0, -0.14, 0.19, 0.19, c)
				_mark(f, t, x, 0.06, -0.144, 0.07, 0.07, CREAM)
		"clocks":
			for x in _spread(w, 0.44):
				CityProps._plate(f, t, x, 0, -0.07, 0.24, 0.3, [Color("8a5a3c"), Color("5e4638"), Color("b0793f")][dice.randi() % 3])
				_mark(f, t, x, 0.09, -0.074, 0.16, 0.16, Color("fdf6e4"))
				_mark(f, t, x + 0.01, 0.16, -0.078, 0.02, 0.07, INK)
		"optics":
			for x in _spread(w, 0.4):
				var c := _tone(dice, 0.0)
				CityProps._plate(f, t, x, 0.11, -0.03, 0.32, 0.12, c)
				for s: float in [-1.0, 1.0]:
					_mark(f, t, x + s * 0.085, 0.13, -0.034, 0.11, 0.08, Color("cfe6ee"))
		"radio":
			for x in _spread(w, 0.52):
				CityProps._plate(f, t, x, 0, -0.09, 0.36, 0.24, _tone(dice))
				_mark(f, t, x + 0.06, 0.04, -0.094, 0.18, 0.15, CREAM)
				_mark(f, t, x - 0.11, 0.13, -0.094, 0.06, 0.06, BRASS)
		"flowers":
			for x in _spread(w, 0.8):
				CityProps._plate(f, t, x, 0, -0.1, 0.2, 0.15, [Color("c9694a"), Color("3f7f96"), Color("e8dcc4"), Color("a9b4c2")][dice.randi() % 4])
				CityBuildings.greens(f, t.translated_local(Vector3(x, 0.13, -0.02)), 0.22, 3, dice.randi() % 5)
		"bread":
			for x in _spread(w, 0.42):
				var crust := Color("c98740") if dice.randf() < 0.5 else Color("dda35c")
				CityProps._plate(f, t, x, 0, -0.12, 0.3, 0.15, crust)
				_mark(f, t, x, 0.08, -0.124, 0.2, 0.02, Color("f6dcae"))
		_:
			var dark := family in ["tea", "coffee"]
			for x in _spread(w, 0.26):
				var c: Color = [Color("2f6d58"), Color("8a3f3a"), Color("34508c"), Color("3b313d"), Color("c98a2e")][dice.randi() % 5] if dark else _tone(dice)
				var tall := dice.randf_range(0.17, 0.25)
				CityProps._plate(f, t, x, 0, -0.08, 0.15, tall, c)
				_mark(f, t, x, tall * 0.3, -0.084, 0.1, tall * 0.36, CREAM)


## Lens or knob: a six-sided disc towards -Z with a darker rim behind it.
static func _lens(f: CityMesh, t: Transform3D, r: float, col: Color) -> void:
	var was := f.kind
	f.kind = CityMesh.PLAIN
	for ring: Array in [[r, col, 0.0], [r * 0.72, Color("cfe6ee"), -0.003]]:
		var p: Array[Vector3] = []
		for i in 6:
			p.append(t * (Vector3(cos(i * PI / 3), sin(i * PI / 3), 0) * float(ring[0]) + Vector3(0, 0, ring[2])))
		f.quad(p[0], p[1], p[2], p[3], ring[1])
		f.quad(p[3], p[4], p[5], p[0], ring[1])
	f.kind = was


## Coffee machine on the worktop: a boiler in a case, two groups with their handles, cups warming on top.
static func _machine(f: CityMesh, t: Transform3D) -> void:
	f.trim_box(t, 0, 0.05, 0, 0.74, 0.4, 0.36, Color("c9ced2"))
	f.trim_box(t, 0, 0, -0.02, 0.7, 0.05, 0.4, Color("4a4d52"))
	f.trim_box(t, 0, 0.45, 0, 0.78, 0.03, 0.4, Color("8a3f3a"))
	_mark(f, t, 0, 0.3, -0.184, 0.66, 0.1, Color("8a3f3a"))
	for s: float in [-1.0, 1.0]:
		CityProps._half_round(f, t.translated_local(Vector3(s * 0.18, 0, -0.2)), 0.18, 0.07, 0.05, 0.05, Color("4a4d52"))
		f.trim_box(t, s * 0.18 + 0.08, 0.17, -0.24, 0.14, 0.03, 0.03, INK)
		f.add(CityBuildings._ware("cup", CREAM), t.translated_local(Vector3(s * 0.18, 0.05, -0.2)))
	f.kind = CityMesh.NEON
	CityProps._plate(f, t, 0, 0.33, -0.187, 0.2, 0.04, Color("9ff4c8"))
	f.kind = CityMesh.PAINT
	for n in 4:
		CityProps._half_round(f, t.translated_local(Vector3((n - 1.5) * 0.15, 0.48, 0)), 0, 0.07, 0.04, 0.055, CREAM)


## Bicycles hung on the wall over the worktop, with spare wheels between them.
static func _bikes(k: CityMesh, t: Transform3D, u: float, accent: Color, dice: RandomNumberGenerator, sparse: bool) -> void:
	var f := k.fine()
	var n := 1 if sparse else maxi(1, int(u / 2.6))
	k.box(t, 0, 2.2, DEPTH - 0.06, u, 0.06, 0.1, Color("767c86"))
	for i in n:
		var x := (i - (n - 1) * 0.5) * u / n
		var at := t.translated_local(Vector3(x, 1.22, DEPTH - 0.14))
		CityBuildings._cycle(f, at, 1.5, _tone(dice, 0.05) if i else accent)
		for s: float in [-1.0, 1.0]:
			f.box(at, s * 0.435, 0.6, 0.06, 0.03, 0.4, 0.03, Color("767c86"))
		if i < n - 1 or n == 1:
			var hub := t.translated_local(Vector3(x + (u / n) * 0.5 if n > 1 else u * 0.36, 1.72, DEPTH - 0.03))
			CityProps._ring(f, hub, 0.33, 0.045, 0.0, 12, INK)
			CityProps._ring(f, hub, 0.05, 0.05, 0.0, 6, STEEL)


## What stands on the floor against the side wall away from the counter.
static func _floor_stock(k: CityMesh, t: Transform3D, a: float, side: float, family: String, word: String, dice: RandomNumberGenerator, sparse: bool) -> void:
	var f := k.fine()
	var x := -side * (a - 0.4)
	var at := t.translated_local(Vector3(x, FLOOR, 1.9))
	match family:
		"tech":
			if word == "WELDING":
				# Gas bottles chained to the wall.
				for n in 2:
					var bottle := at.translated_local(Vector3(0, 0, -n * 0.34))
					var c: Color = [Color("3f7f96"), Color("b0473d")][n]
					f.cylinder(bottle, 0.13, 0.13, 1.1, 8, CityMesh.shade(c, -0.15), false, c)
					f.cylinder(bottle.translated_local(Vector3(0, 1.1, 0)), 0.13, 0.05, 0.14, 8, c, false)
					f.cylinder(bottle.translated_local(Vector3(0, 1.24, 0)), 0.045, 0.045, 0.1, 6, BRASS)
				f.box(at, 0, 0.8, -0.17, 0.34, 0.03, 0.7, Color("4a4d52"))
			elif word == "DRONES" and not sparse:
				_drone(f, t.translated_local(Vector3(x * 0.4, 1.95, 1.3)), dice)
			else:
				f.box(at, 0, 0, -0.1, 0.5, 0.42, 0.5, KRAFT)
				f.box(at, 0.03, 0.42, -0.12, 0.42, 0.3, 0.4, CityMesh.shade(KRAFT, -0.12))
				_mark(f, at, 0, 0.14, -0.354, 0.26, 0.16, CREAM)
		"cloth", "paper":
			# Rolls standing in a bin.
			f.box(at, 0, 0, 0, 0.46, 0.4, 0.46, Color("8a5a3c"))
			for n in 4:
				var c := _tone(dice, 0.3 if family == "cloth" else 0.6)
				f.cylinder(at * Transform3D(Basis(Vector3.BACK, (n - 1.5) * 0.09), Vector3((n % 2 - 0.5) * 0.18, 0.2, (n / 2 - 0.5) * 0.18)), 0.07, 0.07, 0.75 + 0.1 * (n % 3), 6, CityMesh.shade(c, -0.15), true, c)
		"clocks":
			# Long-case clock: hood, face, and a pendulum behind the glass of the trunk.
			var wood := Color("6a4632")
			k.box(at, 0, 0, 0.3, 0.44, 0.34, 0.3, wood)
			k.box(at, 0, 0.34, 0.3, 0.34, 1.05, 0.24, CityMesh.shade(wood, 0.08))
			k.box(at, 0, 1.39, 0.3, 0.46, 0.5, 0.3, wood)
			_mark(f, at, 0, 0.44, 0.176, 0.2, 0.85, Color("2f2730"))
			_mark(f, at, 0.02, 0.6, 0.172, 0.014, 0.62, BRASS)
			_lens(f, at.translated_local(Vector3(0.02, 0.58, 0.17)), 0.06, BRASS)
			_dial(f, at.translated_local(Vector3(0, 1.64, 0.15)), 0.17, BRASS, dice.randi() % 12)
		"flowers", "fruit", "bread":
			for n in 1 if sparse else 3:
				var tub := at.translated_local(Vector3(0, 0, 0.3 - n * 0.48))
				if family == "flowers":
					f.cylinder(tub, 0.15, 0.2, 0.42, 7, Color("a9b4c2"), false, Color("c5ced6"))
					CityBuildings.greens(f, tub.translated_local(Vector3(0, 0.4, 0)), 0.42, 4 if sparse else 9, (n + dice.randi() % 2) % 4)
				else:
					# Sacks with the neck rolled down.
					f.ball(tub.translated_local(Vector3(0, 0.24, 0)), Vector3(0.22, 0.26, 0.2), 7, 4, CityMesh.shade(KRAFT, -0.15), KRAFT)
					f.cylinder(tub.translated_local(Vector3(0, 0.44, 0)), 0.17, 0.19, 0.06, 7, CityMesh.shade(KRAFT, 0.15), true, Color("e8d6ae") if family == "bread" else CityBuildings.CROPS[(n + 1) % 5])
		"bikes":
			# Track pump and a stack of tyres.
			for n in 4:
				f.cylinder(at.translated_local(Vector3(0, n * 0.09, 0)), 0.3, 0.3, 0.085, 10, INK, true, Color("4a4d52"))
			f.cylinder(at.translated_local(Vector3(0, 0, -0.55)), 0.035, 0.035, 0.6, 6, Color("b0473d"))
			f.box(at, 0, 0.6, -0.55, 0.22, 0.03, 0.03, INK)
			f.box(at, 0, 0, -0.55, 0.24, 0.02, 0.08, INK)
		_:
			f.box(at, 0, 0, -0.1, 0.5, 0.4, 0.46, KRAFT)
			_mark(f, at, 0, 0.12, -0.334, 0.26, 0.16, CREAM)
			f.box(at, 0.04, 0.4, -0.1, 0.4, 0.26, 0.36, CityMesh.shade(KRAFT, -0.12))


## Courier drone hung from the ceiling on show: body, four arms, rotor guards and a parcel hook.
static func _drone(f: CityMesh, t: Transform3D, dice: RandomNumberGenerator) -> void:
	var c := _tone(dice, 0.05)
	f.box(t, 0, 0.17, 0, 0.012, CEILING - 1.95 - 0.17, 0.012, INK)
	f.box(t, 0, 0, 0, 0.34, 0.12, 0.26, c)
	f.box(t, 0, 0.12, 0, 0.2, 0.05, 0.16, CREAM)
	_mark(f, t, 0, 0.04, -0.134, 0.12, 0.05, Color("2f2730"))
	for i in 4:
		var out := Vector3(0.36 if i % 2 else -0.36, 0.07, 0.24 if i < 2 else -0.24)
		f.strut(t * Vector3(0, 0.07, 0), t * out, 0.035, 0.03, INK)
		f.cylinder(t.translated_local(out + Vector3(0, 0.0, 0)), 0.15, 0.15, 0.025, 8, STEEL, true, Color("dfe6ee"))
	f.box(t, 0, -0.1, 0, 0.03, 0.1, 0.03, INK)
	f.box(t, 0, -0.26, 0, 0.2, 0.16, 0.2, KRAFT)
