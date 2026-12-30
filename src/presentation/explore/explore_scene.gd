class_name ExploreScene
extends Node3D
## The open city: walking, talking, shops, quests and street duels.

signal battle_requested(rival_id: String, quest_id: String)
signal title_requested
signal reload_requested ## another save was loaded: the world must be rebuilt

const WALKERS := 32
const REACH := 3.0
const TAKE := 1.9 ## how near a poster, a crate or a clock is taken
## Blocks the cyclists go around, by the middle of their streets.
const RIDES: Array[Rect2] = [Rect2(72, 0, 40, 81), Rect2(51.7, -66, 60.3, 66), Rect2(-112, 0, 52, 77.5), Rect2(-112, -66, 52, 66)]
const LANE := 2.3
## Roads the delivery trikes ride end to end: the span in x and the middle of the road in z. Then the blocks they go around.
const SHUTTLES: Array[Vector3] = [Vector3(-51, 47, 0), Vector3(-51, 47, -66)]
const ROUNDS: Array[int] = [1, 2]
const PAINTS: Array[String] = ["2f9fa8", "e2543b", "f6ead2", "34508c"]
const SPARES := 42 ## people made ready while the town goes up, for the seats, meetings and rings in the first view

var player := Player.new()
var companion := Companion.new()
var pigeons := Pigeons.new()
var city := CityBuilder.new()
var hud := Hud.new()
var gears := GearHunt.new()
var posters := PosterHunt.new()
var scraps := ScrapHunt.new()
var clocks := StreetClocks.new()
var guide := StreetGuide.new()
var pastimes := Pastimes.new() ## what the tide brings: fishing, boards, the peddler, the album
var ambience := TownAmbience.new()
var _badge := UiSaveBadge.new()
var _route_from := Vector2.INF
var _route_to := Vector2.INF
var _stops := {} ## point id -> RickshawStop
var _veil := ColorRect.new()
var _layer := CanvasLayer.new()
var _dialogue := DialogueBox.new()
var _screen: Control
var _busy := false
var _people: Array[Npc] = []
var _hosts := {} ## point id -> Npc
var street_full := false ## everyone who fills the streets has arrived
var peopled := false ## whoever sits or stands in the first view has arrived: the town can be shown
var _watchers := {} ## for each ring, the people who watch it
var _alone := {} ## the rows of Cast.COMPANY with nobody at their side
var _walk_on := {} ## and those of them who, with nothing to do there, stroll the town instead
var _placed := {} ## for each place of Cast.COMPANY taken, who took it
var _fronts: Array = [] ## the shop fronts of the town, see CityBuilder.shop_fronts()
var _spares: Array = [] ## people made ready while the town went up, as [look, families], for whoever comes first
var _refresh := 0.0
var _rng := RandomNumberGenerator.new()
var _neighbor_looks: Array[Dictionary] = []


func _ready() -> void:
	add_child(_layer)
	var sun := Toon.add_daylight(self)
	var sun_dir := Toon.sun_direction(sun)
	for child in get_children():
		if child is WorldEnvironment:
			city.apply_sky(child.environment, sun_dir)
	_rng.seed = 1111
	for row in Cast.NEIGHBORS:
		var look := Cast.random_look(_rng)
		look.hair = row[2]
		look.top_color = row[3]
		look.merge(row[5], true)
		_neighbor_looks.append(look)
	var pairs := _standing()
	var fights: Array = []
	for i in CityLayout.RINGS.size():
		var families: Array[Dictionary] = [Cast.random_robot(_rng, Game.catalog), Cast.random_robot(_rng, Game.catalog)]
		fights.append(families)
		for one in families:
			pairs.append([HumanModel.DEFAULT_LOOK, one])
	# Some people are made ready while the town goes up, for the first view to be peopled when it is shown:
	# whoever comes later into a place the player is looking at has to wait until they look away.
	for i in SPARES:
		_spares.append(_invent(i % 6 == 2, "sit" if i % 6 < 2 else "lean"))
	pairs.append_array(_spares)
	var crew := WorkerThreadPool.add_group_task(func(i: int): _prepare(pairs[i]), pairs.size())
	add_child(city)
	city.surveyed = true
	city.rolling = true
	city.build()
	WorkerThreadPool.wait_for_group_task_completion(crew)
	add_child(player)
	add_child(companion)
	_layer.add_child(hud)
	_layer.add_child(_dialogue)
	_layer.add_child(_badge)
	Game.autosaved.connect(_badge.run)
	hud.setup(city.map_shapes())
	guide.setup(city.map_shapes(), city.limits)
	_populate()
	for i in mini(city.rings.size(), fights.size()):
		_start_sparring(city.rings[i], fights[i])
	var state: GameState = Game.session.state
	add_child(gears)
	gears.setup(state.gears)
	gears.picked.connect(_on_gear)
	for finds: StreetFinds in [posters, scraps, clocks]:
		add_child(finds)
	posters.setup(state.posters)
	scraps.setup(state.scraps, city.lift)
	clocks.setup(state.clocks, city.lift)
	add_child(pastimes)
	pastimes.setup(self)
	_place_stops()
	_veil.color = Color("16202e")
	_veil.modulate.a = 0.0
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_veil)
	player.place(city.point("spawn"))
	if state.has_position:
		player.place(Transform3D(Basis.IDENTITY, Vector3(state.position[0], state.position[1], state.position[2])))
	companion.room = _room
	companion.kit = city.touches
	companion.lift = city.lift
	player.lift = city.lift
	companion.setup(player)
	companion.snap()
	pigeons.setup(city, player, companion, _room)
	add_child(pigeons)
	ambience.setup(city)
	add_child(ambience)
	var minded: Array[Node3D] = [player] # the karakuri at their heels is never pushed, and would block half the pavement
	Traffic.heed(minded)
	Sweeper.send_out(self, city, [player, companion], Callable())
	Game.notice.connect(func(text: String): hud.toast(text))
	resume()


## Called when entering and when coming back from a battle.
func resume() -> void:
	player.activate_camera()
	companion.refresh()
	_set_busy(false)
	Audio.music("city")
	Game.changed.emit()


func remember_position() -> void:
	var at := player.global_position
	Game.session.state.position = [at.x, at.y, at.z]
	Game.session.state.has_position = true


func say(lines: Array) -> void:
	_set_busy(true)
	_dialogue.play(lines)
	await _dialogue.finished
	_set_busy(false)


