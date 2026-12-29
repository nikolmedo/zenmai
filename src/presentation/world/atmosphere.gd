class_name Atmosphere
extends Node3D
## Engine 2.0 Atmospheric Lighting & Particle System:
## Batched volumetric sun shafts + zero-CPU camera-wrapped sunlit dust motes, drifting sakura petals/leaves,
## and coastal sea-mist sparkles. Deterministic, collision-free, and safe across _exit_tree / _enter_tree.

const _BEAM_SHADER := preload("res://src/presentation/world/volumetric_beam.gdshader")
const _PARTICLE_SHADER := preload("res://src/presentation/world/ambient_particle.gdshader")

static var _beam_mesh: ArrayMesh
static var _quad_mesh: QuadMesh

var _beam_mat: ShaderMaterial
var _particle_mats: Array[ShaderMaterial] = []


## Full coastal atmosphere for Shiokaze: volumetric shafts at key vistas plus camera-wrapped particles.
static func for_city(sun_dir: Vector3) -> Atmosphere:
	var atmo := Atmosphere.new()
	atmo.name = "Atmosphere"
	var sdir := sun_dir.normalized()

	# Curated volumetric light shafts: [target_ground_pos, radius_bottom, length, strength]
	var shafts: Array = [
		# Shrine torii stairs & sacred cedar grove (iconic golden shafts).
		[Vector3(20.0, 2.2, -74.0), 3.6, 26.0, 1.25],
		[Vector3(17.5, 5.4, -84.0), 3.2, 24.0, 1.15],
		[Vector3(22.5, 8.8, -94.0), 3.4, 24.0, 1.20],
		[Vector3(20.0, 13.5, -106.0), 4.0, 26.0, 1.05],
		# Canal promenade & arched bridges.
		[Vector3(-4.0, -0.5, 34.0), 3.8, 28.0, 0.92],
		[Vector3(-7.0, -0.5, 8.0), 3.6, 28.0, 0.88],
		[Vector3(-10.0, -0.5, -22.0), 3.8, 28.0, 0.90],
		[Vector3(-12.0, -0.5, -52.0), 3.6, 26.0, 0.85],
		# Central Plaza & clockwork shops.
		[Vector3(34.0, 0.2, 39.0), 4.4, 30.0, 0.82],
		[Vector3(46.0, 0.2, 46.0), 4.0, 28.0, 0.78],
		[Vector3(24.0, 0.2, 34.0), 3.2, 24.0, 0.72],
		# Av. Marea & western street canyons / arcade.
		[Vector3(-82.0, 0.2, 2.0), 3.4, 26.0, 0.85],
		[Vector3(-62.0, 0.2, -2.0), 3.4, 26.0, 0.80],
		[Vector3(-36.0, 0.2, 31.0), 3.2, 24.0, 0.88],
		# Park & blossom grove.
		[Vector3(-83.0, 0.2, -38.0), 4.2, 28.0, 0.95],
		[Vector3(-74.0, 0.2, -48.0), 3.6, 26.0, 0.85],
		# Stadium forecourt & east rail vista.
		[Vector3(82.0, 0.2, 16.0), 4.6, 32.0, 0.85],
		[Vector3(86.0, 2.0, -14.0), 5.0, 34.0, 0.80],
		# Harbour quay, docks & Lighthouse promontory.
		[Vector3(14.0, -0.8, 96.0), 5.4, 36.0, 0.95],
		[Vector3(68.0, -0.8, 102.0), 5.8, 38.0, 0.92],
		[Vector3(98.0, 4.0, 112.0), 6.2, 42.0, 1.05],
		[Vector3(-76.0, -0.8, 86.0), 4.8, 32.0, 0.85],
	]
	atmo._add_beams(shafts, sdir, 0.105)
	atmo._add_particles("DustMotes", 0, 240, Vector3(34.0, 13.0, 34.0), sdir, 0.35, 24.0, 0.78, 101)
	atmo._add_particles("PetalsLeaves", 1, 96, Vector3(38.0, 14.0, 38.0), sdir, 0.25, 18.0, 0.90, 211)
	atmo._add_particles("SeaMist", 2, 104, Vector3(44.0, 6.0, 44.0), sdir, CityLayout.WATER_Y + 0.15, 3.8, 0.48, 307)
	return atmo


