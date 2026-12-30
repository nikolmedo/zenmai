class_name RailTrains
extends Node3D
## Four trains, two on each beam. Two draw calls in total. Each car rests on two points of its beam,
## so it turns with the curve and its ends meet those of the next one.

const SPEED := 17.0
const CARS := 4
const PITCH := 10.6
const TRAINS := 4

var _noses: MultiMesh
var _coaches: MultiMesh
var _length := 0.0
var _time := 0.0
var _car_positions: Array[Vector3] = []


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
	node.multimesh.mesh = k.to_mesh(CityMaterials.variant(CityMaterials.TRAINS))
	node.multimesh.instance_count = count
	node.custom_aabb = AABB(Vector3(104, 5, -200), Vector3(38, 15, 680))
	add_child(node)
	return node.multimesh


func _on_beam(s: float, side: float) -> Vector3:
	return CityRail.at(s if side > 0 else _length - s) * Vector3(CityRail.GAUGE * side, 0, 0)


func _process(delta: float) -> void:
	_time += delta
	_car_positions.clear()
	for n in TRAINS:
		var side := 1.0 if n % 2 == 0 else -1.0
		var run := _length + 80.0
		var head := fposmod(_time * SPEED + 232.0 + n * run * 0.27, run)
		for c in CARS:
			var s := head - c * PITCH - 6.0
			var front := _on_beam(s + CityRail.BOGIE, side)
			var rear := _on_beam(s - CityRail.BOGIE, side)
			var t := Transform3D(Basis(), Vector3(0, -60, 0))
			if s > 6.0 and s < _length - 6.0:
				var mid := (front + rear) * 0.5
				t = Transform3D(Basis.looking_at(front - rear), mid)
				_car_positions.append(mid)
			if c == 0:
				_noses.set_instance_transform(n * 2, t)
			elif c == CARS - 1:
				_noses.set_instance_transform(n * 2 + 1, t.rotated_local(Vector3.UP, PI))
			else:
				_coaches.set_instance_transform(n * (CARS - 2) + c - 1, t)


## World position of the active car closest to `from`, or a far-away point when none is on the beam.
func nearest_car(from: Vector3) -> Vector3:
	var best := Vector3(0, -1000, 0)
	var best_d2 := INF
	for pos in _car_positions:
		var d2 := pos.distance_squared_to(from)
		if d2 < best_d2:
			best_d2 = d2
			best = pos
	return best
