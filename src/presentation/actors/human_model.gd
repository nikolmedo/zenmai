class_name HumanModel
extends ActorRig
## Stylized person, 1.6 m tall, front -Z. Looks are described by the dictionary documented in docs/DESIGN.md.

const PRESSED := {"arm": 0.010, "leg": 0.022} ## meters the flesh inside a bent joint comes out, see _bend_limbs()
const GIVES := 0.18 ## how much of the swing of a thigh its cloth takes back, see _bend_limbs()
const CLOTH := {"rim": 0.26, "weave": 0.42, "outline": 0.75, "calm": 0.03, "ink": Color("241d28")}
const HEAD := {"rim": 0.22, "weave": 0.0, "outline": 0.55, "calm": 0.03, "ink": Color("472d26")}
const HAIR := {"rim": 0.28, "sheen": 0.72, "outline": 0.70, "calm": 0.03, "ink": Color("1e1824")}
const WATCH_GLOW := {"glow": 1.65, "rim": 0.45}
const HIPS_Y := 0.8

const DEFAULT_LOOK := {
	"skin": "f2c9a5", "hair_color": "4a3328", "top_color": "34508c", "bottom_color": "3c4466", "shoes_color": "e2543b",
	"hair": "short", "top": "jacket", "hat": "none", "accessory": "none",
	"bottom": "trousers", "build": "young", "body": "",
	"face": 0, "beard": "none", "accent": "e2543b", "pattern": 0, "shoes": "trainers", "hold": "none", "height": 1.0, "girth": 1.0,
}
## Who steps out of the workshop when a new game changes nothing.
const START_LOOK := {"skin": "f0c8a0", "body": "m", "hair": "short", "hair_color": "5c3824", "top": "jacket", "top_color": "e2543b",
	"bottom_color": "34405c", "shoes_color": "f6ead2", "hat": "none", "accessory": "backpack"}
## Body types: overall scale, head scale, width of the shoulders, of the hips and of the limbs, degrees of stoop.
## Bones keep their length whatever the build: seats, bicycles and the ground are reached with them.
## The shape of the trunk is HumanParts._figure().
const BUILDS := {
	"child": [0.80, 0.96, 0.94, 0.95, 0.95, 0.0],
	"young": [1.03, 0.88, 1.01, 0.98, 0.97, 0.0],
	"adult": [1.08, 0.86, 1.04, 1.00, 1.01, 0.0],
	"athletic": [1.06, 0.87, 1.08, 1.03, 1.10, 0.0],
	"sturdy": [1.06, 0.87, 1.09, 1.06, 1.07, 0.0],
	"elder": [0.93, 0.86, 0.96, 1.03, 0.95, 14.0],
}
## Contact points of a bicycle, in meters for a body of scale 1. Cyclist builds the bike around them.
const SADDLE := Vector3(0, 0.86, 0.2) ## hip joint when seated
const CRANK := Vector3(0, 0.29, -0.02)
const CRANK_R := 0.15
const GRIP := Vector3(0.2, 0.97, -0.3)
## Height of the board above the ground under the feet, for a bench and for a low step.
const SEATS := {"sit": 0.37, "perch": 0.3}
## From the middle of the seat to where the knees must be so that the calves clear its front edge.
const KNEES := 0.38
## From the knee to the ball of the foot, which sits ahead of the shin by an angle.
const BALL := 0.4276
const BALL_TILT := 0.1885
## From the feet of somebody leaning back to the wall behind them.
const LEAN := 0.34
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
var _skirt: Skeleton3D ## the one it wears, if any, see _hang_skirt()
var _coat: Skeleton3D ## of a haori, which hangs in the same way
var _hem: Skeleton3D ## of a shirt that hangs free, see _hang_hem()
var _hem_up := false
var _limbs: Array[Dictionary] = [] ## arms and legs, see _bend_limbs()
var _hold := "none" ## what the hands carry, see HumanParts._held()
var _mirrored := false ## stands with the weight on the other leg
var _standing := false ## the pose of this frame has its feet on the floor, see _stand()
var _hop := 0.0 ## meters that pose is lifted off the floor on purpose
var _air := 0.0 ## the same, eased
var _grip := 0.0 ## how far the body has settled back on the floor after a jump or a seat, 0 to 1

## Nobody blinks for a picture: previews compare the same faces.
static var still := false
var _visage: MeshInstance3D ## the head, which shows how somebody feels
var _beaming := false ## laughs with the eyes closed, and opens them now and then to look
var _merry := false ## whether they laugh by themselves now and then
var _held := false ## while a pose is set at once, see snap()
var _mood := Vector4.ZERO ## what it was last told, see _feel()

var _shoe := Vector2.ZERO
## How far the hips stand out to the side and the back stands out behind in what is worn, in the meters of a
## body of scale 1: where a hand may rest without going into either.
var _hip_out := 0.15
var _back_out := 0.1

static var _treads := {} ## outline of every kind of shoe, and the lowest point of it for each way it is tilted


