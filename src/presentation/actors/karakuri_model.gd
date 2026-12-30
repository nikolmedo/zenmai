class_name KarakuriModel
extends ActorRig
## Mechanical battle robot assembled from any mix of families, one per slot. Front is -Z.

const PLATE := {"gloss": 0.56, "metal": 1.0, "rim": 0.16, "grain": 0.62}
## Windup key on the back: brushed machined brass without outline.
const BARE := {"gloss": 0.46, "metal": 1.0, "rim": 0.14, "grain": 0.70}
const BROKEN_TINT := Color(0.42, 0.4, 0.48)
## Paint is never as white as the sun on it: a plate keeps a little under full white, so a lit one does not burn out.
const PAINT := Color(0.92, 0.92, 0.93)
const GLASS := {"glow": 0.5}
const EYES := {"glow": 0.75}
## Shared look of the static figures.
const FIGURE := {"gloss": 0.56, "metal": 1.0, "rim": 0.16, "grain": 0.50}
const HEAD_SCALE := 1.2
const THIGH := 0.19
const SEAT := 0.255 ## hip height when sitting on the floor

## Arm that leads `melee` and `ranged`: "arm_r" or "arm_l".
var lead_arm := "arm_r"

var _meshes := {}
var _broken := {}
var _eyes: MeshInstance3D
var _heart: MeshInstance3D
var _glow := Color.WHITE
var _heart_size := 0.05
var _heart_at := Vector3.ZERO
var _key: Node3D
var _dark := false
var _plain := false ## bare parts, only for `figure`
# Taken from the body plans of the families worn.
var _hips := 0.5
var _thigh := THIGH
var _shin := KarakuriParts.ANKLE
var _foot := 1.0
var _stance: Array = KarakuriParts.PLAN.tsubame.stance
var _lean := 0.0
var _hang := 24.0
var _shoe := Vector2.ZERO
var _shoe_side := 0.0
var _splay := {} ## degrees each arm swings forward when sitting so that its hand rests on the floor


## Builds the meshes of a set of parts without a node. Safe on a worker thread.
static func prepare(families: Dictionary) -> void:
	for slot in KarakuriParts.SLOTS:
		KarakuriParts.part(String(families.get(slot, families.get("torso", "tsubame"))), slot)


static var _figures := {}


## One merged mesh of a robot standing still, for shop windows, posters and screens: one draw, no joints, 1,500 triangles
## at most. Colours, eyes and kokoro are baked into the vertices, so every figure can share
## `Toon.robot_material(Color.WHITE, KarakuriModel.FIGURE)`. Origin between the soles, front -Z. Kept after the first call.
static func figure(families: Dictionary, kokoro_color: Color) -> ArrayMesh:
	var id := "%s|%s" % [families, kokoro_color.to_html()]
	if _figures.has(id):
		return _figures[id]
	var body := KarakuriModel.new()
	body._seed = 0.0
	body._plain = true
	body.build(families, kokoro_color)
	body.snap("idle", 0.0)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for node: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if node.mesh.get_surface_count() == 0:
			continue
		var xf := body._world(node)
		var turn_by := xf.basis.inverse().transposed()
		var glow := node == body._heart or node == body._eyes
		var tint := (kokoro_color if node == body._heart else kokoro_color.lightened(0.35)).srgb_to_linear() if glow else Color.WHITE
		var arrays := node.mesh.surface_get_arrays(0)
		var first := verts.size()
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			idx.append(first + i)
		for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			verts.append(xf * v)
		for n: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			norms.append((turn_by * n).normalized())
		for c: Color in arrays[Mesh.ARRAY_COLOR]:
			cols.append(Color(c.r * tint.r, c.g * tint.g, c.b * tint.b))
	body.free()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_figures[id] = mesh
	return mesh