func _populate() -> void:
	for id in Cast.HOSTS:
		var host: Dictionary = Cast.HOSTS[id]
		# The keeper of a shop with an open front stands inside it, behind the counter.
		var look := Cast.look_for(host, Game.catalog)
		if id == "luna" and Game.session.chronicle.lantern():
			look = look.merged({"hold": "lantern"}, true)
		var npc := _stand(id + "_counter" if city.has_point(id + "_counter") else id, host.name, look)
		if host.has("robot"):
			npc.bring(_whole(host.robot), Color(Cast.KNOT_HEARTS[Game.session.chronicle.choice()]))
		_hosts[id] = npc
	_freshen_hosts()
	for rival in Game.catalog.street_rivals():
		var data: Dictionary = Game.catalog.rivals[rival]
		var owner_npc := _stand(QuestLog.spot_of(rival), data.name, data.look.merged({"watch": true}, true))
		owner_npc.rival_id = rival
		owner_npc.bring(data.bots[0].families, Color(Game.catalog.kokoros[data.bots[0].kokoro].color))
	for i in Cast.NEIGHBORS.size():
		var row: Array = Cast.NEIGHBORS[i]
		var neighbor := _stand(row[0], row[1], _neighbor_looks[i])
		neighbor.lines = row[4]
		if row[0] == Cast.KITE_FLYER:
			Kite.new().fly(neighbor, Cast.KITE_WIND)
	_fill_streets()


## A robot of one family from head to feet.
static func _whole(family: String) -> Dictionary:
	var families := {}
	for slot in Catalog.SLOTS:
		families[slot] = family
	return families


## What the hosts say follows what was decided about Knot.
func _freshen_hosts() -> void:
	for id: String in _hosts:
		_hosts[id].lines = Cast.lines_of(Cast.HOSTS[id], Game.session.chronicle.choice())


## True when somebody of that girth can stand at `at`: the town leaves room and nobody else stands there.
func _room(at: Vector3, girth: float, who: Node = null, people := true) -> bool:
	if not city.clear(at, girth) or Sweeper.stands_at(at, girth):
		return false
	if not people:
		return true
	var apart := girth + (0.46 if who is Npc else 0.3) # the arms of a karakuri that stays there reach past its body
	for child in get_children():
		if child == who or not (child is Npc or child == player or child == companion):
			continue
		var bodies: Array[Node3D] = [child]
		if child is Npc and child.partner:
			bodies.append(child.partner)
		for body in bodies:
			var to := body.global_position - at
			if absf(to.y) < 1.8 and Vector2(to.x, to.z).length() < apart and body != who:
				return false
	return true


## The street fills up while the player already walks: groups and onlookers first, then pedestrians.
func _fill_streets() -> void:
	# The town's walls are felt from the second physics frame on: whoever came before takes their place again.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	for person in _people:
		person.settle()
	if not _room(companion.global_position, 0.3, companion):
		companion.snap()
	# First whoever is in the first view, while the town is not shown yet; then everybody else, as the game goes on.
	var came := {} ## the rings, seats and meeting spots that had their turn
	_sort_company()
	for first: bool in [true, false]:
		for ring: Vector3 in city.rings:
			if not came.has(ring) and (not first or _in_view(ring, 58.0, 11.0)):
				came[ring] = true
				await _gather_around(ring)
		if not first:
			await _start_rides()
		for seat in city.seats:
			if came.has(seat) or (first and not (_in_view(seat.at.origin, 48.0, 1.6) and _fits(false, seat.pose))):
				continue
			came[seat] = true
			# Few on the steps by the stadium, which has a crowd of its own, and more along the streets.
			if _rng.randf() < (0.3 if seat.at.origin.x > 78.0 else 0.55):
				await _extra(seat.at, seat.pose, false)
		for spot in city.meetings:
			if came.has(spot) or (first and not (_in_view(spot, 48.0, 2.4) and _fits(true, "idle") and _fits(false, "idle"))):
				continue
			came[spot] = true
			var size := 2 + _rng.randi() % 2
			var from := _rng.randf() * TAU
			# Turned until everyone has room: a post or a planter may stand a step from the spot.
			for turn in 8:
				var fits := true
				for i in size:
					fits = fits and _room(spot + Vector3(cos(from + TAU * i / size), 0, sin(from + TAU * i / size)) * 0.72, 0.32)
				if fits:
					break
				from += TAU / 8.0 / size
			var group: Array[Npc] = []
			for i in size:
				var out := Vector3(cos(from + TAU * i / size), 0, sin(from + TAU * i / size))
				if _room(spot + out * 0.72, 0.32):
					var one := await _extra(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), spot + out * 0.72), "talk" if i == 0 else "idle", i == 1)
					if one:
						group.append(one)
			if group.size() > 1:
				group[0].chat = group[1]
		if first:
			for row in Cast.COMPANY.size():
				var one: Array = Cast.COMPANY[row]
				if _walk_on.has(row) or not (_in_view(one[0], 48.0, 1.6) and _fits(one[4], one[2])):
					continue
				came[row] = true
				var pair := _company(one, _spare(one[4], one[2]))
				_prepare(pair) # a moment at most: all but what the row asks for is made already
				var person := await _arrive(pair)
				if person == null:
					return
				_take_place(person, one)
			# A frame for each of them to take their place, and the town is shown.
			await get_tree().process_frame
			await get_tree().process_frame
			peopled = true
	var routes := city.routes()
	var crowd: Array = []
	var rows: Array[int] = [] ## for each of the crowd: their row of Cast.COMPANY, -1 for a stroller, -2 for the lane
	for i in WALKERS + _walk_on.size() if not routes.is_empty() else 0:
		crowd.append(_invent(i % 2 == 0))
		rows.append(-1)
	var strollers := crowd.size()
	for row in Cast.COMPANY.size():
		if not came.has(row) and not _walk_on.has(row):
			crowd.append(_company(Cast.COMPANY[row]))
			rows.append(row)
	for i in 2:
		crowd.append(_invent(false))
		rows.append(-2)
	await _prepare_crowd(crowd)
	var set_out := {} ## corners of the walks where a stroller began
	for i in crowd.size():
		var route := PackedVector3Array()
		var start := 0.0 # evenly along the route, or two of them would walk as one
		if rows[i] == -1:
			route = routes[i % routes.size()]
			start = float(i / routes.size()) / ceilf(float(strollers) / routes.size())
		elif rows[i] == -2:
			route = Cast.LANE_WALK
			start = (crowd.size() - 1 - i) / 2.0
		var from := int(start * route.size())
		# A stroller sets out from a corner nobody is looking at, or would stand there unseen until they look away;
		# and not from the corner another one took, or the two would walk as one.
		for further in route.size():
			var corner := [rows[i], i % maxi(routes.size(), 1), (from + further) % route.size()]
			if not set_out.has(corner) and not _watched(route[corner[2]], 48.0, 1.6):
				set_out[corner] = true
				from += further
				break
		var person := await _arrive(crowd[i], route, from)
		if person == null:
			return
		if rows[i] >= 0:
			_take_place(person, Cast.COMPANY[rows[i]])
		else:
			person.browse = _browse
			person.arrive()
	await _start_customers()
	await _start_deliveries()
	# Now that everybody has come, each karakuri takes its place again: the side it chose may have filled since.
	for child in get_children():
		if child is Npc and child.partner and child.stays():
			if child.visible and _watched(child.global_position, child.sight, 3.2):
				child.when_unseen(_find_side.bind(child))
			else:
				_find_side(child)
	street_full = true


