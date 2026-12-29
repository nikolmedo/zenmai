class_name CityMaterials
extends RefCounted
## Shared world materials. One painted surface covers nearly all city geometry, upgraded for Engine 2.0
## with a 4-channel seamless procedural noise atlas, soft shadows, crevice AO, and HDRI sky/Mie bounce.

static var _surface: ShaderMaterial
static var _far_mat: ShaderMaterial
static var _foliage_mats: Array[ShaderMaterial] = []
static var _variants := {}
static var _sun_dir := Toon.DEFAULT_SUN_DIR
## Surfaces that each group of meshes never carries, see the NO_* symbols of city.gdshader.
const WALLS: Array[String] = ["GLASS", "TOWER", "PAVE", "GROUND", "GRASS", "STONE", "WOOD", "CLAD", "METAL", "BARK"]
const SHEET: Array[String] = ["TOWER", "PAVE", "GROUND", "GRASS", "STONE", "WOOD", "WALLS", "BARK"]
const TRIM: Array[String] = ["GLASS", "TOWER", "GROUND", "GRASS", "WALLS", "CLAD", "METAL", "BARK"]
const PROPS: Array[String] = ["GLASS", "TOWER", "PAVE", "GROUND", "GRASS", "WALLS", "CLAD"]
const TRAINS: Array[String] = ["TOWER", "PAVE", "GROUND", "GRASS", "STONE", "WALLS", "CLAD", "BARK"]
## Plain paint, which is most of what a house shows besides its walls and windows.
const PAINTED: Array[String] = ["GLASS", "TOWER", "PAVE", "GROUND", "GRASS", "STONE", "WOOD", "WALLS", "CLAD", "METAL", "BARK"]
## The symbol of city.gdshader that leaves out the paint of each kind.
const PAINTS := {CityMesh.GLASS: "GLASS", CityMesh.TOWER: "TOWER", CityMesh.PAVE: "PAVE", CityMesh.SLAB: "SLAB", CityMesh.ASPHALT: "ASPHALT",
	CityMesh.GRASS: "GRASS", CityMesh.STONE: "STONE", CityMesh.WOOD: "WOOD", CityMesh.CLAD: "CLAD", CityMesh.METAL: "METAL",
	CityMesh.BARK: "BARK", CityMesh.PLASTER: "WALLS", CityMesh.BRICK: "WALLS", CityMesh.PANEL: "WALLS"}
## The ground again, one list per kind of floor: the card pays for every surface a material can paint, on every pixel.
const ROADS: Array[String] = ["GLASS", "TOWER", "WALLS", "CLAD", "METAL", "PAVE", "SLAB", "GRASS", "STONE", "WOOD", "BARK"]
const PAVED: Array[String] = ["GLASS", "TOWER", "WALLS", "CLAD", "METAL", "ASPHALT", "GRASS", "STONE", "WOOD", "BARK"]
const LAWNS: Array[String] = ["GLASS", "TOWER", "WALLS", "CLAD", "METAL", "PAVE", "SLAB", "ASPHALT", "STONE", "WOOD", "BARK"]
const KERBS: Array[String] = ["GLASS", "TOWER", "WALLS", "CLAD", "METAL", "PAVE", "SLAB", "ASPHALT", "GRASS", "BARK"]
const FAR: Array[String] = ["PAVE", "GROUND", "CLAD", "METAL", "BARK"]
## One air colour for shader haze, fog and backdrop, so ridges melt into the sky.
const HAZE := Color("b4e0f2")

static var _grain: ImageTexture
static var _street: ImageTexture
static var _leaves: ImageTexture
static var _shade: ShaderMaterial


## Updates the shared world sun direction across the base surface, all compiled variants, foliage, and far terrain.
static func set_sun(dir: Vector3) -> void:
	_sun_dir = dir.normalized()
	if _surface != null:
		_surface.set_shader_parameter("sun_dir", _sun_dir)
	for m: ShaderMaterial in _variants.values():
		m.set_shader_parameter("sun_dir", _sun_dir)
	if _far_mat != null:
		_far_mat.set_shader_parameter("sun_dir", _sun_dir)
	for m: ShaderMaterial in _foliage_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("sun_dir", _sun_dir)