## Tailored volumetric shafts and atmospheric particles for each duel arena.
static func for_arena(kind: String, sun_dir: Vector3) -> Atmosphere:
	var atmo := Atmosphere.new()
	atmo.name = "Atmosphere"
	var sdir := sun_dir.normalized()
	var shafts: Array = []
	match kind:
		"shrine":
			shafts = [
				[Vector3(-4.5, 0.2, -5.5), 3.0, 22.0, 1.15],
				[Vector3(4.5, 0.2, -4.0), 2.8, 22.0, 1.05],
				[Vector3(0.0, 0.2, 1.5), 3.4, 24.0, 0.90],
			]
		"stadium":
			shafts = [
				[Vector3(-3.0, 0.2, -1.5), 4.2, 30.0, 0.92],
				[Vector3(3.5, 0.2, 1.5), 4.0, 30.0, 0.86],
			]
		"dock", "lighthouse":
			shafts = [
				[Vector3(-5.0, 0.2, -4.0), 4.2, 28.0, 0.95],
				[Vector3(5.0, 0.2, 2.0), 4.4, 28.0, 0.88],
			]
		_:
			shafts = [
				[Vector3(-3.5, 0.2, -2.5), 3.6, 26.0, 0.85],
				[Vector3(4.0, 0.2, 2.5), 3.4, 26.0, 0.80],
			]
	atmo._add_beams(shafts, sdir, 0.064)
	atmo._add_particles("ArenaDust", 0, 120, Vector3(24.0, 10.0, 24.0), sdir, 0.25, 14.0, 0.54, 409)
	if kind in ["shrine", "plaza"]:
		atmo._add_particles("ArenaPetals", 1, 44, Vector3(24.0, 10.0, 24.0), sdir, 0.20, 12.0, 0.82, 503)
	return atmo


## Updates sun direction across beams and particles if lighting changes.
func set_sun(sun_dir: Vector3) -> void:
	var sdir := sun_dir.normalized()
	if _beam_mat != null:
		_beam_mat.set_shader_parameter("sun_dir", sdir)
	for mat in _particle_mats:
		mat.set_shader_parameter("sun_dir", sdir)


func _add_beams(shafts: Array, sun_dir: Vector3, strength: float) -> void:
	if shafts.is_empty():
		return
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = _BEAM_SHADER
	_beam_mat.set_shader_parameter("grain", CityMaterials.grain())
	_beam_mat.set_shader_parameter("sun_dir", sun_dir)
	_beam_mat.set_shader_parameter("global_strength", strength)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _get_beam_mesh()
	mm.instance_count = shafts.size()

	# Align cylinder local +Y axis directly along `sun_dir`.
	var up := sun_dir.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up).normalized()
	var align := Basis(side, up, fwd)

	for i in shafts.size():
		var s: Array = shafts[i]
		var base_pos: Vector3 = s[0]
		var radius: float = s[1]
		var length: float = s[2]
		var power: float = s[3]
		var scaled := align.scaled(Vector3(radius, length, radius))
		mm.set_instance_transform(i, Transform3D(scaled, base_pos))
		mm.set_instance_custom_data(i, Color(power, fmod(i * 0.371, 1.0), 0.0, 0.0))

	var node := MultiMeshInstance3D.new()
	node.name = "VolumetricBeams"
	node.multimesh = mm
	node.material_override = _beam_mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-250, -30, -250), Vector3(500, 120, 500))
	add_child(node)


func _add_particles(label: String, mode: int, count: int, box: Vector3, sun_dir: Vector3, min_y: float, max_y: float, opacity: float, seed_id: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = _PARTICLE_SHADER
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("box_size", box)
	mat.set_shader_parameter("sun_dir", sun_dir)
	mat.set_shader_parameter("min_world_y", min_y)
	mat.set_shader_parameter("max_world_y", max_y)
	mat.set_shader_parameter("opacity", opacity)
	_particle_mats.append(mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _get_quad_mesh()
	mm.instance_count = count

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))

	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Wide bounds so the camera-wrapped shader volume is never frustum-culled.
	node.custom_aabb = AABB(Vector3(-420, -60, -420), Vector3(840, 220, 840))
	add_child(node)


## Open tapered cone/cylinder (y = 0..1, radius_bottom = 1.0, radius_top = 0.42) with smooth radial normals.
static func _get_beam_mesh() -> ArrayMesh:
	if _beam_mesh != null:
		return _beam_mesh
	const SEGS := 14
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in SEGS + 1:
		var u := float(i) / SEGS
		var a := u * TAU
		var ca := cos(a)
		var sa := sin(a)
		var n := Vector3(ca, 0.25, sa).normalized()
		verts.append(Vector3(ca * 1.0, 0.0, sa * 1.0))
		norms.append(n)
		uvs.append(Vector2(u, 0.0))
		verts.append(Vector3(ca * 0.42, 1.0, sa * 0.42))
		norms.append(n)
		uvs.append(Vector2(u, 1.0))
	for i in SEGS:
		var b := i * 2
		indices.append_array([b, b + 1, b + 2, b + 2, b + 1, b + 3])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_NORMAL] = norms
	data[Mesh.ARRAY_TEX_UV] = uvs
	data[Mesh.ARRAY_INDEX] = indices
	_beam_mesh = ArrayMesh.new()
	_beam_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return _beam_mesh


static func _get_quad_mesh() -> QuadMesh:
	if _quad_mesh == null:
		_quad_mesh = QuadMesh.new()
		_quad_mesh.size = Vector2(2.0, 2.0)
	return _quad_mesh
