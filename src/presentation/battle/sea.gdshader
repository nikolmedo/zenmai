shader_type spatial;
render_mode unshaded, shadows_disabled;
// Flat painted sea with drifting brush strokes of foam.
uniform vec3 near_tone : source_color = vec3(0.18, 0.62, 0.66);
uniform vec3 far_tone : source_color = vec3(0.42, 0.79, 0.86);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz * vec2(0.35, 1.1);
	float wave = sin(p.x + sin(p.y * 0.7 + TIME * 0.4) * 1.6) + sin(p.y * 1.9 - TIME * 0.5 + p.x * 0.6);
	float far = clamp(length(world.xz) / 70.0, 0.0, 1.0);
	float foam = smoothstep(1.62, 1.68, wave) * (1.0 - far);
	float dark = smoothstep(-1.35, -1.42, wave) * (1.0 - far);
	ALBEDO = mix(mix(near_tone, far_tone, sqrt(far)), vec3(0.9, 0.98, 0.95), foam * 0.8) * (1.0 - dark * 0.12);
}
