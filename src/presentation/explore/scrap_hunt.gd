class_name ScrapHunt
extends StreetFinds
## Crates of scrap left in back alleys, each with a part inside that somebody gave up on. What each one holds is
## GameSession.SCRAP. An emptied crate stays where it is, open.

## The foot of each crate and the way it faces, with its back to a wall. Saved by number: only ever add at the end.
const SPOTS: Array[Array] = [
	[Vector3(53.5, 0, 21.25), Vector3.RIGHT], [Vector3(-28.75, 0, 18.0), Vector3.FORWARD],
	[Vector3(-72.62, 0, -12.25), Vector3.RIGHT], [Vector3(-74.62, 0, 38.25), Vector3.RIGHT],
	[Vector3(-49.75, 0, 16.0), Vector3.BACK], [Vector3(-16.62, 0, 71.75), Vector3.RIGHT],
	[Vector3(20.23, 0, -23.75), Vector3.LEFT], [Vector3(61.75, 0, 40.5), Vector3.BACK],
	[Vector3(80.75, 0, 39.12), Vector3.FORWARD], [Vector3(13.75, 0, -43.0), Vector3.FORWARD],
]
const SIZE := Vector3(0.86, 0.56, 0.6)
const OFF := 0.5 ## from the wall to the middle of the crate

var _bare: CityMesh


## `lift` tells how far over the floor the ground is drawn: see CityBuilder.lift().
func setup(found: Array, lift: Callable) -> void:
	_bare = crate(true)
	var full := crate(false)
	for i in SPOTS.size():
		var at: Vector3 = SPOTS[i][0] + SPOTS[i][1] * OFF
		at.y += lift.call(at)
		var node := _show(_bare if i in found else full, _facing(at, SPOTS[i][1]).rotated_local(Vector3.UP, [0.12, -0.18, 0.06][i % 3]))
		_wall(node, SIZE)
		if i not in found:
			_things[i] = node


func take(number: int) -> void:
	var node: MeshInstance3D = _things[number]
	_things.erase(number)
	node.mesh = _bare.to_mesh(CityMaterials.surface())
	var hop := node.create_tween()
	hop.tween_property(node, "scale", Vector3(1.08, 0.86, 1.08), 0.07)
	hop.tween_property(node, "scale", Vector3.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


## A crate of slats with a paw print chalked on it. Closed, an arm and a spring stick out from under the lid.
static func crate(empty: bool) -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var wood := Color("b07f4a")
	var dark := Color("6d4a30")
	k.kind = CityMesh.WOOD
	var w := SIZE.x
	var d := SIZE.z
	k.box(t, 0, 0, 0, w - 0.06, 0.05, d - 0.06, dark)
	for z: float in [-1.0, 1.0]:
		for row in 3:
			k.box(t, 0, 0.03 + row * 0.17, z * (d / 2 - 0.02), w, 0.145, 0.04, CityMesh.shade(wood, [0.0, 0.12, -0.08][row]))
		for x: float in [-1.0, 1.0]:
			k.box(t, x * (w / 2 - 0.05), 0, z * (d / 2 - 0.055), 0.07, 0.52, 0.05, dark)
	for x: float in [-1.0, 1.0]:
		for row in 3:
			k.box(t, x * (w / 2 - 0.02), 0.03 + row * 0.17, 0, 0.04, 0.145, d - 0.08, CityMesh.shade(wood, [0.06, -0.06, 0.1][row]))
	k.kind = CityMesh.PLAIN
	var chalk := Color("fff3d4")
	for toe: Vector3 in [Vector3(0, 0.25, 0.062), Vector3(-0.085, 0.345, 0.03), Vector3(0, 0.375, 0.03), Vector3(0.085, 0.345, 0.03)]:
		k.box(t, toe.x, toe.y - toe.z, -d / 2 - 0.004, toe.z * 2, toe.z * 2, 0.01, chalk)
	k.kind = CityMesh.PAINT
	var lid := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-9.0), 0, deg_to_rad(5.0))), Vector3(0.02, 0.6, 0.03))
	if empty:
		lid = Transform3D(Basis.from_euler(Vector3(deg_to_rad(72.0), 0, 0)), Vector3(0, 0.29, -d / 2 - 0.13))
		k.box(t, 0, 0.05, 0, w - 0.1, 0.1, d - 0.1, Color("4a3a34")) # packing straw, and nothing else
		for i in 9:
			k.strut(Vector3(-0.32 + i * 0.08, 0.16, -0.18 + (i * 5 % 7) * 0.05), Vector3(-0.26 + i * 0.07, 0.19, -0.1 + (i * 3 % 5) * 0.06), 0.02, 0.012, Color("d9bb6a"))
	else:
		k.cylinder(Transform3D(Basis.from_euler(Vector3(deg_to_rad(-70.0), 0.5, 0)), Vector3(-0.2, 0.5, -0.12)), 0.07, 0.06, 0.34, 8, Color("8fa7b8"))
		k.bead(Vector3(-0.35, 0.6, -0.4), 0.085, Color("e2543b"))
		for i in 5:
			k.cylinder(Transform3D(Basis.from_euler(Vector3(0.1 * i, 0, -0.12 * i)), Vector3(0.24 + i * 0.012, 0.52 + i * 0.05, -0.2)), 0.05, 0.05, 0.022, 8, Color("d9a854"))
		k.bead(Vector3(0.3, 0.8, -0.2), 0.045, Color("5fe0e6"))
	k.kind = CityMesh.WOOD
	for x in 3:
		k.box(lid, 0, 0, -0.19 + x * 0.19, w + 0.04, 0.035, 0.17, CityMesh.shade(wood, [0.16, 0.05, 0.2][x]))
	for x: float in [-1.0, 1.0]:
		k.box(lid, x * 0.3, 0.035, 0, 0.07, 0.025, 0.54, dark)
	k.kind = CityMesh.PAINT
	k.contact(Vector3(0, 0.012, 0), 0.62)
	return k
