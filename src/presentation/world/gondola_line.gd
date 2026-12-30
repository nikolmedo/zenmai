class_name GondolaLine
extends MultiMeshInstance3D
## Cable cars circulating on both cables with a single draw call.

const COUNT := 10
const SPEED := 3.2
## Length of the half circle round a terminal wheel.
const TURN := PI * CityLandmarks.CABLE_SIDE

var _spans := PackedFloat32Array()
var _total := 0.0
var _time := 0.0
var _positions: Array[Vector3] = []


func _init() -> void:
	name = "Gondolas"
	for i in CityLayout.CABLE.size() - 1:
		_spans.append(CityLayout.CABLE[i].distance_to(CityLayout.CABLE[i + 1]))
		_total += _spans[i]
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = CityLandmarks.gondola().to_mesh(CityMaterials.variant(CityMaterials.PAINTED))
	multimesh.instance_count = COUNT
	custom_aabb = AABB(Vector3(-80, 0, -120), Vector3(190, 45, 200))
	_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	var loop := (_total + TURN) * 2.0
	if _positions.size() != COUNT:
		_positions.resize(COUNT)
	for i in COUNT:
		var p := _place(fposmod(_time * SPEED + i * loop / COUNT, loop))
		_positions[i] = p
		var swing := sin(_time * 1.1 + i * 2.0) * 0.05
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, swing), p))


## World position of the gondola cabin closest to `from`.
func nearest_car(from: Vector3) -> Vector3:
	var best := Vector3(0, -1000, 0)
	var best_d2 := INF
	for pos in _positions:
		var d2 := pos.distance_squared_to(from)
		if d2 < best_d2:
			best_d2 = d2
			best = pos
	return best


## Up one cable, round the upper wheel, down the other and round the lower wheel.
func _place(at: float) -> Vector3:
	var going := at < _total + TURN
	if not going:
		at -= _total + TURN
	if at > _total:
		return CityLandmarks.cable_turn(going, (at - _total) / TURN)
	var along := at if going else _total - at
	var s := 0
	while s < _spans.size() - 1 and along > _spans[s]:
		along -= _spans[s]
		s += 1
	return CityLandmarks.cable_at(s, clampf(along / _spans[s], 0, 1), CityLandmarks.CABLE_SIDE if going else -CityLandmarks.CABLE_SIDE)
