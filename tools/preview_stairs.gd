extends SceneTree
## Walks the player and their karakuri up and down every outdoor stair and measures their soles against the steps as
## they are drawn. Args after "--": names of the ways to try (all by default), "shots" for stills from the side,
## which are saved as artifacts/stairs_<way>_<gait>_<n>.png, "flat" to walk them without minding the steps, "slant" to
## cross them at an angle and stop there ("slant run" at a run), "stand" to stand about their edges facing every way.
## Run it with --fixed-fps 60, or the frames are as long as the machine takes.

const SIDE := 8 ## collision layer that holds the drawn meshes


## Looks at the bodies once everybody has moved: at the start of a frame a body is already a tick ahead of its legs.
class After:
	extends Node
	signal moved

	func _init() -> void:
		process_priority = 1000

	func _process(_delta: float) -> void:
		moved.emit()


var _after := After.new()
var _city: CityBuilder
var _truth := StaticBody3D.new()
var _ways := {}
var _camera := Camera3D.new()
var _flight: CityStairs.Flight ## the stair somebody is set down on
var _trace := OS.get_cmdline_user_args().has("trace")
var _fails := 0
var _soles := {} ## MeshInstance3D -> the points of it that can touch the ground


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var shots := args.has("shots")
	var world := Node3D.new()
	root.add_child(world)
	Toon.add_daylight(world)
	_city = CityBuilder.new()
	world.add_child(_city)
	_city.build()
	for n in world.find_children("*", "WorldEnvironment", true, false):
		CityBuilder.apply_sky((n as WorldEnvironment).environment)
	_truth.collision_layer = SIDE
	_truth.collision_mask = 0
	for n in _city.get_children():
		var id := String(n.name)
		if n is MeshInstance3D and not (id.begins_with("Caster") or id.begins_with("Water") or id.begins_with("Shade") or id.begins_with("Backdrop")):
			var node := CollisionShape3D.new()
			node.shape = (n as MeshInstance3D).mesh.create_trimesh_shape()
			node.transform = (n as Node3D).transform
			_truth.add_child(node)
	_city.add_child(_truth)
	world.add_child(_camera)
	world.add_child(_after)
	_camera.fov = 56
	root.get_node("Game").start_new("Noa", {"hair": "short"}, "ember", "tsubame")
	var lamp := CityLayout.LIGHTHOUSE
	var hall: Vector3 = CityLayout.CABLE[0]
	var flank := hall.x + CityLandmarks.STAIR_IN + CityLandmarks.STAIR_W / 2
	_ways = {
		"shrine": [Vector3(CityLayout.STAIR_X, 0, -74.5), Vector3(CityLayout.STAIR_X, 12, -102.5)],
		"lighthouse": [lamp + Vector3(0, 0, -13), lamp + Vector3(0, CityLandmarks.LIGHTHOUSE_RISE * 5, -9.4)],
		"station": [Vector3(flank, 0, hall.z + CityLandmarks.STAIR_FOOT - 1.5), Vector3(flank, CityLandmarks.DECK_Y, hall.z + CityLandmarks.STAIR_TOP + 0.6)],
	}
	await physics_frame
	await physics_frame
	for way: String in _ways:
		if Array(args).any(func(a: String) -> bool: return _ways.has(a)) and not args.has(way):
			continue
		if args.has("stand") or args.has("slant"):
			if args.has("stand"):
				await _stand(way, shots)
			if args.has("slant"):
				for down: bool in [false, true]:
					for angle: float in [35.0, 60.0, 80.0]:
						await _slant(way, down, angle, args.has("run"), shots)
			continue
		for down: bool in [false, true]:
			for gait: String in ["walk", "run"]:
				await _go(way, down, gait, shots)
	quit(_fails)