func build(families: Dictionary, kokoro_color: Color) -> void:
	_clear()
	_meshes.clear()
	_broken.clear()
	_glow = kokoro_color
	_key = null
	_dark = false
	var fallback := String(families.get("torso", "tsubame"))
	var parts := {}
	for slot in KarakuriParts.SLOTS:
		parts[slot] = KarakuriParts.part(String(families.get(slot, fallback)), slot, _plain)
		_meshes[slot] = []
		_broken[slot] = false
	var plans := {}
	for slot in KarakuriParts.SLOTS:
		plans[slot] = KarakuriParts.PLAN.get(families.get(slot, fallback), KarakuriParts.PLAN.tsubame)
	var legs: Array = plans.legs.legs
	var trunk: Vector3 = plans.torso.trunk
	_thigh = THIGH * legs[0]
	_shin = KarakuriParts.ANKLE * legs[1]
	_foot = legs[4]
	_stance = plans.legs.stance
	_lean = plans.torso.lean
	_hang = plans.torso.hang
	_hips = 0.02 + _thigh + _shin + KarakuriParts.SOLE * _foot
	var rig := _joint("rig", self, Vector3.ZERO)
	var hips := _joint("hips", rig, Vector3(0, _hips, 0))
	var chest := _joint("chest", hips, Vector3(0, 0.05, 0))
	var head := _joint("head", chest, Vector3(0, 0.258 * trunk.y, 0) + plans.torso.neck)
	head.scale = Vector3.ONE * HEAD_SCALE * plans.head.head
	_add("legs", hips, parts.legs.pelvis, Vector3(legs[3], 1.0, sqrt(legs[3])))
	_add("torso", chest, parts.torso.torso, trunk)
	_add("head", head, parts.head.head)
	for side: String in ["r", "l"]:
		var s := 1.0 if side == "r" else -1.0
		var thigh := _joint("thigh_" + side, hips, Vector3(parts.legs.hip * legs[3] * s, -0.02, 0))
		var shin := _joint("shin_" + side, thigh, Vector3(0, -_thigh, 0))
		var foot := _joint("foot_" + side, shin, Vector3(0, -_shin, 0))
		_add("legs", thigh, parts.legs["thigh_" + side], Vector3(legs[2], legs[0], legs[2]))
		_add("legs", shin, parts.legs["shin_" + side], Vector3(legs[2], legs[1], legs[2]))
		_add("legs", foot, parts.legs["foot_" + side], Vector3.ONE * _foot)
		var socket: Vector3 = parts.torso.shoulder * trunk
		var limb: Array = plans["arm_" + side].arm
		var reach: float = -parts["arm_" + side].fore.get_aabb().position.y
		# Long arms on a low body are shortened before they touch the floor.
		var fit := minf(1.0, (_hips + 0.03 + socket.y) * 0.98 / (0.13 * limb[0] + reach * limb[2]))
		var span: float = (0.13 * limb[0] + reach * limb[2]) * fit
		_splay[side] = maxf(8.0, rad_to_deg(acos(clampf((SEAT + 0.05 + socket.y * 0.88) / span, -1.0, 1.0))))
		var arm := _joint("arm_" + side, chest, Vector3(socket.x * s, socket.y, socket.z))
		var fore := _joint("fore_" + side, arm, Vector3(0, -0.13 * limb[0] * fit, 0))
		_add("arm_" + side, arm, parts["arm_" + side].upper, Vector3(limb[1], limb[0] * fit, limb[1]))
		_add("arm_" + side, fore, parts["arm_" + side].fore, Vector3(limb[3], limb[2] * fit, limb[3]))
	if parts.torso.key_at != null:
		_key = Node3D.new()
		_key.position = parts.torso.key_at * trunk
		chest.add_child(_key)
		_meshes.torso.append(_mesh(_key, KarakuriParts.key(_plain), Toon.robot_material(Color.WHITE, BARE)))
	_heart_size = parts.torso.kokoro_r
	_heart_at = parts.torso.kokoro_at * trunk + Vector3(0, 0, -0.008)
	_heart = _mesh(chest, KarakuriParts.kokoro(_plain), Toon.material(_glow, GLASS), _heart_at, false)
	_heart.scale = Vector3.ONE * _heart_size
	_eyes = _mesh(head, parts.head.eyes, Toon.material(_glow.lightened(0.35), EYES), Vector3.ZERO, false)
	_apply(1.0)


