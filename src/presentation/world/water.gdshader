shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Engine 2.0 Coastal & Canal Water Shader:
// Multi-octave procedural wave normals, crisp un-posterized planar reflections via WaterMirror,
// physical Schlick Fresnel, GGX sunlit wave glitter, Beer-Lambert depth absorption, shallow caustics,
// soft shadow reception, and Mie horizon aerial perspective.
// Vertex COLOR.r = shore/bank proximity (0..1), COLOR.g = 1 for canal, 0 for bay/harbour.
uniform vec3 shallow : source_color = vec3(0.04, 0.34, 0.40);
uniform vec3 deep : source_color = vec3(0.015, 0.13, 0.29);
uniform vec3 canal_bed : source_color = vec3(0.02, 0.17, 0.21);
uniform vec3 foam : source_color = vec3(0.95, 0.99, 0.98);
uniform vec3 haze : source_color = vec3(0.588, 0.800, 0.894);
uniform vec3 sun_dir = vec3(0.4155, 0.6691, 0.6161);
uniform float deep_distance = 175.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D mirror : source_color, repeat_disable, filter_linear;
uniform float mirrored = 0.0;

varying vec3 world;
varying vec3 water_normal;
varying float view_dist;

// Analytical HDRI sky fallback matching sky.gdshader for far water and angles outside mirror range.
vec3 hdri_sky(vec3 dir) {
	float up = max(dir.y, 0.0);
	vec3 sdir = normalize(sun_dir);
	float sdot = max(dot(dir, sdir), 0.0);
	vec3 sky = mix(vec3(0.62, 0.81, 0.92), vec3(0.24, 0.56, 0.88), smoothstep(0.0, 0.24, up));
	sky = mix(sky, vec3(0.07, 0.26, 0.68), smoothstep(0.16, 0.82, up));
	sky += vec3(0.35, 0.27, 0.14) * pow(sdot, 16.0);
	sky += vec3(0.18, 0.13, 0.07) * pow(sdot, 4.0) * (1.0 - up * 0.4);
	return sky;
}

// Multi-octave procedural water height field using our 4-channel seamless noise atlas.
float wave_height(vec2 p, float t, bool is_canal, float detail_fade) {
	// Gentle directional flow: canal drifts south (+z), open harbour swells diagonally.
	vec2 flow1 = is_canal ? vec2(0.008, -0.028) : vec2(0.018, -0.022);
	vec2 flow2 = is_canal ? vec2(-0.014, -0.042) : vec2(-0.024, 0.016);
	float h1 = texture(grain, p * 0.028 + flow1 * t).r;
	float h2 = texture(grain, p * 0.072 + flow2 * t + vec2(0.37, 0.61)).r;
	float h = (h1 * 0.62 + h2 * 0.38);
	if (detail_fade > 0.01) {
		float h3 = texture(grain, p * 0.19 + vec2(0.032, -0.048) * t).b;
		h += (h3 - 0.5) * 0.26 * detail_fade;
	}
	return h;
}