## Dressed townsperson for any number: same seed, same person. Uses every outfit, body type and age.
static func townsperson(person: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = person * 7919 + 17
	var pick := func(options: Array) -> Variant: return options[rng.randi() % options.size()]
	var age: String = ["young", "adult", "child", "adult", "elder", "young"][absi(person) % 6]
	var fem := (absi(person) % 2) == 1
	var hues: Array = pick.call([
		["3f7fb0", "3c4466", "e2543b"], ["d9654a", "46506a", "f6ead2"], ["5f9a62", "7a6a58", "8a5a3c"],
		["8f6bb0", "2d3454", "f6ead2"], ["e0a23c", "3f5668", "3a3a48"], ["c9d4dc", "34508c", "e2543b"],
		["2f8f96", "c9b391", "8a5a3c"], ["b8566e", "4a4038", "f6ead2"], ["5b6e58", "383c48", "c8a87a"],
		["c97848", "35445c", "f4f5f8"], ["49587a", "7a6a56", "3b2f2a"], ["d8a88c", "3d465a", "e8dfd0"],
	])
	var top: String = pick.call({
		"child": ["tshirt", "hoodie", "jacket", "tshirt"],
		"young": ["tshirt", "jacket", "hoodie", "uniform", "haori", "vest"],
		"adult": ["blazer", "blazer", "jacket", "hoodie", "vest", "tshirt", "haori", "apron"],
		"elder": ["haori", "haori", "apron", "blazer", "vest"],
	}[age])
	var look := {
		"skin": pick.call(["f6d7b8", "f0c8a0", "d9a377", "b57b50", "8c5a3a"]),
		"hair": pick.call(["long", "ponytail", "bun", "bob", "braid", "short"] if fem else ["short", "spiky", "buzz", "parted", "curls", "short"]),
		"hair_color": pick.call(["d8d5da", "a9a6b4", "8d8a99"] if age == "elder" else ["2b2a3a", "4a3328", "6b4028", "2b2f52", "b0713a", "1f2430"]),
		"top": top, "top_color": hues[0], "bottom_color": hues[1], "shoes_color": hues[2],
		"bottom": pick.call({"child": ["short", "short", "skirt"], "young": ["trousers", "short", "skirt"] if fem else ["trousers", "trousers", "short"], "adult": ["trousers", "trousers", "skirt"] if fem else ["trousers"], "elder": ["trousers"]}[age]) if top in ["tshirt", "jacket", "hoodie", "vest", "uniform"] else "trousers",
		"hat": pick.call(["none", "none", "none", "none", "cap", "straw_hat"]),
		"accessory": pick.call(["none", "none", "backpack", "glasses", "scarf"]),
		"build": age, "body": "f" if fem else "m",
	}
	# Drawn after the rest, so whoever a number stood for keeps their clothes and colors.
	look.face = rng.randi() % HumanParts.TOWN_FACES
	look.accent = pick.call(["e2543b", "e2543b", "2f7f8c", "e0a23c", "4d6fb0", "5f8f4e", "8a4f7d", "505c44"])
	look.pattern = rng.randi() % {"tshirt": 4, "jacket": 3, "haori": 3, "blazer": 2}.get(top, 1)
	look.shoes = pick.call({"child": ["trainers"], "young": ["trainers", "hightops", "boots"], "adult": ["loafers", "boots", "trainers"], "elder": ["loafers", "loafers", "trainers"]}[age])
	if age in ["young", "adult"] and look.bottom in ["trousers", "short"] and rng.randf() < 0.25:
		look.cargo = true
	if age == "young" and top in ["jacket", "hoodie", "tshirt"] and rng.randf() < 0.22:
		look.belt = "pouch"
	look.height = rng.randf_range(0.95, 1.05)
	look.girth = {"child": rng.randf_range(0.95, 1.07), "young": rng.randf_range(0.92, 1.05), "adult": rng.randf_range(0.93, 1.17), "elder": rng.randf_range(0.93, 1.16)}[age]
	if rng.randf() < 0.42:
		look.hair = pick.call(["bun", "bob", "parted", "braid"] if fem else (["parted", "parted", "curls", "buzz"] if age == "elder" else ["parted", "curls", "short", "spiky"]))
	if not fem and age in ["adult", "elder"] and look.hair in ["short", "buzz", "parted", "spiky", "curls"] and rng.randf() < 0.45:
		look.beard = pick.call(["mustache", "full"])
	if look.accessory == "none" and age != "child" and rng.randf() < 0.3:
		look.accessory = "satchel"
	look.hold = pick.call(["none", "none", "none", "none", "phone", "phone", "bag", "cup"] if age != "child" else ["none"])
	# The broadest of the grown-ups are built that way all over.
	if age == "adult" and look.girth > 1.05:
		look.build = "sturdy"
	return look


## Resolves the body archetype ("f" feminine, "m" masculine), inferring naturally for older saves or un-annotated looks.
static func body_of(look: Dictionary) -> String:
	var b: String = look.get("body", "")
	if b == "f" or b == "m":
		return b
	if look.get("beard", "none") != "none":
		return "m"
	if look.get("bottom", "trousers") == "skirt" or look.get("hair", "short") in ["wavy", "long", "ponytail", "bun", "bob", "braid"] or look.get("earrings", "") != "":
		return "f"
	return "m"


## The look with everything it leaves out filled in, build and body included.
static func complete(look: Dictionary) -> Dictionary:
	var out := DEFAULT_LOOK.merged(look, true)
	out.body = body_of(out)
	return out


## Builds the meshes and face texture of a look without a node. Safe on a worker thread.
static func prepare(look: Dictionary) -> void:
	var full := complete(look)
	HumanParts.meshes(full)
	HumanFace.prepare(full)


## How build, body archetype, and girth stretch the parts of a body: trunk, pelvis, legs, and hip joint spacing.
static func proportions(look: Dictionary) -> Dictionary:
	var frame: Array = BUILDS.get(look.build, BUILDS.young)
	var fem: bool = body_of(look) == "f" and String(look.build) != "child"
	var girth: float = look.girth
	var wide: float = float(frame[2]) * (girth if String(look.build) not in ["sturdy", "athletic"] else lerpf(1.0, girth, 0.4))
	var deep: float = lerpf(1.0, girth, 0.8)
	var thick: float = lerpf(1.0, girth, 0.85) * lerpf(1.0, float(frame[4]), 0.8) # legs as broad as the hips they leave
	var pelv_x: float = deep * float(frame[3])
	var pelv_z: float = deep * lerpf(1.0, float(frame[3]), 0.55)
	return {
		"trunk": Vector3(wide, 1.0, deep * lerpf(1.0, float(frame[3]), 0.45)),
		"pelvis": Vector3(pelv_x, 1.0, pelv_z),
		"leg": Vector3(thick, 1.0, thick),
		"hip": 0.066 * float(frame[3]) * (1.0 if fem else 1.0),
	}


## The joint of a shoulder on a trunk of HumanBody.TRUNK, before it is made wider or narrower.
static func socket(fem: bool) -> Vector3:
	return Vector3(0.114 if fem else 0.132, 0.332, 0.002)


func build(look: Dictionary) -> void:
	_clear()
	var full := complete(look)
	dressed = full
	var fem: bool = body_of(full) == "f" and String(full.build) != "child"
	var m := HumanParts.meshes(full)
	var cloth := Toon.human_material(0, CLOTH)
	var head_opts := HEAD.merged({"face_tex": HumanFace.texture(full), "face_key": HumanFace.key_of(full),
		"fringe": 0.0 if full.hair in ["buzz", "parted", "curls", "wavy"] else 1.0}, true).merged(HumanFace.manner(full), true)
	var head_mat := Toon.human_material(1, head_opts)
	var pale: bool = Color(full.hair_color).get_luminance() > 0.55 # black lines between white locks read as stripes
	var hair_opts := HAIR.merged({"ink": Color("85808f") if pale else HAIR.ink, "sheen": 0.10 if full.hair == "buzz" else HAIR.sheen}, true)
	var hair_mat := Toon.human_material(2, hair_opts)
	var rig := _joint("rig", self, Vector3.ZERO)
	var frame: Array = BUILDS.get(full.build, BUILDS.young)
	outfit = "%s_%s_%s" % [full.top, full.bottom, full.build]
	_stoop = frame[5]
	_full_skirt = full.bottom == "skirt" or full.top in ["haori", "blazer", "apron"]
	_limbs.clear()
	rig.scale = Vector3.ONE * frame[0] * full.height
	# Weight shift and looking around; pockets and crossed arms need close-fitting clothes.
	_habits = [0, 3]
	if full.top != "haori":
		_habits.append(2)
	if full.top in ["jacket", "tshirt"] and full.bottom != "skirt":
		_habits.append_array([1, 1])
	if full.top != "haori":
		_habits.append_array([5, 6])
	match full.build:
		"elder": # hands behind the back more often than not, and nobody else: on the young it looks like waiting to be told off
			_habits.assign([4, 4, 0, 3, 5] if full.top != "haori" else [4, 4, 0, 3])
			if full.accessory == "backpack": # no room for the hands behind a pack
				_habits.assign([0, 3, 5] if full.top != "haori" else [0, 3])
		"sturdy":
			_habits.erase(1)
		"child":
			_habits.erase(6)
	_hold = full.hold
	if _hold != "none":
		_habits.assign({"phone": [7, 7, 7, 3], "tablet": [7, 7, 7, 3], "cup": [8, 8, 8, 3], "bag": [0, 3, 0], "lantern": [0, 3, 0]}[_hold])
	# Half the town rests on the left leg. Hands that carry something keep their side, and so do those that would
	# reach for the chin through the braid on the left shoulder.
	_mirrored = _hold == "none" and full.hair != "braid" and _seed > PI
	var hips := _joint("hips", rig, Vector3(0, HIPS_Y, 0))
	var chest := _joint("chest", hips, Vector3(0, 0.03, 0))
	var head := _joint("head", chest, Vector3(0, 0.432, -0.0016 * _stoop))
	head.scale = Vector3.ONE * frame[1]
	var size := proportions(full)
	var arm_scale: float = float(frame[4])
	var limb := Vector3(arm_scale, 1.0, arm_scale)
	var leg: Vector3 = size.leg
	var trunk := HumanBody.trunk(body_of(full), full.build)
	_hip_out = maxf(size.hip + 0.073 * leg.x, (HumanBody.row(trunk, -0.04)[1] + 0.02) * size.trunk.x)
	_back_out = (HumanBody.row(trunk, 0.02)[3] + (0.034 if full.top in ["haori", "hoodie"] else 0.022)) * size.trunk.z * (1.12 if full.build in ["sturdy", "elder"] else 1.0)
	_mesh(hips, m.pelvis, cloth).scale = size.pelvis
	# Head and hair cast through a small hidden ball, so no stray shadow ever falls on the face.
	_visage = _mesh(head, m.head, head_mat, Vector3.ZERO, false)
	_mood = Vector4.ZERO
	_merry = HumanFace.manner(full).open_mouth
	_beaming = full.face == 7
	_mesh(head, m.hair, hair_mat, Vector3.ZERO, false)
	_mesh(head, HumanParts.shadow_ball(), cloth).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for side: String in ["r", "l"]:
		var s := 1.0 if side == "r" else -1.0
		var thigh := _joint("thigh_" + side, hips, Vector3(size.hip * s, -0.02, 0))
		var shin := _joint("shin_" + side, thigh, Vector3(0, -0.36, 0))
		_limb(thigh, shin, m["leg_" + side], m["foot_" + side], cloth, leg, Vector3(lerpf(1.0, leg.x, 0.82), 1.0, lerpf(1.0, leg.z, 0.82)))
		_limbs[-1].gives = full.bottom != "skirt" and not full.top in ["haori", "apron"] and not full.get("crop", false)
		_limbs[-1].pressed = PRESSED.leg
		var on_trunk := socket(fem) * Vector3(s, 1.0, 1.0)
		var arm := _joint("arm_" + side, chest, on_trunk * Vector3(lerpf(frame[2], size.trunk.x, 0.85) * HumanParts.shoulder_of(full.build), 1.0, 1.0))
		var fore := _joint("fore_" + side, arm, Vector3(0, -0.215, 0))
		_limb(arm, fore, m["arm_" + side], m["hand_" + side], cloth, limb, limb)
		_sew(arm, limb, on_trunk, size.trunk)
	_hem = null
	_coat = null
	_hem_up = false
	if HumanParts.hangs_free(full):
		_hem = Skeleton3D.new()
		chest.add_child(_hem)
		var binds := Skin.new()
		for id: String in ["chest", "thigh_r", "thigh_l"]:
			_hem.add_bone(id)
			var from: Vector3 = Vector3.ZERO if id == "chest" else joints[id].position - chest.position
			binds.add_bind(binds.get_bind_count(), Transform3D(Basis.IDENTITY, -from) * Transform3D(Basis.from_scale(size.trunk), Vector3.ZERO))
		_hem.set_bone_pose(1, Transform3D(Basis.IDENTITY, joints.thigh_r.position - chest.position))
		_hem.set_bone_pose(2, Transform3D(Basis.IDENTITY, joints.thigh_l.position - chest.position))
		var shirt := _mesh(_hem, m.torso, cloth)
		shirt.skin = binds
		shirt.skeleton = NodePath("..")
	elif full.top == "haori":
		_coat = _hanging(m.torso, cloth, size.trunk, ["thigh_r", "thigh_l", "thigh_r", "thigh_l"])
	else:
		_mesh(chest, m.torso, cloth).scale = size.trunk
	if full.get("watch", false) and full.get("watch_style", "") not in ["dark", "none"] and not full.get("wristbands", false):
		_mesh(joints.fore_l, HumanParts.watch_glow(), Toon.material(Color("5fe0e6"), WATCH_GLOW), Vector3.ZERO, false).scale = limb
	if m.apron.get_surface_count() > 0:
		_mesh(_joint("apron", hips, Vector3(0, 0.03, 0)), m.apron, cloth).scale = Vector3.ONE if _lapped() else size.pelvis
	_skirt = null
	if m.skirt.get_surface_count() > 0:
		_skirt = _hanging(m.skirt, cloth)
	if _hold == "bag":
		_mesh(_joint("bag", joints.fore_l, Vector3(0, -0.235, 0)), m.held, cloth)
	elif _hold == "lantern":
		var hung := _joint("bag", joints.fore_l, Vector3(0, -0.235, 0))
		_mesh(hung, HumanParts.lantern(), cloth)
		_mesh(hung, KarakuriParts.kokoro(), Toon.material(Color("ffc765"), KarakuriModel.GLASS), Vector3(0, -0.168, 0), false).scale = Vector3(0.048, 0.054, 0.055)
	elif _hold != "none":
		_mesh(joints.fore_r, m.held, cloth)
	_apply(1.0)


## An apron built for sitting comes already bent over these very thighs.
func _lapped() -> bool:
	return dressed.top == "apron" and HumanParts.sits(dressed)


func _anims() -> PackedStringArray:
	return ["idle", "move", "jump", "walk", "run", "talk", "wave", "cheer", "sit", "perch", "lean", "ride"]


func _durations() -> Dictionary:
	return {"wave": 1.9, "cheer": 1.6}


func _sustained() -> PackedStringArray:
	return ["cheer"]


func _pose(name_: String, t: float) -> void:
	var life := t * (0.6 if _stoop > 0.0 else 1.0) + _seed
	var air := 0.0
	_pair("arm", 0, 0, 7.5)
	_turn("chest", -_stoop)
	_turn("head", _stoop * 0.7)
	_pair("arm", _stoop)
	_pair("fore", 9, 0, -2)
	if _stoop > 0.0 and name_ in ["idle", "move", "talk", "wave", "walk"]: # old knees never quite straighten
		_pair("thigh", 7)
		_pair("shin", -13)
	match name_:
		"idle":
			_idle(life)
		"move":
			_blend = 34.0
			var go := smoothstep(0.05, 1.5, pace)
			var fast := smoothstep(3.3, 6.0, pace)
			var on_stairs := gait.on if gait else 0.0
			_partly(1.0 - go, func() -> void: _idle(life))
			_partly(go, func() -> void:
				var step := lerpf(lerpf(19.0, 29.0, smoothstep(0.9, 3.0, pace)), 45.0, fast)
				var lean := lerpf(2.5, 12.0, fast) * lerpf(1.0, 0.4, on_stairs)
				_stride(stride, step, lerpf(38.0, 84.0, fast), step * lerpf(0.7, 0.92, fast), lean)
				_pair("fore", lerpf(5.0, 66.0, fast), 0, lerpf(1.0, -8.0, fast))
				_turn("head", 8.0 * fast)
				_carry(life))
			air = absf(cos(stride)) * 0.055 * fast * (1.0 - on_stairs)
			_lean_into_steps()
			_turn("rig", 0, 0, bank * lerpf(1.0, 0.35, on_stairs))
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
			# Elbow out at the height of the shoulder and turned back, so that bending it brings the hand up beside the
			# head with the palm to the front. The forearm does the waving; the elbow only gives a little, late.
			var much := _keys(t, [0.0, 0.0, 0.25, 1.0, 1.45, 1.0, 1.9, 0.0])
			_spin.arm_r = Vector3(deg_to_rad(76.0 - _stoop), 0, deg_to_rad(74.0 + sin(t * 11.0 - 0.8) * 4.0 * much))
			_spin.fore_r = Vector3(deg_to_rad(84.0 + sin(t * 11.0) * 25.0 * much), 0, 0)
		"sit", "perch":
			_breathe(life)
			_sit(SEATS[name_])
			_settle(life)
			return
		"ride":
			_ride(life)
			return
		"lean":
			_lean(life)
			_stand()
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
	if joints.has("bag"): # hangs straight down whatever the arm does
		for id: String in ["rig", "chest", "arm_l", "fore_l"]:
			_spin.bag = _spin.get("bag", Vector3.ZERO) - _spin.get(id, Vector3.ZERO)
	_stand(air)
	_turn("apron", maxf(_spin.get("thigh_r", Vector3.ZERO).x, _spin.get("thigh_l", Vector3.ZERO).x) * 180.0 / PI * (0.3 if _full_skirt else 0.9))


## This pose stands on its feet, or `air` meters above them.
func _stand(air := 0.0) -> void:
	_standing = true
	_hop = air


## Whoever stands is set down on the lowest point of their shoes, measured on the joints as they are after easing:
## the angles a pose asks for are still some frames ahead of the ones on screen. Whoever is sitting down keeps to their
## seat, but not with their shoes through the floor while the knees are still on their way.
func _apply(weight: float) -> void:
	if joints.is_empty():
		return
	_feel(weight)
	var rig: Node3D = joints.rig
	var before := rig.position.y
	_standing = false
	super(weight)
	_bend_limbs()
	_hang_hem()
	_hang_skirt()
	if not _standing:
		_grip = 0.0
		_air = 0.0
		if not SEATS.has(anim):
			return
	var seat := rig.position.y
	rig.position.y = 0.0
	var floor_y := -minf(_sole("r", rig.transform * joints.hips.transform), _sole("l", rig.transform * joints.hips.transform))
	if not _standing:
		rig.position.y = maxf(seat, floor_y)
		return
	_grip = lerpf(_grip, 1.0, weight)
	_air = lerpf(_air, _hop, weight)
	rig.position.y = maxf(lerpf(before, floor_y + _air, _grip), floor_y)


## Set in a pose for a portrait, which is drawn once and kept: not in the middle of a blink or of a laugh.
func snap(name_: String, time: float) -> void:
	_held = true
	super(name_, time)
	_held = false


## The face lives on its own clock: everybody blinks now and then, twice at times, lifts the brows when talking, and
## closes the eyes on a laugh. A face that has not changed is not told again.
func _feel(weight: float) -> void:
	if _visage == null:
		return
	var now := Time.get_ticks_msec() * 0.001 + _seed * 9.7
	var every := 3.1 + fmod(_seed * 1.7, 1.9)
	var beat := fmod(now, every)
	var twice := int(now / every) % 4 == 0
	var blink := 1.0 - smoothstep(0.05, 0.10, absf(beat - 0.10))
	if twice:
		blink = maxf(blink, 1.0 - smoothstep(0.05, 0.10, absf(beat - 0.38)))
	var calm := still or _held
	if calm:
		blink = 0.0
	var to := Vector4(blink, 0.0, 0.0, 0.0)
	if _beaming and anim != "talk" and (calm or fmod(now, 9.0) > 3.4): # whoever talks to you looks at you
		to = Vector4(1.0, 1.0, 0.0, 0.12)
	match anim:
		"idle":
			to.w += 0.30 * sin(now * 0.7) + 0.15 * sin(now * 1.9)
			if _merry and not calm and fmod(now, 17.0) < 1.5: # something made them laugh
				to = Vector4(1.0, 1.0, 0.0, 0.6)
		"talk":
			var words := smoothstep(-0.55, 0.2, sin(now * 1.45) + 0.4 * sin(now * 0.63)) # and a breath between them
			to.z = clampf(0.42 + 0.40 * sin(now * 15.0) + 0.30 * sin(now * 9.3 + 1.0), 0.0, 1.0) * words
			to.w = 0.55 * sin(now * 1.3) + 0.35 * sin(now * 2.9)
		"wave", "cheer":
			to = Vector4(1.0, 1.0, 0.0, 0.7)
	var ease := clampf(weight * 1.6, 0.0, 1.0)
	var next := Vector4(to.x if to.y == 0.0 and _mood.y < 0.05 else lerpf(_mood.x, to.x, ease), lerpf(_mood.y, to.y, ease), lerpf(_mood.z, to.z, ease), lerpf(_mood.w, to.w, ease * 0.4))
	if next.distance_squared_to(_mood) > 0.0001:
		_mood = next
		_visage.set_instance_shader_parameter("mood", next)


## For a picture of some joints alone, the shoes or a bust: a limb is one piece, so the half that is left out goes into
## the elbow or the knee. Lasts until the figure moves.
func show_halves(shown: Array) -> void:
	for limb in _limbs:
		var frame: Skeleton3D = limb.frame
		var joint := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), limb.second.position)
		var upper: bool = joints.find_key(limb.first) in shown
		var lower: bool = joints.find_key(limb.second) in shown
		frame.visible = upper or lower
		if not upper:
			frame.set_bone_pose(0, joint)
		if not lower:
			frame.set_bone_pose(2, joint)


