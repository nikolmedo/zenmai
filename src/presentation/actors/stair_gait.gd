class_name StairGait
extends RefCounted
## Walks a body up and down steps: each foot is put on a tread and stays there until it is its turn again, the hips
## follow the even slope of the stair and give way when a leg would not reach. A rig that is given `stairs` has one;
## on level ground it does nothing.

## How much of a step ahead of the hips a foot comes down: well ahead on the way up, to pull the body after it, and
## nearly under it on the way down, or the hips would have to sink to reach the tread below.
const LEAD_UP := 0.52
const LEAD_DOWN := 0.45
const REACH := 0.975 ## a leg is never pulled quite straight
const GIVE := 0.2 ## and the hips sink by no more than this part of it


class Foot:
	var side := "r"
	var way := 1.0 ## 1 right, -1 left
	var at := Vector3.ZERO ## where the sole is now
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var swing := 1.0 ## 0 leaving the ground, 1 standing
	var stood := 0.0 ## how much of its time on the ground has passed, 0 to 1


var on := 0.0 ## how far the steps have taken over from the level gait, 0 to 1
var cycle := 0.0 ## metres of a full cycle on this stair; 0 off it
var climb := 0.0 ## 1 going up something as steep as 45 degrees, -1 going down it
var _span := 1.5 ## the same before it is fitted to where the treads are
var _late := 0.0 ## how far, in treads, the feet come down ahead of where they would like to
var _flight: CityStairs.Flight
var _feet: Array[Foot] = []
var _was := Vector3.INF
var _way := Vector3.FORWARD
var _give := 0.0 ## how far the hips are moved up or down to follow the steps and to let both feet reach
var _giving := 0.0 ## and how fast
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
	if flight and on == 0.0:
		_way = -rig.global_basis.z.normalized()
		_give = 0.0
		_giving = 0.0
		for foot in _feet:
			foot.at = _clear_of_edges(rig, rig.sole(foot.side))
			foot.swing = 1.0
	on = move_toward(on, 1.0 if flight else 0.0, delta * (7.0 if rig.anim == "move" else 12.0))
	if on == 0.0:
		cycle = 0.0
		climb = 0.0
		return
	if moved.length() > 0.004:
		_way = _way.lerp(moved.normalized(), 1.0 - exp(-delta * 14.0)).normalized()
	var going := rig.pace > 0.45 and moved.length() > 0.002
	var slant := _way.dot(_flight.way)
	climb = lerpf(climb, (_flight.steep(here) * slant if going else 0.0), 1.0 - exp(-delta * 6.0))
	_span = _measure_step(rig, here, slant)
	cycle = _span * (1.0 + 0.7 * _late)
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
	var ahead := here + _way * usual * 0.35
	if absf(slant) < 0.25 or _flight.steep(ahead) + _flight.steep(here) < 0.1:
		return usual
	var hurry := smoothstep(3.0, 4.6, rig.pace)
	var tall := rig.leg() * (lerpf(0.55, 0.85, hurry) if slant > 0.0 else lerpf(0.36, 0.62, hurry))
	var treads := mini(roundi(usual * 0.45 * absf(slant) / _flight.deep), floori(tall / _flight.rise))
	return 2.0 * maxi(treads, 1) * _flight.deep / absf(slant)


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
	if turn < 0.55 or foot.swing >= 1.0:
		var lead := remap(clampf(climb, -0.4, 0.0), -0.4, 0.0, LEAD_DOWN, LEAD_UP)
		var wish := here + _way * (1.0 - turn + lead) * _span / 2 + _aside(rig, foot)
		foot.to = _clear_of_edges(rig, wish)
		# The tread it got lies farther than it wished, or nearer: the next steps are taken later, or earlier, until
		# the pace of the feet falls in with the stair.
		_late = lerpf(_late, clampf((foot.to - wish).dot(_way) / _flight.deep, -0.5, 0.5), 0.3)
	foot.swing = maxf(foot.swing if foot.swing < 1.0 else 0.0, turn)


