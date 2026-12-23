class_name RailTrains
extends Node3D
## Four trains, two on each beam. Two draw calls in total.

const SPEED := 17.0
const CARS := 4
const PITCH := 10.6
const TRAINS := 4

var _noses: MultiMesh
var _coaches: MultiMesh
var _length := 0.0
var _time := 0.0


func _init() -> void:
	name = "Trains"
	_length = CityRail.curve().get_baked_length()
	_noses = _many(CityRail.car(true), TRAINS * 2)
	_coaches = _many(CityRail.car(false), TRAINS * (CARS - 2))
	_process(0.0)


func _many(k: CityMesh, count: int) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = k.to_mesh(CityMaterials.surface())
	node.multimesh.instance_count = count
	node.custom_aabb = AABB(Vector3(40, 5, -200), Vector3(50, 15, 680))
	add_child(node)
	return node.multimesh


func _process(delta: float) -> void:
	_time += delta
	for n in TRAINS:
		var side := 1.0 if n % 2 == 0 else -1.0
		var run := _length + 80.0
		var head := fposmod(_time * SPEED + 232.0 + n * run * 0.27, run)
		for c in CARS:
			var s := head - c * PITCH - 6.0
			var t := CityRail.at(s if side > 0 else _length - s)
			t = t.translated_local(Vector3(CityRail.GAUGE * side, 0, 0))
			if side < 0:
				t = t.rotated_local(Vector3.UP, PI)
			if s < 0.0 or s > _length:
				t.origin.y = -60.0
			if c == 0:
				_noses.set_instance_transform(n * 2, t)
			elif c == CARS - 1:
				_noses.set_instance_transform(n * 2 + 1, t.rotated_local(Vector3.UP, PI))
			else:
				_coaches.set_instance_transform(n * (CARS - 2) + c - 1, t)