## Height of the lowest point of a shoe, for hips that stand at `hips`.
func _sole(side: String, hips: Transform3D) -> float:
	return _tread(side, hips * joints["thigh_" + side].transform * joints["shin_" + side].transform)


## The same for a shin that stands at `shin`.
func _tread(side: String, shin: Transform3D) -> float:
	const STEP := 0.05 # radians between the tilts whose lowest point is remembered
	var part: MeshInstance3D = joints["shin_" + side].get_child(0)
	var at := shin * part.transform
	var up := Vector3(at.basis.x.y, at.basis.y.y, at.basis.z.y)
	var out := Vector3(1.0 if side == "r" else -1.0, 1, 1) # left shoes mirror right ones
	var way := (up * out).normalized()
	var kind: String = dressed.shoes
	if not _treads.has(kind):
		var low := PackedVector3Array()
		for p: Vector3 in (part.mesh.create_convex_shape(true, false) as ConvexPolygonShape3D).points:
			if p.y < -0.3:
				low.append(p * out)
		_treads[kind] = {"outline": low}
	var known: Dictionary = _treads[kind]
	# A flat sole goes from its heel to its toe at once, so the tilts on all four sides of this one are asked.
	var lean := Vector2(atan2(way.z, way.y), asin(clampf(way.x, -1.0, 1.0))) / STEP
	var lowest := INF
	for i in 4:
		var tilt := Vector2i(floori(lean.x) + i % 2, floori(lean.y) + i / 2)
		if not known.has(tilt):
			var turn := Vector3(sin(tilt.y * STEP), cos(tilt.y * STEP) * cos(tilt.x * STEP), cos(tilt.y * STEP) * sin(tilt.x * STEP))
			var least := INF
			for p: Vector3 in known.outline:
				if p.dot(turn) < least:
					least = p.dot(turn)
					known[tilt] = p
		lowest = minf(lowest, (known[tilt] * out).dot(up))
	return at.origin.y + lowest


