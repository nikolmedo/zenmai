class_name StairGait
extends RefCounted
## Walks a body up and down steps: each foot is put on a tread and stays there until it is its turn again, the hips
## follow the even slope of the stair and give way when a leg would not reach. A rig that is given `stairs` has one;
## on level ground it does nothing.

## How much of a step ahead of the hips a foot comes down: well ahead on the way up, to pull the body after it, and
## nearly under it on the way down, or the hips would have to sink to reach the tread below.
const LEAD_UP := 0.50
const LEAD_DOWN := 0.42
const REACH := 0.955 ## a leg keeps a slight bend instead of snapping straight
const SWAY := 0.24 ## meters the body may stand off its place, to be over feet that keep clear of an edge
const GIVE := 0.24 ## and the hips sink by no more than this part of it


class Foot:
	var side := "r"
	var way := 1.0 ## 1 right, -1 left
	var at := Vector3.ZERO ## where the sole is now
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var swing := 1.0 ## 0 leaving the ground, 1 standing
	var ease := Vector3.INF ## where the sole is in the level pose, in the frame of the body
	var stood := 0.0 ## how much of its time on the ground has passed, 0 to 1


var on := 0.0 ## how far the steps have taken over from the level gait, 0 to 1
var cycle := 0.0 ## meters of a full cycle on this stair; 0 off it
var climb := 0.0 ## 1 going up something as steep as 45 degrees, -1 going down it
var _span := 1.5 ## the same before it is fitted to where the treads are
var _late := 0.0 ## how far, in treads, the feet come down ahead of where they would like to
var _flight: CityStairs.Flight
var _feet: Array[Foot] = []
var _was := Vector3.INF
var _halted := 0.0 ## seconds since the body last moved
var _way := Vector3.FORWARD
var _give := 0.0 ## how far the hips are moved up or down to follow the steps and to let both feet reach
var _giving := 0.0 ## and how fast
var _rested := 0.0 ## 1 once it stands: the hips are over the feet then, wherever on the slope the body is
var _sway := Vector3.ZERO
var _engaged := false
var _kept := {} ## the joints as the level gait left them


func _init() -> void:
	for side: String in ["r", "l"]:
		var foot := Foot.new()
		foot.side = side
		foot.way = 1.0 if side == "r" else -1.0
		_feet.append(foot)


## Where the feet go, before the pose of this frame.
func step(rig: ActorRig, delta: float) -> void:
	for id: String in _kept:
		rig.joints[id].transform = _kept[id]
	_kept.clear()
	var here := rig.global_position
	var flight: CityStairs.Flight = rig.stairs.call(here) if rig.anim == "move" else null
	if flight:
		_flight = flight
	var moved := here - _was if _was != Vector3.INF else Vector3.ZERO
	moved.y = 0.0
	_was = here
	var reenter := flight != null and (on == 0.0 or (not _engaged and (_feet[0].at.distance_to(here) > rig.leg() * 1.1 or _feet[1].at.distance_to(here) > rig.leg() * 1.1)) or moved.length() > rig.leg() * 1.2)
	_engaged = flight != null
	if reenter:
		_way = -rig.global_basis.z.normalized()
		_give = 0.0
		_giving = 0.0
		_rested = 0.0
		_sway = Vector3.ZERO
		for foot in _feet:
			foot.at = _clear_of_edges(rig, rig.sole(foot.side), foot.way, here)
			foot.swing = 1.0
	on = move_toward(on, 1.0 if flight else 0.0, delta * (7.0 if rig.anim == "move" else 12.0))
	if on == 0.0:
		cycle = 0.0
		climb = 0.0
		return
	if moved.length() > 0.004:
		_way = _way.lerp(moved.normalized(), 1.0 - exp(-delta * 14.0)).normalized()
	# Bodies move by physics ticks: a frame between two of them is no halt.
	_halted = 0.0 if moved.length() > 0.002 else _halted + delta
	var going := rig.pace > 0.45 and _halted < 0.08
	var slant := _way.dot(_flight.way)
	climb = lerpf(climb, (_flight.steep(here) * slant if going else 0.0), 1.0 - exp(-delta * 6.0))
	_span = _measure_step(rig, here, slant)
	cycle = _span * (1.0 + 0.7 * _late)
	_rested = move_toward(_rested, 0.0 if going else 1.0, delta * 5.0)
	for foot in _feet:
		if going:
			_walk(rig, foot, here)
		else:
			_rest(rig, foot, here, delta)
		if foot.swing < 1.0:
			foot.at = _path(foot)


