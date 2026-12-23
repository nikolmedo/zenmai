shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Street hologram: scan lines and a slow bob, tinted per instance.
void vertex() {
	float w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x;
	VERTEX.y += sin(TIME * 1.4 + w) * 0.05;
}

void fragment() {
	float scan = 0.78 + 0.22 * step(0.5, fract(FRAGCOORD.y * 0.25 - TIME * 3.0));
	ALBEDO = COLOR.rgb * scan * 1.35;
	ALPHA = 0.86;
	FOG = vec4(0.0);
}
