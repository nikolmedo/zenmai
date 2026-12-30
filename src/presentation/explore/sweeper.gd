class_name Sweeper
extends Node3D
## A street-sweeping robot on a small beat round its home: rolls from spot to spot, scrubs, looks about, gives way
## and says hello. It moves in straight legs that were felt out beforehand, and turns where it stands.

signal beeped

const SIGHT := 60.0 ## meters from the camera beyond which it is neither drawn nor moved
const SPEED := 0.78
const GIRTH := 0.62 ## room it needs along a leg
const TURNING := 0.78 ## and where it turns, or scrubs a little back and forth
const SWING := 1.12 ## and where it scrubs and waves with its arm out; elsewhere it turns with the arm up
const FOLDED := Vector2(1.2, 0.36) ## tilt and turn of the arm held up, which keep it within its girth
const BODY := 0.55 ## radius of the round body that is felt: it may turn beside somebody without pushing them
const HALT := 1.2 ## distance kept from whoever stands in its way
const MINDS := 2.4 ## meters ahead that it looks for them
const PATIENCE := 2.5 ## seconds before it goes back the way it came
const LOW := 0.02 ## the model leaves this much under its brushes, and here they touch the ground
const DRIES := 7.0 ## seconds until the ground it wetted is dry
const HELLO := 2.8 ## how near the player is greeted

enum Doing { SCRUB, LOOK, TURN, ROLL, GREET }

static var _parts := {}
static var _out: Array[Sweeper] = []

var doing := Doing.SCRUB
var beat: Beat
var _home := Vector3.ZERO
var _city: CityBuilder
var _minds: Array[Node3D] = [] ## the player first, then whoever else is given way to besides the strollers
var _at := 0 ## the spot of the beat it is at or comes from
var _to := 0 ## and the one it goes to; the same when it only turns
var _yaw := 0.0
var _want := 0.0
var _spin := 0.0
var _pace := 0.0
var _left := 2.0 ## seconds left of what it is doing
var _since := 0.0 ## seconds since it began, or since it faces whoever it greets
var _slid := 0.0 ## meters off its spot while it scrubs back and forth
var _held := 0.0
var _greeted := false
var _beeps := 0
var _clock := randf() * 10.0
var _owed := 0.0
var _born := -1 ## physics frame it was put in the street: walls are felt from a few frames later
var _shaded := false
var _roomy := false ## there is room for the arm where it is
var _raised := 0.0
var _gaze := 0.0
var _gaze_to := 0.0
var _gaze_in := 0.0
var _blink := 2.0
var _bristling := 0.0
var _model := Node3D.new()
var _head := Node3D.new()
var _eyes := Node3D.new()
var _wide: MeshInstance3D
var _glad: MeshInstance3D
var _arm: MeshInstance3D
var _beacon: MeshInstance3D
var _shade: MeshInstance3D ## soft shade on the paving, which stays there when it hops
var _brushes: Array[MeshInstance3D] = []
var _casts: Array[MeshInstance3D] = []
var _wet := ImmediateMesh.new() ## the trail it leaves, one draw
var _drops: Array[Array] = [] ## along it: [where, half its width to one side, when, whether a stretch begins here]
var _wet_in := 0.0
var _body_shape: CollisionShape3D
var _hum_sfx: AudioStreamPlayer3D
var _hum_level := 0.0