func set_broken(slot: String, broken: bool) -> void:
	if not _meshes.has(slot):
		return
	_broken[slot] = broken
	var tint := BROKEN_TINT if broken else PAINT
	var mat := Toon.robot_material(tint, PLATE)
	for node: MeshInstance3D in _meshes[slot]:
		var bare: bool = _key != null and node.get_parent() == _key
		node.set_surface_override_material(0, Toon.robot_material(tint, BARE) if bare else mat)
	if slot == "head":
		_paint_eyes()
	elif slot == "torso":
		_heart.set_surface_override_material(0, Toon.material(_glow.darkened(0.65)) if broken else Toon.material(_glow, GLASS))


func _paint_eyes() -> void:
	var off: bool = _dark or _broken.head
	_eyes.set_surface_override_material(0, Toon.material(Color("4b4f6b")) if off else Toon.material(_glow.lightened(0.35), EYES))


func slot_position(slot: String) -> Vector3:
	match slot:
		"head":
			return _spot("head", Vector3(0, 0.12, 0))
		"arm_r":
			return _spot("fore_r", Vector3(0, -0.12, 0))
		"arm_l":
			return _spot("fore_l", Vector3(0, -0.12, 0))
		"legs":
			return _spot("hips", Vector3(0, -0.22, 0))
	return _spot("chest", Vector3(0, 0.16, 0))


func _spot(joint: String, at: Vector3) -> Vector3:
	if not joints.has(joint):
		return global_position if is_inside_tree() else position
	return _world(joints[joint]) * at


func _add(slot: String, parent: Node3D, mesh: Mesh, size := Vector3.ONE) -> void:
	var node := _mesh(parent, mesh, Toon.robot_material(PAINT, PLATE))
	node.scale = size
	_meshes[slot].append(node)


func _anims() -> PackedStringArray:
	return ["idle", "move", "jump", "walk", "melee", "ranged", "guard", "hit", "wind", "defeat", "victory"]


func _durations() -> Dictionary:
	return {"melee": 0.85, "ranged": 0.95, "hit": 0.5, "wind": 1.5, "defeat": 1.1, "guard": 0.6, "victory": 1.5}


func _sustained() -> PackedStringArray:
	return ["defeat", "guard", "victory"]


func _process(delta: float) -> void:
	super(delta)
	if not _heart:
		return
	if _key and anim != "defeat" and not _broken.torso:
		_key.rotation.z -= delta * (11.0 if anim == "wind" else 1.1)
	var life := Time.get_ticks_msec() * 0.001 + _seed
	var beat := 1.0 + 0.05 * pow(maxf(sin(life * 3.2), 0.0), 3.0)
	_heart.scale = Vector3.ONE * _heart_size * (1.0 if _broken.torso else beat)
	# Optics flicker now and then, dim on a hit and switch off on defeat.
	var dark := anim == "defeat" or fmod(life, 4.3) < 0.07 or (anim == "hit" and fmod(life, 0.1) < 0.05)
	if dark != _dark:
		_dark = dark
		_paint_eyes()


