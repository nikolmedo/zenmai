class_name HumanModel
extends ActorRig
## Stylised person, 1.6 m tall, front -Z. Looks are described by the dictionary documented in docs/DESIGN.md.

const CLOTH := {"outline": 2.0, "rim": 0.12}
const HAIR := {"gloss": 0.45, "outline": 2.0, "rim": 0.2}
const HIPS_Y := 0.8
## Bigger head on a slightly shorter body, still 1.6 m overall.
const BODY_SCALE := 0.945
const HEAD_SCALE := 1.27

const DEFAULT_LOOK := {
	"skin": "f2c9a5", "hair_color": "4a3328", "top_color": "34508c", "bottom_color": "3c4466", "shoes_color": "e2543b",
	"hair": "corto", "top": "campera", "hat": "ninguno", "accessory": "ninguno",
}


func build(look: Dictionary) -> void:
	_clear()
	var full := DEFAULT_LOOK.merged(look, true)
	var m := HumanParts.meshes(full)
	var cloth := Toon.material(Color.WHITE, CLOTH)
	var rig := _joint("rig", self, Vector3.ZERO)
	rig.scale = Vector3.ONE * BODY_SCALE
	var hips := _joint("hips", rig, Vector3(0, HIPS_Y, 0))
	var chest := _joint("chest", hips, Vector3(0, 0.03, 0))
	var head := _joint("head", chest, Vector3(0, 0.45, 0))
	head.scale = Vector3.ONE * HEAD_SCALE
	_mesh(hips, m.pelvis, cloth)
	_mesh(chest, m.torso, cloth)
	_mesh(head, m.head, cloth)
	# Hair and hats keep their shadow off the face, so features read under any brim.
	_mesh(head, m.hair, Toon.material(Color.WHITE, HAIR)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: String in ["r", "l"]:
		var s := 1.0 if side == "r" else -1.0
		var thigh := _joint("thigh_" + side, hips, Vector3(0.078 * s, -0.02, 0))
		var shin := _joint("shin_" + side, thigh, Vector3(0, -0.36, 0))
		_mesh(thigh, m["thigh_" + side], cloth)
		_mesh(shin, m["shin_" + side], cloth)
		var arm := _joint("arm_" + side, chest, Vector3(0.15 * s, 0.355, 0))
		var fore := _joint("fore_" + side, arm, Vector3(0, -0.215, 0))
		_mesh(arm, m["upper_" + side], cloth)
		_mesh(fore, m["fore_" + side], cloth)
	if m.skirt.get_surface_count() > 0:
		_mesh(_joint("skirt", hips, Vector3(0, 0.03, 0)), m.skirt, cloth)
	_apply(1.0)


func _anims() -> PackedStringArray:
	return ["idle", "walk", "run", "talk", "wave", "cheer"]


func _durations() -> Dictionary:
	return {"wave": 1.9, "cheer": 1.6}


func _sustained() -> PackedStringArray:
	return ["cheer"]


func _pose(name_: String, t: float) -> void:
	var life := t + _seed
	var air := 0.0
	_pair("arm", 0, 0, 12)
	_pair("fore", 20, 0, -6)
	match name_:
		"idle":
			_breathe(life)
			_contrapposto()
			_turn("head", sin(life * 0.9) * 1.5, sin(life * 0.43) * 9.0, -3)
		"walk":
			_blend = 20.0
			_stride(t * 8.0, 27.0, 38.0, 24.0, 3.0)
			_pair("fore", 8)
		"run":
			_blend = 24.0
			_stride(t * 12.5, 46.0, 82.0, 46.0, 13.0)
			air = absf(cos(t * 12.5)) * 0.05
			_pair("fore", 66)
			_turn("head", 9)
		"talk":
			_blend = 10.0
			_breathe(life)
			_contrapposto()
			var beat := sin(life * 2.6)
			_turn("head", sin(life * 5.2) * 3.0, sin(life * 1.3) * 6.0, beat * 3.0)
			_turn("arm_r", 24.0 + beat * 9.0, 0, 5)
			_turn("fore_r", 62.0 + sin(life * 5.2 + 0.6) * 15.0, 0, 16.0 * beat)
			_turn("arm_l", 8.0 + maxf(-beat, 0.0) * 14.0)
			_turn("fore_l", 16.0 + maxf(-beat, 0.0) * 44.0)
		"wave":
			_blend = 16.0
			_breathe(life)
			_turn("chest", 0, 0, 3)
			_turn("head", 3, 0, -7)
			_turn("arm_r", 8, 0, 122)
			_turn("fore_r", -6, 0, 26.0 + sin(t * 13.0) * 24.0)
		"cheer":
			_blend = 20.0
			var hop := fmod(t, 0.8) / 0.8
			var rise := maxf(sin(hop * TAU * 0.7 - 0.7), 0.0)
			var press := 1.0 - smoothstep(0.0, 0.22, hop) + smoothstep(0.88, 1.0, hop)
			air = 0.15 * rise
			_turn("chest", 5.0 * rise - 5.0 * press)
			_turn("head", 11.0 * rise, 0, sin(t * 7.8) * 4.0)
			_pair("arm", 6, 0, 134.0 + 14.0 * rise)
			_pair("fore", 4.0 + 28.0 * press, 0, 8.0)
			_pair("thigh", 22.0 * press + 8.0 * rise)
			_pair("shin", -42.0 * press - 40.0 * rise)
	_plant(HIPS_Y - 0.02, 0.36, 0.42, 0.13, 0.08, air)
	_turn("skirt", maxf(_spin.get("thigh_r", Vector3.ZERO).x, _spin.get("thigh_l", Vector3.ZERO).x) * 180.0 / PI * 0.9)


## Weight on the right leg, left knee loose; shoulders counter the hips.
func _contrapposto() -> void:
	_move("hips", Vector3(0.03, 0, 0))
	_turn("hips", 0, -3, 2)
	_turn("chest", 0, 4, -3.5)
	_turn("thigh_r", 0, 0, -4)
	_turn("shin_r", -1)
	_turn("thigh_l", 15, 16, -17)
	_turn("shin_l", -24, 0, 6)
	_turn("arm_r", -5, 0, 5)
	_turn("fore_r", 10)
	_turn("arm_l", 6, 0, 1)
	_turn("fore_l", 14)


func _breathe(life: float) -> void:
	var breath := sin(life * 1.9)
	_move("chest", Vector3(0, breath * 0.003, 0))
	_turn("chest", breath * 0.9, sin(life * 0.5) * 2.0)
	_pair("arm", breath * 1.5, 0, breath)


func _stride(w: float, leg: float, knee: float, arm: float, lean: float) -> void:
	var s := sin(w)
	_turn("rig", -lean)
	_turn("hips", 0, s * 6.0)
	_turn("chest", 0, -s * 12.0)
	_turn("head", 0, s * 6.0)
	for side: String in ["r", "l"]:
		var k := 1.0 if side == "r" else -1.0
		_turn("thigh_" + side, s * k * leg + lean)
		_turn("shin_" + side, -maxf(cos(w) * k, 0.0) * knee - maxf(-s * k, 0.0) * knee * 0.35 - 4.0)
		_turn("arm_" + side, -s * k * arm)
