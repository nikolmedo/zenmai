class_name CityMaterials
extends RefCounted
## Shared world materials. One painted surface covers nearly all city geometry.

static var _surface: ShaderMaterial
## One air colour for shader haze, fog and backdrop, so ridges melt into the sky.
const HAZE := Color("b4e0f2")

static var _grain: ImageTexture
static var _leaves: ImageTexture
static var _shade: ShaderMaterial


static func surface() -> ShaderMaterial:
	if _surface == null:
		_surface = ShaderMaterial.new()
		_surface.shader = preload("res://src/presentation/world/city.gdshader")
		_surface.set_shader_parameter("grain", grain())
	return _surface


## Same paint for the outer hills, which lie past the shadow distance.
static func far_surface() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = surface().shader.code.replace("cull_back,", "cull_back, shadows_disabled,")
	m.set_shader_parameter("grain", grain())
	return m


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


static func grain() -> ImageTexture:
	if _grain:
		return _grain
	var noise := FastNoiseLite.new()
	noise.seed = CityLayout.SEED
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.028
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(256, 256)
	image.generate_mipmaps()
	_grain = ImageTexture.create_from_image(image)
	return _grain