func _pose(name_: String, t: float) -> void:
	var lead := lead_arm.right(1)
	var rear := "l" if lead == "r" else "r"
	var m := 1.0 if lead == "r" else -1.0
	var life := t + _seed
	var air := 0.0
	# Fighting stance of these legs and this torso: the arms hang straight down from a leaning chest.
	_turn("chest", _lean)
	_turn("head", -_lean * 0.85)
	_pair("arm", -_lean * 0.8, 0, _hang)
	_pair("fore", 36, 0, -_hang * 0.5)
	_pair("thigh", _stance[0], 0, _stance[1])
	_pair("shin", _stance[2])
	match name_:
		"idle":
			_stand(life)
		"jump":
			_blend = 18.0
			var v := clampf(rise / 6.0, -1.3, 1.0)
			var up := maxf(v, 0.0)
			var down := maxf(-v, 0.0)
			var top := 1.0 - minf(absf(v), 1.0)
			_turn("rig", -8.0 * up - 4.0 * top + 3.0 * down, 0, bank * 0.5)
			_turn("head", 8.0 * up - 9.0 * down)
			_pair("arm", -34.0 * up + 8.0 * top + 6.0 * down, 0, 8.0 * up + 22.0 * top + 44.0 * down)
			_turn("thigh_r", -22.0 * up + 34.0 * top + 12.0 * down)
			_turn("shin_r", 10.0 * up - 44.0 * top - 4.0 * down)
			_turn("thigh_l", -30.0 * up + 10.0 * top + 8.0 * down)
			_turn("shin_l", 6.0 * up - 40.0 * top - 6.0 * down)
			_droop()
			_flatten_feet("walk")
			return
		"move":
			_blend = 32.0
			var go := smoothstep(0.05, 1.3, pace)
			var fast := smoothstep(3.0, 6.0, pace)
			var on_stairs := gait.on if gait else 0.0
			_partly(1.0 - go, func() -> void: _stand(life))
			_partly(go, func() -> void: _march(stride, lerpf(27.0, 40.0, fast), lerpf(44.0, 66.0, fast), (5.0 + 9.0 * fast) * lerpf(1.0, 0.45, on_stairs)))
			air = absf(cos(stride)) * 0.05 * fast * (1.0 - on_stairs)
			_turn("rig", 0, 0, bank * lerpf(1.0, 0.35, on_stairs))
			_turn("head", 0, bank * 1.2)
			_pair("thigh", 32.0 * squash)
			_pair("shin", -60.0 * squash)
			_turn("chest", -14.0 * squash)
			_turn("head", 10.0 * squash)
			_pair("arm", -10.0 * squash, 0, 20.0 * squash)
			if gait and gait.climb != 0.0:
				_turn("chest", -13.0 * gait.climb)
				_turn("head", 6.0 * gait.climb if gait.climb > 0.0 else 16.0 * gait.climb)
		"walk":
			_blend = 22.0
			_march(t * 9.5, 36.0, 48.0, 5.0)
		"melee":
			_blend = 30.0
			var swing := _keys(t, [0.0, 0.0, 0.28, -1.0, 0.42, 1.0, 0.56, 1.0, 0.85, 0.0])
			var back := maxf(-swing, 0.0)
			var hit := maxf(swing, 0.0)
			_move("rig", Vector3(0, 0, 0.05 * back - 0.24 * hit))
			_turn("chest", 5.0 * back - 13.0 * hit, m * (-38.0 * back + 40.0 * hit))
			_turn("head", 6.0 * hit, m * (30.0 * back - 34.0 * hit))
			_turn("arm_" + lead, 62.0 * back + 84.0 * hit, m * 14.0 * hit, m * (58.0 * back - 6.0 * hit))
			_turn("fore_" + lead, 78.0 * back - 8.0 * hit)
			_turn("arm_" + rear, 34.0 * back - 48.0 * hit, 0, -m * 10.0)
			_turn("fore_" + rear, 46.0)
			_turn("thigh_" + rear, 8.0 * back + 38.0 * hit)
			_turn("shin_" + rear, -26.0 * back - 28.0 * hit)
			_turn("thigh_" + lead, -6.0 * back - 28.0 * hit)
			_turn("shin_" + lead, -10.0 * back - 12.0 * hit)
		"ranged":
			_blend = 26.0
			var aim := _keys(t, [0.0, 0.0, 0.26, 1.0, 0.72, 1.0, 0.95, 0.0])
			var kick := _keys(t, [0.4, 0.0, 0.45, 1.0, 0.7, 0.0])
			_move("rig", Vector3(0, 0, 0.07 * kick))
			_turn("chest", 7.0 * kick, m * 22.0 * aim)
			_turn("head", -3.0 * aim, m * -20.0 * aim)
			_turn("arm_" + lead, (80.0 + 26.0 * kick) * aim, m * 20.0 * aim, m * -10.0 * aim)
			_turn("fore_" + lead, -10.0 * aim + 12.0 * kick)
			_turn("arm_" + rear, 40.0 * aim, 0, m * 16.0 * aim)
			_turn("fore_" + rear, 62.0 * aim)
			_turn("thigh_" + rear, 20.0 * aim)
			_turn("shin_" + rear, -18.0 * aim)
			_turn("thigh_" + lead, -14.0 * aim)
			_turn("shin_" + lead, -12.0 * aim)
		"guard":
			_blend = 20.0
			var breath := sin(life * 2.6)
			_move("rig", Vector3(0, 0, 0.02))
			_turn("chest", -7)
			_turn("head", -4.0 + breath)
			_pair("arm", 62.0 + breath * 2.0, 26, -20)
			_pair("fore", 66, 0, 0)
			_pair("thigh", 30, 0, 8)
			_pair("shin", -52)
		"hit":
			_blend = 34.0
			var jolt := _keys(t, [0.0, 0.0, 0.08, 1.0, 0.5, 0.0])
			_move("rig", Vector3(0, 0, 0.13 * jolt))
			_turn("rig", 11.0 * jolt)
			_turn("chest", 12.0 * jolt, 13.0 * jolt)
			_turn("head", 20.0 * jolt, -16.0 * jolt, sin(t * 40.0) * 7.0 * jolt)
			_pair("arm", 26.0 * jolt, 0, 44.0 * jolt)
			_turn("thigh_r", 24.0 * jolt)
			_turn("shin_r", -20.0 * jolt)
		"wind":
			_blend = 20.0
			var crouch := _keys(t, [0.0, 0.0, 0.25, 1.0, 1.05, 1.0, 1.2, -0.5, 1.5, 0.0])
			var low := maxf(crouch, 0.0)
			var burst := maxf(-crouch, 0.0) * 2.0
			var shake := sin(t * 46.0) * low
			_move("rig", Vector3(shake * 0.004, 0, 0))
			air = 0.05 * burst
			_turn("chest", -10.0 * low + 8.0 * burst, shake * 2.0)
			_turn("head", -10.0 * low + 14.0 * burst, 0, shake * 2.5)
			_pair("arm", 30.0 * low + 10.0 * burst, 0, 8.0 * low + 76.0 * burst)
			_pair("fore", 78.0 * low)
			_pair("thigh", 34.0 * low)
			_pair("shin", -62.0 * low)
		"defeat":
			_blend = 18.0
			var sit := _keys(t, [0.0, 0.0, 0.55, 1.0])
			var slump := _keys(t, [0.3, 0.0, 0.8, 1.15, 1.0, 1.0])
			_move("rig", Vector3(0, -(_hips - SEAT) * sit, 0.05 * sit))
			# Legs end up straight ahead whatever the stance they started from.
			_pair("thigh", (88.0 - _stance[0]) * sit, 0, (24.0 - _stance[1]) * sit)
			_pair("shin", (-6.0 - _stance[2]) * sit)
			_turn("chest", -20.0 * slump, 0, 5.0 * slump)
			_turn("head", -26.0 * slump, 10.0 * slump, 12.0 * slump)
			for side: String in ["r", "l"]:
				_turn("arm_" + side, (_splay[side] + 20.0 - _lean * 0.2) * slump)
				_turn("fore_" + side, -30.0 * slump)
		"victory":
			_blend = 22.0
			var hop := fmod(t, 0.75) / 0.75
			var rise := maxf(sin(hop * TAU * 0.72 - 0.75), 0.0)
			var press := 1.0 - smoothstep(0.0, 0.2, hop) + smoothstep(0.88, 1.0, hop)
			air = 0.11 * rise
			_turn("chest", 6.0 * rise, sin(t * 4.2) * 10.0)
			_turn("head", 10.0 * rise, 0, sin(t * 8.4) * 6.0)
			_turn("arm_" + lead, 0, 0, m * (118.0 + 16.0 * rise))
			_turn("fore_" + lead, 0, 0, m * 10.0)
			_turn("arm_" + rear, 6, 0, -m * (26.0 + 24.0 * rise))
			_turn("fore_" + rear, 66)
			_pair("thigh", 26.0 * press + 14.0 * rise)
			_pair("shin", -48.0 * press - 34.0 * rise)
	_droop()
	var seat: float = _shift.get("rig", Vector3.ZERO).y if name_ == "defeat" else -INF
	if name_ != "defeat":
		_flatten_feet(name_)
		_plant(_hips - 0.02, _thigh, _shin, 0.12 * _foot, 0.07 * _foot, air, KarakuriParts.SOLE * _foot)
	# Falling: the feet hold the body up until the seat reaches the floor.
	if name_ == "defeat":
		_shift["rig"] = Vector3(_shift.rig.x, maxf(seat, _shift.rig.y), _shift.rig.z)


