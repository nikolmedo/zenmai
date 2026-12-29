shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Engine 2.0 Camera-Wrapped Atmospheric Particles (Zero-CPU MultiMesh):
// mode 0 = sunlit golden dust motes, mode 1 = tumbling cherry blossom petals & coastal leaves,
// mode 2 = luminous coastal sea-mist sparkles drifting near water level.
uniform int mode = 0;
uniform vec3 box_size = vec3(34.0, 13.0, 34.0);
uniform vec3 sun_dir = vec3(0.4155, 0.6691, 0.6161);
uniform float min_world_y = 0.35;
uniform float max_world_y = 26.0;
uniform float opacity = 0.72;

varying float v_alpha;
varying float v_seed;
varying vec3 v_col;
varying vec2 v_uv;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.rgb;
	float phase = INSTANCE_CUSTOM.a;
	v_seed = phase;
	v_uv = UV;

	// Camera position directly from inverse view matrix: zero GDScript _process updates needed.
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 half_box = box_size * 0.5;

	// Deterministic gentle wind drift & buoyancy per mode.
	vec3 drift;
	if (mode == 1) {
		// Petals & leaves glide sideways on the coastal breeze while gently floating downward.
		drift = vec3(
			TIME * (0.65 + 0.45 * sin(phase * 6.283)),
			-TIME * (0.28 + 0.16 * fract(phase * 3.7)),
			TIME * (0.32 + 0.25 * cos(phase * 4.9))
		);
		drift.x += sin(TIME * 1.1 + phase * 12.0) * 0.65;
		drift.z += cos(TIME * 0.9 + phase * 9.0) * 0.55;
	} else if (mode == 2) {
		// Sea mist drifts slowly along the harbour breeze right above the water.
		drift = vec3(TIME * 0.42, sin(TIME * 0.6 + phase * 11.0) * 0.35, -TIME * 0.24);
	} else {
		// Sunlit dust motes bob lazily in warm air currents.
		drift = vec3(
			sin(TIME * 0.42 + phase * 13.0) * 0.85 + TIME * 0.14,
			sin(TIME * 0.55 + phase * 19.0) * 0.50 + TIME * 0.06,
			cos(TIME * 0.38 + phase * 17.0) * 0.85 + TIME * 0.08
		);
	}

	vec3 raw = seed * box_size + drift;
	vec3 rel = mod(raw - cam + half_box, box_size) - half_box;
	vec3 world_pos = cam + rel;

	// For coastal mist (mode 2), pin vertical band near water elevation.
	if (mode == 2) {
		world_pos.y = mix(min_world_y, max_world_y, fract(seed.y + sin(TIME * 0.25 + phase * 7.0) * 0.08));
		rel.y = world_pos.y - cam.y;
	}

	// Smoothly fade near volume boundaries, lens proximity, and world height clamps.
	vec3 edge_d = 1.0 - abs(rel) / half_box;
	float box_fade = smoothstep(0.0, 0.20, min(edge_d.x, min(edge_d.y, edge_d.z)));
	float dist = length(rel);
	float near_fade = smoothstep(1.4, 4.2, dist);
	float far_fade = 1.0 - smoothstep(half_box.x * 0.68, half_box.x * 0.98, dist);
	float y_fade = smoothstep(min_world_y - 0.3, min_world_y + 0.5, world_pos.y)
		* (1.0 - smoothstep(max_world_y - 1.5, max_world_y + 0.5, world_pos.y));

	// For sea mist (mode 2), fade in organically near canal (x ~ -6) and harbour/bay (z > 62).
	if (mode == 2) {
		float near_bay = smoothstep(56.0, 84.0, world_pos.z);
		float near_canal = (1.0 - smoothstep(10.0, 22.0, abs(world_pos.x + 6.0))) * smoothstep(-60.0, -40.0, world_pos.z);
		y_fade *= clamp(max(near_bay, near_canal), 0.0, 1.0);
	}

	// Sun-backlit Mie glow makes airborne motes shimmer when looking towards sunlight.
	vec3 view_dir = normalize(rel + vec3(0.0, 0.0001, 0.0));
	float mie = pow(max(dot(view_dir, normalize(sun_dir)), 0.0), 3.0);
	float twinkle = 0.68 + 0.32 * sin(TIME * (1.8 + phase * 2.4) + phase * 25.0);

	float size;
	vec3 offset;
	if (mode == 1) {
		// Tumbling 3D petal/leaf quad with organic flutter rotation.
		size = mix(0.042, 0.078, fract(phase * 5.13));
		float ax = TIME * (1.6 + phase * 1.4) + phase * 9.0;
		float ay = TIME * (1.1 + phase * 1.2) + phase * 15.0;
		float az = TIME * (0.9 + phase * 1.7) + phase * 21.0;
		vec3 p = vec3(VERTEX.x * size, VERTEX.y * size * 0.65, 0.0);
		float cx = cos(ax), sx = sin(ax);
		p = vec3(p.x, p.y * cx - p.z * sx, p.y * sx + p.z * cx);
		float cy = cos(ay), sy = sin(ay);
		p = vec3(p.x * cy + p.z * sy, p.y, -p.x * sy + p.z * cy);
		float cz = cos(az), sz = sin(az);
		offset = vec3(p.x * cz - p.y * sz, p.x * sz + p.y * cz, p.z);
		// Pink sakura petals concentrated near the Shrine, Park, and Canal; sunlit leaves elsewhere.
		float sakura_zone = clamp(
			smoothstep(-35.0, -70.0, world_pos.z) +
			(1.0 - smoothstep(18.0, 38.0, length(world_pos.xz - vec2(-83.0, -40.0)))) +
			step(0.58, phase) * 0.65,
			0.0, 1.0
		);
		vec3 petal_col = mix(vec3(0.98, 0.78, 0.85), vec3(1.05, 0.90, 0.93), fract(phase * 7.3));
		vec3 leaf_col = mix(vec3(0.46, 0.78, 0.36), vec3(0.86, 0.80, 0.38), fract(phase * 11.7));
		v_col = mix(leaf_col, petal_col, sakura_zone) * (0.92 + 0.35 * mie);
		v_alpha = box_fade * near_fade * far_fade * y_fade * opacity;
	} else {
		// Camera-facing billboard quad for soft sunlit dust motes & sea mist sparkles.
		size = (mode == 2 ? mix(0.036, 0.074, fract(phase * 7.7)) : mix(0.025, 0.056, fract(phase * 6.3))) * (0.85 + 0.35 * mie);
		vec3 cam_right = INV_VIEW_MATRIX[0].xyz;
		vec3 cam_up = INV_VIEW_MATRIX[1].xyz;
		offset = (cam_right * VERTEX.x + cam_up * VERTEX.y) * size;
		v_col = mode == 2
			? mix(vec3(0.84, 0.96, 1.02), vec3(1.22, 1.15, 0.98), mie)
			: mix(vec3(1.02, 0.96, 0.80), vec3(1.38, 1.22, 0.86), mie);
		v_alpha = box_fade * near_fade * far_fade * y_fade * twinkle * opacity * (0.65 + 0.65 * mie);
	}

	vec4 view_pos = VIEW_MATRIX * vec4(world_pos + offset, 1.0);
	POSITION = PROJECTION_MATRIX * view_pos;
}

void fragment() {
	vec2 q = v_uv * 2.0 - 1.0;
	float shape;
	if (mode == 1) {
		// Organic pointed petal/leaf silhouette.
		float w = mix(0.68, 0.15, abs(q.x));
		float d = abs(q.y) / max(w, 0.05);
		shape = (1.0 - smoothstep(0.65, 1.0, length(vec2(q.x, d * 0.85))));
		if (shape < 0.05) {
			discard;
		}
	} else {
		// Soft radial bokeh glow for sunlit dust motes & mist sparkles.
		float r = length(q);
		shape = pow(clamp(1.0 - r, 0.0, 1.0), 2.2);
		if (shape < 0.01) {
			discard;
		}
	}
	ALBEDO = v_col;
	ALPHA = clamp(shape * v_alpha, 0.0, 0.95);
}
