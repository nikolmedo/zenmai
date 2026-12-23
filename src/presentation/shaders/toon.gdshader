shader_type spatial;
render_mode cull_back;
// Cel shading in hard steps: base, mid shadow, core shadow, sharp rim and white specular bands.
// Vertex color multiplies tint.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
uniform float rim : hint_range(0.0, 1.0) = 0.15;

// Step with about one pixel of smoothing, so edges stay sharp without crawling.
float band(float edge, float value) {
	float w = max(fwidth(value), 0.002);
	return smoothstep(edge - w, edge + w, value);
}

// Painted panel lines carry alpha 0: far away they sink into the plate, leaving clean colour areas.
void vertex() {
	if (COLOR.a < 0.5 && PROJECTION_MATRIX[3][3] < 0.5) {
		float reach = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z / PROJECTION_MATRIX[1][1];
		VERTEX -= NORMAL * 0.012 * smoothstep(3.4, 4.8, reach);
	}
}

void fragment() {
	ALBEDO = tint * COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = emission_color * emission_energy;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float open = smoothstep(0.4, 0.6, ATTENUATION);
	float lit = band(0.04, facing) * open;
	// The core shadow only separates forms that already look away from the sun.
	float mid = band(-0.45, facing);
	DIFFUSE_LIGHT += (lit * 0.30 + mid * 0.03) * LIGHT_COLOR;
	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = band(0.74, fresnel) * band(-0.1, facing) * mix(0.35, 1.0, open);
	DIFFUSE_LIGHT += edge * rim * LIGHT_COLOR * 0.6;
	float spec = dot(NORMAL, normalize(LIGHT + VIEW));
	float shine = band(0.965, spec) + band(0.90, spec) * (1.0 - band(0.93, spec)) * 0.25;
	SPECULAR_LIGHT += shine * gloss * lit * LIGHT_COLOR * 0.17;
}
