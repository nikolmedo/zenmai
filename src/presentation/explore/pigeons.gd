class_name Pigeons
extends Node3D
## The pigeons of the town. A flock stands on open ground until somebody comes too near: then all of it goes
## up, the nearest first, and comes down together somewhere else. Others stay in the air: they fly to places
## the player sees from the street, low between the houses, bank round to come by again, and now and then one
## of them comes down to a street or a pavement, alone, and goes back up after a while or when it is come upon.
## A flight is laid out before it is flown, over the skyline the town was surveyed for (`CitySkyline`), so
## nothing that stands is flown through. What the player has left behind is brought nearer only outside their
## view: a flock of the air comes in from beside it, one on the ground turns up to one side of where they look.
## Every bird is an instance in three meshes: standing, the body in flight, and wings.

const CRUISE := 9.0 ## meters a second
const STEEP := 1.6 ## meters up or down for each meter on, at most
const OVER := 1.3 ## what a flight keeps over whatever stands under it
const HALF := 1.0 ## half the width of the way that has to be free
const HIGHEST := 30.0
const ORBIT := 3.0 ## radius of the turn a flock makes when it finds no way on
const ROOM := 7.0 ## how far about the end of a flight in the air nothing may stand as high: room for that turn
const OUT := 20.0 ## how far straight on a flock climbs out of a street that has no such room
const CLIMB := 0.96 ## meters up for each meter on, as it does
const SIZE := 1.15
const SMALL: Array[int] = [4, 3, 5, 3, 2, 4, 3, 2, 3] ## the flocks on the ground, beside the eight of the plaza
const SKY: Array[int] = [5, 5, 4] ## and the flocks of the air
const AHEAD := 34.0 ## how far before the player's view those in the air keep to, so that they are in it
const WING_AT := Vector3(0.046, 0.028, -0.025) ## the right shoulder, in the frame of the flying body
const AWAY := Transform3D(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001), Vector3(0, -40, 0)) ## an instance not shown
const TINTS: Array[Color] = [Color.WHITE, Color(0.8, 0.82, 0.88), Color(0.98, 0.88, 0.8), Color(0.72, 0.74, 0.8), Color.WHITE, Color(0.86, 0.9, 0.96)]
const GRAY := Color("98a4b8")
const SLATE := Color("76829a")
const DARK := Color("4a5266")
const NECK := Color("4f8086")
const BEAK := Color("3c3a40")
const FOOT := Color("e58a72")
const PECK := 1
const TURN := 2
const WALK := 3

## A stretch of flight, laid out and checked: points a step apart, the first one `from` meters into the route.
class Leg:
	var pts := PackedVector3Array()
	var step := 1.0
	var from := 0.0
	var next: Leg
	var lands := false
	var round := Vector2.ZERO ## of a turn on the spot: the middle of its circle
	var turns := 0.0 ## and which way round it goes, 1 or -1; nothing for any other stretch
	var roomy := true ## there is room for such a turn where it ends; where there is none, the way on is up and out

	func end() -> float:
		return from + (pts.size() - 1) * step

	func at(dist: float) -> Vector3:
		var s := clampf((dist - from) / step, 0.0, pts.size() - 1.001)
		var i := int(s)
		return pts[i].lerp(pts[i + 1], s - i)

	## The level way it runs there, turning evenly from one step to the next.
	func way(dist: float) -> Vector3:
		var d := at(dist + 0.6) - at(dist - 0.6)
		if dist + 0.6 > end():
			d = pts[pts.size() - 1] - pts[pts.size() - 2]
		elif dist - 0.6 < from:
			d = pts[1] - pts[0]
		return Vector3(d.x, 0.0, d.z).normalized()

	func rise(dist: float) -> float:
		var i := clampi(int((dist - from) / step), 0, pts.size() - 2)
		return (pts[i + 1].y - pts[i].y) / step


class Flock:
	var birds: Array[Bird] = []
	var sky := false ## lives in the air
	var host: Flock ## the flock a bird that came down alone belongs to
	var join: Leg ## the stretch of the host's flight it is flying to the end of
	var spot := Vector3.ZERO ## where it stands
	var place := -1 ## which of the known places that is
	var home := -1 ## the place it likes best
	var homing := false ## this time it tries to go back there first
	var reach := 1.6
	var flying := false
	var last: Leg ## the newest stretch laid out
	var lead := 0.0 ## how far into the route its front is
	var pace := 0.0
	var due := 0.0 ## seconds until one of it comes down, or until the one that did goes back up
	var alarm := false ## come upon, and no way out laid yet
	var from := Vector3.ZERO ## where the scare came from
	var tries := 0
	var looked := 0.0
	var checked := 0.0 ## seconds until it is next asked whether the player has left it behind
	var out := false ## of the air, and not over the town yet: it comes in when a way in is found
	var seated := -99.0 ## when it was last put somewhere unseen, by the clock of the pigeons
	var unseen := 0.0 ## seconds since any of it was in the player's view
	var pause := 6.0 ## how many of those it takes before it comes by again


class Bird:
	var flock: Flock
	var at := Vector3.ZERO
	var yaw := 0.0
	var pitch := 0.0
	var roll := 0.0
	var heading := Vector3.ZERO ## the way its flock flies, as this bird has taken it up: it turns into a new one
	var flying := false
	var bound := false ## about to go up with its flock
	var leg: Leg
	var dist := 0.0
	var speed := 0.0
	var lag := 0.0 ## meters behind the front of its flock
	var side := 0.0
	var up := 0.0
	var own := Vector3.ZERO ## lag, side and up among its own flock, kept while it is down alone
	var began := -99.0 ## where in the route it took its place in the flight
	var off := Vector3.ZERO ## from the route to where it was then
	var slot := Vector3.ZERO ## where it stands, or will
	var beat := 0.0
	var wings := 0.0
	var tint := Color.WHITE
	var idle := 1.0
	var act := 0
	var act_time := 0.0
	var pecks := 0
	var goal := Vector3.ZERO
	var turn := 0.0
	var nod := 0.0
	var shown := -1 ## 0 standing, 1 flying, as it was last drawn
	var still := false ## standing, and drawn as it stands


var city: CityBuilder
var player: Player
var companion: Node3D
var room: Callable ## ExploreScene._room
var birds: Array[Bird] = []
var flocks: Array[Flock] = []
## For whoever checks them: flights begun and birds landed; of the flocks in the air, turns on the spot, climbs
## out of a street, banked turns, times one was brought round to come by again and birds of theirs fetched from
## far behind as it was; flocks on the ground moved nearer the player's way; and ways out that could not be laid.
var tally := {"up": 0, "down": 0, "orbits": 0, "outs": 0, "banks": 0, "brought": 0, "fetched": 0, "moved": 0, "unplanned": 0}

var _standing := MultiMesh.new()
var _bodies := MultiMesh.new()
var _wings := MultiMesh.new()
var _rng := RandomNumberGenerator.new()
var _spots: Array[Vector3] = []
var _taken := {}
var _scouted := 0
var _open := false ## the skyline is known
var _stood := Vector3.INF ## where the player was a frame ago
var _drift := Vector2.ZERO ## how the player moves over the ground, in meters a second, evened out
var settled := false ## every flock has its place
var clock := 0.0
var _coo_wait := 4.0