## The ground a sweeper works: spots, the first of them its home, and which of them have a clear way between them.
## Every spot can be reached from home and back. `ok.call(point, girth)` tells where it may be.
class Beat:
	extends RefCounted

	const RAYS := 12
	const REACH := 4.2
	const LEAST := 1.2
	const STEP := 0.2

	var spots: Array[Vector3] = []
	var ways: Array[Array] = [] ## for each spot, the numbers of those it leads to
	var done := false
	var _ok: Callable
	var _turn: float
	var _ray := 0
	var _pair := Vector2i(1, 2)

	func _init(home: Vector3, yaw: float, ok: Callable) -> void:
		_ok = ok
		_turn = yaw
		spots.append(home)
		ways.append([])

	## Feels out one leg. Called once a frame until it is `done`.
	func survey() -> void:
		if _ray < RAYS:
			_reach_out(Vector3.FORWARD.rotated(Vector3.UP, _turn + TAU * _ray / RAYS))
			_ray += 1
		elif _pair.y >= spots.size():
			_pair = Vector2i(_pair.x + 1, _pair.x + 2)
			done = _pair.y >= spots.size()
		else:
			var length := spots[_pair.x].distance_to(spots[_pair.y])
			if length > LEAST and length < REACH * 1.2 and open(spots[_pair.x], spots[_pair.y]):
				_join(_pair.x, _pair.y)
			_pair.y += 1

	## True when the whole way from one point to another is clear.
	func open(from: Vector3, to: Vector3) -> bool:
		var steps := ceili(from.distance_to(to) / STEP)
		for i in range(1, steps + 1):
			if not _ok.call(from.lerp(to, float(i) / steps), Sweeper.GIRTH):
				return false
		return true

	## The furthest spot that way with room to turn.
	func _reach_out(way: Vector3) -> void:
		var furthest := 0.0
		var d := STEP
		while d <= REACH and _ok.call(spots[0] + way * d, Sweeper.GIRTH):
			if d >= LEAST and _ok.call(spots[0] + way * d, Sweeper.TURNING):
				furthest = d
			d += STEP
		if furthest > 0.0:
			spots.append(spots[0] + way * furthest)
			ways.append([])
			_join(0, spots.size() - 1)

	func _join(a: int, b: int) -> void:
		ways[a].append(b)
		ways[b].append(a)


## Puts one at every home the town left for them. `minds` are the player and whoever else they give way to; `hail` is
## called for each beep of a greeting.
static func send_out(town: Node3D, city: CityBuilder, minds: Array[Node3D], hail: Callable) -> void:
	for home in city.sweepers:
		var bot := Sweeper.new()
		bot.setup(home, city, minds)
		if hail.is_valid():
			bot.beeped.connect(hail)
		town.add_child(bot)


## True when one of them stands within `girth` of `at`.
static func stands_at(at: Vector3, girth: float) -> bool:
	for bot in _out:
		var to := bot.position - at
		if absf(to.y) < 1.2 and to.x * to.x + to.z * to.z < (girth + GIRTH) * (girth + GIRTH):
			return true
	return false


func setup(home: Transform3D, city: CityBuilder, minds: Array[Node3D]) -> void:
	_city = city
	_minds = minds
	_home = Vector3(home.origin.x, 0.0, home.origin.z) # on the floor: what is drawn over it is city.lift's business
	_yaw = home.basis.get_euler().y
	position = _home
	rotation.y = _yaw
	beat = Beat.new(_home, _yaw, _may_be)
	add_child(_model)
	_casts.append(_attach(_model, "body"))
	_model.add_child(_head)
	_head.position = CityTech.BOT_HEAD
	_casts.append(_attach(_head, "head"))
	_head.add_child(_eyes)
	_eyes.basis = Basis(Vector3.RIGHT, CityTech.BOT_TILT)
	_wide = _attach(_eyes, "eyes")
	_glad = _attach(_eyes, "glad")
	_glad.visible = false
	_beacon = _attach(_model, "beacon")
	_beacon.position = CityTech.BOT_BEACON
	_arm = _attach(_model, "arm")
	_arm.position = CityTech.BOT_ARM
	_casts.append(_arm)
	for s: float in [1.0, -1.0]:
		var brush := _attach(_model, "brush")
		brush.position = CityTech.BOT_BRUSH * Vector3(s, 1, 1)
		_brushes.append(brush)
	_shade = _attach(self, "shade")
	var trail := MeshInstance3D.new()
	trail.mesh = _wet
	trail.material_override = CityMaterials.shade()
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.top_level = true
	add_child(trail)
	_raised = city.lift(_home)
	_model.position.y = _raised
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	_body_shape = CollisionShape3D.new()
	var round := CylinderShape3D.new()
	round.radius = BODY
	round.height = 0.95
	_body_shape.shape = round
	_body_shape.position.y = 0.5
	body.add_child(_body_shape)
	add_child(body)
	_hum_sfx = Audio.make_loop_3d("sweeper", 15.0, 2.8)
	_hum_sfx.position = Vector3(0, 0.35, 0)
	add_child(_hum_sfx)


