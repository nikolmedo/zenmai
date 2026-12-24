shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Leaf clumps in three flat tones. Faces with UV2 = 1 are cards cut by the leaf texture
// (r: leaf tone, a: shape); everything else is the solid core behind them.
// TANGENT points to the middle of the card or clump, UV2.y metres away.
uniform sampler2D leaves : repeat_disable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 haze : source_color = vec3(0.706, 0.878, 0.949);
uniform float sway = 0.05;
varying vec3 place;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = w;
	// Whatever comes within a step or two of the eye draws in towards its own middle, so no leaf fills the view.
	// The shadow map looks from far off, so shadows keep the whole crown.
	vec3 inward = TANGENT * UV2.y;
	vec3 middle = (MODEL_MATRIX * vec4(VERTEX + inward, 1.0)).xyz;
	float away = distance(middle, INV_VIEW_MATRIX[3].xyz) - (UV2.x > 0.99 ? 0.0 : UV2.y);
	VERTEX += inward * (1.0 - smoothstep(0.9, 2.8, away)) * step(0.001, UV2.y);
	float k = clamp(VERTEX.y * 0.35, 0.0, 1.0);
	VERTEX.xz += vec2(sin(TIME * 1.3 + w.x * 0.6 + w.y), cos(TIME * 1.1 + w.z * 0.7)) * sway * k;
}

void fragment() {
	float tone = 0.5;
	if (UV2.x > 0.99) {
		vec4 leaf = texture(leaves, UV, -0.7);
		float cut = 0.42;
		if (PROJECTION_MATRIX[3][3] == 0.0 && VERTEX.z > -20.0) {
			// A card seen along its plane is only a smear: close by it gives way to its neighbours.
			vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
			float edge_on = 1.0 - smoothstep(0.14, 0.30, abs(dot(face, normalize(VERTEX))));
			cut += 0.62 * edge_on * (1.0 - smoothstep(12.0, 20.0, -VERTEX.z));
		}
		if (leaf.a < cut) {
			discard;
		}
		tone = leaf.r / max(leaf.a, 0.01);
	} else {
		tone = texture(grain, (place.xy + place.zz * 0.7) * 0.8).r - 0.08;
	}
	vec3 col = COLOR.rgb;
	col = tone < 0.40 ? col * vec3(0.56, 0.72, 0.80) : (tone > 0.70 ? col * vec3(1.28, 1.22, 0.86) : col * vec3(1.02, 1.04, 0.96));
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
	float open = smoothstep(0.28, 0.70, ATTENUATION);
	float lit = smoothstep(0.0, 0.08, d) * 0.65 + smoothstep(0.48, 0.56, d) * 0.35;
	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.68, 0.78, fresnel) * smoothstep(-0.1, 0.2, d) * open;
	DIFFUSE_LIGHT += (lit * open * 0.32 + rim * 0.18 + 0.03) * LIGHT_COLOR;
}
