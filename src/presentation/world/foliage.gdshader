shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Opaque leaf clusters: normals point away from the crown, so shading stays soft.
uniform float sway = 0.06;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 place;
varying vec3 facing;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = w;
	facing = abs(MODEL_NORMAL_MATRIX * NORMAL);
	float k = clamp(VERTEX.y * 0.35, 0.0, 1.0);
	VERTEX.xz += vec2(sin(TIME * 1.3 + w.x * 0.6 + w.y), cos(TIME * 1.1 + w.z * 0.7)) * sway * k;
}

void fragment() {
	// Brush dabs: clumps of lighter and darker leaves without extra geometry.
	vec2 p = facing.y > max(facing.x, facing.z) ? place.xz : (facing.x > facing.z ? place.zy : place.xy);
	float dab = texture(grain, p * 1.15).r;
	float clump = texture(grain, p * 0.19 + 0.4).r;
	float near = 1.0 - smoothstep(25.0, 80.0, length(VERTEX));
	vec3 col = COLOR.rgb * (1.0 + (smoothstep(0.55, 0.58, dab) * 0.16 - (1.0 - smoothstep(0.42, 0.45, dab)) * 0.17) * near);
	col *= 0.90 + 0.22 * smoothstep(0.44, 0.54, clump);
	ALBEDO = col;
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
