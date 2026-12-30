class_name TideBell
extends StreetFinds
## An old bell on a timber frame under the clock tower, on the side the town never looks at. Green and seized until
## the four hollows cut in its frame are filled (`TownLife.seals`); from then on it rings, and flies its pennants.

const SPOT := Vector3(104.6, 0, 123.5)
const OUT := Vector3.LEFT ## the way its face looks: along the foot of the tower

var rung := false
var _bell := MeshInstance3D.new()
var _swing := 0.0


func setup(has_rung: bool, lift: Callable) -> void:
	var at := SPOT
	at.y += lift.call(at)
	var node := _show(frame(has_rung), _facing(at, OUT))
	_wall(node, Vector3(1.5, 2.3, 0.3))
	_bell.position = Vector3(0, 1.98, 0)
	_bell.visibility_range_end = SIGHT
	node.add_child(_bell)
	_things[0] = node
	rung = has_rung
	_bell.mesh = bell(rung).to_mesh(CityMaterials.surface())
	set_process(false)


func sign_place(number: int) -> Vector3:
	return hand(number) + Vector3.UP * 2.75


## Sets it swinging. The first time it also comes clean and the pennants go up.
func ring() -> void:
	if not rung:
		rung = true
		_bell.mesh = bell(true).to_mesh(CityMaterials.surface())
		(_things[0] as MeshInstance3D).mesh = frame(true).to_mesh(CityMaterials.surface())
	_swing = 1.0
	Audio.play_at("bell_tide", SPOT + Vector3(0, 2.0, 0), 60.0, 10.0, -1.0)
	set_process(true)


func _process(delta: float) -> void:
	_swing = maxf(_swing - delta * 0.28, 0.0)
	_bell.rotation.x = sin(Time.get_ticks_msec() * 0.007) * 0.5 * _swing * _swing
	if _swing <= 0.0:
		set_process(false)


## Two posts and a beam, with four hollows cut in the beam: a fish, a spade, an eye and a hand. Front is -Z.
static func frame(filled: bool) -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var wood := Color("6b4a32")
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.68, 0, 0, 0.16, 2.3, 0.16, wood)
		k.box(t, s * 0.68, 0, 0, 0.3, 0.14, 0.3, Color("b9b6b4"))
		k.contact(Vector3(s * 0.68, 0.012, 0), 0.3)
	k.box(t, 0, 2.14, 0, 1.9, 0.18, 0.2, wood)
	k.box(t, 0, 2.32, 0, 2.1, 0.07, 0.3, CityMesh.shade(wood, -0.25))
	k.cylinder(t.translated(Vector3(0, 1.98, 0)), 0.02, 0.02, 0.18, 6, Color("2f3a44"))
	var seals: Array[Color] = [Color("2f9fa8"), Color("c9984a"), Color("f6ead2"), Color("e2543b")]
	for i in 4:
		var x := -0.6 + i * 0.4
		k.box(t, x, 2.17, -0.1, 0.17, 0.12, 0.012, Color("2a1d14"))
		if filled:
			k.kind = CityMesh.NEON
			k.box(t, x, 2.185, -0.108, 0.13, 0.09, 0.012, seals[i])
			k.kind = CityMesh.PAINT
	if filled:
		# A line of pennants from the beam down to a stake, as on a boat dressed for a feast.
		var top := Vector3(0.95, 2.36, 0)
		var foot := Vector3(3.3, 0.0, 0.5)
		k.strut(top, foot + Vector3.UP * 0.5, 0.012, 0.012, Color("f6ead2"))
		k.cylinder(t.translated(foot), 0.03, 0.03, 0.55, 6, wood)
		k.kind = CityMesh.PLAIN
		for i in 6:
			var at := top.lerp(foot + Vector3.UP * 0.5, (i + 0.6) / 6.6)
			k.box(Transform3D(Basis(Vector3.UP, -0.21), at), 0, -0.2, 0, 0.16, 0.2, 0.006, seals[i % 4])
		k.kind = CityMesh.PAINT
	return k


## The bell itself, hung from its crown: green with salt, or the bronze it was cast in. Its top is at the origin.
static func bell(clean: bool) -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.METAL
	var bronze := Color("d9a854") if clean else Color("5f8f7c")
	var dark := CityMesh.shade(bronze, -0.3)
	var t := Transform3D.IDENTITY
	k.cylinder(t.translated(Vector3(0, -0.12, 0)), 0.06, 0.05, 0.12, 8, dark)
	k.cylinder(t.translated(Vector3(0, -0.3, 0)), 0.2, 0.12, 0.18, 12, bronze)
	k.cylinder(t.translated(Vector3(0, -0.62, 0)), 0.3, 0.2, 0.32, 12, bronze)
	k.cylinder(t.translated(Vector3(0, -0.7, 0)), 0.36, 0.3, 0.08, 12, dark)
	# The hollow of the mouth, for whoever looks up from the steps below.
	k.under(t.translated(Vector3(0, -0.62, 0)), 0.3, CityMesh.shade(dark, -0.3))
	k.cylinder(t.translated(Vector3(0, -0.82, 0)), 0.035, 0.035, 0.3, 6, Color("2f3a44"))
	k.bead(Vector3(0, -0.84, 0), 0.07, Color("2f3a44"))
	return k
