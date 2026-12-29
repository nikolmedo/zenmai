shader_type spatial;
render_mode cull_back;
// Engine 2.0 Actor & Karakuri Shader:
// Iconic cel-styled readability upgraded with soft shadow penumbras, screen-space normal curvature micro-AO,
// richer HDRI sky & sun reflections, and physical clearcoat/metallic specular highlights.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float rim : hint_range(0.0, 1.0) = 0.15;

varying float rough;
varying float micro_ao;
varying vec3 glint; // what it reflects head on: white for lacquer, its own colour for metal

// HDRI sky & sunlit town dome for authentic metallic and lacquered armor reflections.
vec3 surroundings(vec3 to, float blur) {
	vec3 sun = normalize(vec3(0.4155, 0.6691, 0.6161));
	vec3 ground = vec3(0.32, 0.28, 0.25);
	vec3 hor = vec3(0.78, 0.90, 0.97);
	vec3 zen = vec3(0.12, 0.36, 0.78);
	vec3 seen = mix(ground, hor, smoothstep(-0.08 - blur * 0.6, 0.06 + blur * 0.4, to.y));
	seen = mix(seen, zen, smoothstep(0.10 - blur * 0.2, 0.85, to.y) * 0.86);
	float sdot = max(dot(normalize(to), sun), 0.0);
	seen += vec3(0.85, 0.68, 0.38) * pow(sdot, mix(42.0, 6.0, blur)) * (1.0 - blur * 0.7);
	return seen;
}

// Smooth band with minimum anti-aliased softness so terminators read crisp without jagged aliasing.
float band(float edge, float value, float softness) {
	float w = max(fwidth(value), softness);
	return smoothstep(edge - w, edge + w, value);
}

// Painted panel lines carry alpha 0: far away they sink into the plate, leaving clean colour areas.
void vertex() {
	if (COLOR.a < 0.5 && PROJECTION_MATRIX[3][3] < 0.5) {
		float reach = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z / PROJECTION_MATRIX[1][1];
		VERTEX -= NORMAL * 0.012 * smoothstep(2.5, 3.7, reach);
	}
}

void fragment() {
	vec3 col = tint * COLOR.rgb;
	rough = 1.0 - 0.82 * sqrt(gloss);
	glint = vec3(0.05);
	vec3 shine = vec3(0.0);

	// Cheap screen-space normal curvature micro-AO: accentuates bevels, panel seams, joints, and cloth folds.
	vec3 dnx = dFdx(NORMAL);
	vec3 dny = dFdy(NORMAL);
	float curv = clamp(dot(dnx, dnx) + dot(dny, dny), 0.0, 1.0);
	// Hemisphere vertical AO: undersides of limbs, chins, and armor skirts sit slightly deeper in shade.
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float hemi_ao = mix(0.82, 1.0, smoothstep(-0.85, 0.35, world_n.y));
	micro_ao = clamp(hemi_ao * (1.0 - 0.22 * smoothstep(0.02, 0.28, curv)), 0.68, 1.0);
	col *= mix(0.86, 1.0, micro_ao);

	if (gloss > 0.0) {
		float high = max(col.r, max(col.g, col.b));
		float grey = 1.0 - smoothstep(0.42, 0.60, 1.0 - min(col.r, min(col.g, col.b)) / max(high, 0.001));
		float steel = metal * grey * max(1.0 - smoothstep(0.26, 0.40, high), smoothstep(0.13, 0.19, 1.0 - col.r / max(high, 0.001)) * (1.0 - smoothstep(0.66, 0.76, high)));
		float white = metal * (1.0 - steel) * smoothstep(0.45, 0.65, high) * smoothstep(0.55, 0.75, min(col.r, min(col.g, col.b)) / max(high, 0.001));
		col *= 1.0 + 0.18 * white;
		rough = mix(rough, 0.36, steel);
		glint = mix(glint, col, steel);
		float turned = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float t2 = turned * turned;
		vec3 share = glint + (max(vec3(0.82 - 0.78 * rough), glint) - glint) * t2 * t2;
		vec3 bounce = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		shine = surroundings(bounce, rough) * share * micro_ao;
		col *= (1.0 - 0.44 * steel) * (vec3(1.0) - share);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = emission_color * emission_energy + shine;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	// Soft shadow penumbra reception instead of hard step.
	float open = smoothstep(0.05, 0.95, ATTENUATION);
	float lit = band(0.04, facing, 0.045) * open;
	float mid = band(-0.38, facing, 0.09);

	// Cool HDRI sky fill + subtle warm bounce in shadowed planes, grounded by micro-AO.
	vec3 shadow_fill = mix(vec3(0.62, 0.74, 1.02), vec3(0.80, 0.88, 1.02), mid) * (0.032 + 0.030 * mid) * micro_ao;
	// Subtle warm scatter at the soft shadow penumbra transition.
	shadow_fill += vec3(0.042, 0.020, 0.005) * sin(open * PI) * smoothstep(-0.08, 0.25, facing);

	float direct = lit * (0.32 + 0.11 * max(facing, 0.0));
	DIFFUSE_LIGHT += (direct + shadow_fill * (1.0 - lit * 0.86)) * LIGHT_COLOR;

	// Crisp anime-inspired rim light modulated smoothly by soft shadow penumbra.
	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = band(0.68, fresnel, 0.06) * band(-0.18, facing, 0.08) * mix(0.35, 1.0, open);
	DIFFUSE_LIGHT += edge * max(rim, 0.18) * LIGHT_COLOR * 0.65;

	// GGX highlight + crisp lacquer clearcoat glint on robots and glossy parts.
	if (gloss > 0.0 && lit > 0.01) {
		vec3 between = normalize(LIGHT + VIEW);
		float peak = clamp(dot(NORMAL, between), 0.0, 1.0);
		float tight = rough * rough * rough * rough;
		float spread = peak * peak * (tight - 1.0) + 1.0001;
		float reach = max(dot(LIGHT, between), 0.30);
		float hit = tight / (spread * spread * reach * reach * (rough * 4.0 + 2.0));
		float core = band(0.968, peak, 0.012) * gloss * 0.16;
		SPECULAR_LIGHT += (glint * hit / (1.0 + hit * 0.14) * 0.32 + core) * lit * micro_ao * LIGHT_COLOR;
	}
}