// Analytical normal via compact 3-tap finite differences on the procedural wave field.
vec3 wave_normal(vec2 p, float t, bool is_canal, float dist) {
	float detail_fade = 1.0 - smoothstep(24.0, 95.0, dist);
	float eps = mix(0.18, 0.65, smoothstep(10.0, 120.0, dist));
	float h0 = wave_height(p, t, is_canal, detail_fade);
	float hx = wave_height(p + vec2(eps, 0.0), t, is_canal, detail_fade);
	float hz = wave_height(p + vec2(0.0, eps), t, is_canal, detail_fade);
	// Canal ripples are calmer and tighter so architectural reflections stay crisp and legible.
	float amp = (is_canal ? 0.24 : 0.42) * mix(1.0, 0.38, smoothstep(25.0, 180.0, dist));
	vec3 n = normalize(vec3((h0 - hx) * amp / eps, 1.0, (h0 - hz) * amp / eps));
	return n;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float dist = length(VERTEX);
	view_dist = dist;
	float t = TIME * 0.72;
	bool is_canal = COLOR.g > 0.5;
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec3 V = -eye;

	vec3 N = wave_normal(world.xz, t, is_canal, dist);
	water_normal = N;
	// Transform perturbed world normal into view space for Godot's light() pass.
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);

	// Beer-Lambert coastal depth color: luminous turquoise shallows near banks, rich sapphire offshore.
	float bank = COLOR.r;
	float depth_t = clamp(dist / deep_distance + (1.0 - bank) * 0.35, 0.0, 1.0);
	vec3 base_water = is_canal
		? mix(canal_bed, shallow * 0.78, smoothstep(0.0, 0.75, bank))
		: mix(shallow, deep, smoothstep(0.05, 0.92, depth_t));

	// Subtle animated underwater caustic shimmer in sunlit shallow water near embankments and piers.
	if ((bank > 0.05 || is_canal) && dist < 75.0) {
		float c_fade = (1.0 - smoothstep(35.0, 75.0, dist)) * (is_canal ? 0.55 : smoothstep(0.04, 0.65, bank));
		vec2 cp = world.xz * 0.22 + N.xz * 0.45;
		float c1 = texture(grain, cp + vec2(t * 0.032, -t * 0.022)).g;
		float c2 = texture(grain, cp * 1.18 - vec2(t * 0.025, t * 0.031) + vec2(0.41, 0.19)).g;
		float caustic = pow(clamp(1.0 - abs(c1 - c2) * 2.4, 0.0, 1.0), 3.0);
		base_water += vec3(0.08, 0.24, 0.22) * caustic * c_fade * 0.65;
	}

	// Physical Schlick Fresnel (F0 = 0.03 for water, rising crisply at grazing view angles).
	float ndv = clamp(dot(N, V), 0.0, 1.0);
	float fresnel = mix(0.04, 0.80, pow(1.0 - ndv, 4.0));
	float glance = is_canal ? mix(0.24, 0.74, fresnel) : mix(0.16, 0.78, fresnel);

	// Analytical HDRI sky reflection (always present, smoothly yields to live planar reflection).
	vec3 refl_dir = reflect(eye, N);
	refl_dir.y = max(refl_dir.y, 0.01);
	vec3 refl = hdri_sky(refl_dir);

	if (mirrored > 0.001) {
		// Physically-proportioned normal-driven planar UV distortion: crisp reflections without blobby stretching.
		float calm = 1.0 / (1.0 + dist * 0.035);
		float bend_scale = (is_canal ? 0.042 : 0.062) * (0.38 + 0.62 * calm);
		vec2 bend = vec2(N.x * bend_scale, N.z * bend_scale * 1.32);
		vec2 uv = clamp(vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + bend, 0.003, 0.997);
		// Subtle horizontal micro-ripple softening without any posterization bands.
		float spread = (is_canal ? 0.0018 : 0.0028) * (0.4 + 0.6 * calm);
		vec3 s0 = texture(mirror, uv).rgb;
		vec3 s1 = texture(mirror, clamp(uv + vec2(spread, 0.0), 0.003, 0.997)).rgb;
		vec3 s2 = texture(mirror, clamp(uv - vec2(spread, 0.0), 0.003, 0.997)).rgb;
		vec3 seen = s0 * 0.50 + (s1 + s2) * 0.25;
		// Rich coastal tinting of reflected world while preserving crisp detail & contrast.
		seen *= is_canal ? vec3(0.78, 0.92, 0.95) : vec3(0.84, 0.94, 0.98);
		float edge_fade = smoothstep(0.0, 0.035, uv.x) * smoothstep(1.0, 0.965, uv.x) * smoothstep(0.0, 0.04, uv.y) * smoothstep(1.0, 0.96, uv.y);
		refl = mix(refl, seen, mirrored * edge_fade);
	}

	// Combine deep water transmission with Fresnel planar reflection.
	vec3 col = mix(base_water, refl, glance);

	// Embankment & pier contact ambient occlusion along the waterline.
	float wall_ao = 1.0 - 0.34 * smoothstep(0.44, 0.88, bank) * (1.0 - smoothstep(45.0, 140.0, dist) * 0.45);
	col *= wall_ao;

	// Organic multi-band lapping shoreline foam.
	float foam_noise = texture(grain, world.xz * 0.26 + vec2(t * 0.04, -t * 0.03)).g;
	float wave_lap = sin(world.x * 1.45 + world.z * 1.15 + TIME * 1.35 + foam_noise * 4.2) * 0.085;
	float b_wave = bank + wave_lap * bank;
	float edge_foam = smoothstep(0.84, 0.92, b_wave + (foam_noise - 0.5) * 0.08);
	float trail_foam = smoothstep(0.58, 0.65, b_wave) * (1.0 - smoothstep(0.68, 0.76, b_wave)) * smoothstep(0.32, 0.72, foam_noise) * 0.55;
	float foam_amt = clamp(edge_foam + trail_foam, 0.0, 1.0);
	col = mix(col, foam, foam_amt * 0.78);

	// Distance aerial perspective melting the open bay seamlessly into the HDRI horizon.
	float air = (1.0 - exp(-max(dist - 54.0, 0.0) * 0.0030)) * 0.80;
	float mie = pow(max(dot(eye, normalize(sun_dir)), 0.0), 4.0);
	vec3 air_col = mix(haze, vec3(0.96, 0.91, 0.80), mie * 0.48);

	ALBEDO = col * (1.0 - air);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// Restrained water emission so deep jewel-like coastal tones stay rich under filmic tonemapping.
	EMISSION = col * 0.11 * (1.0 - air) + air_col * air;
}

void light() {
	// Soft shadow reception across bridges, boats, and waterfront buildings.
	float open = smoothstep(0.05, 0.95, ATTENUATION);
	DIFFUSE_LIGHT += (0.06 + 0.22 * open) * LIGHT_COLOR;

	// Engine 2.0 GGX Sun Glitter Path across perturbed multi-octave water wave normals.
	vec3 H = normalize(LIGHT + VIEW);
	float ndh = clamp(dot(NORMAL, H), 0.0, 1.0);
	// Tight crisp sun-glint sparkles + wider golden water sheen path.
	float r1 = 0.048;
	float a1 = r1 * r1;
	float d1 = ndh * ndh * (a1 - 1.0) + 1.0001;
	float ggx_spark = a1 / (PI * d1 * d1);

	float r2 = 0.19;
	float a2 = r2 * r2;
	float d2 = ndh * ndh * (a2 - 1.0) + 1.0001;
	float ggx_sheen = a2 / (PI * d2 * d2);

	// Roll off extreme peaks gently so sparkles trigger dreamy bloom without harsh aliasing.
	float spark = (ggx_spark / (1.0 + ggx_spark * 0.18)) * 0.34;
	float sheen = (ggx_sheen / (1.0 + ggx_sheen * 0.25)) * 0.14;
	float fade = 1.0 - smoothstep(140.0, 320.0, view_dist);
	vec3 sun_glint = vec3(1.18, 1.06, 0.86) * (spark + sheen) * open * fade;
	SPECULAR_LIGHT += sun_glint * LIGHT_COLOR;
}