## Also when the town is put away for a duel and brought back.
func _enter_tree() -> void:
	_born = Engine.get_physics_frames()
	_out.append(self)
	Traffic.ride(self) # pigeons get out of its way


func _exit_tree() -> void:
	if _hum_sfx:
		_hum_sfx.stop()
		_hum_sfx.volume_db = Audio.SILENCE
		_hum_level = 0.0
	_out.erase(self)
	Traffic.park(self)


func _process(delta: float) -> void:
	_owed += delta
	if not visible and _owed < 0.2:
		return
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < SIGHT
	if near != visible:
		visible = near
		_body_shape.disabled = not near
	if not near:
		if _hum_sfx and _hum_sfx.playing:
			_hum_sfx.stop()
			_hum_level = 0.0
		_owed = 0.0
		return
	var every := ActorRig.every_for(camera, global_position)
	if every > 1 and (Engine.get_process_frames() + (get_instance_id() >> 24)) % every != 0:
		return
	if _shaded != ActorRig.shadow_for(camera, global_position):
		_shaded = not _shaded
		for part in _casts:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _shaded else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	delta = minf(_owed, 0.1)
	_owed = 0.0
	if not beat.done and Engine.get_physics_frames() > _born + 3:
		beat.survey()
	_clock += delta
	_since += delta
	_left -= delta
	_attend()
	match doing:
		Doing.SCRUB:
			_scrub(delta)
		Doing.LOOK:
			_look_about(delta)
		Doing.TURN:
			_turn(delta, _want)
			if _to == _at: # back over its spot, if a greeting caught it off it
				position = position.move_toward(beat.spots[_at], delta * 0.12)
			if absf(angle_difference(_yaw, _want)) < 0.03 and absf(_spin) < 0.3:
				_begin(Doing.ROLL if _to != _at else Doing.SCRUB, randf_range(2.5, 5.0))
		Doing.ROLL:
			_roll(delta)
		Doing.GREET:
			_greet(delta)
	_pose(delta)
	_update_hum(camera.global_position.distance_to(global_position), delta)
	_wet_in -= delta
	if _wet_in <= 0.0:
		_wet_in = 0.2
		_trail()


func _begin(what: Doing, seconds := 0.0) -> void:
	doing = what
	_left = seconds
	_since = 0.0
	_held = 0.0
	_slid = 0.0
	_pace = 0.0
	_beeps = 0
	_roomy = what != Doing.ROLL and is_inside_tree() and Engine.get_physics_frames() > _born + 3 and _may_be(position, SWING)


## The player who comes close is greeted, once until they go away again.
func _attend() -> void:
	var to := _minds[0].global_position - global_position
	var away := Vector2(to.x, to.z).length()
	if away > HELLO + 2.5:
		_greeted = false
	elif away < HELLO and absf(to.y) < 1.5 and not _greeted:
		_greeted = true
		_begin(Doing.GREET, 7.0)


## On to somewhere else on the beat, or another way round where it stands when there is nowhere to go.
func _set_out() -> void:
	var open: Array = beat.ways[_at].filter(func(n: int) -> bool: return not _crowded(beat.spots[_at], beat.spots[n]))
	if open.size() > 1:
		open.erase(_to if _to != _at else -1)
	if open.is_empty():
		_to = _at
		_want = _yaw + randf_range(0.7, 2.4) * (1.0 if randf() < 0.5 else -1.0)
		_begin(Doing.TURN)
	else:
		_head_for(open.pick_random())


func _head_for(spot: int) -> void:
	_to = spot
	var away := beat.spots[spot] - position
	if away.length() > 0.05:
		_want = atan2(-away.x, -away.z)
	_begin(Doing.TURN)


func _turn(delta: float, want: float) -> void:
	_spin = move_toward(_spin, clampf(angle_difference(_yaw, want) * 3.5, -1.5, 1.5), delta * 5.0)
	_yaw = wrapf(_yaw + _spin * delta, -PI, PI)
	rotation.y = _yaw


