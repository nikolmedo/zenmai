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
// Eyes painted larger than they should be seen, as a ratio of width and height; whether the mouth is painted open;
// whether hair falls over the forehead and shades it.
uniform vec2 eye_fit = vec2(1.0);
uniform bool open_mouth = false;
uniform float fringe : hint_range(0.0, 1.0) = 0.0;
// What this face is doing: x how far the lids are down, y whether that is a smile (1) or a blink (0), z the mouth
// moving, w the brows, up or down. See HumanModel._feel().
#ifdef MOVING_FACE // the engine has room for some 4000 meshes with a value of their own, and a full town has more
instance uniform vec4 mood = vec4(0.0);
#else
const vec4 mood = vec4(0.0);
#endif
uniform sampler2D face_tex : source_color, filter_linear_mipmap, repeat_disable;

varying vec3 obj_pos;
varying vec3 obj_norm;
varying float micro_ao;
varying float skin_mask;
varying float feature_mask;
// How strongly the cloth gathers here, and the measure across its folds: they run where this does not change.
varying vec2 gather;
varying flat float side; // of the body: folds are not mirrored from one leg to the other

// Where each piece of clothing gathers, by the cut written in UV.x (HumanParts.Cut), measured on its own joint with
// +X away from the body. x: how much, y: meters across the folds.
vec2 gathers(int cut, vec3 p) {
	float ax = abs(p.x);
	if (cut == 0) { // trunk: pulled out of the armpits, slack over the waist, caught at the hem
		vec2 pit = vec2(ax - 0.112, p.y - 0.235) / vec2(0.055, 0.085);
		float much = 0.26 + 0.62 * exp(-dot(pit, pit)) + 0.50 * exp(-pow((p.y - 0.055) / 0.052, 2.0)) + 0.35 * exp(-pow((p.y + 0.045) / 0.028, 2.0));
		much *= 1.0 - smoothstep(0.315, 0.385, p.y);
		return vec2(much, p.y - ax * mix(0.25, 1.15, smoothstep(0.08, 0.24, p.y)) + p.x * 0.35);
	}
	if (cut == 1) { // seat: pulled across from the hips to the crotch
		return vec2(0.52 * smoothstep(0.045, 0.0, p.y), p.y - ax * 0.75);
	}
	if (cut == 2) { // upper arm: out of the armpit, and bunched above the elbow
		float much = 0.34 + 0.66 * smoothstep(-0.12, -0.20, p.y) + 0.36 * smoothstep(-0.10, -0.02, p.y) * smoothstep(0.02, -0.03, p.x);
		return vec2(much * smoothstep(0.012, -0.03, p.y), p.y + p.z * 0.85 - p.x * 0.45);
	}
	if (cut == 3) { // forearm: fanning out of the crook, and stacked on the cuff
		float much = 0.30 + 0.62 * smoothstep(-0.07, -0.005, p.y) + 0.55 * smoothstep(-0.095, -0.14, p.y);
		return vec2(much, p.y - p.z * 0.9 + p.x * 0.4);
	}
	if (cut == 4) { // thigh: from the crotch outwards, and at the knee
		float much = 0.24 + 0.66 * smoothstep(-0.17, -0.03, p.y) * smoothstep(0.045, -0.03, p.x) + 0.70 * smoothstep(-0.24, -0.34, p.y);
		return vec2(much, p.y - p.x * mix(0.35, 1.25, smoothstep(-0.22, -0.06, p.y)) + p.z * 0.30);
	}
	if (cut == 5) { // shin: under the knee, and stacked on the shoe
		float much = 0.26 + 0.55 * smoothstep(-0.10, -0.01, p.y) + 0.80 * smoothstep(-0.20, -0.32, p.y);
		return vec2(much, p.y + p.x * 0.55 + p.z * 0.45);
	}
	// What hangs from the hips falls in long folds that open downward.
	return vec2(0.55 * smoothstep(0.02, -0.12, p.y), atan(p.x, p.z) * 0.12);
}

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