func _stand(life: float) -> void:
	var breath := sin(life * 2.1)
	var apart: float = _stance[4]
	_turn("thigh_r", 11 * apart)
	_turn("shin_r", -4 * apart)
	_turn("thigh_l", -10 * apart)
	_turn("shin_l", 3 * apart)
	_turn("hips", 0, 9 * apart)
	_move("chest", Vector3(0, breath * 0.004, 0))
	_turn("chest", breath * 1.4, sin(life * 0.7) * 2.5 - 4.0)
	# Clockwork head: small steps instead of a smooth sway.
	_turn("head", -breath * 1.6, roundf(sin(life * 0.55) * 2.0) * 7.0, sin(life * 1.05) * 2.0)
	_pair("arm", breath * 3.0, 0, breath * 1.5)


## Heavy walk: `w` is the phase, `leg` and `knee` the swing in degrees.
func _march(w: float, leg: float, knee: float, lean: float) -> void:
	var s := sin(w)
	# Heavy step: the frame sinks and the shoulders give just after each footfall.
	var fall := cos(w * 2.0 - 0.6)
	_turn("rig", -lean, 0, s * 3.0)
	_turn("chest", -2.6 * fall, 0, -cos(w) * 3.0)
	_turn("head", 2.6 * fall)
	_pair("arm", 0, 0, 2.0 - 2.5 * fall)
	_turn("hips", 0, s * 7.0)
	_turn("chest", 0, -s * 13.0)
	_turn("head", 3, s * 6.0, -s * 2.5)
	for side: String in ["r", "l"]:
		var k := 1.0 if side == "r" else -1.0
		_turn("thigh_" + side, s * k * leg + 4.0)
		_turn("shin_" + side, -maxf(cos(w) * k, 0.0) * knee - 6.0)
		_turn("arm_" + side, -s * k * 34.0)
		_turn("fore_" + side, 18.0 + maxf(-s * k, 0.0) * 18.0)