## Meters covered by one full cycle, both steps: long strides when running.
func _cycle(speed: float) -> float:
	return remap(speed, 1.2, 3.0, 1.35, 1.95) if speed < 3.0 else minf(remap(speed, 3.0, 6.8, 1.95, 3.7), 3.9)


## Up a stair the body bends forward from the hips; down it, back a little, with an eye on the steps.
func _lean_into_steps() -> void:
	if gait == null or gait.climb == 0.0:
		return
	var up := maxf(gait.climb, 0.0)
	var down := maxf(-gait.climb, 0.0)
	_turn("chest", -17.0 * up + 3.0 * down)
	_turn("head", 9.0 * up - 22.0 * down)
	_pair("arm", 9.0 * up, 0, 5.0 * down)
	_pair("fore", 16.0 * up + 10.0 * down)


func leg() -> float:
	return (0.36 + BALL) * joints.rig.scale.y


func hip_drop() -> float:
	return 0.02 * joints.rig.scale.y


func gauge() -> float:
	return joints.thigh_r.position.x * joints.rig.scale.x


func shoe() -> Vector2:
	if _shoe == Vector2.ZERO:
		_shoe = _measure_shoe(joints.shin_r.get_child(0).mesh, -BALL * sin(BALL_TILT), joints.rig.scale.x)
	return _shoe


