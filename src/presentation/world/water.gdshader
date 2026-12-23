shader_type spatial;
render_mode cull_disabled;
// Painted water: opaque, no screen reads. Vertex red marks how close a bank is.
// `mirror` is the upside-down picture of WaterMirror, bent by the ripples and laid down in flat tones.
uniform vec3 shallow : source_color = vec3(0.16, 0.52, 0.55);
uniform vec3 deep : source_color = vec3(0.06, 0.36, 0.56);
uniform vec3 foam : source_color = vec3(0.95, 1.0, 0.98);
uniform float deep_distance = 220.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D mirror : source_color, repeat_disable, filter_linear;
uniform float mirrored = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ripple(vec2 p, float t) {
	return sin(p.x * 0.55 + sin(p.y * 0.42 + t) * 1.7) + sin(p.y * 0.95 + sin(p.x * 0.33 - t * 0.8) * 2.1);
}

void fragment() {
	float dist = -VERTEX.z;
	float t = TIME * 0.6;
	float n = ripple(world.xz, t);
	float m = ripple(world.xz * 0.37 + 9.0, t * 0.6);
	float s = ripple(world.xz * vec2(0.8, 2.1) + 3.0, t * 1.3);
	float fade = 1.0 - smoothstep(40.0, 190.0, dist);
	vec3 col = mix(shallow, deep, clamp(dist / deep_distance + m * 0.09 + 0.12, 0.0, 1.0));
	col = mix(col, col * 0.86, smoothstep(0.25, 0.3, s));
	if (COLOR.g > 0.5 && mirrored < 1.0) {
		// Canal: the mirrored ray meets the far bank, its facades or the sky, in flat steps.
		vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		float reach = 9.0 / max(abs(eye.x), 0.12);
		float height = -eye.y * reach + (n * 0.35 + s * 0.45) * 0.5;
		float along = world.z + eye.z * reach;
		vec3 painted = vec3(0.17, 0.38, 0.40);
		painted = height > 1.6 ? mix(vec3(0.30, 0.34, 0.33), vec3(0.36, 0.25, 0.20), step(0.52, texture(grain, vec2(floor(along / 8.0) * 0.137, 0.3)).r)) : painted * 0.62;
		painted = height > 1.6 && fract(height * 0.33) > 0.55 && fract(along * 0.42) > 0.35 ? painted * 0.55 : painted;
		painted = height > 10.5 + 3.0 * sin(floor(along / 8.0) * 2.3) ? vec3(0.36, 0.66, 0.80) : painted;
		float glance = 0.24 + 0.32 * pow(1.0 - abs(eye.y), 3.0);
		col = mix(vec3(0.006, 0.145, 0.18), painted * 0.55, glance);
		col *= 1.0 - 0.16 * smoothstep(0.25, 0.3, s);
	}
	if (mirrored > 0.0) {
		vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		float calm = 1.0 / (1.0 + dist * 0.045);
		vec2 bend = vec2(n * 0.0055 + s * 0.004, s * 0.013 + n * 0.007) * (0.35 + calm);
		vec2 uv = clamp(vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + bend, 0.002, 0.998);
		vec3 seen = texture(mirror, uv).rgb;
		// Brush strokes: tones snap to a few steps and stretch along the ripples.
		float tone = max(dot(seen, vec3(0.3, 0.59, 0.11)), 0.001);
		seen *= mix(1.0, (floor(sqrt(tone) * 9.0 + 0.5) / 9.0) * (floor(sqrt(tone) * 9.0 + 0.5) / 9.0) / tone, 0.55);
		float glance = mix(0.34, 0.86, pow(1.0 - abs(eye.y), 2.2));
		glance *= COLOR.g > 0.5 ? 1.0 : 0.82;
		vec3 bed = COLOR.g > 0.5 ? vec3(0.02, 0.17, 0.20) : col;
		vec3 water = mix(bed, seen * vec3(0.80, 0.93, 0.95), glance);
		water *= 1.0 - 0.10 * smoothstep(0.25, 0.3, s);
		col = mix(col, water, mirrored);
	}
	float aa = 0.05 + dist * 0.0022;
	float crest = (1.0 - smoothstep(aa, aa * 2.0, abs(s - 1.15))) * smoothstep(0.1, 0.25, n) * step(0.35, m);
	// The canal carries only its mirror bands: crests and glints read as litter up close.
	bool canal = COLOR.g > 0.5;
	col = mix(col, vec3(0.62, 0.86, 0.88), crest * (canal ? 0.0 : mix(0.5, 0.22, mirrored)) * fade);
	if (dist < 60.0 && !canal) {
		float g1 = texture(grain, world.xz * vec2(0.10, 0.27) + vec2(t * 0.035, 0.0)).r;
		float g2 = texture(grain, world.xz * vec2(0.13, 0.33) - vec2(0.0, t * 0.03)).r;
		// Calm glints: broad pale strokes, never pure white.
		float glint = smoothstep(1.30, 1.38, g1 + g2) * step(0.0, m);
		col = mix(col, vec3(0.55, 0.80, 0.84), glint * mix(0.6, 0.2, mirrored) * (1.0 - smoothstep(8.0, 25.0, dist)));
	}
	float bank = COLOR.r + 0.09 * sin(world.x * 1.7 + world.z * 1.3 + TIME * 1.4) * COLOR.r;
	float edge = smoothstep(0.86, 0.89, bank) + smoothstep(0.62, 0.64, bank) * (1.0 - smoothstep(0.67, 0.69, bank)) * 0.5;
	col = mix(col, foam, clamp(edge, 0.0, 1.0) * mix(0.55, 0.34, mirrored));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = col * 0.16;
}

void light() {
	DIFFUSE_LIGHT += smoothstep(0.35, 0.65, ATTENUATION) * LIGHT_COLOR * 0.2;
}