// The painted face at a point of the head in meters, with the lids, the brows and the mouth where `mood` has them.
// Each works in a box of its own, so that whatever picture it is given only has to keep its features in their places
// (HumanFace.EYE_X and those beside it).
vec4 face_at(vec2 p) {
	const vec2 EYE = vec2(0.0475, 0.098);
	const vec2 BOX = vec2(0.038, 0.0335);
	const vec3 LINE = vec3(0.022, 0.012, 0.016);
	vec2 q = p;
	vec4 over = vec4(0.0);
	float keep = 1.0;
	vec2 e = vec2(abs(p.x) - EYE.x, p.y - EYE.y);
	float forehead = 0.172 - EYE.y;
	if (abs(e.x) < BOX.x && e.y > -BOX.y && e.y < forehead) {
		// The eye shrinks about its middle, and the brow over it comes down with the lid instead of being cut.
		vec2 grow = 1.0 / eye_fit - 1.0;
		vec2 edge = 1.0 - smoothstep(vec2(0.74), vec2(1.0), vec2(abs(e.x), max(-e.y, 0.0)) / BOX);
		float above = 1.0 - smoothstep(BOX.y, forehead, e.y);
		vec2 from = e + vec2(e.x, min(e.y, BOX.y * 0.74)) * grow * edge.x * edge.y * above;
		from.y -= mood.w * 0.0065 * sin(clamp((e.y - BOX.y) / (forehead - BOX.y), 0.0, 1.0) * PI);
		if (mood.x > 0.0 && e.y < BOX.y) { // the upper lid comes down to the lower one
			from.y = (from.y + 0.010 * mood.x) / (1.0 - 0.94 * mood.x);
			keep = step(abs(from.y), BOX.y) * (1.0 - smoothstep(0.55, 0.80, mood.x));
		}
		q = vec2(sign(p.x) * (from.x + EYE.x), from.y + EYE.y);
		// Closed, all that is left is one line: hanging in a blink, arched when the whole face laughs.
		float shut = smoothstep(0.60, 0.85, mood.x);
		if (shut > 0.0) {
			float across = e.x / (0.0245 * eye_fit.x);
			float bend = mix(-0.0050, 0.0085, mood.y) * (1.0 - across * across);
			float off = abs(e.y - mix(-0.006, -0.008, mood.y) - bend);
			float width = 0.0021 * sqrt(max(1.0 - across * across, 0.0)) + 0.0004;
			over = vec4(LINE, shut * (1.0 - smoothstep(width, width + 0.0011, off)) * step(abs(across), 1.0));
		}
	}
	vec2 m = vec2(p.x, p.y - 0.0395);
	if (mood.z > 0.01 && abs(m.x) < 0.036 && m.y > -0.030 && m.y < 0.012) {
		if (open_mouth) { // it closes and opens again, hanging from the upper lip
			float size = 1.0 - 0.62 * mood.z;
			float from = (m.y - 0.004) / size + 0.004;
			keep = m.y < 0.004 ? step(-0.030, from) : 1.0;
			q.y = m.y < 0.004 ? from + 0.0395 : p.y;
			q.x = p.x / mix(1.0, 0.86, mood.z);
		} else {
			vec2 r = m - vec2(0.0, -0.0010 - 0.0050 * mood.z);
			float d = length(r / vec2(0.0118, 0.0018 + 0.0078 * mood.z));
			vec3 inner = mix(vec3(0.195, 0.028, 0.034), vec3(0.72, 0.26, 0.22), smoothstep(-0.10, -0.75, r.y / (0.0018 + 0.0078 * mood.z)));
			over = vec4(mix(inner, LINE + vec3(0.03, 0.0, 0.0), smoothstep(0.78, 0.90, d)), 1.0 - smoothstep(1.0, 1.12, d));
		}
	}
	vec4 given = textureLod(face_tex, vec2(0.5 + q.x / 0.25, 1.0 - q.y / 0.25), textureQueryLod(face_tex, vec2(0.5 + p.x / 0.25, 1.0 - p.y / 0.25)).x);
	given.a *= keep;
	// Painted for a white page; under this light the same colors come out purer than anybody's eyes.
	given.rgb = mix(given.rgb, vec3(dot(given.rgb, vec3(0.299, 0.587, 0.114))), 0.26) * 0.95;
	return vec4(mix(given.rgb, over.rgb, over.a), max(given.a, over.a));
}

// How far a leg gives way, in depth, to what is worn over it: a thigh that swings under a shirt would come through its
// hem. HumanParts.Cut in `uv`, as in outline.gdshader, whose line has to go with it.
float yields(vec2 uv, float y) {
	if (abs(abs(uv.y) - 1.0) > 0.01) {
		return 0.0;
	}
	int cut = int(uv.x + 0.5);
	return cut == 1 ? 0.045 : (cut == 4 ? 0.045 * smoothstep(-0.17, -0.09, y) : 0.0);
}

void vertex() {
	obj_pos = VERTEX;
	obj_norm = normalize(NORMAL);
	side = UV.y;
	vec4 spot = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * spot;
	if (surface_kind == 0) {
		float back = PROJECTION_MATRIX[3][3] < 0.5 ? yields(UV, VERTEX.y) : 0.0; // not in the shadow it casts
		vec4 deep = PROJECTION_MATRIX * vec4(spot.xyz + normalize(spot.xyz) * back, 1.0);
		POSITION.z = back > 0.0 ? deep.z / deep.w * POSITION.w : POSITION.z;
		gather = abs(abs(UV.y) - 1.0) < 0.01 ? gathers(int(UV.x + 0.5), vec3(VERTEX.x * (UV.y < 0.0 ? -1.0 : 1.0), VERTEX.yz)) : vec2(0.0); // a kite and a pigeon have no sleeves
	}
}