## Who of the street company stands alone, and who of those has no business standing: with no call to make, no
## karakuri at their side and nothing in their hands, every other one walks the town instead.
func _sort_company() -> void:
	var idle := 0
	for row in Cast.COMPANY.size():
		var one: Array = Cast.COMPANY[row]
		var alone := true
		for other: Array in Cast.COMPANY:
			alone = alone and (other == one or other[0].distance_to(one[0]) > 1.7)
		if not alone:
			continue
		_alone[row] = true
		if one[2] == "idle" and not one[4] and one[3] not in ["phone", "cup"] and one[0].y < 0.1:
			idle += 1
			if idle % 2 == 0:
				_walk_on[row] = true


## Somebody at the counter of most of the shops away from the plaza, in talk with whoever keeps it.
func _start_customers() -> void:
	for id: String in Cast.TRADES:
		if _rng.randf() > 0.75:
			continue
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		for turn in 2:
			var spot: Transform3D = city.point(id) * Transform3D(Basis(Vector3.UP, PI - side * 0.35), Vector3(side * 1.7, 0.0, 0.55))
			if _room(spot.origin, 0.34):
				var customer := await _extra(spot, "idle", _rng.randf() < 0.4)
				if customer:
					customer.chat = _hosts[id]
					customer.sight = _hosts[id].sight # or the keeper would go on talking to nobody
				break
			side = -side


## Somebody for a row of Cast.COMPANY, as [look, families]: new, or `from` one who was made ready already.
func _company(one: Array, from: Array = []) -> Array:
	var pair := _invent(one[4], one[2], one[3]) if from.is_empty() else from
	if one[3] != "" and one[2] not in HumanModel.SEATS:
		pair[0].hold = one[3]
	if one.size() > 5:
		pair[0].merge(one[5], true)
	return pair


func _take_place(person: Npc, one: Array) -> void:
	person.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(one[1])), one[0])
	person.model.play(one[2])
	person.settle()
	# Nobody waves at an empty street: they greet whoever comes by.
	if one[2] == "wave":
		person.model.play("idle")
		person.greets = true
	# Whoever stands alone has a reason to: a call, a word for their karakuri, or somebody they wait for.
	var row := Cast.COMPANY.find(one)
	if _alone.has(row) and one[2] in ["idle", "talk"]:
		if one[3] == "phone" or one[4]:
			person.chat = person
		elif one[2] == "idle":
			person.looks_about = true
	# Two who stand face to face are talking, and take turns at it.
	for at: Vector3 in _placed:
		var other: Npc = _placed[at]
		if at.distance_to(one[0]) < 1.7 and other.chat == null and not _placed.values().any(func(p: Npc) -> bool: return p.chat == other):
			person.chat = other
			break
	_placed[one[0]] = person
	person.arrive()


## Somebody made ready while the town went up, who fits the pose; nothing once they have all come.
func _spare(with_robot: bool, pose: String) -> Array:
	for pair: Array in _spares:
		if pair[1].is_empty() != with_robot and pair[0].get("seated", false) == (pose in HumanModel.SEATS):
			_spares.erase(pair)
			return pair
	return []


## True while one of them is left for such a pose.
func _fits(with_robot: bool, pose: String) -> bool:
	for pair: Array in _spares:
		if pair[1].is_empty() != with_robot and pair[0].get("seated", false) == (pose in HumanModel.SEATS):
			return true
	return false


## A free side for the karakuri of somebody who stays.
func _find_side(person: Npc) -> void:
	person.settle()
	# Only passers-by step aside for it: whoever has a name is looked for where they are known to stand.
	if not person.partner.visible and person.npc_name == "" and person.rival_id == "":
		_make_room(person)


## True when the player would notice somebody appear or move at once at `at`: it is on the screen or just outside,
## no farther than `reach`, or next to them. `around` is the room, in meters, that the change takes up.
func _watched(at: Vector3, reach: float, around: float) -> bool:
	return peopled and _in_view(at, reach, around) # nothing is watched before the town is shown


func _in_view(at: Vector3, reach: float, around: float) -> bool:
	for body: Node3D in [player, companion]:
		if body.global_position.distance_to(at) < around:
			return true
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(at) > reach + around:
		return false
	var place := camera.global_transform.affine_inverse() * (at + Vector3.UP)
	if place.z > around:
		return false
	# A margin of 15% of the screen on each side.
	var half := tan(deg_to_rad(camera.fov) * 0.5) * maxf(-place.z, 0.0) * 1.3 + around
	var size := get_viewport().get_visible_rect().size
	return absf(place.y) < half and absf(place.x) < (half - around) * size.x / size.y + around


## The people who watch the two robots training.
func _gather_around(ring: Vector3) -> void:
	for i in 16:
		var a := TAU * (i + 0.5) / 16
		# The north and south sides of the ring stay open for whoever duels, and the circle has gaps.
		if absf(cos(a)) < 0.4 or i % 5 == 0:
			continue
		var out := Vector3(cos(a), 0, sin(a))
		var at := ring + out * _rng.randf_range(9.7, 10.4)
		var person := await _extra(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at), "idle", i % 4 == 0)
		if person:
			if not _watchers.has(ring):
				_watchers[ring] = []
			_watchers[ring].append(person)


func _start_rides() -> void:
	for i in RIDES.size() * 2:
		await _set_riding(_around(RIDES[i % RIDES.size()]), false, _rng.randf() * 180.0)