func setup(town: CityBuilder, walker: Player, robot: Node3D, free: Callable) -> void:
	city = town
	player = walker
	companion = robot
	room = free
	_rng.seed = 2207
	# The flock of the plaza is there from the first frame; the rest wait for the skyline.
	var plaza := _gather(Vector3(27.0, 0.0, 48.6), 8, 1.3, false)
	plaza.spot.y = city.lift(plaza.spot)
	var total := 8
	for size in SMALL + SKY:
		total += size
	for many: MultiMesh in [_standing, _bodies, _wings]:
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
	_standing.mesh = _model_standing()
	_bodies.mesh = _model_body()
	_wings.mesh = _model_wing()
	_standing.instance_count = total
	_bodies.instance_count = total
	_wings.instance_count = total * 2
	for i in total:
		_standing.set_instance_transform(i, AWAY)
		_bodies.set_instance_transform(i, AWAY)
		_wings.set_instance_transform(i * 2, AWAY)
		_wings.set_instance_transform(i * 2 + 1, AWAY)
		for many: MultiMesh in [_standing, _bodies]:
			many.set_instance_color(i, Color.WHITE)
		_wings.set_instance_color(i * 2, Color.WHITE)
		_wings.set_instance_color(i * 2 + 1, Color.WHITE)
	var paint := Toon.human_material(0, {"rim": 0.24, "weave": 0.45})
	for many: MultiMesh in [_standing, _bodies, _wings]:
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = paint
		# They are all over town in one mesh: it is never out of sight as a whole.
		node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 80, 400))
		# A wing is one more thing to draw into every slice of the shadow, for a sliver of shade.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if many == _wings else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(node)
	_draw()


## How many places it knows for a flock to stand.
func places() -> int:
	return _spots.size()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# Birds and flocks hold each other.
		for bird in birds:
			bird.flock = null
			bird.leg = null
		for flock in flocks:
			flock.birds.clear()
			flock.host = null
			flock.last = null
			flock.join = null


func _process(delta: float) -> void:
	if city == null or delta <= 0.0:
		return
	clock += delta
	var stands: Vector3 = player.global_position
	if _stood != Vector3.INF and stands.distance_to(_stood) < 2.0:
		_drift = _drift.lerp(Vector2(stands.x - _stood.x, stands.z - _stood.z) / delta, 1.0 - exp(-delta * 2.0))
	_stood = stands
	if not _open and city.skyline.ready:
		city.close_survey()
		_open = true
	if _open and not settled:
		_scout()
	for flock in flocks.duplicate():
		if not flock.birds.is_empty():
			_lead(flock, delta)
	var eye := get_viewport().get_camera_3d()
	var seen_from: Vector3 = eye.global_position if eye else player.global_position
	_coo_wait -= delta
	if _coo_wait <= 0.0:
		_coo_wait = _rng.randf_range(4.5, 9.5)
		_coo_nearby(seen_from)
	for bird in birds:
		if bird.flying or bird.bound:
			_fly(bird, delta)
		elif bird.at.distance_squared_to(seen_from) < 4900.0:
			_potter(bird, delta)
	_draw()


# --- flocks ---

## A flock of `count` standing about `center`, or in the air when `sky`.
func _gather(center: Vector3, count: int, reach: float, sky: bool) -> Flock:
	var flock := Flock.new()
	flock.spot = center
	flock.reach = reach
	flock.sky = sky
	flock.looked = _rng.randf() * 0.12
	var slots := _slots(center, count, reach)
	for i in count:
		var bird := Bird.new()
		bird.flock = flock
		bird.tint = TINTS[_rng.randi() % TINTS.size()]
		bird.slot = slots[i]
		bird.at = slots[i]
		bird.yaw = _rng.randf() * TAU
		bird.idle = _rng.randf_range(0.2, 3.0)
		bird.beat = _rng.randf() * TAU
		bird.own = Vector3(i * _rng.randf_range(0.8, 1.1), _rng.randf_range(-0.8, 0.8), _rng.randf_range(0.0, 0.8))
		bird.lag = bird.own.x
		bird.side = bird.own.y
		bird.up = bird.own.z
		flock.birds.append(bird)
		birds.append(bird)
	flocks.append(flock)
	return flock


## Places for `count` birds about `center`, a little apart and clear of what stands there.
func _slots(center: Vector3, count: int, reach: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var tries := 0
	if reach <= 0.0:
		out.resize(count)
		out.fill(center)
	while out.size() < count:
		tries += 1
		var p := center + Vector3(_rng.randf_range(-reach, reach), 0.0, _rng.randf_range(-reach, reach))
		if tries < 200:
			if Vector2(p.x - center.x, p.z - center.z).length() > reach or city.touches(Vector3(p.x, 0.0, p.z), 0.2):
				continue
			var crowded := false
			for other in out:
				crowded = crowded or other.distance_to(p) < 0.38
			if crowded:
				continue
		p.y = city.lift(Vector3(p.x, 0.0, p.z))
		out.append(p)
	return out


func _lead(flock: Flock, delta: float) -> void:
	if flock.out:
		flock.checked -= delta
		if flock.checked < 0.0:
			flock.checked = 1.0
			var leg := _way_in()
			if leg:
				_put(flock, leg)
		return
	if flock.flying:
		# Round a turn on the spot it goes slower.
		flock.pace = move_toward(flock.pace, CRUISE if flock.last.turns == 0.0 else 6.0, 5.0 * delta)
		flock.lead += flock.pace * delta
		if flock.sky:
			flock.lead = minf(flock.lead, flock.last.end() + 2.0)
			# One that is going back to its flock flies to where that passes, and no further; until it has
			# a way there it looks for one like any flock.
			if flock.host and flock.join == null and flock.last.end() - flock.lead < 30.0:
				_extend(flock, flock.last.end() - flock.lead < 14.0)
			if flock.host == null:
				if flock.last.end() - flock.lead < 45.0:
					_extend(flock, flock.last.end() - flock.lead < 14.0)
				if flock.last.end() - flock.lead < 4.0:
					_orbit(flock)
				flock.due -= delta
				if flock.due < 0.0:
					flock.due = 3.0 if not _send_down(flock) else _rng.randf_range(30.0, 70.0)
				flock.checked -= delta
				if flock.checked < 0.0:
					flock.checked = 1.0
					_bring(flock)
		else:
			var down := true
			for bird in flock.birds:
				down = down and not bird.flying and not bird.bound
			if down:
				flock.flying = false
				flock.due = _rng.randf_range(22.0, 60.0)
		return
	if flock.alarm:
		_flee(flock)
		return
	if flock.host:
		flock.due -= delta
		if flock.due < 0.0:
			flock.alarm = true
			flock.from = flock.spot + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))
			return
	else:
		flock.checked -= delta
		if flock.checked < 0.0:
			flock.checked = _rng.randf_range(1.0, 2.0)
			_follow(flock)
	flock.looked -= delta
	if flock.looked < 0.0:
		flock.looked = 0.12
		var scare: Variant = _scare(flock)
		if scare != null:
			flock.alarm = true
			flock.from = scare
			flock.tries = 0
			_flee(flock)


