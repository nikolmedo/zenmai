class_name TownAmbience
extends Node3D
## Spatial environmental soundscape for Shiokaze.
## Each ambient layer is positioned at the closest real source (coastline, canal bank, park,
## plaza, shrine plateau, passing monorail, cable car) and smoothly fades to silence outside its reach.

const SEA_INNER := 4.0
const SEA_OUTER := 28.0
const CANAL_INNER := 1.5
const CANAL_OUTER := 11.5
const PARK_INNER := 2.0
const PARK_OUTER := 24.0
const CROWD_REACH := 18.0
const SHRINE_SPOT := Vector3(20.0, CityLayout.PLATEAU_Y, -110.0)
const SHRINE_INNER := 10.0
const SHRINE_OUTER := 34.0
const TRAIN_INNER := 14.0
const TRAIN_OUTER := 58.0
const GONDOLA_OUTER := 18.0
const FADE_SPEED := 3.5

var _city: CityBuilder
var _trains: RailTrains
var _gondolas: GondolaLine
var _layers := {} ## id -> {player: AudioStreamPlayer3D, level: float, base_db: float}
var _gull_wait := 8.0
var _crowd_scan := 0.0
var _crowd_pos := Vector3.ZERO
var _crowd_target := 0.0


func setup(city: CityBuilder) -> void:
	_city = city
	_trains = city.get_node_or_null("Trains") as RailTrains
	_gondolas = city.get_node_or_null("Gondolas") as GondolaLine
	_add_layer("sea", SEA_OUTER + 6.0, 8.5, -5.5)
	_add_layer("canal", CANAL_OUTER + 3.0, 4.0, -10.5)
	_add_layer("park", PARK_OUTER + 4.0, 7.0, -10.0)
	_add_layer("plaza", CROWD_REACH + 6.0, 7.5, -17.5)
	_add_layer("shrine", SHRINE_OUTER + 4.0, 8.0, -9.5)
	_add_layer("train", TRAIN_OUTER + 8.0, 16.0, 2.0)
	_add_layer("gondola", GONDOLA_OUTER + 4.0, 5.0, -14.5)


func _exit_tree() -> void:
	for entry: Dictionary in _layers.values():
		var player: AudioStreamPlayer3D = entry.player
		player.stop()
		player.volume_db = Audio.SILENCE
		entry.level = 0.0


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or delta <= 0.0:
		return
	var pos := camera.global_position
	var flat := Vector2(pos.x, pos.z)

	# 1. Sea waves — strictly near the quay, piers and lighthouse promontory.
	var sea_pt := _nearest_sea(flat)
	var sea_dist := flat.distance_to(sea_pt)
	var sea_gain := _falloff(sea_dist, SEA_INNER, SEA_OUTER)
	_update_layer("sea", Vector3(sea_pt.x, CityLayout.WATER_Y, sea_pt.y), sea_gain, delta)

	# Occasional seagulls only when near the coast, placed out over the water.
	if sea_dist < SEA_OUTER:
		_gull_wait -= delta
		if _gull_wait <= 0.0:
			_gull_wait = randf_range(11.0, 22.0)
			var gull_pos := Vector3(
				sea_pt.x + randf_range(-10.0, 10.0),
				randf_range(9.0, 17.0),
				maxf(sea_pt.y + randf_range(6.0, 16.0), CityLayout.QUAY_Z + 5.0),
			)
			Audio.play_at("gull", gull_pos, 48.0, 9.0, -9.0)
	else:
		_gull_wait = maxf(_gull_wait, 4.0)

	# 2. Canal water — strictly along the canal corridor, fading into the sea at the mouth.
	var canal_z := clampf(flat.y, CityLayout.CANAL_START, CityLayout.QUAY_Z - 2.0)
	var canal_cx := CityLayout.canal_x(canal_z)
	var canal_pt := Vector2(canal_cx, canal_z)
	var canal_dist := maxf(flat.distance_to(canal_pt) - CityLayout.CANAL_HALF, 0.0)
	var mouth_blend := 1.0 - smoothstep(CityLayout.QUAY_Z - 10.0, CityLayout.QUAY_Z, flat.y)
	var canal_gain := _falloff(canal_dist, CANAL_INNER, CANAL_OUTER) * mouth_blend
	_update_layer("canal", Vector3(canal_cx, CityLayout.WATER_Y, canal_z), canal_gain, delta)

	# 3. Park foliage & songbirds — strictly in and around the park.
	var park_pt := _nearest_rect(flat, CityLayout.PARK)
	var park_dist := flat.distance_to(park_pt)
	_update_layer("park", Vector3(park_pt.x, 2.5, park_pt.y), _falloff(park_dist, PARK_INNER, PARK_OUTER), delta)

	# 4. Crowd & conversation murmur — driven dynamically by nearby talking / gathered NPCs.
	_crowd_scan -= delta
	if _crowd_scan <= 0.0:
		_crowd_scan = 0.25
		_scan_crowd(pos)
	_update_layer("plaza", _crowd_pos, _crowd_target, delta)

	# 5. Shrine breeze & wind chimes — only up on the northern plateau.
	var shrine_dist := pos.distance_to(SHRINE_SPOT)
	var climb_factor := smoothstep(4.0, CityLayout.PLATEAU_Y - 1.5, pos.y)
	_update_layer("shrine", SHRINE_SPOT + Vector3(0.0, 2.0, 0.0), _falloff(shrine_dist, SHRINE_INNER, SHRINE_OUTER) * climb_factor, delta)

	# 6. Elevated monorail — tracks the nearest passing train car with fast response for high speed.
	if _trains:
		var train_pt := _trains.nearest_car(pos)
		var train_dist := pos.distance_to(train_pt)
		var train_gain := 1.0 - smoothstep(TRAIN_INNER, TRAIN_OUTER, train_dist) if train_dist < TRAIN_OUTER else 0.0
		_update_layer("train", train_pt, train_gain, delta, 9.0)

	# 7. Cable car — tracks the nearest passing gondola cabin.
	if _gondolas:
		var gondola_pt := _gondolas.nearest_car(pos)
		var gondola_dist := pos.distance_to(gondola_pt)
		_update_layer("gondola", gondola_pt, _falloff(gondola_dist, 5.0, GONDOLA_OUTER), delta)