## Cargo trikes: two go round a block, two cross the town and back over the canal.
func _start_deliveries() -> void:
	for block in ROUNDS:
		await _set_riding(_around(RIDES[block]), true, _rng.randf() * 180.0)
	var plan := CityLayout.new()
	for road in SHUTTLES:
		var there := PackedVector3Array()
		var back := PackedVector3Array()
		var x := road.x
		while x <= road.y:
			# Few corners on the flat, close together where the bridge rises. A deck leans with the canal: each lane
			# meets it at a place of its own, and is read where it runs.
			var arched := false
			for lane: float in [road.z + LANE, road.z - LANE]:
				arched = arched or plan.ground_y(Vector2(x - 3.0, lane)) + plan.ground_y(Vector2(x, lane)) + plan.ground_y(Vector2(x + 3.0, lane)) > 0.0
			if arched or x == road.x or x == road.y:
				for lane: float in [road.z + LANE, road.z - LANE]:
					# Wheels roll on the road; the deck of a bridge is drawn a finger over the ramp that carries them.
					var y := plan.ground_y(Vector2(x, lane))
					y += 0.02 if y > 0.0 else 0.0
					(there if lane > road.z else back).append(Vector3(x, y, lane))
			x += 2.0
		back.reverse()
		there.append_array(back)
		await _set_riding(there, true, _rng.randf() * 180.0)