## Occasional soft coo from a grounded flock near the camera.
func _coo_nearby(seen_from: Vector3) -> void:
	var near_flocks: Array[Flock] = []
	for flock in flocks:
		if not flock.flying and not flock.sky and not flock.birds.is_empty() and flock.spot.distance_squared_to(seen_from) < 324.0:
			near_flocks.append(flock)
	if near_flocks.is_empty():
		return
	var chosen: Flock = near_flocks[_rng.randi() % near_flocks.size()]
	Audio.play_at("pigeon_coo", chosen.spot + Vector3(0, 0.3, 0), 18.0, 3.5, -9.0)


## Where somebody is who has come too near the flock, or null.
func _scare(flock: Flock) -> Variant:
	var wide := flock.reach + 0.6
	var here: Vector3 = player.global_position
	if _within(flock, here, 3.7 if player.velocity.length() > 4.5 else 2.4, wide):
		return here
	if companion and _within(flock, companion.global_position, 1.5, wide):
		return companion.global_position
	for rider in Traffic._riders:
		if is_instance_valid(rider) and rider.visible and _within(flock, rider.global_position, 2.4, wide):
			return rider.global_position
	for walker in Traffic._walkers:
		if not is_instance_valid(walker) or not walker.visible:
			continue
		if _within(flock, walker.global_position, 0.8, wide):
			return walker.global_position
		var robot: Node3D = walker.get("partner")
		if robot and _within(flock, robot.global_position, 0.8, wide):
			return robot.global_position
	return null


func _within(flock: Flock, at: Vector3, radius: float, wide: float) -> bool:
	var to := at - flock.spot
	if absf(to.y) > 2.5 or to.x * to.x + to.z * to.z > (radius + wide) * (radius + wide):
		return false
	for bird in flock.birds:
		var d := at - bird.at
		if d.x * d.x + d.z * d.z < radius * radius:
			return true
	return false


## Lays a way out for a flock that was come upon, and sends it up. Until one is found it stays where it is.
func _flee(flock: Flock) -> void:
	if not _open:
		return
	flock.tries += 1
	var start := flock.spot
	if flock.host:
		# The one that came down alone goes back up to where its flock will pass.
		var host := flock.host
		var there := host.last.pts[host.last.pts.size() - 1]
		var into := host.last.way(host.last.end() - 0.01)
		var steep := STEEP if flock.tries < 12 else STEEP * 1.5
		var leg := _plan(start, Vector2.ZERO, there, Vector2(into.x, into.z), steep) if host.last.turns == 0.0 else null
		flock.join = host.last if leg else null
		if leg:
			leg.roomy = host.last.roomy
		else:
			# No way straight to where they pass: up over the roofs somewhere first, and on to them from there.
			var to := _over(Vector2(start.x, start.z) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(12.0, 30.0), false)
			if to != Vector3.ZERO:
				leg = _plan(start, Vector2.ZERO, to, Vector2.ZERO, steep)
				if leg and not _runway(leg):
					leg = null
		if leg:
			_launch(flock, leg, Vector3.ZERO, -1)
		return
	var picks := 0
	var order := range(_spots.size())
	order.shuffle()
	# More often than not it tries its own place first, when that is not where it stands.
	if flock.tries == 1:
		flock.homing = _rng.randf() < 0.6
	if flock.homing and flock.home >= 0 and flock.place != flock.home:
		order.erase(flock.home)
		order.push_front(flock.home)
	var keep_off: Vector3 = player.global_position
	for i: int in order:
		if picks >= 5:
			break
		var to := _spots[i]
		var far := to.distance_to(start)
		if _taken.has(i) or far < 20.0 or far > (95.0 if flock.tries < 20 else 400.0) or to.distance_to(keep_off) < 14.0 or to.distance_to(flock.from) < 12.0:
			continue
		picks += 1
		if not room.call(Vector3(to.x, 0.0, to.z), 1.0, null, true):
			continue
		var leg := _plan(start, Vector2.ZERO, to, Vector2.ZERO, STEEP if flock.tries < 12 else STEEP * 1.5, clampf(far * 0.2, 3.0, 8.0))
		if leg == null:
			tally.unplanned += 1
		if leg:
			leg.lands = true
			_launch(flock, leg, to, i)
			return


func _launch(flock: Flock, leg: Leg, to: Vector3, place: int) -> void:
	tally.up += 1
	var size_db := lerpf(-8.0, -3.5, clampf(float(flock.birds.size()) / 8.0, 0.0, 1.0))
	Audio.play_at("pigeon_flap", flock.spot + Vector3(0, 0.6, 0), 26.0, 4.5, size_db)
	_taken.erase(flock.place)
	flock.place = place
	if place >= 0:
		_taken[place] = true
	flock.alarm = false
	flock.flying = true
	flock.last = leg
	flock.lead = 0.0
	flock.pace = 4.0
	leg.from = 0.0
	# The nearest to the scare is the first up.
	var order := flock.birds.duplicate()
	order.sort_custom(func(a: Bird, b: Bird) -> bool: return a.at.distance_squared_to(flock.from) < b.at.distance_squared_to(flock.from))
	var slots: Array[Vector3] = []
	if leg.lands and flock.host == null:
		slots = _slots(to, order.size(), flock.reach)
	for i in order.size():
		var bird: Bird = order[i]
		bird.lag = i * _rng.randf_range(0.4, 0.55)
		bird.leg = leg
		bird.dist = 0.0
		bird.began = 0.0
		bird.off = bird.at - leg.pts[0]
		bird.bound = true
		bird.act = 0
		bird.nod = 0.0
		if not slots.is_empty():
			bird.slot = slots[i]
		if flock.host:
			bird.lag = 0.0
	if leg.lands:
		flock.spot = to
	else:
		flock.sky = true


## Lays the next stretch for a flock in the air: on to somewhere over the streets about the player, or for one
## that is going back to its flock, to where that flock will pass.
func _extend(flock: Flock, pressed: bool) -> bool:
	var last := flock.last
	var from := last.pts[last.pts.size() - 1]
	var ahead := last.way(last.end() - 0.01)
	var heading := Vector2(ahead.x, ahead.z)
	for attempt in (6 if pressed else 2):
		var to := Vector3.ZERO
		var into := Vector2.ZERO
		var join: Leg = null
		# Most tries are for a place the player will see from where they walk; of the others, every other one
		# is for a place down between the houses all the same.
		var seen := flock.host == null and (_rng.randf() < 0.7 or last.end() - flock.lead > 24.0)
		var low := seen or attempt % 2 == 0
		# Not to where its flock is turning on the spot: there is room for one circle there, not for two.
		if flock.host and attempt < 2 and flock.host.last.turns == 0.0:
			join = flock.host.last
			to = join.pts[join.pts.size() - 1]
			var way := join.way(join.end() - 0.01)
			into = Vector2(way.x, way.z)
			if Vector2(to.x - from.x, to.z - from.z).length() < 8.0:
				continue
		else:
			var flat := _focus() + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(6.0, 26.0)
			if seen:
				to = _sight((last.end() - flock.lead) / CRUISE + 2.0)
				flat = Vector2(to.x, to.z)
			var span := flat - Vector2(from.x, from.z)
			# A flight does not double back on itself: for what lies behind there is the turn on the spot.
			if span.length() < 16.0 or heading.dot(span.normalized()) < -0.2:
				# Unless it is to somewhere the player will see: then it banks round to face that.
				if seen and to != Vector3.ZERO and span.length() >= 16.0 and _bank(flock, flat):
					return true
				continue
			if not seen:
				to = _over(flat, low)
			if to == Vector3.ZERO:
				continue
		var leg := _plan(from, heading, to, into, STEEP * 2.0 if pressed else STEEP)
		if leg and join:
			leg.roomy = join.roomy
		elif leg:
			leg.roomy = not low
			if not _runway(leg):
				leg = null
		if leg:
			leg.from = last.end()
			last.next = leg
			flock.last = leg
			flock.join = join
			return true
	return false