func _go(way: String, down: bool, gait: String, shots: bool) -> void:
	var a: Vector3 = _ways[way][1 if down else 0]
	var b: Vector3 = _ways[way][0 if down else 1]
	var player: CharacterBody3D = load("res://src/presentation/explore/player.gd").new()
	_city.add_child(player)
	player.lift = _city.lift
	var ahead := b - a
	player.place(Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.z)), a))
	var bot: CharacterBody3D = load("res://src/presentation/explore/companion.gd").new()
	_city.add_child(bot)
	bot.lift = _city.lift
	bot.setup(player)
	bot.snap()
	bot.global_position = a - (ahead * Vector3(1, 0, 1)).normalized() * 1.1 # behind them: a stair can be too narrow for two
	bot._settle()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("as="): # another family of karakuri, with legs of its own length
			var family := arg.trim_prefix("as=")
			bot.model.build({"head": family, "torso": family, "arm_l": family, "arm_r": family, "legs": family}, Color.WHITE)
	if OS.get_cmdline_user_args().has("flat"): # as if there were no steps, to compare
		player.model.stairs = Callable()
		bot.model.stairs = Callable()
	for i in 20:
		await _after.moved
	_camera.make_current()
	Input.action_press("move_forward")
	if gait == "run":
		Input.action_press("run")
	var label := "%s_%s_%s" % [way, "down" if down else "up", gait]
	var logs := {player: _log(), bot: _log()}
	var shot := 0
	var seconds := 0.0
	var tick := 0
	var stop_at := lerpf(a.y, b.y, 0.55)
	while seconds < 25.0 and absf(player.global_position.z - b.z) > 0.3:
		await _after.moved
		seconds += 1.0 / 60.0
		tick += 1
		for body: Node3D in logs:
			_measure(body.model, logs[body])
		var part := (player.global_position.z - a.z) / (b.z - a.z)
		if shots and part > 0.4 and shot < 6 and tick % 3 == 0:
			await _still("%s_%d" % [label, shot], player, bot)
			shot += 1
		if part > 0.55 and stop_at != INF and gait == "walk":
			# Halfway they stand for a moment.
			stop_at = INF
			Input.action_release("move_forward")
			for body: Node3D in logs:
				logs[body].hips.append(NAN)
			for i in 90:
				await _after.moved
				if i > 60:
					for body: Node3D in logs:
						_measure(body.model, logs[body].still)
			if shots:
				await _still(label + "_still", player, bot)
			Input.action_press("move_forward")
	Input.action_release("move_forward")
	Input.action_release("run")
	for body: Node3D in logs:
		var who := "player" if body == player else "robot"
		print("%-22s %-7s %.1fs  %s" % [label, who, seconds, _tell(logs[body])])
		if not OS.get_cmdline_user_args().has("flat") and (_mean(logs[body].deep) > 0.025 or _mean(logs[body].float) > 0.025 or seconds >= 25.0):
			_fails += 1
			print("FAIL %s: the %s does not step on the stair" % [label, who])
	player.queue_free()
	bot.queue_free()
	await _after.moved


## Lets that much time of the town pass, whatever the frame rate.
func _wait(seconds: float) -> void:
	while seconds > 0.0:
		await _after.moved
		seconds -= root.get_process_delta_time()


## Someone set down on the steps, at `s` meters along the flight and `across` its middle: the player, or the bare rig
## of a karakuri, which goes where it is told.
func _set_down(flight: CityStairs.Flight, robot: bool, s: float, across: float, way: Vector3) -> Node3D:
	var at := flight.foot + flight.way * s + flight.way.cross(Vector3.UP) * across
	at.y = flight.slope(at)
	var facing := Basis(Vector3.UP, atan2(-way.x, -way.z))
	if robot:
		var rig := KarakuriModel.new()
		_city.add_child(rig)
		var family := "kamado"
		rig.build({"head": family, "torso": family, "arm_l": family, "arm_r": family, "legs": family}, Color.WHITE)
		rig.play("move")
		rig.stairs = CityStairs.at
		rig.paving = _city.lift
		rig.transform = Transform3D(facing, at)
		return rig
	var player: CharacterBody3D = load("res://src/presentation/explore/player.gd").new()
	_city.add_child(player)
	player.lift = _city.lift
	player.place(Transform3D(facing, at))
	return player


