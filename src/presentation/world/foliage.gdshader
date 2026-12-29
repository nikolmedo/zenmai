shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Engine 2.0 Foliage Shader:
// Soft shadow reception, sunlit subsurface scattering (SSS) translucency, traveling coastal wind gusts,
// crown-depth ambient occlusion, and directional Mie aerial perspective.
uniform sampler2D leaves : repeat_disable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.4155, 0.6691, 0.6161);
uniform vec3 haze : source_color = vec3(0.588, 0.800, 0.894);
uniform float sway = 0.055;
varying vec3 place;
varying float crown_ao;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	place = w;
	// Whatever comes within a step or two of the eye draws in towards its own middle, so no leaf fills the view.
	vec3 inward = TANGENT * UV2.y;
	vec3 middle = (MODEL_MATRIX * vec4(VERTEX + inward, 1.0)).xyz;
	float away = distance(middle, INV_VIEW_MATRIX[3].xyz) - (UV2.x > 0.99 ? 0.0 : UV2.y);
	VERTEX += inward * (1.0 - smoothstep(0.9, 2.8, away)) * step(0.001, UV2.y);

	// Inner solid cores sit deeper in shade than outer sunlit leaf cards.
	crown_ao = UV2.x > 0.99 ? mix(0.76, 1.0, clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0)) : 0.62;

	// Traveling coastal breeze gust wave + local leaf flutter.
	float k = clamp(VERTEX.y * 0.35, 0.0, 1.0);
	float gust = 0.65 + 0.45 * sin(TIME * 0.85 + w.x * 0.14 + w.z * 0.11);
	vec2 flutter = vec2(
		sin(TIME * 1.45 + w.x * 0.62 + w.y * 0.9),
		cos(TIME * 1.18 + w.z * 0.68 + w.x * 0.4)
	);
	VERTEX.xz += flutter * sway * k * gust;
	VERTEX.y += sin(TIME * 1.9 + w.x + w.z) * sway * 0.22 * k;
}

void fragment() {
	float tone = 0.5;
	float core_bump = 0.0;
	if (UV2.x > 0.99) {
		vec4 leaf = texture(leaves, UV, -0.65);
		float cut = 0.42;
		if (PROJECTION_MATRIX[3][3] == 0.0 && VERTEX.z > -20.0) {
			vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
			float edge_on = 1.0 - smoothstep(0.14, 0.30, abs(dot(face, normalize(VERTEX))));
			cut += 0.62 * edge_on * (1.0 - smoothstep(12.0, 20.0, -VERTEX.z));
		}
		if (leaf.a < cut) {
			discard;
		}
		tone = leaf.r / max(leaf.a, 0.01);
	} else {
		// Rich dappled multi-scale leaf-cluster texture on inner canopy core so it never reads as bare geometry.
		vec2 cp = place.xy * 0.85 + place.zy * vec2(0.72, 0.55);
		vec4 g1 = texture(grain, cp * 1.15);
		vec4 g2 = texture(grain, cp * 2.4 + vec2(0.31, 0.77));
		tone = clamp(g1.g * 0.55 + g2.b * 0.35 + g1.r * 0.10 - 0.16, 0.0, 1.0);
		core_bump = (g1.g - 0.5) * 0.018 + (g2.b - 0.5) * 0.010;
	}
	vec3 col = COLOR.rgb;
	// Smooth organic leaf-cluster color variation from cool deep shadow leaves to sunlit warm tips.
	vec3 cool_leaf = col * vec3(0.46, 0.66, 0.76);
	vec3 mid_leaf = col * vec3(0.94, 1.00, 0.88);
	vec3 warm_leaf = col * vec3(1.18, 1.14, 0.76);
	col = mix(cool_leaf, mid_leaf, smoothstep(0.22, 0.54, tone));
	col = mix(col, warm_leaf, smoothstep(0.58, 0.88, tone));
	// Crown depth AO grounds the foliage canopy so trees read with rich three-dimensional volume.
	col *= mix(0.72, 1.02, crown_ao);
	if (core_bump != 0.0) {
		vec3 sx = dFdx(VERTEX);
		vec3 sy = dFdy(VERTEX);
		vec3 ox = cross(sy, NORMAL);
		vec3 oy = cross(NORMAL, sx);
		float area = dot(sx, ox);
		NORMAL = normalize(max(abs(area), 1e-9) * NORMAL - sign(area) * (dFdx(core_bump) * ox + dFdy(core_bump) * oy));
	}

	// Matching Engine 2.0 Mie aerial perspective.
	float dist = length(VERTEX);
	vec3 world_eye = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	float air = (1.0 - exp(-max(dist - 42.0, 0.0) * mix(0.0034, 0.0020, smoothstep(1.0, 50.0, place.y)))) * 0.82;
	float mie = pow(max(dot(world_eye, normalize(sun_dir)), 0.0), 4.0);
	vec3 air_col = mix(haze, vec3(0.96, 0.91, 0.80), mie * 0.48);

	ALBEDO = col * (1.0 - air);
	EMISSION = air_col * air;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

void light() {
	float d = dot(NORMAL, LIGHT);
	// Soft dappled shadow reception preserving full hardware PCF penumbra.
	float open = smoothstep(0.05, 0.95, ATTENUATION);
	float lit = smoothstep(-0.12, 0.35, d) * 0.65 + smoothstep(0.32, 0.72, d) * 0.35;
	// Sunlit subsurface translucency (SSS): warm golden-green glow when sunlight passes through leaves.
	float back_view = clamp(dot(VIEW, -LIGHT), 0.0, 1.0);
	float sss = (pow(back_view, 3.0) * 0.75 + smoothstep(-0.4, 0.2, -d) * 0.25) * open * crown_ao;
	// Delicate sunlit leaf rim.
	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.62, 0.86, fresnel) * smoothstep(-0.15, 0.30, d) * open;
	// Cool HDRI sky bounce in deep foliage shade.
	vec3 sky_shade = vec3(0.58, 0.72, 0.98) * (0.028 + 0.024 * crown_ao);
	vec3 direct = vec3(lit * open * 0.38 + rim * 0.16);
	vec3 translucency = vec3(0.32, 0.30, 0.10) * sss;
	DIFFUSE_LIGHT += (direct + translucency + sky_shade * (1.0 - open * 0.82)) * LIGHT_COLOR;
}
