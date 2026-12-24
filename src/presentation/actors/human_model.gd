class_name HumanModel
extends ActorRig
## Stylised person, 1.6 m tall, front -Z. Looks are described by the dictionary documented in docs/DESIGN.md.

const CLOTH := {"outline": 2.0, "calm": 0.035, "rim": 0.12}
## The highlight is painted on the locks: specular would break it into scales.
const HAIR := {"outline": 2.0, "calm": 0.05, "rim": 0.25}
const HIPS_Y := 0.8

const DEFAULT_LOOK := {
	"skin": "f2c9a5", "hair_color": "4a3328", "top_color": "34508c", "bottom_color": "3c4466", "shoes_color": "e2543b",
	"hair": "short", "top": "jacket", "hat": "none", "accessory": "none",
	"bottom": "trousers", "build": "young",
}
## Body types: overall scale, head scale, shoulder width.
const BUILDS := {"child": [0.76, 1.36, 0.94], "young": [0.985, 1.1, 1.0], "adult": [1.06, 1.02, 1.08], "elder": [0.97, 1.08, 1.0]}

## Contact points of a bicycle, in metres for a body of scale 1. Cyclist builds the bike around them.
const SADDLE := Vector3(0, 0.86, 0.2) ## hip joint when seated
const CRANK := Vector3(0, 0.29, -0.02)
const CRANK_R := 0.15
const GRIP := Vector3(0.2, 0.97, -0.3)
## Height of the board above the ground under the feet, for a bench and for a low step.
const SEATS := {"sit": 0.37, "perch": 0.3}
## From the middle of the seat to where the knees must be so that the calves clear its front edge.
const KNEES := 0.38
## Seconds between changes of posture while idle.
const HOLD := 13.0

## Forces one idle posture (0 to 4) for previews; -1 picks by seed.
var habit := -1

## Garment and body type, for previews and checks.
var outfit := ""
var dressed := {} ## the whole look this body was built with

var _habits: Array[int] = [0]
var _stoop := 0.0
## Skirts and long coats need the legs closer together.
var _full_skirt := false


