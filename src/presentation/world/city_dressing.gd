class_name CityDressing
extends RefCounted
## Decides where props, trees and wires go. Keeps points and walks clear.

const INK := Color("2a3055")

var _layout: CityLayout
var _props: CityProps
var _city: CityBuilder
var _rng := RandomNumberGenerator.new()
var _taken: Array[Vector3] = []


func _init(layout: CityLayout, props: CityProps, city: CityBuilder) -> void:
	_layout = layout
	_props = props
	_city = city
	_rng.seed = CityLayout.SEED


func dress() -> void:
	# Entrances that must stay open: shrine stairs, stadium gate, ped bridge heads.
	for keep: Vector3 in [Vector3(20, -72, 4.5), Vector3(84, -8, 6.0), Vector3(15, 30, 2.5), Vector3(-7, 30, 2.5)]:
		_taken.append(keep)
	_plaza()
	_canal_side()
	_streets()
	_shop_fronts()
	_park()
	_quay()
	_arcades()
	_hill()
	_yards()


## True and reserved when nothing important is within `r` of `p`.
func _claim(p: Vector2, r: float, walk := 0.75) -> bool:
	if _layout.near_point(p, r + 1.7) or _layout.in_lot(p, r * 0.6):
		return false
	for t in _taken:
		if Vector2(t.x, t.y).distance_squared_to(p) < (t.z + r) * (t.z + r):
			return false
	if walk > 0.0 and _layout.near_walk(p, walk + r * 0.5):
		return false
	_taken.append(Vector3(p.x, p.y, r))
	return true


func _put(kind: String, p: Vector2, yaw: float, r: float, scale := 1.0, tint := Color.WHITE) -> bool:
	if not _claim(p, r):
		return false
	_props.put(kind, Vector3(p.x, 0.05, p.y), yaw, scale, tint)
	return true


func _tree(p: Vector2, kinds: Array[String], low := 0.85, high := 1.25, r := 1.0, y := 0.05) -> bool:
	if not _claim(p, r):
		return false
	var warm := _rng.randf()
	_props.tree(kinds[_rng.randi() % kinds.size()], Vector3(p.x, y, p.y), _rng.randf() * TAU, _rng.randf_range(low, high), Color(0.9 + warm * 0.15, 0.97 + warm * 0.05, 0.95 - warm * 0.1))
	return true


func _tree_bed(p: Vector2, kinds: Array[String]) -> void:
	if _tree(p, kinds):
		var k := _city.at(p.x, p.y)
		k.box(Transform3D.IDENTITY, p.x, 0, p.y, 1.7, 0.2, 1.7, Color("d9d5da"))
		k.box(Transform3D.IDENTITY, p.x, 0.02, p.y, 1.4, 0.22, 1.4, Color("8a6350"))
		for i in 3:
			var a := i * 2.1 + p.x
			_props.put("tuft", Vector3(p.x + cos(a) * 0.45, 0.24, p.y + sin(a) * 0.45), a)


func _plaza() -> void:
	var c := CityLayout.RING
	for i in 10:
		var a := TAU * (i + 0.5) / 10
		var p := c + Vector2(cos(a), sin(a)) * 11.6
		if i % 2 == 0:
			_put("bench", p, atan2(cos(a), sin(a)), 1.0)
		else:
			_put("planter", p, atan2(cos(a), sin(a)), 0.9)
	for p: Vector2 in [Vector2(23, 55), Vector2(53, 55), Vector2(31, 58.4), Vector2(48, 58.6), Vector2(16.8, 38), Vector2(17.2, 46), Vector2(17.6, 54)]:
		_tree_bed(p, ["blossom", "tree_0", "tree_1"])
	for p: Vector2 in [Vector2(18.5, 34), Vector2(19, 50), Vector2(56.3, 41.8)]:
		_put("parasol", p, _rng.randf(), 1.3)
	for x: float in [20.0, 30.0, 42.5, 55.0]:
		_put("lamp", Vector2(x, 28.6), 0, 0.3)
		_put("lamp", Vector2(x, 58.8), 0, 0.3)
	for p: Vector2 in [Vector2(20.5, 41), Vector2(20.5, 43.5), Vector2(54.8, 44.8)]:
		_put("charger", p, PI / 2 if p.x < 30 else -PI / 2, 0.8)
	_put("bot", Vector2(27, 34), 0.8, 0.5)
	_put("bot", Vector2(49, 56), -2.2, 0.5)
	_holo(Vector2(30.6, 30.8), 1)
	_holo(Vector2(42.6, 31.0), 0)
	_holo(Vector2(54.6, 38.6), 2)
	_holo(Vector2(33, 57), 3)