## The four corners of a block, a lane's width inside it.
func _around(rect: Rect2) -> PackedVector3Array:
	var block := rect.grow(-LANE)
	var a := block.position
	var b := block.end
	return PackedVector3Array([Vector3(a.x, 0, a.y), Vector3(b.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(a.x, 0, b.y)])


func _set_riding(loop: PackedVector3Array, cargo: bool, meters: float) -> void:
	var look := Cast.random_look(_rng)
	look.hold = "none" # both hands on the bar
	var paint := Color(PAINTS[_rng.randi() % PAINTS.size()])
	await _aside(Cyclist.prepare.bind(look, paint, cargo))
	if not is_inside_tree():
		return
	var rider := Cyclist.new()
	rider.lift = city.lift
	add_child(rider)
	rider.setup(look, loop, paint, cargo)
	# Somewhere along the way where nobody sees them come out of nowhere.
	for further in 40:
		rider.start_at(meters + further * 7.0)
		if not _watched(rider.global_position, 80.0, 2.0):
			break


func _extra(at: Transform3D, pose: String, with_robot: bool) -> Npc:
	var pair := _spare(with_robot, pose)
	if pair.is_empty():
		pair = _invent(with_robot, pose)
		await _aside(_prepare.bind(pair))
	var person := await _arrive(pair)
	if person == null:
		return null
	if pose not in Npc.RESTING:
		at.origin.y = 0.0 if at.origin.y < 0.06 else at.origin.y # on the floor: what is drawn over it is Npc.lift's business
	person.global_transform = at
	person.model.play(pose)
	person.settle()
	if person.partner and not person.partner.visible:
		_make_room(person)
	person.arrive()
	return person


## Somebody whose karakuri finds no room on any side takes a step or two to where it does.
func _make_room(person: Npc) -> void:
	var home := person.global_position
	for reach: float in [0.6, 1.2, 1.8]:
		for turn in 8:
			var at := home + Vector3(reach, 0, 0).rotated(Vector3.UP, turn * TAU / 8.0)
			if not city.on_walk(at) and _room(at, 0.3, person):
				person.global_position = at
				person.settle()
				if person.partner.visible:
					return
	person.global_position = home
	person.settle()


## Somebody new for the street, as [look, families of their karakuri]. `holds` "" leaves it to chance.
func _invent(with_robot: bool, pose := "", holds := "") -> Array:
	var look := Cast.random_look(_rng)
	if with_robot:
		look.watch = true
	if (pose in HumanModel.SEATS or pose == "lean") and look.get("accessory", "") in ["backpack", "satchel"]:
		look.accessory = "none" # no room for it against a backrest or a wall
	if pose in HumanModel.SEATS:
		look.seated = true
		look.hold = "none"
	elif holds != "":
		look.hold = holds
	return [look, Cast.random_robot(_rng, Game.catalog) if with_robot else {}]


## Somebody whose meshes are ready, out of sight until they are given a place and arrive(). Null once the scene is gone.
func _arrive(pair: Array, route := PackedVector3Array(), start := 0) -> Npc:
	if not is_inside_tree():
		return null
	var person := Npc.new()
	add_child(person)
	person.lift = city.lift
	person.setup("", pair[0])
	person.room = _room
	person.in_the_way = city.on_walk
	person.watched = _watched
	person.sight = 48.0
	if not route.is_empty():
		person.stroll(route, start)
	if not pair[1].is_empty():
		person.bring(pair[1], _any_tint())
	person.stand_by()
	if peopled: # one a frame while the game goes on; all at once before the town is shown
		await Engine.get_main_loop().process_frame
	await _on_stage()
	return person if is_inside_tree() else null


func _start_sparring(ring: Vector3, families: Array[Dictionary]) -> void:
	var match_ := Sparring.new()
	add_child(match_)
	match_.position = Vector3(ring.x, CityLayout.RING_FLOOR.y, ring.z)
	match_.setup(families, [_any_tint(), _any_tint()])
	match_.landed.connect(_ring_answers.bind(ring))
	match_.rested.connect(_ring_rests.bind(ring))


## Whoever watches a ring answers to what happens in it: a few cheer a blow that lands, most of them the one that
## ends a bout, and nobody cheers at two karakuri catching their breath.
func _ring_answers(strong: bool, ring: Vector3) -> void:
	for person: Npc in _watchers.get(ring, []):
		if randf() < (0.6 if strong else 0.1):
			person.gesture("cheer", randf_range(1.6, 2.6), randf() * 0.5)


func _ring_rests(ring: Vector3) -> void:
	for person: Npc in _watchers.get(ring, []):
		if randf() < 0.3:
			person.gesture("talk", randf_range(3.0, 6.0), randf() * 2.5)


## Which way there is a shop front to look at from `at`, or nothing: for strollers, who stop at one now and then.
func _browse(at: Vector3) -> Vector3:
	if _fronts.is_empty():
		_fronts = city.shop_fronts()
	for front: Array in _fronts:
		var from: Vector3 = at - front[0]
		var out: float = from.dot(front[1])
		if out > 1.2 and out < 4.6 and absf(from.dot(front[1].cross(Vector3.UP))) < front[2] - 0.8 and absf(at.y) < 0.2:
			return -front[1]
	return Vector3.ZERO


func _any_tint() -> Color:
	var kokoros: Array = Game.catalog.kokoros.values()
	return Color(kokoros[_rng.randi() % kokoros.size()].color)


## Runs slow work on another thread while the game goes on.
func _aside(work: Callable) -> void:
	var task := WorkerThreadPool.add_task(work)
	while not WorkerThreadPool.is_task_completed(task):
		await Engine.get_main_loop().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	await _on_stage()


## A duel takes the city off the stage. Whoever was still on the way waits until it is back and its walls are felt
## again, or the street would be left half empty, and asked for room where nothing can answer.
func _on_stage() -> void:
	if is_inside_tree():
		return
	while not is_inside_tree():
		await Engine.get_main_loop().process_frame
	await Engine.get_main_loop().physics_frame
	await Engine.get_main_loop().physics_frame
	await _on_stage()


## The same for many people at once, on a few threads so the game keeps the rest.
func _prepare_crowd(pairs: Array) -> void:
	var crew := WorkerThreadPool.add_group_task(_prepare_one.bind(pairs), pairs.size(), 3)
	while not WorkerThreadPool.is_group_task_completed(crew):
		await Engine.get_main_loop().process_frame
	WorkerThreadPool.wait_for_group_task_completion(crew)
	await _on_stage()


static func _prepare_one(i: int, pairs: Array) -> void:
	_prepare(pairs[i])


static func _prepare(pair: Array) -> void:
	HumanModel.prepare(pair[0])
	if not pair[1].is_empty():
		KarakuriModel.prepare(pair[1])


## Everyone who stands somewhere, as [look, families], to build their meshes while the city goes up.
func _standing() -> Array:
	var pairs: Array = [[Game.session.state.look.merged({"watch": true}, true), {}]]
	for id in Cast.HOSTS:
		pairs.append([Cast.look_for(Cast.HOSTS[id], Game.catalog), {}])
	for rival in Game.catalog.street_rivals():
		var data: Dictionary = Game.catalog.rivals[rival]
		pairs.append([data.look.merged({"watch": true}, true), data.bots[0].families])
	for look in _neighbor_looks:
		pairs.append([look, {}])
	return pairs


func _stand(point: String, display_name: String, look: Dictionary) -> Npc:
	var npc := Npc.new()
	add_child(npc)
	npc.global_transform = city.point(point)
	npc.lift = city.lift
	npc.setup(display_name, look)
	npc.room = _room
	npc.in_the_way = city.on_walk
	npc.watched = _watched
	_people.append(npc)
	return npc


func _process(delta: float) -> void:
	if _busy:
		return
	Game.session.state.play_seconds += delta
	hud.update_player(player.global_position, player.yaw)
	gears.update(delta, player.global_position + Vector3.UP * 0.9)
	if Game.session.quests.tick(delta):
		Audio.play("miss")
		hud.toast(tr("Time's up. Go back for the parcel."))
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.15
		_update_guides()
		pastimes.update()
	if Input.is_action_just_pressed("interact"):
		_interact()
	elif Input.is_action_just_pressed("pause"):
		_open_pause()
	elif Input.is_action_just_pressed("journal"):
		_open(JournalScreen.new())
	elif Input.is_action_just_pressed("map"):
		_open_map()
	elif Input.is_action_just_pressed("workshop"):
		_open(WorkshopScreen.new())
	elif Input.is_action_just_pressed("camera"):
		pastimes.photograph()


func _update_guides() -> void:
	var quests: QuestLog = Game.session.quests
	var markers: Array[Dictionary] = []
	for id in Cast.SHOPS:
		markers.append({"position": city.point(id).origin, "kind": Cast.trade(id)})
	for id in quests.active():
		markers.append({"position": city.point(quests.place(id)).origin, "kind": "main" if Game.catalog.quests[id].main else "side"})
	var goal: String = Game.session.state.goal
	if goal != "":
		if player.global_position.distance_to(city.point(goal).origin) < REACH + 2.0:
			hud.toast(tr("You have arrived: %s") % tr(JournalScreen.PLACES[goal]))
			Game.session.head_for("")
			goal = ""
		else:
			markers.append({"position": city.point(goal).origin, "kind": "goal"})
	hud.set_markers(markers)
	var tracked: String = Game.session.state.tracked
	if goal != "":
		hud.set_objective(tr("Destination"), tr(JournalScreen.PLACES[goal]), player.global_position.distance_to(city.point(goal).origin))
	elif quests.is_active(tracked):
		var step := quests.step(tracked)
		var text := tr(step.objective)
		if not quests.level_met(tracked):
			text = tr("Reach artisan level %d: look for street duels") % step.min_level
		elif quests.delivery.get("id", "") == tracked:
			text = "%s: %d s" % [text, ceili(quests.delivery.left)]
		elif step.kind == "deliver":
			text = tr(step.pickup)
		elif step.kind in ["find", "beat"] and not quests.ready(tracked):
			var count := quests.progress(tracked)
			text = "%s (%d/%d)" % [text, count[0], count[1]]
		hud.set_objective(tr(Game.catalog.quests[tracked].name), text, player.global_position.distance_to(city.point(quests.place(tracked)).origin))
	else:
		hud.set_objective("Shiokaze", tr("Explore the city at your own pace"), 0.0)
	var target := _nearest()
	hud.set_prompt(target.get("prompt", ""), _story_of(target.get("point", "")))
	_update_route(goal if goal != "" else quests.place(tracked) if quests.is_active(tracked) else "")
	_update_pointers(target)


## "main", "side" or "" for the most important story waiting at a point.
func _story_of(point: String) -> String:
	var waiting: Array = Game.session.quests.at_point(point) if point != "" else []
	return "" if waiting.is_empty() else "main" if Game.catalog.quests[waiting[0]].main else "side"


## Looks for the way again only after some steps or when the destination changes.
func _update_route(point: String) -> void:
	if point == "":
		_route_to = Vector2.INF
		hud.set_route(PackedVector2Array())
		return
	var from := Vector2(player.global_position.x, player.global_position.z)
	var to := Vector2(city.point(point).origin.x, city.point(point).origin.z)
	if to == _route_to and from.distance_to(_route_from) < 3.0:
		return
	_route_from = from
	_route_to = to
	hud.set_route(guide.path(from, to))


## Signs over heads: stories from anywhere, everybody else only from close and in plain sight.
func _update_pointers(target: Dictionary) -> void:
	var quests: QuestLog = Game.session.quests
	var goal: String = Game.session.state.goal
	var signs: Array[Dictionary] = []
	var taken := {}
	for npc in _people:
		var point: Variant = _hosts.find_key(npc)
		if point != null and _story_of(point) != "":
			continue
		var head := npc.global_position + Vector3.UP * 1.95
		# Whoever shows their face has their sign: a lamp over a keeper's head hides the sign's place, not them.
		if player.global_position.distance_to(npc.global_position) < 12.0 and _in_sight(npc.global_position + Vector3.UP * 1.5):
			signs.append({"position": head, "kind": "duel" if npc.rival_id != "" else Cast.trade(point) if point in Cast.SHOPS else "talk", "chosen": target.get("npc") == npc})
	for finds: StreetFinds in [posters, scraps, clocks]:
		var number := finds.nearest(player.global_position, 11.0)
		if number >= 0 and _in_sight(finds.hand(number) + Vector3.UP * 0.9):
			signs.append({"position": finds.sign_place(number), "kind": "find", "chosen": target.get({posters: "poster", scraps: "scrap", clocks: "clock"}[finds], -1) == number})
	for id in quests.active():
		var point := quests.place(id)
		if taken.has(point):
			continue
		taken[point] = true
		var first: String = quests.at_point(point)[0]
		var followed: bool = goal == "" and Game.session.state.tracked in quests.at_point(point)
		if not followed and player.global_position.distance_to(city.point(point).origin) > 45.0:
			continue
		signs.append({"position": _sign_place(point), "kind": _story_of(point) if quests.level_met(first) else "locked", "tracked": followed, "chosen": target.get("point", "") == point})
	if goal != "" and not taken.has(goal):
		signs.append({"position": _sign_place(goal), "kind": "goal", "tracked": true})
	signs.append_array(pastimes.signs(target))
	hud.set_pointers(signs)


func _sign_place(point: String) -> Vector3:
	return _hosts[point].global_position + Vector3.UP * 1.95 if _hosts.has(point) else city.point(point).origin + Vector3.UP * 2.1


func _in_sight(head: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, head, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Closest thing to interact with: {point} for places and hosts, {npc} for street people.
func _nearest() -> Dictionary:
	var best := {}
	var distance := REACH
	for npc in _people:
		var away := player.global_position.distance_to(npc.global_position)
		if away < distance:
			distance = away
			var point: Variant = _hosts.find_key(npc)
			best = {"npc": npc, "prompt": tr("Talk to %s") % tr(npc.npc_name)}
			if npc.rival_id != "":
				best.prompt = tr("Challenge %s (level %d)") % [tr(npc.npc_name), _street_level(npc.rival_id)]
			if point != null:
				best.point = point
	for kind: Array in [[posters, "poster", "Take the old poster"], [scraps, "scrap", "Search the scrap crate"], [clocks, "clock", "Wind the clock"]]:
		var number: int = kind[0].nearest(player.global_position, minf(distance, TAKE))
		if number >= 0:
			distance = Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(kind[0].hand(number).x, kind[0].hand(number).z))
			best = {kind[1]: number, "prompt": tr(kind[2])}
	var pastime := pastimes.nearest(player.global_position, distance)
	if not pastime.is_empty():
		best = pastime
	if best.is_empty():
		for id in Game.session.quests.active():
			var point: String = Game.session.quests.place(id)
			# A duel owed to a street rival is asked for by talking to them, not by looking around.
			if not _hosts.has(point) and not point.begins_with("npc_") and player.global_position.distance_to(city.point(point).origin) < REACH + 1.5:
				return {"point": point, "prompt": tr("Investigate")}
		for id: String in _stops:
			if player.global_position.distance_to(_stops[id].global_position) < REACH:
				_remember_stop(id)
				return {"stop": id, "prompt": tr("Take the wind-up rickshaw")}
	return best


func _street_level(rival_id: String) -> int:
	return Game.session.rival_level(rival_id, Game.catalog.rivals[rival_id].bots[0])


func _interact() -> void:
	var target := _nearest()
	if target.is_empty():
		return
	Audio.play("accept")
	if target.has("npc"):
		target.npc.face(player.global_position)
	if target.has("pastime"):
		target.pastime.call()
	elif target.has("stop"):
		_ride(target.stop)
	elif target.has("poster"):
		_take_poster(target.poster)
	elif target.has("scrap"):
		_open_scrap(target.scrap)
	elif target.has("clock"):
		_wind(target.clock)
	elif target.has("point"):
		_visit(target.point, target.get("npc"))
	elif target.npc.rival_id != "":
		_offer_duel(target.npc)
	else:
		say([[target.npc.npc_name, target.npc.lines.pick_random()]])


func _visit(point: String, npc: Npc) -> void:
	var options: Array[String] = []
	var actions: Array[Callable] = []
	var kinds: Array[String] = []
	for id in Game.session.quests.at_point(point):
		kinds.append("main" if Game.catalog.quests[id].main else "side")
		options.append(tr(Game.catalog.quests[id].name))
		actions.append(_play_quest.bind(id))
	match Cast.trade(point):
		"workshop":
			# Grandma mends for free at home; a bench away from home is only a bench.
			if point == "workshop":
				options.append(tr("Ask for a patch-up"))
				actions.append(_grandma)
			options.append(tr("Use the workbench"))
			actions.append(func(): _open(WorkshopScreen.new()))
		"bazaar", "boutique":
			options.append(tr("Browse the goods"))
			actions.append(_open_shop.bind(point))
		"clinic":
			options.append(tr("Repair parts"))
			actions.append(func():
				var clinic := ClinicScreen.new()
				clinic.place = point
				_open(clinic))
	if point == "luna" and not Game.session.chronicle.hint().is_empty():
		options.append(tr("Noticed anything lately?"))
		actions.append(_ask_luna)
	if npc and not npc.lines.is_empty():
		options.append(tr("Chat"))
		actions.append(func(): say([[npc.npc_name, npc.lines.pick_random()]]))
	if actions.size() == 1:
		actions[0].call()
	elif actions.size() > 1:
		options.append(tr("Nothing, thanks"))
		_set_busy(true)
		var choice: int = await _dialogue.ask(tr("%s is listening.") % (tr(npc.npc_name) if npc else "Shiokaze"), options, kinds, npc.npc_name if npc else "")
		_set_busy(false)
		if choice >= 0 and choice < actions.size():
			actions[choice].call()


## One thing the player left half done, as Luna sees it. It is written in the Register, so she says it once.
func _ask_luna() -> void:
	await say([["Luna", Game.session.chronicle.take_hint().say]])
	remember_position()
	Game.autosave()


func _play_quest(id: String) -> void:
	var session: GameSession = Game.session
	var step := session.quests.step(id)
	if not session.quests.level_met(id):
		say([["", tr("You need artisan level %d to continue. Street duels and errands help.") % step.min_level]])
		return
	if step.kind == "battle":
		if not session.can_fight():
			say([["", "Your karakuri's torso is broken. Grandma Hisa patches it up for free at Three Chimes."]])
			return
		await say(session.quests.spoken(step.lines))
		if step.has("choice") and not _answered.has(id):
			_answered[id] = true
			await _answer(step.choice)
		battle_requested.emit(step.rival, id)
		return
	if step.kind in ["find", "beat"] and not session.quests.ready(id):
		say(step.waiting + _hint(step))
		return
	if step.kind == "deliver" and session.quests.delivery.get("id", "") != id:
		await say(step.hurry)
		session.quests.start_delivery(id)
		session.track_quest(id)
		Game.changed.emit()
		return
	await say(session.quests.spoken(step.lines))
	if step.has("choice") and (await _answer(step.choice)).get("stay", false):
		return # they want to think about it: asked again another time
	await complete_step(id)


const WINDS: Array[String] = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]