func _roll(delta: float) -> void:
	var away := beat.spots[_to] - position
	var left := away.length()
	var ahead := away / maxf(left, 0.001)
	var free := _free(ahead)
	var most := minf(SPEED * clampf((free - HALT) / 0.6, 0.0, 1.0), sqrt(1.2 * left) + 0.05)
	_pace = move_toward(_pace, most, delta * (0.8 if most > _pace else 3.0))
	var step := minf(_pace * delta, left)
	position += ahead * step
	if left - step < 0.02:
		var from := _at
		_at = _to
		_to = from # not straight back, see _set_out()
		var luck := randf()
		if luck < 0.5:
			_begin(Doing.SCRUB, randf_range(2.5, 5.0))
		elif luck < 0.75:
			_begin(Doing.LOOK, randf_range(2.0, 3.6))
		else:
			_set_out()
		return
	_held = _held + delta if most <= 0.0 else 0.0
	if _held > PATIENCE:
		var back := _at
		_at = _to
		_head_for(back)


## Back and forth over one spot, on the spot when somebody stands too near for that.
func _scrub(delta: float) -> void:
	var ahead := -basis.z
	var ease_out := clampf(minf(_since, _left) / 0.5, 0.0, 1.0)
	var slide := sin(_since * 2.6) * 0.17 * ease_out
	var step := move_toward(_slid, slide, delta * 0.6) - _slid
	if _free(ahead * signf(step)) > HALT:
		position += ahead * step
		_slid += step
	if _left <= 0.0:
		if randf() < 0.35:
			_begin(Doing.LOOK, randf_range(1.6, 3.0))
		else:
			_set_out()


func _look_about(_delta: float) -> void:
	if _left <= 0.0:
		_set_out()


## Faces the player, looks glad, hops twice and waves its brush. Then back to work.
func _greet(delta: float) -> void:
	var to := _minds[0].global_position - global_position
	var want := atan2(-to.x, -to.z)
	_turn(delta, want)
	if absf(angle_difference(_yaw, want)) > 0.5 and _beeps == 0:
		_since = 0.0
	for hop in HOPS.size():
		if _beeps == hop and _since > HOPS[hop].x:
			_beeps += 1
			Audio.play_at("talk", global_position + Vector3(0, 0.8, 0), 16.0, 3.0, -3.0)
			beeped.emit()
	if _since > 3.4 or _left <= 0.0:
		_resume()


## From wherever it was stopped on to where it was going: that way was felt out.
func _resume() -> void:
	if position.distance_to(beat.spots[_to]) < 0.3 or beat.ways[_at].is_empty():
		_set_out()
	else:
		_head_for(_to)


## Meters ahead with nobody on them: the player, their karakuri, strollers and theirs.
func _free(ahead: Vector3) -> float:
	var free := MINDS
	for body in _minds:
		free = minf(free, _gap(body, ahead))
	for walker in Traffic._walkers:
		if walker.visible:
			free = minf(free, _gap(walker, ahead))
			if walker.partner:
				free = minf(free, _gap(walker.partner, ahead))
	return free


func _gap(body: Node3D, ahead: Vector3) -> float:
	var to := body.global_position - global_position
	var along := to.x * ahead.x + to.z * ahead.z
	if absf(to.y) > 1.8 or along < -0.15 or along > MINDS or absf(to.x * ahead.z - to.z * ahead.x) > 0.92:
		return MINDS
	return maxf(along, 0.0)


## True when somebody who stays stands on the way between two spots: they may have come after it was felt out.
func _crowded(from: Vector3, to: Vector3) -> bool:
	for child in get_parent().get_children():
		if not (child is Npc and child.stays()):
			continue
		for body: Node3D in [child, child.partner]:
			if body and body.global_position.distance_squared_to(from) < 64.0 \
					and Geometry3D.get_closest_point_to_segment(body.global_position, from, to).distance_to(body.global_position) < 1.0:
				return true
	return false


## Where it may be: what the town leaves clear, off the gears that lie low and off the street company.
func _may_be(at: Vector3, girth: float) -> bool:
	for gear in GearHunt.SPOTS:
		if gear.y < 2.0 and Vector2(gear.x - at.x, gear.z - at.z).length() < 1.2:
			return false
	for one: Array in Cast.COMPANY:
		if one[0].distance_to(at) < (1.9 if one[4] else 1.3):
			return false
	return _city.sweepable(at, girth, _home)