func _cycle(speed: float) -> float:
	# Longer legs take longer steps.
	return clampf(remap(speed, 1.2, 6.8, 0.95, 2.5), 0.85, 2.7) * lerpf(1.0, (_thigh + _shin) / 0.4, 0.8)


func leg() -> float:
	return _thigh + _shin + KarakuriParts.SOLE * _foot


func hip_drop() -> float:
	return 0.02


func gauge() -> float:
	return joints.thigh_r.position.x + 0.6 * (_thigh + _shin) * sin(deg_to_rad(_stance[1]))


func shoe() -> Vector2:
	if _shoe == Vector2.ZERO:
		_shoe = _measure_shoe(joints.foot_r.get_child(0).mesh, -0.025, _foot)
	return _shoe


func shoe_side() -> float:
	if _shoe_side == 0.0:
		var box := (joints.foot_r.get_child(0) as MeshInstance3D).mesh.get_aabb()
		_shoe_side = maxf(box.end.x, -box.position.x) * _foot
	return _shoe_side


func sole(side: String) -> Vector3:
	return (joints["foot_" + side] as Node3D).global_transform * Vector3(0, -KarakuriParts.SOLE * _foot, -0.025 * _foot)


func put_foot(side: String, at: Vector3, weight: float, swing: float) -> void:
	var thigh: Node3D = joints["thigh_" + side]
	var shin: Node3D = joints["shin_" + side]
	var foot: Node3D = joints["foot_" + side]
	var goal := sole(side).lerp(at, weight)
	var hips: Transform3D = joints.hips.global_transform
	var hip := hips * thigh.position
	var level := Basis(Vector3.UP, global_rotation.y + (-1.0 if side == "r" else 1.0) * deg_to_rad(_stance[3]))
	var tip := -0.35 * sin(PI * swing) if swing < 1.0 else 0.0
	# From the toe, on which it turns, to the ankle.
	var toe := shoe().x * 0.95
	var tip_at := goal + level * Vector3(0, 0, -toe)
	var arch := Vector3(0, KarakuriParts.SOLE * _foot, toe + 0.025 * _foot)
	var most := (_thigh + _shin) * 0.99
	# A leg that would not reach lifts its heel, as far as that helps.
	for attempt in 4:
		var short := hip.distance_to(tip_at + level * (Basis(Vector3.RIGHT, tip) * arch)) - most
		if short <= 0.0 or tip < -0.8:
			break
		tip -= short / arch.z
	tip = maxf(tip, -0.9)
	var set_down := level * Basis(Vector3.RIGHT, tip)
	var to := (hips.affine_inverse() * (tip_at + set_down * arch) - thigh.position).limit_length(most)
	var ik := _leg_ik(to, _thigh, _shin)
	thigh.basis = ik[0]
	shin.basis = Basis(Vector3.RIGHT, ik[1])
	foot.basis = foot.basis.orthonormalized().slerp((shin.global_basis.inverse() * set_down).orthonormalized(), weight)


