class_name CityCollision
extends RefCounted
## Simple static shapes: one floor slab, ramps, building boxes and invisible limits.

const WALL_H := 8.0

var _layout: CityLayout
var _city: CityBuilder


func _init(layout: CityLayout, city: CityBuilder) -> void:
	_layout = layout
	_city = city


func build(drawn: Array[CityMesh]) -> void:
	_city.solid_box(Vector3(0, -1, 6), Vector3(260, 2, 172))
	var p := CityLayout.PROMONTORY
	_city.solid_box(Vector3(p.get_center().x, -1, p.get_center().y), Vector3(p.size.x, 2, p.size.y))
	for pier in CityLayout.PIERS:
		_city.solid_box(Vector3(pier.get_center().x, -1, pier.get_center().y), Vector3(pier.size.x, 2.1, pier.size.y))
	for lot in _layout.lots:
		var c := lot.center()
		var h := CityBuildings.GROUND_H + (lot.floors - 1) * CityBuildings.FLOOR_H + 2.0
		_city.solid_box(Vector3(c.x, h / 2, c.y), Vector3(lot.width, h, lot.depth), lot.transform().basis)
		if lot.kind == "tienda":
			_city.solid_box(lot.transform() * Vector3(0, 2.68, -0.7), Vector3(lot.width - 0.3, 0.75, 1.4), lot.transform().basis)
	_landmarks()
	_bridges()
	_shrine()
	_limits()
	_match_drawn(drawn)


## Boxes are coarse, so near each contract point the drawn faces collide as well:
## the camera arm then stops at portals, awnings and frames instead of entering them.
func _match_drawn(drawn: Array[CityMesh]) -> void:
	var boxes: Array[AABB] = []
	for k in drawn:
		boxes.append(k.bounds())
	var taken: Array[Dictionary] = []
	for k in drawn:
		taken.append({})
	for id: String in _layout.points:
		var p: Vector3 = _layout.points[id].origin
		var reach := 7.5
		var zone := AABB(p - Vector3(reach, 2, reach), Vector3(reach * 2, 9, reach * 2))
		var faces := PackedVector3Array()
		for i in drawn.size():
			if boxes[i].intersects(zone):
				faces.append_array(drawn[i].faces_near(p, reach, p.y + 0.35, p.y + 6.6, taken[i]))
		if faces.is_empty():
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		var node := CollisionShape3D.new()
		node.name = "Drawn_" + id
		node.shape = shape
		_city.body.add_child(node)


func _landmarks() -> void:
	# Projector plinths of the duel rings; the gaps on the north and south sides stay open.
	for i in 16:
		if i % 4 == 1:
			continue
		var c := CityLayout.RINGS[i / 8]
		var a := TAU * (i + 1) / 8
		var r := 9.0 * cos(PI / 8)
		_city.solid_box(Vector3(c.x + cos(a) * r, 0.28, c.y + sin(a) * r), Vector3(5.7, 0.46, 0.6), Basis(Vector3.UP, PI / 2 - a))
	var s := CityLayout.STADIUM
	for i in 8:
		var b := Basis(Vector3.UP, TAU * i / 8)
		_city.solid_box(s + b * Vector3(0, 8, -CityLayout.STADIUM_R / 2), Vector3(17.2, 16, CityLayout.STADIUM_R + 0.4), b)
	# Feet of the buttresses, piers of the gate and the banner mast stand outside the octagon.
	for i in range(1, 7):
		var a := TAU * (i + 0.5) / 8
		_city.solid_box(s + Vector3(sin(a) * 20.4, 5, cos(a) * 20.4), Vector3(3.4, 10, 3.6), Basis(Vector3.UP, a))
	for x: float in [-9.6, 9.6]:
		_city.solid_box(s + Vector3(x, 5, 20.0), Vector3(2.6, 10, 6.6))
	for x: float in [-19.2, 19.2]:
		_city.solid_box(s + Vector3(x, 2, 22.8), Vector3(0.6, 4, 0.6))
	var l := CityLayout.LIGHTHOUSE
	for i in 4:
		_city.solid_box(l + Vector3(0, 6, 0), Vector3(8.6, 12, 20.4), Basis(Vector3.UP, TAU * i / 8))
	_city.solid_box(l + Vector3(0, 1, -9.4), Vector3(5, 2, 3.4))
	var c := CityLayout.CABLE[0]
	_city.solid_box(Vector3(c.x, 3, c.z), Vector3(15.2, 6, 11.2))
	for i in range(1, CityLayout.CABLE.size() - 1):
		_city.solid_box(Vector3(CityLayout.CABLE[i].x, 4, CityLayout.CABLE[i].z), Vector3(1.6, 8, 1.6))


