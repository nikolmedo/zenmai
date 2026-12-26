class_name Toon
extends RefCounted
## Shared cel-shaded materials. Cached so equal requests reuse one material.

const INK := Color("2b2430")
const INDIGO := Color("34508c")
const SEA := Color("2f9fa8")
const CREAM := Color("f6ead2")
const VERMILION := Color("e2543b")
const CORAL := Color("f58f6c")
const LEAF := Color("6fae58")
const BRASS := Color("c9984a")
const WOOD := Color("8a5a3c")

const _TOON := preload("res://src/presentation/shaders/toon.gdshader")
const _OUTLINE := preload("res://src/presentation/shaders/outline.gdshader")
static var _cache := {}
static var _bare := {}
static var _film: ImageTexture3D


## Options: gloss (0-1), metal (0-1: greys are bare metal), glow (energy), outline (pixels, 0 disables), calm (metres the far outline steps back), rim (0-1).
static func material(color: Color, options := {}) -> ShaderMaterial:
	var key := "%s|%s" % [color.to_html(), options]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = _TOON
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("gloss", options.get("gloss", 0.0))
	mat.set_shader_parameter("metal", options.get("metal", 0.0))
	mat.set_shader_parameter("rim", options.get("rim", 0.15))
	if options.get("glow", 0.0) > 0.0:
		mat.set_shader_parameter("emission_color", color)
		mat.set_shader_parameter("emission_energy", options.glow)
	var width: float = options.get("outline", 0.0)
	if width > 0.0:
		var hull := ShaderMaterial.new()
		hull.shader = _OUTLINE
		hull.set_shader_parameter("width", width)
		hull.set_shader_parameter("calm", options.get("calm", 0.0))
		mat.next_pass = hull
	_cache[key] = mat
	return mat


## The same material without its ink line. The twin remembers the one it came from under "inked".
static func bare(mat: ShaderMaterial) -> ShaderMaterial:
	if mat.next_pass == null:
		return mat
	if not _bare.has(mat):
		var twin: ShaderMaterial = mat.duplicate()
		twin.next_pass = null
		twin.set_meta("inked", mat)
		_bare[mat] = twin
	return _bare[mat]


## Bright late-afternoon anime sunlight used by every 3D scene.
static func add_daylight(parent: Node3D) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 34, 0)
	sun.light_color = Color("ffebcd")
	sun.light_energy = 1.10
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 92.0
	sun.directional_shadow_split_1 = 0.09
	sun.directional_shadow_split_2 = 0.22
	sun.directional_shadow_split_3 = 0.5
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 0.6
	sun.shadow_normal_bias = 2.2
	parent.add_child(sun)
	var holder := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6ec2eb")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9db4da")
	env.ambient_light_energy = 0.64
	grade(env)
	holder.environment = env
	parent.add_child(holder)
	return sun


## Color finish shared by every 3D scene: light held back so that white walls and clouds keep their drawing, `film()` for
## the tones, and soft halation on neon, glass and sky highlights.
static func grade(env: Environment) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 0.80
	env.adjustment_enabled = true
	env.adjustment_color_correction = film()
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.04
	env.glow_intensity = 0.50
	env.glow_bloom = 0.08
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE


## The print of the film, a table of colours: firmer middle tones, highlights that bend before they burn, shade that
## leans to the blue of the sky and light that leans to the sun.
static func film() -> ImageTexture3D:
	if _film == null:
		const SIDE := 24
		const LUMA := Vector3(0.299, 0.587, 0.114)
		const SHADE_CAST := Vector3(-0.012, 0.0, 0.022)
		const LIGHT_CAST := Vector3(0.010, 0.001, -0.006)
		var slices: Array[Image] = []
		for blue in SIDE:
			var slice := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGB8)
			for green in SIDE:
				for red in SIDE:
					var from := Vector3(red, green, blue) / (SIDE - 1.0)
					# Half on the brightness, which keeps the hue, and half on each channel, which lets light turn white.
					var bright := maxf(from.dot(LUMA), 0.0001)
					var to := (from * (_print(bright) / bright) + Vector3(_print(from.x), _print(from.y), _print(from.z))) * 0.5
					to = to.clampf(0.0, 1.0)
					var grey := to.dot(LUMA)
					to = Vector3.ONE * grey + (to - Vector3.ONE * grey) * 1.14
					to += SHADE_CAST * pow(1.0 - grey, 3.0) + LIGHT_CAST * smoothstep(0.45, 1.0, grey) * (1.0 - grey * 0.6)
					to = to.clampf(0.0, 1.0)
					slice.set_pixel(red, green, Color(to.x, to.y, to.z))
			slices.append(slice)
		_film = ImageTexture3D.new()
		_film.create(Image.FORMAT_RGB8, SIDE, SIDE, SIDE, false, slices)
	return _film


static func _print(tone: float) -> float:
	return lerpf(tone, tone * tone * (3.0 - 2.0 * tone), 0.30) + 0.33 * tone * tone * (1.0 - tone)