## Ankles cancel the leg angles so soles stay level; a lifted foot keeps part of its swing.
func _flatten_feet(name_: String) -> void:
	for side: String in ["r", "l"]:
		var a: Vector3 = _spin.get("thigh_" + side, Vector3.ZERO)
		var b: Vector3 = _spin.get("shin_" + side, Vector3.ZERO)
		var pitch: float = a.x + b.x + _spin.get("rig", Vector3.ZERO).x
		_spin["foot_" + side] = Vector3(-pitch * (0.72 if name_ in ["walk", "move"] else 1.0), signf(1.0 if side == "l" else -1.0) * deg_to_rad(_stance[3]), -a.z)


## Broken parts barely follow the anim and hang from their joints.
func _droop() -> void:
	for side: String in ["r", "l"]:
		if _broken.get("arm_" + side, false):
			var k := 1.0 if side == "r" else -1.0
			_spin["arm_" + side] = _spin.get("arm_" + side, Vector3.ZERO) * 0.12
			_spin["fore_" + side] = _spin.get("fore_" + side, Vector3.ZERO) * 0.1
			_move("arm_" + side, Vector3(0, -0.028, 0))
			_turn("arm_" + side, -9, 0, k * 3)
			_turn("fore_" + side, -6, k * 30, k * -9)
	if _broken.get("head", false):
		_turn("head", -20, 8, 19)
		_move("head", Vector3(0, -0.018, 0))
	if _broken.get("torso", false):
		_turn("chest", -16, 0, -8)
	if _broken.get("legs", false) and anim != "defeat":
		_turn("hips", 0, 0, 6)
		_turn("thigh_r", 27)
		_turn("shin_r", -50)
		_turn("thigh_l", -4, 0, -7)