## A place in the air that the player will see from the ground `wait` seconds from now: before them, low over
## a street or a square, with nothing standing between it and their eye as they are now, and under the upper
## edge of what they see once they have walked on that long. Nothing when the place tried is not such a one.
func _sight(wait: float) -> Vector3:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return Vector3.ZERO
	var from := eye.global_position
	var looks := -eye.global_transform.basis.z
	var ahead := Vector2(looks.x, looks.z).normalized()
	var near := _rng.randf_range(18.0, 52.0)
	var far := minf(near + maxf(_drift.dot(ahead), 0.0) * wait, 95.0)
	var flat := Vector2(from.x, from.z) + ahead.rotated(_rng.randf_range(-0.6, 0.6) * minf(1.0, 36.0 / far)) * far
	var lowest := maxf(city.skyline.top_near(flat, 2.0) + 2.5, from.y + 2.5)
	var highest := from.y + minf(0.3 * near, 10.5)
	if lowest > highest:
		return Vector3.ZERO
	var to := Vector3(flat.x, _rng.randf_range(lowest, highest), flat.y)
	# Not what they stand right beside: walking along a front, their eye is under its eaves.
	var steps := ceili(far / CitySkyline.CELL)
	for i in range(3, steps):
		var on := from.lerp(to, float(i) / steps)
		if city.skyline.top(Vector2(on.x, on.z)) > on.y:
			return Vector3.ZERO
	return to


## A wide banked turn to face `toward`, for a flock whose flight leads away from where it means to go: an
## arc at the height it flies at, when nothing stands in it and the flock can go on from where it ends.
func _bank(flock: Flock, toward: Vector2) -> bool:
	var last := flock.last
	var from := last.pts[last.pts.size() - 1]
	var ahead := last.way(last.end() - 0.01)
	var heading := Vector2(ahead.x, ahead.z)
	var start := Vector2(from.x, from.z)
	var side := 1.0 if heading.angle_to(toward - start) >= 0.0 else -1.0
	var radius := _rng.randf_range(7.0, 11.0)
	var center := start + heading.rotated(side * PI * 0.5) * radius
	# As far round as faces it from where the turn ends.
	var angle := 0.0
	while angle < 5.0:
		angle += 0.1
		var p := center + (start - center).rotated(side * angle)
		if heading.rotated(side * angle).dot((toward - p).normalized()) > 0.95:
			break
	if angle >= 5.0:
		return false
	var leg := Leg.new()
	var steps := maxi(ceili(angle * radius), 3)
	leg.step = angle * radius / steps
	leg.from = last.end()
	# Over the roofs it turns above, rising to them in good time and no more steeply than it can.
	var high := PackedFloat32Array()
	for i in steps + 1:
		var flat := center + (start - center).rotated(side * angle * i / steps)
		leg.pts.append(Vector3(flat.x, 0.0, flat.y))
		high.append(maxf(from.y, city.skyline.top_near(flat, HALF + 0.5) + OVER))
	for i in range(steps - 1, -1, -1):
		high[i] = maxf(high[i], high[i + 1] - 0.7 * leg.step)
	if high[0] > from.y + 0.05 or high[steps] > HIGHEST - 2.0:
		return false
	for i in range(1, steps + 1):
		high[i] = maxf(high[i], high[i - 1])
		leg.pts[i].y = high[i]
	leg.pts[0].y = from.y
	var ends := leg.pts[steps]
	leg.roomy = city.skyline.top_near(Vector2(ends.x, ends.z), ROOM) + 3.0 <= ends.y
	if not _runway(leg):
		return false
	last.next = leg
	flock.last = leg
	flock.join = null
	tally.banks += 1
	return true


## Where a flight to over `flat` ends: down between the houses when `low`, a few meters over open ground, or
## else over all that stands within `ROOM` of it. Nothing when it is no place for that.
func _over(flat: Vector2, low: bool) -> Vector3:
	var top := city.skyline.top_near(flat, 2.0 if low else ROOM)
	if top > (8.0 if low else HIGHEST - 5.0):
		return Vector3.ZERO
	if low:
		return Vector3(flat.x, clampf(top + _rng.randf_range(4.5, 7.5), 6.0, 14.0), flat.y)
	return Vector3(flat.x, clampf(top + _rng.randf_range(3.0, 6.0), 6.5, 27.0), flat.y)


## What a flock flies when it finds no way on from where its flight ends: a turn on the spot toward where it
## keeps to, climbing a little, and further round the same circle if there is still none. A flight over the
## roofs ends with `ROOM` about it, which is room for that circle; one that ends down in a street has none,
## and from there the flock climbs straight on and out, which `_runway` saw to before the flight was taken.
func _orbit(flock: Flock) -> void:
	var last := flock.last
	var from := last.pts[last.pts.size() - 1]
	var start := Vector2(from.x, from.z)
	var ahead := last.way(last.end() - 0.01)
	if not last.roomy:
		tally.outs += 1
		var out := Leg.new()
		out.from = last.end()
		for i in int(OUT) + 1:
			out.pts.append(Vector3(from.x + ahead.x * i, _out(from.y, i), from.z + ahead.z * i))
		last.next = out
		flock.last = out
		flock.join = null
		return
	tally.orbits += 1
	var heading := Vector2(ahead.x, ahead.z)
	var turn := heading.angle_to(_focus() - start)
	var side := last.turns
	var center := last.round
	if side == 0.0:
		side = signf(turn) if absf(turn) > 0.3 else (1.0 if _rng.randf() < 0.5 else -1.0)
		center = start + heading.rotated(side * PI * 0.5) * ORBIT
	# As far round as faces where it keeps to; facing that already, a good way further.
	var angle := fposmod(turn * side, TAU)
	if angle < 0.9 or angle > TAU - 0.3:
		angle = _rng.randf_range(1.6, 3.0)
	var leg := Leg.new()
	var steps := maxi(ceili(angle * ORBIT), 3)
	leg.step = angle * ORBIT / steps
	leg.from = last.end()
	leg.round = center
	leg.turns = side
	for i in steps + 1:
		var flat := center + (start - center).rotated(side * angle * i / steps)
		leg.pts.append(Vector3(flat.x, minf(from.y + 0.12 * i * leg.step, maxf(from.y, HIGHEST - 2.0)), flat.y))
	last.next = leg
	flock.last = leg
	flock.join = null


