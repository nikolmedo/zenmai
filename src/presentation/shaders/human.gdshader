shader_type spatial;
render_mode cull_back;
// Anime 3D NPR Cel-Shading shader for characters:
// - Crisp 3-band stepped cel-shading calibrated for ACES + cinema LUT (rich warm skin, saturated cloth, zero chalky bloom)
// - Clean directional Rim Lighting separating characters from sunlit streets
// - Stylized anime "angel-ring" specular ribbon on hair (pigment-tinted, jagged strand breaks, never washes out the crown)
// - High-resolution UV facial feature overlay (eyes, lashes, brows, mouth, blush) exempt from muddy shadows

// 0 = cloth + mixed skin limbs, 1 = head / face (warm peach cel skin + UV face map), 2 = hair (angel-ring halo)
uniform int surface_kind = 0;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.26;
uniform float weave_strength : hint_range(0.0, 1.0) = 0.18;
uniform float hair_sheen : hint_range(0.0, 1.0) = 0.72;
uniform bool has_face_tex = false;
uniform sampler2D face_tex : source_color, filter_linear_mipmap, repeat_disable;

varying vec3 obj_pos;
varying vec3 obj_norm;
varying float micro_ao;
varying float skin_mask;
varying float feature_mask;

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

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

void vertex() {
	obj_pos = VERTEX;
	obj_norm = normalize(NORMAL);
}

