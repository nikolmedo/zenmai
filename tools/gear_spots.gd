extends SceneTree
## Proposes places for the loose gears: reachable on foot from a walking route, spread over the city, some over a jump.
const COUNT := 30


func _initialize() -> void:
	var city: Node3D = load("res://src/presentation/world/city_builder.gd").new()
	root.add_child(city)
	city.build()
	await physics_frame
	await physics_frame
	var space := city.get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var free := PhysicsShapeQueryParameters3D.new()
	free.shape = SphereShape3D.new()
	free.shape.radius = 0.42
	free.collision_mask = 1
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	for route: PackedVector3Array in city.routes():
		for vertex in route:
			for attempt in 5:
				var eye := vertex + Vector3.UP * 1.1
				var goal := eye + Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8))
				if goal.distance_to(eye) < 3.0 or space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, goal, 1)):
					continue
				var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(goal, goal + Vector3.DOWN * 1.6, 1))
				if not floor_hit:
					continue
				var step: float = floor_hit.position.y - vertex.y
				if step < -0.15 or step > 0.95:
					continue
				var jump := rng.randf() < 0.45 or step > 0.25
				var at: Vector3 = floor_hit.position + Vector3.UP * ((2.5 - step * 0.6) if jump else 1.0)
				free.transform.origin = at
				if space.intersect_shape(free, 1).is_empty():
					(high if jump else low).append(at)
	print("candidatos bajos=", low.size(), " altos=", high.size())
	var chosen: Array[Vector3] = [city.point("spawn").origin]
	for i in COUNT:
		var pool := high if i % 2 else low
		var best := pool[0]
		var most := -1.0
		for candidate in pool:
			var near := INF
			for other in chosen:
				near = minf(near, candidate.distance_to(other))
			if near > most:
				most = near
				best = candidate
		chosen.append(best)
	var lines := ""
	for i in range(1, chosen.size()):
		lines += "%sVector3(%.1f, %.2f, %.1f)," % ["\n\t" if i % 5 == 1 else " ", chosen[i].x, chosen[i].y, chosen[i].z]
	print("SPOTS", lines)
	quit()