## True when a flight that ends in the air there can go on as it arrives: nothing straight ahead that it
## could not climb over, and, where it ends without room for a turn, such room at the top of that climb.
func _runway(leg: Leg) -> bool:
	var end := leg.pts[leg.pts.size() - 1]
	var ahead := leg.way(leg.end() - 0.01)
	for d in range(1, int(OUT) + 1):
		var top := city.skyline.top_near(Vector2(end.x + ahead.x * d, end.z + ahead.z * d), 1.0)
		if top + OVER > _out(end.y, d):
			return false
	if leg.roomy:
		return true
	return city.skyline.top_near(Vector2(end.x + ahead.x * OUT, end.z + ahead.z * OUT), ROOM) + 3.0 <= _out(end.y, OUT)


## How high a flock that climbs straight on from `from` is after `far` meters.
func _out(from: float, far: float) -> float:
	return minf(from + CLIMB * far, maxf(from, HIGHEST - 2.0))


## One of a flock in the air leaves it and comes down near the player, on a street or a pavement.
func _send_down(flock: Flock) -> bool:
	var down := 0
	for other in flocks:
		down += int(other.host == flock)
	var last: Bird = null
	for bird in flock.birds:
		if bird.flying and (last == null or bird.lag > last.lag):
			last = bird
	if last == null or flock.birds.size() < 4 or down >= 2:
		return false
	var eye := get_viewport().get_camera_3d()
	var here: Vector3 = player.global_position
	for attempt in 8:
		var way := Vector2.from_angle(_rng.randf() * TAU)
		if eye and _rng.randf() < 0.7:
			var looks := -eye.global_transform.basis.z
			way = Vector2(looks.x, looks.z).normalized().rotated(_rng.randf_range(-0.9, 0.9))
		var flat := Vector2(here.x, here.z) + way * _rng.randf_range(6.0, 24.0)
		if not city.open_ground(flat, 0.9):
			continue
		var ground := Vector3(flat.x, 0.0, flat.y)
		if not room.call(ground, 0.35, null, true):
			continue
		ground.y = city.lift(ground)
		var leg := _plan(last.at, Vector2(-sin(last.yaw), -cos(last.yaw)), ground, Vector2.ZERO)
		if leg == null:
			continue
		leg.lands = true
		var alone := Flock.new()
		alone.host = flock
		alone.reach = 0.5
		alone.spot = ground
		alone.birds.append(last)
		alone.from = last.at
		flock.birds.erase(last)
		flocks.append(alone)
		last.flock = alone
		last.slot = ground
		_launch(alone, leg, ground, -1)
		alone.pace = last.speed
		last.side = 0.0
		last.up = 0.0
		last.off = Vector3.ZERO
		last.bound = false
		return true
	return false


## The bird that went back up has come to where its flock passes: it takes its place in it again.
func _rejoin(bird: Bird) -> bool:
	var alone := bird.flock
	var host := alone.host
	if alone.join == null:
		return false
	if alone.join.next == null and alone.join == host.last:
		_extend(host, true)
	var on := alone.join.next
	if on == null:
		return false
	bird.leg = on
	bird.dist = on.from
	bird.began = on.from
	bird.off = bird.at - on.pts[0]
	bird.lag = bird.own.x
	bird.side = bird.own.y
	bird.up = bird.own.z
	bird.flock = host
	host.birds.append(bird)
	flocks.erase(alone)
	return true


## True when what stands there is well outside the player's view. What is inside it counts as seen even behind
## a wall: glass, railings and the crowns of trees stand in the way of a ray without hiding anything.
func _hidden(at: Vector3) -> bool:
	return not _in_view(at, 1000.0, 6.0)


## The same of a whole patch of ground, `reach` across.
func _hidden_round(at: Vector3, reach: float) -> bool:
	for way: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		if not _hidden(at + way * reach):
			return false
	return true


## True when the player's view shows what is there, or would within `margin` meters of its edge, no further
## off than `within`.
func _in_view(at: Vector3, within: float, margin := 0.0) -> bool:
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(at) > within:
		return false
	for side: Plane in eye.get_frustum():
		if side.distance_to(at) > margin:
			return false
	return true


## A way into the town for a flock of the air: from beside what the player sees, across it, a little way
## before them and as low as the place allows. Null when none was found this time.
func _way_in() -> Leg:
	var eye := get_viewport().get_camera_3d()
	var looks := Vector3.FORWARD if eye == null else -eye.global_transform.basis.z
	var ahead := Vector2(looks.x, looks.z).normalized()
	var here := Vector2(player.global_position.x, player.global_position.z)
	for attempt in 12:
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var start := here + ahead.rotated(_rng.randf_range(1.15, 1.9) * side) * _rng.randf_range(42.0, 60.0)
		var top := city.skyline.top_near(start, 3.0)
		if top > 20.0:
			continue
		var a := Vector3(start.x, maxf(top + 6.0, 12.0), start.y)
		if _in_view(a, 1000.0, 8.0):
			continue
		var aim := here + _drift * 5.0 + ahead.rotated(_rng.randf_range(0.0, 0.5) * -side) * _rng.randf_range(22.0, 42.0)
		var low := attempt % 3 != 2
		var to := _sight(5.0) if low else _over(aim, false)
		if to == Vector3.ZERO:
			continue
		aim = Vector2(to.x, to.z)
		var leg := _plan(a, (aim - start).normalized(), to, Vector2.ZERO)
		# All of the flock begins on its first meters, and none of those may be in sight.
		if leg == null or _in_view(leg.at(0.0), 1000.0, 4.0) or _in_view(leg.at(4.0), 1000.0, 4.0) or _in_view(leg.at(8.0), 1000.0, 4.0):
			continue
		leg.roomy = not low
		if _runway(leg):
			return leg
	return null


## Sets a flock of the air on a way in, all of it at once.
func _put(flock: Flock, leg: Leg) -> void:
	flock.out = false
	flock.flying = true
	flock.last = leg
	flock.join = null
	flock.pace = CRUISE
	flock.lead = 6.0
	flock.seated = clock
	for bird in flock.birds:
		bird.leg = leg
		bird.dist = maxf(flock.lead - bird.lag, 0.0)
		bird.began = -99.0
		bird.off = Vector3.ZERO
		bird.speed = CRUISE
		bird.flying = true
		bird.bound = false
		bird.heading = leg.way(bird.dist)
		bird.at = leg.at(bird.dist) + Vector3(bird.heading.z, 0.0, -bird.heading.x) * bird.side + Vector3.UP * bird.up
		bird.yaw = atan2(-bird.heading.x, -bird.heading.z)
		bird.pitch = 0.0
		bird.roll = 0.0


## A flock of the air that has been out of the player's view for a while comes by again: from the side and
## across what they see. Its bird that is down on the ground, or on its way, goes with it when it is not seen
## either, and otherwise finds its own way to where the flock is then.
func _bring(flock: Flock) -> void:
	var shown := false
	for bird in flock.birds:
		shown = shown or _in_view(bird.at, 150.0, 3.0)
	flock.unseen = 0.0 if shown else flock.unseen + 1.0
	if flock.unseen < flock.pause or clock - flock.seated < 6.0:
		return
	var leg := _way_in()
	if leg == null:
		return
	tally.brought += 1
	for guest: Flock in flocks.duplicate():
		if guest.host != flock or guest.birds.is_empty():
			continue
		guest.join = null
		# The one that is down near the player stays down, seen or not: it finds its own way back later.
		var bird := guest.birds[0]
		if _in_view(bird.at, 150.0, 3.0) or bird.at.distance_to(player.global_position) < 70.0:
			continue
		tally.fetched += 1
		bird.flock = flock
		bird.lag = bird.own.x
		bird.side = bird.own.y
		bird.up = bird.own.z
		flock.birds.append(bird)
		guest.birds.clear()
		guest.host = null
		flocks.erase(guest)
	_put(flock, leg)
	flock.unseen = 0.0
	flock.pause = _rng.randf_range(4.0, 9.0)