func sole(side: String) -> Vector3:
	var shin: Transform3D = joints["shin_" + side].global_transform
	var at := shin * Vector3(0, -BALL * cos(BALL_TILT), -BALL * sin(BALL_TILT))
	at.y = _tread(side, shin)
	return at


func put_foot(side: String, at: Vector3, weight: float, _swing: float) -> void:
	var thigh: Node3D = joints["thigh_" + side]
	var shin: Node3D = joints["shin_" + side]
	var goal := sole(side).lerp(at, weight)
	var into := (joints.hips as Node3D).global_transform.affine_inverse()
	var lift_y := 0.0
	# The shoe is one piece with the shin: once it is seen how that tilts it, its lowest point is put on the step.
	for attempt in 3:
		var to := (into * (goal + Vector3.UP * lift_y) - thigh.position).limit_length((0.36 + BALL) * 0.985)
		var ik := _leg_ik(to, 0.36, BALL)
		thigh.basis = ik[0]
		shin.basis = Basis(Vector3.RIGHT, ik[1] - BALL_TILT)
		var off := goal.y - _tread(side, shin.global_transform)
		if absf(off) < 0.002:
			break
		lift_y = clampf(lift_y + off, -0.08, 0.12)
	_bend_limbs()
	_hang_hem()
	_hang_skirt()
	if joints.has("apron"):
		var lift := maxf(joints.thigh_r.rotation.x, joints.thigh_l.rotation.x) * (0.3 if _full_skirt else 0.9)
		joints.apron.rotation.x = lerpf(joints.apron.rotation.x, lift, weight)


## How the hem of a skirt lies on raised thighs: longer over the lap, where it is not held out by the hips, and flat.
const LYING := Vector3(0.64, 1.48, 0.50)
const COAT_LYING := Vector3(0.74, 1.1, 0.60) ## the same for a haori, which is open in front and lies on trousers
const COAT_OVER := 0.010 ## meters it is held off them
const SAT_ON := Vector3(1.0, 1.0, 0.86) ## and the cloth between it and the hips


## A piece that hangs from the waist, on bones for the hips (0), the thighs (1, 2), the thighs again near its hem (3, 4) and
## the chest (5), with `more` after them: see HumanBody.skirt() and HumanParts._loosen_coat(). Its mesh is drawn `size`
## times as large.
func _hanging(mesh: ArrayMesh, material: Material, size := Vector3.ONE, more: Array = []) -> Skeleton3D:
	var frame := Skeleton3D.new()
	frame.position = joints.chest.position
	joints.hips.add_child(frame)
	var skin := Skin.new()
	for id: String in ["hips", "thigh_r", "thigh_l", "thigh_r", "thigh_l", "chest"] + more:
		var from: Vector3 = Vector3.ZERO if id == "hips" else joints[id].position - frame.position
		frame.set_bone_rest(frame.add_bone("%s_%d" % [id, frame.get_bone_count()]), Transform3D(Basis.IDENTITY, from))
		skin.add_bind(skin.get_bind_count(), Transform3D(Basis.IDENTITY, -from) * Transform3D(Basis.from_scale(size), Vector3.ZERO))
	frame.reset_bone_poses()
	var piece := _mesh(frame, mesh, material)
	piece.skin = skin
	piece.skeleton = NodePath("..")
	return frame