func _rig(body: Node3D) -> ActorRig:
	return body if body is ActorRig else body.model


## How a body holds itself, in cm: how much shorter its legs stand than on the level, how far the hips are from over
## the feet and how far apart those are, to their own sides.
func _stance(model: ActorRig) -> Vector3:
	var hips: Vector3 = model.joints.hips.global_position
	var r := model.sole("r")
	var l := model.sole("l")
	var middle := (r + l) / 2
	return Vector3(model.leg() + model.hip_drop() - (hips.y - minf(r.y, l.y)), Vector2(middle.x - hips.x, middle.z - hips.z).length(),
			(r - l).dot(model.global_basis.x.normalized())) * 100


func _stand(id: String, shots: bool) -> void:
	var flight: CityStairs.Flight = CityStairs.flights()[["shrine", "lighthouse", "station"].find(id)]
	_flight = flight
	var top := flight.noses.size() - 1
	for robot: bool in [false, true]:
		for place: Array in [["foot", 0], ["middle", top / 2], ["top", top]]:
			for across: Array in [["", 0.0], ["left", -flight.half + 0.3], ["right", flight.half - 0.3]]:
				# Many at once: they do not mind each other.
				var bodies: Array[Node3D] = []
				for off: float in [-0.25, -0.1, 0.0, 0.1, 0.25]:
					for turn in 8:
						if shots and (off != 0.0 or turn not in [1, 5]):
							continue
						bodies.append(_set_down(flight, robot, flight.noses[place[1]] + off, across[1], flight.way.rotated(Vector3.UP, turn * TAU / 8)))
						if bodies[-1] is CharacterBody3D:
							bodies[-1].collision_layer = 0
				await _wait(1.3)
				var worst := Vector3(-INF, -INF, INF)
				var deep: Array = []
				for body in bodies:
					var stance := _stance(_rig(body))
					worst = Vector3(maxf(worst.x, stance.x), maxf(worst.y, stance.y), minf(worst.z, stance.z))
					var log := _log()
					_measure(_rig(body), log)
					deep.append(log.deep[0])
				if shots:
					_camera.make_current()
					for i in bodies.size():
						for body in bodies:
							body.visible = body == bodies[i]
						await process_frame
						var mid := _rig(bodies[i]).global_position + Vector3.UP * 0.6
						_camera.look_at_from_position(mid + Vector3(-1.6 if across[1] * -flight.way.z > 0.0 else 1.6, 1.1, 1.2), mid)
						await RenderingServer.frame_post_draw
						root.get_texture().get_image().save_png("res://artifacts/stairs_%s_stand_%s%s_%s_%d.png" % [id, place[0], across[0], "robot" if robot else "player", i])
				for body in bodies:
					body.queue_free()
				print("%-11s stand %-6s %-7s %-5s knees %.1f cm off balance %.1f cm feet apart %.1f cm deep %.1f cm, over 2 cm %d of %d" % [
						id, "robot" if robot else "player", place[0], across[0], worst.x, worst.y, worst.z, _top(deep, 1.0) * 100, deep.filter(func(d: float) -> bool: return d > 0.02).size(), deep.size()])