func _holo(p: Vector2, icon: int, yaw := 0.0) -> bool:
	if not _put("emitter", p, yaw, 0.4):
		return false
	var tints: Array[Color] = [Color("2fd0e0"), Color("ff9a4a"), Color("7be06a"), Color("ff6f9a")]
	_props.put("holo_%d" % icon, Vector3(p.x, 0.1, p.y), yaw, 1.0, tints[icon])
	return true


func _light_string(a: Vector3, b: Vector3, count: int, sag := 1.1) -> void:
	var last := a
	for i in range(1, count + 1):
		var u := float(i) / count
		var p := a.lerp(b, u) - Vector3.UP * sin(u * PI) * sag
		_city.at(p.x, p.z).strut(last, p, 0.03, 0.03, INK)
		if i < count:
			_props.put("pendant", p - Vector3.UP * 0.6)
		last = p


func _canal_side() -> void:
	var z := -72.0
	var i := 0
	while z < 74.0:
		for s: float in [-1.0, 1.0]:
			var n := CityLayout.canal_normal(z)
			var yaw := atan2(-n.x * s, -n.y * s)
			var p := CityLayout.canal_offset(z, s * 7.4)
			var clear := true
			for b in _layout.bridges:
				clear = clear and absf(b.z - p.y) > b.width * 0.5 + 1.2
			if not clear:
				continue
			match (i + int(s)) % 5:
				0: _tree_bed(p, ["tree_0", "tree_2", "blossom"])
				1: _put("lamp", CityLayout.canal_offset(z, s * 6.9), yaw + PI / 2, 0.3)
				2: _put("bench", CityLayout.canal_offset(z, s * 7.2), yaw + PI, 0.95)
				3: _put("planter", CityLayout.canal_offset(z, s * 7.0), yaw, 0.8)
				4: _put("bike", p, yaw + 0.3, 0.7, 1.0, [Color.WHITE, Color("ffc0a0"), Color("ffe49a")][i % 3])
		if i % 6 == 2:
			var side := 1.0 if i % 4 == 0 else -1.0
			var q := CityLayout.canal_offset(z, side * 4.6)
			var m := CityLayout.canal_normal(z)
			var ok := true
			for b in _layout.bridges:
				ok = ok and absf(b.z - q.y) > b.width * 0.5 + 3.5
			if ok:
				_props.put("punt", Vector3(q.x, -1.45, q.y), atan2(m.y, m.x) * -1.0, 1.0, [Color.WHITE, Color("a8e0e8"), Color("ffc9a8")][i % 3])
		z += 3.4
		i += 1