## A skirt goes with the thighs, less than they swing in a step, wholly when they are up: sitting, or on a bicycle. There
## the cloth also settles on them, or it would stand off the lap and go through the seat. So does a haori, which is longer
## and goes further with a step; over a skirt it moves as the skirt does.
func _hang_skirt() -> void:
	if _skirt:
		_hang(_skirt, 0.68, LYING)
	if _coat:
		_hang(_coat, 0.68 if _skirt else 0.84, LYING if _skirt else COAT_LYING, 0.0 if _skirt else COAT_OVER)


func _hang(frame: Skeleton3D, follows: float, lying: Vector3, over := 0.0) -> void:
	for i: int in [1, 2]:
		var thigh: Node3D = joints.thigh_r if i == 1 else joints.thigh_l
		var up := smoothstep(0.55, 1.25, thigh.rotation.x)
		var turn := Basis(Quaternion.IDENTITY.slerp(thigh.basis.get_rotation_quaternion(), lerpf(follows, 1.0, up)))
		var at := thigh.position - frame.position + turn * Vector3(0, 0, -over * up)
		frame.set_bone_pose(i, Transform3D(turn * Basis.from_scale(Vector3.ONE.lerp(SAT_ON, up)), at))
		frame.set_bone_pose(i + 2, Transform3D(turn * Basis.from_scale(Vector3.ONE.lerp(lying, up)), at))
		if frame.get_bone_count() > 6: # the back of a coat lies on whichever leg is further back
			var other: Node3D = joints.thigh_l if i == 1 else joints.thigh_r
			var rear := thigh.basis.get_rotation_quaternion()
			if other.rotation.x < thigh.rotation.x:
				rear = rear.slerp(other.basis.get_rotation_quaternion(), 0.94 * (1.0 - up))
			turn = Basis(Quaternion.IDENTITY.slerp(rear, lerpf(0.95, 1.0, up)))
			var stride := smoothstep(0.1, 0.7, -minf(thigh.rotation.x, other.rotation.x)) * (1.0 - up)
			at += turn * Vector3(0, 0, 2.0 * COAT_OVER * stride)
			frame.set_bone_pose(i + 5, Transform3D(turn * Basis.from_scale(Vector3.ONE.lerp(SAT_ON, up)), at))
			frame.set_bone_pose(i + 7, Transform3D(turn * Basis.from_scale(Vector3.ONE.lerp(lying, up)), at))
	frame.set_bone_pose(5, Transform3D(joints.chest.basis, joints.chest.position - frame.position))


## A shirt that hangs over the trousers goes with thighs that are up, and only then: in a step they pass under it.
func _hang_hem() -> void:
	if _hem == null:
		return
	var raised: bool = maxf(joints.thigh_r.rotation.x, joints.thigh_l.rotation.x) > 0.55
	if not raised and not _hem_up: # a pose that is written is computed again, whether it changed or not
		return
	_hem_up = raised
	var back: Transform3D = joints.chest.transform.affine_inverse()
	for i: int in [1, 2]:
		var thigh: Node3D = joints.thigh_r if i == 1 else joints.thigh_l
		var up := smoothstep(0.55, 1.25, thigh.rotation.x)
		var turn := Quaternion.IDENTITY.slerp((back.basis * thigh.basis).get_rotation_quaternion(), up)
		_hem.set_bone_pose(i, Transform3D(Basis(turn), (thigh.position - joints.chest.position).lerp(back * thigh.position, up)))


## A limb hangs from its first joint, of size `big`, and bends at the second, of size `small`, where its `end` goes.
func _limb(first: Node3D, second: Node3D, mesh: ArrayMesh, end: ArrayMesh, material: Material, big: Vector3, small: Vector3) -> void:
	var frame := Skeleton3D.new()
	first.add_child(frame)
	var skin := Skin.new()
	var down := Transform3D(Basis.IDENTITY, -second.position)
	for part: Array in [["upper", big, Transform3D.IDENTITY], ["bend", (big + small) * 0.5, down], ["lower", small, down]]:
		frame.add_bone(part[0])
		skin.add_bind(skin.get_bind_count(), Transform3D(Basis.from_scale(part[1]), Vector3.ZERO) * part[2])
	if end.get_surface_count() > 0: # none under the wide sleeve of a haori, which holds its hand
		_mesh(second, end, material).scale = small
	var skinned := _mesh(frame, mesh, material)
	skinned.skin = skin
	skinned.skeleton = NodePath("..")
	skinned.lod_bias = 0.75 # a plain tube: what it loses first cannot be seen
	_limbs.append({"frame": frame, "first": first, "second": second, "gives": false, "pressed": PRESSED.arm, "skinned": skinned, "sewn": false})


## The shoulder of a sleeve belongs to the trunk too, which is of size `big`: see MeshKit.sew(). `at` is where the joint is
## on a trunk before it is made that size.
func _sew(arm: Node3D, size: Vector3, at: Vector3, big: Vector3) -> void:
	var limb := _limbs[-1]
	var off := big * at - arm.position
	limb.skinned.material_override = Toon.human_material(0, CLOTH.merged({"arm": true}))
	limb.skinned.set_instance_shader_parameter("shoulder_seat", Vector4(off.x, off.y, off.z, size.x))
	limb.skinned.set_instance_shader_parameter("shoulder_size", big)
	limb.sewn = true


