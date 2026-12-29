shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Engine 2.0 Volumetric Sun Shafts:
// Tapered soft-edged sunbeams with cylindrical view-angle softening (zero polygon edges),
// animated crepuscular ray striations, camera-proximity fade, and directional Mie scatter boost.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.4155, 0.6691, 0.6161);
uniform vec3 beam_color : source_color = vec3(1.0, 0.87, 0.60);
uniform float global_strength = 0.115;

varying float v_strength;
varying float v_phase;
varying vec3 v_world;

void vertex() {
	v_strength = INSTANCE_CUSTOM.r > 0.001 ? INSTANCE_CUSTOM.r : 1.0;
	v_phase = INSTANCE_CUSTOM.g;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float dist = -VERTEX.z;
	// Smooth view-angle cylindrical edge falloff so beam edges melt seamlessly into air.
	float edge = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	// Soft lengthwise fade at top and bottom of the shaft.
	float ends = smoothstep(0.0, 0.22, UV.y) * smoothstep(1.0, 0.10, UV.y);
	// Smooth camera-near and far-distance fades prevent lens clipping and distant overdraw stacking.
	float near_fade = smoothstep(3.5, 12.0, dist);
	float far_fade = 1.0 - smoothstep(64.0, 130.0, dist);

	// Crisp crepuscular light-ray curtains drifting through sunlit coastal air.
	float ray1 = texture(grain, vec2(UV.x * 3.0 + v_phase, UV.y * 0.25 - TIME * 0.015)).r;
	float ray2 = texture(grain, vec2(UV.x * 6.5 - v_phase * 1.7, UV.y * 0.60 - TIME * 0.026)).a;
	float rays = pow(smoothstep(0.18, 0.86, ray1 * 0.58 + ray2 * 0.42), 1.55);

	// Subtle forward-scattering Mie boost when gazing broadly towards the sun.
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	float mie = 0.74 + 0.60 * pow(max(dot(eye, normalize(sun_dir)), 0.0), 2.4);

	float alpha = edge * ends * near_fade * far_fade * (0.28 + 0.92 * rays) * mie * v_strength * global_strength;
	ALBEDO = beam_color * alpha;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
