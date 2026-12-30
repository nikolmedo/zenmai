class_name GearHunt
extends Node3D
## Loose gears hidden around the city. Touching one picks it up; saved by number, so never reorder SPOTS.

signal picked(number: int)

const NEAR := 60.0
const TOUCH := 1.0
## Written by tools/gear_spots.gd.
const SPOTS: Array[Vector3] = [
	Vector3(-110.9, 1.00, -65.1), Vector3(-110.6, 2.50, 84.6), Vector3(105.8, 1.00, -67.2), Vector3(-3.6, 2.50, -68.6), Vector3(110.3, 1.00, 80.4),
	Vector3(-59.4, 2.50, 0.1), Vector3(-29.6, 1.00, 90.6), Vector3(101.6, 2.50, 6.9), Vector3(56.2, 1.00, -33.4), Vector3(-113.9, 2.50, -7.4),
	Vector3(-0.8, 1.00, -15.8), Vector3(21.2, 2.50, 88.4), Vector3(-60.3, 1.00, -60.5), Vector3(74.8, 2.50, 47.4), Vector3(-23.9, 1.00, 33.4),
	Vector3(-91.4, 2.50, 31.1), Vector3(-68.1, 1.00, 77.9), Vector3(113.9, 2.50, -30.3), Vector3(-35.3, 1.00, -32.9), Vector3(0.7, 2.88, 59.6),
	Vector3(111.9, 1.00, 41.7), Vector3(67.5, 2.50, -0.8), Vector3(74.8, 1.00, 85.2), Vector3(55.6, 2.50, -65.2), Vector3(-57.9, 1.00, 33.3),
	Vector3(-67.0, 2.50, -30.9), Vector3(45.5, 1.00, 57.4), Vector3(-108.9, 2.50, -36.7), Vector3(-24.1, 1.00, 0.6), Vector3(53.4, 2.50, 27.9),
	# Those of the back alleys, added later.
	Vector3(102.8, 1.00, -56.8), Vector3(101.3, 2.50, -9.3), Vector3(67.8, 1.00, -56.8), Vector3(24.8, 2.50, 71.8), Vector3(-102.8, 1.00, -38.8),
	Vector3(-8.8, 2.50, 26.8), Vector3(-30.8, 1.00, -39.8), Vector3(26.8, 2.50, -18.3), Vector3(-1.8, 1.00, -35.3), Vector3(-85.8, 2.50, 16.8),
]

var _gears := {} ## number -> MeshInstance3D
var _clock := 0.0


func setup(found: Array) -> void:
	var shape := mesh()
	var gold := Toon.robot_material(Color("ffc23c"), {"glow": 0.22, "gloss": 0.92, "metal": 1.0, "rim": 0.24, "grain": 0.45})
	for i in SPOTS.size():
		if i in found:
			continue
		var gear := MeshInstance3D.new()
		gear.mesh = shape
		gear.material_override = gold
		gear.position = SPOTS[i]
		add_child(gear)
		_gears[i] = gear


## Where those still to be found are.
func left() -> Array:
	return _gears.keys().map(func(number: int) -> Vector3: return SPOTS[number])


## `body` is the middle of whoever collects.
func update(delta: float, body: Vector3) -> void:
	_clock += delta
	for number: int in _gears.keys():
		var gear: MeshInstance3D = _gears[number]
		var away := body.distance_to(SPOTS[number])
		gear.visible = away < NEAR
		if not gear.visible:
			continue
		gear.rotation.y = _clock * 2.2 + number
		gear.position.y = SPOTS[number].y + sin(_clock * 2.6 + number) * 0.07
		if away < TOUCH:
			_gears.erase(number)
			_vanish(gear)
			picked.emit(number)


func _vanish(gear: Node3D) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(gear, "position:y", gear.position.y + 0.9, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(gear, "scale", Vector3.ONE * 0.01, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.chain().tween_callback(gear.queue_free)


## Eight teeth and a hole, standing upright. One closed skin with rounded edges and shared normals, which the ink
## line needs: with a normal for each flat side the line splits at every corner and does not show.
static func mesh() -> ArrayMesh:
	const BEVEL := 0.012
	const HOLE := 0.11
	const DEPTH := 0.05
	var rim := PackedVector2Array()
	for i in 32:
		rim.append(Vector2.from_angle(TAU * i / 32) * (0.3 if i % 4 < 2 else 0.22))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tones := PackedColorArray()
	# Around the section: up the front from the hole to the rim, over the edge and down the back.
	for step: Array in [[0, 1.0, 1.0], [0, 0.0, 1.0], [1, 0.0, 1.0], [1, 1.0, 1.0], [1, 1.0, -1.0], [1, 0.0, -1.0], [0, 0.0, -1.0], [0, 1.0, -1.0], [0, 1.0, 1.0]]:
		var edge: float = step[1] # 1 on the wall of the hole or of the rim, 0 on the flat face
		for i in 33:
			var k := i % 32
			var along := (rim[(k + 1) % 32] - rim[(k + 31) % 32]).normalized()
			var out := Vector2(along.y, -along.x) if step[0] == 1 else -rim[k].normalized()
			var at := (rim[k] if step[0] == 1 else rim[k].normalized() * HOLE) - out * BEVEL * (1.0 - edge)
			points.append(Vector3(at.x, at.y, (DEPTH - BEVEL * edge) * step[2]))
			normals.append(Vector3(out.x, out.y, 0) * (0.9 if edge > 0.0 else 0.3) + Vector3(0, 0, step[2] * (0.4 if edge > 0.0 else 1.0)))
			tones.append(Color.WHITE if edge == 0.0 else Color(0.86, 0.76, 0.7)) # the walls tell from the faces
	var kit := MeshKit.new()
	kit.grid(points, normals, 9, 33, Color.WHITE, Transform3D.IDENTITY, tones)
	return kit.to_mesh(false)
