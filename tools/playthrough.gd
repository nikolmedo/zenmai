extends SceneTree
## Drives the real game scenes and saves screenshots. Parts can run in parallel:
## tools/shot.sh res://tools/playthrough.gd -- menus|walk|shops|duel|guides|yield|climb|pigeons|sweeper|finds|tides|register [heart]|perf|profile [es] [1600x900]
## `finds` takes posters, scraps, clocks, gears or posts; `tides` takes fishing (and the first and last post, to do
## some of them), board, riddles, album (and the first and last view), subjects, peddler (and one corner), bell or reach.

var _errors := 0
var _tag := ""
## Loaded at run time: naming the classes here would compile them before the `Audio` autoload that they play through.
var _sweeper_class: GDScript
var _cyclist_class: GDScript


func _initialize() -> void:
	await process_frame
	_sweeper_class = load("res://src/presentation/explore/sweeper.gd")
	_cyclist_class = load("res://src/presentation/explore/cyclist.gd")
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if not args.is_empty() else "walk"
	if "es" in args:
		TranslationServer.set_locale("es")
		_tag = "_es"
	else:
		TranslationServer.set_locale("en")
	var game := root.get_node("Game")
	game.saves = SaveRepository.new("user://test_play_%s%s" % ["_".join(args), _tag]) # never the player's own saves
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	if part == "menus":
		await _shot("title")
		main.show_creation()
		await _shot("creation")
		_finish(part)
		return
	game.start_new("Noa", {"skin": "f0c8a0", "hair": "spiky", "hair_color": "3b2a24", "top_color": "2f9fa8", "bottom_color": "34405c",
		"shoes_color": "3a3a48", "top": "jacket", "hat": "none", "accessory": "backpack"}, "gale", "tsubame")
	var started := Time.get_ticks_msec()
	await main.enter_city()
	print("city_ms=", Time.get_ticks_msec() - started)
	for arg in args: # after the game has set its own window
		var sides := arg.split("x")
		if sides.size() == 2 and sides[0].is_valid_int() and sides[1].is_valid_int():
			root.mode = Window.MODE_WINDOWED
			root.size = Vector2i(int(sides[0]), int(sides[1]))
			await process_frame
	await create_timer(0.3).timeout
	await call("_" + part, game, main, main._explore)
	_finish(part)


func _walk(_game: Node, _main: Node, city: Node) -> void:
	await _shot("city")
	var from: Vector3 = city.player.global_position
	Input.action_press("move_forward")
	await create_timer(1.0).timeout
	Input.action_release("move_forward")
	_expect(city.player.global_position.distance_to(from) > 1.0, "the player does not walk")
	for point in ["plaza", "bazaar", "workshop", "stadium", "lighthouse", "shrine", "pier"]:
		var spot: Transform3D = city.city.point(point)
		spot.origin -= spot.basis.z * 3.0 # in front of whoever stands there, looking at them
		spot.basis = spot.basis.rotated(Vector3.UP, PI + 0.35)
		city.player.place(spot)
		city.companion.snap()
		await _shot(point, 20)
		_expect(city.player.global_position.distance_to(spot.origin) < 1.5, "the player does not stand at " + point)