func _add_layer(id: String, max_dist: float, unit_size: float, base_db: float) -> void:
	var player := Audio.make_loop_3d(id, max_dist, unit_size)
	add_child(player)
	_layers[id] = {"player": player, "level": 0.0, "base_db": base_db}


func _update_layer(id: String, at: Vector3, target: float, delta: float, speed := FADE_SPEED) -> void:
	var entry: Dictionary = _layers[id]
	var player: AudioStreamPlayer3D = entry.player
	var level: float = lerpf(entry.level, target, 1.0 - exp(-delta * speed))
	if target <= 0.0005 and level < 0.004:
		level = 0.0
	entry.level = level
	if level <= 0.0:
		if player.playing:
			player.stop()
		return
	player.global_position = at
	player.volume_db = entry.base_db + linear_to_db(level)
	if not player.playing and player.stream != null:
		player.play(randf() * maxf(player.stream.get_length() - 0.1, 0.0))


## Measures nearby talking and gathered NPCs to position and scale conversation murmurs naturally.
func _scan_crowd(pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		_crowd_target = 0.0
		return
	var reach_sq := CROWD_REACH * CROWD_REACH
	var weight_sum := 0.0
	var weighted_pos := Vector3.ZERO
	for child in parent.get_children():
		if not (child is Npc and child.visible):
			continue
		var p: Vector3 = child.global_position
		var d2 := p.distance_squared_to(pos)
		if d2 >= reach_sq:
			continue
		var dist := sqrt(d2)
		var near := 1.0 - smoothstep(3.0, CROWD_REACH, dist)
		# People actively in conversation contribute most to chatter; bystanders add gentle presence.
		var w := near * (1.5 if child.chat != null else 0.45)
		weight_sum += w
		weighted_pos += (p + Vector3(0.0, 1.45, 0.0)) * w
	if weight_sum < 1.8:
		_crowd_target = 0.0
		return
	_crowd_pos = weighted_pos / weight_sum
	_crowd_target = clampf((weight_sum - 1.5) / 6.5, 0.0, 1.0)


## Smooth natural roll-off: 1.0 inside `inner`, 0.0 at or beyond `outer`.
static func _falloff(dist: float, inner: float, outer: float) -> float:
	if dist >= outer:
		return 0.0
	var t := 1.0 - smoothstep(inner, outer, dist)
	return t * t


static func _nearest_rect(p: Vector2, rect: Rect2) -> Vector2:
	return Vector2(clampf(p.x, rect.position.x, rect.end.x), clampf(p.y, rect.position.y, rect.end.y))


## Closest point on the open sea edge (south of quay, around piers and lighthouse promontory).
static func _nearest_sea(p: Vector2) -> Vector2:
	# Main quay edge west of the lighthouse promontory.
	var best := Vector2(clampf(p.x, -124.0, CityLayout.PROMONTORY.position.x), CityLayout.QUAY_Z)
	var best_d2 := p.distance_squared_to(best)
	# Lighthouse promontory edges facing the sea (west, south, east).
	var pr := CityLayout.PROMONTORY
	var edges: Array[Vector2] = [
		Vector2(pr.position.x, clampf(p.y, pr.position.y, pr.end.y)),
		Vector2(clampf(p.x, pr.position.x, pr.end.x), pr.end.y),
		Vector2(pr.end.x, clampf(p.y, pr.position.y, pr.end.y)),
	]
	# Water flanks along both wooden piers.
	for pier in CityLayout.PIERS:
		edges.append(Vector2(pier.position.x, clampf(p.y, pier.position.y, pier.end.y)))
		edges.append(Vector2(pier.end.x, clampf(p.y, pier.position.y, pier.end.y)))
		edges.append(Vector2(clampf(p.x, pier.position.x, pier.end.x), pier.end.y))
	for pt in edges:
		var d2 := p.distance_squared_to(pt)
		if d2 < best_d2:
			best_d2 = d2
			best = pt
	# If the listener is already out over the water (south of quay and outside promontory), clamp right beneath them.
	if p.y > CityLayout.QUAY_Z and not pr.has_point(p):
		var on_pier := false
		for pier in CityLayout.PIERS:
			if pier.has_point(p):
				on_pier = true
				break
		if not on_pier:
			return p
	return best