## A step takes in as many whole treads as suit the pace and the legs.
func _measure_step(rig: ActorRig, here: Vector3, slant: float) -> float:
	var usual := rig._cycle(rig.pace)
	var hurry := smoothstep(3.0, 4.6, rig.pace)
	# A grounded stair gait has no flight phase: keep each cycle within what two legs can actually span.
	var cap := rig.leg() * lerpf(1.75, 2.08, hurry)
	var ahead := here + _way * minf(usual, cap) * 0.35
	if _flight.steep(ahead) + _flight.steep(here) < 0.1:
		return minf(usual, cap)
	if absf(slant) < 0.25:
		return minf(usual, cap * 0.9)
	var tall := rig.leg() * (lerpf(0.42, 0.58, hurry) if slant > 0.0 else lerpf(0.35, 0.55, hurry))
	var treads := mini(roundi(minf(usual, cap) * 0.5 * absf(slant) / _flight.deep), floori(tall / _flight.rise))
	var fitted := 2.0 * maxi(treads, 1) * _flight.deep / absf(slant)
	var diag := minf(usual * (1.0 - 0.35 * _flight.rise / _flight.deep), cap)
	# At an angle a tread is long: nobody stretches their legs to cross a whole one, least of all where it is steep.
	return minf(lerpf(minf(fitted, diag), fitted, _square()), cap * 1.05)


## 1 straight up or down the steps, 0 at an angle to them.
func _square() -> float:
	return smoothstep(0.75, 0.97, absf(_way.dot(_flight.way)))


func _walk(rig: ActorRig, foot: Foot, here: Vector3) -> void:
	# The first half of a foot's turn in the air, the second on the ground; see the thighs of _stride().
	var turn := wrapf(rig.stride + (PI if foot.way < 0.0 else 0.0) + PI / 2, 0.0, TAU) / PI
	foot.stood = clampf(turn - 1.0, 0.0, 1.0)
	if turn >= 1.0:
		if foot.swing < 1.0:
			foot.swing = 1.0
			foot.at = foot.to
		return
	if foot.swing >= 1.0:
		if turn > 0.6: # too late to set off: it waits for the next one
			return
		foot.from = foot.at
	var right := rig.global_basis.x.normalized()
	var crossed := (foot.to - here).dot(right) * foot.way < rig.gauge() * 0.3
	if turn < 0.65 or foot.swing >= 1.0 or crossed:
		var lead := remap(clampf(climb, -0.4, 0.0), -0.4, 0.0, LEAD_DOWN, LEAD_UP)
		var lane := _way.cross(Vector3.UP) * foot.way * rig.gauge()
		var wish := here + _way * (1.0 - turn + lead) * _span / 2 + lane
		foot.to = _clear_of_edges(rig, wish, foot.way, here)
		# The tread it got lies farther than it wished, or nearer: the next steps are taken later, or earlier, until
		# the pace of the feet falls in with the stair.
		_late = lerpf(_late, clampf((foot.to - wish).dot(_way) / _flight.deep, -0.5, 0.5) * _square(), 0.3)
	foot.swing = maxf(foot.swing if foot.swing < 1.0 else 0.0, turn)


## Standing: the feet come under the body one after the other, one a little ahead.
func _rest(rig: ActorRig, foot: Foot, here: Vector3, delta: float) -> void:
	foot.stood = 0.0
	var home := _stance(rig, foot, here)
	_late = 0.0
	if foot.swing < 1.0:
		foot.swing = minf(foot.swing + delta * 3.6, 1.0)
		if foot.swing < 0.5:
			foot.to = home
		if foot.swing >= 1.0:
			foot.at = foot.to
		return
	if foot.at.distance_to(home) < 0.07:
		foot.at = foot.at.move_toward(home, delta * 0.12)
	var other := _feet[1 if foot.way > 0.0 else 0]
	# Not while they set off: one foot would go to the next tread and the other wait behind it.
	if other.swing >= 1.0 and _halted > 0.0 and foot.at.distance_to(home) > 0.07:
		foot.from = foot.at
		foot.to = home
		foot.swing = 0.0


func _aside(rig: ActorRig, foot: Foot) -> Vector3:
	return rig.global_basis.x.normalized() * foot.way * rig.gauge()


## Where a foot stands: as it would on the level, but both keep to one tread, and the pair moves as one off its edges.
func _stance(rig: ActorRig, foot: Foot, here: Vector3) -> Vector3:
	var middle := _ease(rig)
	var off := (_aside(rig, foot) if foot.ease == Vector3.INF else rig.global_basis * foot.ease * Vector3(1, 0, 1)) - middle
	var along := off.dot(_flight.way)
	var place := _flight.stand(here + middle, _clear(rig) + 0.035, absf(along), _heel(rig))
	var spot := Vector3(place.x, place.y, place.z) + off - _flight.way * along * (1.0 - place.w)
	return _paved(rig, spot)