## Elbows and knees: the flesh goes with both joints, and between them turns half as much as the lower one.
##
## A thigh that swings would push its top through the hem of a shirt, seen from the side. So where a hem hangs over it
## the thigh turns back a little about the knee, and the leg bends under the hem; the joints, and with them the feet,
## stay where they are.
func _bend_limbs() -> void:
	for limb in _limbs:
		var lower: Transform3D = limb.second.transform
		var frame: Skeleton3D = limb.frame
		# Where two pipes meet at an angle, the cut between them is longer than either is wide. Without that length the
		# inside of a bent knee would be a notch, and its outside round as a hose. The flesh that is pressed there fills it.
		var way := Vector3(lower.basis.y.x, 0.0, lower.basis.y.z)
		var half := Basis(Quaternion.IDENTITY.slerp(lower.basis.get_rotation_quaternion(), 0.5))
		var at := lower.origin
		if way.length_squared() > 0.0001:
			var longer := minf(1.0 / cos(Vector3.UP.angle_to(lower.basis.y) * 0.5), 1.6) - 1.0
			way = way.normalized() * half # the same way, on the limb before it bends
			way.y = 0.0
			way = way.normalized()
			at -= half * way * (longer * limb.pressed)
			half = half * Basis(Vector3.RIGHT + way * (way.x * longer), Vector3.UP, Vector3.BACK + way * (way.z * longer))
		frame.set_bone_pose(1, Transform3D(half, at))
		frame.set_bone_pose(2, lower)
		if limb.sewn:
			var still: Quaternion = limb.first.transform.basis.get_rotation_quaternion().inverse()
			limb.skinned.set_instance_shader_parameter("shoulder_turn", Vector4(still.x, still.y, still.z, still.w))
		if limb.gives:
			var swing: float = limb.first.rotation.x
			var back := clampf(swing, -0.6, 0.8) * GIVES * (1.0 - smoothstep(0.95, 1.3, absf(swing)))
			var turn := Basis(Vector3.RIGHT, back)
			frame.set_bone_pose(0, Transform3D(turn, lower.origin - turn * lower.origin))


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
	if _mirrored:
		_swap_sides()


## Turns the pose into its mirror image.
func _swap_sides() -> void:
	for id: String in _spin.keys():
		_spin[id] *= Vector3(1, -1, -1)
	for id: String in _shift.keys():
		_shift[id] *= Vector3(-1, 1, 1)
	for id: String in ["thigh", "shin", "foot", "arm", "fore"]:
		for group: Dictionary in [_spin, _shift]:
			var right: Vector3 = group.get(id + "_r", Vector3.ZERO)
			group[id + "_r"] = group.get(id + "_l", Vector3.ZERO)
			group[id + "_l"] = right


## Keeps a cup level, a phone in sight and a bag from swinging while the legs do the walking.
func _carry(life: float) -> void:
	match _hold:
		"phone":
			_spin.arm_r = Vector3(deg_to_rad(20.0), 0, deg_to_rad(4.0))
			_spin.fore_r = Vector3(deg_to_rad(92.0 + sin(life * 1.7) * 2.0), 0, deg_to_rad(-26.0))
			_turn("head", -13, 6)
		"tablet": # carried level in front, read as she goes
			_spin.arm_r = Vector3(deg_to_rad(8.0), 0, deg_to_rad(5.0))
			_spin.fore_r = Vector3(deg_to_rad(96.0 + sin(life * 1.3) * 1.5), 0, deg_to_rad(-34.0))
			_turn("head", -9, 4)
		"cup":
			_spin.arm_r = Vector3(deg_to_rad(4.0), 0, deg_to_rad(6.0))
			_spin.fore_r = Vector3(deg_to_rad(82.0), 0, deg_to_rad(-12.0))
		"bag":
			_spin.arm_l *= 0.25
			_spin.fore_l *= 0.25


func _pick(turn: int) -> int:
	return habit if habit >= 0 else _habits[absi(hash(Vector2(_seed, turn))) % _habits.size()]


func _posture(which: int, life: float) -> void:
	_contrapposto()
	_turn("head", sin(life * 0.9) * 1.5, sin(life * 0.43) * 9.0, -3)
	if which == 0 and _hold == "tablet":
		_turn("arm_r", 16.0, 0.0, 6.0)
		_turn("fore_r", 82.0 + sin(life * 1.4) * 1.5, 0.0, -24.0)
		return
	if which == 0 and dressed.get("stance", "") == "pockets" and _hold == "none":
		which = 1
	match which:
		1: # Relaxed hands at the side pockets, natural anime stance without winged elbows.
			_reach("r", Vector3(_hip_out + 0.02, -0.024, -0.022), Vector3(-1, 0, 0), 0.0)
			_reach("l", Vector3(_hip_out + 0.016, -0.024, -0.028), Vector3(-1, 0, 0), 0.0)
			_turn("head", 2.5)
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
			_reach("r", Vector3(0.03, 0.05, _back_out + 0.043), Vector3(0, 0, 1), -4.0)
			_reach("l", Vector3(0.01, 0.02, _back_out + 0.063), Vector3(0, 0, 1), -4.0)
			_turn("head", 2)
		5: # One hand on the hip: the wrist stops short of it, for the hand goes on the way the forearm points.
			_reach("l", Vector3(_hip_out + 0.058, 0.082, 0.028), Vector3(-0.9, 0, 0.3), 0.0)
			_turn("head", 1, 0, 2)
		6: # Hand to the chin, the other arm under the elbow.
			_turn("arm_r", 46, 0, -8)
			_turn("fore_r", 116, 0, -30)
			_turn("arm_l", 24, 0, 6)
			_turn("fore_l", 58, 0, 66)
			_turn("head", -7, 0, 5)
		7: # Reading a phone, a thumb moving now and then.
			_turn("arm_r", 20, 0, 0)
			_turn("fore_r", 86.0 + sin(life * 1.7) * 2.0, 0, -24)
			_turn("head", -14, 6)
			_turn("chest", -3)
		8: # A cup in one hand; lifted for a sip.
			var sip := smoothstep(0.86, 0.96, sin(life * 0.6))
			_turn("arm_r", 4.0 + 34.0 * sip, 0, 2)
			_turn("fore_r", 72.0 + 46.0 * sip, 0, -10.0 - 26.0 * sip)
			_turn("head", 5.0 * sip)


## Back against a wall that stands LEAN behind the feet, one sole on it.
func _lean(life: float) -> void:
	_breathe(life)
	_turn("rig", 7)
	_turn("chest", -5)
	_turn("head", -4.0 + sin(life * 0.7) * 2.0, sin(life * 0.31) * 26.0)
	_turn("thigh_r", 3, 0, 2)
	_turn("shin_r", -3)
	_turn("thigh_l", 44, 6, -3)
	_turn("shin_l", -92)
	if _hold == "phone":
		_turn("arm_r", 20)
		_turn("fore_r", 84, 0, -22)
		_turn("head", -10)
	elif _hold == "none" and outfit.begins_with("haori") == false:
		_turn("arm_r", 41, 0, -4)
		_turn("arm_l", 22, 0, 0)
		_turn("fore_r", 47, 0, -76)
		_turn("fore_l", 50, 0, 76)


## Puts the body on a board `high` meters up. The thighs slope to bring the feet to the ground; short legs dangle.
func _sit(high: float) -> void:
	var size: float = joints.rig.scale.y
	var slope := asin(clampf((high + 0.075 * size - 0.42 * size) / (0.36 * size), -0.4, 0.13))
	var lift := 90.0 - rad_to_deg(slope)
	_move("rig", Vector3(0, high + (0.095 - HIPS_Y) * size, minf(0.0, 0.36 * size * cos(slope) - KNEES)))
	var apart := -4.0 if _skirt else 3.0 # knees together in a skirt
	_pair("thigh", lift, 0, apart)
	_pair("shin", -lift, 0, -apart)
	# Aprons lie flat over the lap instead of hanging through the seat.
	if _lapped():
		_turn("apron", lift - 90.0)
	elif joints.has("apron"):
		joints.apron.scale = Vector3(0.9, 1.0, 0.42)
		_turn("apron", lift)


