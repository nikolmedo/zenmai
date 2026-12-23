shader_type spatial;
render_mode cull_disabled;
// Painted water: opaque, no screen reads. Vertex red marks how close a bank is.
uniform vec3 shallow : source_color = vec3(0.27, 0.80, 0.78);
uniform vec3 deep : source_color = vec3(0.10, 0.50, 0.72);
uniform vec3 foam : source_color = vec3(0.95, 1.0, 0.98);
uniform float deep_distance = 220.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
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
	vec3 col = mix(shallow, deep, clamp(dist / deep_distance + m * 0.09 + 0.12, 0.0, 1.0));
	float s = ripple(world.xz * vec2(0.8, 2.1) + 3.0, t * 1.3);
	col = mix(col, col * 0.9, smoothstep(0.25, 0.3, s));
	float fade = 1.0 - smoothstep(40.0, 190.0, dist);
	float aa = 0.05 + dist * 0.0022;
	float line = (1.0 - smoothstep(aa, aa * 2.0, abs(s - 1.15))) * smoothstep(0.1, 0.25, n) * step(0.35, m);
	col = mix(col, vec3(0.75, 0.97, 0.95), line * 0.65 * fade);
	// Facades mirrored near the banks as broken vertical dabs, then sun glints.
	if (dist < 190.0) {
		float along = texture(grain, vec2(world.z * 0.021 + n * 0.006, 0.31)).r;
		vec3 wall = mix(vec3(0.86, 0.62, 0.47), vec3(0.62, 0.72, 0.78), smoothstep(0.42, 0.56, along));
		float broken = smoothstep(-0.7, 0.5, sin(world.z * 2.6 + n * 1.1 + t) + s * 0.35);
		col = mix(col, wall * 0.8, smoothstep(0.0, 0.3, COLOR.r) * broken * 0.6 * fade);
		float g1 = texture(grain, world.xz * vec2(0.10, 0.27) + vec2(t * 0.035, 0.0)).r;
		float g2 = texture(grain, world.xz * vec2(0.13, 0.33) - vec2(0.0, t * 0.03)).r;
		col = mix(col, vec3(1.0, 1.0, 0.94), smoothstep(1.31, 1.33, g1 + g2) * max(step(0.0, m), step(0.02, COLOR.r)) * (1.0 - smoothstep(15.0, 60.0, dist)));
	}
	float bank = COLOR.r + 0.09 * sin(world.x * 1.7 + world.z * 1.3 + TIME * 1.4) * COLOR.r;
	float edge = smoothstep(0.80, 0.84, bank) + smoothstep(0.50, 0.53, bank) * (1.0 - smoothstep(0.58, 0.61, bank)) * 0.7;
	col = mix(col, foam, clamp(edge, 0.0, 1.0) * 0.9);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = col * 0.18;
}

void light() {
	DIFFUSE_LIGHT += smoothstep(0.35, 0.65, ATTENUATION) * LIGHT_COLOR * 0.2;
}