## Level way from the middle of the body to the middle between its feet as they stand on the level.
func _ease(rig: ActorRig) -> Vector3:
	if _feet[0].ease == Vector3.INF:
		return Vector3.ZERO
	return rig.global_basis * (_feet[0].ease + _feet[1].ease) / 2 * Vector3(1, 0, 1)


## What the shoe needs between its ball and the riser: its toe on the way up, its heel on the way down.
func _clear(rig: ActorRig) -> float:
	var slant := -rig.global_basis.z.normalized().dot(_flight.way)
	var shoe := rig.shoe()
	return absf(slant) * (shoe.x if slant > 0.0 else shoe.y) + sqrt(maxf(1.0 - slant * slant, 0.0)) * rig.shoe_side() + 0.025 * absf(slant)


func _heel(rig: ActorRig) -> float:
	return lerpf(CityStairs.EDGE, CityStairs.HEEL, absf(rig.global_basis.z.normalized().dot(_flight.way)))


func _clear_of_edges(rig: ActorRig, p: Vector3, foot_way := 0.0, ref := Vector3.INF) -> Vector3:
	var clear := _clear(rig) + 0.035
	var heel := _heel(rig)
	var square := _square()
	var spot := _flight.foothold(p, clear, square, heel)
	# Moved off an edge at an angle, a foot would land in front of the other one: along the tread it goes back to its side.
	var right := _way.cross(Vector3.UP)
	var across := _flight.way.cross(Vector3.UP)
	var grip := across.dot(right)
	if absf(grip) > 0.25:
		spot -= across * clampf((spot - p).dot(right) / grip, -0.35, 0.35)
	# At steep diagonals, clamping along _flight.way can shove a foot across the midline: take the adjacent tread on its side.
	if foot_way != 0.0 and ref != Vector3.INF:
		var min_lat := maxf(rig.gauge() * 0.45, 0.035)
		var lat := (spot - ref).dot(right) * foot_way
		if lat < min_lat:
			var own_dir := signf(foot_way * right.dot(_flight.way))
			if own_dir != 0.0:
				var alt := _flight.foothold(p + _flight.way * own_dir * _flight.deep * 0.65, clear, square, heel)
				if absf(grip) > 0.25:
					alt -= across * clampf((alt - p).dot(right) / grip, -0.35, 0.35)
				if (alt - ref).dot(right) * foot_way > lat and alt.distance_to(p) < rig.leg() * 0.7:
					spot = alt
	return _paved(rig, spot)


func _paved(rig: ActorRig, spot: Vector3) -> Vector3:
	if rig.paving.is_valid(): # the floors at both ends are drawn over the one that is felt
		spot.y += rig.paving.call(spot, true)
	return spot


## Over the noses: on the way up the foot rises before it goes forward, on the way down it goes forward before it drops,
## with the heel clear of the edge it has left.
func _path(foot: Foot) -> Vector3:
	var t := foot.swing
	var up := foot.to.y - foot.from.y
	# At an angle a foot may leave from close to a nose, or come down by one: it is over it before it goes on.
	var square := _square()
	var out := foot.from.lerp(foot.to, smoothstep(lerpf(0.25, 0.08, square) if up > 0.01 else 0.08, 1.0, t) if up > -0.01
			else smoothstep(0.02, lerpf(0.64, 0.86, square), t))
	var over := 0.05
	if up > 0.01:
		over += _flight.rise * (0.5 + 0.13 / _flight.deep)
	elif up < -1.5 * _flight.rise: # there is a nose between
		over += _flight.rise * 0.6
	out.y = foot.from.y + up * (smoothstep(0.0, lerpf(0.5, 0.8, square), t) if up > 0.0 else smoothstep(lerpf(0.56, 0.45, square), 1.0, t))
	out.y += over * smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.72, 1.0, t))
	return out


