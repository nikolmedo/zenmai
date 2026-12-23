shader_type spatial;
render_mode cull_disabled;
// Opaque leaf clusters: normals point away from the crown, so shading stays soft.
uniform float sway = 0.06;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = clamp(VERTEX.y * 0.35, 0.0, 1.0);
	VERTEX.xz += vec2(sin(TIME * 1.3 + w.x * 0.6 + w.y), cos(TIME * 1.1 + w.z * 0.7)) * sway * k;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float lit = (smoothstep(-0.12, 0.05, d) * 0.72 + smoothstep(0.42, 0.55, d) * 0.28) * smoothstep(0.3, 0.7, ATTENUATION);
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * 0.28;
}