## A flock on the ground that the player has left far behind turns up at a place nearer their way, when they
## can see neither where it stood nor where it will stand. Not the one of the plaza: that stays where it came
## down until somebody comes up to it.
func _follow(flock: Flock) -> void:
	var here: Vector3 = player.global_position
	if clock - flock.seated < 10.0 or flock.place < 0 or flock.home >= 0 or flock.spot.distance_to(here) < 60.0:
		return
	var eye := get_viewport().get_camera_3d()
	var looks := Vector3.FORWARD if eye == null else -eye.global_transform.basis.z
	if flock.spot.distance_to(here) < 90.0 and looks.dot(flock.spot - here) > 0.0:
		return
	if not _hidden_round(flock.spot, flock.reach + 0.5):
		return
	for bird in flock.birds:
		if not _hidden(bird.at):
			return
	var order := range(_spots.size())
	order.shuffle()
	var asked := 0
	for i: int in order:
		var to := _spots[i]
		var far := to.distance_to(here)
		if _taken.has(i) or far < 36.0 or far > 80.0 or looks.dot(to - here) < 0.25 * far or i == flocks[0].home:
			continue
		asked += 1
		if asked > 4:
			return
		if not _hidden_round(to, flock.reach + 0.5) or not room.call(Vector3(to.x, 0.0, to.z), 1.0, null, true):
			continue
		var slots := _slots(to, flock.birds.size(), flock.reach)
		var unseen := true
		for slot in slots:
			unseen = unseen and _hidden(slot)
		if unseen:
			_move(flock, i, slots)
			return


## Stands a flock at another of the places, all at once.
func _move(flock: Flock, place: int, slots: Array[Vector3]) -> void:
	_taken.erase(flock.place)
	flock.place = place
	_taken[place] = true
	flock.spot = _spots[place]
	flock.seated = clock
	tally.moved += 1
	for i in flock.birds.size():
		var bird := flock.birds[i]
		bird.slot = slots[i]
		bird.at = slots[i]
		bird.yaw = _rng.randf() * TAU
		bird.act = 0
		bird.nod = 0.0
		bird.idle = _rng.randf_range(0.2, 3.0)
		bird.still = false


## Where the birds in the air keep to: a good way before the player, the way their view looks, since from
## the ground what flies right overhead is not seen; and inside what was surveyed.
func _focus() -> Vector2:
	var here: Vector3 = player.global_position
	var at := Vector2(here.x, here.z)
	var eye := get_viewport().get_camera_3d()
	if eye:
		var looks := -eye.global_transform.basis.z
		at += Vector2(looks.x, looks.z).normalized() * AHEAD + _drift * 2.0
	var inside := CitySkyline.AREA.grow(-30.0)
	return at.clamp(inside.position, inside.end)


# --- laying a flight out ---

## A flight from `a` to `b`, leaving along `way` and arriving along `into` when those are given, that clears
## all that stands under it and is no steeper than `steep`; null when there is none that way. `arc` is how
## high a flight from the ground to the ground rises of itself.
func _plan(a: Vector3, way: Vector2, b: Vector3, into: Vector2, steep := STEEP, arc := 0.0) -> Leg:
	var from := Vector2(a.x, a.z)
	var to := Vector2(b.x, b.z)
	var span := from.distance_to(to)
	if span < 4.0:
		return null
	var straight := (to - from) / span
	var out := way if way != Vector2.ZERO else straight.rotated(_rng.randf_range(-0.6, 0.6))
	var back := into if into != Vector2.ZERO else straight.rotated(_rng.randf_range(-0.6, 0.6))
	var c1 := from + out * span * 0.38
	var c2 := to - back * span * 0.38
	# The curve, then points along it a step apart.
	var fine := PackedVector2Array()
	var count := int(span * 2.0) + 8
	var length := 0.0
	for i in count + 1:
		fine.append(from.bezier_interpolate(c1, c2, to, float(i) / count))
		if i > 0:
			length += fine[i].distance_to(fine[i - 1])
	var steps := maxi(ceili(length), 4)
	var step := length / steps
	var flat := PackedVector2Array([from])
	var walked := 0.0
	var at := 1
	for i in range(1, steps):
		var want := i * step
		while at < count and walked + fine[at].distance_to(fine[at - 1]) < want:
			walked += fine[at].distance_to(fine[at - 1])
			at += 1
		var piece := fine[at].distance_to(fine[at - 1])
		flat.append(fine[at - 1].lerp(fine[at], (want - walked) / piece if piece > 0.0001 else 0.0))
	flat.append(to)
	# No tighter than a pigeon turns.
	for i in range(1, steps):
		if absf((flat[i] - flat[i - 1]).angle_to(flat[i + 1] - flat[i])) > 0.42:
			return null
	# How high it has to be over each of them, and the gentlest flight that is.
	var sky := city.skyline
	var over := PackedFloat32Array()
	for i in steps + 1:
		var along := (flat[mini(i + 1, steps)] - flat[maxi(i - 1, 0)]).normalized()
		var across := along.orthogonal() * HALF
		var top := maxf(sky.top(flat[i]), maxf(sky.top(flat[i] + across), sky.top(flat[i] - across)))
		if top >= HIGHEST:
			return null
		over.append(top + OVER if top > 0.45 else 0.0)
	# Between two points the flight is over ground neither of them looked at: each answers for its neighbors.
	var need := PackedFloat32Array()
	var high := PackedFloat32Array()
	for i in steps + 1:
		need.append(maxf(over[i], maxf(over[maxi(i - 1, 0)], over[mini(i + 1, steps)])))
		# From the ground it goes up steeply, levels off and comes down a little flatter.
		var hump := minf(arc, minf(STEEP * 0.8 * i * step, STEEP * 0.55 * (steps - i) * step))
		high.append(maxf(need[i], lerpf(a.y, b.y, float(i) / steps) + hump))
	var grade := steep * step
	for i in range(1, steps + 1):
		high[i] = maxf(high[i], high[i - 1] - grade)
	for i in range(steps - 1, -1, -1):
		high[i] = maxf(high[i], high[i + 1] - grade)
	if high[0] > a.y + 0.35 or high[steps] > b.y + 0.35:
		return null
	high[0] = a.y
	high[steps] = b.y
	for pass_ in 3:
		for i in range(1, steps):
			high[i] = maxf(need[i], (high[i - 1] + high[i] * 2.0 + high[i + 1]) * 0.25)
	var leg := Leg.new()
	leg.step = step
	for i in steps + 1:
		if high[i] > HIGHEST:
			return null
		leg.pts.append(Vector3(flat[i].x, high[i], flat[i].y))
	return leg


# --- finding where to stand ---

