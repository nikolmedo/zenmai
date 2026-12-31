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
const _HUMAN := preload("res://src/presentation/shaders/human.gdshader")
const _FOLDS := preload("res://assets/cloth/folds.png")
const _KARAKURI := preload("res://src/presentation/shaders/karakuri.gdshader")
static var _cache := {}
static var _bare := {}
static var _film: ImageTexture3D


## Options: gloss (0-1), metal (0-1: grays are bare metal), glow (energy), outline (pixels, 0 disables), calm (meters the far outline steps back), rim (0-1).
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


## Anime 3D NPR cel-shaded material for people: `kind` 0 = cloth/limbs, 1 = head/skin (+ optional HD UV face_tex), 2 = hair.
static func human_material(kind: int, options := {}) -> ShaderMaterial:
	var face_key: String = options.get("face_key", "")
	var outline: float = options.get("outline", 0.0)
	var key := "human|%d%s|%s|%s|%.2f|%.2f|%.2f|%s|%s" % [kind, "arm" if options.get("arm", false) else "", options.get("rim", 0.30), face_key, outline, options.get("weave", 0.25), options.get("sheen", 0.65), options.get("fringe", 0.0), options.get("ink", "")]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = _with("MOVING_FACE", _HUMAN) if kind == 1 else (_with("ARM", _HUMAN) if options.get("arm", false) else _HUMAN)
	mat.set_shader_parameter("surface_kind", kind)
	mat.set_shader_parameter("rim_strength", options.get("rim", 0.30))
	mat.set_shader_parameter("weave_strength", options.get("weave", 0.25))
	mat.set_shader_parameter("hair_sheen", options.get("sheen", 0.65))
	mat.set_shader_parameter("folds", _FOLDS)
	if kind == 1:
		mat.set_shader_parameter("relief_map", _relief())
	var face_tex: Texture2D = options.get("face_tex", null)
	if face_tex != null:
		mat.set_shader_parameter("has_face_tex", true)
		mat.set_shader_parameter("face_tex", face_tex)
		mat.set_shader_parameter("eye_fit", options.get("eye_fit", Vector2.ONE))
		mat.set_shader_parameter("lid_top", options.get("lid_top", 0.0335))
		mat.set_shader_parameter("open_mouth", options.get("open_mouth", false))
		mat.set_shader_parameter("fringe", options.get("fringe", 0.0))
	if outline > 0.0:
		var hull := ShaderMaterial.new()
		hull.shader = _with("ARM", _OUTLINE) if options.get("arm", false) else _OUTLINE
		hull.set_shader_parameter("width", outline)
		hull.set_shader_parameter("calm", options.get("calm", 0.02))
		hull.set_shader_parameter("dressed", kind == 0)
		hull.set_shader_parameter("ink", options.get("ink", Color("261f2b")))
		mat.next_pass = hull
	_cache[key] = mat
	return mat


## The rises and hollows of a face that only its light knows of, [x, y, half width, half height, depth] in meters of the
## head. In the mesh there is little more than their outline: carved there, the painted eyes would warp with them.
const RELIEF := [
	[0.0440, 0.1040, 0.0300, 0.0200, -0.0042], # sockets
	[0.0380, 0.1300, 0.0340, 0.0130, 0.0024], # brows
	[0.0, 0.0860, 0.0100, 0.0240, 0.0040], # the bridge of the nose, its tip and its wings
	[0.0, 0.0625, 0.0090, 0.0080, 0.0036],
	[0.0095, 0.0580, 0.0050, 0.0050, 0.0010],
	[0.0560, 0.0640, 0.0270, 0.0200, 0.0052], # cheeks
	[0.0300, 0.0430, 0.0100, 0.0140, -0.0013], # beside the mouth
	[0.0, 0.0440, 0.0170, 0.0040, 0.0012], # lips, and under them
	[0.0, 0.0330, 0.0130, 0.0045, 0.0018],
	[0.0, 0.0250, 0.0150, 0.0050, -0.0016],
	[0.0, 0.0110, 0.0190, 0.0110, 0.0036], # chin
]


## RELIEF as a picture of half a face, 10 by 17 cm: slope across, slope up, height, and how much blood shows.
static func _relief() -> Texture2D:
	if not _cache.has("relief"):
		const SIZE := Vector2i(48, 80)
		var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBAH)
		for j in SIZE.y:
			for i in SIZE.x:
				var p := (Vector2(i, j) + Vector2(0.5, 0.5)) / Vector2(SIZE) * Vector2(0.10, 0.17)
				var sum := Vector3.ZERO
				for r: Array in RELIEF:
					var size := Vector2(r[2], r[3])
					var d := (p - Vector2(r[0], r[1])) / size
					var h: float = r[4] * exp(-d.length_squared())
					sum += Vector3(-2.0 * h * d.x / size.x, -2.0 * h * d.y / size.y, h)
				var cheek := exp(-((p - Vector2(0.054, 0.062)) / Vector2(0.022, 0.014)).length_squared())
				var tip := exp(-((p - Vector2(0.0, 0.061)) / Vector2(0.009, 0.007)).length_squared())
				image.set_pixel(i, j, Color(sum.x, sum.y, sum.z, cheek * 0.30 + tip * 0.07))
		_cache["relief"] = ImageTexture.create_from_image(image)
	return _cache["relief"]


