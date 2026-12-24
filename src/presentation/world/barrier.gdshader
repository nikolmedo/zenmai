shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Holographic panel: bright rim, honeycomb veil and a slow scan. Reads in full daylight
// because it covers the background instead of only adding light.
varying vec2 size;

void vertex() {
	size = UV2;
}

void fragment() {
	vec2 at = UV * size;
	vec2 edge = min(UV, 1.0 - UV) * size;
	float rim = 1.0 - smoothstep(0.025, 0.045, min(edge.x, edge.y));
	float inner = (1.0 - step(0.012, abs(min(edge.x, edge.y) - 0.095))) * step(0.28, fract(at.x * 1.4));
	vec2 h = at * vec2(5.5, 6.35);
	vec2 a = abs(fract(h) - 0.5);
	vec2 b = abs(fract(h + 0.5) - 0.5);
	float cell = min(max(a.x * 0.5 + a.y * 0.866, a.x), max(b.x * 0.5 + b.y * 0.866, b.x));
	float comb = smoothstep(0.26, 0.29, cell) * 0.14;
	float fine_scan = 0.88 + 0.12 * step(0.5, fract(at.y * 16.0 - TIME * 1.2));
	float scan = step(0.91, fract(UV.y * 1.25 - TIME * 0.28 + UV.x * 0.08)) * 0.28;
	float fade = mix(1.0, 0.38, UV.y);
	vec3 core = mix(COLOR.rgb, vec3(0.85, 0.98, 1.0), rim * 0.55 + scan * 0.4) * fine_scan;
	ALBEDO = core * (1.15 + rim * 1.55 + inner * 0.95);
	ALPHA = clamp(0.15 * fade + comb + scan + rim * 0.92 + inner * 0.65, 0.0, 0.96);
}