## Looks for open, quiet ground all over town, a little each frame, and then puts the other flocks out.
func _scout() -> void:
	for i in 24:
		_scouted += 1
		var p := Vector2(_rng.randf_range(CityLayout.TOWN.position.x, CityLayout.TOWN.end.x), _rng.randf_range(CityLayout.TOWN.position.y, CityLayout.TOWN.end.y))
		if not city.open_ground(p, 2.6, true):
			continue
		var near := false
		for other in _spots:
			near = near or Vector2(other.x, other.z).distance_to(p) < 11.0
		var ground := Vector3(p.x, 0.0, p.y)
		if near or not room.call(ground, 0.4, null, false):
			continue
		ground.y = city.lift(ground)
		_spots.append(ground)
	if _spots.size() >= 60 or _scouted >= 4800:
		_settle()


func _settle() -> void:
	settled = true
	# Where the flock of the plaza began is a place like the others.
	var plaza := flocks[0]
	if not plaza.flying and city.open_ground(Vector2(plaza.spot.x, plaza.spot.z), 2.0):
		_spots.append(plaza.spot)
		plaza.place = _spots.size() - 1
		plaza.home = plaza.place
		_taken[plaza.place] = true
	# Other flocks stand where the player is not looking from.
	var here: Vector3 = player.global_position
	var order := range(_spots.size())
	order.shuffle()
	var sizes := SMALL.duplicate()
	for i: int in order:
		if sizes.is_empty():
			break
		if _taken.has(i) or _spots[i].distance_to(here) < 38.0:
			continue
		var flock := _gather(_spots[i], sizes.pop_back(), 1.3, false)
		flock.place = i
		_taken[i] = true
	# And three come in over the roofs, from beside what the player sees.
	for n in SKY.size():
		var flock := _gather(Vector3(0.0, -40.0, 0.0), SKY[n], 0.0, true)
		flock.out = true
		flock.due = _rng.randf_range(10.0, 22.0) + n * 16.0
		var leg := _way_in()
		if leg:
			_put(flock, leg)


# --- one bird ---

func _fly(bird: Bird, delta: float) -> void:
	var flock := bird.flock
	var end := flock.last.end() if flock.last.lands else INF
	var target := minf(flock.lead - bird.lag, end)
	if bird.bound:
		if target <= 0.0:
			return
		bird.bound = false
		bird.flying = true
		bird.speed = 3.0
	var want := clampf(flock.pace + 1.1 * (target - bird.dist), 3.2, CRUISE + 1.6)
	if end < INF:
		want = minf(want, 1.4 + 1.5 * maxf(end - bird.dist, 0.0))
	bird.speed = move_toward(bird.speed, want, (14.0 if want > bird.speed else 9.0) * delta)
	# Its speed is through the air, and the route is measured along the ground: where the flight steepens
	# just ahead it is already the steeper one that counts.
	var rise := maxf(absf(bird.leg.rise(bird.dist)), absf(bird.leg.rise(bird.dist + bird.speed * delta)))
	bird.dist += bird.speed * delta / sqrt(1.0 + rise * rise)
	while bird.dist >= bird.leg.end() and bird.leg.next:
		bird.leg = bird.leg.next
	if bird.dist >= bird.leg.end() - 0.02 and bird.leg.next == null:
		if bird.leg.lands:
			_alight(bird)
			return
		if flock.host == null or not _rejoin(bird):
			# Nothing laid out beyond: it holds where it is, beating, until there is.
			if flock.host == null or not _extend(flock, true):
				_orbit(flock)
			bird.dist = bird.leg.end() - 0.02
		flock = bird.flock
		end = flock.last.end() if flock.last.lands else INF
	# Its place beside the others swings round with the way they fly, and a flight turns at once where two
	# stretches meet: the bird takes the new way up over a few wing beats.
	var along := bird.leg.way(bird.dist)
	if bird.heading != Vector3.ZERO and bird.heading.dot(along) > -0.9:
		along = bird.heading.lerp(along, 1.0 - exp(-delta * 7.0)).normalized()
	bird.heading = along
	var across := Vector3(along.z, 0.0, -along.x)
	var taken := smoothstep(0.0, 5.0, bird.dist - bird.began)
	var place := taken
	var to := bird.leg.at(bird.dist) + bird.off * (1.0 - taken)
	if end < INF:
		var left := smoothstep(0.0, 5.0, end - bird.dist)
		place *= left
		to += (bird.slot - flock.last.pts[flock.last.pts.size() - 1]) * (1.0 - left)
	to += across * bird.side * place + Vector3.UP * bird.up * place
	var moved := (to - bird.at) / delta
	bird.at = to
	var level := Vector2(moved.x, moved.z).length()
	var flare := end - bird.dist < 1.6
	if level > 0.3:
		var turned := angle_difference(bird.yaw, atan2(-moved.x, -moved.z))
		bird.yaw += turned * (1.0 - exp(-delta * 12.0))
		bird.roll = lerpf(bird.roll, clampf(turned * 5.0, -0.7, 0.7), 1.0 - exp(-delta * 6.0))
	bird.pitch = lerpf(bird.pitch, 0.55 if flare else clampf(atan2(moved.y, maxf(level, 0.5)) * 0.75, -0.55, 0.75), 1.0 - exp(-delta * 8.0))
	# Hard beats to climb, to land and at low speed; a glide on the way down, and now and then when level.
	var hard := flare or moved.y > 0.7 or bird.speed < 4.2
	var glides := not hard and (moved.y < -1.2 or sin(clock * 0.9 + bird.own.x * 2.1 + bird.own.y * 5.0) > 0.72)
	bird.beat = fmod(bird.beat + TAU * (10.0 if hard else 7.0) * delta, TAU)
	var spread := 0.38 if glides else 0.12 + (1.05 if hard else 0.8) * sin(bird.beat)
	bird.wings = lerpf(bird.wings, spread, 1.0 - exp(-delta * (10.0 if glides else 40.0)))


func _alight(bird: Bird) -> void:
	tally.down += 1
	bird.flying = false
	bird.leg = null
	bird.heading = Vector3.ZERO
	bird.at = bird.slot
	bird.pitch = 0.0
	bird.roll = 0.0
	bird.nod = 0.0
	bird.act = 0
	bird.idle = _rng.randf_range(0.4, 2.2)
	bird.still = false