func _slant(id: String, down: bool, angle: float, run: bool, shots: bool) -> void:
	var flight: CityStairs.Flight = CityStairs.flights()[["shrine", "lighthouse", "station"].find(id)]
	_flight = flight
	var way := (flight.way * (-1.0 if down else 1.0)).rotated(Vector3.UP, deg_to_rad(angle))
	var over := flight.way.cross(Vector3.UP)
	var side := signf(way.dot(over))
	for robot: bool in [false, true]:
		var body := _set_down(flight, robot, flight.noses[mini(flight.noses.size() / 2, 12)] + (flight.deep / 2 if down else 0.0), -side * (flight.half - 0.6), way)
		var rig := _rig(body)
		await _wait(1.0)
		_camera.make_current()
		if not robot:
			Input.action_press("move_forward")
			if run:
				Input.action_press("run")
		var log := _log()
		var halt := _log()
		var crossed := INF
		var apart := 0.0
		var shot := 0
		var going := true
		var i := 0
		var spent := 0.0
		while spent < 4.6:
			spent += root.get_process_delta_time()
			i += 1
			if going and ((body.global_position - flight.foot).dot(over) * side > flight.half - 0.45 or spent > 3.3):
				going = false
				Input.action_release("move_forward")
				Input.action_release("run")
			if robot:
				var pace := (6.8 if run else 3.0) * (1.0 - 0.6 * absf(flight.steep(rig.global_position))) if going else 0.0
				rig.global_position += way * rig.pace * root.get_process_delta_time()
				var wide := flight.across(rig.global_position)
				rig.global_position += over * (clampf(wide, 0.42 - flight.half, flight.half - 0.42) - wide) # the parapet
				rig.global_position.y = flight.slope(rig.global_position)
				rig.travel(root.get_process_delta_time(), pace)
			await _after.moved
			if not going:
				_measure(rig, halt)
				continue
			_measure(rig, log)
			var gap := _stance(rig).z
			crossed = minf(crossed, gap)
			apart = maxf(apart, gap)
			if _trace and (gap < 3.0 or log.deep[-1] > 0.04):
				print("  slant %d %s %d apart %.1f deep %.1f feet %s" % [angle, "down" if down else "up", i, gap, log.deep[-1] * 100,
						rig.gait._feet.map(func(f: StairGait.Foot) -> String: return "%.2f:%s>%s" % [f.swing, f.from.snapped(Vector3.ONE * 0.01), f.to.snapped(Vector3.ONE * 0.01)])])
			if shots and i > (8 if run else 40) and i % (4 if run else 7) == 0 and shot < 6:
				await _still("%s_%s%d_%s_%s_%d" % [id, "dash" if run else "slant", angle, "down" if down else "up", "robot" if robot else "player", shot], body, body)
				shot += 1
		var stance := _stance(rig)
		if shots:
			await _still("%s_%s%d_%s_%s_end" % [id, "dash" if run else "slant", angle, "down" if down else "up", "robot" if robot else "player"], body, body)
		print("%-11s slant %d %-4s %-6s feet apart %.1f to %.1f cm | %s | halts deep p95 %.1f max %.1f | then stands: knees %.1f off balance %.1f apart %.1f" % [
				id, angle, "down" if down else "up", "robot" if robot else "player", crossed, apart, _tell(log), _top(halt.deep, 0.95) * 100, _top(halt.deep, 1.0) * 100, stance.x, stance.y, stance.z])
		body.queue_free()


func _log() -> Dictionary:
	return {"deep": [], "float": [], "slide": [], "hips": [], "was": {}, "still": {"deep": [], "float": [], "slide": [], "hips": [], "was": {}}}


