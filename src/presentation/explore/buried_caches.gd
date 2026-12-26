class_name BuriedCaches
extends Node3D
## Where the riddles lead. Nothing shows there, and nothing can be done there, until whoever holds the riddle
## stands on the spot. What is left afterwards is the tin box, open and empty.

## Where to stand for each riddle of `TownLife.RIDDLES`, in their order: only ever add at the end.
const SPOTS: Array[Vector3] = [
	Vector3(-77.6, 0.05, 112.6), Vector3(-62.0, 0, 84.4), Vector3(-86.9, 0, -40.0), Vector3(-10.3, 0, -75.6),
	Vector3(84.0, 0, -56.0), Vector3(20.0, 12.0, -126.3), Vector3(91.5, 0.96, 112.0),
]
const REACH := 1.5

var _lift := Callable()
var _box: Mesh


func setup(dug: Array, lift: Callable) -> void:
	_lift = lift
	_box = tin().to_mesh(CityMaterials.surface())
	for number: int in dug:
		open(number)


## Whether whoever stands at `from` is on the spot that riddle names.
func on_spot(from: Vector3, riddle: int) -> bool:
	if riddle < 0 or riddle >= SPOTS.size():
		return false
	var off := from - SPOTS[riddle]
	return Vector2(off.x, off.z).length() < REACH and absf(off.y) < 1.6


## Leaves the empty box where it was found.
func open(number: int) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _box
	node.visibility_range_end = 40.0
	var at := SPOTS[number]
	at.y += _lift.call(at)
	node.transform = Transform3D(Basis(Vector3.UP, number * 1.3), at)
	add_child(node)


## A tin box no longer than a forearm, its lid thrown back, in the bit of earth it came out of.
static func tin() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var tin_blue := Color("3f6f86")
	k.cylinder(t, 0.34, 0.26, 0.035, 9, Color("6b4a32"))
	k.kind = CityMesh.METAL
	k.box(t, 0, 0.03, 0, 0.34, 0.13, 0.22, tin_blue)
	k.box(t, 0, 0.14, 0, 0.3, 0.02, 0.18, CityMesh.shade(tin_blue, -0.45))
	k.beam(Transform3D(Basis(Vector3.RIGHT, -1.9), Vector3(0, 0.25, 0.14)), Vector3(0.34, 0.03, 0.22), CityMesh.shade(tin_blue, 0.12))
	k.box(t, 0, 0.07, -0.115, 0.06, 0.05, 0.012, Color("e4b552"))
	k.kind = CityMesh.PAINT
	return k
