shader_type spatial;
render_mode cull_back;
// Cel shading: two bands, lavender shadows, soft rim. Vertex color multiplies tint.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
uniform float rim : hint_range(0.0, 1.0) = 0.15;

void fragment() {
	ALBEDO = tint * COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = emission_color * emission_energy + ALBEDO * edge * rim;
}

void light() {
	float lit = smoothstep(0.0, 0.06, dot(NORMAL, LIGHT)) * smoothstep(0.35, 0.65, ATTENUATION);
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * 0.26;
	float spec = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 60.0);
	SPECULAR_LIGHT += smoothstep(0.4, 0.5, spec) * gloss * lit * LIGHT_COLOR * 0.35;
}