## Standing: the feet come under the body one after the other, one a little ahead.
func _rest(rig: ActorRig, foot: Foot, here: Vector3, delta: float) -> void:
	foot.stood = 0.0
	var home := _clear_of_edges(rig, here - rig.global_basis.z.normalized() * 0.06 * foot.way + _aside(rig, foot), here)
	_late = 0.0
	if foot.swing < 1.0:
		foot.swing = minf(foot.swing + delta * 3.6, 1.0)
		if foot.swing < 0.5:
			foot.to = home
		if foot.swing >= 1.0:
			foot.at = foot.to
		return
	var other := _feet[1 if foot.way > 0.0 else 0]
	if other.swing >= 1.0 and foot.at.distance_to(home) > 0.17:
		foot.from = foot.at
		foot.to = home
		foot.swing = 0.0


func _aside(rig: ActorRig, foot: Foot) -> Vector3:
	return rig.global_basis.x.normalized() * foot.way * rig.gauge()


func _clear_of_edges(rig: ActorRig, p: Vector3, standing := Vector3.INF) -> Vector3:
	# What the shoe needs between its ball and the riser: its toe on the way up, its heel on the way down.
	var slant := -rig.global_basis.z.normalized().dot(_flight.way)
	var shoe := rig.shoe()
	var clear := absf(slant) * (shoe.x if slant > 0.0 else shoe.y) + sqrt(maxf(1.0 - slant * slant, 0.0)) * 0.08 + 0.025
	var spot := _flight.foothold(p, clear, standing)
	if rig.paving.is_valid(): # the floors at both ends are drawn over the one that is felt
		spot.y += rig.paving.call(spot, true)
	return spot


## Over the noses: on the way up the foot rises before it goes forward, on the way down it goes forward before it drops,
## with the heel clear of the edge it has left.
func _path(foot: Foot) -> Vector3:
	var t := foot.swing
	var up := foot.to.y - foot.from.y
	var out := foot.from.lerp(foot.to, smoothstep(0.08, 1.0, t) if up > -0.01 else smoothstep(0.02, 0.86, t))
	var over := 0.05
	if up > 0.01:
		over += _flight.rise * (0.5 + 0.13 / _flight.deep)
	elif up < -1.5 * _flight.rise: # there is a nose between
		over += _flight.rise * 0.6
	out.y = foot.from.y + up * (smoothstep(0.0, 0.8, t) if up > 0.0 else smoothstep(0.45, 1.0, t))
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
	var hips: Node3D = rig.joints.hips
	var stand := hips.global_position.y - here.y
	var base := _flight.slope(here)
	if rig.paving.is_valid():
		base += rig.paving.call(Vector3(here.x, _flight.tread(here), here.z), true) * (1.0 - clampf(_flight.steep(here) * 4.0, 0.0, 1.0))
	var most := base + stand
	var leg := rig.leg() * REACH
	for foot in _feet:
		var spot := foot.at if foot.swing >= 1.0 else foot.to
		var off := Vector2(spot.x - here.x, spot.z - here.z).length()
		# A leg about to come down counts more and more, one about to leave less and less.
		var loose := (1.0 - foot.swing) * 0.5 if foot.swing < 1.0 else maxf(foot.stood - 0.5, 0.0) * 1.2
		if foot.swing > 0.5:
			most = minf(most, spot.y + sqrt(maxf(leg * leg - off * off, leg * leg * 0.3)) + rig.hip_drop() + loose)
	# A spring without bounce: feet change place at once, hips do not.
	var tick := minf(delta, 0.033)
	var goal := base - here.y + clampf(most - base - stand, -GIVE * leg, 0.0)
	_giving += (24.0 * 24.0 * (goal - _give) - 2.0 * 24.0 * _giving) * tick
	_give += _giving * tick
	(rig.joints.rig as Node3D).position.y += _give * on / rig.scale.y
	for foot in _feet:
		rig.put_foot(foot.side, foot.at, on, foot.swing)