void fragment() {
	vec3 col = COLOR.rgb;
	float stuff = COLOR.a; // what it is made of, see MeshKit.SKIN and those after it
	feature_mask = 0.0;

	if (surface_kind == 1 && has_face_tex) {
		vec4 face_px = UV.x > 0.02 && UV.x < 0.98 ? face_at(vec2((UV.x - 0.5) * 0.25, (1.0 - UV.y) * 0.25)) : vec4(0.0);
		// Keep painted eyes, catchlights, lashes, brows, and mouth razor crisp over the skin albedo.
		col = mix(col, face_px.rgb, face_px.a);
		feature_mask = face_px.a;
	}

	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float max_c = max(col.r, max(col.g, col.b));
	float min_c = min(col.r, min(col.g, col.b));

	// Broad skin detector covering pale, warm, tan, and deep brown skin tones while excluding eyes, lashes, and clothes.
	float warm_order = smoothstep(0.004, 0.036, col.r - col.g) * smoothstep(0.012, 0.065, col.g - col.b);
	float skin_luma = smoothstep(0.032, 0.085, luma) * (1.0 - smoothstep(0.84, 0.94, luma));
	skin_mask = surface_kind == 1
		? skin_luma * warm_order * (1.0 - feature_mask * 0.92)
		: (surface_kind == 0 ? 1.0 - smoothstep(0.02, 0.12, stuff) : 0.0);

	// Skin under a warm sun: less yellow and a touch deeper than its swatch, or it looks lit from inside.
	float bare = surface_kind == 1 ? 1.0 - feature_mask : skin_mask;
	col = mix(col, vec3(luma), 0.10 * bare) * mix(vec3(1.0), vec3(0.930, 0.850, 0.945), bare);
	if (surface_kind == 1 && obj_pos.z < 0.0) {
		// Drawn on every face, whoever painted it: the shade beside the nose, under the lower lip and under a fringe.
		vec2 f = obj_pos.xy;
		float nose = smoothstep(0.0, 0.0012, f.x + 0.0008) * (1.0 - smoothstep(0.0, 0.0012, f.x - 0.0085 * smoothstep(0.076, 0.056, f.y))) * smoothstep(0.0535, 0.0550, f.y) * smoothstep(0.078, 0.070, f.y);
		float lip = 1.0 - smoothstep(0.75, 1.0, length(vec2(f.x / 0.0085, (f.y - 0.0205) / 0.0019)));
		float tips = 0.1290 + 0.0045 * sin(f.x * 130.0 + 1.0) + 0.0030 * sin(f.x * 290.0);
		float shaded = fringe * smoothstep(tips - 0.0010, tips + 0.0010, f.y);
		col *= mix(vec3(1.0), vec3(0.880, 0.745, 0.735), clamp(nose * 0.75 + lip * 0.55 + shaded * 0.85, 0.0, 1.0) * bare);
	}

	// Clean anime curvature crevice darkening: crisp depth in folds, pockets, fingers, and hair parting.
	vec3 dnx = dFdx(NORMAL);
	vec3 dny = dFdy(NORMAL);
	float curv = clamp(dot(dnx, dnx) + dot(dny, dny), 0.0, 1.0);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float hemi = mix(0.80, 1.0, smoothstep(-0.75, 0.35, world_n.y));
	float curv_w = surface_kind == 1 ? 0.04 : (surface_kind == 2 ? 0.34 : 0.38);
	micro_ao = clamp(hemi * (1.0 - curv_w * smoothstep(0.018, 0.24, curv)), 0.52, 1.0);

	// Dyed cloth is never as pure as paint, and black cloth is not a hole: both leave room for folds to show.
	if (surface_kind == 0) {
		float cloth = 1.0 - skin_mask;
		float strong = smoothstep(0.35, 0.95, (max_c - min_c) / max(max_c, 0.001)) * smoothstep(-0.02, 0.10, col.r - col.b);
		col = mix(col, vec3(luma), 0.17 * cloth) * (1.0 - vec3(0.10, 0.20, 0.10) * strong * cloth); // orange cloth beside skin has to stay cloth
		col += vec3(0.0125, 0.0130, 0.0155) * cloth * (1.0 - smoothstep(0.0, 0.10, luma));
	}
	if (surface_kind == 0 && stuff > 0.3) {
		float px = max(length(dFdx(obj_pos)), length(dFdy(obj_pos)));
		// Folds: long flat shapes of shade with one clean edge, where the cloth gathers, and a lit ridge beside them.
		float near = 1.0 - smoothstep(0.006, 0.020, px);
		float soft = stuff < 0.5 ? 0.0 : (stuff < 0.7 ? 0.78 : (stuff < 0.85 ? 0.92 : 1.0)); // stockings, knits, denim, the rest
		if (near * soft > 0.01) {
			float n = noise3(vec3(gather.y * 31.0, obj_pos.x * 8.0 + 3.0 + side * 40.0, obj_pos.z * 8.0 + 7.0));
			float edge = max(fwidth(n), 0.012);
			float bar = mix(0.93, 0.565, clamp(gather.x, 0.0, 1.0) * soft);
			float shade = smoothstep(bar, bar + edge * 1.5, n);
			float core = smoothstep(bar + 0.13, bar + 0.13 + edge * 1.5, n);
			float ridge = smoothstep(bar - 0.10 - edge, bar - 0.10, n) * (1.0 - shade);
			float dim = 1.0 - smoothstep(0.02, 0.12, luma); // on dark cloth it is the ridges that show
			col *= mix(vec3(1.0), vec3(0.735, 0.745, 0.80), (shade * 0.80 + core * 0.35) * near * (1.0 - dim));
			col += (col * 0.10 * ridge * (1.0 - dim) + vec3(0.0085, 0.0090, 0.0112) * dim * (shade * 0.75 + core * 0.55)) * near;
		}
		// The weave, near enough to see it: twill lines on denim, ribs on knits, a plain weave on the rest.
		float close = 1.0 - smoothstep(0.0012, 0.0045, px);
		if (close > 0.01 && weave_strength > 0.01) {
			float around = atan(obj_pos.x, obj_pos.z) * 0.10;
			float slub = noise3(obj_pos * vec3(60.0, 22.0, 60.0)) - 0.5;
			float weave;
			if (stuff > 0.5 && stuff < 0.7) {
				weave = sin(around * 900.0) * 0.55;
			} else if (stuff > 0.7 && stuff < 0.85) {
				weave = sin((around + obj_pos.y * 0.8) * 1250.0) * 0.60 + slub * 1.2;
			} else if (stuff > 0.85 && stuff < 0.95) {
				weave = slub * 0.35;
			} else {
				weave = sin(around * 1100.0) * sin(obj_pos.y * 1100.0) * 0.5 + slub * 0.7;
			}
			col *= 1.0 + weave * 0.17 * weave_strength * close;
		}
	} else if (surface_kind == 2) {
		float px = max(length(dFdx(obj_pos)), length(dFdy(obj_pos)));
		float fade = 1.0 - smoothstep(0.005, 0.022, px);
		if (fade > 0.001) {
			float strand = (noise3(vec3(obj_pos.x * 52.0, obj_pos.y * 8.0, obj_pos.z * 52.0)) - 0.5) * fade;
			col *= 1.0 + strand * 0.06;
		}
		col = mix(col, vec3(luma), 0.22) + vec3(0.0060, 0.0062, 0.0080); // hair is never pure pigment, nor pure black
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
	// deeply pigment-tinted so dark hair gleams rich cobalt/chestnut instead of bleaching gray-white.
	if (surface_kind == 2 && open > 0.08 && hair_sheen > 0.01) {
		float angle = atan(obj_pos.x, obj_pos.z);
		// Organic anime sawtooth/strand-break modulation along the horizontal halo band.
		float jag = sin(angle * 9.0) * 0.006 + sin(angle * 21.0 + 1.2) * 0.003;
		// Tilt the band subtly toward the incoming view/light direction so it shifts alive as the camera moves.
		float band_y = 0.252 + jag - 0.016 * clamp(obj_norm.y, -0.5, 0.5);
		float dist = abs(obj_pos.y - band_y);
		// Strictly exclude the top crown pole (where normal points straight up) so no gray bald spot ever forms.
		float side_mask = smoothstep(0.86, 0.45, abs(obj_norm.y)) * smoothstep(-0.10, 0.24, ndl);
		float halo_sharp = (1.0 - smoothstep(0.008, 0.014, dist)) * side_mask;
		float halo_soft = (1.0 - smoothstep(0.014, 0.028, dist)) * side_mask * 0.32;
		// Pigment-rich anime sheen (deep navy -> luminous cobalt; chestnut -> warm caramel; blond/white -> soft cream).
		float hair_luma = dot(ALBEDO, vec3(0.299, 0.587, 0.114));
		vec3 tint = mix(ALBEDO * 2.8 + vec3(0.035, 0.045, 0.075), vec3(0.95, 0.92, 0.88), smoothstep(0.25, 0.85, hair_luma) * 0.45);
		SPECULAR_LIGHT += tint * (halo_sharp * 0.15 + halo_soft * 0.05) * hair_sheen * open * LIGHT_COLOR;
	}
}
