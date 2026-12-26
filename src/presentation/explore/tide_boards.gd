class_name TideBoards
extends StreetFinds
## Notice boards of the harbour office: this tide's errands on paper, and over them a dial whose hand shows how the
## water stands. Reading one opens the notebook at the page of the tide.

## The foot of each board and the way its face looks.
const SPOTS: Array[Array] = [
	[Vector3(27.0, 0, 52.0), Vector3.FORWARD], [Vector3(-44.0, 0, 84.0), Vector3.FORWARD],
	[Vector3(-70.0, 0, -38.0), Vector3.RIGHT], [Vector3(100.0, 0, 30.0), Vector3.LEFT],
]
const DIAL_Y := 2.08

var _hands: Array[Node3D] = []


func setup(lift: Callable, tide: int) -> void:
	var skin := board()
	var hand := CityMesh.new()
	hand.kind = CityMesh.METAL
	hand.box(Transform3D.IDENTITY, 0, -0.03, 0, 0.035, 0.2, 0.012, Color("22304a"))
	hand.box(Transform3D.IDENTITY, 0, 0.14, 0, 0.075, 0.05, 0.012, Color("e2543b"))
	var pointer := hand.to_mesh(CityMaterials.surface())
	for i in SPOTS.size():
		var at: Vector3 = SPOTS[i][0]
		at.y += lift.call(at)
		var node := _show(skin, _facing(at, SPOTS[i][1]))
		_wall(node, Vector3(1.5, 2.3, 0.16))
		var needle := MeshInstance3D.new()
		needle.mesh = pointer
		needle.position = Vector3(0, DIAL_Y, -0.085)
		needle.visibility_range_end = 40.0
		node.add_child(needle)
		_hands.append(needle)
		_things[i] = node
	show_tide(tide)


func hand(number: int) -> Vector3:
	return super(number) + _things[number].global_basis.z * -0.4


func sign_place(number: int) -> Vector3:
	return _things[number].global_position + Vector3.UP * 2.75


## A board is read from its face.
func _open(number: int, from: Vector3) -> bool:
	return (from - _things[number].global_position).dot(_things[number].global_basis.z) < 0.1


## Turns every dial to that tide: low at the bottom, rising on the left, high at the top, falling on the right.
func show_tide(tide: int) -> void:
	for needle in _hands:
		needle.rotation.z = PI - posmod(tide, 4) * PI / 2


## Two posts, a little roof, four sheets pinned in a row and the dial of the tide over them. Front is -Z.
static func board() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var wood := Color("7a5236")
	var teal := Color("2f6f78")
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.68, 0, 0, 0.1, 2.24, 0.1, wood)
		k.contact(Vector3(s * 0.68, 0.012, 0), 0.22)
	k.box(t, 0, 0.82, 0.01, 1.3, 1.0, 0.06, CityMesh.shade(wood, 0.18))
	k.box(t, 0, 0.78, 0, 1.4, 0.06, 0.1, wood)
	k.box(t, 0, 1.8, 0, 1.4, 0.06, 0.1, wood)
	# The roof: two boards, and a ridge.
	k.beam(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 2.3, -0.13)), Vector3(1.72, 0.04, 0.36), teal)
	k.beam(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 2.3, 0.13)), Vector3(1.72, 0.04, 0.36), teal)
	k.box(t, 0, 2.36, 0, 1.76, 0.05, 0.06, CityMesh.shade(teal, -0.25))
	# The dial, on a plate between the posts.
	k.box(t, 0, 1.86, 0, 0.6, 0.44, 0.07, CityMesh.shade(teal, -0.2))
	k.kind = CityMesh.PLAIN
	k.cylinder(Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, DIAL_Y, -0.036)), 0.19, 0.19, 0.03, 16, Color("fff6dc"))
	for i in 4:
		k.box(Transform3D(Basis(Vector3.BACK, TAU * i / 4), Vector3(0, DIAL_Y, 0)), 0, 0.13, -0.07, 0.03, 0.05, 0.006, Color("22304a"))
	# The lower half of it is water.
	k.box(t, 0, DIAL_Y - 0.17, -0.068, 0.26, 0.07, 0.004, Color("5fb8d8"))
	# Sheets of paper, each with its lines and a pin.
	var sheets: Array[Color] = [Color("fff6dc"), Color("f6ead2"), Color("fff6dc"), Color("f2dfa8")]
	for i in 4:
		var x := -0.48 + i * 0.32
		var drop := 0.03 * (i % 2)
		k.box(Transform3D(Basis(Vector3.BACK, 0.04 * (i - 1.5)), Vector3(x, 0, 0)), 0, 1.0 + drop, -0.024, 0.26, 0.62, 0.006, sheets[i])
		for line in 4:
			k.box(t, x, 1.46 + drop - line * 0.1, -0.03, 0.18 - 0.03 * (line % 2), 0.02, 0.004, Color("5a6470"))
		k.bead(Vector3(x, 1.58 + drop, -0.034), 0.022, Color("e2543b"), true)
	k.kind = CityMesh.PAINT
	return k