void fragment() {
	vec3 col = COLOR.rgb;
	feature_mask = 0.0;

	if (surface_kind == 1 && has_face_tex) {
		vec4 face_px = texture(face_tex, UV);
		// Keep painted eyes, catchlights, lashes, brows, and mouth razor crisp over the skin albedo.
		col = mix(col, face_px.rgb, face_px.a);
		feature_mask = face_px.a;
	}

	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float max_c = max(col.r, max(col.g, col.b));
	float min_c = min(col.r, min(col.g, col.b));
	float sat = (max_c - min_c) / max(max_c, 0.001);

	// Broad skin detector covering pale, warm, tan, and deep brown skin tones while excluding eyes, lashes, and clothes.
	float warm_order = smoothstep(0.004, 0.036, col.r - col.g) * smoothstep(0.012, 0.065, col.g - col.b);
	float skin_luma = smoothstep(0.032, 0.085, luma) * (1.0 - smoothstep(0.84, 0.94, luma));
	float skin_sat = smoothstep(0.09, 0.22, sat) * (1.0 - smoothstep(0.76, 0.90, sat));
	skin_mask = surface_kind == 1
		? skin_luma * warm_order * (1.0 - feature_mask * 0.92)
		: (surface_kind == 0 ? warm_order * skin_luma * skin_sat : 0.0);

	// Clean anime curvature crevice darkening: crisp depth in folds, pockets, fingers, and hair parting.
	vec3 dnx = dFdx(NORMAL);
	vec3 dny = dFdy(NORMAL);
	float curv = clamp(dot(dnx, dnx) + dot(dny, dny), 0.0, 1.0);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float hemi = mix(0.80, 1.0, smoothstep(-0.75, 0.35, world_n.y));
	float curv_w = surface_kind == 1 ? 0.04 : (surface_kind == 2 ? 0.34 : 0.38);
	micro_ao = clamp(hemi * (1.0 - curv_w * smoothstep(0.018, 0.24, curv)), 0.52, 1.0);

	// Crisp woven fabric texture (twill + warp/weft + subtle cotton/linen fiber variation) with distance fade.
	if (surface_kind == 0 && skin_mask < 0.5 && weave_strength > 0.01) {
		float px = max(length(dFdx(obj_pos)), length(dFdy(obj_pos)));
		float fade_fine = 1.0 - smoothstep(0.0025, 0.011, px);
		float fade_med = 1.0 - smoothstep(0.005, 0.022, px);
		float cloth_w = weave_strength * (1.0 - skin_mask);
		if (fade_med > 0.001) {
			float ang = atan(obj_pos.x, obj_pos.z);
			float u = ang * 0.14;
			float v = obj_pos.y;
			// Fine cross-weave + subtle diagonal twill (reads as cotton/denim/canvas up close).
			float warp = sin(u * 260.0) * 0.5 + 0.5;
			float weft = sin(v * 260.0) * 0.5 + 0.5;
			float twill = sin((u + v) * 195.0) * 0.5 + 0.5;
			float weave = (mix(warp * weft, twill, 0.55) - 0.42) * fade_fine;
			// Macro fabric slub / subtle dye variation so large panels never look like flat plastic.
			float slub = (noise3(obj_pos * 46.0) - 0.5) * 0.7 + (noise3(obj_pos * 18.0) - 0.5) * 0.3;
			col *= 1.0 + (weave * 0.16 + slub * 0.14 * fade_med) * cloth_w;
		}
	} else if (surface_kind == 2) {
		float px = max(length(dFdx(obj_pos)), length(dFdy(obj_pos)));
		float fade = 1.0 - smoothstep(0.005, 0.022, px);
		if (fade > 0.001) {
			float strand = (noise3(vec3(obj_pos.x * 52.0, obj_pos.y * 8.0, obj_pos.z * 52.0)) - 0.5) * fade;
			col *= 1.0 + strand * 0.06;
		}
	}

	// Ground crevices cleanly (exempt painted facial features so eyes & catchlights stay sparkling bright).
	vec3 ao_tint = mix(vec3(0.74, 0.76, 0.86), vec3(1.0), micro_ao);
	float ao_amt = surface_kind == 1 ? 0.20 * (1.0 - feature_mask) : 0.78;
	col *= mix(vec3(1.0), ao_tint, ao_amt);

	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = vec3(0.0);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = 1.0 - ndv;
	// Clean stepped shadow attenuation so cast shadows keep crisp anime edges.
	float open = smoothstep(0.18, 0.44, ATTENUATION);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);

	// 3-band stepped Anime Cel-Shading calibrated to ACES + film LUT (rich warm skin, saturated cloth, zero bleached bloom):
	float is_face = surface_kind == 1 ? 1.0 : 0.0;
	float edge_lo = mix(-0.02, -0.06, max(skin_mask, is_face * 0.85));
	float edge_hi = mix(0.065, 0.06, max(skin_mask, is_face * 0.85));
	float band_main = smoothstep(edge_lo, edge_hi, ndl) * open;
	// Subtle crisp 3rd highlight band on brightest sunlit plane.
	float band_bright = smoothstep(0.52, 0.66, ndl) * open;
	// Deep core shadow band on back/underside (band 1).
	float band_deep = smoothstep(-0.55, -0.18, ndl);

	// Saturated anime shadow colors: warm rosy-peach on skin, rich cool indigo-slate on cloth & hair.
	vec3 skin_shadow = vec3(0.195, 0.125, 0.115);
	vec3 cloth_shadow = vec3(0.095, 0.112, 0.168) * mix(0.75, 1.0, band_deep) * micro_ao;
	vec3 hair_shadow = vec3(0.088, 0.102, 0.155) * mix(0.72, 1.0, band_deep) * micro_ao;
	vec3 base_shadow = surface_kind == 2 ? hair_shadow : mix(cloth_shadow, skin_shadow, skin_mask);

	// Keep painted eyes/catchlights luminous & clear even in partial face shadow.
	vec3 feature_shadow = vec3(0.24, 0.23, 0.26);
	base_shadow = mix(base_shadow, feature_shadow, feature_mask * 0.88);

	// Calibrated lit band: rich warm skin & vivid garments without triggering ACES white bloom.
	float lit_level = mix(0.31, 0.325, max(skin_mask, is_face)) + 0.045 * band_bright * (1.0 - feature_mask * 0.6);
	vec3 lit_color = vec3(lit_level) * mix(vec3(0.90, 0.92, 0.97), vec3(1.0), micro_ao);

	// Warm peach subsurface glow right along the skin cel terminator.
	float sss_edge = exp(-pow((ndl - 0.0) / 0.13, 2.0)) * open * skin_mask * (1.0 - feature_mask);
	vec3 sss = vec3(0.11, 0.032, 0.016) * sss_edge * (is_face > 0.5 ? 0.65 : 0.45);

	// Subtle cool sky / warm pavement fill inside shadows so dark clothes keep clean form.
	vec3 bounce = mix(vec3(0.042, 0.035, 0.032), vec3(0.038, 0.056, 0.088), smoothstep(-0.35, 0.45, world_n.y));
	vec3 cel_diffuse = mix(base_shadow + bounce * (1.0 - feature_mask * 0.65), lit_color, band_main) + sss;

	// Crisp stepped Anime Rim Lighting on sunlit edges (separates characters from sunny cobblestone streets).
	float rim_mask = smoothstep(0.58, 0.78, fresnel) * smoothstep(-0.08, 0.32, ndl) * mix(0.20, 1.0, open);
	vec3 rim_col = surface_kind == 2
		? mix(ALBEDO * 1.45, vec3(0.96, 0.92, 0.86), 0.18)
		: mix(vec3(0.92, 0.95, 1.0), vec3(1.0, 0.90, 0.80), skin_mask);
	float rim_amt = rim_mask * rim_strength * (1.0 - feature_mask * 0.92);

	// Subtle fabric sheen on cloth (soft cotton/velvet grazing lift + crisp satin highlight on dark jackets/leather).
	float cloth_sheen = 0.0;
	if (surface_kind == 0 && skin_mask < 0.4) {
		float cloth_luma = dot(ALBEDO, vec3(0.299, 0.587, 0.114));
		float dark_fabric = 1.0 - smoothstep(0.08, 0.32, cloth_luma);
		float grazing = pow(fresnel, 2.6) * smoothstep(-0.15, 0.35, ndl) * open;
		vec3 half_v = normalize(LIGHT + VIEW);
		float spec_band = smoothstep(0.86, 0.94, max(dot(NORMAL, half_v), 0.0)) * open * dark_fabric;
		cloth_sheen = (grazing * 0.055 + spec_band * 0.055) * (1.0 - skin_mask);
	}

	DIFFUSE_LIGHT += (cel_diffuse + rim_col * rim_amt + vec3(cloth_sheen)) * LIGHT_COLOR;

	// Stylized Anime Hair Halo ("Angel Ring"): narrow crisp jagged horizontal ribbon around the upper-mid hair,
	// deeply pigment-tinted so dark hair gleams rich cobalt/chestnut instead of bleaching grey-white.
	if (surface_kind == 2 && open > 0.08 && hair_sheen > 0.01) {
		float angle = atan(obj_pos.x, obj_pos.z);
		// Organic anime sawtooth/strand-break modulation along the horizontal halo band.
		float jag = sin(angle * 9.0) * 0.006 + sin(angle * 21.0 + 1.2) * 0.003;
		// Tilt the band subtly toward the incoming view/light direction so it shifts alive as the camera moves.
		float band_y = 0.252 + jag - 0.016 * clamp(obj_norm.y, -0.5, 0.5);
		float dist = abs(obj_pos.y - band_y);
		// Strictly exclude the top crown pole (where normal points straight up) so no grey bald spot ever forms.
		float side_mask = smoothstep(0.86, 0.45, abs(obj_norm.y)) * smoothstep(-0.10, 0.24, ndl);
		float halo_sharp = (1.0 - smoothstep(0.008, 0.014, dist)) * side_mask;
		float halo_soft = (1.0 - smoothstep(0.014, 0.028, dist)) * side_mask * 0.32;
		// Pigment-rich anime sheen (deep navy -> luminous cobalt; chestnut -> warm caramel; blond/white -> soft cream).
		float hair_luma = dot(ALBEDO, vec3(0.299, 0.587, 0.114));
		vec3 tint = mix(ALBEDO * 2.8 + vec3(0.035, 0.045, 0.075), vec3(0.95, 0.92, 0.88), smoothstep(0.25, 0.85, hair_luma) * 0.45);
		SPECULAR_LIGHT += tint * (halo_sharp * 0.15 + halo_soft * 0.05) * hair_sheen * open * LIGHT_COLOR;
	}
}