## Whoever asked for things that are lost in the town points at the closest one still there.
func _hint(step: Dictionary) -> Array:
	var kinds := {"gears": gears, "posters": posters, "scraps": scraps, "clocks": clocks}
	for kind: String in kinds:
		if not step.has(kind):
			continue
		var here := player.global_position
		var best := Vector3.INF
		for at: Vector3 in kinds[kind].left():
			if at.distance_to(here) < best.distance_to(here):
				best = at
		if best == Vector3.INF:
			return []
		var way := best - here
		var wind := posmod(roundi(atan2(way.x, -way.z) / (TAU / 8)), 8)
		return [[step.waiting[-1][0], tr("From here, I'd try to the %s, about %d steps away.") % [tr(WINDS[wind]), maxi(roundi(Vector2(way.x, way.z).length() / 5.0) * 5, 5)]]]
	return []


var _answered := {} ## questions asked before a duel: a rematch does not ask them again


## A question in the middle of a scene. Every answer gets its own reply and the story goes on either way, but for an
## option with `stay`. Returns the option taken. See GameSession.remember() for the ones that are not forgotten.
func _answer(choice: Dictionary) -> Dictionary:
	var options: Array[String] = []
	for option: Dictionary in choice.options:
		options.append(tr(option.say))
	_set_busy(true)
	var picked: int = await _dialogue.ask(tr(choice.prompt), options, [], choice.get("speaker", ""))
	_set_busy(false)
	var option: Dictionary = choice.options[clampi(picked, 0, options.size() - 1)]
	Game.session.remember(choice, option)
	if choice.get("note", "") == Chronicle.KNOT and option.has("key"):
		_freshen_hosts()
		var knot: KarakuriModel = _hosts.mooring.partner
		knot.build(_whole(Cast.HOSTS.mooring.robot), Color(Cast.KNOT_HEARTS[option.key]))
		knot.play("idle")
	await say(option.lines)
	return option


