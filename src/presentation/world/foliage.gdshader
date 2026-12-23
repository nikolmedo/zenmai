shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Leaf clumps in three flat tones. Faces with UV2 = 1 are cards cut by the leaf texture
// (r: leaf tone, a: shape); everything else is the solid core behind them.
uniform sampler2D leaves : repeat_disable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 haze : source_color = vec3(0.706, 0.878, 0.949);
uniform float sway = 0.05;
varying vec3 place;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = w;
	float k = clamp(VERTEX.y * 0.35, 0.0, 1.0);
	VERTEX.xz += vec2(sin(TIME * 1.3 + w.x * 0.6 + w.y), cos(TIME * 1.1 + w.z * 0.7)) * sway * k;
}

void fragment() {
	float tone = 0.5;
	if (UV2.x > 0.99) {
		vec4 leaf = texture(leaves, UV, -0.7);
		if (leaf.a < 0.42) {
			discard;
		}
		tone = leaf.r / max(leaf.a, 0.01);
	} else {
		tone = texture(grain, (place.xy + place.zz * 0.7) * 0.8).r - 0.08;
	}
	vec3 col = COLOR.rgb;
	col = tone < 0.40 ? col * vec3(0.66, 0.76, 0.82) : (tone > 0.72 ? col * vec3(1.24, 1.15, 0.92) : col);
	float air = (1.0 - exp(-max(length(VERTEX) - 34.0, 0.0) * mix(0.0044, 0.0030, smoothstep(2.0, 45.0, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y)))) * 0.86;
	ALBEDO = col * (1.0 - air);
	EMISSION = haze * air;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float open = smoothstep(0.3, 0.7, ATTENUATION);
	float lit = smoothstep(0.02, 0.08, d) * 0.7 + smoothstep(0.52, 0.58, d) * 0.3;
	DIFFUSE_LIGHT += (lit * open * 0.25 + 0.02) * LIGHT_COLOR;
}