func _streets() -> void:
	var wires: Array[Array] = []
	for r in CityLayout.ROADS:
		var horizontal := r.size.x > r.size.y
		var length := r.size.x if horizontal else r.size.y
		var line: Array[Vector2] = []
		var at := 5.0
		var i := 0
		while at < length - 4.0:
			for s: float in [-1.0, 1.0]:
				var off := s * ((r.size.y if horizontal else r.size.x) / 2 + 0.65)
				var c := r.get_center()
				var p := Vector2(r.position.x + at, c.y + off) if horizontal else Vector2(c.x + off, r.position.y + at)
				var yaw := (0.0 if horizontal else PI / 2)
				if CityLayout.in_road(p, 0.3) or absf(CityLayout.canal_distance(p)) < 11.0 or CityLayout.QUAY.has_point(p):
					continue
				match (i + (2 if s > 0 else 0)) % 6:
					0:
						if s > 0 and _put("pole", p, yaw + PI / 2, 0.35):
							line.append(p)
						elif s < 0:
							_put("lamp", p, yaw + PI / 2, 0.3)
					1: _tree_bed(p + (Vector2(0, s * 0.3) if horizontal else Vector2(s * 0.3, 0)), ["tree_0", "tree_1", "tree_2", "tall_0"])
					2: _put("lamp" if s > 0 else "planter", p, yaw + (PI / 2 if s > 0 else 0.0), 0.5)
					3: _put("bike", p, yaw + PI / 2, 0.75, 1.0, [Color.WHITE, Color("ffb090"), Color("fff0a0")][i % 3])
					4: _put("planter", p, yaw, 0.8)
					5:
						if i % 2:
							_put("charger", p, yaw + (0.0 if s < 0 else PI) if horizontal else yaw * s, 0.6)
						else:
							_put(["bollard", "post", "bot"][int(i / 2) % 3], p, yaw, 0.45)
			at += 4.0
			i += 1
		wires.append(line)
	for line: Array[Vector2] in wires:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			if a.distance_to(b) > 40.0:
				continue
			var side := (b - a).normalized().orthogonal()
			for w: Vector2 in [Vector2(-0.9, 7.9), Vector2(-0.45, 7.9), Vector2(0.45, 7.9), Vector2(0.9, 7.9), Vector2(0.6, 6.95)]:
				_wire(Vector3(a.x + side.x * w.x, w.y, a.y + side.y * w.x), Vector3(b.x + side.x * w.x, w.y, b.y + side.y * w.x), 0.75)


func _wire(a: Vector3, b: Vector3, sag: float) -> void:
	var k := _city.at((a.x + b.x) / 2, (a.z + b.z) / 2)
	var last := a
	for i in range(1, 8):
		var u := i / 7.0
		var p := a.lerp(b, u) - Vector3.UP * sin(u * PI) * sag
		k.strut(last, p, 0.035, 0.035, INK)
		last = p


func _shop_fronts() -> void:
	for lot in _layout.lots:
		if lot.kind == "galpon":
			continue
		var side := lot.facing.orthogonal()
		var yaw := atan2(-lot.facing.x, -lot.facing.y)
		var shop := lot.kind != "casa"
		for s: float in [-1.0, 1.0]:
			var p := lot.front + lot.facing * 0.62 + side * s * (lot.width * 0.5 - 0.65)
			if CityLayout.in_road(p, 0.2):
				continue
			var roll := _rng.randf()
			if shop and roll < 0.22:
				_put("vending", p, yaw, 0.55, 1.0, [Color.WHITE, Color("ffb9a0"), Color("a5e0e4"), Color("ffe29a")][_rng.randi() % 4])
			elif shop and roll < 0.5:
				_put("board", p + lot.facing * 0.3, yaw + _rng.randf_range(-0.3, 0.3), 0.35)
			elif shop and roll < 0.62:
				_holo(p + lot.facing * 0.2, _rng.randi() % 4, yaw)
			elif roll < 0.85:
				_put("pots", p, yaw + _rng.randf_range(-0.2, 0.2), 0.45)
			elif not shop:
				_put("bike", p + lot.facing * 0.1, yaw + PI / 2, 0.6)


