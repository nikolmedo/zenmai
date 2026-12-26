class_name StreetFinds
extends Node3D
## Things of one kind that wait around the town to be taken by hand. They are saved by number: add new ones at the
## end of a list, never reorder it.

const SIGHT := 60.0

var _things := {} ## number -> Node3D, those still to be taken


## The closest one still there within `reach` of whoever stands at `from`, or -1.
func nearest(from: Vector3, reach: float) -> int:
	var best := -1
	for number: int in _things:
		var at := hand(number)
		var away := Vector2(at.x - from.x, at.z - from.z).length()
		if away < reach and absf(at.y - from.y) < 2.4 and _open(number, from):
			reach = away
			best = number
	return best


## Where the hand goes for it.
func hand(number: int) -> Vector3:
	return _things[number].global_position


## Where those still to be found are.
func left() -> Array:
	return _things.keys().map(func(number: int) -> Vector3: return hand(number))


func sign_place(number: int) -> Vector3:
	return hand(number) + Vector3.UP * 1.1


## Whether it can be reached from there at all: a poster is not taken through its wall.
func _open(_number: int, _from: Vector3) -> bool:
	return true


func _show(skin: CityMesh, at: Transform3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = skin.to_mesh(CityMaterials.surface())
	node.visibility_range_end = SIGHT
	node.transform = at
	add_child(node)
	return node


static func _wall(node: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position.y = size.y / 2
	body.add_child(shape)
	node.add_child(body)


## Faces its front, -Z, towards `out`.
static func _facing(at: Vector3, out: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)), at)
