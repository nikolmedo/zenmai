shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Engine 2.0 soft contact ambient occlusion & rain stains: smooth velvety falloff that blends
// seamlessly with wide-penumbra soft shadows instead of harsh cartoon rings.
void fragment() {
	float fade = 1.0 - smoothstep(32.0, 68.0, length(VERTEX));
	// Deep cool-indigo contact shadow tone that matches HDRI sky ambient.
	ALBEDO = vec3(0.04, 0.055, 0.115);
	if (COLOR.g > COLOR.b + 0.5) {
		// Rain marks: organic tongues hanging from sills, pipes, and ledges.
		vec2 at = UV * UV2;
		float column = floor(at.x / 0.09);
		float luck = fract(sin(column * 12.9898 + UV2.y * 78.233 + UV2.x * 37.7) * 43758.5453);
		float body = 0.5 * sqrt(max(1.0 - (1.0 - UV.y) / max(luck * luck, 0.02), 0.0)) - abs(fract(at.x / 0.09) - 0.5);
		ALPHA = smoothstep(0.0, 0.06 + fwidth(at.x) * 11.0, body) * pow(COLOR.r, 0.50) * 0.38 * fade;
	} else {
		// Multi-exponent smooth contact occlusion: tight grounded core + soft atmospheric halo.
		float v = clamp(COLOR.r, 0.0, 1.0);
		float core = pow(v, 1.25) * 0.42;
		float halo = pow(v, 0.56) * 0.34;
		ALPHA = clamp(core + halo, 0.0, 0.72) * fade;
	}
}