func _on_gear(number: int) -> void:
	var prize: Dictionary = Game.session.collect_gear(number)
	Audio.play("level_up" if prize.part != "" else "accept")
	hud.toast(tr("Loose gear %d of %d  +%d ryo") % [Game.session.state.gears.size(), GearHunt.SPOTS.size(), prize.ryo])
	_found(prize.part)


func _found(part: String) -> void:
	if part != "":
		hud.toast(tr("Prize for collecting them: %s") % tr(Game.catalog.parts[part].name))
	remember_position()
	Game.autosave()
	Game.changed.emit()


func _take_poster(number: int) -> void:
	var prize: Dictionary = Game.session.take_poster(number)
	posters.take(number)
	Audio.play("level_up" if prize.part != "" else "accept")
	hud.toast(tr("Old poster %d of %d  +%d ryo") % [Game.session.state.posters.size(), PosterHunt.SPOTS.size(), prize.ryo])
	await say([["", PosterHunt.NOTES[number]]])
	_found(prize.part)


func _open_scrap(number: int) -> void:
	var part: String = Game.session.open_scrap(number)
	scraps.take(number)
	Audio.play("equip")
	hud.toast(tr("Scrap crate %d of %d") % [Game.session.state.scraps.size(), ScrapHunt.SPOTS.size()])
	hud.toast(tr("You found: %s") % tr(Game.catalog.parts[part].name))
	var first: bool = Game.catalog.parts[part].has("growth") and Game.session.state.parts.filter(func(item: Dictionary) -> bool: return Game.catalog.parts[item.id].has("growth")).size() == 1
	_found("")
	if first:
		await say([["", "It is dented, patched and cheap. But the joints give more with every turn of the screwdriver: tuned at a workbench, a Stray part grows faster than any other."]])


## The clock runs once its key has caught three times. Whoever gives up finds it as it was.
func _wind(number: int) -> void:
	var dial := WindDial.new()
	dial.turned.connect(func(good: bool) -> void:
		if good:
			clocks.turn_key(number))
	_screen = dial
	_set_busy(true)
	_layer.add_child(dial)
	var wound: bool = await dial.closed
	dial.queue_free()
	_screen = null
	_set_busy(false)
	if not wound:
		return
	var prize: Dictionary = Game.session.wind_clock(number)
	clocks.start(number)
	Audio.play("level_up")
	hud.toast(tr("Clock wound %d of %d  +%d ryo  +%d xp") % [Game.session.state.clocks.size(), StreetClocks.SPOTS.size(), prize.ryo, prize.xp])
	if prize.levels > 0:
		hud.toast(tr("You are now a level %d artisan") % Game.session.state.trainer.level)
		hud.toast(Prizes.arrivals_text(prize.arrivals))
	var entry: Dictionary = Game.session.chronicle.entry(number)
	if not entry.is_empty():
		await say([["The 11:11 Register", entry.page]])
	_found("")


## A sign beside each landmark, on the first side with room for it.
func _place_stops() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = SphereShape3D.new()
	room.shape.radius = 0.6
	room.collision_mask = 1
	for id: String in RickshawStop.STOPS:
		var spot := city.point(id)
		for side: Vector3 in [Vector3(4.2, 0, 0.5), Vector3(-4.2, 0, 0.5), Vector3(3.4, 0, -3), Vector3(-3.4, 0, -3), Vector3(5.5, 0, 2)]:
			var at := spot * side
			room.transform.origin = at + Vector3.UP * 1.0
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at + Vector3.DOWN * 0.6, 1))
			if ground and absf(ground.position.y - spot.origin.y) < 0.25 and space.intersect_shape(room, 1).is_empty():
				var stop := RickshawStop.new()
				add_child(stop)
				stop.global_transform = Transform3D(spot.basis, ground.position)
				_stops[id] = stop
				break


func _remember_stop(id: String) -> void:
	if id not in Game.session.state.stops:
		Game.session.state.stops.append(id)
		hud.toast(tr("New stop: %s") % tr(RickshawStop.STOPS[id]))


