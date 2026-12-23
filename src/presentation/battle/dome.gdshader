shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;
// Guard: a field of hexagonal cells that lock in from the ground up.
uniform vec3 tint : source_color = vec3(0.373, 0.878, 0.902);
uniform vec3 edge_tone : source_color = vec3(0.93, 1.0, 1.0);
uniform float t = 1.0;
varying vec3 local;

void vertex() {
	local = normalize(VERTEX);
}

float hexagon(vec2 p) {
	p = abs(p);
	return max(dot(p, vec2(0.5, 0.8660254)), p.x);
}

void fragment() {
	// Two offset grids give the nearest cell centre. Rows get narrower columns near the top.
	vec2 p = vec2(atan(local.x, local.z) / TAU * 18.0, asin(clamp(local.y, -1.0, 1.0)) * 5.2);
	vec2 cell = vec2(1.0, 1.7320508);
	vec2 a = mod(p, cell) - cell * 0.5;
	vec2 b = mod(p + cell * 0.5, cell) - cell * 0.5;
	vec2 near = dot(a, a) < dot(b, b) ? a : b;
	vec2 id = p - near;
	float border = smoothstep(0.4, 0.46, hexagon(near));
	float height = clamp(id.y / 8.0, 0.0, 1.0);
	float locked = smoothstep(height, height + 0.12, t * 1.12);
	// Only the silhouette is solid, in two hard steps. The middle stays clear, and so does a dome against the lens.
	float facing = abs(dot(NORMAL, VIEW));
	float rim = 1.0 - smoothstep(0.20, 0.24, facing);
	float band = 1.0 - smoothstep(0.42, 0.46, facing);
	float wave = smoothstep(0.93, 0.95, sin(TIME * 1.8 - id.y * 0.55));
	float lens = smoothstep(1.4, 3.2, -VERTEX.z);
	float body = rim * 0.62 + band * 0.13 + border * (0.12 + band * 0.4 + wave * 0.35);
	ALBEDO = mix(tint, edge_tone, max(border * 0.6, rim * 0.35));
	ALPHA = step(-0.02, local.y) * locked * min(body, 0.85) * mix(0.25, 1.0, lens);
}
