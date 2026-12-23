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
]

var _gears := {} ## number -> MeshInstance3D
var _clock := 0.0


func setup(found: Array) -> void:
	var shape := mesh()
	var gold := Toon.material(Color("ffc23c"), {"glow": 0.25, "gloss": 1.0, "outline": 2.0})
	for i in SPOTS.size():
		if i in found:
			continue
		var gear := MeshInstance3D.new()
		gear.mesh = shape
		gear.material_override = gold
		gear.position = SPOTS[i]
		add_child(gear)
		_gears[i] = gear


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


## Eight teeth and a hole, standing upright.
static func mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[float] = []
	for tooth in 8:
		rim.append_array([0.3, 0.3, 0.22, 0.22])
	var count := rim.size()
	for i in count:
		var a := TAU * i / count
		var b := TAU * (i + 1) / count
		var from := Vector3(cos(a), sin(a), 0)
		var to := Vector3(cos(b), sin(b), 0)
		var deep := Vector3(0, 0, 0.05)
		var next := rim[(i + 1) % count]
		for side: float in [1.0, -1.0]:
			_quad(tool, from * 0.11 + deep * side, from * rim[i] + deep * side, to * next + deep * side, to * 0.11 + deep * side, Vector3(0, 0, side))
		_quad(tool, from * rim[i] + deep, from * rim[i] - deep, to * next - deep, to * next + deep, (from * rim[i] + to * next).normalized())
		_quad(tool, from * 0.11 + deep, from * 0.11 - deep, to * 0.11 - deep, to * 0.11 + deep, -(from + to).normalized())
	return tool.commit()


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var flip := (b - a).cross(c - a).dot(normal) > 0.0
	for corner: Vector3 in ([a, c, b, a, d, c] if flip else [a, b, c, a, c, d]):
		tool.set_normal(normal)
		tool.add_vertex(corner)
