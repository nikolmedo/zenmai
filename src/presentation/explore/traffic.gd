class_name Traffic
extends RefCounted
## Whoever walks or rides the streets gives way to the bodies listed here.

static var _heeded: Array[Node3D] = []
static var _riders: Array[Node3D] = []
static var _walkers: Array[Node3D] = []


static func heed(bodies: Array[Node3D]) -> void:
	_heeded = bodies


## True when somebody stands within `radius` of `point`, measured on the ground.
static func near(point: Vector3, radius: float) -> bool:
	for body in _heeded:
		if is_instance_valid(body) and absf(body.global_position.y - point.y) < 1.8:
			var to := body.global_position - point
			if to.x * to.x + to.z * to.z < radius * radius:
				return true
	return false


## Meters of free way from `from` along the level unit vector `ahead`, at most `reach`.
## `half` is half the width that has to stay free.
static func way(from: Vector3, ahead: Vector3, reach: float, half: float) -> float:
	var free := reach
	for body in _heeded:
		if not is_instance_valid(body) or absf(body.global_position.y - from.y) > 1.8:
			continue
		var to := body.global_position - from
		var along := to.x * ahead.x + to.z * ahead.z
		if along > -0.15 and along < free and absf(to.x * ahead.z - to.z * ahead.x) < half:
			free = maxf(along, 0.0)
	return free


static func walk(walker: Node3D) -> void:
	if not _walkers.has(walker):
		_walkers.append(walker)


static func leave(walker: Node3D) -> void:
	_walkers.erase(walker)


## Meters of free way from `me` along `ahead`, at most `reach`, before a stroller or their karakuri who goes the same
## way: a quick one stays behind a slow one. Of two who are each ahead of the other, as in a corner, one goes on.
static func queue(me: Node3D, ahead: Vector3, reach: float, half: float) -> float:
	var free := reach
	for other in _walkers:
		if other == me or not other.visible:
			continue
		var to := other.global_position - me.global_position
		if to.x * to.x + to.z * to.z > (reach + 1.5) * (reach + 1.5) or absf(to.y) > 1.8:
			continue
		var theirs: Vector3 = other.heading
		if theirs.x * ahead.x + theirs.z * ahead.z < 0.3:
			continue
		if to.x * theirs.x + to.z * theirs.z < 0.0 and me.get_instance_id() < other.get_instance_id():
			continue
		for body: Node3D in [other, other.partner]:
			if body == null:
				continue
			to = body.global_position - me.global_position
			var along := to.x * ahead.x + to.z * ahead.z
			if along > 0.0 and along < free and absf(to.x * ahead.z - to.z * ahead.x) < half:
				free = along
	return free


## True when a stroller is crossing within `radius` of `point`. They walk on, so whoever rides only has to wait;
## hidden ones stand still, and nobody waits for them.
## `along` is the level way a road runs through `point`: a stroller who keeps `clear` to its side, walking along
## it or stopped at a shop front, is beside the road and is ridden past.
static func walker_near(point: Vector3, radius: float, along := Vector3.ZERO, clear := 0.0) -> bool:
	for other in _walkers:
		if not other.visible:
			continue
		var to := other.global_position - point
		if to.x * to.x + to.z * to.z < radius * radius:
			if along != Vector3.ZERO and other.has_method("keeps_off") and other.keeps_off(point, along, clear):
				continue
			return true
	return false


static func ride(rider: Node3D) -> void:
	if not _riders.has(rider):
		_riders.append(rider)


static func park(rider: Node3D) -> void:
	_riders.erase(rider)


## True when another rider going the same way is ahead of `me` and within `radius` of `point`.
static func rider_near(me: Node3D, point: Vector3, radius: float) -> bool:
	var forward := -me.global_basis.z
	for other in _riders:
		if other == me or not is_instance_valid(other):
			continue
		var to := other.global_position - me.global_position
		var same_way := -other.global_basis.z
		if to.x * forward.x + to.z * forward.z > 0.5 and same_way.x * forward.x + same_way.z * forward.z > 0.3:
			var off := other.global_position - point
			if off.x * off.x + off.z * off.z < radius * radius:
				return true
	return false
