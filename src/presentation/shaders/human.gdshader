shader_type spatial;
render_mode cull_back;
// People, lit as the robots are: light that turns round a form, the sky and the pavement in the shade, and a highlight as
// wide as each thing is rough. What a thing is made of comes in the alpha of its color (MeshKit.SKIN and those after
// it); the folds of its cloth are sculpted in a texture (tools/bake_cloth.gd) and bend the light, they are not painted.
// Faces keep their drawn features, and hair its band of light.

// 0 = cloth + mixed skin limbs, 1 = head / face (warm peach cel skin + UV face map), 2 = hair (angel-ring halo)
uniform int surface_kind = 0;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.26;
uniform float weave_strength : hint_range(0.0, 1.0) = 0.18;
uniform float hair_sheen : hint_range(0.0, 1.0) = 0.72;
uniform bool has_face_tex = false;
// Eyes painted larger than they should be seen, as a ratio of width and height; how far over the middle of an eye its
// lid closes, where low brows must not go down with it; whether the mouth is painted open; whether hair falls over the
// forehead and shades it.
uniform vec2 eye_fit = vec2(1.0);
uniform float lid_top = 0.0335;
uniform bool open_mouth = false;
uniform float fringe : hint_range(0.0, 1.0) = 0.0;
// What this face is doing: x how far the lids are down, y whether that is a smile (1) or a blink (0), z the mouth
// moving, w the brows, up or down. See HumanModel._feel().
#ifdef MOVING_FACE // the engine has room for some 4000 meshes with a value of their own, and a full town has more
instance uniform vec4 mood = vec4(0.0);
#else
const vec4 mood = vec4(0.0);
#endif
#ifdef ARM
#include "res://src/presentation/shaders/shoulder.gdshaderinc"
#endif
uniform sampler2D face_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D folds : filter_linear_mipmap_anisotropic, repeat_enable;
// What the bones and the flesh of half a face do to its light: slope across and up, height, blood. See Toon._relief().
uniform sampler2D relief_map : repeat_disable, filter_linear;
const float STEEP = 64.0; // as in tools/bake_cloth.gd
const vec2 TILE = vec2(0.36, 0.36); // meters of cloth in a tile of folds, along and across them

varying vec3 obj_pos;
varying vec3 obj_norm;
varying float micro_ao;
varying float skin_mask;
varying float feature_mask;
varying float rough;
varying float shine; // what it gives back head on
varying float fuzz; // the light that short fibers catch at the edge
// How strongly the cloth gathers here, and the measure across its folds: they run where this does not change.
varying vec2 gather;
varying flat float side; // of the body: folds are not mirrored from one leg to the other
varying flat float hangs; // a skirt, an apron: its folds run down

const float COAT_FALLS = -0.04; // height on the trunk under which a long coat hangs