## The stair of the cable-car station takes the player up to its gallery and back down, and the barrier before
## the cabins holds even against a jump.
## Up the steps of the clock tower to its door, and back down to the grass.
func _lighthouse_steps(city: Node) -> void:
	var tower := CityLayout.LIGHTHOUSE
	var landing := CityLandmarks.LIGHTHOUSE_RISE * 5
	Input.action_release("move_forward")
	city.player.place(Transform3D(Basis(Vector3.UP, PI), tower + Vector3(0.6, 0, CityLandmarks.LIGHTHOUSE_STEPS[5] - 2.5)))
	city.companion.snap()
	await create_timer(0.4).timeout
	await _shot("tower_foot", 4)
	Input.action_press("move_forward")
	await create_timer(3.0).timeout
	var at: Vector3 = city.player.global_position - tower
	print("tower door=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y - landing) < 0.1 and at.z > -9.2 and at.z < -8.6, "the steps of the clock tower do not reach its door")
	await _shot("tower_door", 2)
	city.player.yaw = 0.0
	await create_timer(3.0).timeout
	at = city.player.global_position - tower
	print("tower down=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y) < 0.1 and at.z < CityLandmarks.LIGHTHOUSE_STEPS[5], "the way down the steps of the clock tower is blocked")
	# Off the side of the landing: whatever ledge of the plinth that reaches, it is no trap.
	city.player.place(Transform3D(Basis(Vector3.UP, -PI / 2), tower + Vector3(0.6, landing, -8.8)))
	await create_timer(4.0).timeout
	at = city.player.global_position - tower
	print("tower ledge=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(at.y > -0.05 and Vector2(at.x, at.z).length() > 6.5, "the side of the landing leads into the clock tower")
	await _shot("tower_ledge", 2)
	city.player.yaw = atan2(-at.x, -at.z)
	await create_timer(4.0).timeout
	at = city.player.global_position - tower
	print("tower off=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y) < 0.1 and Vector2(at.x, at.z).length() > CityLandmarks.LIGHTHOUSE_FOOT, "the plinth of the clock tower holds whoever steps onto it")
	# Jumped at from the grass, the tiers of the plinth are ledges to stand on and to step back off.
	city.player.place(Transform3D(Basis(Vector3.UP, PI / 2), tower + Vector3(CityLandmarks.LIGHTHOUSE_FOOT + 1.5, 0, 0.4)))
	for hop in 6:
		Input.action_press("jump")
		await create_timer(0.3).timeout
		Input.action_release("jump")
		await create_timer(0.6).timeout
	at = city.player.global_position - tower
	print("tower tier=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(at.y > -0.05 and Vector2(at.x, at.z).length() > 6.5, "a jump at the plinth of the clock tower ends inside it")
	await _shot("tower_tier", 2)
	city.player.yaw = -PI / 2
	await create_timer(4.0).timeout
	at = city.player.global_position - tower
	print("tower back=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y) < 0.1 and at.x > CityLandmarks.LIGHTHOUSE_FOOT, "the tiers of the clock tower hold whoever jumps onto them")
	Input.action_release("move_forward")


func _climb(_game: Node, _main: Node, city: Node) -> void:
	var station := Vector3(CityLayout.CABLE[0].x, 0, CityLayout.CABLE[0].z)
	var mid := CityLandmarks.STAIR_IN + CityLandmarks.STAIR_W / 2
	city.player.place(Transform3D(Basis(Vector3.UP, PI), station + Vector3(mid, 0, CityLandmarks.STAIR_FOOT - 1.5)))
	city.companion.snap()
	await create_timer(0.4).timeout
	await _shot("climb_foot", 4)
	Input.action_press("move_forward")
	await create_timer(3.0).timeout
	await _shot("climb_half", 2)
	await create_timer(4.0).timeout
	var at: Vector3 = city.player.global_position - station
	print("climb top=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y - CityLandmarks.DECK_Y) < 0.1 and at.z > CityLandmarks.STAIR_TOP, "the stair does not reach the deck of the station")
	city.player.yaw = PI / 2
	await create_timer(4.0).timeout
	at = city.player.global_position - station
	print("climb gallery=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(absf(at.y - CityLandmarks.DECK_Y) < 0.1 and at.x < 6.0 and at.x > CityLandmarks.GALLERY_X + 0.3, "the gallery of the station is not where people stand")
	await _shot("climb_gallery", 2)
	for i in 3:
		Input.action_press("jump")
		await create_timer(0.1).timeout
		Input.action_release("jump")
		await create_timer(1.0).timeout
	at = city.player.global_position - station
	print("climb barrier=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	_expect(at.x > CityLandmarks.GALLERY_X + 0.3 and absf(at.y - CityLandmarks.DECK_Y) < 0.1, "the barrier before the cabins lets a jump through")
	# Every rail of the gallery, the same way: run at it and jump.
	Input.action_press("run")
	for way: float in [0.0, PI, -PI / 2]:
		city.player.place(Transform3D(Basis(Vector3.UP, way), station + Vector3(5.8, CityLandmarks.DECK_Y, 0)))
		await create_timer(1.2).timeout
		for i in 2:
			Input.action_press("jump")
			await create_timer(0.1).timeout
			Input.action_release("jump")
			await create_timer(1.0).timeout
		at = city.player.global_position - station
		print("climb rail %.1f=%.2f,%.2f,%.2f" % [way, at.x, at.y, at.z])
		_expect(absf(at.y - CityLandmarks.DECK_Y) < 0.1 and absf(at.z) < 5.2 and at.x < 7.2, "a rail of the station lets a jump through")
	Input.action_release("run")
	# Back to the head of the stair and down to the street.
	city.player.place(Transform3D(Basis(Vector3.UP, 0), station + Vector3(mid, CityLandmarks.DECK_Y, CityLandmarks.STAIR_TOP + 0.9)))
	await create_timer(7.0).timeout
	at = city.player.global_position - station
	print("climb down=%.2f,%.2f,%.2f" % [at.x, at.y, at.z])
	await _lighthouse_steps(city)
	_expect(at.y < 0.3 and at.z < CityLandmarks.STAIR_FOOT, "the stair of the station does not lead back down")
	Input.action_release("move_forward")
	await _shot("climb_street", 2)


## Riders and strollers brake for the player in their way, never carry them along, and go on once the way is free.
func _yield(_game: Node, _main: Node, city: Node) -> void:
	while not city.street_full:
		await process_frame
	var rider: Node3D
	var walkers: Array[Npc] = []
	for node in city.get_children():
		if is_instance_of(node, _cyclist_class) and rider == null:
			rider = node
		elif node is Npc and node._route.size() > 1 and (walkers.is_empty() or (walkers.size() == 1 and (node.partner != null) != (walkers[0].partner != null))):
			walkers.append(node)
	_expect(rider != null and walkers.size() == 2, "nobody rides or strolls")
	var length: float = rider._path.get_baked_length()
	var spot: Vector3 = rider._path.sample_baked(fposmod(rider._along + 9.0, length))
	city.player.place(Transform3D(Basis(), spot + Vector3(0, 0.1, 0)))
	city.companion.snap()
	await create_timer(0.4).timeout
	var stood: Vector3 = city.player.global_position
	# It may have been waiting for somebody of its own before it came: time enough to arrive, no more.
	var coming := 0.0
	while coming < 10.0 and (coming < 4.0 or rider._pace > 0.05):
		await create_timer(0.25).timeout
		coming += 0.25
	await _shot("yield_rider", 2)
	print("rider pace=%.2f gap=%.2f drift=%.3f" % [rider._pace, rider.global_position.distance_to(stood), city.player.global_position.distance_to(stood)])
	_expect(city.player.global_position.distance_to(stood) < 0.05, "a rider pushes the player")
	_expect(rider._pace < 0.05 and rider.global_position.distance_to(stood) > 1.2, "a rider does not stop for the player")
	# Long enough for whoever shares the loop to come round: they queue behind, never ride through.
	var behind: Node3D
	for node in city.get_children():
		if is_instance_of(node, _cyclist_class) and node != rider and node._path.get_baked_length() == length and node._path.get_point_position(0) == rider._path.get_point_position(0):
			behind = node
	_expect(behind != null, "nobody else rides that loop")
	var waited := 0.0
	while behind and behind._pace > 0.05 and waited < 110.0:
		await create_timer(0.5).timeout
		waited += 0.5
	if behind:
		await _shot("yield_queue", 2)
		print("queue pace=%.2f gap=%.2f waited=%.0f" % [behind._pace, behind.global_position.distance_to(rider.global_position), waited])
		_expect(behind._pace < 0.05 and behind.global_position.distance_to(rider.global_position) > 1.7, "riders pile up behind a stopped one")
	_expect(city.player.global_position.distance_to(stood) < 0.05, "a rider pushes the player")
	# Out of its way, to whichever side its road does not run: riders set out from a different place every time.
	# At a corner the road runs both ways, so the side is looked for all round.
	var aside := spot + Vector3(0, 0.1, 6.0)
	for turn in 8:
		var to_side := spot + Vector3(0, 0.1, 6.0).rotated(Vector3.UP, TAU * turn / 8.0)
		if rider._path.get_closest_point(to_side).distance_to(to_side) > 4.5:
			aside = to_side
			break
	print("aside by %.1f m of the road" % rider._path.get_closest_point(aside).distance_to(aside))
	city.player.place(Transform3D(Basis(), aside))
	city.companion.snap()
	await create_timer(2.5).timeout
	print("rider pace=%.2f after the player stepped aside" % rider._pace)
	_expect(rider._pace > 1.5, "a rider does not set off again")
	for walker in walkers:
		city.player.place(Transform3D(Basis(), walker.position + Vector3(6, 0.1, 6)))
		var to := Vector3.ZERO
		while to.length() < 1.0: # mid-stretch, so the heading is the way they go
			await process_frame
			to = walker._route[walker._next] - walker.position
		to.y = 0.0
		var started := walker.position
		city.player.place(Transform3D(Basis(), walker.position + to.normalized() * 2.4 + Vector3(0, 0.1, 0)))
		city.companion.snap()
		await create_timer(0.4).timeout
		stood = city.player.global_position
		await create_timer(1.5).timeout
		await _shot("yield_walker_%d" % int(walker.partner != null), 2)
		print("walker go=%.2f gap=%.2f drift=%.3f robot=%.2f" % [walker._go, walker.global_position.distance_to(stood), city.player.global_position.distance_to(stood), city.companion.global_position.distance_to(walker.global_position)])
		var way: Vector3 = walker._route[walker._next] - walker.position
		way.y = 0.0
		# Either they wait, or the turn of their route already takes them clear of the player.
		_expect(walker.global_position.distance_to(stood) > 0.8 and (walker._go < 0.3 or walker._way(way.normalized()) >= Npc.REACH), "a stroller does not stop for the player")
		await create_timer(6.0).timeout
		print("walker went=%.2f drift=%.3f" % [walker.position.distance_to(started), city.player.global_position.distance_to(stood)])
		_expect(city.player.global_position.distance_to(stood) < 0.05, "a stroller pushes the player")
		_expect(walker.position.distance_to(started) > 2.0, "a stroller never walks round the player") # they stop about 1.3 m on


## The sweeping robots: each has a beat on clear ground off the roads, works it, says hello, waits for the player in
## its way without pushing them, and is at it again after the town was put away for a duel.
func _sweeper(_game: Node, main: Node, city: Node) -> void:
	await _until_full(city)
	var bots := city.get_children().filter(func(n: Node) -> bool: return is_instance_of(n, _sweeper_class))
	_expect(bots.size() == city.city.sweepers.size() and not bots.is_empty(), "the sweepers did not come out")
	var eye := Camera3D.new()
	eye.fov = 50.0
	city.add_child(eye)
	for i in bots.size():
		var bot: Node3D = bots[i]
		await _stand_by(city, bot, 9.0)
		var t := 0.0
		while not bot.beat.done and t < 8.0:
			await process_frame
			t += root.get_process_delta_time()
		_expect(bot.beat.done, "a sweeper never finds out its beat")
		var ways := 0
		var longest := 0.0
		var off := 0
		for a in bot.beat.spots.size():
			for b: int in bot.beat.ways[a]:
				ways += 1
				longest = maxf(longest, bot.beat.spots[a].distance_to(bot.beat.spots[b]))
				for step in 21:
					var p: Vector3 = bot.beat.spots[a].lerp(bot.beat.spots[b], step / 20.0)
					if CityLayout.in_road(Vector2(p.x, p.z)) or not city.city.clear(p, 0.5, bot._home):
						off += 1
		print("sweeper %d at %s: %d spots, %d ways, the longest %.1f m, %d samples off its ground" % [i, bot._home, bot.beat.spots.size(), ways / 2, longest, off])
		_expect(off == 0, "a beat leads over a road or into something")
		# Seen from close by, at work.
		var from := bot.position
		var rolled := 0.0
		t = 0.0
		var last := bot.position
		var lowest := 99.0
		eye.current = true
		while t < 7.0:
			eye.look_at_from_position(bot.position + Vector3(1.0, 1.0, -1.7).rotated(Vector3.UP, bot.rotation.y), bot.position + Vector3.UP * 0.45)
			await process_frame
			t += root.get_process_delta_time()
			rolled += bot.position.distance_to(last)
			last = bot.position
			lowest = minf(lowest, bot._brushes[0].global_position.y - city.city.lift(bot.position))
			_expect(not CityLayout.in_road(Vector2(last.x, last.z)), "a sweeper is on a road")
			if t > 4.0 and t - root.get_process_delta_time() <= 4.0:
				await _shot("sweeper_%d_a" % i, 1)
		# And from behind, on its way, with the damp stripe it leaves.
		while t < 18.0 and not (bot.doing == _sweeper_class.Doing.ROLL and bot._since > 1.8):
			await process_frame
			t += root.get_process_delta_time()
		eye.look_at_from_position(bot.position + Vector3(0.8, 1.9, 2.6).rotated(Vector3.UP, bot.rotation.y), bot.position + Vector3.UP * 0.2)
		await _shot("sweeper_%d_b" % i, 1)
		city.player.activate_camera()
		print("sweeper %d rolled %.2f m in 7 s, ended %.2f m from there; lowest %.3f over the paving" % [i, rolled, from.distance_to(last), lowest])
		_expect(rolled > 0.3, "a sweeper stands still")
	await _sweeper_gives_way(city, bots[0], eye)
	# A duel takes the town off the tree.
	var bot: Node3D = bots[0]
	await _stand_by(city, bot, 9.0)
	main.remove_child(city)
	await create_timer(1.0).timeout
	_expect(not Traffic._riders.has(bot) and _sweeper_class._out.is_empty(), "a sweeper is still minded while the town is away")
	main.add_child(city)
	city.resume()
	var before := bot.position
	var moved := 0.0
	var clock := 0.0
	while clock < 12.0:
		await process_frame
		clock += root.get_process_delta_time()
		moved += bot.position.distance_to(before)
		before = bot.position
	print("sweeper after a duel: rolled %.2f m in 12 s, %d minded" % [moved, _sweeper_class._out.size()])
	_expect(moved > 0.3 and _sweeper_class._out.size() == bots.size(), "a sweeper does not go on after a duel")


## Puts the player on clear ground about `away` meters from a sweeper, looking at it.
func _stand_by(city: Node, bot: Node3D, away: float) -> void:
	for turn in 24:
		var at: Vector3 = bot.position + Vector3(0, 0, away + turn / 12).rotated(Vector3.UP, TAU * turn / 12.0)
		if city.city.clear(at, 0.4):
			var to := bot.position - at
			city.player.place(Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.z)), at + Vector3(0, 0.1, 0)))
			city.companion.snap()
			break
	await create_timer(0.3).timeout


func _sweeper_gives_way(city: Node, bot: Node3D, eye: Camera3D) -> void:
	await _stand_by(city, bot, 9.0)
	var t := 0.0
	while t < 60.0 and not (bot.doing == _sweeper_class.Doing.ROLL and bot.position.distance_to(bot.beat.spots[bot._to]) > 2.2):
		await process_frame
		t += root.get_process_delta_time()
		if bot.doing == _sweeper_class.Doing.LOOK: # the longest way there is from here, not to wait for luck
			var far: Array = bot.beat.ways[bot._at].duplicate()
			far.sort_custom(func(a: int, b: int) -> bool: return bot.beat.spots[a].distance_to(bot.position) > bot.beat.spots[b].distance_to(bot.position))
			bot._head_for(far[0])
	_expect(bot.doing == _sweeper_class.Doing.ROLL, "a sweeper never sets out")
	var ahead := bot.position.direction_to(bot.beat.spots[bot._to])
	city.player.place(Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), bot.position + ahead * 2.3 + Vector3(0, 0.1, 0)))
	city.companion.snap()
	await create_timer(0.3).timeout
	var stood: Vector3 = city.player.global_position
	eye.current = true
	var least := 99.0
	var hello := false
	t = 0.0
	while t < 10.0:
		await process_frame
		t += root.get_process_delta_time()
		var side := (stood - bot.position).normalized().rotated(Vector3.UP, 0.8)
		eye.look_at_from_position(bot.position + side * 2.2 + Vector3.UP * 1.0, bot.position.lerp(stood, 0.2) + Vector3.UP * 0.55)
		least = minf(least, Vector2(bot.position.x - city.player.global_position.x, bot.position.z - city.player.global_position.z).length())
		if not hello and bot.doing == _sweeper_class.Doing.GREET and bot._since > 1.0:
			hello = true
			await _shot("sweeper_hello", 1)
	await _shot("sweeper_waits", 1)
	city.player.activate_camera()
	print("sweeper greets=%s, comes no nearer than %.2f m, the player drifts %.3f m" % [hello, least, city.player.global_position.distance_to(stood)])
	_expect(hello, "a sweeper does not greet the player")
	_expect(least > 0.95 and city.player.global_position.distance_to(stood) < 0.05, "a sweeper pushes the player")
	# Walked into, it holds like a post, and lets go of whoever walks away.
	var to: Vector3 = bot.position - city.player.global_position
	city.player.yaw = atan2(-to.x, -to.z)
	Input.action_press("move_forward")
	await create_timer(2.0).timeout
	var gap := Vector2(bot.position.x - city.player.global_position.x, bot.position.z - city.player.global_position.z).length()
	city.player.yaw = city.player.yaw + PI
	await create_timer(1.0).timeout
	Input.action_release("move_forward")
	var freed := Vector2(bot.position.x - city.player.global_position.x, bot.position.z - city.player.global_position.z).length()
	print("sweeper walked into: %.2f m apart, then %.2f m" % [gap, freed])
	_expect(gap > 0.75 and freed > gap + 0.8, "the player walks through a sweeper or is held by it")


## The pigeons: walked into, a flock goes up, flies over what stands, comes down together somewhere else and
## stays there; and one of those in the air comes down by the player and goes back up when walked up to.
func _pigeons(_game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	var pigeons = city.pigeons
	var t := 0.0
	while not pigeons.settled and t < 20.0:
		await process_frame
		t += root.get_process_delta_time()
	_expect(pigeons.settled and pigeons.places() >= 12, "too few places for a flock: %d" % pigeons.places())
	var plaza = pigeons.flocks[0]
	var seen := {"low": 99.0, "through": 0, "samples": 0, "leaps": 0, "slow": 0.0, "before": {}}
	for flight in 2:
		# Eleven meters off the flock stays. A stroller may walk into it meanwhile, which is theirs to do:
		# then it is waited for where it comes down and looked at again.
		var here: Vector3 = plaza.spot
		var rested := false
		for again in 4:
			here = plaza.spot
			city.player.place(Transform3D(Basis(), here + Vector3(-9, 0.1, -6)))
			city.companion.snap()
			t = 0.0
			while t < 3.0 and not plaza.flying:
				t += await _birds_over(city, seen)
			if not plaza.flying and plaza.spot == here:
				rested = true
				break
			var cause: Vector3 = plaza.from
			print("pigeons: come upon by somebody else %.1f m from the player, the flock flew on" % cause.distance_to(city.player.global_position))
			_expect(cause.distance_to(city.player.global_position) > 6.0 and cause.distance_to(city.companion.global_position) > 4.0, "the flock flies off from a player eleven meters away")
			t = 0.0
			while t < 40.0 and plaza.flying:
				t += await _birds_over(city, seen)
		_expect(rested, "the flock does not stay where it is with nobody near")
		city.player.place(Transform3D(Basis(), here + Vector3(-1.2, 0.1, -1.2)))
		city.companion.snap()
		t = 0.0
		while t < 40.0 and (t < 1.5 or plaza.flying):
			t += await _birds_over(city, seen)
		var spread := 0.0
		var down := true
		for bird in plaza.birds:
			var foot := Vector3(bird.at.x, 0.0, bird.at.z)
			spread = maxf(spread, foot.distance_to(Vector3(plaza.spot.x, 0.0, plaza.spot.z)))
			down = down and not bird.flying and absf(bird.at.y - city.city.lift(foot)) < 0.02 and city.city.clear(foot, 0.1)
		print("pigeons: flight %d of the plaza's flock took %.1f s and %.0f m, and ends within %.2f m of its middle" % [flight + 1, t, here.distance_to(plaza.spot), spread])
		_expect(not plaza.flying and here.distance_to(plaza.spot) > 18.0, "walked into, the flock does not fly off to another place")
		_expect(down and spread < plaza.reach + 0.1, "the flock does not come down together, on the ground and clear of what stands")
	city.player.place(Transform3D(Basis(), Vector3(27.0, 0.1, 48.6)))
	city.companion.snap()
	# The next to leave its flock, not one that was already on its way down to where the player was before.
	var earlier: Array = pigeons.flocks.duplicate()
	var guest = null
	var landed := false
	t = 0.0
	while t < 150.0 and (guest == null or pigeons.flocks.has(guest)):
		t += await _birds_over(city, seen)
		if guest == null:
			for flock in pigeons.flocks:
				if flock.host and not earlier.has(flock):
					guest = flock
		elif not landed and not guest.flying:
			landed = true
			var at: Vector3 = guest.birds[0].at
			var far := at.distance_to(city.player.global_position)
			print("pigeons: one came down alone after %.0f s, %.0f m from the player%s" % [t, far, ", on a road" if CityLayout.in_road(Vector2(at.x, at.z)) else ""])
			_expect(far < 30.0, "the one that came down is nowhere near the player")
			_expect(city.city.clear(Vector3(at.x, 0.0, at.z), 0.1), "the one that came down stands inside something")
			city.player.place(Transform3D(Basis(), at + Vector3(1.0, 0.1, 0.8)))
			city.companion.snap()
	_expect(landed, "none of those in the air came down in %d s" % int(t))
	_expect(landed and not pigeons.flocks.has(guest), "the one that came down never went back to its flock")
	print("pigeons: %d sights of a bird in the air, the lowest %.2f m over what stands under it, %d through it, tally %s" % [seen.samples, seen.low, seen.through, pigeons.tally])
	_expect(seen.through == 0, "a bird flies through what stands")
	_expect(seen.leaps == 0, "a bird in the air skips from one place to another")


## One frame: every bird in the air against the survey of what stands under it, and against where it was the
## frame before. Returns the frame's time. `audit_people -- flights` feels the drawn town itself instead.
func _birds_over(city: Node, seen: Dictionary) -> float:
	await process_frame
	var delta := root.get_process_delta_time()
	for bird in city.pigeons.birds:
		if not bird.flying:
			seen.before.erase(bird)
			continue
		# Faster than any of them flies, in this frame or the one before it: a skip. A flock the player had
		# left behind is set down somewhere else on purpose, out of their sight.
		if city.pigeons.clock - bird.flock.seated < 0.1:
			seen.before.erase(bird)
		if seen.before.has(bird) and bird.at.distance_to(seen.before[bird]) > 14.0 * maxf(delta, seen.slow) + 0.12:
			seen.leaps += 1
			print("pigeons: one skipped %.2f m in a frame at %.1f, %.1f, %.1f" % [bird.at.distance_to(seen.before[bird]), bird.at.x, bird.at.y, bird.at.z])
		seen.before[bird] = bird.at
		seen.samples += 1
		var top: float = city.city.skyline.top(Vector2(bird.at.x, bird.at.z))
		if top > 0.45:
			seen.low = minf(seen.low, bird.at.y - top)
			seen.through += int(bird.at.y < top + 0.25)
	seen.slow = delta
	return delta


func _shops(game: Node, _main: Node, city: Node) -> void:
	for entry in [["shop", func(): city._open_shop("bazaar")], ["boutique", func(): city._open_shop("boutique")],
			["workshop", func(): city._open(_screen("workshop"))], ["clinic", func(): city._open(_screen("clinic"))],
			["journal", func(): city._open(_screen("journal"))], ["pause", func(): city._open_pause()]]:
		entry[1].call()
		await _shot(entry[0], 25)
		_expect(root.gui_get_focus_owner() != null, "no gamepad focus in " + entry[0])
		city._screen.emit_signal("closed")
		await create_timer(0.25).timeout
		_expect(city.player.enabled, "the player is stuck after " + entry[0])
	# The shops away from the plaza: called at from the pavement, across the counter, each for its own trade.
	for id: String in Cast.TRADES:
		var spot: Transform3D = city.city.point(id)
		spot.basis = spot.basis.rotated(Vector3.UP, PI)
		# A step to one side: straight on, the player's own head covers the keeper.
		spot.origin += spot.basis.x * 0.9
		city.player.place(spot)
		city.companion.snap()
		await create_timer(0.6).timeout
		var target: Dictionary = city._nearest()
		_expect(target.get("point", "") == id, "nobody to call at " + id)
		_expect(city._in_sight(city._hosts[id].global_position + Vector3.UP * 1.5), "the keeper of %s is out of sight" % id)
		await _shot("branch_" + id, 10)
		city._visit(id, city._hosts[id])
		await create_timer(0.5).timeout
		# A keeper with something to say asks first; the trade is the first answer.
		if city._screen == null or not is_instance_valid(city._screen):
			await _press("ui_accept")
			await create_timer(0.5).timeout
		_expect(city._screen != null and is_instance_valid(city._screen), "nothing opens at " + id)
		await _shot("branch_" + id + "_open", 20)
		_expect(root.gui_get_focus_owner() != null, "no gamepad focus at " + id)
		if city._screen != null and is_instance_valid(city._screen):
			city._screen.emit_signal("closed")
		await create_timer(0.25).timeout
		_expect(city.player.enabled, "the player is stuck after " + id)
		# A run and three held jumps at the counter: the keeper's side of it is not for the player.
		var out: Vector3 = -city.city.point(id).basis.z
		Input.action_press("move_forward")
		Input.action_press("run")
		var highest := 0.0
		for hop in 3:
			Input.action_press("jump")
			for tick in 45:
				await physics_frame
				highest = maxf(highest, city.player.global_position.y)
			Input.action_release("jump")
			await physics_frame
		Input.action_release("move_forward")
		Input.action_release("run")
		await create_timer(0.4).timeout
		var past: float = -(city.player.global_position - city.city.point(id).origin).dot(out)
		print("jump at %s: %.2f m toward the shop from the calling point, highest %.2f, ends at height %.2f" % [id, past, highest, city.player.global_position.y])
		_expect(past < 1.5 and city.player.global_position.y < 0.3, "the player jumps over the counter of " + id)
	var saves := SaveRepository.new("user://test_play")
	_expect(saves.save("3", game.session.state) == OK and saves.load_state("3").trainer.name == "Noa", "does not save and load")


## Signs over people, the city map, the story answer and the automatic save, each used as a player would.
func _guides(game: Node, main: Node, city: Node) -> void:
	await create_timer(0.4).timeout
	await _shot("guide_start")
	for id: String in ["workshop", "bazaar", "plaza", "stadium", "lighthouse", "shrine", "pier", "cable_car", "ramen", "clinic", "boutique",
			"tinker", "tailor", "drydock", "pit", "teahouse", "salvage", "dyer"]:
		var from: Vector3 = city.city.point("spawn").origin
		var to: Vector3 = city.city.point(id).origin
		var way: PackedVector2Array = city.guide.path(Vector2(from.x, from.z), Vector2(to.x, to.z))
		var blocked := 0
		for i in maxi(way.size() - 3, 0):
			var a := Vector3(way[i].x, 1.6, way[i].y)
			var b := Vector3(way[i + 1].x, 1.6, way[i + 1].y)
			var hit: Dictionary = city.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
			if not hit.is_empty():
				blocked += 1
				var owner: int = hit.collider.shape_find_owner(hit.shape)
				var solid: Shape3D = hit.collider.shape_owner_get_shape(owner, 0)
				print("  cut ", id, " at ", hit.position.round(), " solid=", solid.size.round() if solid is BoxShape3D else solid.radius if "radius" in solid else solid.get_class())
		var short: float = Vector2(to.x, to.z).distance_to(way[-2]) if way.size() > 2 else 0.0
		print("way ", id, " points=", way.size(), " cuts=", blocked, " short=%.1f" % short)
		_expect(way.size() > 1 and short < 6.0, "the map finds no way to " + id)
	var point: String = game.session.quests.place(game.session.state.tracked)
	var spot: Transform3D = city.city.point(point)
	spot.origin -= spot.basis.z * 2.4
	spot.basis = spot.basis.rotated(Vector3.UP, PI + 0.2)
	city.player.place(spot)
	city.companion.snap()
	await create_timer(0.8).timeout
	await _shot("guide_person")
	city._interact()
	await create_timer(0.5).timeout
	_expect(city._dialogue._options.has_node("story"), "the story answer does not stand out")
	await _shot("guide_answer")
	await _press("ui_cancel")
	await create_timer(0.4).timeout
	game.session.state.stops = ["plaza", "lighthouse"]
	await _press("map")
	await create_timer(0.6).timeout
	var map: Node = city._screen
	_expect(map != null, "the map key does not open it")
	if map == null:
		return
	await _shot("guide_map")
	map._rows["place:lighthouse"].grab_focus()
	map.choose("place:lighthouse")
	await create_timer(0.7).timeout
	_expect(game.session.state.goal == "lighthouse" and map.map.route.size() > 5, "does not set the destination")
	await _shot("guide_map_goal")
	map.map.toggle_zoom()
	await _shot("guide_map_all")
	map.close()
	await create_timer(0.6).timeout
	await _shot("guide_goal")
	await _press("map")
	await create_timer(0.4).timeout
	city._screen.look_at_place("place:lighthouse")
	city._screen.ride()
	await create_timer(1.6).timeout
	_expect(city.player.global_position.distance_to(city.city.point("lighthouse").origin) < 9.0, "the map rickshaw does not travel")
	city.player.place(city.city.point("lighthouse"))
	await create_timer(0.6).timeout
	_expect(game.session.state.goal == "", "arriving does not clear the destination")
	game.saves = SaveRepository.new("user://test_play_guides%s_%d" % [_tag, Time.get_ticks_msec() % 100000])
	game.autosave()
	_expect(game.saves.summary("auto").is_empty() and city._badge.stage == "", "saves without permission")
	city.offer_autosave()
	await create_timer(0.4).timeout
	await _shot("guide_ask")
	await _press("ui_accept")
	await create_timer(0.3).timeout
	_expect(city._badge.stage == "saving", "does not say it is saving")
	await _shot("guide_saving", 5)
	await create_timer(1.0).timeout
	_expect(city._badge.stage == "done", "does not say it saved")
	await _shot("guide_saved", 5)
	_expect(game.saves.summary("auto").get("name", "") == "Noa", "there is no automatic save")


func _duel(_game: Node, main: Node, city: Node) -> void:
	await _until_full(city)
	var walking := Traffic._walkers.size()
	var riding := Traffic._riders.size()
	_expect(walking > 0 and riding > 0, "nobody walks or rides before the duel")
	main.start_battle("tutorial", "first_beat")
	await _shot("battle_intro", 90)
	await create_timer(6.0).timeout
	await _shot("battle", 5)
	# The town is put away for the duel and brought back after it: riders must still know who is on the street.
	_expect(Traffic._walkers.is_empty() and Traffic._riders.is_empty(), "somebody is counted on the street while the town is put away")
	main.add_child(city)
	await process_frame
	print("street after the duel: walking %d of %d, riding %d of %d" % [Traffic._walkers.size(), walking, Traffic._riders.size(), riding])
	_expect(Traffic._walkers.size() == walking and Traffic._riders.size() == riding, "riders no longer know who is on the street after a duel")
	main.remove_child(city) # as the duel had it


## Everything hidden in the outer quarters: reached, prompted for, taken with the key and saved. Then who stands there.
## finds posters|scraps|clocks|gears|posts, each on its own.
func _finds(game: Node, _main: Node, city: Node) -> void:
	var kind: String = OS.get_cmdline_user_args()[1]
	var state: RefCounted = game.session.state
	if kind == "posts":
		for id: String in CityLayout.POSTS:
			var spot: Transform3D = city.city.point(id)
			var who: Node3D = city._people.filter(func(npc: Node3D) -> bool: return npc.global_position.distance_to(spot.origin) < 1.0).pop_front()
			_expect(who != null, "nobody stands at " + id)
			await _go(city, spot.origin - spot.basis.z * 2.0, spot.basis.z, 0.4)
			_expect(city._nearest().get("npc") == who, "%s cannot be talked to" % id)
			await _shot("post_" + id, 14)
		return
	if kind == "gears":
		var spots: Array = load("res://src/presentation/explore/gear_hunt.gd").SPOTS
		for i in range(30, spots.size()):
			await _go(city, spots[i] * Vector3(1, 0, 1) + Vector3(0, 0, 1.2), Vector3.FORWARD, 0.2)
			await _shot("finds_gears_%02d" % i, 6)
			await _go(city, spots[i] * Vector3(1, 0, 1), Vector3.FORWARD, 0.0)
			if spots[i].y > 2.0:
				Input.action_press("jump")
			await create_timer(0.7).timeout
			Input.action_release("jump")
			_expect(i in state.gears, "gear %d cannot be collected" % i)
		return
	var hunt: Node3D = city.get(kind)
	var key: String = {"posters": "poster", "scraps": "scrap", "clocks": "clock"}[kind]
	for i: int in hunt._things.keys():
		var at: Vector3 = hunt.SPOTS[i][0]
		var out: Vector3 = hunt.SPOTS[i][1]
		await _go(city, Vector3(at.x, 0, at.z) + out * 1.6, -out, 0.45)
		_expect(city._nearest().get(key, -1) == i, "%s %d is not offered: %s" % [key, i, city._nearest()])
		await _shot("finds_%s_%02d" % [kind, i], 14)
		city._interact()
		if kind == "clocks":
			var dial: Control = city._screen
			var guard := 0
			while is_instance_valid(dial) and not dial._over and guard < 2000:
				guard += 1
				if guard == 30:
					await _shot("finds_dial", 1)
				if dial.on_mark():
					await _press("interact")
				await process_frame
		await create_timer(0.4).timeout
		if i < 2:
			await _shot("finds_%s_%02d_after" % [kind, i], 10)
		for page in 8:
			if city._busy:
				await _press("ui_accept")
				await create_timer(0.1).timeout
		_expect(not city._busy, "still busy after %s %d" % [key, i])
		_expect(i in state.get(kind), "%s %d was not taken" % [key, i])


## What the tide brings, done as a player would: walk there, press the key, play it out, and find it kept in a save.
func _tides(game: Node, main: Node, city: Node) -> void:
	var kind: String = OS.get_cmdline_user_args()[1]
	await call("_tide_" + kind, game, main, city)
	await _kept(game)


## Every post gives a fish to whoever waits for the bite, strikes, and lets go when it runs.
func _tide_fishing(game: Node, _main: Node, city: Node) -> void:
	var life: RefCounted = game.session.life
	var spots: Array = city.pastimes.fishing.SPOTS
	var args := OS.get_cmdline_user_args()
	var last: int = int(args[3]) if args.size() > 3 and args[3].is_valid_int() else spots.size() - 1
	for i in range(int(args[2]) if args.size() > 2 and args[2].is_valid_int() else 0, last + 1):
		var out: Vector3 = spots[i][1]
		await _go(city, spots[i][0] - out * 1.4 + out.cross(Vector3.UP) * 0.9, out, 0.3)
		_expect(city._nearest().get("fishing", -1) == i, "fishing post %d is not offered: %s" % [i, city._nearest()])
		await _shot("tides_fishing_%d" % i, 14)
		var bite: Dictionary = life.next_bite(i)
		var ryo: int = game.session.state.ryo
		city._interact()
		await create_timer(0.3).timeout
		var outcome := await _reel(city, "tides_reel_%d" % i if i < 2 else "")
		_expect(outcome == "landed", "the fish at post %d was not landed: %s" % [i, outcome])
		await create_timer(0.4).timeout
		if i < 2:
			await _shot("tides_fishing_%d_after" % i, 10)
		await _dismiss(city)
		_expect(game.session.state.fish.has(bite.fish), "%s is not in the log" % bite.fish)
		_expect(game.session.state.ryo == ryo + load("res://src/domain/tides.gd").worth(bite.fish, bite.cm), "the catch at post %d was not paid" % i)
		_expect(life.bites_taken(i) == 1, "the bite at post %d was not spent" % i)
	_expect(game.session.state.riddle == 0, "the first fish brought no bottle")
	# A line held through a run parts, and the fish is gone with its bite. Small fry can be hauled in anyhow.
	var strong: bool = load("res://src/domain/tides.gd").fish(life.next_bite(last).fish).pull >= 0.4
	city._interact()
	await create_timer(0.3).timeout
	var lost := await _reel(city, "", true)
	_expect(lost == ("snapped" if strong else "landed"), "a line never let go: %s" % lost)
	await create_timer(0.3).timeout
	await _dismiss(city)
	_expect(life.bites_taken(last) == 2, "the fish that broke the line may be caught again")
	# Fished out, the post says so and nothing opens.
	life.lose(last)
	city._interact()
	await create_timer(0.4).timeout
	_expect(city._busy and city._screen == null, "a spot fished out still gives a line")
	await _shot("tides_fished_out", 6)
	await _dismiss(city)
	# The log names what was landed and keeps the rest to itself.
	city._open(_screen("journal"))
	city._screen.tabs.select(2)
	city._screen.opens_at = "fish"
	city._screen.rebuild()
	await _shot("tides_fish_page", 12)
	_expect(not life.state.fish.is_empty(), "nothing was landed")
	await _press("ui_cancel")
	await create_timer(0.3).timeout


## The boards are read, and what they ask for is done on foot and with the line: a full card of stamps.
func _tide_board(game: Node, _main: Node, city: Node) -> void:
	var life: RefCounted = game.session.life
	var state: RefCounted = game.session.state
	var tides: GDScript = load("res://src/domain/tides.gd")
	var boards: Node3D = city.pastimes.boards
	for i in boards.SPOTS.size():
		var out: Vector3 = boards.SPOTS[i][1]
		await _go(city, boards.SPOTS[i][0] + out * 1.7, -out, 0.4)
		_expect(city._nearest().get("board", -1) == i, "board %d is not offered: %s" % [i, city._nearest()])
		await _shot("tides_board_%d" % i, 14)
	# A tide that asks for a round of the town and two things of the water.
	var tide := 1
	while tides.errands(tide).map(func(errand: Dictionary) -> String: return errand.kind).any(func(kind: String) -> bool: return kind in ["photo", "duel"]):
		tide += 1
	state.play_seconds = tide * tides.SPAN + 2.0
	await create_timer(0.6).timeout
	_expect(absf(angle_difference(boards._hands[0].rotation.z, PI - posmod(tide, 4) * PI / 2)) < 0.01, "the dials did not turn with the tide")
	city._interact()
	await create_timer(0.5).timeout
	await _shot("tides_board_first", 4)
	await _dismiss_to_screen(city)
	_expect(city._screen != null and city._screen.tabs.current == 2, "the board does not open the notebook")
	await _shot("tides_board_page", 12)
	await _press("ui_cancel")
	await create_timer(0.4).timeout
	_expect(life.page().read and "board" in state.notes, "the board was not read")
	var stamps: int = state.stamps
	for errand: Dictionary in life.errands():
		match errand.kind:
			"round":
				for place: String in errand.places:
					var spot: Transform3D = city.city.point(place)
					city.player.place(Transform3D(spot.basis, spot.origin - spot.basis.z * 3.0))
					city.companion.snap()
					await create_timer(0.8).timeout
					_expect(place in life.page().seen, "passing by %s does not count" % place)
			"catch", "size":
				var met := func(bite: Dictionary) -> bool: return bite.fish == errand.fish if errand.kind == "catch" else bite.cm >= errand.cm
				var done := false
				for spot in city.pastimes.fishing.SPOTS.size():
					for turn in tides.BITES:
						if done or not met.call(tides.bite(tide, spot, turn)) or life.bites_taken(spot) > turn:
							continue
						var post: Array = city.pastimes.fishing.SPOTS[spot]
						await _go(city, post[0] - post[1] * 1.2 + post[1].cross(Vector3.UP) * 0.9, post[1], 0.3)
						while life.bites_taken(spot) <= turn:
							city._interact()
							await create_timer(0.3).timeout
							await _reel(city, "")
							await create_timer(0.3).timeout
							await _dismiss(city)
						done = true
		await create_timer(0.8).timeout
	await _shot("tides_board_done", 6)
	_expect(life.errands().all(func(errand: Dictionary) -> bool: return errand.done), "errands left undone: %s" % [life.errands()])
	_expect(state.stamps == stamps + 4, "a full card gave %d stamps" % (state.stamps - stamps))
	city._open(_screen("journal"))
	city._screen.tabs.select(2)
	await _shot("tides_board_stamped", 12)
	await _press("ui_cancel")
	await create_timer(0.3).timeout


## Every riddle is dug up where it says, and nowhere else, and only by whoever holds it.
func _tide_riddles(game: Node, _main: Node, city: Node) -> void:
	var life: RefCounted = game.session.life
	var state: RefCounted = game.session.state
	var caches: Node3D = city.pastimes.caches
	# The first bottle comes up with the first fish.
	var post: Array = city.pastimes.fishing.SPOTS[0]
	await _go(city, post[0] - post[1] * 1.2 + post[1].cross(Vector3.UP) * 0.9, post[1], 0.3)
	while state.fish.is_empty() and life.bites_left(0) > 0:
		city._interact()
		await create_timer(0.3).timeout
		await _reel(city, "")
		await create_timer(0.3).timeout
		if state.riddle == 0 and city._busy:
			await _shot("tides_riddle_bottle", 6)
		await _dismiss(city)
	_expect(state.riddle == 0, "the first fish brings no bottle: riddle %d" % state.riddle)
	city._open(_screen("journal"))
	city._screen.tabs.select(2)
	city._screen.opens_at = "riddles"
	city._screen.rebuild()
	await _shot("tides_riddle_page", 12)
	await _press("ui_cancel")
	await create_timer(0.3).timeout
	for number in caches.SPOTS.size():
		var at: Vector3 = caches.SPOTS[number]
		var next: Vector3 = caches.SPOTS[(number + 1) % caches.SPOTS.size()]
		state.riddle = number
		await _go(city, next, Vector3.FORWARD, 0.0)
		_expect(not city._nearest().get("prompt", "").contains(tr("Dig here")), "riddle %d digs at the place of another" % number)
		state.riddle = -1
		await _go(city, at, Vector3.FORWARD, 0.5)
		_expect(not city._nearest().get("prompt", "").contains(tr("Dig here")), "place %d can be dug with no riddle" % number)
		state.riddle = number
		_expect(city._nearest().get("prompt", "") == tr("Dig here"), "riddle %d cannot be dug at its place: %s" % [number, city._nearest()])
		if number == 0:
			await _shot("tides_riddle_before", 10)
		var ryo: int = state.ryo
		city._interact()
		await create_timer(0.4).timeout
		await _dismiss(city)
		_expect(number in state.caches and state.riddle == -1 and state.ryo > ryo, "riddle %d left nothing" % number)
		await _shot("tides_riddle_%d" % number, 8)
	_expect(caches.get_child_count() == caches.SPOTS.size(), "%d open boxes are left" % caches.get_child_count())
	var again: Node3D = caches.get_script().new()
	city.add_child(again)
	again.setup(state.caches, city.city.lift)
	_expect(again.get_child_count() == caches.SPOTS.size(), "the boxes are not there after loading")
	again.queue_free()
	_expect(life.next_riddle() == -1, "riddles are left")


## The camera is taken out with its key and the album fills with what the town shows.
func _tide_album(game: Node, _main: Node, city: Node) -> void:
	var state: RefCounted = game.session.state
	var lens_at: GDScript = load("res://src/presentation/explore/camera_lens.gd")
	var args := OS.get_cmdline_user_args()
	# Where to stand, and what to aim at.
	var views := [["ring", Vector3(38, 0, 58)], ["lighthouse", Vector3(99, 0, 84)], ["pier", Vector3(-48, 0, 89)],
		["bridge", Vector3(10, 0, 6)], ["park", Vector3(-80, 0, -30)], ["stadium", Vector3(92, 0, 14)],
		["shrine", Vector3(20, 12, -103)], ["cable_car", Vector3(94, 0, 85)]]
	var first: int = int(args[2]) if args.size() > 2 else 0
	var last: int = int(args[3]) if args.size() > 3 else views.size() - 1
	var seen := []
	for i in range(first, last + 1):
		var id: String = views[i][0]
		var target: Vector3 = lens_at.SIGHTS[id][0]
		await _go(city, views[i][1], target - views[i][1], 0.0)
		await _press("camera")
		await create_timer(0.3).timeout
		_expect(city._screen != null and city._screen.get_script() == lens_at, "the camera does not come out")
		if city._screen == null:
			continue
		var lens: Control = city._screen
		lens.aim(target)
		await create_timer(0.4).timeout
		var report: Dictionary = lens.snap()
		for wait in 8: # somebody may be walking past just then
			if not report.is_empty() or not lens._hidden:
				break
			print("somebody hides ", id, " after ", wait, " s")
			await create_timer(1.0).timeout
			report = lens.snap()
		seen.append("%s %s" % [id, report.get("stars", 0)])
		_expect(report.get("subject", "") == id and report.get("first", false), "no plate of %s from %s: %s" % [id, views[i][1], report.get("subject", "nothing")])
		await _shot("tides_album_%s" % id, 22)
		if i == first:
			# The karakuri is always at hand; and a second plate of the same pays nothing.
			var ryo: int = state.ryo
			lens.zoom()
			lens.aim(city.companion.global_position + Vector3.UP * 0.6)
			await create_timer(0.5).timeout
			var robot: Dictionary = lens.snap()
			_expect(robot.get("subject", "") == "karakuri", "no plate of the karakuri: %s" % robot.get("subject", "nothing"))
			await _shot("tides_album_karakuri", 6)
			lens.snap()
			_expect(state.ryo == ryo + 15, "plates pay %d" % (state.ryo - ryo))
			if id == "ring":
				await _tide_crowd(city, lens, target)
			lens.aim(lens.eye.global_position + Vector3.UP * 5.0)
			await create_timer(0.2).timeout
			_expect(lens.snap().is_empty(), "the sky is worth a plate")
			await _shot("tides_album_nothing", 6)
		await _press("ui_cancel")
		await create_timer(0.5).timeout
		_expect(city._screen == null and not city._busy and city.player.visible, "the camera is not put away")
	print("album: ", ", ".join(seen), " kept=", state.photos.size())
	await _shot("tides_album_after", 20)
	city._open(_screen("journal"))
	city._screen.tabs.select(2)
	city._screen.opens_at = "album"
	city._screen.rebuild()
	await _shot("tides_album_page", 12)
	await _press("ui_cancel")
	await create_timer(0.3).timeout


## Whoever stands before the lens hides what is behind them, and spoils the plate when they stand beside it.
func _tide_crowd(city: Node, lens: Control, target: Vector3) -> void:
	var person: Node3D = city._people[0]
	var home := person.global_transform
	person.set_process(false)
	lens.zoom(-1)
	lens.aim(target)
	await create_timer(0.5).timeout
	var ahead: Vector3 = -lens.eye.global_basis.z
	var before := Vector3(ahead.x, 0, ahead.z).normalized()
	var stars := []
	for aside: float in [9.0, 0.32, 0.0]: # out of the frame, beside the middle of it, and in front
		person.show()
		person._body_shape.disabled = false
		person.global_position = city.player.global_position + before * 0.95 + before.cross(Vector3.UP) * aside
		person.face(city.player.global_position, true)
		await create_timer(0.3).timeout
		var one: Array = lens._in_frame().filter(func(row: Dictionary) -> bool: return row.id == "ring")
		stars.append(one[0].stars if not one.is_empty() else 0)
		lens.snap()
		await _shot("tides_album_crowd_%d" % stars.size(), 4)
	print("stars with somebody away, beside and in front: ", stars)
	_expect(stars[0] > 1 and stars[1] < stars[0] and stars[2] == 0, "people do not spoil a plate: %s" % [stars])
	person.global_transform = home
	person.set_process(true)


## The peddler is where the tide says, moves only when nobody looks, and takes stamps for what no shop sells.
func _tide_peddler(game: Node, main: Node, city: Node) -> void:
	var life: RefCounted = game.session.life
	var state: RefCounted = game.session.state
	var tides: GDScript = load("res://src/domain/tides.gd")
	var peddler: Node3D = city.pastimes.peddler
	var away := -1
	for tide in range(1, 60):
		if tides.peddler(tide) < 0:
			away = tide
			break
	var args := OS.get_cmdline_user_args()
	var far: Array[Vector3] = [Vector3(38, 0, 60), Vector3(-60, 0, 20), Vector3(60, 0, -60), Vector3(-100, 0, 60), Vector3(0, 0, -60)]
	for place in peddler.SPOTS.size():
		if args.size() > 2 and int(args[2]) != place:
			continue
		var tide := 1
		while tides.peddler(tide) != place:
			tide += 1
		var at: Vector3 = peddler.SPOTS[place][0]
		var out: Vector3 = peddler.SPOTS[place][1]
		var was: Vector3 = peddler.SPOTS[maxi(peddler.place, 0)][0]
		var stand: Vector3 = far.filter(func(point: Vector3) -> bool: return point.distance_to(at) > 95.0 and point.distance_to(was) > 95.0)[0]
		var held: int = peddler.place
		await _go(city, stand, at - stand, 0.0)
		state.play_seconds = tide * tides.SPAN + 2.0
		await create_timer(1.6).timeout
		_expect(peddler.place == held, "the peddler came to %d in view, from %d m" % [place, stand.distance_to(at)])
		await _look_off(city, stand, [at, was])
		await create_timer(1.6).timeout
		_expect(peddler.place == place, "the peddler is at %d, not %d" % [peddler.place, place])
		await _go(city, at + out * 1.9 + out.cross(Vector3.UP) * -1.3, -out, 0.2)
		await create_timer(0.3).timeout
		_expect(city._nearest().has("pedlar"), "the peddler at %d cannot be talked to: %s" % [place, city._nearest()])
		_expect(peddler.man.visible, "the peddler at %d is not seen" % place)
		for person: Node3D in city._people:
			_expect(person.global_position.distance_to(peddler.man.global_position) > 2.6 and person.global_position.distance_to(at) > 2.6, "the peddler at %d stands on %s" % [place, person.npc_name])
		for child in city.get_children():
			if child.get_script() == peddler.man.get_script() and child.visible:
				_expect(child.global_position.distance_to(at) > 2.4, "the cart at %d stands on a neighbor" % place)
		await _shot("tides_peddler_%d" % place, 10)
		if place == 0:
			# He does not fold his cart in front of anybody.
			state.play_seconds = away * tides.SPAN + 2.0
			await create_timer(1.5).timeout
			_expect(peddler.place == 0 and peddler.man.visible, "the peddler vanished in view")
			state.play_seconds = tide * tides.SPAN + 2.0
			state.stamps = 12
			state.stamped = 12
			city._interact()
			for want: int in [0, 1, 2, 3]:
				await _to_question(city)
				if want == 0:
					await _shot("tides_peddler_ask", 4)
				var list: Array = life.offers()
				var stamps: int = state.stamps
				await _choose(city, want)
				await create_timer(0.3).timeout
				_expect(state.stamps == stamps - int(list[want].stamps), "ware %d took %d stamps" % [want, stamps - state.stamps])
			await _to_question(city)
			await _shot("tides_peddler_taken", 4)
			await _choose(city, life.offers().size())
			await _dismiss(city)
			_expect(state.riddle >= 0, "the bottle held no riddle")
			await _shot("tides_peddler_dealt", 10)
			await _fight(game, main, city)
			await create_timer(0.5).timeout
			await _dismiss(city)
			_expect(peddler.place == 0 and peddler.man.visible and city._nearest().has("pedlar"), "the peddler is gone after a duel: %s" % [city._nearest()])
			await _shot("tides_peddler_back", 10)
	await _look_off(city, Vector3(38, 0, 60), [peddler.SPOTS[maxi(peddler.place, 0)][0]])
	state.play_seconds = away * tides.SPAN + 2.0
	await create_timer(1.4).timeout
	_expect(peddler.place == -1 and not peddler.man.visible, "the peddler stays on a tide he is away")


## Stands at a place facing where none of these points is in view.
func _look_off(city: Node, stand: Vector3, from: Array) -> void:
	for turn in 8:
		await _go(city, stand, Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8), 0.0)
		if not from.any(func(at: Vector3) -> bool: return city._watched(at, INF, 5.0)):
			return
	_expect(false, "no way to look off from %s" % stand)


## The bell under the tower is looked at, then rung by whoever fills its four hollows.
func _tide_bell(game: Node, _main: Node, city: Node) -> void:
	var life: RefCounted = game.session.life
	var state: RefCounted = game.session.state
	var bell: Node3D = city.pastimes.bell
	await _go(city, bell.SPOT + bell.OUT * 1.6, -bell.OUT, 0.3)
	_expect(city._nearest().get("prompt", "") == tr("Look at the bell"), "the bell is not offered: %s" % [city._nearest()])
	await _shot("tides_bell_green", 12)
	city._interact()
	await create_timer(0.5).timeout
	await _shot("tides_bell_look", 4)
	await _dismiss(city)
	_expect("bell" in state.notes and not state.bell, "looking rang it")
	city._open(_screen("journal"))
	city._screen.tabs.select(2)
	city._screen.opens_at = "bell"
	city._screen.rebuild()
	await _shot("tides_bell_page", 12)
	await _press("ui_cancel")
	await create_timer(0.3).timeout
	# What the four hollows ask for is done in the other parts: here it is only counted.
	var tides: GDScript = load("res://src/domain/tides.gd")
	for i in 8:
		state.fish[tides.FISH[i].id] = {"cm": 20, "count": 1}
	state.caches = [0, 1, 2, 3, 4]
	for i in 12:
		state.photos[life.SUBJECTS[i].id] = 1
	state.stamped = 12
	await create_timer(1.0).timeout
	_expect(city._nearest().get("prompt", "") == tr("Ring the bell"), "the bell cannot be rung: %s %s" % [city._nearest(), life.seals()])
	var ryo: int = state.ryo
	city._interact()
	await create_timer(0.5).timeout
	await _dismiss(city)
	_expect(state.bell and state.ryo == ryo + 500 and "tide_bell" in state.gadgets, "the bell gave nothing")
	_expect(bell.rung, "the bell hangs as it did")
	await _shot("tides_bell_rung", 12)
	city._interact()
	await create_timer(0.4).timeout
	_expect(not city._busy and state.ryo == ryo + 500, "ringing it again pays")
	await _go(city, bell.SPOT + Vector3(-3.6, 0, 0.9), Vector3.RIGHT, 0.0)
	await _press("camera")
	await create_timer(0.3).timeout
	city._screen.aim(bell.hand(0) + Vector3.UP * 1.4)
	await create_timer(0.4).timeout
	_expect(city._screen.snap().get("subject", "") == "bell", "no plate of the bell")
	await _shot("tides_bell_plate", 6)
	await _press("ui_cancel")
	await create_timer(0.4).timeout
	var again: Node3D = bell.get_script().new()
	city.add_child(again)
	again.setup(state.bell, city.city.lift)
	_expect(again.rung, "the bell is green again after loading")
	again.queue_free()


## What moves and what has to be earned is photographed too, each where the game put it.
func _tide_subjects(game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	var state: RefCounted = game.session.state
	var tides: GDScript = load("res://src/domain/tides.gd")
	var peddler: Node3D = city.pastimes.peddler
	var plates := {}
	# The peddler, on a tide that brings him to the quay.
	var tide := 1
	while tides.peddler(tide) != 0:
		tide += 1
	await _go(city, Vector3(-60, 0, 20), Vector3.FORWARD, 0.0)
	state.play_seconds = tide * tides.SPAN + 2.0
	await create_timer(1.4).timeout
	plates.pedlar = await _plate(city, func() -> Vector3: return peddler.hand(0) + Vector3.UP * 0.9, 4.5, 0)
	# A clock wound again: the dial is played in `finds clocks`, here it is only set going.
	game.session.wind_clock(2)
	city.clocks.start(2)
	plates.clock = await _plate(city, func() -> Vector3: return city.clocks.SPOTS[2][0] + Vector3.UP * 2.6, 6.0, 0)
	for person: Node3D in city._people:
		if person.rival_id != "" and person.visible and not plates.get("duellist", false):
			plates.duelist = await _plate(city, func() -> Vector3: return person.global_position + Vector3.UP, 4.0, 0)
	for child in city.get_children():
		var kind: String = {"sparring": "bout", "sweeper": "sweeper", "cyclist": "cyclist"}.get(child.get_script().resource_path.get_file().get_basename() if child.get_script() else "", "")
		if kind == "" or plates.get(kind, false) or (kind == "cyclist" and not child.visible):
			continue # a bout and a sweeper are only drawn for whoever is near: the plate goes to them
		plates[kind] = await _plate(city, func() -> Vector3: return child.global_position + Vector3.UP * 0.7, 7.0 if kind == "bout" else 5.0, 1 if kind == "sweeper" else 0, kind)
	for bird in city.pigeons.birds:
		if not bird.flying and not plates.get("pigeon", false):
			plates.pigeon = await _plate(city, func() -> Vector3: return bird.at + Vector3.UP * 0.12, 9.0, 2, "pigeon")
			if plates.pigeon:
				# Run at them and they go up: three in the air at once is a plate of its own.
				var flown := func() -> Array: return city.pigeons.birds.filter(func(one: RefCounted) -> bool:
					return one.flying and one.at.distance_to(city.player.global_position) < 45.0)
				await _walk_to(city, [bird.at], 4.0)
				for again in 4:
					if plates.get("flock", false) or flown.call().is_empty():
						continue
					plates.flock = await _plate(city, func() -> Vector3:
						var up: Array = flown.call()
						return up.reduce(func(sum: Vector3, one: RefCounted) -> Vector3: return sum + one.at, Vector3.ZERO) / maxf(up.size(), 1.0), 0.0, 0, "flock")
				print("pigeons in the air nearby: ", flown.call().size())
	print("subjects: ", plates, " album=", state.photos.keys())
	for kind: String in ["pedlar", "clock", "duellist", "bout", "sweeper", "cyclist", "pigeon", "flock"]:
		_expect(plates.get(kind, false), "no plate of a %s could be taken in the street" % kind)
	_expect(state.photos.size() >= 8, "the album has %d pages" % state.photos.size())
	await _kept(game)


## Stands `away` meters from what `where` gives, on whichever side there is room and a clear view, raises the camera
## and takes a plate: true when the album took it as `kind` (or as anything, with no kind). With `away` 0 the player
## stays where they are.
func _plate(city: Node, where: Callable, away: float, lens: int, kind := "") -> bool:
	var state: RefCounted = city.pastimes.life.state
	for turn in (8 if away > 0.0 else 1):
		var at: Vector3 = where.call()
		if away > 0.0:
			var from := at + Vector3(sin(turn * TAU / 8), 0, cos(turn * TAU / 8)) * away
			from.y = city.player.global_position.y if absf(at.y - city.player.global_position.y) < 3.0 else at.y - 1.0
			if not city.city.clear(Vector3(from.x, 0, from.z), 0.4):
				continue
			city.player.place(Transform3D(Basis(), Vector3(from.x, at.y - 0.9, from.z)))
			city.companion.snap()
			await create_timer(0.6).timeout
		await _press("camera")
		await create_timer(0.25).timeout
		if city._screen == null:
			continue
		for step in lens:
			city._screen.zoom()
		await create_timer(0.3 if lens > 0 else 0.05).timeout
		city._screen.aim(where.call())
		var before: int = state.photos.size()
		var report: Dictionary = city._screen.snap()
		if kind != "" and report.get("subject", "") != kind and not report.is_empty():
			report = city._screen.snap() # something else stood in the frame too, and it is in the album now
		var got: bool = report.get("subject", "") == kind if kind != "" else state.photos.size() > before
		if got:
			await _shot("tides_subject_%s" % report.subject, 18)
		await _press("ui_cancel")
		await create_timer(0.3).timeout
		if got:
			return true
	return false


## The hidden places are walked to, with the stick held: no wall, fence or step keeps anybody from them.
func _tide_reach(_game: Node, _main: Node, city: Node) -> void:
	var caches: Node3D = city.pastimes.caches
	var bell: Node3D = city.pastimes.bell
	# Neither audit of the town knows these props: no walk may run through one, and nobody may stand in one.
	var hub: Node3D = city.pastimes
	var props := {"bell": [bell.SPOT]}
	props.post = hub.fishing.SPOTS.map(func(row: Array) -> Vector3: return row[0])
	props.board = hub.boards.SPOTS.map(func(row: Array) -> Vector3: return row[0])
	props.cart = hub.peddler.SPOTS.map(func(row: Array) -> Vector3: return row[0])
	props.box = Array(caches.SPOTS)
	var tight := INF
	for kind: String in props:
		for at: Vector3 in props[kind]:
			var walk := INF
			for route: PackedVector3Array in city.city.routes():
				for i in route.size() - 1:
					if absf(route[i].y - at.y) < 2.0:
						walk = minf(walk, Geometry3D.get_closest_point_to_segment(Vector3(at.x, route[i].y, at.z), route[i], route[i + 1]).distance_to(Vector3(at.x, route[i].y, at.z)))
			var room := 1.6 if kind == "cart" else 0.9
			tight = minf(tight, walk - room)
			_expect(walk > room, "a %s at %s stands %.2f m from a walk" % [kind, at, walk])
			for person: Node3D in city._people:
				var off: Vector3 = person.global_position - at
				_expect(absf(off.y) > 2.0 or Vector2(off.x, off.z).length() > room, "%s stands in the %s at %s" % [person.npc_name, kind, at])
	print("props clear of every walk by %.2f m at least" % tight)
	# Where the walk starts (a place the town is known to lead to), and the way round what stands between.
	var walks := [
		["pier", Vector3(-79, 0.05, 94), [caches.SPOTS[0]]],
		["crane", Vector3(-62, 0, 79), [caches.SPOTS[1]]],
		["fountain", Vector3(-83, 0, -30), [Vector3(-90, 0, -35), caches.SPOTS[2]]],
		["canal head", Vector3(-8, 0, -64), [caches.SPOTS[3]]],
		["cargo door", city.city.point("stagehand").origin, [caches.SPOTS[4]]],
		["shrine hall", city.city.point("shrine").origin, [Vector3(31, 12, -108), Vector3(31, 12, -127), caches.SPOTS[5]]],
		["iron door", Vector3(99, 0, 95), [Vector3(88, 0, 101), Vector3(88, 0, 112), caches.SPOTS[6]]],
		["bell from the west", Vector3(99, 0, 95), [Vector3(88, 0, 101), Vector3(88, 0, 121), Vector3(96, 0, 126.3), bell.SPOT + bell.OUT * 1.6]],
		["bell from the east", Vector3(99, 0, 95), [Vector3(116.6, 0, 101), Vector3(116.6, 0, 121), Vector3(108, 0, 126.4), Vector3(103, 0, 126.4), bell.SPOT + bell.OUT * 1.6]],
	]
	var rung := 0
	for walk: Array in walks:
		city.player.place(Transform3D(Basis(), walk[1]))
		city.companion.snap()
		await create_timer(0.3).timeout
		var arrived := await _walk_to(city, walk[2])
		var off: Vector3 = city.player.global_position - walk[2][-1]
		print("reach ", walk[0], " arrived=", arrived, " off=%.2f" % Vector2(off.x, off.z).length(), " at ", city.player.global_position.snappedf(0.1))
		if String(walk[0]).begins_with("bell"):
			rung += int(arrived and city._nearest().get("bell", -1) == 0)
		else:
			_expect(arrived, "the %s cannot be walked to: stopped at %s" % [walk[0], city.player.global_position])
	_expect(rung > 0, "the bell cannot be walked to from either side")


## Walks by those points with the stick held, turning toward each, and round whatever stands in the way as anybody
## would: a step aside, to one hand and then the other, when no ground is gained. True when the last one is reached.
func _walk_to(city: Node, points: Array, secs := 14.0) -> bool:
	Input.action_press("move_forward")
	Input.action_press("run")
	var reached := true
	for point: Vector3 in points:
		var limit := Time.get_ticks_msec() + int(secs * 1000)
		var held: Vector3 = city.player.global_position
		var ticks := 0
		var aside := 0 # physics ticks left of a step aside
		var hand := 1.0
		while reached:
			var to: Vector3 = point - city.player.global_position
			if Vector2(to.x, to.z).length() < 0.8:
				break
			reached = Time.get_ticks_msec() < limit
			ticks += 1
			if aside > 0:
				aside -= 1
			elif ticks % 30 == 0:
				if city.player.global_position.distance_to(held) < 0.6:
					aside = 40
					hand = -hand
				held = city.player.global_position
			city.player.yaw = atan2(-to.x, -to.z) + (hand * 1.35 if aside > 0 else 0.0)
			await physics_frame
	Input.action_release("move_forward")
	Input.action_release("run")
	await create_timer(0.2).timeout
	return reached


## Reads on until a question is asked.
func _to_question(city: Node) -> void:
	for page in 14:
		if not city._dialogue._asking:
			await _press("ui_accept")
			await create_timer(0.15).timeout
	_expect(city._dialogue._asking, "no question is asked")


## Answers the question on screen with one of its options, counted from the top.
func _choose(city: Node, option: int) -> void:
	for step in option:
		await _press("ui_down")
	await _press("ui_accept")


## Reads on until a screen opens over the street.
func _dismiss_to_screen(city: Node) -> void:
	for page in 12:
		if city._screen == null:
			await _press("ui_accept")
			await create_timer(0.15).timeout


## Plays the line that is open: strikes at the bite, reels while the fish rests. `stubborn` never lets go.
func _reel(city: Node, shot: String, stubborn := false) -> String:
	var dial: Control = city._screen
	_expect(is_instance_valid(dial), "no line was cast")
	if not is_instance_valid(dial):
		return ""
	var outcome := [""]
	dial.closed.connect(func(how: String) -> void: outcome[0] = how)
	var shots := 0
	for frame in 9000:
		if not is_instance_valid(dial) or dial.phase == 3:
			break
		if dial.phase == 1:
			if shot != "" and shots == 0:
				shots = 1
				await _shot(shot + "_bite", 6)
			await _press("interact")
		elif dial.phase == 2:
			if stubborn or dial.reel.mood == 0:
				Input.action_press("interact")
			else:
				Input.action_release("interact")
			if shot != "" and shots == 1 and dial.reel.mood == 2:
				shots = 2
				await _shot(shot + "_run", 1)
		await process_frame
	Input.action_release("interact")
	return outcome[0]


## Reads whatever is being said to its end.
func _dismiss(city: Node) -> void:
	for page in 12:
		if city._busy:
			await _press("ui_accept")
			await create_timer(0.12).timeout
	_expect(not city._busy, "still busy")


## What was done comes back from a save file as it was left.
func _kept(game: Node) -> void:
	var state: RefCounted = game.session.state
	_expect(game.saves.save("1", state) == OK, "the game cannot be saved")
	var back: RefCounted = game.saves.load_state("1")
	_expect(back != null, "the save cannot be read")
	for key: String in ["fish", "photos", "caches", "riddle", "stamps", "stamped", "tide_log", "bell", "notes", "ryo"]:
		_expect(back.get(key) == state.get(key), "the save does not bring back %s: %s, not %s" % [key, back.get(key), state.get(key)])


## Puts the player on the ground there, looking `ahead`, a little to one side so that they do not cover the view.
func _go(city: Node, at: Vector3, ahead: Vector3, aside: float) -> void:
	var to := Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.z) + aside), at)
	city.player.place(to)
	city.companion.snap()
	await create_timer(0.35).timeout
	var off: Vector3 = city.player.global_position - at
	_expect(Vector2(off.x, off.z).length() < 1.0 and absf(off.y) < 0.4, "nobody can stand at %s: pushed %s" % [at, off])


func _finish(part: String) -> void:
	print("PART ", part, _tag, " errors=", _errors)
	quit(1 if _errors else 0)


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/play_%s%s.png" % [name, _tag])
	print(name, " fps=", Performance.get_monitor(Performance.TIME_FPS), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_errors += 1
		print("FAIL ", message)


## Luna's tale from its first word to what became of Knot, answered as a player would: thought over once, then settled,
## with the pages it fills. `register heart` takes the other answer.
func _register(game: Node, _main: Node, city: Node) -> void:
	const TALE := "register"
	var answer := 1 if "heart" in OS.get_cmdline_user_args() else 0
	var state: GameState = game.session.state
	state.quests["pier_seven"] = {"step": 0, "done": true}
	game.session.quests.refresh()
	await _register_page(city, "before")
	await _talk_at(city, "luna")
	await create_timer(1.6).timeout
	await _shot("register_luna", 8)
	await _hear_out(city)
	_expect(state.quests[TALE].step == 1, "she does not explain the Register")
	await _talk_at(city, "luna") # no clock yet: the tale waits, and there is something she has noticed
	await create_timer(0.5).timeout
	await _shot("register_options", 8)
	var asked: int = city._dialogue._options.get_child_count()
	var before: int = state.notes.size()
	await _choose(city, 1) # "Noticed anything lately?"
	await create_timer(1.6).timeout
	await _shot("register_hint", 8)
	await _hear_out(city)
	_expect(state.notes.size() == before + 1, "the hint is not kept")
	await _talk_at(city, "luna")
	await _to_question(city)
	_expect(city._dialogue._options.get_child_count() == asked - 1, "she can be asked twice in one tide")
	await _press("ui_cancel")
	await _hear_out(city)
	for clock in 3:
		game.session.wind_clock([0, 3, 7][clock])
	for point: String in ["luna", "mooring"]:
		await _talk_at(city, point)
		await _into_the_tale(city)
		await create_timer(0.5).timeout
		await _shot("register_" + point, 8)
		await _choose(city, 0)
		await _hear_out(city)
	await _talk_at(city, "pier")
	await _hear_out(city)
	_expect(state.quests[TALE].step == 4, "the tale stands at step %d" % state.quests[TALE].step)
	await _talk_at(city, "luna")
	await _into_the_tale(city)
	await create_timer(0.5).timeout
	await _shot("register_knot", 8)
	await _press("ui_cancel")
	await _hear_out(city)
	_expect(state.quests[TALE].step == 4 and game.session.chronicle.choice() == "", "thinking it over settles it")
	await _talk_at(city, "luna")
	await _into_the_tale(city)
	await _choose(city, answer)
	await create_timer(1.0).timeout
	await _dismiss_to_screen(city)
	await _shot("register_prize", 8)
	await _hear_out(city)
	_expect(game.session.quests.is_done(TALE), "the tale does not end")
	_expect(game.session.chronicle.choice() == ["hand", "heart"][answer], "the answer is not kept")
	_expect("crescent_key" in state.gadgets, "no key")
	city.player.place(_facing(city, "mooring"))
	city.companion.snap()
	await create_timer(0.8).timeout
	await _shot("register_after", 8)
	await _register_page(city, "after")


## Reads a long scene to its end, prize included.
func _hear_out(city: Node) -> void:
	for page in 40:
		if not city._busy and city._screen == null:
			break
		await _press("ui_accept")
		await create_timer(0.05).timeout
	_expect(not city._busy, "the scene does not end")


## Past what she can be asked, and on to the question inside the scene.
func _into_the_tale(city: Node) -> void:
	await _to_question(city)
	await _choose(city, 0)
	await create_timer(0.3).timeout
	await _to_question(city)


func _facing(city: Node, point: String) -> Transform3D:
	var spot: Transform3D = city.city.point(point)
	spot.origin -= spot.basis.z * 1.9
	spot.basis = spot.basis.rotated(Vector3.UP, PI + 0.2)
	return spot


func _talk_at(city: Node, point: String) -> void:
	city.player.place(_facing(city, point) if point != "pier" else city.city.point(point))
	city.companion.snap()
	await create_timer(0.7).timeout
	await _press("interact")
	await create_timer(0.3).timeout
	_expect(city._busy, "nobody answers at " + point)


func _register_page(city: Node, moment: String) -> void:
	city._open(_screen("journal"))
	city._screen.tabs.select(2)
	city._screen.opens_at = "register"
	city._screen.rebuild()
	await _shot("register_page_" + moment, 12)
	await _press("ui_cancel")
	await create_timer(0.4).timeout


## Loaded at run time: naming UI classes here would compile them before the autoloads exist.
func _screen(id: String) -> Control:
	return load("res://src/presentation/ui/%s_screen.gd" % id).new()


## A whole duel from start to results and back to the street, with the AI playing both sides.
func _fight(game: Node, main: Node, city: Node) -> void:
	var before: Dictionary = game.session.state.to_dict()
	main.start_battle("tutorial", "")
	var battle: Node = main._current
	battle.autopilot = true
	battle.pace = 4.0
	var reports: Array = []
	battle.finished.connect(func(report): reports.append(report))
	var limit := Time.get_ticks_msec() + 35000
	while reports.is_empty() and Time.get_ticks_msec() < limit:
		await process_frame
	_expect(reports.size() == 1, "the duel never ends")
	if reports.is_empty():
		return
	print("duel won=", reports[0].won)
	await _shot("results", 40)
	var results: Array = main.find_children("*", "ResultsScreen", true, false)
	_expect(results.size() == 1, "the results do not appear")
	for i in 40:
		if main._current == city:
			break
		var press := InputEventAction.new()
		press.action = "ui_accept"
		press.pressed = i % 2 == 0
		Input.parse_input_event(press)
		await create_timer(0.15).timeout
	_expect(main._current == city and city.is_inside_tree(), "does not return to the city")
	_expect(game.session.state.to_dict() != before, "the duel leaves no trace in the save")
	await _shot("after_duel", 30)


## Quests played in the running game by walking to each point and pressing buttons.
## Usage: story <first> <last> as positions in data/quests.json; earlier quests count as done.
func _story(game: Node, main: Node, _city: Node) -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = game.catalog.quests.keys()
	var last := int(args[2])
	for id in ids.slice(0, int(args[1])):
		if game.catalog.quests[id].main or int(args[1]) >= 8:
			while not game.session.quests.is_done(id):
				game.session.quests.refresh()
				game.session.advance_quest(id)
	game.session.quests.refresh()
	Engine.time_scale = 6.0
	for id in ids.slice(int(args[1]), last + 1):
		_expect(game.session.quests.is_active(id), "does not activate " + id)
		await _quest(game, main, id)
	Engine.time_scale = 1.0
	# The duels took the city off the stage while it was still filling: everybody comes all the same.
	await _until_full(main._explore)
	await _shot("story_%s" % args[2])


func _quest(game: Node, main: Node, id: String) -> void:
	var limit: int = Time.get_ticks_msec() + 30000 + 8000 * game.catalog.quests[id].steps.size()
	if game.catalog.quests[id].steps.any(func(step: Dictionary) -> bool: return step.kind == "battle" and game.catalog.rivals[step.rival].team):
		limit += 40000 # six robots play every round
	var fights := 0
	while not game.session.quests.is_done(id) and Time.get_ticks_msec() < limit:
		var city: Node = main._explore
		if main._current != city:
			if not main._current.autopilot:
				fights += 1
				if fights > 1 and fights <= 8:
					limit += 30000 if main._current.battle.by_rounds else 12000 # a duel lost is asked for again: the errand is not stuck yet
				main._current.autopilot = true
				main._current.pace = 5.0
			await _press("ui_accept") # results screen
		elif city._busy:
			await _press("ui_accept")
		else:
			var step: Dictionary = game.session.quests.step(id)
			if step.is_empty():
				break
			var owed: Array = step.get("rivals", []).map(func(rival: String) -> int: return int(game.catalog.rivals[rival].bots[0].level))
			_gear_up(game, step if owed.is_empty() else {"min_level": owed.max()})
			for i in int(step.get("gears", 0)):
				game.session.collect_gear(i)
			for i in int(step.get("posters", 0)):
				game.session.take_poster(i)
			for i in int(step.get("scraps", 0)):
				game.session.open_scrap(i)
			for i in int(step.get("clocks", 0)):
				game.session.wind_clock(i)
			for rival: String in step.get("rivals", []):
				# One street duel per errand is played for real; the others are taken as won.
				var count: Array = game.session.quests.progress(id)
				if count[1] - count[0] > 1 and game.session.state.wins.get(rival, 0) == 0:
					game.session.state.wins[rival] = 1
			if step.kind == "beat" and not game.session.quests.ready(id) and fights == 0:
				await _owed_duel_on_the_map(game, city, id)
			city.player.place(city.city.point(game.session.quests.place(id)))
			await create_timer(0.6).timeout
			await _press("interact")
	_expect(game.session.quests.is_done(id), "%s is never completed" % id)
	print("quest ", id, " duels=", fights)


## A duel owed waits where the rival stands, away from every named place: the guide and the map have to find it.
func _owed_duel_on_the_map(game: Node, city: Node, id: String) -> void:
	game.session.track_quest(id)
	city.player.place(city.city.point("plaza"))
	await create_timer(1.2).timeout
	await _press("map")
	await create_timer(1.2).timeout
	var map: Node = city._screen
	_expect(map != null and map._rows.has("quest:" + id), "the map does not show the duel owed by " + id)
	if map != null:
		map.choose("quest:" + id)
		await create_timer(0.6).timeout
		_expect(map.map.route.size() > 1, "the map finds no way to the duel owed by " + id)
		await _shot("owed_" + id)
		map.close()
		await create_timer(1.2).timeout


## Stands in for the street duels and shopping a player does between chapters.
func _gear_up(game: Node, step: Dictionary) -> void:
	var level := maxi(int(step.get("min_level", 1)), game.session.state.trainer.level)
	# Side stories taken as told give levels and no robot to go with them.
	var behind: bool = step.has("min_level") and game.session.state.equipped_part("torso").level < clampi(level / 2, 1, 8)
	if level > game.session.state.trainer.level or behind:
		game.session.state.trainer.level = level
		game.session.state.kokoro().level = mini(15, level)
		var family: String = {1: "tsubame", 2: "shirasagi", 3: "kitsune"}[Catalog.shop_tier(level)]
		for slot in Catalog.SLOTS:
			game.session.equip(game.session.state.add_part("%s_%s" % [family, slot], clampi(level / 2, 1, 8)).uid)
	for slot in Catalog.SLOTS:
		game.session.state.equipped_part(slot).damage = 0


func _press(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame


## Steady frame times of each battle stage with vsync off. Run this part alone.
func _stages(game: Node, main: Node, _city: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	main.remove_child(main._explore)
	var seen := {}
	for id in game.catalog.rivals:
		var kind: String = load("res://src/presentation/battle/battle_arena.gd").kind_for(id)
		if kind in seen:
			continue
		seen[kind] = true
		var battle: Node = load("res://src/presentation/battle/battle_scene.gd").new()
		root.add_child(battle)
		battle.autopilot = true
		battle.start(id, 3)
		await create_timer(3.0).timeout
		var start := Time.get_ticks_usec()
		var gpu := 0.0
		for i in 150:
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		print("perf ", id, " ", kind, " frame_ms=%.1f gpu_ms=%.1f" % [(Time.get_ticks_usec() - start) / 150000.0, gpu / 150.0])
		battle.queue_free()
		await process_frame


## Loading another save from the pause menu must replace the world and the player.
func _reload(game: Node, main: Node, city: Node) -> void:
	city._open_pause()
	await create_timer(0.3).timeout
	game.session.state.position = [city.city.point("lighthouse").origin.x, city.city.point("lighthouse").origin.y, city.city.point("lighthouse").origin.z]
	game.session.state.has_position = true
	game.session = GameSession.new(game.catalog, GameState.from_dict(game.session.state.to_dict()))
	city._screen.emit_signal("action", "loaded")
	await create_timer(6.0).timeout
	_expect(not is_instance_valid(city), "the previous city is still alive")
	_expect(is_instance_valid(main._explore) and main._explore.is_inside_tree(), "there is no new city")
	_expect(main._explore.player.enabled, "the player is stuck after loading")
	_expect(main._explore.player.global_position.distance_to(main._explore.city.point("lighthouse").origin) < 3.0, "ignores the saved position")
	var player: Node = main._explore.player
	var settings: GDScript = load("res://src/presentation/ui/ui_settings.gd")
	settings.value("camera_speed")
	settings._values["camera_speed"] = 200
	var before: float = player.yaw
	player._look(Vector2(0.1, 0.0))
	_expect(is_equal_approx(before - player.yaw, 0.2), "camera speed is not applied")
	settings._values["invert_y"] = true
	var pitch: float = player._pitch
	player._look(Vector2(0.0, 0.05))
	_expect(player._pitch > pitch, "does not invert the vertical axis")


## Frame times with vsync off. Run this part alone.
## Film strips of the player and the robot moving, seen from the side, to judge the animation.
func _moves(_game: Node, _main: Node, city: Node) -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 34
	city.hud.visible = false
	for strip: Array in [["jump", [], 0.0], ["run_jump", ["move_forward", "run"], 0.7], ["land_jump", [], 0.0], ["walk", ["move_forward"], 0.7], ["run", ["move_forward", "run"], 0.7], ["stop", ["move_forward", "run"], 0.7]]:
		city.player.place(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(20, 0.1, 5.4)))
		city.companion.snap()
		city.companion.visible = false
		camera.make_current()
		await create_timer(0.4).timeout
		var ground: float = city.player.global_position.y
		for key: String in strip[1]:
			Input.action_press(key)
		await create_timer(maxf(strip[2], 0.05)).timeout
		if "jump" in strip[0]:
			Input.action_press("jump")
		if "land" in strip[0]:
			await create_timer(0.74).timeout
		Engine.time_scale = 0.4
		if strip[0] == "stop":
			for key: String in strip[1]:
				Input.action_release(key)
		var sheet := Image.create(1920, 960, false, Image.FORMAT_RGBA8)
		var peak := 0.0
		for i in 12:
			var at: Vector3 = city.player._shown
			peak = maxf(peak, at.y - ground)
			camera.look_at_from_position(Vector3(at.x - 0.6, ground + 1.3, at.z - 6.0), Vector3(at.x - 0.6, ground + 1.1, at.z))
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			frame.convert(Image.FORMAT_RGBA8)
			frame.resize(853, 480)
			sheet.blit_rect(frame, Rect2i(266, 0, 320, 480), Vector2i(i % 6 * 320, i / 6 * 480))
			await create_timer(0.055 if "jump" in strip[0] else 0.02).timeout
		Engine.time_scale = 1.0
		sheet.save_png("res://artifacts/play_moves_%s.png" % strip[0])
		print(strip[0], " height=%.2f" % peak)
		for key in ["move_forward", "run", "jump"]:
			Input.action_release(key)
	city.companion.visible = true
	camera.queue_free()


## The plaza with everybody in place, from the heights of the reference pictures.
func _crowd(_game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 60
	for view: Array in [["crowd_ring", Vector3(38, 5.5, 56), Vector3(38, 0.8, 41)], ["crowd_seats", Vector3(33, 2.2, 50), Vector3(29.4, 0.9, 56)], ["crowd_bench", Vector3(33, 1.8, 49), Vector3(28, 0.8, 47)], ["crowd_stadium", Vector3(97, 3.5, 5), Vector3(82, 1.5, -9)]]:
		city.player.place(Transform3D(Basis.IDENTITY, view[1] * Vector3(1, 0, 1) + Vector3(0, 0.1, 0)))
		camera.look_at_from_position(view[1], view[2])
		camera.make_current()
		await _shot(view[0])
	camera.queue_free()


## Everybody seated, on one sheet per kind of seat: outfits seen from the front, side and back.
func _seated(_game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 38
	var people: Array = city.get_children().filter(func(n: Node) -> bool: return n is Npc and n.model.anim in HumanModel.SEATS)
	print("sentados=", people.size())
	var standing: Array = city.get_children().filter(func(n: Node) -> bool: return n is Npc and n not in people)
	for one: Npc in people:
		for other: Npc in people + standing:
			if other != one and other.global_position.distance_to(one.global_position + one.global_basis * Vector3(0, 0, -0.15)) < 0.5:
				_expect(false, "%s encima de alguien sentado en %s" % [other.model.anim, one.global_position.round()])
	var sorts := {}
	for one: Npc in people:
		var body: HumanModel = one.model
		body.snap(body.anim, 1.0)
		var size: float = body.joints.rig.scale.y
		var hips: float = body.joints.hips.global_position.y - one.global_position.y
		_expect(absf(hips - HumanModel.SEATS[body.anim] - 0.095 * size) < 0.03, "cadera fuera del asiento: %.2f" % hips)
		var sole: float = (body.joints.shin_r.global_transform * Vector3(0, -0.42, 0)).y - one.global_position.y
		_expect(sole > -0.03 and sole < 0.12, "pies a %.2f del piso" % sole)
		sorts.get_or_add("%s_%s" % [body.anim, body.outfit], one)
	print("atuendos=", sorts.keys())
	var names := sorts.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _seat_rank(a) < _seat_rank(b))
	var sheets := ceili(names.size() / 4.0)
	for sheet in sheets:
		var page := Image.create_empty(1920, 1280, false, Image.FORMAT_RGB8)
		for i in mini(4, names.size() - sheet * 4):
			var one: Npc = sorts[names[sheet * 4 + i]]
			city.player.place(Transform3D(Basis.IDENTITY, one.global_position + Vector3(0, 0.1, 9)))
			for other: Npc in people:
				other.global_position.y += 0.0 if other == one else 200.0
			for n in 3:
				var out: Vector3 = one.global_basis * [Vector3(0.7, 0.5, -1.9), Vector3(2.0, 0.15, 0), Vector3(-0.7, 0.75, 1.9)][n]
				camera.look_at_from_position(one.global_position + Vector3(0, 0.6, 0) + out, one.global_position + Vector3(0, 0.55, 0))
				camera.make_current()
				for f in 6:
					await process_frame
				await RenderingServer.frame_post_draw
				var shot := root.get_texture().get_image()
				var side := mini(shot.get_width(), shot.get_height())
				shot = shot.get_region(Rect2i((shot.get_width() - side) / 2, 0, side, side))
				shot.convert(Image.FORMAT_RGB8)
				shot.resize(640, 640)
				page.blit_rect(shot.get_region(Rect2i(160, 0, 320, 640)), Rect2i(0, 0, 320, 640), Vector2i((i % 2) * 960 + n * 320, (i / 2) * 640))
			for other: Npc in people:
				other.global_position.y -= 0.0 if other == one else 200.0
		page.save_png("res://artifacts/play_seated_%d%s.png" % [sheet, _tag])
	camera.queue_free()


## Benches, skirts and long coats first: they are the hard ones.
func _seat_rank(sort: String) -> int:
	return int(not sort.begins_with("sit")) + 2 * int(not (sort.contains("skirt") or sort.contains("haori")))


func _until_full(city: Node) -> void:
	var limit := Time.get_ticks_msec() + 60000 # a good half minute alone, longer beside other work
	while not city.street_full and Time.get_ticks_msec() < limit:
		await process_frame
	_expect(city.street_full, "the street never filled up")
	print("people=", city.get_children().filter(func(n: Node) -> bool: return n.get("npc_name") != null).size())


## Arguments that name a place: sizes, the language and the levers of `profile` are not one.
func _points() -> Array:
	return Array(OS.get_cmdline_user_args().slice(1)).filter(func(arg: String) -> bool:
		return arg not in ["es", "shots", "census", "smooth", "stride"] and not arg.begins_with("+") and not arg.begins_with("-") and not (arg.split("x").size() == 2 and arg.split("x")[0].is_valid_int()))


## What each part of the picture costs: the same view is timed with one lever pulled at a time, in one run.
## tools/shot.sh res://tools/playthrough.gd -- profile [spawn ramen]
func _profile(_game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var suns := root.find_children("*", "DirectionalLight3D", true, false)
	var airs := root.find_children("*", "WorldEnvironment", true, false)
	var mirrors := root.find_children("*", "SubViewport", true, false)
	var drawn := {}
	for view: SubViewport in mirrors:
		drawn[view] = view.render_target_update_mode
	var props: Array[GeometryInstance3D] = []
	var props_cast := {}
	var casters: Array[GeometryInstance3D] = []
	for node: GeometryInstance3D in city.find_children("*", "GeometryInstance3D", true, false):
		var top: Node = node
		while top.get_parent() != city:
			top = top.get_parent()
		if top == city.city and String(node.name).begins_with("Caster"):
			casters.append(node)
		elif top == city.city and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			props.append(node)
			props_cast[node] = node.cast_shadow
	var msaa := root.msaa_3d
	var levers := {
		"base": func(_on: bool) -> void: pass,
		"nopastimes": func(on: bool) -> void: # boards, posts, the peddler and the bell, drawn and moved
			city.pastimes.visible = not on
			city.pastimes.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT,
		"smooth": func(on: bool) -> void: root.scaling_3d_scale = clampf(sqrt(UiSettings.SMOOTH_PIXELS / (float(root.size.x) * root.size.y)), 0.4, 1.0) if on else 1.0,
		"msaa0": func(on: bool) -> void: root.msaa_3d = Viewport.MSAA_DISABLED if on else msaa,
		"msaa4": func(on: bool) -> void: root.msaa_3d = Viewport.MSAA_4X if on else msaa,
		"noshadow": func(on: bool) -> void:
			for sun: DirectionalLight3D in suns:
				sun.shadow_enabled = not on,
		"soft2": func(on: bool) -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if on else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM),
		"soft1": func(on: bool) -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if on else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM),
		"atlas2k": func(on: bool) -> void: RenderingServer.directional_shadow_atlas_set_size(2048 if on else 4096, true),
		"splits2": func(on: bool) -> void:
			for sun: DirectionalLight3D in suns:
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if on else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
		"near": func(on: bool) -> void:
			for sun: DirectionalLight3D in suns:
				sun.directional_shadow_max_distance = 70.0 if on else 104.0,
		"nobirdshade": func(on: bool) -> void: # the pigeons out of the shadow maps, and still drawn
			for node: GeometryInstance3D in city.pigeons.find_children("*", "GeometryInstance3D", true, false):
				if on and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					node.set_meta("cast", node.cast_shadow)
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				elif not on and node.has_meta("cast"):
					node.cast_shadow = node.get_meta("cast"),
		"nobirds": func(on: bool) -> void: city.pigeons.visible = not on,
		"noprops": func(on: bool) -> void:
			for node: GeometryInstance3D in props:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else props_cast[node],
		"nocaster": func(on: bool) -> void:
			for node: GeometryInstance3D in casters:
				node.visible = not on,
		"nocast": func(on: bool) -> void: _cast_off(city, on, []),
		"nohull": func(on: bool) -> void: _hull_off(city, on, 0.0),
		"nocrowd": func(on: bool) -> void: _cast_off(city, on, [city.player, city.companion]),
		"still": func(on: bool) -> void: # the control for `nocast`: people frozen, shadows kept
			for person: Node in city.get_children():
				if person != city.city and person is Node3D:
					person.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT,
		"noglow": func(on: bool) -> void:
			for air: WorldEnvironment in airs:
				air.environment.glow_enabled = not on,
		"nofog": func(on: bool) -> void:
			for air: WorldEnvironment in airs:
				air.environment.fog_enabled = not on,
		"nomirror": func(on: bool) -> void:
			for view: SubViewport in mirrors:
				view.get_parent().set_process(not on)
				view.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else drawn[view],
		"unshaded": func(on: bool) -> void: root.debug_draw = Viewport.DEBUG_DRAW_UNSHADED if on else Viewport.DEBUG_DRAW_DISABLED,
	}
	var casting := {} # triangles each family of nodes sends to the shadow maps
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not node.is_visible_in_tree():
			continue
		var faces := 0
		if node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh:
			faces = node.multimesh.mesh.get_faces().size() / 3 * node.multimesh.visible_instance_count if node.multimesh.visible_instance_count >= 0 else node.multimesh.mesh.get_faces().size() / 3 * node.multimesh.instance_count
		elif node is MeshInstance3D and node.mesh:
			faces = node.mesh.get_faces().size() / 3
		var top: Node = node # the branch of the scene it hangs from says what it is
		while top.get_parent() != null and top.get_parent() != city and top.get_parent() != city.city and top.get_parent() != root:
			top = top.get_parent()
		var script: Script = top.get_script()
		var family := (String(top.get_parent().name) + "/" + (script.resource_path.get_file().get_basename() if script else String(top.name))).rstrip("0123456789_-@")
		if top == node:
			family = String(node.name).rstrip("0123456789_-@")
		casting[family] = casting.get(family, Vector2i.ZERO) + Vector2i(faces, 1)
	var families := casting.keys()
	families.sort_custom(func(a: String, b: String) -> bool: return casting[a].x > casting[b].x)
	for family: String in families.slice(0, 14):
		print("casting ", family, " tris=", casting[family].x, " nodes=", casting[family].y)
	var kept := Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return arg.begins_with("+") or arg.begins_with("-"))
	for lever: String in kept: # `+nocast` stays pulled for the whole run; `-nohull -msaa0` names the ones to time
		if lever.begins_with("+"):
			levers[lever.substr(1)].call(true)
	var asked := _points()
	for point: String in asked if not asked.is_empty() else ["spawn", "ramen"]:
		city.player.place(city.city.point(point))
		await create_timer(0.8).timeout
		for lever: String in (levers.keys() if kept.is_empty() else Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return arg.begins_with("-")).map(func(arg: String) -> String: return arg.substr(1))) + ["base"]:
			levers[lever].call(true)
			await create_timer(0.4).timeout
			var start := Time.get_ticks_usec()
			var gpu := 0.0
			for i in 90:
				await process_frame
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
			print("profile ", point, " ", lever, " frame_ms=%.1f gpu_ms=%.1f draws=%d prims=%d" % [(Time.get_ticks_usec() - start) / 90000.0, gpu / 90.0,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
			if "shots" in OS.get_cmdline_user_args(): # the same view with and without, to tell whether the eye can
				root.get_texture().get_image().save_png("res://artifacts/prof_%s_%s.png" % [point, lever])
			levers[lever].call(false)
		if "census" in OS.get_cmdline_user_args():
			await _census(city, point)


## Hides each family of the town in turn and prints what the frame loses with it, heaviest first.
func _census(city: Node, point: String) -> void:
	var families := {}
	for branch: Node in city.city.get_children() + city.get_children():
		if branch != city.city and branch is Node3D and branch.visible:
			var script: Script = branch.get_script()
			var family := script.resource_path.get_file().get_basename() if script else String(branch.name).rstrip("0123456789_-@")
			families[family] = families.get(family, []) + [branch]
	var whole := await _cost()
	var rows: Array = []
	for family: String in families:
		for branch: Node3D in families[family]:
			branch.visible = false
		var left := await _cost()
		for branch: Node3D in families[family]:
			branch.visible = true
		rows.append([whole.x - left.x, family, whole.y - left.y, whole.z - left.z, families[family].size()])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	for row: Array in rows.slice(0, 24):
		print("census %s %s gpu_ms=%.2f prims=%d draws=%d nodes=%d" % [point, row[1], row[0], row[2], row[3], row[4]])


## Frame time on the card, triangles and draws, averaged over a short while.
func _cost() -> Vector3:
	for i in 4:
		await process_frame
	var gpu := 0.0
	for i in 30:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	return Vector3(gpu / 30.0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


## Takes the ink line off whoever stands further than `beyond` meters from the camera.
func _hull_off(city: Node, on: bool, beyond: float) -> void:
	var eye := root.get_camera_3d().global_position
	for person: Node in city.get_children():
		if not (person is Npc or is_instance_of(person, _cyclist_class)):
			continue
		for part: MeshInstance3D in person.find_children("*", "MeshInstance3D", true, false):
			var mat := part.get_surface_override_material(0) if part.mesh and part.mesh.get_surface_count() > 0 else null
			if on and mat is ShaderMaterial and mat.next_pass and person.global_position.distance_to(eye) > beyond:
				var bare: ShaderMaterial = mat.duplicate()
				bare.next_pass = null
				part.set_meta("inked", mat)
				part.set_surface_override_material(0, bare)
			elif not on and part.has_meta("inked"):
				part.set_surface_override_material(0, part.get_meta("inked"))
				part.remove_meta("inked")


## Takes the shadows of whoever walks or stands in the street now, but for `spared`; the street fills as the player moves.
func _cast_off(city: Node, on: bool, spared: Array) -> void:
	for person: Node in city.get_children():
		if person == city.city or person in spared or not person is Node3D:
			continue
		person.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT # or they would switch it back
		for node: GeometryInstance3D in person.find_children("*", "GeometryInstance3D", true, false):
			if on and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				node.set_meta("cast", node.cast_shadow)
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif not on and node.has_meta("cast"):
				node.cast_shadow = node.get_meta("cast")
				node.remove_meta("cast")


## How even the frames are on the move, which a mean hides: a run up the east walk of the canal and back, every
## frame timed. `perf stride`; add `smooth` for the picture a new player gets.
func _stride(city: Node) -> void:
	var way: Array = []
	for z: float in [40.0, 28.0, 16.0, 4.0, -8.0, -20.0, -30.0, -20.0, -8.0, 4.0, 16.0, 28.0, 40.0]:
		var p := CityLayout.canal_offset(z, 9.6)
		way.append(Vector3(p.x, 0.0, p.y))
	city.player.place(Transform3D(Basis(), way[0]))
	city.companion.snap()
	await create_timer(1.5).timeout
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var times := PackedInt32Array()
	var rows: Array = [] # frame time, card time, script time and place of every frame, to tell whose a hitch is
	var last := [Time.get_ticks_usec()]
	var note := func() -> void:
		var now := Time.get_ticks_usec()
		times.append(now - last[0])
		rows.append([(now - last[0]) / 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, city.player.global_position])
		last[0] = now
	process_frame.connect(note)
	var reached := await _walk_to(city, way.slice(1), 20.0)
	process_frame.disconnect(note)
	Input.action_release("move_forward")
	Input.action_release("run")
	times.sort()
	var n := times.size()
	var by_cost := rows.duplicate()
	by_cost.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in by_cost.slice(0, 12):
		print("stride slow frame_ms=%.1f gpu_ms=%.1f draw_cpu_ms=%.1f process_ms=%.1f physics_ms=%.1f at=%.0f,%.0f" % [row[0], row[1], row[2], row[3], row[4], row[5].x, row[5].z])
	var card := 0.0
	for row: Array in rows:
		card += row[1]
	print("stride gpu_mean_ms=%.1f" % (card / n))
	var total := 0
	var slow := 0
	var slower := 0
	for t in times:
		total += t
		slow += int(t > 33333)
		slower += int(t > 50000)
	print("stride reached=%s frames=%d mean_ms=%.1f p50=%.1f p95=%.1f p99=%.1f max=%.1f over33=%d over50=%d" % [reached, n, total / 1000.0 / n, times[n / 2] / 1000.0, times[n * 95 / 100] / 1000.0, times[n * 99 / 100] / 1000.0, times[n - 1] / 1000.0, slow, slower])


func _perf(_game: Node, _main: Node, city: Node) -> void:
	await _until_full(city)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if "smooth" in OS.get_cmdline_user_args(): # the picture a new player gets, whatever this machine has saved
		UiSettings.value("sharp")
		UiSettings._values["sharp"] = false
		UiSettings.fit_detail()
	if "stride" in OS.get_cmdline_user_args():
		await _stride(city)
		return
	var asked := _points()
	for point: String in asked if not asked.is_empty() else ["spawn", "plaza", "stadium", "ramen", "shrine"]:
		city.player.place(city.city.point(point))
		await create_timer(0.8).timeout
		var start := Time.get_ticks_usec()
		var gpu := 0.0
		var worst := 0
		for i in 120:
			var before := Time.get_ticks_usec()
			await process_frame
			worst = maxi(worst, Time.get_ticks_usec() - before)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		print("perf ", point, " size=%dx%d scale=%.2f msaa=%dx" % [root.size.x, root.size.y, root.scaling_3d_scale, 1 << root.msaa_3d], " frame_ms=%.1f gpu_ms=%.1f" % [(Time.get_ticks_usec() - start) / 120000.0, gpu / 120.0],
			" worst_ms=%.1f" % (worst / 1000.0), " process_ms=%.1f physics_ms=%.1f" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000])
