class_name StreetClocks
extends StreetFinds
## Clocks on posts that stopped at 11:11 together with the great one. Wound by hand, they run again, and tell the
## player's own time of day.

## The foot of each post and the way its key faces. Saved by number: only ever add at the end.
const SPOTS: Array[Array] = [
	[Vector3(-98.75, 0, -58.75), Vector3.FORWARD], [Vector3(-89.75, 0, -26.75), Vector3.BACK],
	[Vector3(-66.75, 0, 22.25), Vector3.RIGHT], [Vector3(-97.75, 0, 78.25), Vector3.BACK],
	[Vector3(4.25, 0, -60.75), Vector3.FORWARD], [Vector3(105.25, 0, 9.25), Vector3.RIGHT],
	[Vector3(103.25, 0, -58.75), Vector3.FORWARD], [Vector3(38.25, 0, 79.25), Vector3.BACK],
]
const FACE_Y := 2.62
const DIAL := 0.36

var _running: Array[Node3D] = []
var _hands := {} ## number -> [hour hands, minute hands, second hands, key]
var _lit := {} ## what each of them shows when it runs
var _second := -1


func setup(found: Array, lift: Callable) -> void:
	var stopped := post(false)
	var going := post(true)
	for i in SPOTS.size():
		var at: Vector3 = SPOTS[i][0]
		at.y += lift.call(at)
		var node := _show(going if i in found else stopped, _facing(at, SPOTS[i][1]))
		_wall(node, Vector3(0.34, 3.0, 0.34))
		var hands: Array[Node3D] = []
		for kind in 3:
			hands.append(_pointer(node, kind))
		var key := MeshInstance3D.new()
		key.mesh = _key().to_mesh(CityMaterials.surface())
		key.position = Vector3(0, 1.16, -0.2)
		key.visibility_range_end = SIGHT
		node.add_child(key)
		hands.append(key)
		_hands[i] = hands
		if i in found:
			_running.append(node)
		else:
			_things[i] = node
		_show_time(i, 11, 11, 0)
	_lit = {"mesh": going}


func hand(number: int) -> Vector3:
	return super(number) + _things[number].global_basis.z * -0.3


func sign_place(number: int) -> Vector3:
	return _things[number].global_position + Vector3.UP * (FACE_Y + 0.9)


## It runs from now on.
func start(number: int) -> void:
	var node: MeshInstance3D = _things[number]
	_things.erase(number)
	node.mesh = _lit.mesh.to_mesh(CityMaterials.surface())
	_running.append(node)
	_second = -1
	var key: Node3D = _hands[number][3]
	key.create_tween().tween_property(key, "rotation:z", key.rotation.z + TAU * 2, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func turn_key(number: int) -> void:
	var key: Node3D = _hands[number][3]
	key.create_tween().tween_property(key, "rotation:z", key.rotation.z + PI, 0.25)


func _process(_delta: float) -> void:
	if _running.is_empty():
		return
	var now := Time.get_time_dict_from_system()
	if now.second == _second:
		return
	_second = now.second
	for number: int in _hands:
		if not _things.has(number):
			_show_time(number, now.hour, now.minute, now.second)


func _show_time(number: int, hour: int, minute: int, second: int) -> void:
	var hands: Array = _hands[number]
	var turns := [(hour % 12 + minute / 60.0) / 12.0, minute / 60.0, second / 60.0]
	for kind in 3:
		for side: Node3D in hands[kind].get_children():
			side.rotation.z = TAU * turns[kind]


## The hour, the minute or the second hand, turning about the middle of each of the two dials.
func _pointer(clock: Node3D, kind: int) -> Node3D:
	var pair := Node3D.new()
	pair.position.y = FACE_Y
	var k := CityMesh.new()
	k.kind = CityMesh.PLAIN
	var long: float = [0.19, 0.29, 0.31][kind]
	var wide: float = [0.045, 0.032, 0.012][kind]
	k.box(Transform3D.IDENTITY, 0, -0.04, 0, wide, long + 0.04, 0.008, [Color("22304a"), Color("22304a"), Color("e2543b")][kind])
	var mesh := k.to_mesh(CityMaterials.surface())
	for turned: float in [0.0, PI]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.basis = Basis(Vector3.UP, turned)
		node.position = node.basis * Vector3(0, 0, -0.155 - kind * 0.012)
		node.visibility_range_end = 40.0
		pair.add_child(node)
	clock.add_child(pair)
	return pair


static func _key() -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.METAL
	var brass := Color("e4b552")
	k.box(Transform3D.IDENTITY, 0, -0.022, 0.03, 0.044, 0.044, 0.2, brass)
	for s: float in [-1.0, 1.0]:
		k.box(Transform3D.IDENTITY, s * 0.1, -0.075, -0.07, 0.15, 0.15, 0.035, brass)
		k.box(Transform3D.IDENTITY, s * 0.1, -0.035, -0.074, 0.07, 0.07, 0.036, Color("8a6428"))
	return k


## Post, drum with two dials and a lamp on top: dull while it stands still, lit once it runs. Front is -Z.
static func post(running: bool) -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var iron := Color("2f5f73") if running else Color("56636b")
	var brass := Color("e4b552") if running else Color("9a8a62")
	k.cylinder(t, 0.26, 0.2, 0.16, 8, CityMesh.shade(iron, -0.3))
	k.cylinder(t.translated(Vector3(0, 0.16, 0)), 0.17, 0.13, 0.14, 8, brass)
	k.cylinder(t.translated(Vector3(0, 0.3, 0)), 0.085, 0.07, 1.98, 8, iron)
	k.box(t, 0, 0.96, 0, 0.34, 0.42, 0.26, iron) # the case of the spring, with the key on its front
	k.box(t, 0, 1.38, 0, 0.38, 0.04, 0.3, brass)
	k.cylinder(Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 1.16, -0.125)), 0.09, 0.08, 0.03, 10, brass)
	k.cylinder(t.translated(Vector3(0, 2.2, 0)), 0.09, 0.15, 0.08, 8, brass)
	var drum := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, FACE_Y, 0.13))
	k.cylinder(drum, DIAL + 0.06, DIAL + 0.06, 0.26, 20, iron)
	k.cylinder(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, FACE_Y, 0.12)), DIAL + 0.06, DIAL + 0.06, 0.01, 20, iron)
	k.kind = CityMesh.PLAIN
	var white := Color("fff6dc") if running else Color("cfcab8")
	for turned: float in [0.0, PI]:
		var side := Transform3D(Basis(Vector3.UP, turned), Vector3(0, FACE_Y, 0))
		k.cylinder(side * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0, -0.13)), DIAL, DIAL, 0.012, 20, white)
		for i in 12:
			k.box(side * Transform3D(Basis(Vector3.BACK, TAU * i / 12), Vector3.ZERO), 0, DIAL - 0.1, -0.145, 0.034 if i % 3 == 0 else 0.016, 0.075, 0.006, Color("22304a"))
	k.kind = CityMesh.PAINT
	k.cylinder(t.translated(Vector3(0, FACE_Y + DIAL + 0.05, 0)), 0.1, 0.06, 0.08, 8, brass)
	k.kind = CityMesh.NEON if running else CityMesh.PLAIN
	k.bead(Vector3(0, FACE_Y + DIAL + 0.2, 0), 0.085, Color("5fe0e6") if running else Color("6f7a80"))
	k.kind = CityMesh.PAINT
	k.contact(Vector3(0, 0.012, 0), 0.5)
	return k