func _bridges() -> void:
	for b in _layout.bridges:
		var c := CityLayout.canal_x(b.z)
		var n := 8
		for i in n:
			var s0 := lerpf(-1, 1, float(i) / n)
			var s1 := lerpf(-1, 1, float(i + 1) / n)
			var a := Vector3(c + s0 * b.half_length, b.rise * (1 - s0 * s0), b.z)
			var e := Vector3(c + s1 * b.half_length, b.rise * (1 - s1 * s1), b.z)
			var x := (e - a).normalized()
			var up := Vector3(-x.y, x.x, 0)
			_city.solid_box((a + e) / 2 - up * 0.25, Vector3(a.distance_to(e) + 0.05, 0.5, b.width), Basis(x, up, Vector3.BACK))
		for s: float in [-1.0, 1.0]:
			_city.solid_box(Vector3(c, 2.5, b.z + s * (b.width / 2 + 0.05)), Vector3(b.half_length * 2, 5, 0.25))


func _shrine() -> void:
	var y := CityLayout.PLATEAU_Y
	var x := CityLayout.STAIR_X
	var a := Vector3(x, 0, CityLayout.STAIR_Z0)
	var b := Vector3(x, y, CityLayout.STAIR_Z1)
	var z := (a - b).normalized()
	var up := z.cross(Vector3.RIGHT)
	_city.solid_box((a + b) / 2 - up * 0.5, Vector3(7, 1, a.distance_to(b)), Basis(Vector3.RIGHT, up, z))
	_city.solid_box(Vector3(x, 3, -83), Vector3(7, 0.2, 0.2))
	_city.solid_box(Vector3(x, y - 1, -114), Vector3(34, 2, 28.2))
	_city.solid_box(Vector3(x, y + 3, -118.4), Vector3(13, 6, 11))
	for s: float in [-1.0, 1.0]:
		_wall(Vector2(x + s * 3.2, -73), Vector2(x + s * 3.2, -100), 26)
		_wall(Vector2(x + s * 3.2, -100), Vector2(x + s * 14, -100), 26)
		_wall(Vector2(x + s * 14, -100), Vector2(x + s * 14, -127), 26)
	_wall(Vector2(x - 14, -127), Vector2(x + 14, -127), 26)


func _limits() -> void:
	# Perimeter with openings for the shrine stairs, piers and promontory.
	_wall(Vector2(-119, -73), Vector2(CityLayout.STAIR_X - 3.2, -73))
	_wall(Vector2(CityLayout.STAIR_X + 3.2, -73), Vector2(119, -73))
	_wall(Vector2(-119, -73), Vector2(-119, 92))
	_wall(Vector2(119, -73), Vector2(119, 92))
	var openings: Array[Rect2] = [CityLayout.PIERS[0], CityLayout.PIERS[1], CityLayout.PROMONTORY]
	var from := -119.0
	for o in openings:
		_wall(Vector2(from, 91.7), Vector2(o.position.x, 91.7))
		_wall(o.position, Vector2(o.position.x, o.end.y))
		_wall(Vector2(o.position.x, o.end.y), o.end)
		_wall(o.end, Vector2(o.end.x, o.position.y))
		from = o.end.x
	_wall(Vector2(from, 91.7), Vector2(119, 91.7))
	for s: float in [-1.0, 1.0]:
		var z := CityLayout.CANAL_START
		var start := z
		while z < CityLayout.QUAY_Z:
			var gap := _on_bridge(CityLayout.canal_offset(z + 0.5, s * 6.3))
			if gap or z - start >= 4.0 or z + 1.0 >= CityLayout.QUAY_Z:
				var end := z if gap else z + 1.0
				if end > start:
					_wall(CityLayout.canal_offset(start, s * 6.3), CityLayout.canal_offset(end, s * 6.3))
				start = z + 1.0
			z += 1.0


func _on_bridge(p: Vector2) -> bool:
	for b in _layout.bridges:
		if absf(p.y - b.z) < b.width * 0.5 - 0.2:
			return true
	return false


func _wall(a: Vector2, b: Vector2, height := WALL_H) -> void:
	var along := b - a
	if along.length() < 0.05:
		return
	_city.limits.append([a, b])
	_city.solid_box(Vector3((a.x + b.x) / 2, height / 2, (a.y + b.y) / 2), Vector3(0.3, height, along.length() + 0.2), Basis(Vector3.UP, atan2(along.x, along.y)))