const HOPS: Array[Vector3] = [Vector3(0.45, 0.32, 0.13), Vector3(0.82, 0.26, 0.08)] ## when, how long, how high


func _pose(delta: float) -> void:
	var soon := 1.0 - exp(-delta * 9.0)
	var greeting := doing == Doing.GREET and _beeps > 0
	var sweeping := doing in [Doing.SCRUB, Doing.TURN, Doing.ROLL] and _held <= 0.4
	_raised = lerpf(_raised, _city.lift(position, false), 1.0 - exp(-delta * 12.0))
	var hop := 0.0
	if doing == Doing.GREET:
		for one in HOPS:
			var t := (_since - one.x) / one.y
			if t > 0.0 and t < 1.0:
				hop = sin(t * PI) * one.z
	_shade.position.y = _raised + 0.02
	_model.position.y = _raised - LOW + hop + (absf(sin(_clock * 20.0)) * 0.006 if sweeping else 0.0)
	_model.rotation.x = lerpf(_model.rotation.x, 0.05 if greeting else 0.0, soon)
	_bristling = lerpf(_bristling, (13.0 if doing == Doing.SCRUB else 8.0) if sweeping else 0.0, 1.0 - exp(-delta * 4.0))
	for i in 2:
		_brushes[i].rotation.y = wrapf(_brushes[i].rotation.y + _bristling * delta * (1.0 if i else -1.0), -PI, PI)
	# The arm scrubs from side to side, and waves.
	var reach := Vector2(0.0, -0.05)
	if doing == Doing.ROLL and _held <= 0.0:
		reach.y = 0.03 + 0.05 * sin(_clock * 2.4) # straight ahead, within the width of the way it felt out
	elif not _roomy:
		reach = FOLDED + Vector2(0.04 * sin(_clock * 5.0) if sweeping else 0.0, 0.0)
	elif greeting:
		reach = Vector2(0.85, -0.12 + 0.24 * sin(_clock * 9.0))
	elif doing == Doing.SCRUB:
		reach = Vector2(0.03 * absf(sin(_clock * 5.0)), -0.12 + 0.17 * sin(_clock * 5.0))
	elif sweeping:
		reach.y += 0.06 * sin(_clock * 2.4)
	_arm.rotation.x = lerpf(_arm.rotation.x, reach.x, soon)
	_arm.rotation.y = lerpf(_arm.rotation.y, reach.y, soon)
	_face(delta, soon)
	_beacon.visible = fmod(_clock, 0.4 if greeting else 1.1) < (0.2 if greeting else 0.6)


func _update_hum(distance: float, delta: float) -> void:
	if _hum_sfx == null:
		return
	var active := doing in [Doing.SCRUB, Doing.ROLL] and _held <= 0.4
	var target := 0.0
	if active and distance < 14.0:
		var f := 1.0 - smoothstep(2.5, 14.0, distance)
		target = f * f
	_hum_level = lerpf(_hum_level, target, 1.0 - exp(-delta * 5.0))
	if target <= 0.001 and _hum_level < 0.005:
		_hum_level = 0.0
	if _hum_level <= 0.0:
		if _hum_sfx.playing:
			_hum_sfx.stop()
		return
	_hum_sfx.volume_db = -14.0 + linear_to_db(_hum_level)
	if not _hum_sfx.playing and _hum_sfx.stream != null:
		_hum_sfx.play(randf() * maxf(_hum_sfx.stream.get_length() - 0.1, 0.0))


## The damp stripe behind it, dark where it has just been and drying from its far end.
func _trail() -> void:
	if doing == Doing.ROLL and _pace > 0.05:
		_drops.append([position + Vector3.UP * (_raised + 0.015), basis.x * 0.27, _clock, _since < 0.5 or _drops.is_empty()])
	while not _drops.is_empty() and _clock - _drops[0][2] > DRIES:
		_drops.pop_front()
	_wet.clear_surfaces()
	var strips := 0
	for i in range(1, _drops.size()):
		var from := _drops[i - 1]
		var to := _drops[i]
		if to[3]:
			continue
		if strips == 0:
			_wet.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		strips += 1
		for corner: Array in [[from, 1.0], [to, 1.0], [to, -1.0], [from, 1.0], [to, -1.0], [from, -1.0]]:
			_wet.surface_set_color(CityMesh.tone(0.55 * (1.0 - (_clock - corner[0][2]) / DRIES)))
			_wet.surface_add_vertex(corner[0][0] + corner[0][1] * corner[1])
	if strips > 0:
		_wet.surface_end()