static func track_foliage(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("sun_dir", _sun_dir)
	if mat not in _foliage_mats:
		_foliage_mats.append(mat)


static func sun_dir() -> Vector3:
	return _sun_dir


static func surface() -> ShaderMaterial:
	if _surface == null:
		_surface = ShaderMaterial.new()
		_surface.shader = preload("res://src/presentation/world/city.gdshader")
		_surface.set_shader_parameter("grain", grain())
		_surface.set_shader_parameter("street", street())
		_surface.set_shader_parameter("open_places", _open_places())
		_surface.set_shader_parameter("sun_dir", _sun_dir)
	return _surface


## The same paint without the surfaces named in `missing`: fewer branches for the graphics card.
static func variant(missing: Array[String]) -> ShaderMaterial:
	if not _variants.has(missing):
		var m := surface().duplicate() as ShaderMaterial
		m.shader = Shader.new()
		m.shader.code = _without(missing)
		m.set_shader_parameter("sun_dir", _sun_dir)
		_variants[missing] = m
	return _variants[missing]


## The paint of `missing` less every surface that `kinds`, the bits of CityMesh.kinds(), does not carry either.
static func fitted(kinds: int, missing: Array[String]) -> ShaderMaterial:
	var out := missing.duplicate()
	var kept := {}
	for id: int in PAINTS:
		if kinds & (1 << id):
			kept[PAINTS[id]] = true
	for id: int in PAINTS:
		if not kept.has(PAINTS[id]) and PAINTS[id] not in out:
			out.append(PAINTS[id])
	out.sort()
	return variant(out)


## Groups of surfaces for CityMesh.to_split_mesh, plain paint last because it takes the rest.
static func building_groups() -> Array:
	return [
		[[CityMesh.PLASTER, CityMesh.BRICK, CityMesh.PANEL], variant(WALLS)],
		[[CityMesh.GLASS, CityMesh.CLAD, CityMesh.METAL], variant(SHEET)],
		[[CityMesh.STONE, CityMesh.WOOD, CityMesh.PAVE], variant(TRIM)],
		[[], variant(PAINTED)],
	]


## Groups of surfaces of the ground for CityMesh.to_split_mesh, kerbs and the rest last.
static func ground_groups() -> Array:
	return [
		[[CityMesh.ASPHALT], variant(ROADS)],
		[[CityMesh.PAVE, CityMesh.SLAB], variant(PAVED)],
		[[CityMesh.GRASS], variant(LAWNS)],
		[[], variant(KERBS)],
	]


static func _without(missing: Array[String]) -> String:
	var symbols := ""
	for id in missing:
		symbols += "#define NO_%s\n" % id
	return surface().shader.code.replace("shader_type spatial;\n", "shader_type spatial;\n" + symbols)


## Same paint for the outer hills, which lie past the shadow distance.
static func far_surface() -> ShaderMaterial:
	if _far_mat == null:
		_far_mat = ShaderMaterial.new()
		_far_mat.shader = Shader.new()
		_far_mat.shader.code = _without(FAR).replace("cull_back,", "cull_back, shadows_disabled,")
		_far_mat.set_shader_parameter("grain", grain())
		_far_mat.set_shader_parameter("street", street())
		_far_mat.set_shader_parameter("open_places", _open_places())
		_far_mat.set_shader_parameter("sun_dir", _sun_dir)
	return _far_mat


## Places wide enough for glass to mirror a horizon, as open_places of city.gdshader.
static func _open_places() -> PackedVector4Array:
	var canal := CityLayout.PROMENADE
	# The stadium doors look over the road to their square.
	var forecourt := CityLayout.FORECOURT.expand(Vector2(CityLayout.GATE_X, CityLayout.STADIUM.z + CityLayout.STADIUM_R))
	var places: Array[Rect2] = [CityLayout.PLAZA, forecourt, CityLayout.PARK, CityLayout.QUAY,
		Rect2(-canal, CityLayout.CANAL_START, canal * 2.0, CityLayout.QUAY_Z - CityLayout.CANAL_START)]
	var packed := PackedVector4Array()
	for r in places:
		packed.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	return packed


## Baked look of the avenue in every direction, for reflections in glass.
static func street() -> ImageTexture:
	if _street == null:
		var image := (load("res://src/presentation/world/sky/street.png") as Texture2D).get_image()
		image.generate_mipmaps()
		_street = ImageTexture.create_from_image(image)
	return _street


static func shade() -> ShaderMaterial:
	if _shade == null:
		_shade = ShaderMaterial.new()
		_shade.shader = preload("res://src/presentation/world/shade.gdshader")
	return _shade


static func backdrop() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func barrier() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/presentation/world/barrier.gdshader")
	return m


## Cluster of overlapping leaves in three tones; shared by trees, hedges and ivy.
static func leaves() -> ImageTexture:
	if _leaves:
		return _leaves
	var image := Image.create_empty(192, 192, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.5, 0.5, 0.5, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED
	for i in 96:
		var a := rng.randf() * TAU
		var from := Vector2(96, 96) + Vector2.from_angle(a) * lerpf(70.0, 8.0, i / 96.0) * rng.randf_range(0.75, 1.0)
		var dir := Vector2.from_angle(a + rng.randf_range(-0.8, 0.8))
		var long := rng.randf_range(20.0, 27.0)
		var tone: float = [0.2, 0.55, 0.55, 0.9][rng.randi() % 4]
		var u := 0.0
		while u < long:
			var half := 6.2 * sin(PI * pow(u / long, 0.8))
			var v := -half
			while v <= half:
				var p := from + dir * u + dir.orthogonal() * v
				if p.x > 2 and p.y > 2 and p.x < 190 and p.y < 190:
					image.set_pixel(int(p.x), int(p.y), Color(tone, 0, 0, 1))
				v += 0.7
			u += 0.7
	image.generate_mipmaps()
	_leaves = ImageTexture.create_from_image(image)
	return _leaves


## 4-channel seamless procedural noise atlas (256x256 RGBA8) with mipmaps:
## R: macro fBM simplex (weathering washes, damp pools, lawns)
## G: medium cellular/stone grain (asphalt aggregate, stone pores, concrete)
## B: fine high-frequency grit (stucco sand, brushed micro-grain, capillary water chop)
## A: directional streaks (wood fibers, rain runoff, anisotropic metal grain)
static func grain() -> ImageTexture:
	if _grain:
		return _grain
	const N := 256
	var n_macro := FastNoiseLite.new()
	n_macro.seed = CityLayout.SEED
	n_macro.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_macro.frequency = 0.028
	n_macro.fractal_octaves = 4

	var n_med := FastNoiseLite.new()
	n_med.seed = CityLayout.SEED + 19
	n_med.noise_type = FastNoiseLite.TYPE_CELLULAR
	n_med.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n_med.frequency = 0.085
	n_med.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_med.fractal_octaves = 2

	var n_fine := FastNoiseLite.new()
	n_fine.seed = CityLayout.SEED + 53
	n_fine.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_fine.frequency = 0.19
	n_fine.fractal_octaves = 3

	var n_streak := FastNoiseLite.new()
	n_streak.seed = CityLayout.SEED + 97
	n_streak.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_streak.frequency = 0.055
	n_streak.fractal_octaves = 4
	n_streak.domain_warp_enabled = true
	n_streak.domain_warp_amplitude = 16.0
	n_streak.domain_warp_frequency = 0.045

	var r_bytes := n_macro.get_seamless_image(N, N).get_data()
	var g_bytes := n_med.get_seamless_image(N, N).get_data()
	var b_bytes := n_fine.get_seamless_image(N, N).get_data()
	var s_bytes := n_streak.get_seamless_image(N, N).get_data()

	var rgba := PackedByteArray()
	rgba.resize(N * N * 4)
	for y in N:
		var row := y * N
		var sy := (y >> 1) * N
		for x in N:
			var idx := row + x
			var o := idx * 4
			rgba[o] = r_bytes[idx]
			rgba[o + 1] = g_bytes[idx]
			rgba[o + 2] = b_bytes[idx]
			# Gentle organic domain-warped fiber flow (2x stretch, zero harsh barcode striping).
			rgba[o + 3] = s_bytes[sy + ((x * 2) & (N - 1))]
	var image := Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, rgba)
	image.generate_mipmaps()
	_grain = ImageTexture.create_from_image(image)
	return _grain