func _park() -> void:
	var r := CityLayout.PARK
	var c := r.get_center()
	for i in 46:
		var p := r.position + Vector2(_rng.randf(), _rng.randf()) * r.size
		if CityGround.surface(p, _layout) == "grass":
			_tree(p, ["tree_0", "tree_1", "tree_2", "tall_1", "blossom"], 0.9, 1.5, 1.7)
	for i in 160:
		var p := r.position + Vector2(_rng.randf(), _rng.randf()) * r.size
		if CityGround.surface(p, _layout) == "grass":
			_props.put("tuft" if i % 5 else "bush", Vector3(p.x, 0.05, p.y), _rng.randf() * TAU, _rng.randf_range(0.8, 1.4))
	for i in 6:
		var a := TAU * i / 6 + 0.4
		_put("bench", c + Vector2(cos(a), sin(a)) * 7.0, atan2(-cos(a), -sin(a)) + PI, 0.9)
		_put("lamp", c + Vector2(cos(a + 0.5), sin(a + 0.5)) * 11.4, 0, 0.3)
	# Bell fountain in the middle.
	var k := _city.at(c.x, c.y)
	var t := Transform3D(Basis(), Vector3(c.x, 0.05, c.y))
	k.cylinder(t, 3.2, 3.0, 0.6, 18, Color("b4b3c6"))
	k.cylinder(t.translated(Vector3(0, 0.55, 0)), 2.6, 2.6, 0.08, 18, Color("66d0d4"))
	k.cylinder(t.translated(Vector3(0, 0.5, 0)), 0.5, 0.35, 1.6, 10, Color("c9c5d2"))
	k.cylinder(t.translated(Vector3(0, 2.1, 0)), 0.3, 1.3, 0.4, 14, Color("d9a854"))
	k.cylinder(t.translated(Vector3(0, 2.46, 0)), 1.15, 1.15, 0.07, 14, Color("8fe0e0"))
	k.wind_key(t.translated(Vector3(0, 2.4, 0)), 1.7, Color("d9a854"))
	_taken.append(Vector3(c.x, c.y, 3.4))
	_city.solid_box(Vector3(c.x, 1, c.y), Vector3(5.6, 2, 5.6))


func _quay() -> void:
	for x: float in [-96.0, -62.0, -14.0]:
		CityLandmarks.crane(_city.at(x, 84), Vector3(x, 0, 84.4), PI + (x * 0.01), [Color("e2543b"), Color("f2b33d"), Color("2f8f98")][int(absf(x)) % 3])
		_taken.append(Vector3(x, 84.4, 3.2))
		_city.solid_box(Vector3(x, 2, 84.4), Vector3(5.2, 4, 5.2))
	for i in 34:
		var p := Vector2(_rng.randf_range(-112, -20), _rng.randf_range(77.5, 90.5))
		if _claim(p, 0.8):
			for n in 1 + _rng.randi() % 3:
				_props.put("crate", Vector3(p.x + (n % 2) * 0.1, 0.05 + n * 0.97, p.y), _rng.randf() * 0.5, 1.0, [Color.WHITE, Color("c8f0f0"), Color("ffd0b0")][_rng.randi() % 3])
	for i in 22:
		_put("barrel", Vector2(_rng.randf_range(-112, 60), _rng.randf_range(78, 90)), 0, 0.45, 1.0, [Color.WHITE, Color("ffc0a0"), Color("b0e4ea")][i % 3])
	for x in range(-114, 82, 6):
		if absf(x - CityLayout.canal_x(91)) > 9.0:
			_put("bollard", Vector2(x, 91.0), 0, 0.3)
	for x in range(18, 112, 9):
		_put("lamp", Vector2(x, 90.6), 0, 0.3)
		_put("bench", Vector2(x + 4.5, 89.8), 0, 0.95)
	for x in range(20, 80, 12):
		_tree_bed(Vector2(x, 78.6), ["pine_0", "tree_1", "pine_1"])
	var spots: Array[Vector3] = [Vector3(-86, 100, 0.1), Vector3(-71, 104, 3.1), Vector3(-39, 101, 0.0), Vector3(-24.5, 107, 3.2), Vector3(-52, 97, 1.6), Vector3(26, 97, 1.5), Vector3(45, 98, 1.7), Vector3(62, 97, -1.5), Vector3(10, 118, 0.8), Vector3(-60, 128, 2.2), Vector3(52, 126, 1.0)]
	var tints: Array[Color] = [Color.WHITE, Color("bfe8ee"), Color("ffd8b8"), Color("d6f0c8")]
	for i in spots.size():
		_props.put("boat", Vector3(spots[i].x, -1.35, spots[i].y), spots[i].z, 1.0 + (i % 3) * 0.15, tints[i % 4])
	for i in 9:
		var a := i * 1.3
		var p := Vector2(CityLayout.LIGHTHOUSE.x, CityLayout.LIGHTHOUSE.z) + Vector2(cos(a), sin(a)) * 13.5
		if CityLayout.PROMONTORY.grow(-1.5).has_point(p) and p.y > 100:
			_tree(p, ["pine_0", "pine_1"], 0.8, 1.1)
	for i in 60:
		var p := CityLayout.PROMONTORY.position + Vector2(_rng.randf(), _rng.randf()) * CityLayout.PROMONTORY.size
		if absf(p.x - CityLayout.LIGHTHOUSE.x) > 3.4:
			_props.put("tuft" if i % 4 else "bush", Vector3(p.x, 0.05, p.y), i, 1.1)
	# Fish crates and nets strung on the piers' heads are kept low and off-centre.
	for pier in CityLayout.PIERS:
		for i in 4:
			_props.put("crate" if i % 2 else "barrel", Vector3(pier.position.x + 0.8, 0.07, pier.position.y + 5 + i * 5), i * 0.4, 0.9)


