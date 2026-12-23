class_name GondolaLine
extends MultiMeshInstance3D
## Cable cars circulating on both cables with a single draw call.

const COUNT := 10
const SPEED := 3.2

var _spans := PackedFloat32Array()
var _total := 0.0
var _time := 0.0


func _init() -> void:
	name = "Gondolas"
	for i in CityLayout.CABLE.size() - 1:
		_spans.append(CityLayout.CABLE[i].distance_to(CityLayout.CABLE[i + 1]))
		_total += _spans[i]
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = CityLandmarks.gondola().to_mesh(Toon.material(Color.WHITE, {"outline": 1.5}))
	multimesh.instance_count = COUNT
	custom_aabb = AABB(Vector3(-80, 0, -120), Vector3(190, 45, 200))
	_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	for i in COUNT:
		var at := fposmod(_time * SPEED + i * _total * 2.0 / COUNT, _total * 2.0)
		var going := at < _total
		var along := at if going else _total * 2.0 - at
		var s := 0
		while s < _spans.size() - 1 and along > _spans[s]:
			along -= _spans[s]
			s += 1
		var p := CityLandmarks.cable_at(s, clampf(along / _spans[s], 0, 1), 2.5 if going else -2.5)
		var swing := sin(_time * 1.1 + i * 2.0) * 0.05
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, swing), p))
