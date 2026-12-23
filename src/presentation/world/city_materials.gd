class_name CityMaterials
extends RefCounted
## Shared world materials. One painted surface covers nearly all city geometry.

static var _surface: ShaderMaterial
static var _grain: ImageTexture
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
