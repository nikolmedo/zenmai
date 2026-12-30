extends SceneTree
## Lists the ends of cylinders that nothing closes: `CityMesh.cylinder` draws a side and a top, so whatever hangs,
## juts out or stands on legs is a shell one looks into from the street.
##   tools/godot.sh --headless --path . --script res://tools/audit_open.gd            by the line that drew them
##   tools/godot.sh --headless --path . --script res://tools/audit_open.gd -- 0.3     only those 0.3 m wide or more
## The full list goes to artifacts/open_ends.txt. An end counts as open when less than three quarters of it has a
## face within 0.3 m in front. "down" is seen from below (above 1.7 m), "up" from above (below 1.5 m), "side" from
## anywhere. It is a list to look at, not a verdict: a lamp shade is open on purpose. Only two of each prop are tried.
## The street finds, the people and the robots are not built here.

const REACH := 0.3
const RING: Array[float] = [0.0, 0.5, 0.5, 0.5, 0.5, 0.85, 0.85, 0.85, 0.85, 0.85, 0.85, 0.85, 0.85]

var _cells := {}
var _tris := PackedVector3Array()
var _big := PackedInt32Array()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	CityMesh.probe = true
	var world := Node3D.new()
	root.add_child(world)
	var city := CityBuilder.new()
	world.add_child(city)
	city.build()
	var least := 0.1
	for word: String in OS.get_cmdline_user_args():
		if word.is_valid_float():
			least = word.to_float()
	# Every end in the world, with the mesh it belongs to when that mesh is a prop set down many times.
	var ends: Array[Dictionary] = []
	var statics: Array[MeshInstance3D] = []
	for node: Node in city.find_children("*", "GeometryInstance3D", true, false):
		if node.get_viewport() != root:
			continue
		if node is MeshInstance3D:
			statics.append(node)
			_take(ends, node.mesh, node.global_transform, null)
		elif node is MultiMeshInstance3D:
			for i in mini(2, node.multimesh.instance_count):
				_take(ends, node.multimesh.mesh, node.global_transform * node.multimesh.get_instance_transform(i), node.multimesh.mesh)
	ends = ends.filter(func(e: Dictionary) -> bool: return e.r * 2.0 >= least)
	for e in ends:
		var low := Vector3i(((e.at as Vector3) - Vector3.ONE * (e.r + REACH)).floor())
		var high := Vector3i(((e.at as Vector3) + Vector3.ONE * (e.r + REACH)).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					_cells[Vector3i(x, y, z)] = []
	for node in statics:
		_index(node.mesh, node.global_transform)
	var own := {}
	var by_site := {}
	var lines: Array[String] = []
	for e in ends:
		var near := PackedVector3Array()
		var seen := {}
		var at: Vector3 = e.at
		var low := Vector3i((at - Vector3.ONE * (e.r + REACH)).floor())
		var high := Vector3i((at + Vector3.ONE * (e.r + REACH)).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					for i: int in _cells[Vector3i(x, y, z)]:
						if not seen.has(i):
							seen[i] = true
							near.append_array(_tris.slice(i, i + 3))
		for i in _big:
			near.append_array(_tris.slice(i, i + 3))
		if e.mesh:
			if not own.has(e.mesh):
				own[e.mesh] = _triangles(e.mesh, Transform3D.IDENTITY)
			var local: PackedVector3Array = own[e.mesh]
			var back: Transform3D = (e.frame as Transform3D).affine_inverse()
			var here := back * at
			var span: float = (e.r + REACH) / maxf((e.frame as Transform3D).basis.get_scale().x, 0.01)
			for i in range(0, local.size(), 3):
				var mid := (local[i] + local[i + 1] + local[i + 2]) / 3.0
				if mid.distance_to(here) < span + local[i].distance_to(mid):
					near.append_array((e.frame as Transform3D) * local.slice(i, i + 3))
		var out: Vector3 = e.out
		var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
		var other := out.cross(side)
		var hit := 0
		for k in RING.size():
			var a := TAU * k / 4.0 if k < 5 else TAU * (k - 5) / 8.0 + 0.2
			var from: Vector3 = at + (side * cos(a) + other * sin(a)) * e.r * RING[k] - out * 0.04
			for i in range(0, near.size(), 3):
				var p: Variant = Geometry3D.ray_intersects_triangle(from, out, near[i], near[i + 1], near[i + 2])
				if p == null:
					p = Geometry3D.ray_intersects_triangle(from, out, near[i], near[i + 2], near[i + 1])
				if p != null and (p as Vector3).distance_to(from) < REACH + 0.04:
					hit += 1
					break
		var covered := float(hit) / RING.size()
		var way := "down" if out.y < -0.7 else ("up" if out.y > 0.7 else "side")
		var shown := covered < 0.75 and (way == "side" or (way == "down" and at.y > 1.7) or (way == "up" and at.y < 1.5))
		var row: Dictionary = by_site.get_or_add(e.site, {"count": 0, "open": 0, "r": 0.0, "at": Vector3.ZERO, "way": "", "covered": 1.0})
		row.count += 1
		if shown:
			row.open += 1
			lines.append("%s  %s  r=%.2f  covered=%.2f  at %.1f %.1f %.1f" % [CityMesh.probe_sites[e.site], way, e.r, covered, at.x, at.y, at.z])
			if e.r > row.r:
				row.r = e.r
				row.at = at
				row.way = way
				row.covered = covered
	var file := FileAccess.open("res://artifacts/open_ends.txt", FileAccess.WRITE)
	lines.sort()
	file.store_string("\n".join(lines) + "\n")
	var sites: Array = by_site.keys().filter(func(id: int) -> bool: return by_site[id].open > 0)
	sites.sort_custom(func(a: int, b: int) -> bool: return by_site[a].r > by_site[b].r)
	var sum := FileAccess.open("res://artifacts/open_sites.txt", FileAccess.WRITE)
	for id: int in sites:
		var row: Dictionary = by_site[id]
		sum.store_line("%-44s %-4s r=%.2f open=%d of %d covered=%.2f at %.1f %.1f %.1f" % [CityMesh.probe_sites[id], row.way, row.r, row.open, row.count, row.covered, row.at.x, row.at.y, row.at.z])
	print("open ends=%d of %d sites=%d of %d" % [lines.size(), ends.size(), sites.size(), by_site.size()])
	quit(0)


func _take(ends: Array[Dictionary], mesh: Mesh, frame: Transform3D, prop: Mesh) -> void:
	if not CityMesh.probe_meshes.has(mesh):
		return
	var points: PackedVector3Array = frame * (CityMesh.probe_meshes[mesh][0] as PackedVector3Array)
	var sites: PackedInt32Array = CityMesh.probe_meshes[mesh][1]
	for i in sites.size():
		var at := points[i * 3]
		ends.append({"at": at, "r": at.distance_to(points[i * 3 + 1]), "out": (points[i * 3 + 2] - at).normalized(), "site": sites[i], "mesh": prop, "frame": frame})


func _triangles(mesh: Mesh, frame: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in mesh.get_surface_count():
		var data := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = frame * (data[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		if data[Mesh.ARRAY_INDEX] == null:
			out.append_array(v.slice(0, v.size() - v.size() % 3))
			continue
		var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		for i in range(0, index.size() - 2, 3):
			if v[index[i + 1]] != v[index[i + 2]]:
				out.append_array([v[index[i]], v[index[i + 1]], v[index[i + 2]]])
	return out


func _index(mesh: Mesh, frame: Transform3D) -> void:
	var tris := _triangles(mesh, frame)
	for i in range(0, tris.size(), 3):
		var a := tris[i]
		var b := tris[i + 1]
		var c := tris[i + 2]
		var low := Vector3i(Vector3(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)), minf(a.z, minf(b.z, c.z))).floor())
		var high := Vector3i(Vector3(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)), maxf(a.z, maxf(b.z, c.z))).floor())
		var size := high - low + Vector3i.ONE
		var at := -1
		if size.x * size.y * size.z > 4000:
			at = _tris.size()
			_tris.append_array([a, b, c])
			_big.append(at)
			continue
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					var cell := Vector3i(x, y, z)
					if _cells.has(cell):
						if at < 0:
							at = _tris.size()
							_tris.append_array([a, b, c])
						(_cells[cell] as Array).append(at)