## What somebody does with hands, knees and back once seated. The seed decides, and which side does what.
func _settle(life: float) -> void:
	var loose := not _full_skirt and joints.get("apron") == null
	var way := (absi(hash(_seed)) >> 3) % (4 if loose and _stoop == 0.0 else 2)
	var one := "l" if _mirrored else "r"
	var other := "r" if _mirrored else "l"
	var k := -1.0 if _mirrored else 1.0
	var lean: float = [9.0, 4.0, 2.0, 21.0][way] + _stoop * 0.4
	_turn("chest", _stoop - lean + sin(life * 0.6) * 1.5, 0, [2.0, 0.0, -4.0, 0.0][way] * k)
	_turn("head", lean * 0.6 - _stoop * 0.7 + sin(life * 1.1) * 3.0, sin(life * 0.37) * 20.0, [-2.0, 0.0, 3.0, 0.0][way] * k)
	# One knee falls further out than the other, and that foot is put forward.
	_pair("thigh", 0, -3.0 if loose else 0.0)
	_turn("thigh_" + one, 0, (-9.0 if loose else (0.0 if _skirt else -2.0)) * k)
	_turn("shin_" + one, 7)
	_turn("shin_" + other, -7)
	# A leg too long for its seat lifts the knee, with the shin as it was, until the shoe rests on the floor.
	var size: float = joints.rig.scale.y
	for side: String in ["r", "l"]:
		for step in 3:
			var thigh: Vector3 = _spin["thigh_" + side]
			var shin: Vector3 = _spin["shin_" + side]
			var seat := Transform3D(Basis.from_scale(Vector3.ONE * size), _shift.rig + _rest.rig) * Transform3D(Basis.IDENTITY, _rest.hips)
			var knee_at := Transform3D(Basis.from_euler(thigh), _rest["thigh_" + side]) * Transform3D(Basis.from_euler(shin), _rest["shin_" + side])
			var deep := -_tread(side, seat * knee_at)
			if deep < 0.0005:
				break
			var lift := deep / (0.36 * size * maxf(sin(thigh.x), 0.4))
			_spin["thigh_" + side].x += lift
			_spin["shin_" + side].x -= lift
	var knee: float = deg_to_rad(90.0) - _spin["thigh_r"].x
	var apron := 0.012 if _lapped() or _skirt or outfit.begins_with("haori") or (dressed.bottom == "short" and dressed.get("cargo", false)) else 0.0 # its cloth lies over the thighs
	var close := 0.62 if _skirt else 1.0
	var lap := func(along: float, x: float, over: float) -> Vector3: return Vector3(x * close, over + apron - 0.02 - along * sin(knee), -along * cos(knee))
	match way:
		0: # A hand on each knee.
			_reach(one, lap.call(0.285, 0.125, 0.088), Vector3(-0.15, -1, 0), lean)
			_reach(other, lap.call(0.235, 0.1, 0.092), Vector3(-0.3, -1, 0), lean)
		1: # Hands folded in the lap.
			_reach(one, lap.call(0.2, 0.05, 0.118), Vector3(-0.5, -1, 0), lean)
			_reach(other, lap.call(0.185, 0.04, 0.098), Vector3(-0.2, -1, 0), lean)
		2: # Propped on the seat with one arm.
			_reach(one, Vector3(0.235, -0.045, 0.045), Vector3(0, -1, 0.4), lean)
			_reach(other, lap.call(0.24, 0.1, 0.092), Vector3(-0.2, -1, 0), lean)
		3: # Forearms on the thighs, hands hanging between the knees.
			_reach(one, lap.call(0.335, 0.045, 0.085), Vector3(-1, -0.5, 0), lean)
			_reach(other, lap.call(0.315, 0.035, 0.06), Vector3(-1, -0.4, 0), lean)


## Brings a wrist to `to`, measured from the hips with X outwards, with the palm toward `palm`. The elbow gives
## out and back. `lean` is how far the chest bows.
func _reach(side: String, to: Vector3, palm: Vector3, lean: float) -> void:
	const UPPER := 0.215
	const LOWER := 0.19
	var out := Vector3(1.0 if side == "r" else -1.0, 1, 1)
	var level := Basis(Vector3.RIGHT, deg_to_rad(lean))
	var way: Vector3 = level * (to * out - Vector3(0, 0.03, 0)) - _rest["arm_" + side]
	var far := clampf(way.length(), 0.08, UPPER + LOWER - 0.004)
	var aim := way.normalized()
	var hint := Vector3(0.75, -0.15, 0.65) * out
	var bend := (hint - aim * hint.dot(aim)).normalized()
	var along := (UPPER * UPPER + far * far - LOWER * LOWER) / (2.0 * far)
	var elbow := aim * along + bend * sqrt(maxf(UPPER * UPPER - along * along, 0.0))
	var arm := _along(elbow, bend.cross(aim), Vector3.RIGHT)
	var fore := _along(aim * far - elbow, level * (palm * out), Vector3.LEFT * out)
	_spin["arm_" + side] = arm.get_euler()
	_spin["fore_" + side] = (arm.inverse() * fore).get_euler()


## Basis that hangs a limb (-Y) along `down` and turns its `axis`, X or -X, as near to `toward` as it can.
static func _along(down: Vector3, toward: Vector3, axis: Vector3) -> Basis:
	var y := -down.normalized()
	var x := (toward - y * toward.dot(y)).normalized() * axis.x
	return Basis(x, y, x.cross(y))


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


## Weight on the right leg, left knee loose; shoulders counter the hips.
func _contrapposto() -> void:
	_move("hips", Vector3(0.018, 0, 0))
	_turn("hips", 0, -2, 1.5)
	_turn("chest", 0, 3, -2.5)
	_turn("thigh_r", 0, 0, -2.5)
	_turn("shin_r", -1)
	_turn("thigh_l", 3 if _full_skirt else 6, 3 if _full_skirt else 7, -4 if _full_skirt else -7)
	_turn("shin_l", -5 if _full_skirt else -10, 0, 1 if _full_skirt else 3)
	_turn("arm_r", -3, 0, 1.5)
	_turn("fore_r", 6)
	_turn("arm_l", 3, 0, 1)
	_turn("fore_l", 8)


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
	# Weight: the pelvis drops toward the swinging leg, the chest gives on each footfall and the head stays level.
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