func _arcades() -> void:
	for a in CityLayout.ARCADES:
		CityLandmarks.arcade(_city.at(a.get_center().x, a.get_center().y), a)
		var x := a.position.x + 5.0
		var i := 0
		while x < a.end.x - 2.0:
			_put(["planter", "bench"][i % 2], Vector2(x, 30.0), 0, 0.3)
			_light_string(Vector3(x, 5.4, a.position.y + 0.5), Vector3(x, 5.4, a.end.y - 0.5), 3, 0.25)
			x += 7.0
			i += 1
		for n in 3:
			_holo(Vector2(a.position.x + 8.5 + n * 14.0, 30.0), (n + 1) % 4, PI / 2)


func _hill() -> void:
	for i in 520:
		var p := Vector2(_rng.randf_range(-235, 235), _rng.randf_range(-190, 74))
		if absf(p.x) < 134 and p.y > -86:
			continue
		if p.y > -84 and absf(p.x) < 150 and i % 2:
			continue
		var y := CityLayout.hill_y(p)
		if Rect2(3, -128, 34, 60).has_point(p) or Vector2(-66, -106).distance_to(p) < 9 or y < 0.3:
			continue
		var kinds: Array[String] = ["hill_0", "hill_1", "hill_2"]
		if _claim(p, 1.6, 0.0):
			# Crowns only: sink them so they rest on the slope.
			var size := _rng.randf_range(1.2, 2.1)
			_props.put(kinds[i % 3], Vector3(p.x, y - 2.3 * size, p.y), i, size)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var z := -78.0 - i * 4.0
			_props.put("stone_lamp", Vector3(CityLayout.STAIR_X + s * 4.6, maxf(0.0, _layout.ground_y(Vector2(20, z)) - 0.7), z))
		for i in 3:
			_props.put("stone_lamp", Vector3(CityLayout.STAIR_X + s * 6.0, CityLayout.PLATEAU_Y, -103 - i * 3.6))
		for i in 4:
			_props.tree(["pine_0", "blossom", "pine_1", "tree_0"][i], Vector3(20 + s * (10.5 + (i % 2) * 1.4), CityLayout.PLATEAU_Y, -103.5 - i * 6.0), i * 1.7 + s, 1.15)
		_props.put("bench", Vector3(20 + s * 9.0, CityLayout.PLATEAU_Y, -105.5), -s * PI / 2)
	for i in 90:
		var p := Vector2(_rng.randf_range(4, 36), _rng.randf_range(-100, -84))
		if absf(p.x - 20) > 5.2:
			_props.put("bush" if i % 2 else "tuft", Vector3(p.x, CityLayout.hill_y(p) - 0.05, p.y), i, _rng.randf_range(1.0, 1.8))


func _yards() -> void:
	for i in 420:
		var p := Vector2(_rng.randf_range(-106, 106), _rng.randf_range(-60, 74))
		if CityLayout.PARK.has_point(p) or CityGround.surface(p, _layout) != "grass" or _layout.in_lot(p, 1.0):
			continue
		if i % 3 == 0:
			_tree(p, ["tree_0", "tree_1", "tall_0", "tall_1"], 0.9, 1.3, 1.8)
		elif _claim(p, 0.6):
			_props.put("bush", Vector3(p.x, 0.05, p.y), i, _rng.randf_range(0.9, 1.6))
