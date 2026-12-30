shader_type spatial;
render_mode cull_back;
// Outline-free stylized Karakuri shader:
// Replaces exterior ink hulls with machined brushed steel/brass, satin-lacquered ceramic armor,
// crisp bevel glints, HDRI sky/pavement reflections, and deep crevice micro-AO.

uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.55;
uniform float metal : hint_range(0.0, 1.0) = 1.0;
uniform float rim : hint_range(0.0, 1.0) = 0.16;
uniform float grain : hint_range(0.0, 1.0) = 0.60;

varying vec3 obj_pos;
varying float is_patch;
varying float rough;
varying float micro_ao;
varying float metal_mask;
varying float seam_mask;
varying float bevel_edge;
varying vec3 glint;

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// Smooth 3D value noise in object space so micro-grain sticks to moving robot parts with zero moire.
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash3(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash3(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash3(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash3(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash3(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash3(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash3(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash3(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

// Fine brushed machining grain on bare steel & brass; fades cleanly with pixel footprint to prevent aliasing.
float brushed_metal(vec3 p) {
	float px = max(length(dFdx(p)), length(dFdy(p)));
	float fade = 1.0 - smoothstep(0.0018, 0.010, px);
	if (fade <= 0.001) {
		return 0.0;
	}
	float streak = noise3(vec3(p.x * 28.0, p.y * 195.0, p.z * 28.0)) - 0.5;
	float micro = noise3(p * 145.0 + vec3(2.7, 5.1, 1.9)) - 0.5;
	return (streak * 0.68 + micro * 0.32) * fade;
}

// Subtle metallic-flake / satin enamel finish on painted ceramic armor plates.
float lacquer_flake(vec3 p) {
	float px = max(length(dFdx(p)), length(dFdy(p)));
	float fade = 1.0 - smoothstep(0.002, 0.010, px);
	if (fade <= 0.001) {
		return 0.0;
	}
	float fine = noise3(p * 165.0) - 0.5;
	float broad = noise3(p * 26.0 + vec3(7.3, 1.4, 4.9)) - 0.5;
	return (fine * 0.55 + broad * 0.45) * fade;
}

// HDRI coastal sky & warm sunlit town reflection dome for machined metal and lacquered armor.
vec3 surroundings(vec3 to, float blur) {
	vec3 sun = normalize(vec3(0.4155, 0.6691, 0.6161));
	vec3 ground = vec3(0.36, 0.29, 0.24);
	vec3 hor = vec3(0.80, 0.90, 0.97);
	vec3 zen = vec3(0.16, 0.40, 0.80);
	vec3 seen = mix(ground, hor, smoothstep(-0.10 - blur * 0.55, 0.08 + blur * 0.38, to.y));
	seen = mix(seen, zen, smoothstep(0.10 - blur * 0.20, 0.86, to.y) * 0.88);
	float sdot = max(dot(normalize(to), sun), 0.0);
	seen += vec3(0.95, 0.76, 0.46) * pow(sdot, mix(46.0, 6.0, blur)) * (1.0 - blur * 0.68);
	return seen;
}

// Analytical sky & sunlit pavement diffuse fill matching human.gdshader for cohesive town lighting.
vec3 env_fill(vec3 world_n) {
	vec3 sky_top = vec3(0.42, 0.62, 0.94);
	vec3 sky_hor = vec3(0.72, 0.82, 0.94);
	vec3 ground = vec3(0.44, 0.34, 0.28);
	vec3 upper = mix(sky_hor, sky_top, smoothstep(0.0, 0.85, max(world_n.y, 0.0)));
	return mix(ground, upper, smoothstep(-0.5, 0.4, world_n.y));
}

// Painted panel seams carry alpha 0: at distance they recess cleanly into the plate to avoid clutter.
void vertex() {
	obj_pos = VERTEX;
	is_patch = COLOR.a < 0.5 ? 1.0 : 0.0;
	if (COLOR.a < 0.5 && PROJECTION_MATRIX[3][3] < 0.5) {
		float reach = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z / PROJECTION_MATRIX[1][1];
		VERTEX -= NORMAL * 0.012 * smoothstep(2.5, 3.7, reach);
	}
}

void fragment() {
	vec3 raw = COLOR.rgb;
	vec3 col = tint * raw;

	float high = max(raw.r, max(raw.g, raw.b));
	float low = min(raw.r, min(raw.g, raw.b));
	float sat = 1.0 - low / max(high, 0.001);
	float luma = dot(raw, vec3(0.299, 0.587, 0.114));

	// Recessed panel lines, vent slots, and gaskets stay deep matte charcoal.
	seam_mask = is_patch * (1.0 - smoothstep(0.045, 0.11, luma));

	// Classify bare machined steel/gunmetal frames vs warm clockwork brass/gold vs painted ceramic-enamel armor.
	float gray = 1.0 - smoothstep(0.42, 0.60, sat);
	float cool_steel = smoothstep(0.13, 0.19, 1.0 - raw.r / max(high, 0.001)) * (1.0 - smoothstep(0.66, 0.76, high));
	float dark_frame = 1.0 - smoothstep(0.26, 0.40, high);
	float steel = metal * gray * max(dark_frame, cool_steel) * (1.0 - seam_mask);

	float warm_gold = smoothstep(0.32, 0.48, raw.r) * smoothstep(0.16, 0.28, raw.g) * (1.0 - smoothstep(0.14, 0.24, raw.b));
	float gold_ratio = smoothstep(1.12, 1.38, raw.r / max(raw.g, 0.001)) * smoothstep(1.75, 2.50, raw.g / max(raw.b, 0.001));
	float brass = metal * warm_gold * gold_ratio * (1.0 - seam_mask);

	metal_mask = clamp(max(steel, brass * 0.88), 0.0, 1.0);
	float enamel_mask = (1.0 - metal_mask) * (1.0 - seam_mask);

	// Screen-space normal curvature separates machined bevels, overlapping plates, joints, and fingers without outlines.
	vec3 dnx = dFdx(NORMAL);
	vec3 dny = dFdy(NORMAL);
	float curv = clamp(dot(dnx, dnx) + dot(dny, dny), 0.0, 1.0);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float hemi_ao = mix(0.68, 1.0, smoothstep(-0.85, 0.42, world_n.y));
	float crevice = smoothstep(0.014, 0.26, curv);
	micro_ao = clamp(hemi_ao * (1.0 - 0.34 * crevice), 0.50, 1.0);
	bevel_edge = smoothstep(0.025, 0.22, curv) * smoothstep(-0.25, 0.35, world_n.y) * (1.0 - seam_mask);

	// Procedural micro-texture: silky brushed metal on steel/brass, fine satin-lacquer flake on painted plates.
	float brush = brushed_metal(obj_pos) * metal_mask * grain;
	float flake = lacquer_flake(obj_pos) * enamel_mask * grain;
	col *= 1.0 + brush * 0.068 + flake * 0.036;

	// Subtle micro-relief normal perturbation on brushed steel/brass so light glides across milled grain.
	float relief = brush * 0.00022 + flake * 0.00010;
	if (abs(relief) > 1e-6) {
		vec3 step_x = dFdx(VERTEX);
		vec3 step_y = dFdy(VERTEX);
		vec3 over_x = cross(step_y, NORMAL);
		vec3 over_y = cross(NORMAL, step_x);
		float area = dot(step_x, over_x);
		vec3 lean = sign(area) * (dFdx(relief) * over_x + dFdy(relief) * over_y);
		NORMAL = normalize(max(abs(area), 1e-9) * NORMAL - lean);
	}

	// Ground panel recesses, undersides, and mechanical joints with cool-tinted AO.
	vec3 ao_tint = mix(vec3(0.64, 0.70, 0.84), vec3(1.0), micro_ao);
	col *= mix(vec3(1.0), ao_tint, 0.92);
	col *= mix(1.0, 0.76, seam_mask);

	// Subtle crisp painted-bevel edge catch on raised chamfers.
	col *= 1.0 + bevel_edge * (0.04 + 0.06 * metal_mask);

	// Roughness & Fresnel F0: bare metal reflects its own hue; lacquered armor has crisp dielectric clearcoat.
	float base_rough = 1.0 - 0.78 * sqrt(gloss);
	rough = mix(base_rough, 0.30, steel);
	rough = mix(rough, 0.27, brass);
	rough = clamp(rough - bevel_edge * 0.06 + brush * 0.09, 0.16, 0.95);
	rough = mix(rough, 0.96, seam_mask);

	glint = mix(vec3(0.045), col, metal_mask);
	vec3 shine = vec3(0.0);

	if (gloss > 0.0 && seam_mask < 0.99) {
		// Keep bright white ceramic paint vibrant without letting sky reflections wash it flat.
		float bright_white = enamel_mask * smoothstep(0.55, 0.78, high) * smoothstep(0.65, 0.85, low / max(high, 0.001));
		col *= 1.0 + 0.06 * bright_white;

		float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float turned = 1.0 - ndv;
		float t2 = turned * turned;
		float t4 = t2 * t2;
		vec3 fres_max = max(vec3(0.84 - 0.72 * rough), glint);
		vec3 share = (glint + (fres_max - glint) * t4) * (1.0 - seam_mask);
		vec3 bounce = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float env_scale = mix(0.64, 0.92, metal_mask) * mix(1.0, 0.62, bright_white);
		shine = surroundings(bounce, rough) * share * mix(0.42, 1.0, micro_ao) * env_scale;
		col *= (1.0 - 0.56 * metal_mask) * (vec3(1.0) - share * mix(0.60, 0.90, metal_mask));
	}

	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = shine + emission_color * emission_energy;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = 1.0 - ndv;
	float open = smoothstep(0.04, 0.96, ATTENUATION);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);

	// Firm sculptural hard-surface diffuse: crisp flat armor facets & bevels without a jarring 2-tone cel cut.
	float wrap = 0.07;
	float diffuse_raw = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	float lit = mix(diffuse_raw, smoothstep(0.0, 1.0, diffuse_raw), 0.32) * open;

	// Directional sky + warm ground bounce inside shadows, grounded by crevice AO.
	vec3 fill = env_fill(world_n) * (0.058 + 0.036 * smoothstep(-0.6, 0.4, ndl)) * micro_ao;
	fill += vec3(0.030, 0.014, 0.004) * sin(open * PI) * smoothstep(-0.1, 0.3, ndl);

	// Natural outline-free silhouette separation:
	// - Sunlit rims catch a crisp sky/metal edge sheen.
	// - Shadowed rims subtly deepen so bright/white robots separate cleanly from sunlit walls and skies.
	float sun_rim = pow(fresnel, 3.0) * smoothstep(-0.16, 0.38, ndl) * mix(0.22, 1.0, open) * (1.0 - seam_mask);
	vec3 rim_tint = mix(vec3(0.95, 0.97, 1.0), mix(ALBEDO * 1.8, vec3(1.0), 0.35), metal_mask);
	float edge_depth = 1.0 - pow(fresnel, 2.7) * (1.0 - lit * 0.65) * 0.30;

	// Stronger directional N·L slope so adjacent machined armor planes and bevels read with unmistakable 3D volume.
	float direct = lit * (0.27 + 0.23 * max(ndl, 0.0)) * mix(0.68, 1.0, micro_ao);
	vec3 body_light = (vec3(direct) + fill * (1.0 - lit * 0.84)) * edge_depth;
	body_light += rim_tint * (sun_rim * (rim + 0.08 + bevel_edge * 0.10));
	DIFFUSE_LIGHT += body_light * LIGHT_COLOR;

	// Physical GGX specular (ALBEDO-tinted on steel/brass, crisp clearcoat on lacquered enamel) + bevel catch.
	if (gloss > 0.0 && lit > 0.01 && seam_mask < 0.99) {
		vec3 half_vec = normalize(LIGHT + VIEW);
		float ndh = clamp(dot(NORMAL, half_vec), 0.0, 1.0);
		float a2 = rough * rough * rough * rough;
		float denom = ndh * ndh * (a2 - 1.0) + 1.0001;
		float reach = max(dot(LIGHT, half_vec), 0.30);
		float ggx = a2 / (denom * denom * reach * reach * (rough * 4.0 + 2.0));
		float compressed = ggx / (1.0 + ggx * 0.22);
		float clearcoat = pow(ndh, 96.0) * gloss * (1.0 - metal_mask * 0.65) * 0.14;
		float edge_boost = 1.0 + bevel_edge * 0.45;
		vec3 spec = (glint * compressed * 0.34 + vec3(clearcoat)) * edge_boost * (1.0 - seam_mask);
		SPECULAR_LIGHT += spec * lit * micro_ao * LIGHT_COLOR;
	}
}