func _ride(from: String) -> void:
	var known: Array = RickshawStop.STOPS.keys().filter(func(id): return id != from and id in Game.session.state.stops and _stops.has(id))
	if known.is_empty():
		say([["", "The rickshaw only goes to stops you already know. Find another one in the city."]])
		return
	if not Game.session.quests.delivery.is_empty():
		say([["", "The rickshaw won't take you with a delivery: it would go cold on the way."]])
		return
	var options: Array[String] = []
	for id: String in known:
		options.append(tr(RickshawStop.STOPS[id]))
	options.append(tr("Nothing, thanks"))
	_set_busy(true)
	var choice: int = await _dialogue.ask(tr("Where to?"), options)
	if choice >= 0 and choice < known.size():
		await _travel(known[choice])
	_set_busy(false)


func _travel(stop: String) -> void:
	await create_tween().tween_property(_veil, "modulate:a", 1.0, 0.25).finished
	var goal: Node3D = _stops[stop]
	player.place(goal.global_transform.translated_local(Vector3(1.5, 0.05, -1.2)))
	companion.snap()
	await get_tree().create_timer(0.25).timeout
	create_tween().tween_property(_veil, "modulate:a", 0.0, 0.35)


func complete_step(id: String) -> void:
	var quest: Dictionary = Game.catalog.quests[id]
	var result: Dictionary = Game.session.advance_quest(id)
	var prizes: bool = result.finished and not Prizes.names(Game.catalog, result.gains).is_empty()
	if result.finished:
		Audio.play("level_up")
	if result.finished and not prizes:
		hud.toast(tr("Chapter complete: %s  +%d ryo  +%d xp") % [tr(quest.name), result.gains.ryo, result.gains.xp])
		if result.gains.levels > 0:
			hud.toast(tr("You are now a level %d artisan") % Game.session.state.trainer.level)
		hud.toast(Prizes.arrivals_text(result.gains.arrivals))
	remember_position()
	Game.autosave()
	Game.changed.emit()
	if prizes:
		var screen := PrizeScreen.new()
		_open(screen)
		screen.open(quest, result.gains)
		await screen.closed
	if result.finished and quest.has("page"):
		# What Aya wrote about the people of this story. It stays in the journal with the finished chapter.
		var lines := [["", "A page of Aya's notebook makes sense now."]]
		for piece in pieces(tr(quest.page)):
			lines.append(["Aya's notebook", piece])
		await say(lines)


## A long text cut at its sentence ends, so that every piece fits the dialogue box.
static func pieces(text: String, limit := 125) -> Array[String]:
	var list: Array[String] = []
	var piece := ""
	for sentence in text.replace(". ", ".\n").replace("? ", "?\n").replace("! ", "!\n").split("\n"):
		if piece != "" and piece.length() + sentence.length() + 1 > limit:
			list.append(piece)
			piece = ""
		piece += (" " if piece != "" else "") + sentence
	list.append(piece)
	return list


func _offer_duel(npc: Npc) -> void:
	if not Game.session.can_fight():
		say([[npc.npc_name, "The way it is, your karakuri would fall apart if I sneezed. Stop by Three Chimes."]])
		return
	_set_busy(true)
	var dare := "«%s»" % tr(Game.session.greeting(npc.rival_id))
	var challenge: Dictionary = Game.session.challenge_for(npc.rival_id)
	if not challenge.is_empty():
		dare += "\n" + tr("Challenge: %s") % BattleUi.challenge_text(challenge)
	var choice: int = await _dialogue.ask(dare, [tr("You're on!"), tr("Not now")] as Array[String], [], npc.npc_name)
	_set_busy(false)
	if choice == 0:
		battle_requested.emit(npc.rival_id, "")


func _grandma() -> void:
	var helped: bool = Game.session.grandma_repair()
	companion.refresh()
	Game.changed.emit()
	if helped:
		Audio.play("repair")
	say([["Grandma Hisa", "There, patched up halfway. The rest is Doctor Mori's job." if helped else "Nothing needs patching. Go on, the day's getting cold."]])


func _open_shop(place: String) -> void:
	var shop := ShopScreen.new()
	shop.place = place
	_open(shop)
	shop.open(Cast.trade(place))


func _open_map() -> void:
	var screen := MapScreen.new()
	screen.shapes = city.map_shapes()
	screen.guide = guide
	screen.player = Vector2(player.global_position.x, player.global_position.z)
	screen.yaw = player.yaw
	for id: String in JournalScreen.PLACES:
		screen.points[id] = city.point(id).origin
	for id: String in Game.session.quests.active():
		# A duel owed waits where that rival stands, which is not one of the named places.
		var place: String = Game.session.quests.place(id)
		screen.points[place] = city.point(place).origin
	for id: String in _stops:
		screen.stops[id] = _stops[id].global_position
	screen.travel.connect(func(stop: String):
		await screen.closed
		_set_busy(true)
		await _travel(stop)
		_set_busy(false))
	_open(screen)


## After the first duel of a game: may it save by itself from now on?
func offer_autosave() -> void:
	var state: GameState = Game.session.state
	if state.autosave != GameState.Autosave.ASK:
		return
	var text := tr("Do you want the game to save automatically after every duel? You can change this in Pause, Options.")
	var other: Dictionary = Game.saves.summary("auto")
	if not other.is_empty() and other.name != state.trainer.name:
		text += " " + tr("It replaces the automatic save of %s, level %d.") % [other.name, other.level]
	_set_busy(true)
	var choice: int = await _dialogue.ask(text, [tr("Yes, save automatically"), tr("No, I will save myself")] as Array[String])
	_set_busy(false)
	state.autosave = GameState.Autosave.ON if choice == 0 else GameState.Autosave.OFF
	Game.autosave()


func _open_pause() -> void:
	remember_position()
	var pause := PauseScreen.new()
	_open(pause)
	pause.action.connect(_on_pause_action)


func _on_pause_action(id: String) -> void:
	match id:
		"quit":
			title_requested.emit()
		"loaded":
			reload_requested.emit()
		"desktop":
			get_tree().quit()


func _open(screen: Control) -> void:
	_screen = screen
	_set_busy(true)
	_layer.add_child(screen)
	screen.connect("closed", func():
		screen.queue_free()
		_screen = null
		player.refresh_look()
		companion.refresh()
		Game.changed.emit()
		_set_busy(false), CONNECT_ONE_SHOT)


func _set_busy(value: bool) -> void:
	_busy = value
	player.enabled = not value
	hud.visible = not value or _screen == null
	hud.set_talking(value)
	if value:
		hud.set_prompt("")
	# Check scripts replace the main loop: they must never take the mouse from whoever is using the computer.
	var scripted := Engine.get_main_loop().get_script() != null
	var free := value or scripted or DisplayServer.is_touchscreen_available()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED
	# The key that closed a menu must not also trigger something in the street.
	set_process(false)
	await get_tree().create_timer(0.12).timeout
	set_process(true)