## Dressed townsperson for any number: same seed, same person. Uses every outfit, body type and age.
static func townsperson(person: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = person * 7919 + 17
	var pick := func(options: Array) -> Variant: return options[rng.randi() % options.size()]
	var age: String = ["young", "adult", "child", "adult", "elder", "young"][absi(person) % 6]
	var hues: Array = pick.call([["3f7fb0", "3c4466", "e2543b"], ["d9654a", "46506a", "f6ead2"], ["5f9a62", "7a6a58", "8a5a3c"], ["8f6bb0", "2d3454", "f6ead2"], ["e0a23c", "3f5668", "3a3a48"], ["c9d4dc", "34508c", "e2543b"], ["2f8f96", "c9b391", "8a5a3c"], ["b8566e", "4a4038", "f6ead2"]])
	var top: String = pick.call({"child": ["tshirt", "tshirt", "jacket"], "young": ["tshirt", "jacket", "uniform", "haori"], "adult": ["blazer", "blazer", "tshirt", "haori", "apron"], "elder": ["haori", "haori", "apron", "blazer"]}[age])
	return {
		"skin": pick.call(["f6d7b8", "f0c8a0", "d9a377", "b57b50", "8c5a3a"]),
		"hair": pick.call(["short", "long", "ponytail", "bun", "spiky", "buzz"]),
		"hair_color": pick.call(["d8d5da", "a9a6b4", "8d8a99"] if age == "elder" else ["2b2a3a", "4a3328", "6b4028", "2b2f52", "b0713a", "1f2430"]),
		"top": top, "top_color": hues[0], "bottom_color": hues[1], "shoes_color": hues[2],
		"bottom": pick.call({"child": ["short", "short", "skirt"], "young": ["trousers", "short", "skirt"], "adult": ["trousers", "trousers", "skirt"], "elder": ["trousers"]}[age]) if top in ["tshirt", "jacket", "uniform"] else "trousers",
		"hat": pick.call(["none", "none", "none", "none", "cap", "straw_hat"]),
		"accessory": pick.call(["none", "none", "backpack", "glasses", "scarf"]),
		"build": age,
	}


## Builds the meshes of a look without a node. Safe on a worker thread.
static func prepare(look: Dictionary) -> void:
	HumanParts.meshes(DEFAULT_LOOK.merged(look, true))


func build(look: Dictionary) -> void:
	_clear()
	var full := DEFAULT_LOOK.merged(look, true)
	dressed = full
	var m := HumanParts.meshes(full)
	var cloth := Toon.material(Color.WHITE, CLOTH)
	var rig := _joint("rig", self, Vector3.ZERO)
	var frame: Array = BUILDS.get(full.build, BUILDS.young)
	outfit = "%s_%s_%s" % [full.top, full.bottom, full.build]
	_stoop = 5.0 if full.build == "elder" else 0.0
	_full_skirt = full.bottom == "skirt" or full.top in ["haori", "blazer"]
	rig.scale = Vector3.ONE * frame[0]
	# Weight shift, looking around, hands behind the back; pockets and crossed arms need close-fitting clothes.
	_habits = [0, 3, 4]
	if full.top != "haori":
		_habits.append(2)
	if full.top in ["jacket", "tshirt"] and full.bottom != "skirt":
		_habits.append_array([1, 1])
	var hips := _joint("hips", rig, Vector3(0, HIPS_Y, 0))
	var chest := _joint("chest", hips, Vector3(0, 0.03, 0))
	var head := _joint("head", chest, Vector3(0, 0.45, 0))
	head.scale = Vector3.ONE * frame[1]
	_mesh(hips, m.pelvis, cloth)
	_mesh(chest, m.torso, cloth).scale.x = frame[2]
	# Head and hair cast through a small hidden ball, so no stray shadow ever falls on the face.
	_mesh(head, m.head, cloth, Vector3.ZERO, false)
	_mesh(head, m.hair, Toon.material(Color.WHITE, HAIR), Vector3.ZERO, false)
	_mesh(head, HumanParts.shadow_ball(), cloth).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for side: String in ["r", "l"]:
		var s := 1.0 if side == "r" else -1.0
		var thigh := _joint("thigh_" + side, hips, Vector3(0.078 * s, -0.02, 0))
		var shin := _joint("shin_" + side, thigh, Vector3(0, -0.36, 0))
		_mesh(thigh, m["thigh_" + side], cloth)
		_mesh(shin, m["shin_" + side], cloth)
		var arm := _joint("arm_" + side, chest, Vector3(0.144 * s * frame[2], 0.345, 0))
		var fore := _joint("fore_" + side, arm, Vector3(0, -0.215, 0))
		_mesh(arm, m["upper_" + side], cloth)
		_mesh(fore, m["fore_" + side], cloth)
	if m.skirt.get_surface_count() > 0:
		_mesh(_joint("skirt", hips, Vector3(0, 0.03, 0)), m.skirt, cloth)
	_apply(1.0)


func _anims() -> PackedStringArray:
	return ["idle", "move", "jump", "walk", "run", "talk", "wave", "cheer", "sit", "perch", "ride"]


func _durations() -> Dictionary:
	return {"wave": 1.9, "cheer": 1.6}


func _sustained() -> PackedStringArray:
	return ["cheer"]


func _pose(name_: String, t: float) -> void:
	var life := t + _seed
	var air := 0.0
	_pair("arm", 0, 0, 7)
	_turn("chest", -_stoop)
	_turn("head", _stoop * 0.7)
	_pair("arm", _stoop)
	_pair("fore", 14, 0, -4)
	match name_:
		"idle":
			_idle(life)
		"move":
			_blend = 34.0
			var go := smoothstep(0.05, 1.5, pace)
			var fast := smoothstep(3.3, 6.0, pace)
			_partly(1.0 - go, func() -> void: _idle(life))
			_partly(go, func() -> void:
				var step := lerpf(lerpf(19.0, 29.0, smoothstep(0.9, 3.0, pace)), 45.0, fast)
				_stride(stride, step, lerpf(38.0, 84.0, fast), step * lerpf(0.7, 0.92, fast), lerpf(2.5, 12.0, fast))
				_pair("fore", lerpf(5.0, 66.0, fast), 0, lerpf(1.0, -8.0, fast))
				_turn("head", 8.0 * fast))
			air = absf(cos(stride)) * 0.055 * fast
			_turn("rig", 0, 0, bank)
			_turn("head", 0, bank * 1.2, -bank * 0.6)
			_crouch(squash)
		"jump":
			_blend = 17.0
			_airborne(clampf(rise / 6.0, -1.3, 1.0), smoothstep(1.0, 5.0, pace))
			_turn("rig", 0, 0, bank * 0.5)
			return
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
		"sit", "perch":
			_breathe(life)
			_sit(SEATS[name_])
			_turn("chest", -6.0 + sin(life * 0.6) * 2.0)
			_turn("head", 5.0 + sin(life * 1.1) * 3.0, sin(life * 0.37) * 22.0)
			_pair("arm", 32, 0, 6)
			_pair("fore", 34, 0, -14)
			return
		"ride":
			_ride(life)
			return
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
	_turn("skirt", maxf(_spin.get("thigh_r", Vector3.ZERO).x, _spin.get("thigh_l", Vector3.ZERO).x) * 180.0 / PI * (0.3 if _full_skirt else 0.9))


## Metres covered by one full cycle, both steps: long strides when running.
func _cycle(speed: float) -> float:
	return remap(speed, 1.2, 3.0, 1.35, 1.95) if speed < 3.0 else minf(remap(speed, 3.0, 6.8, 1.95, 3.7), 3.9)


## Knees and hips give, arms fall back for balance. Also the push before a jump.
func _crouch(amount: float) -> void:
	_pair("thigh", 46.0 * amount)
	_pair("shin", -84.0 * amount)
	_turn("chest", -20.0 * amount)
	_turn("head", 13.0 * amount)
	_pair("arm", -26.0 * amount, 0, 9.0 * amount)
	_pair("fore", 16.0 * amount)


## Push off, gather at the top, reach for the ground. `v` runs from 1 going up to -1 coming down;
## with a run-up (`run`) the legs split like a hurdle, on the spot they tuck together.
func _airborne(v: float, run: float) -> void:
	var up := maxf(v, 0.0)
	var down := maxf(-v, 0.0)
	# The tuck starts well before the highest point and opens again to meet the ground.
	var top := 1.0 - smoothstep(0.15, 1.0, absf(v))
	var lead := "r" if sin(stride) >= 0.0 else "l"
	var rear := "l" if lead == "r" else "r"
	_turn("rig", lerpf(1.5, -12.0, run) + 5.0 * down)
	_turn("chest", 4.0 * up - 9.0 * top - 5.0 * down)
	_turn("head", 7.0 * up + 2.0 * top - 9.0 * down)
	_turn("thigh_" + lead, lerpf(6.0, 26.0, run) * up + 72.0 * top + 27.0 * down)
	_turn("shin_" + lead, lerpf(-10.0, -34.0, run) * up - 98.0 * top - 20.0 * down)
	_turn("thigh_" + rear, lerpf(-6.0, -20.0, run) * up + lerpf(54.0, -20.0, run) * top + lerpf(18.0, 4.0, run) * down)
	_turn("shin_" + rear, -14.0 * up - 84.0 * top - 24.0 * down)
	# Arms throw the body up, then open for balance.
	_turn("arm_" + rear, lerpf(150.0, 92.0, run) * up + lerpf(42.0, 46.0, run) * top + 14.0 * down)
	_turn("arm_" + lead, lerpf(140.0, -12.0, run) * up + lerpf(36.0, -22.0, run) * top + 4.0 * down)
	_pair("arm", 0, 0, 6.0 * up + 26.0 * top + 48.0 * down)
	_pair("fore", 18.0 * up + 30.0 * top + 12.0 * down)
	_pair("thigh", 0, 0, 3.0)


## Standing about: a posture held for a while, then an unhurried change to another one. The seed decides which.
func _idle(life: float) -> void:
	_breathe(life)
	var turn := floori(life / HOLD)
	var change := smoothstep(0.0, 0.075, life / HOLD - turn)
	if change < 1.0:
		_partly(1.0 - change, _posture.bind(_pick(turn - 1), life))
	_partly(change, _posture.bind(_pick(turn), life))


func _pick(turn: int) -> int:
	return habit if habit >= 0 else _habits[absi(hash(Vector2(_seed, turn))) % _habits.size()]


func _posture(which: int, life: float) -> void:
	_contrapposto()
	_turn("head", sin(life * 0.9) * 1.5, sin(life * 0.43) * 9.0, -3)
	match which:
		1: # Hands in the pockets, shoulders a little up.
			_turn("arm_r", -13, 0, 9)
			_turn("arm_l", -24, 0, 12)
			_turn("fore_r", 12, 0, -28)
			_turn("fore_l", 10, 0, 27)
			_turn("head", 3)
		2: # Arms crossed, right one on top.
			_turn("chest", 3)
			_turn("arm_r", 41, 0, -4)
			_turn("arm_l", 22, 0, 0)
			_turn("fore_r", 47, 0, -76)
			_turn("fore_l", 50, 0, 76)
			_turn("head", -2, 0, 2)
		3: # Looks around, the shoulders follow late.
			var look := sin(life * 0.55) + 0.35 * sin(life * 1.3)
			_turn("head", 3.0 * cos(life * 0.7), look * 30.0)
			_turn("chest", 0, sin(life * 0.55 - 0.5) * 9.0)
			_turn("arm_l", 2, 0, -5)
			_turn("fore_l", 22.0, 0, 8)
		4: # Hands held behind the back.
			_turn("chest", 4)
			_turn("arm_r", -24, 0, 6)
			_turn("arm_l", -34, 0, -8)
			_turn("fore_r", -20, 0, -50)
			_turn("fore_l", -20, 0, 50)
			_turn("head", 2)


## Puts the body on a board `high` metres up. The thighs slope to bring the feet to the ground; short legs dangle.
func _sit(high: float) -> void:
	var size: float = joints.rig.scale.y
	var slope := asin(clampf((high + 0.075 * size - 0.42 * size) / (0.36 * size), -0.4, 0.13))
	var lift := 90.0 - rad_to_deg(slope)
	_move("rig", Vector3(0, high + (0.095 - HIPS_Y) * size, minf(0.0, 0.36 * size * cos(slope) - KNEES)))
	_pair("thigh", lift, 0, 3)
	_pair("shin", -lift, 0, -3)
	# Skirts and aprons lie flat over the lap instead of hanging through the seat.
	if joints.has("skirt"):
		var hugs := "skirt" in outfit
		joints.skirt.scale = Vector3(0.74, 1.18, 0.41) if hugs else Vector3(0.9, 1.0, 0.42)
		_move("skirt", Vector3(0, -0.047 if hugs else 0.0, 0))
		_turn("skirt", lift)


## Seated on a bicycle with the feet on the pedals; `stride` is the crank angle, 0 with the right pedal up.
func _ride(life: float) -> void:
	_blend = 60.0
	var size: float = joints.rig.scale.y
	_spin.clear()
	_shift.clear()
	_move("rig", Vector3(0, SADDLE.y - HIPS_Y, SADDLE.z) * size)
	var lean := 30.0 + _stoop * 0.5
	_turn("chest", -lean, 0, sin(stride) * 1.5)
	_turn("head", lean - 6.0, sin(life * 0.5) * 8.0, -sin(stride) * 1.0)
	for side: String in ["r", "l"]:
		var k := 1.0 if side == "r" else -1.0
		var pedal := CRANK + Vector3(0, cos(stride), -sin(stride)) * CRANK_R * k + Vector3(0, 0.015, 0)
		# The ball of the foot sits ahead of the shin, hence the 10.8 degrees.
		var leg := _bend(pedal - SADDLE + Vector3(0, 0.02, 0), 0.36, 0.4276)
		_turn("thigh_" + side, leg.x, 0, k * 1.5)
		_turn("shin_" + side, leg.y - 10.8)
		var tilt := deg_to_rad(lean)
		var shoulder := SADDLE + Vector3(0, 0.03 + 0.345 * cos(tilt), -0.345 * sin(tilt))
		var arm := _bend(GRIP - shoulder, 0.215, 0.215, -1.0)
		_turn("arm_" + side, arm.x + lean, 0, k * 9.0)
		_turn("fore_" + side, arm.y, 0, k * -5.0)


## Two-bone reach in the side plane towards `to`: degrees for the upper bone and, relative to it, the lower one.
## `fold` 1 bends like a knee, -1 like an elbow.
static func _bend(to: Vector3, a: float, b: float, fold := 1.0) -> Vector2:
	var d := clampf(Vector2(to.y, to.z).length(), absf(a - b) + 0.01, a + b - 0.002)
	var aim := atan2(-to.z, -to.y)
	var upper := aim + fold * acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var lower := aim - fold * acos(clampf((b * b + d * d - a * a) / (2.0 * b * d), -1.0, 1.0))
	return Vector2(rad_to_deg(upper), rad_to_deg(lower - upper))


## Weight on the right leg, left knee loose; shoulders counter the hips.
func _contrapposto() -> void:
	_move("hips", Vector3(0.03, 0, 0))
	_turn("hips", 0, -3, 2)
	_turn("chest", 0, 4, -3.5)
	_turn("thigh_r", 0, 0, -4)
	_turn("shin_r", -1)
	_turn("thigh_l", 6 if _full_skirt else 15, 16, -8 if _full_skirt else -17)
	_turn("shin_l", -10 if _full_skirt else -24, 0, 2 if _full_skirt else 6)
	_turn("arm_r", -4, 0, 2)
	_turn("fore_r", 7)
	_turn("arm_l", 5, 0, 1)
	_turn("fore_l", 10)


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
	# Weight: the pelvis drops towards the swinging leg, the chest gives on each footfall and the head stays level.
	var fall := cos(w * 2.0 - 0.5)
	_turn("hips", 0, 0, cos(w) * 3.0)
	_turn("chest", -1.8 * fall, 0, -cos(w) * 4.0)
	_turn("head", 1.8 * fall, s * 6.0, cos(w))
	for side: String in ["r", "l"]:
		var k := 1.0 if side == "r" else -1.0
		_turn("thigh_" + side, s * k * leg + lean)
		_turn("shin_" + side, -maxf(cos(w) * k, 0.0) * knee - maxf(-s * k, 0.0) * knee * 0.35 - 4.0)
		_turn("arm_" + side, -s * k * arm, 0, 0.5 - fall * 1.2)
		# Forearms trail the upper arm.
		_turn("fore_" + side, -sin(w - 0.7) * k * arm * 0.45)