## Puts the legs where the feet are, over the pose the level gait has just made.
func pose(rig: ActorRig, delta: float) -> void:
	if on == 0.0:
		return
	for id: String in ["rig", "thigh_r", "thigh_l", "shin_r", "shin_l", "foot_r", "foot_l", "skirt"]:
		if rig.joints.has(id):
			_kept[id] = rig.joints[id].transform
	var here := rig.global_position
	for foot in _feet:
		foot.ease = rig.global_basis.inverse() * (rig.sole(foot.side) - here)
	# Replace the flat-ground stride's foot-switching height bounce with a smooth base so the stair spring drives the hips.
	var rig_node: Node3D = rig.joints.rig
	var smooth := on * (1.0 - _rested) * (1.0 - clampf(rig.squash, 0.0, 1.0))
	rig_node.position.y = lerpf(rig_node.position.y, 0.0, smooth)
	var hips: Node3D = rig.joints.hips
	var stand := hips.global_position.y - here.y
	var base := _flight.slope(here)
	if rig.paving.is_valid():
		base += rig.paving.call(Vector3(here.x, _flight.tread(here), here.z), true) * (1.0 - clampf(_flight.steep(here) * 4.0, 0.0, 1.0))
	base = lerpf(base, minf(_feet[0].at.y, _feet[1].at.y), _rested)
	var over := ((_feet[0].at + _feet[1].at) / 2 - here) * Vector3(1, 0, 1) - _ease(rig)
	_sway = _sway.lerp(over.limit_length(SWAY) * _rested, 1.0 - exp(-delta * 9.0))
	here += _sway
	rig_node.global_position += _sway * on
	var hip_mid := Vector3(hips.global_position.x, here.y, hips.global_position.z)
	var most := base + stand
	var leg := rig.leg() * REACH
	for foot in _feet:
		var spot := foot.at if foot.swing >= 1.0 else foot.to
		var off := Vector2(spot.x - hip_mid.x, spot.z - hip_mid.z).length()
		# A leg about to come down counts more and more, one about to leave less and less.
		var loose := (1.0 - foot.swing) * 0.45 if foot.swing < 1.0 else maxf(foot.stood - 0.72, 0.0) * 0.9
		if foot.swing > 0.45:
			most = minf(most, spot.y + sqrt(maxf(leg * leg - off * off, leg * leg * 0.25)) + rig.hip_drop() + loose)
	# A spring without bounce: feet change place at once, hips do not.
	var tick := minf(delta, 0.033)
	var goal := base - here.y + clampf(most - base - stand, -GIVE * leg, 0.0) * (1.0 - _rested)
	_giving += (18.0 * 18.0 * (goal - _give) - 2.0 * 18.0 * _giving) * tick
	_give += _giving * tick
	rig_node.position.y += _give * on / rig.scale.y
	for foot in _feet:
		# Who stands where the level pose would have them keeps that pose: a leg bent for a centimeter shows at the knee.
		var off := smoothstep(0.012, 0.035, ((rig.sole(foot.side) - foot.at) * Vector3(1, 4, 1)).length())
		rig.put_foot(foot.side, _within_reach(rig, foot), on * lerpf(1.0, off, _rested), foot.swing)


## A foot the body runs away from comes after it, as far as the leg is long: close over the noses on its way, neither
## through them nor left up in the air behind who runs down. Also keeps moving feet inside their own lateral lane so
## sharp turns and diagonals never cross or splay the legs.
func _within_reach(rig: ActorRig, foot: Foot) -> Vector3:
	var hip: Vector3 = (rig.joints["thigh_" + foot.side] as Node3D).global_position
	var hips_pos: Vector3 = (rig.joints.hips as Node3D).global_position
	var at := foot.at
	var moving := 1.0 - _rested
	if moving > 0.01:
		var right := rig.global_basis.x.normalized()
		var lat := (at - hips_pos).dot(right) * foot.way
		var min_lat := maxf(rig.gauge() * 0.45, 0.035)
		var max_lat := rig.gauge() + rig.leg() * 0.16
		var clamped := clampf(lat, min_lat, max_lat)
		if absf(clamped - lat) > 0.001:
			at += right * foot.way * (clamped - lat) * moving
			if foot.swing >= 1.0:
				at = _paved(rig, _flight.foothold(at, _clear(rig) + 0.035, 0.0, _heel(rig)))
				foot.at = foot.at.lerp(at, 0.45)
			else:
				at.y = maxf(at.y, _flight.tread(at + _flight.way * (_clear(rig) + 0.02)) + 0.03)
	var leg := rig.leg() * REACH
	var far := at - hip
	if far.length() <= leg:
		return _low(foot, at)
	var pulled := hip + far * (leg / far.length())
	var dragged := Vector2(pulled.x - at.x, pulled.z - at.z).length()
	var clear := _flight.slope(pulled) + _flight.rise * 0.5
	var need := smoothstep(2.0, 4.0, rig.pace) * smoothstep(0.02, 0.16, dragged) * (1.0 - smoothstep(0.0, 0.08, _flight.room(at, pulled, rig.shoe())))
	pulled.y = lerpf(pulled.y, clear, need)
	return at.lerp(_low(foot, pulled), moving)


## In the air no higher over the noses than it takes to pass them.
func _low(foot: Foot, at: Vector3) -> Vector3:
	if foot.swing < 1.0:
		at.y = minf(at.y, _flight.slope(at) + _flight.rise * 0.5 + 0.16)
	return at
