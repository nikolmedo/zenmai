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
	float rim = 1.0 - step(0.035, min(edge.x, edge.y));
	float inner = (1.0 - step(0.012, abs(min(edge.x, edge.y) - 0.09))) * step(0.3, fract(at.x * 1.4));
	vec2 h = at * vec2(5.0, 5.77);
	vec2 a = abs(fract(h) - 0.5);
	vec2 b = abs(fract(h + 0.5) - 0.5);
	float cell = min(max(a.x * 0.5 + a.y * 0.866, a.x), max(b.x * 0.5 + b.y * 0.866, b.x));
	float comb = smoothstep(0.24, 0.27, cell) * 0.16;
	float scan = step(0.92, fract(UV.y * 1.2 - TIME * 0.25 + UV.x * 0.1)) * 0.22;
	float fade = mix(1.0, 0.45, UV.y);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), rim * 0.35) * (1.0 + rim * 1.1 + inner * 0.8);
	ALPHA = clamp(0.20 * fade + comb + scan + rim * 0.85 + inner * 0.6, 0.0, 0.95);
}