## A shader of people with the values that only some of their meshes have: MOVING_FACE for heads, ARM for arms.
static func _with(define: String, plain: Shader) -> Shader:
	var key := define + plain.resource_path
	if not _cache.has(key):
		var shader := Shader.new()
		shader.code = plain.code.replace("shader_type spatial;", "shader_type spatial;\n#define " + define)
		_cache[key] = shader
	return _cache[key]


## Outline-free machined metal & lacquered armor shader for karakuri robots, mechanical props, and kokoro movements.
static func robot_material(color: Color, options := {}) -> ShaderMaterial:
	var key := "robot|%s|%s" % [color.to_html(), options]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = _KARAKURI
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("gloss", options.get("gloss", 0.55))
	mat.set_shader_parameter("metal", options.get("metal", 1.0))
	mat.set_shader_parameter("rim", options.get("rim", 0.16))
	mat.set_shader_parameter("grain", options.get("grain", 0.60))
	if options.get("glow", 0.0) > 0.0:
		mat.set_shader_parameter("emission_color", color)
		mat.set_shader_parameter("emission_energy", options.glow)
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


const DEFAULT_SUN_DIR := Vector3(0.4155, 0.6691, 0.6161)


## World-space direction toward the directional sun light.
static func sun_direction(sun: DirectionalLight3D) -> Vector3:
	if sun == null:
		return DEFAULT_SUN_DIR
	var b := sun.global_transform.basis if sun.is_inside_tree() else sun.basis
	return b.z.normalized()


## Bright late-afternoon anime sunlight used by every 3D scene, with smooth wide-penumbra soft shadows.
static func add_daylight(parent: Node3D) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 34, 0)
	sun.light_color = Color("ffe0bc")
	sun.light_energy = 1.38
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 104.0
	sun.directional_shadow_split_1 = 0.08
	sun.directional_shadow_split_2 = 0.22
	sun.directional_shadow_split_3 = 0.50
	# Blending the splits reads every shadow twice, 2 ms a frame, and with shadows this soft nobody sees where they meet.
	sun.directional_shadow_blend_splits = false
	sun.directional_shadow_fade_start = 0.82
	sun.shadow_blur = 2.8
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.65
	parent.add_child(sun)
	var holder := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("54a8df")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5273b0")
	env.ambient_light_energy = 0.34
	grade(env)
	holder.environment = env
	parent.add_child(holder)
	return sun


## Cinematic ACES color finish shared by every 3D scene: deep velvety shadow toe, rich filmic midtones without
## bleached highlights, custom 32^3 cinema print LUT, and restrained optical halation bloom.
static func grade(env: Environment) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.86
	env.tonemap_white = 4.0
	env.adjustment_enabled = true
	env.adjustment_color_correction = film()
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_hdr_threshold = 1.12
	env.glow_hdr_scale = 1.60
	env.glow_intensity = 0.40
	env.glow_bloom = 0.075
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.28)
	env.set_glow_level(2, 0.72)
	env.set_glow_level(3, 0.48)
	env.set_glow_level(4, 0.24)
	env.set_glow_level(5, 0.09)


## The print of the film, a 32^3 cinema table: deep cool teal-indigo shadows, vibrant coastal midtones,
## and warm golden-hour sunlight rolloff that keeps pavements, walls, and clouds rich instead of chalky white.
static func film() -> ImageTexture3D:
	if _film == null:
		const SIDE := 32
		const LUMA := Vector3(0.299, 0.587, 0.114)
		const SHADE_CAST := Vector3(-0.016, 0.002, 0.026)
		const MID_WARM := Vector3(0.008, 0.002, -0.008)
		const LIGHT_CAST := Vector3(0.020, 0.007, -0.016)
		var slices: Array[Image] = []
		for blue in SIDE:
			var slice := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGB8)
			for green in SIDE:
				for red in SIDE:
					var from := Vector3(red, green, blue) / (SIDE - 1.0)
					var bright := maxf(from.dot(LUMA), 0.0001)
					var to := (from * (_print(bright) / bright) + Vector3(_print(from.x), _print(from.y), _print(from.z))) * 0.5
					to = to.clampf(0.0, 1.0)
					var gray := to.dot(LUMA)
					# Cinema vibrance: lush color depth in shadows & midtones, creamy warm rolloff in highlights.
					var sat := 1.16 - 0.12 * smoothstep(0.62, 1.0, gray)
					to = Vector3.ONE * gray + (to - Vector3.ONE * gray) * sat
					to += SHADE_CAST * pow(1.0 - gray, 2.4)
					to += MID_WARM * sin(gray * PI) * 0.75
					to += LIGHT_CAST * smoothstep(0.46, 0.96, gray) * (1.0 - gray * 0.35)
					to = to.clampf(0.0, 1.0)
					slice.set_pixel(red, green, Color(to.x, to.y, to.z))
			slices.append(slice)
		_film = ImageTexture3D.new()
		_film.create(Image.FORMAT_RGB8, SIDE, SIDE, SIDE, false, slices)
	return _film


static func _print(tone: float) -> float:
	# Calibrated for ACES output: keeps shadow richness intact while preventing bleached white highlights.
	var s := tone * tone * (3.0 - 2.0 * tone)
	var curved := lerpf(tone, s, 0.16)
	# Gentle shoulder pull-down on upper values (> 0.65) so sunlit stone, plaster, and clouds retain warm texture.
	return curved - 0.045 * smoothstep(0.55, 1.0, tone) * (1.0 - 0.35 * tone)