## Depth of the deepest point of either shoe in the steps, height of the lower shoe over them, and how far that shoe
## moved since the last frame if it was the one that stood.
func _measure(model: Node3D, into: Dictionary) -> void:
	var deepest := 0.0
	var nearest := INF
	for side: String in ["r", "l"]:
		var node: Node3D = model.joints["shin_" + side if model is HumanModel else "foot_" + side]
		var part: MeshInstance3D = node.get_child(0)
		if not _soles.has(part):
			var low := PackedVector3Array()
			var points := (part.mesh.create_convex_shape(true, true) as ConvexPolygonShape3D).points
			var least := INF
			for p in points:
				least = minf(least, p.y)
			for p in points:
				if p.y < least + 0.03:
					low.append(p)
			_soles[part] = low
		var gap := INF
		var middle := Vector3.ZERO
		for p: Vector3 in _soles[part]:
			var at := part.global_transform * p
			middle += at / _soles[part].size()
			var under := _drawn(at)
			if _flight and under > _flight.tread(at) + 0.1: # a wall or a cheek beside the steps, which no foot is asked to mind
				continue
			gap = minf(gap, at.y - under)
		if _trace and gap < -0.03:
			var foot: StairGait.Foot = model.gait._feet[0 if side == "r" else 1]
			print("  " + ("player" if model is HumanModel else "robot") + " %s swing %.2f stood %.2f gap %.3f sole %s at %s give %.2f on %.1f stride %.2f" % [side, foot.swing, foot.stood, gap, model.sole(side).snapped(Vector3.ONE * 0.001), foot.at.snapped(Vector3.ONE * 0.001), model.gait._give, model.gait.on, model.stride])
		deepest = maxf(deepest, -gap)
		nearest = minf(nearest, gap)
		var was: Array = into.was.get(side, [middle, INF])
		if was[1] < 0.012 and gap < 0.012:
			into.slide.append(Vector2(middle.x - was[0].x, middle.z - was[0].z).length())
		into.was[side] = [middle, gap]
	into.deep.append(deepest)
	into.float.append(maxf(nearest, 0.0))
	into.hips.append(model.joints.hips.global_position.y)
	if _trace and into.hips.size() > 3 and absf(into.hips[-1] - 2.0 * into.hips[-2] + into.hips[-3]) > 0.03:
		print("  jolt %s %.1f cm at %s anim %s on %.2f give %.2f root %.3f cycle %.2f" % ["player" if model is HumanModel else "robot", 100.0 * (into.hips[-1] - 2.0 * into.hips[-2] + into.hips[-3]), model.global_position.snapped(Vector3.ONE * 0.01), model.anim, model.gait.on, model.gait._give, model.global_position.y, model.gait.cycle])


func _drawn(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.45, at + Vector3.DOWN * 1.5, SIDE)
	var hit := _city.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else -INF


func _tell(log: Dictionary) -> String:
	var jolt := 0.0
	for i in range(2, log.hips.size()):
		var bend := absf(log.hips[i] - 2.0 * log.hips[i - 1] + log.hips[i - 2])
		jolt = jolt if is_nan(bend) else maxf(jolt, bend)
	var out := "deep avg %.1f p95 %.1f max %.1f cm | floats avg %.1f p95 %.1f cm | slides avg %.1f cm/frame | hips jolt %.1f cm" % [_mean(log.deep) * 100, _top(log.deep, 0.95) * 100, _top(log.deep, 1.0) * 100,
		_mean(log.float) * 100, _top(log.float, 0.95) * 100, _mean(log.slide) * 100, jolt * 100]
	if log.has("still") and not log.still.deep.is_empty():
		out += " | standing: deep %.1f floats %.1f" % [_top(log.still.deep, 1.0) * 100, _top(log.still.float, 1.0) * 100]
	return out


func _mean(of: Array) -> float:
	return of.reduce(func(sum: float, v: float) -> float: return sum + v, 0.0) / maxi(of.size(), 1)


func _top(of: Array, share: float) -> float:
	var sorted := of.duplicate()
	sorted.sort()
	return sorted[mini(int(sorted.size() * share), sorted.size() - 1)] if not sorted.is_empty() else 0.0


func _still(id: String, player: Node3D, bot: Node3D) -> void:
	var mid: Vector3 = (_rig(player).global_position + _rig(bot).global_position) / 2 + Vector3.UP * 0.62
	# The parapets of the station and of the shrine hide the feet from the side: the lens stands over them, half ahead.
	_camera.look_at_from_position(mid + Vector3(2.6, 1.1, 0.0), mid + Vector3.UP * 0.2)
	_rig(player).visible = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/stairs_%s.png" % id)
