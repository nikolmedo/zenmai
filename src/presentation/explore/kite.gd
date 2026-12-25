class_name Kite
extends MeshInstance3D
## A kite on a string, flown by somebody who stands in the street. String, sail and tail are one mesh that swings
## about the hand, so the string never leaves it.

const REACH := Vector3(0, 6.3, -4.4) ## from the hand to the middle of the sail, before turning to the wind
const HAND := Vector3(0, -0.235, 0) ## in the frame of the forearm
const RED := Color("e2543b")
const CREAM := Color("f6ead2")
const STRING := Color("5c5866")

static var _shape: ArrayMesh

var _flyer: Npc
var _wind := 0.0 ## heading the kite is blown to, in radians
var _clock := 0.0


## Puts the string in the right hand of `flyer`; `degrees` is where the wind blows to, 0 for north, 90 for west.
func fly(flyer: Npc, degrees: float) -> void:
	_flyer = flyer
	_wind = deg_to_rad(degrees)
	if _shape == null:
		_shape = _build()
	mesh = _shape
	set_surface_override_material(0, Toon.material(Color.WHITE, {"outline": 2.0, "calm": 0.03}))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true # the flyer may turn to talk, the wind does not
	process_priority = 1 # after the body has taken its pose
	flyer.model.habit = 0
	flyer.add_child(self)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	var joints: Dictionary = _flyer.model.joints
	# The arm that holds the string is raised and gives a little with each pull.
	var pull := sin(_clock * 1.1) * 0.06
	# Turned away from the wind to talk, they hold it up at arm's length, or the string would run through it.
	var turned := smoothstep(0.7, 1.4, absf(angle_difference(_flyer.model.global_rotation.y, _wind)))
	joints.arm_r.rotation = Vector3(lerpf(1.05, 2.4, turned) + pull, 0, lerpf(0.12, 0.85, turned))
	joints.fore_r.rotation = Vector3(lerpf(0.75, 0.15, turned) - pull, 0, -0.1)
	var swing := sin(_clock * 0.7) * 0.07 + sin(_clock * 1.63 + 1.0) * 0.03
	var dip := sin(_clock * 0.9 + 2.0) * 0.035
	global_transform = Transform3D(Basis.from_euler(Vector3(dip, _wind + swing, swing * 0.5)), joints.fore_r.to_global(HAND))


static func _build() -> ArrayMesh:
	var kit := MeshKit.new()
	# The string sags a little under its own weight.
	var string := PackedVector3Array()
	var thin := PackedFloat32Array()
	for i in 13:
		var t := i / 12.0
		string.append(REACH * t + Vector3.DOWN * sin(t * PI) * 0.6)
		thin.append(0.003)
	kit.tube(string, thin, STRING)
	# The sail looks down at whoever holds it: four panels, sewn along the spars.
	var sail := Transform3D(Basis.looking_at(-REACH).rotated(Vector3.RIGHT, -0.6).scaled(Vector3.ONE * 1.3), REACH)
	var top := Vector2(0, 0.42)
	var low := Vector2(0, -0.68)
	var mast := Vector2(0, 0.1)
	for side: float in [1.0, -1.0]:
		var tip := Vector2(0.42 * side, 0.1)
		kit.plate(PackedVector2Array([mast, tip, top]), 0.02, RED if side > 0.0 else CREAM, sail, 1, 0.005)
		kit.plate(PackedVector2Array([mast, low, tip]), 0.02, CREAM if side > 0.0 else RED, sail, 1, 0.005)
	# The tail trails down the wind, with a bow every half metre.
	var tail := PackedVector3Array()
	var ribbon := PackedFloat32Array()
	var root := sail * Vector3(0, low.y, 0)
	for i in 17:
		var t := i / 16.0
		tail.append(root + Vector3(sin(t * 7.0) * 0.14 * t, -1.35 * t, -0.75 * t))
		ribbon.append(0.011)
	kit.tube(tail, ribbon, CREAM)
	for i in 3:
		var at := tail[5 + i * 5]
		var tint := RED if i % 2 == 0 else CREAM
		for side: float in [1.0, -1.0]:
			kit.ball(at + Vector3(0.065 * side, 0, 0), Vector3(0.065, 0.04, 0.02), tint, Vector3(0, 0, 18.0 * side), 8)
	return kit.to_mesh()