## What a pigeon does with its time on the ground: it pecks, looks about and walks a few steps.
func _potter(bird: Bird, delta: float) -> void:
	var flock := bird.flock
	if flock.alarm or flock.flying:
		return
	match bird.act:
		0:
			bird.idle -= delta
			if bird.idle > 0.0:
				return
			var pick := _rng.randf()
			bird.act_time = 0.0
			if pick < 0.5:
				bird.act = PECK
				bird.pecks = _rng.randi_range(1, 3)
			elif pick < 0.7:
				bird.act = TURN
				bird.turn = bird.yaw + _rng.randf_range(0.5, 1.5) * (1.0 if _rng.randf() < 0.5 else -1.0)
			else:
				var goal := flock.spot + Vector3(_rng.randf_range(-1, 1), 0.0, _rng.randf_range(-1, 1)) * flock.reach
				goal = bird.at + (goal - bird.at).limit_length(0.6)
				goal.y = bird.at.y
				var free := not city.touches(Vector3(goal.x, 0.0, goal.z), 0.18) and Vector2(goal.x - flock.spot.x, goal.z - flock.spot.z).length() < flock.reach
				for other in flock.birds:
					free = free and (other == bird or other.at.distance_to(goal) > 0.34)
				if free and goal.distance_to(bird.at) > 0.12:
					bird.act = WALK
					bird.goal = goal
				else:
					bird.idle = 0.3
		PECK:
			bird.act_time += delta
			bird.nod = sin(minf(bird.act_time / 0.36, 1.0) * PI) * 0.95
			if bird.act_time > 0.5:
				bird.act_time = 0.0
				bird.pecks -= 1
				if bird.pecks <= 0:
					_rest(bird)
		TURN:
			var left := angle_difference(bird.yaw, bird.turn)
			bird.yaw += clampf(left, -5.0 * delta, 5.0 * delta)
			if absf(left) < 0.02:
				_rest(bird)
		WALK:
			bird.act_time += delta
			var to := bird.goal - bird.at
			to.y = 0.0
			bird.yaw += angle_difference(bird.yaw, atan2(-to.x, -to.z)) * (1.0 - exp(-delta * 10.0))
			bird.at += to.limit_length(0.34 * delta)
			bird.at.y = city.lift(Vector3(bird.at.x, 0.0, bird.at.z))
			bird.slot = bird.at
			bird.nod = 0.1 + 0.1 * sin(bird.act_time * 21.0)
			if to.length() < 0.02:
				_rest(bird)
	bird.still = false


func _rest(bird: Bird) -> void:
	bird.act = 0
	bird.nod = 0.0
	bird.idle = _rng.randf_range(0.5, 3.6)


# --- drawing ---

func _draw() -> void:
	for i in birds.size():
		var bird := birds[i]
		if bird.flying:
			if bird.shown != 1:
				bird.shown = 1
				_standing.set_instance_transform(i, AWAY)
				_bodies.set_instance_color(i, bird.tint)
				_wings.set_instance_color(i * 2, bird.tint)
				_wings.set_instance_color(i * 2 + 1, bird.tint)
			var body := Transform3D(Basis.from_euler(Vector3(bird.pitch, bird.yaw, bird.roll)).scaled(Vector3.ONE * SIZE), bird.at)
			_bodies.set_instance_transform(i, body)
			_wings.set_instance_transform(i * 2, body * Transform3D(Basis(Vector3.BACK, bird.wings), WING_AT))
			_wings.set_instance_transform(i * 2 + 1, body * Transform3D(Basis(Vector3.BACK, PI - bird.wings), WING_AT * Vector3(-1, 1, 1)))
		elif bird.shown != 0 or not bird.still:
			if bird.shown != 0:
				bird.shown = 0
				_bodies.set_instance_transform(i, AWAY)
				_wings.set_instance_transform(i * 2, AWAY)
				_wings.set_instance_transform(i * 2 + 1, AWAY)
				_standing.set_instance_color(i, bird.tint)
			bird.still = true
			_standing.set_instance_transform(i, Transform3D((Basis(Vector3.UP, bird.yaw) * Basis(Vector3.RIGHT, -bird.nod)).scaled(Vector3.ONE * SIZE), bird.at))


## Lays an outline flat: its x stays, its y runs back to the tail, tipped down by `droop`.
static func _flat(at: Vector3, droop := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + droop), at)


static func _head(kit: MeshKit, at: Vector3) -> void:
	kit.ball(at, Vector3(0.035, 0.034, 0.038), SLATE, Vector3.ZERO, 8)
	kit.ball(at + Vector3(0, -0.008, -0.04), Vector3(0.009, 0.008, 0.021), BEAK, Vector3.ZERO, 6)
	kit.ball(at + Vector3(0, 0.002, -0.03), Vector3(0.009, 0.006, 0.009), Color("f2efe6"), Vector3.ZERO, 6)
	for side: float in [-1.0, 1.0]:
		kit.ball(at + Vector3(0.027 * side, 0.006, -0.013), Vector3.ONE * 0.007, Color("e0762c"), Vector3.ZERO, 6)


## A pigeon on its feet, which are at the origin; it looks to -Z.
static func _model_standing() -> ArrayMesh:
	var kit := MeshKit.new()
	kit.ball(Vector3(0, 0.118, 0.012), Vector3(0.062, 0.06, 0.115), GRAY, Vector3(20, 0, 0), 8)
	kit.ball(Vector3(0, 0.168, -0.072), Vector3(0.043, 0.052, 0.046), NECK, Vector3(-10, 0, 0), 8)
	_head(kit, Vector3(0, 0.218, -0.09))
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.05 * side, 0.122, 0.034), Vector3(0.022, 0.046, 0.1), SLATE, Vector3(18, 0, 0), 8)
		kit.ball(Vector3(0.05 * side, 0.098, 0.1), Vector3(0.02, 0.022, 0.045), DARK, Vector3(18, 0, 0), 6)
		kit.tube(PackedVector3Array([Vector3(0.022 * side, 0.075, 0.004), Vector3(0.022 * side, 0.006, -0.004)]), PackedFloat32Array([0.006, 0.005]), FOOT, 1.0, Vector3.BACK, 5, 1)
		kit.ball(Vector3(0.022 * side, 0.006, -0.02), Vector3(0.014, 0.006, 0.026), FOOT, Vector3.ZERO, 6)
	kit.plate(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.042, 0.115), Vector2(-0.042, 0.115)]), 0.014, DARK, _flat(Vector3(0, 0.1, 0.09), 0.32), 2, 0.003)
	return kit.to_mesh(false)


## Its body in flight, with the middle of it at the origin.
static func _model_body() -> ArrayMesh:
	var kit := MeshKit.new()
	kit.ball(Vector3.ZERO, Vector3(0.058, 0.052, 0.125), GRAY, Vector3.ZERO, 8)
	kit.ball(Vector3(0, 0.012, -0.118), Vector3(0.038, 0.038, 0.05), NECK, Vector3.ZERO, 8)
	_head(kit, Vector3(0, 0.02, -0.16))
	kit.plate(PackedVector2Array([Vector2(-0.026, 0), Vector2(0.026, 0), Vector2(0.075, 0.13), Vector2(0, 0.155), Vector2(-0.075, 0.13)]), 0.012, DARK, _flat(Vector3(0, 0.004, 0.095)), 2, 0.003)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.018 * side, -0.044, 0.07), Vector3(0.011, 0.008, 0.026), FOOT, Vector3.ZERO, 6)
	return kit.to_mesh(false)


## One wing, spread to +X from the shoulder at the origin. Turned half round it is the other wing.
static func _model_wing() -> ArrayMesh:
	var kit := MeshKit.new()
	kit.plate(PackedVector2Array([Vector2(0, -0.05), Vector2(0.13, -0.066), Vector2(0.25, -0.03), Vector2(0.32, 0.03), Vector2(0.22, 0.062), Vector2(0.1, 0.078), Vector2(0, 0.07)]), 0.012, SLATE, _flat(Vector3(0, 0.006, 0)), 2, 0.003)
	kit.plate(PackedVector2Array([Vector2(0.03, 0.03), Vector2(0.22, 0.022), Vector2(0.2, 0.046), Vector2(0.03, 0.06)]), 0.018, DARK, _flat(Vector3(0, 0.009, 0)), 1, 0.003)
	return kit.to_mesh(false)
