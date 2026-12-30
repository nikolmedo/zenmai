class_name FishingSpots
extends StreetFinds
## Posts with a hand line wound on them, where the water is deep enough to cast it. What bites depends on the water,
## the tide and the spot (`Tides`), and each post gives up a few fish before the tide has to turn.

## The foot of each post and the way to the water, in the order of `Tides.SPOTS`: only ever add at the end.
const SPOTS: Array[Array] = [
	[Vector3(-80.3, 0.05, 114.2), Vector3.BACK], [Vector3(-32.3, 0.05, 114.2), Vector3.BACK],
	[Vector3(40.6, 0, 90.6), Vector3.BACK], [Vector3(100.0, 0, 124.4), Vector3.BACK],
	[Vector3(-11.6, 0, -50.2), Vector3.LEFT], [Vector3(9.6, 0, 20.0), Vector3.LEFT],
	[Vector3(15.0, 0, 70.0), Vector3.LEFT],
]
const CAST := 3.6 ## meters out the float falls

var _float := MeshInstance3D.new()
var _thread := MeshInstance3D.new()
var _dial: ReelLine
var _spot := -1
var _hand := Vector3.ZERO
var _time := 0.0


func setup(lift: Callable) -> void:
	var skin := post()
	for i in SPOTS.size():
		var at: Vector3 = SPOTS[i][0]
		at.y += lift.call(at)
		var node := _show(skin, _facing(at, SPOTS[i][1]))
		_wall(node, Vector3(0.24, 1.0, 0.24))
		_things[i] = node
	_float.mesh = _bobber().to_mesh(CityMaterials.surface())
	var line := CityMesh.new()
	line.kind = CityMesh.PLAIN
	line.box(Transform3D.IDENTITY, 0, -0.005, 0, 0.01, 0.01, 1.0, Color("f6ead2"))
	_thread.mesh = line.to_mesh(CityMaterials.surface())
	for node: MeshInstance3D in [_float, _thread]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.hide()
		add_child(node)
	set_process(false)


func sign_place(number: int) -> Vector3:
	return hand(number) + Vector3.UP * 2.35


## Where the float falls when the line is cast from that post.
func water(number: int) -> Vector3:
	var far: Vector3 = hand(number) + SPOTS[number][1] * CAST
	far.y = CityLayout.WATER_Y
	return far


## Puts the float in the water off that post, with the line coming from `from`: it moves as `dial` is played.
func cast(number: int, dial: ReelLine, from: Vector3) -> void:
	_spot = number
	_dial = dial
	_hand = from
	_time = 0.0
	_float.show()
	_thread.show()
	set_process(true)
	_process(0.0)


func stow() -> void:
	_dial = null
	_float.hide()
	_thread.hide()
	set_process(false)


func _process(delta: float) -> void:
	if not is_instance_valid(_dial):
		stow()
		return
	_time += delta
	var out: Vector3 = SPOTS[_spot][1]
	var at := water(_spot)
	if _dial.phase == ReelLine.Phase.FIGHT and _dial.reel != null:
		# The fish drags it about, and it comes in as the line does.
		var running := _dial.reel.mood == Reel.Mood.RUN
		var side := out.cross(Vector3.UP)
		at -= out * (CAST - 1.3) * (1.0 - clampf(_dial.reel.line / 1.05, 0.0, 1.0))
		at += side * sin(_time * (11.0 if running else 2.4)) * (0.45 if running else 0.1)
	at.y += 0.03 + sin(_time * 2.2) * 0.025 - _dial.dip * 0.17
	_float.global_position = at
	var along := at - _hand
	_thread.global_transform = Transform3D(Basis.looking_at(along, Vector3.UP).scaled(Vector3(1, 1, along.length())), _hand + along * 0.5)


## A mooring post with the line on a spool, a tin for the catch and a painted fish on top. Front is -Z.
static func post() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var wood := Color("8a5a3c")
	var teal := Color("2f9fa8")
	k.cylinder(t, 0.085, 0.07, 1.0, 8, wood)
	k.cylinder(t.translated(Vector3(0, 1.0, 0)), 0.095, 0.095, 0.045, 8, Color("f6ead2"))
	# The spool, across the post, and the line wound on it.
	var across := Basis(Vector3.FORWARD, PI / 2)
	k.cylinder(Transform3D(across, Vector3(-0.16, 0.7, -0.02)), 0.035, 0.035, 0.32, 8, CityMesh.shade(wood, -0.3))
	k.cylinder(Transform3D(across, Vector3(-0.115, 0.7, -0.02)), 0.085, 0.085, 0.23, 10, Color("e6d9b0"))
	for s: float in [-1.0, 1.0]:
		k.cylinder(Transform3D(across, Vector3(s * 0.125 - 0.01, 0.7, -0.02)), 0.11, 0.11, 0.02, 10, CityMesh.shade(wood, 0.15))
	# The fish, up on an iron rod where it is seen from across the street: its nose to the left of whoever faces the water.
	k.cylinder(t.translated(Vector3(0, 1.04, 0)), 0.014, 0.014, 0.72, 6, Color("2f3a44"))
	k.box(t, -0.03, 1.74, 0, 0.36, 0.18, 0.026, teal)
	k.box(t, -0.245, 1.77, 0, 0.08, 0.12, 0.026, teal)
	k.box(t, 0.2, 1.75, 0, 0.12, 0.16, 0.026, CityMesh.shade(teal, -0.25))
	k.box(t, -0.03, 1.765, 0, 0.2, 0.05, 0.03, Color("f6ead2"))
	for s: float in [-1.0, 1.0]:
		k.box(t, -0.19, 1.85, s * 0.015, 0.034, 0.034, 0.004, Color("fff6dc"))
	k.kind = CityMesh.METAL
	k.cylinder(t.translated(Vector3(0.27, 0, 0.12)), 0.1, 0.13, 0.22, 10, Color("9aa7b0"))
	k.cylinder(t.translated(Vector3(0.27, 0.2, 0.12)), 0.11, 0.11, 0.012, 10, Color("4f7f96"))
	k.kind = CityMesh.PAINT
	k.contact(Vector3(0, 0.012, 0), 0.34)
	k.contact(Vector3(0.27, 0.012, 0.12), 0.2)
	return k


static func _bobber() -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.PLAIN
	k.ball(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), Vector3(0.16, 0.18, 0.16), 8, 5, Color("fff6dc"), Color("e2543b"))
	k.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), 0.012, 0.012, 0.14, 5, Color("e2543b"))
	return k
