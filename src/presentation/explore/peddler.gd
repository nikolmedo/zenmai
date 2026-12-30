class_name Peddler
extends StreetFinds
## A man with a handcart who takes board stamps and never ryo. `Tides.peddler` says at which of these corners he
## stands this tide, if he came at all; he packs up and sets up only where nobody is looking.

const NAME := "Peddler Shio"
## Where the cart stands and the way it faces, in the order `Tides.peddler` counts them: only ever add at the end.
const SPOTS: Array[Array] = [
	[Vector3(64.0, 0, 83.0), Vector3.FORWARD], [Vector3(-86.0, 0, -50.0), Vector3.BACK],
	[Vector3(113.2, 0, 109.6), Vector3.LEFT], [Vector3(-84.0, 0, 84.0), Vector3.FORWARD],
	[Vector3(29.0, 12.0, -105.5), Vector3.LEFT],
]

var place := -1 ## where he is now, which is not where he should be while somebody watches
var man := Npc.new()
var _cart: MeshInstance3D
var _scene: ExploreScene


func setup(scene: ExploreScene, want: int) -> void:
	_scene = scene
	_cart = _show(cart(), Transform3D.IDENTITY)
	_wall(_cart, Vector3(1.5, 1.2, 0.95))
	add_child(man)
	man.lift = scene.city.lift
	man.setup(NAME, DialogueBox.OFFSTAGE[NAME])
	man.room = scene._room
	man.watched = scene._watched
	man.sight = INF # seen from as far as his cart, or the long lens shows it with nobody there
	_move(want)


## Called now and then with the corner he should be at: he goes when neither that one nor his own is watched,
## from however far: a lens may have been on it a moment ago.
func update(want: int) -> void:
	if want == place:
		return
	for spot: int in [place, want]:
		if spot >= 0 and _scene._watched(SPOTS[spot][0], INF, 5.0):
			return
	_move(want)


func hand(number: int) -> Vector3:
	return man.global_position if number == 0 else super(number)


func sign_place(_number: int) -> Vector3:
	return man.global_position + Vector3.UP * 2.25


func _move(want: int) -> void:
	place = want
	_cart.visible = want >= 0
	for body in _cart.get_children():
		body.process_mode = Node.PROCESS_MODE_INHERIT if want >= 0 else Node.PROCESS_MODE_DISABLED
	man.stand_by()
	_things.clear()
	if want < 0:
		return
	var at: Vector3 = SPOTS[want][0]
	var out: Vector3 = SPOTS[want][1]
	at.y += _scene.city.lift.call(at)
	_cart.transform = _facing(at, out)
	man.global_position = at + out.cross(Vector3.UP) * -1.3 + out * 0.1
	man.face(man.global_position + out * 4.0, true)
	man.arrive()
	_things[0] = _cart


## A handcart with two spoked wheels, a tray of jars and oddments under a striped awning, and a pennant on a pole.
## Front is -Z; the shafts point back.
static func cart() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var wood := Color("8a5a3c")
	var dark := CityMesh.shade(wood, -0.3)
	var across := Basis(Vector3.BACK, PI / 2)
	for s: float in [-1.0, 1.0]:
		k.cylinder(Transform3D(across, Vector3(s * 0.66 + 0.04, 0.4, 0)), 0.4, 0.4, 0.08, 14, dark)
		k.cylinder(Transform3D(across, Vector3(s * 0.71 + 0.04, 0.4, 0)), 0.1, 0.1, 0.1, 8, Color("d9a854"))
		k.contact(Vector3(s * 0.66, 0.012, 0), 0.34)
		k.strut(Vector3(s * 0.5, 0.62, 0.42), Vector3(s * 0.5, 0.74, 1.25), 0.03, 0.03, dark)
		k.strut(Vector3(s * 0.5, 0.6, -0.4), Vector3(s * 0.5, 0.0, -0.46), 0.03, 0.03, dark)
		for z: float in [-0.4, 0.4]:
			k.strut(Vector3(s * 0.56, 0.7, z), Vector3(s * 0.56, 1.92 + (0.12 if z > 0 else 0.0), z), 0.022, 0.022, dark)
	k.box(t, 0, 0.56, 0, 1.2, 0.1, 0.9, wood)
	k.box(t, 0, 0.66, 0.43, 1.2, 0.16, 0.04, dark)
	k.box(t, 0, 0.66, -0.43, 1.2, 0.07, 0.04, dark)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.58, 0.66, 0, 0.04, 0.16, 0.9, dark)
	# The awning, in two cloths.
	k.kind = CityMesh.PLAIN
	var slope := Basis(Vector3.RIGHT, -0.14)
	for i in 6:
		k.beam(Transform3D(slope, Vector3(-0.55 + i * 0.22, 1.99, 0)), Vector3(0.22, 0.025, 1.1), Color("e8c15a") if i % 2 == 0 else Color("2f6f78"))
	# What he sells: jars of dye, a bottle, a coil of line, a tin.
	var jars: Array[Color] = [Color("e8c15a"), Color("d94f6a"), Color("2e3d3a"), Color("5fb8d8"), Color("b9c4a8")]
	for i in jars.size():
		k.cylinder(t.translated(Vector3(-0.44 + i * 0.2, 0.66, -0.2)), 0.07, 0.07, 0.16, 8, jars[i])
		k.cylinder(t.translated(Vector3(-0.44 + i * 0.2, 0.82, -0.2)), 0.05, 0.05, 0.03, 8, Color("f6ead2"))
	k.cylinder(t.translated(Vector3(-0.36, 0.66, 0.16)), 0.06, 0.06, 0.2, 8, Color("3f8f6a"))
	k.cylinder(t.translated(Vector3(-0.36, 0.86, 0.16)), 0.025, 0.025, 0.09, 6, Color("3f8f6a"))
	k.cylinder(t.translated(Vector3(0.0, 0.66, 0.14)), 0.13, 0.13, 0.06, 10, Color("f6ead2"))
	k.box(t, 0.36, 0.66, 0.14, 0.24, 0.12, 0.18, Color("3f6f86"))
	# The pole, with the pennant he is known by.
	k.kind = CityMesh.PAINT
	k.strut(Vector3(-0.56, 0.7, 0.4), Vector3(-0.56, 2.9, 0.4), 0.025, 0.02, dark)
	k.kind = CityMesh.PLAIN
	k.box(t, -0.33, 2.56, 0.4, 0.44, 0.3, 0.012, Color("e2543b"))
	k.box(t, -0.33, 2.66, 0.393, 0.2, 0.1, 0.012, Color("fff6dc"))
	k.kind = CityMesh.PAINT
	return k