// Where each piece of clothing gathers, by the cut written in UV.x (HumanParts.Cut), measured on its own joint with
// +X away from the body. x: how much, y: meters across the folds.
vec2 gathers_on(int cut, vec3 p) {
	float ax = abs(p.x);
	if (cut == 0) { // trunk: pulled out of the armpits, slack over the waist, caught at the hem
		vec2 pit = vec2(ax - 0.112, p.y - 0.235) / vec2(0.055, 0.085);
		float much = 0.26 + 0.62 * exp(-dot(pit, pit)) + 0.50 * exp(-pow((p.y - 0.055) / 0.052, 2.0)) + 0.35 * exp(-pow((p.y + 0.045) / 0.028, 2.0));
		much *= 1.0 - smoothstep(0.315, 0.385, p.y);
		float out_ = sqrt(ax * ax + 0.0036) - 0.06; // round over the breastbone: two sides that met there would draw a V
		return vec2(much, p.y - out_ * mix(0.25, 1.15, smoothstep(0.08, 0.24, p.y)) + p.x * 0.42);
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
	if (cut == 7) { // a skirt has its pleats
		return vec2(0.0);
	}
	// What hangs from the hips falls in long folds that open downward: their measure goes round, see fragment().
	return vec2(0.42 * smoothstep(0.02, -0.12, p.y), 0.0);
}

// A whole limb is measured on its upper joint, and changes from the way of one half to that of the other about the lower.
vec2 gathers(int cut, vec3 p) {
	if (cut < 8) {
		return gathers_on(cut, p);
	}
	if (cut == 10) { // a long coat: a trunk above, and under the hips it falls. It is smooth where one changes into the other
		vec2 trunk = gathers_on(0, p);
		return p.y > COAT_FALLS ? vec2(trunk.x * smoothstep(COAT_FALLS, 0.02, p.y), trunk.y) : vec2(0.60 * smoothstep(COAT_FALLS, -0.17, p.y), 0.0);
	}
	float joint = cut == 8 ? -0.215 : -0.36;
	vec2 up = gathers_on(cut == 8 ? 2 : 4, p);
	vec2 low = gathers_on(cut == 8 ? 3 : 5, p - vec3(0.0, joint, 0.0)) + vec2(0.0, joint);
	return mix(up, low, smoothstep(0.045, -0.045, p.y - joint));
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

const float TALL = 1.18; // HumanFace.TALL: a face is seen that much higher than it is painted
// The painted face at a point of the picture in meters, with the lids, the brows and the mouth where `mood` has them.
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
		from.y -= mood.w * 0.0065 * sin(clamp((e.y - lid_top) / (forehead - lid_top), 0.0, 1.0) * PI);
		if (mood.x > 0.0 && e.y < lid_top) { // the upper lid comes down to the lower one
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
	if (mood.z > 0.01 && abs(m.x) < 0.044 && m.y > -0.030 && m.y < 0.012) {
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
	return cut == 1 ? 0.045 : (cut == 4 || cut == 9 ? 0.045 * smoothstep(-0.17, -0.09, y) : 0.0);
}

void vertex() {
#ifdef ARM
	sew(CUSTOM1, CUSTOM2.xyz, VERTEX, NORMAL);
#endif
	bool bends = surface_kind == 0 && UV.x > 7.5 && abs(abs(UV.y) - 1.0) < 0.01;
	obj_pos = bends ? CUSTOM0.xyz : VERTEX; // cloth is measured on the limb as it was before it bent
	obj_norm = bends ? vec3(0.0, CUSTOM0.w, sqrt(max(1.0 - CUSTOM0.w * CUSTOM0.w, 0.0))) : normalize(NORMAL);
	side = UV.y;
	hangs = surface_kind == 0 && ((UV.x > 5.5 && UV.x < 7.5) || (UV.x > 9.5 && CUSTOM0.y < COAT_FALLS)) ? 1.0 : 0.0;
	vec4 spot = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * spot;
	if (surface_kind == 0) {
		float back = PROJECTION_MATRIX[3][3] < 0.5 ? yields(UV, obj_pos.y) : 0.0; // not in the shadow it casts
		vec4 deep = PROJECTION_MATRIX * vec4(spot.xyz + normalize(spot.xyz) * back, 1.0);
		POSITION.z = back > 0.0 ? deep.z / deep.w * POSITION.w : POSITION.z;
		gather = abs(abs(UV.y) - 1.0) < 0.01 ? gathers(int(UV.x + 0.5), vec3(obj_pos.x * (UV.y < 0.0 ? -1.0 : 1.0), obj_pos.yz)) : vec2(0.0); // a kite and a pigeon have no sleeves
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
	col = mix(col, vec3(luma), mix(0.26, 0.10, smoothstep(0.12, 0.50, luma)) * bare) * mix(vec3(1.0), vec3(0.930, 0.850, 0.945), bare);
	if (surface_kind == 1 && obj_pos.z < 0.0) {
		// Drawn on every face, whoever painted it: the shade beside the nose, under the lower lip and under a fringe.
		vec2 f = vec2(obj_pos.x, obj_pos.y / TALL);
		float nose = smoothstep(0.0, 0.0012, f.x + 0.0008) * (1.0 - smoothstep(0.0, 0.0012, f.x - 0.0085 * smoothstep(0.076, 0.056, f.y))) * smoothstep(0.0535, 0.0550, f.y) * smoothstep(0.078, 0.070, f.y);
		float lip = 1.0 - smoothstep(0.75, 1.0, length(vec2(f.x / 0.0085, (f.y - 0.0205) / 0.0019)));
		float tips = 0.1290 + 0.0045 * sin(f.x * 130.0 + 1.0) + 0.0030 * sin(f.x * 290.0);
		float shaded = fringe * smoothstep(tips - 0.0010, tips + 0.0010, f.y);
		vec4 form = textureLod(relief_map, vec2(abs(f.x) / 0.10, f.y / 0.17), 0.0);
		form.x *= f.x < 0.0 ? -1.0 : 1.0;
		float ahead = smoothstep(-0.015, -0.050, obj_pos.z);
		vec3 slope = (VIEW_MATRIX * MODEL_MATRIX * vec4(form.xy * ahead, 0.0, 0.0)).xyz / length(MODEL_MATRIX[0].xyz);
		NORMAL = normalize(NORMAL - (slope - NORMAL * dot(slope, NORMAL)));
		float hollow = clamp(-form.z * 105.0, 0.0, 0.45) * ahead; // less light reaches the hollows
		col *= mix(vec3(1.0), vec3(0.880, 0.745, 0.735), clamp(nose * 0.45 + lip * 0.45 + shaded * 0.85 + hollow, 0.0, 1.0) * bare);
		// Blood shows on the cheeks and at the tip of the nose.
		col *= mix(vec3(1.0), vec3(1.02, 0.80, 0.78), 0.6 * form.a * ahead * bare);
	}

	float px = max(length(dFdx(obj_pos)), length(dFdy(obj_pos)));
	float cloth = surface_kind == 0 ? 1.0 - skin_mask : 0.0;
	float valley = 0.0;
	if (cloth > 0.5) {
		// Dyed cloth is never as pure as paint, and black cloth is not a hole.
		float strong = smoothstep(0.35, 0.95, (max_c - min_c) / max(max_c, 0.001)) * smoothstep(-0.02, 0.10, col.r - col.b);
		col = mix(col, vec3(luma), 0.12) * (1.0 - vec3(0.08, 0.16, 0.08) * strong); // orange cloth beside skin has to stay cloth
		col += vec3(0.0105, 0.0110, 0.0135) * (1.0 - smoothstep(0.0, 0.10, luma));
	}
	rough = 0.52;
	shine = 0.030;
	fuzz = 0.0;
	if (surface_kind == 0 && stuff > 0.1) {
		float slack = 1.0; // how deep it folds
		if (stuff < 0.3) { // leather, rubber, buckles
			rough = 0.36;
			shine = 0.055;
			slack = 0.0;
		} else if (stuff < 0.5) { // stockings
			rough = 0.50;
			shine = 0.040;
			fuzz = 0.5;
			slack = 0.0;
		} else if (stuff < 0.65) { // knits
			rough = 0.92;
			shine = 0.020;
			fuzz = 1.0;
			slack = 0.95;
		} else if (stuff < 0.75) { // thin leather
			rough = 0.50;
			shine = 0.048;
			slack = 0.75;
		} else if (stuff < 0.85) { // denim
			rough = 0.80;
			shine = 0.028;
			fuzz = 0.35;
			slack = 0.80;
		} else if (stuff < 0.95) { // nylon
			rough = 0.60;
			shine = 0.036;
			slack = 1.05;
		} else { // cotton
			rough = 0.84;
			shine = 0.026;
			fuzz = 0.45;
		}
		float near = 1.0 - smoothstep(0.008, 0.026, px);
		float deep = slack * near * smoothstep(0.18, 1.05, gather.x); // smooth where nothing pulls
		deep *= 1.0 - smoothstep(0.35, 0.75, abs(normalize(obj_norm).y)); // and on the round end of a limb, where the picture runs into a point
		if (deep > 0.01) {
			// Around the body the measure jumps once, behind: of two that jump at different places, the one that runs even here.
			float turn = atan(obj_pos.x, -obj_pos.z) / TAU;
			float other = fract(turn);
			turn = fwidth(turn) <= fwidth(other) + 0.0001 ? turn : other;
			vec2 at = hangs > 0.5 ? vec2(obj_pos.y / TILE.x, turn * 3.0) : vec2(turn * 2.0 + side * 0.37, gather.y / TILE.y + side * 0.21);
			vec3 fold = texture(folds, at).rgb;
			vec2 climb = (fold.rg * 2.0 - 1.0) * STEEP * 0.0056 * deep;
			// The slope of the cloth turned into a bent normal, whatever way the measures run over it.
			vec3 px_x = dFdx(VERTEX);
			vec3 px_y = dFdy(VERTEX);
			vec3 r1 = cross(px_y, NORMAL);
			vec3 r2 = cross(NORMAL, px_x);
			float area = dot(px_x, r1);
			vec3 slope = sign(area) * (dot(climb, dFdx(at)) * r1 + dot(climb, dFdy(at)) * r2);
			NORMAL = normalize(abs(area) * NORMAL - slope);
			valley = (1.0 - smoothstep(0.05, 0.55, fold.b)) * deep;
		}
		// The weave, near enough to see it: twill lines on denim, ribs on knits, a plain weave on the rest.
		float close = 1.0 - smoothstep(0.0012, 0.0045, px);
		if (close > 0.01 && weave_strength > 0.01 && stuff > 0.5) {
			float around = atan(obj_pos.x, obj_pos.z) * 0.10;
			float slub = noise3(obj_pos * vec3(60.0, 22.0, 60.0)) - 0.5;
			float weave;
			if (stuff < 0.65) {
				weave = sin(around * 900.0) * 0.55;
			} else if (stuff < 0.75) {
				weave = slub * 0.8;
			} else if (stuff < 0.85) {
				weave = sin((around + obj_pos.y * 0.8) * 1250.0) * 0.60 + slub * 1.2;
			} else if (stuff < 0.95) {
				weave = slub * 0.35;
			} else {
				weave = sin(around * 1100.0) * sin(obj_pos.y * 1100.0) * 0.5 + slub * 0.7;
			}
			col *= 1.0 + weave * 0.17 * weave_strength * close;
		}
	} else if (surface_kind == 2) {
		float fade = 1.0 - smoothstep(0.005, 0.022, px);
		if (fade > 0.001) {
			float strand = (noise3(vec3(obj_pos.x * 62.0, obj_pos.y * 8.0, obj_pos.z * 62.0)) - 0.5) * fade;
			col *= 1.0 + strand * 0.22;
		}
		float brown = smoothstep(0.0, 0.08, col.r - col.b) * (1.0 - smoothstep(0.10, 0.30, luma)); // which the sun would turn to orange
		col = mix(col, vec3(luma), 0.12 + 0.24 * brown) * (1.0 - 0.18 * brown) + vec3(0.0060, 0.0062, 0.0080); // hair is never pure pigment, nor pure black
		rough = 0.42;
		shine = 0.050;
	}

	// Less light where the form closes on itself, on what looks down, and between folds.
	vec3 dnx = dFdx(NORMAL);
	vec3 dny = dFdy(NORMAL);
	float curv = clamp(dot(dnx, dnx) + dot(dny, dny), 0.0, 1.0);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float hemi = mix(0.78, 1.0, smoothstep(-0.80, 0.35, world_n.y));
	float curv_w = surface_kind == 1 ? 0.04 : (surface_kind == 2 ? 0.30 : 0.20);
	micro_ao = clamp(hemi * (1.0 - curv_w * smoothstep(0.018, 0.24, curv)) * (1.0 - 0.20 * valley), 0.45, 1.0);
	float ao_amt = surface_kind == 1 ? 0.20 * (1.0 - feature_mask) : 0.70;
	col *= mix(vec3(1.0), mix(vec3(0.72, 0.74, 0.84), vec3(1.0), micro_ao), ao_amt);

	// What polished things show of the street around them.
	vec3 seen = vec3(0.0);
	if (cloth > 0.5 && rough < 0.6) {
		float turned = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float t2 = turned * turned;
		vec3 to = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		vec3 around = mix(vec3(0.34, 0.29, 0.25), vec3(0.78, 0.89, 0.97), smoothstep(-0.34, 0.26, to.y));
		around = mix(around, vec3(0.20, 0.42, 0.80), smoothstep(0.05, 0.86, to.y) * 0.8);
		seen = around * (shine * 0.45 + (0.20 - 0.24 * rough) * t2 * t2) * micro_ao;
	}

	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = seen;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = 1.0 - ndv;
	float open = smoothstep(0.06, 0.90, ATTENUATION);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float face = surface_kind == 1 ? 1.0 : 0.0;
	float skin = max(skin_mask, face * (1.0 - feature_mask));

	// Light turns round the form, with the edge of its shade a little firmer than in life. Skin lets some of it through.
	float wrap = mix(0.10, 0.24, skin);
	float turned = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	float lit = mix(turned, smoothstep(0.06, 0.62, turned), mix(0.46, 0.62, skin)) * open;
	float direct = lit * (0.285 + 0.15 * max(ndl, 0.0)) * mix(0.70, 1.0, micro_ao);

	vec3 upper = mix(vec3(0.72, 0.82, 0.94), vec3(0.42, 0.62, 0.94), smoothstep(0.0, 0.85, max(world_n.y, 0.0)));
	vec3 around = mix(vec3(0.46, 0.35, 0.28), upper, smoothstep(-0.5, 0.4, world_n.y));
	vec3 fill = around * (0.088 + 0.042 * smoothstep(-0.6, 0.4, ndl)) * micro_ao;
	fill = mix(fill, vec3(0.158, 0.124, 0.124) * mix(0.82, 1.0, micro_ao), skin * 0.85);
	fill *= surface_kind == 2 ? 1.35 : 1.0; // hair scatters what falls between its strands
	vec3 body = vec3(direct) + fill * (1.0 - lit * 0.84);
	// The red under the skin, where light gives out.
	body += vec3(0.060, 0.018, 0.012) * exp(-pow((ndl - 0.02) / 0.22, 2.0)) * open * skin;
	// Painted eyes stay clear in the shade of a face.
	body = mix(body, vec3(mix(0.24, 0.335, lit)), feature_mask * 0.88);

	float edge = pow(fresnel, 3.0) * smoothstep(-0.16, 0.38, ndl) * mix(0.22, 1.0, open) * (1.0 - feature_mask);
	body += mix(vec3(0.95, 0.97, 1.0), vec3(1.0, 0.88, 0.78), skin) * edge * rim_strength;
	body += vec3(0.10) * fuzz * pow(fresnel, 2.2) * mix(0.35, 1.0, lit);
	DIFFUSE_LIGHT += body * LIGHT_COLOR;

	vec3 between = normalize(LIGHT + VIEW);
	if (lit < 0.01 || feature_mask > 0.5) {
		// Nothing to shine, and painted eyes have their own.
	} else if (surface_kind == 2) {
		// Hair shines in a band across its strands, which hang from the crown.
		vec3 down = (VIEW_MATRIX * vec4(0.0, -1.0, 0.0, 0.0)).xyz;
		vec3 strand = normalize(down - NORMAL * dot(down, NORMAL) + vec3(0.0001));
		float shift = (noise3(vec3(obj_pos.x * 70.0, obj_pos.y * 5.0, obj_pos.z * 70.0)) - 0.5) * 0.22;
		float along = dot(normalize(strand + NORMAL * (shift - 0.06)), between);
		float across = sqrt(max(1.0 - along * along, 0.0));
		float hue = dot(ALBEDO, vec3(0.299, 0.587, 0.114));
		vec3 tint = mix(ALBEDO * 2.6 + vec3(0.060, 0.070, 0.100), vec3(1.0, 0.95, 0.88), smoothstep(0.25, 0.85, hue) * 0.4);
		SPECULAR_LIGHT += tint * (pow(across, 90.0) * 0.30 + pow(across, 14.0) * 0.07) * hair_sheen * lit * LIGHT_COLOR;
	} else {
		float ndh = clamp(dot(NORMAL, between), 0.0, 1.0);
		float a2 = rough * rough * rough * rough;
		float denom = ndh * ndh * (a2 - 1.0) + 1.0001;
		float reach = max(dot(LIGHT, between), 0.30);
		float peak = a2 / (denom * denom * reach * reach * (rough * 4.0 + 2.0));
		SPECULAR_LIGHT += vec3(shine * peak / (1.0 + peak * 0.22) * 0.50) * lit * micro_ao * LIGHT_COLOR;
	}
}