## Head and eyes: toward the player who is near and ahead, or here and there.
func _face(delta: float, soon: float) -> void:
	var to := _minds[0].global_position - global_position
	var toward := angle_difference(_yaw, atan2(-to.x, -to.z))
	_gaze_in -= delta
	if Vector2(to.x, to.z).length() < 5.0 and absf(toward) < 1.3 and (doing == Doing.GREET or _held > 0.0 or fmod(_clock, 5.0) < 2.2):
		_gaze_to = toward
		_gaze_in = 0.4
	elif _gaze_in <= 0.0:
		_gaze_in = randf_range(0.7, 1.3) if doing == Doing.LOOK else randf_range(1.4, 3.5)
		_gaze_to = randf_range(-0.6, 0.6) if doing == Doing.LOOK or randf() < 0.35 else 0.0
	_gaze = lerpf(_gaze, clampf(_gaze_to, -0.6, 0.6), 1.0 - exp(-delta * 6.0))
	_head.rotation.y = _gaze
	var up := 0.13 if doing == Doing.GREET else 0.09 if doing == Doing.LOOK else 0.0
	_head.position.y = lerpf(_head.position.y, CityTech.BOT_HEAD.y + up, soon * 0.7)
	# The eyes go first and the head follows.
	_eyes.position.x = clampf(-(_gaze_to - _gaze) * 0.09, -0.045, 0.045)
	_blink -= delta
	if _blink < -0.12:
		_blink = 0.18 if randf() < 0.2 else randf_range(1.8, 4.6)
	_glad.visible = doing == Doing.GREET and _beeps > 0
	_wide.visible = not _glad.visible
	_wide.scale.y = 0.14 if _blink < 0.0 else 1.0


func _attach(parent: Node3D, part: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _part(part)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # until somebody is near enough to see its shadow
	parent.add_child(node)
	return node


## The parts of CityTech.service_bot(), each about its own joint, all in the paint of the whole.
static func _part(part: String) -> ArrayMesh:
	if _parts.has(part):
		return _parts[part]
	var k := CityMesh.new()
	var flat := Transform3D(Basis(Vector3.RIGHT, -CityTech.BOT_TILT), Vector3.ZERO) # the eyes shut along the glass
	match part:
		"body":
			CityTech.bot_body(k)
			# What shows of the lamp while it is dark.
			k.cylinder(Transform3D(Basis(), CityTech.BOT_BEACON), 0.058, 0.038, 0.058, 16, Color("a8641f"))
		"head":
			CityTech.bot_head(k, Transform3D.IDENTITY)
			k.cylinder(Transform3D(Basis(), Vector3(0, -0.24, 0.02)), 0.11, 0.11, 0.2, 8, CityTech.INK) # its neck, sunk in the body
		"eyes":
			CityTech.bot_eyes(k, flat)
		"glad":
			CityTech.bot_eyes(k, flat, true)
		"beacon":
			CityTech.bot_beacon(k, Transform3D.IDENTITY)
		"arm":
			CityTech.bot_arm(k, Transform3D.IDENTITY)
		"brush":
			CityTech.bot_brush(k, Transform3D.IDENTITY)
			for i in 3: # dark bristles, so its turning shows
				var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3.0)
				k.strut(out * 0.142 + Vector3(0, 0.012, 0), out * 0.062 + Vector3(0, 0.077, 0), 0.045, 0.012, Color("9a6f35"))
		"shade":
			k.contact(Vector3.ZERO, 0.82)
	var paint := CityMaterials.fitted(CityTech.service_bot().kinds(), CityMaterials.PROPS)
	_parts[part] = k.shadow.to_mesh(CityMaterials.shade()) if part == "shade" else k.to_mesh(paint)
	return _parts[part]
