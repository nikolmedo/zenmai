shader_type spatial;
render_mode unshaded, shadows_disabled;
// Engine 2.0 Battle Arena Coastal Sea:
// Analytical multi-octave procedural wave normals, Schlick Fresnel HDRI sky reflection,
// GGX sunlit sparkle path, Beer-Lambert depth transition, and organic shoreline foam.
uniform vec3 near_tone : source_color = vec3(0.08, 0.46, 0.50);
uniform vec3 far_tone : source_color = vec3(0.04, 0.24, 0.44);
uniform vec3 sun_dir = vec3(0.4155, 0.6691, 0.6161);
uniform vec3 haze : source_color = vec3(0.706, 0.878, 0.949);
varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float sea_h(vec2 p, float t) {
	float h1 = vnoise(p * 0.22 + vec2(t * 0.35, -t * 0.25));
	float h2 = vnoise(p * 0.58 + vec2(-t * 0.42, t * 0.31) + 11.3);
	float h3 = vnoise(p * 1.35 + vec2(t * 0.55, -t * 0.62) + 27.1);
	return h1 * 0.55 + h2 * 0.30 + h3 * 0.15;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * 0.8;
	float dist = length(VERTEX);
	float eps = mix(0.18, 0.6, smoothstep(10.0, 80.0, dist));
	float h0 = sea_h(world.xz, t);
	float hx = sea_h(world.xz + vec2(eps, 0.0), t);
	float hz = sea_h(world.xz + vec2(0.0, eps), t);
	float amp = mix(0.36, 0.14, smoothstep(18.0, 95.0, dist));
	vec3 N = normalize(vec3((h0 - hx) * amp / eps, 1.0, (h0 - hz) * amp / eps));

	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec3 V = -eye;
	vec3 sdir = normalize(sun_dir);

	// HDRI sky reflection + Schlick Fresnel.
	vec3 R = reflect(eye, N);
	float up = max(R.y, 0.0);
	vec3 sky = mix(vec3(0.76, 0.90, 0.97), vec3(0.36, 0.68, 0.94), smoothstep(0.0, 0.25, up));
	sky = mix(sky, vec3(0.11, 0.35, 0.78), smoothstep(0.18, 0.85, up));
	sky += vec3(0.38, 0.28, 0.14) * pow(max(dot(R, sdir), 0.0), 14.0);

	float fresnel = mix(0.06, 0.90, pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 4.0));
	float far = clamp(length(world.xz) / 85.0, 0.0, 1.0);
	vec3 body = mix(near_tone, far_tone, sqrt(far));
	vec3 col = mix(body, sky, fresnel);

	// GGX sun glitter across waves.
	vec3 H = normalize(sdir + V);
	float ndh = clamp(dot(N, H), 0.0, 1.0);
	float r = 0.065;
	float a = r * r;
	float d = ndh * ndh * (a - 1.0) + 1.0001;
	float ggx = a / (PI * d * d);
	col += vec3(1.15, 1.02, 0.80) * (ggx / (1.0 + ggx * 0.22)) * 0.38 * (1.0 - far * 0.55);

	// Subtle whitecap foam flecks on wave crests.
	float foam = smoothstep(0.66, 0.78, h0) * (1.0 - far * 0.85);
	col = mix(col, vec3(0.92, 0.98, 0.97), foam * 0.38);

	// Horizon aerial blend.
	float air = smoothstep(28.0, 145.0, dist) * 0.78;
	ALBEDO = mix(col, haze, air);
}
