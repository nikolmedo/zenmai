shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Painted occlusion and stains: COLOR.r is strength. Plain alpha, because the mobile
// renderer stores scaled colour and multiply blending would darken even at zero.
void fragment() {
	float fade = 1.0 - smoothstep(28.0, 58.0, length(VERTEX));
	ALBEDO = vec3(0.05, 0.06, 0.11);
	ALPHA = pow(COLOR.r, 0.45) * 0.5 * fade;
}
