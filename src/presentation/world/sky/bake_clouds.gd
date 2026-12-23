extends SceneTree
## Offline tool: paints the cloud panorama used by sky.gdshader (360 x 60 degrees).
## Run: tools/shot.sh res://src/presentation/world/sky/bake_clouds.gd

const PUFFS := 480
const CODE := "shader_type canvas_item;
render_mode blend_disabled, unshaded;
uniform vec4 puffs[480];
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ return noise(p)*0.5 + noise(p*2.1)*0.27 + noise(p*4.3)*0.15 + noise(p*8.7)*0.08; }
void fragment(){
	vec2 p = vec2(UV.x * 360.0, (1.0 - UV.y) * 60.0);
	vec2 warp = vec2(noise(p*0.55)*0.7 + noise(p*1.3)*0.3, noise(p*0.55 + 40.0)*0.7 + noise(p*1.3 + 40.0)*0.3) - 0.5;
	float light = 0.5; float cover = 0.0;
	for (int i = 0; i < 480; i++) {
		vec4 q = puffs[i];
		if (q.z <= 0.0) { continue; }
		vec2 d = p - q.xy; d.x -= 360.0 * round(d.x / 360.0);
		d += warp * q.z * 0.42;
		float r = length(d) / q.z;
		if (r > 1.05) { continue; }
		float floor_fade = smoothstep(q.w - 0.4, q.w + 1.6, p.y + warp.x * 2.0);
		float a = (1.0 - smoothstep(0.93, 1.0, r)) * floor_fade;
		vec2 n = d / q.z;
		float s = dot(n, normalize(vec2(-0.45, 0.9))) * 0.62 + 0.42;
		s = mix(s, s * clamp((p.y - q.w) / 9.0 + 0.35, 0.0, 1.0), 0.6);
		float body = a * smoothstep(-1.0, 0.25, n.y + 0.25);
		light = mix(light, s, cover < 0.05 ? a : body);
		cover = max(cover, a);
	}
	float streak = smoothstep(0.56, 0.8, fbm(vec2(p.x * 0.05, p.y * 0.35) + 7.0)) * smoothstep(26.0, 40.0, p.y) * 0.3;
	if (streak * (1.0 - cover) > 0.0) { light = mix(0.9, light, cover); }
	COLOR = vec4(light, max(cover, streak), 0.0, 1.0);
}"


func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var puffs := PackedVector4Array()
	# Distant bank first, then the big towers in front.
	for i in 26:
		_cloud(puffs, rng, i * 13.8 + rng.randf_range(-3, 3), rng.randf_range(1.0, 2.5), rng.randf_range(5, 10), rng.randf_range(2, 4.5), 5)
	for c: Array in [[22, 5, 22, 17], [75, 9, 13, 9], [118, 4, 27, 23], [172, 7, 17, 13], [214, 5, 24, 19], [262, 10, 14, 9], [305, 4, 26, 21], [345, 13, 10, 6]]:
		_cloud(puffs, rng, c[0], c[1], c[2], c[3], 40)
	puffs.resize(PUFFS)
	var view := SubViewport.new()
	view.size = Vector2i(2048, 512)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var rect := ColorRect.new()
	rect.size = view.size
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = CODE
	mat.set_shader_parameter("puffs", puffs)
	rect.material = mat
	view.add_child(rect)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	print("bake ", image.save_png("res://src/presentation/world/sky/clouds.png"), " puffs ", puffs.size())
	quit()


func _cloud(puffs: PackedVector4Array, rng: RandomNumberGenerator, x: float, base: float, half: float, tall: float, count: int) -> void:
	var made := PackedVector4Array()
	for i in count:
		var u := rng.randf_range(-1, 1)
		var crown := pow(1.0 - absf(u), 0.75) * (0.75 + 0.35 * sin(u * 7.0 + x))
		var y := pow(rng.randf(), 0.8) * crown * tall * 0.85
		var r := lerpf(0.27, 0.17, y / tall) * (half + tall) * 0.5 * rng.randf_range(0.7, 1.15)
		made.append(Vector4(x + u * half, base + y + r * 0.35, r, base))
	# High puffs sit behind low ones, as in a real cumulus seen from below.
	var sorted := Array(made)
	sorted.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.y > b.y)
	puffs.append_array(PackedVector4Array(sorted))
