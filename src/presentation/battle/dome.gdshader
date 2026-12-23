shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Guard: a field of hexagonal cells that lock in from the ground up.
uniform vec3 tint : source_color = vec3(0.42, 0.82, 0.93);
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
	float pulse = 0.5 + 0.5 * sin(TIME * 2.2 - id.y * 1.1 + sin(id.x * 9.0));
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = mix(tint, edge_tone, border);
	ALPHA = step(-0.02, local.y) * locked * clamp(0.07 + rim * 0.4 + border * 0.42 + pulse * 0.1, 0.0, 0.85);
}
