shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Painted occlusion and stains: COLOR.r is strength. Plain alpha, because the mobile
// renderer stores scaled colour and multiply blending would darken even at zero.
void fragment() {
	float fade = 1.0 - smoothstep(28.0, 58.0, length(VERTEX));
	ALBEDO = vec3(0.05, 0.06, 0.11);
	if (COLOR.g > COLOR.b + 0.5) {
		// Rain marks: tongues of uneven length hang from the upper edge and narrow to a point.
		vec2 at = UV * UV2;
		float column = floor(at.x / 0.09);
		float luck = fract(sin(column * 12.9898 + UV2.y * 78.233 + UV2.x * 37.7) * 43758.5453);
		float body = 0.5 * sqrt(max(1.0 - (1.0 - UV.y) / max(luck * luck, 0.02), 0.0)) - abs(fract(at.x / 0.09) - 0.5);
		ALPHA = smoothstep(0.0, 0.05 + fwidth(at.x) * 11.0, body) * pow(COLOR.r, 0.45) * 0.36 * fade;
	} else {
		// A light wash with two drawn steps inside, so weight reads as ink and not as blur.
		float deep = pow(COLOR.r, 0.45);
		float soft = fwidth(deep) + 0.015;
		ALPHA = (0.24 * deep + 0.18 * smoothstep(0.42 - soft, 0.42 + soft, deep) + 0.22 * smoothstep(0.72 - soft, 0.72 + soft, deep)) * fade;
	}
}
