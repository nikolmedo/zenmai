shader_type spatial;
render_mode cull_back, specular_disabled;
// Painted world surfaces in light steps, each answering the light as what it is made of: `rough`, `metal` and the
// relief of its joints drive one highlight and one reflection for all of them. COLOR.a = material id, UV/UV2 = place on
// the face and its size in metres, so ink follows every edge without a second pass.
// CityMaterials compiles lighter variants: each NO_* symbol leaves out surfaces a mesh never uses.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
// Panorama of the street baked by tools/bake_street.gd; every pane reflects it.
uniform sampler2D street : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 ink : source_color = vec3(0.169, 0.141, 0.188);
uniform vec3 haze : source_color = vec3(0.706, 0.878, 0.949);
uniform float ink_width = 0.8;
uniform float ink_range = 60.0;
// Squares, water and lawns as x, z, width, depth: panes that face them keep the wide panorama.
uniform vec4 open_places[5];
varying vec3 world;
varying vec3 facing;
varying flat int kind;
varying flat float style; // one number for each wall, so neighbours are built from different modules
#ifndef NO_GLASS
varying float walled; // 1 where a pane faces a narrow street
#endif
varying float warmth; // share of sunlit bounce in the shade of this spot, painted in fragment()
varying float rough; // 0 polished, 1 chalk
varying vec3 glint; // what the surface reflects head on: 4% of white for stone, twice that for lacquer, its own colour for metal

const int PLASTER = 1;
const int BRICK = 2;
const int WOOD = 3;
const int ASPHALT = 4;
const int PAVE = 5;
const int STONE = 6;
const int GLASS = 7;
const int PLAIN = 8;
const int GRASS = 9;
const int PANEL = 10;
const int NEON = 11;
const int TOWER = 12;
const int SLAB = 13;
const int METAL = 14; // painted sheet: props and machines, drawn from the face itself so copies may move
const int CLAD = 15; // large facade plates

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float apart(vec2 p, vec4 place) {
	vec2 gap = max(place.xy - p, p - place.xy - place.zw);
	return max(gap.x, gap.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	kind = int(COLOR.a * 255.0 + 0.5);
	style = hash(UV2 * 7.0);
#ifndef NO_GLASS
	if (kind == GLASS && COLOR.r >= 0.5) {
		vec2 ahead = world.xz + facing.xz * 6.0;
		float away = min(min(apart(ahead, open_places[0]), apart(ahead, open_places[1])), min(apart(ahead, open_places[2]), apart(ahead, open_places[3])));
		away = min(away, apart(ahead, open_places[4]));
		walled = smoothstep(0.0, 4.0, away) * (1.0 - smoothstep(7.0, 8.5, world.y));
	}
#endif
}

// Coverage of a line of `width` metres at distance d from its centre.
float line(float d, float width, float px) {
	return (1.0 - smoothstep(width * 0.5, width * 0.5 + px, d)) * clamp(width / px, 0.0, 1.0);
}

// Height of a groove `width` metres to each side, at distance d from its middle. It widens and flattens before it
// gets thinner than a pixel, or its slopes would sparkle.
float groove(float d, float width, float px) {
	float wide = width + 2.5 * px;
	return (smoothstep(0.0, wide, d) - 1.0) * width / wide;
}

vec3 muted(vec3 c, float keep) {
	return mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.03, 1.0, 0.95), c, keep);
}

// Courses of w x h metres, every other row shifted. Returns joint distance and a tile hash.
vec2 bond(vec2 p, float w, float h) {
	vec2 q = p / vec2(w, h);
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 e = min(fract(q), 1.0 - fract(q)) * vec2(w, h);
	return vec2(min(e.x, e.y), hash(floor(q)));
}

// Upright grid of w x h metres. Returns joint distance and a tile hash.
vec2 grid(vec2 p, float w, float h) {
	vec2 q = p / vec2(w, h);
	vec2 e = min(fract(q), 1.0 - fract(q)) * vec2(w, h);
	return vec2(min(e.x, e.y), hash(floor(q)));
}

#ifndef NO_GLASS
// The houses across a narrow street: plain fronts, their windows and the sky over the roofs.
vec3 street_front(vec3 bounce, vec3 n, float px) {
	vec2 side = vec2(-n.z, n.x);
	float reach = 9.0 / max(dot(bounce, n), 0.3);
	vec2 q = vec2(dot(world.xz + bounce.xz * reach, side), world.y + bounce.y * reach);
	float house = hash(vec2(floor(q.x / 7.0), 5.0));
	float soft = 0.05 + px * 4.0;
	vec3 front = mix(vec3(0.34, 0.19, 0.13), vec3(0.47, 0.39, 0.30), step(0.4, house));
	front = mix(front, vec3(0.30, 0.34, 0.33), step(0.75, house));
	vec2 e = abs(fract(q / vec2(2.33, 3.05)) - vec2(0.5, 0.55)) * vec2(2.33, 3.05);
	vec2 hole = 1.0 - smoothstep(vec2(0.55, 0.62) - soft, vec2(0.55, 0.62) + soft, e);
	front *= 1.0 - 0.62 * hole.x * hole.y;
	front = mix(vec3(0.20, 0.19, 0.20), front, smoothstep(-soft, soft, q.y - 0.3));
	return mix(front, vec3(0.50, 0.75, 0.92), smoothstep(-soft, soft, q.y - 7.5 - 4.0 * house));
}

vec3 glass_colour(vec4 tag, vec2 at, vec2 size, vec3 eye, vec3 n, float px) {
	vec3 bounce = reflect(eye, n);
	vec2 room = at + vec2(dot(eye.xz, vec2(-n.z, n.x)), eye.y) * 0.55;
	// Moving panes bring their own number instead of one from their place.
	float cell = tag.r < 0.5 ? tag.g : hash(floor(world.xz * 0.31) + floor(world.y * 0.33));
	// A soft fall of light: a hard step at mid height read as a sea horizon.
	vec3 inside = mix(vec3(0.045, 0.080, 0.12), vec3(0.10, 0.17, 0.23), at.y / max(size.y, 0.01));
	inside += vec3(0.36, 0.24, 0.10) * step(length((room - size * vec2(0.5, 0.75)) * vec2(2.4, 2.8)), 0.5) * step(0.45, cell) * step(size.x, 2.5) * step(size.y, 2.2);
	// Ground-floor shopfronts catch a subtle warm/cyan interior glow.
	if (world.y < 3.6 && size.y > 1.8) {
		inside += mix(vec3(0.06, 0.14, 0.18), vec3(0.18, 0.14, 0.07), step(0.5, cell)) * smoothstep(0.0, 0.85, 1.0 - at.y / max(size.y, 0.01));
	}
	vec3 seen = vec3(0.0);
	if (walled < 1.0) {
		// The street across the road, sliding as the pane or the eye moves and bent a little by old glass.
		vec2 round_about = vec2(atan(bounce.x, -bounce.z) / TAU + 0.5, 0.5 - asin(clamp(bounce.y, -1.0, 1.0)) / PI);
		round_about += vec2(dot(world.xz, vec2(0.0031, 0.0043)), (6.0 - world.y) * 0.004);
		round_about += vec2(sin(at.y * 2.6 + cell * 6.0), sin(at.x * 1.9 + cell * 9.0)) * 0.0035;
		seen = textureLod(street, round_about, 1.0 + px * 26.0).rgb;
		float tone = max(dot(seen, vec3(0.3, 0.59, 0.11)), 0.001);
		float steps = floor(sqrt(tone) * 8.0 + 0.5) / 8.0;
		seen = mix(vec3(dot(seen, vec3(0.3, 0.59, 0.11))), seen, 0.65);
		seen *= mix(1.0, steps * steps / tone, 0.55);
		vec3 sky_refl = mix(vec3(0.32, 0.62, 0.86), vec3(0.68, 0.88, 0.98), smoothstep(-0.1, 0.55, bounce.y));
		seen = mix(seen, sky_refl, 0.34);
	}
	if (walled > 0.0) {
		seen = mix(seen, street_front(bounce, n, px), walled);
	}
	vec3 col = mix(inside, seen * vec3(0.90, 0.97, 1.04), 0.36 + 0.54 * pow(1.0 - abs(dot(eye, n)), 2.2));
	float slope = fract((at.x + at.y * 0.58) / 2.2 + cell);
	col += vec3(0.12, 0.16, 0.19) * (step(0.20, slope) - step(0.35, slope) + step(0.40, slope) - step(0.45, slope));
	// Ribbon windows carry their own frames.
	if (size.x > 2.5) {
		float n_bars = floor(size.x / 1.25);
		float w = size.x / n_bars;
		float bar = max(line(abs(fract(at.x / w + 0.5) - 0.5) * w, 0.09, px), line(abs(at.y - size.y * 0.7), 0.07, px));
		col = mix(col, vec3(0.075, 0.08, 0.09), bar);
	}
	return col;
}
#endif

void fragment() {
	vec3 col = COLOR.rgb;
	float dist = length(VERTEX);
	bool floor_like = abs(facing.y) > 0.7;
	vec2 p = floor_like ? world.xz : vec2(dot(world.xz, normalize(vec2(-facing.z, facing.x) + vec2(1e-5))), world.y);
	float px = max(length(dFdx(p)), length(dFdy(p))) + 1e-5;
	vec2 at = UV * UV2;
	float near = 1.0 - smoothstep(0.025, 0.09, px);
	vec3 glow = vec3(0.0);
	vec3 shine = vec3(0.0);
	warmth = 0.5;
	rough = 0.72;
	float metal = 0.0;
	float relief = 0.0; // metres out of the face

	if (kind == NEON) {
		glow = col * 1.55;
		col *= 0.25;
#ifndef NO_GLASS
	} else if (kind == GLASS) {
		col = glass_colour(COLOR, at, UV2, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), facing, px);
		rough = 0.10;
#endif
#ifndef NO_TOWER
	} else if (kind == TOWER) {
		float f = fract(at.y / 3.4);
		float w = px / 3.4;
		float band = smoothstep(0.34 - w, 0.34 + w, f) * (1.0 - smoothstep(0.84 - w, 0.84 + w, f));
		float bay = floor(at.x / 1.7);
		float tint = hash(vec2(bay, floor(at.y / 3.4)) + floor(world.xz * 0.02));
		vec3 pane = mix(vec3(0.10, 0.20, 0.28), vec3(0.24, 0.42, 0.52), step(0.6, tint));
		pane = mix(pane, muted(col, 0.5) * 0.6, line(abs(fract(at.x / 1.7) - 0.5) * 1.7, 0.16, px) * (1.0 - smoothstep(0.2, 0.7, px)));
		float glazed = band * step(1.0, at.x) * step(1.0, UV2.x - at.x);
		col = mix(muted(col, 0.6), pane, glazed);
		rough = mix(0.85, 0.22, glazed);
#endif
#ifndef NO_PAVE
	} else if (kind == PAVE) {
		// Small cool pavers, some fired warmer or darker, over broad worn areas in two flat tones.
		vec2 b = bond(p.yx, 0.42, 0.21);
		float worn = texture(grain, p * 0.021 + 0.6).r;
		col *= mix(vec3(0.92, 0.935, 0.965), vec3(1.03, 1.02, 1.0), smoothstep(0.485, 0.515, worn));
			warmth = smoothstep(0.38, 0.62, worn);
		col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.15 * near;
		col *= mix(vec3(1.0), vec3(1.0, 0.88, 0.80), step(0.86, b.y) * near);
		col *= mix(vec3(1.0), vec3(0.82, 0.86, 0.92), step(b.y, 0.09) * near);
		float seam = line(b.x, 0.014, px);
		col *= 1.0 - 0.40 * seam;
		// Feet polish the worn pools; each paver sits a hair off its neighbours.
		rough = mix(0.80, 0.56, warmth) + (b.y - 0.5) * 0.16 * near + seam * 0.2;
		relief = 0.0045 * groove(b.x, 0.022, px) * near;
#ifndef NO_GROUND
		if (UV2.x > 50.0) {
			// Guide strip for the blind: UV2 holds the metres from its axis (plus 100) and along it.
			float off = abs(UV2.x - 100.0);
			float strip = 1.0 - smoothstep(0.2, 0.2 + px, off);
			float step_along = abs(fract(UV2.y / 0.4) - 0.5) * 0.4;
			float bar = (1.0 - smoothstep(0.028, 0.028 + px, abs(fract(off / 0.1) - 0.5) * 0.1)) * (1.0 - smoothstep(0.16, 0.16 + px, step_along));
			vec3 yellow = vec3(0.47, 0.325, 0.105) * (0.93 + 0.14 * hash(vec2(floor(UV2.y / 0.4), 3.0)));
			yellow *= 1.0 + 0.26 * (bar - 0.4) * near;
			yellow *= 1.0 - 0.35 * line(0.2 - step_along, 0.014, px);
			col = mix(col, yellow, strip);
			rough = mix(rough, 0.55, strip);
			relief = mix(relief, 0.004 * bar * near, strip);
			col *= 1.0 - 0.45 * line(abs(off - 0.21), 0.022, px);
		}
#endif
#endif
#if !defined(NO_GROUND) && !defined(NO_SLAB)
	} else if (kind == SLAB) {
		vec2 b = bond(p, 0.9, 0.6);
		float worn = texture(grain, p * 0.017 + 0.2).r;
		float soft = 0.002 + px * 0.06;
		warmth = smoothstep(0.38, 0.62, worn);
		vec3 plate = col * (1.0 + (floor(b.y * 5.0) * 0.25 - 0.5) * 0.15);
		// Replaced slabs: some cool, some fired warmer.
		plate *= mix(vec3(1.0), vec3(0.82, 0.85, 0.90), step(0.93, b.y));
		plate *= mix(vec3(1.0), vec3(1.02, 0.93, 0.85), step(b.y, 0.08));
		// Old damp in flat pools with a darker rim, moss in the joints around them.
		float damp = 1.0 - smoothstep(0.435 - soft, 0.435 + soft, worn + (b.y - 0.5) * 0.05);
		plate *= mix(vec3(1.0), vec3(0.85, 0.87, 0.88), damp);
		float joint = line(b.x, mix(0.015, 0.032, damp), px);
		plate = mix(plate, plate * mix(vec3(0.58), vec3(0.53, 0.59, 0.46), damp), joint);
		rough = mix(mix(0.80, 0.60, warmth) + (b.y - 0.5) * 0.12, 0.40, damp) + joint * 0.25;
		relief = 0.005 * groove(b.x, 0.026, px) * near;
		if (UV2.y > 7.0) {
			// Squares: courses of small warm pavers frame the slabs every eight metres.
			vec2 lane = abs(fract(p / 8.0 + 0.5) - 0.5) * 8.0;
			float course = min(lane.x, lane.y);
			vec2 c = grid(p, 0.21, 0.21);
			vec3 paver = col * mix(vec3(0.80, 0.68, 0.60), vec3(0.66, 0.60, 0.58), step(0.55, c.y)) * (1.0 - 0.38 * line(c.x, 0.014, px));
			plate = mix(plate, paver, 1.0 - smoothstep(0.42, 0.42 + px, course));
			plate *= 1.0 - 0.45 * line(abs(course - 0.42), 0.02, px);
		}
		col = plate * mix(vec3(0.925, 0.94, 0.965), vec3(1.03, 1.02, 1.0), smoothstep(0.485, 0.515, worn));
#endif
#if !defined(NO_GROUND) && !defined(NO_ASPHALT)
	} else if (kind == ASPHALT) {
		// Brushed washes in two flat steps, long strokes over broad pools.
		float pool = texture(grain, p * 0.013 + 0.3).r;
		float soft = 0.012 + px * 0.05;
		col *= mix(vec3(0.93, 0.945, 0.985), vec3(1.035, 1.02, 0.99), smoothstep(0.5 - soft, 0.5 + soft, pool));
		warmth = 0.2 + 0.5 * smoothstep(0.38, 0.62, pool);
		// Stones of the mix, felt only close by; the smoother pools shine more.
		rough = mix(0.86, 0.66, warmth);
		if (near > 0.0) {
			relief = texture(grain, p * 1.9).r * 0.010 * near;
		}
		// UV2 holds the lane: metres from the axis (plus 200) and along it. Crossings carry none.
		if (UV2.x > 150.0 && dist < 90.0) {
			vec2 lane = vec2(UV2.x - 200.0, UV2.y);
			float far = 1.0 - smoothstep(45.0, 90.0, dist);
			float wheel = abs(abs(abs(lane.x) - 1.9) - 0.78);
			float worn = texture(grain, vec2(lane.x * 0.05, lane.y * 0.012)).r;
			col *= 1.0 - 0.16 * (1.0 - smoothstep(0.16, 0.44, wheel + (worn - 0.5) * 0.5)) * far;
			// Oil gathers between the wheels, dust along the kerb.
			col *= 1.0 - 0.09 * (1.0 - smoothstep(0.1, 0.35, abs(abs(lane.x) - 1.9) + (worn - 0.5) * 0.8)) * far;
			// Concrete gutter along the kerb, cast in lengths, with a slotted drain now and then.
			float gutter = smoothstep(3.66 - px, 3.66 + px, abs(lane.x));
			float cast = abs(fract(lane.y / 2.0) - 0.5) * 2.0;
			vec3 channel = vec3(0.27, 0.27, 0.265) * (1.0 - 0.35 * line(1.0 - cast, 0.025, px));
			vec2 mouth = vec2(abs(lane.x) - 3.60, (fract(lane.y / 17.0 + 0.3 * step(0.0, lane.x)) - 0.5) * 17.0);
			float drain = step(abs(mouth.x), 0.2) * step(abs(mouth.y), 0.42);
			channel = mix(channel, vec3(0.045, 0.047, 0.055) + vec3(0.13) * (smoothstep(0.022, 0.022 + px, abs(fract(mouth.y / 0.12) - 0.5) * 0.12) * near + 0.4 * (1.0 - near)), drain);
			col = mix(col, channel, max(gutter, drain));
			col *= 1.0 - 0.40 * line(abs(abs(lane.x) - 3.66), 0.025, px) * (1.0 - drain);
			// Trench repairs: a darker rectangle inside a tar seam.
			vec2 slot = vec2(floor((lane.x + 8.0) / 4.0), floor(lane.y / 9.0));
			float luck = hash(slot + 3.0);
			if (luck > 0.62) {
				vec2 half_size = vec2(0.55 + 0.9 * fract(luck * 17.0), 0.8 + 2.4 * fract(luck * 31.0));
				vec2 mid = (slot + vec2(0.5, 0.5)) * vec2(4.0, 9.0) - vec2(8.0, 0.0);
				vec2 gap = half_size - abs(lane - mid);
				float inside = min(gap.x, gap.y);
				float mended = smoothstep(-px, px, inside);
				col *= mix(1.0, luck > 0.8 ? 0.80 : 1.09, mended * far);
				col *= 1.0 - 0.30 * line(abs(inside), 0.05, px) * far;
			}
		}
		if (near > 0.0 && dist < 30.0 && hash(floor(p / 6.0)) > 0.70) {
			float vein = textureLod(grain, p * 0.05, max(0.0, log2(px * 12.8))).r;
			float crack = 1.0 - smoothstep(0.0, 0.005 + px * 0.06, abs(vein - 0.5));
			col *= 1.0 - 0.36 * crack * near;
		}
#endif
#ifndef NO_GRASS
	} else if (kind == GRASS) {
		// Three greens laid wet into wet: broad pools of sun and shade, smaller patches turned against them so
		// neither repeat shows, and short brush marks underfoot.
		float pool = texture(grain, p * 0.019 + 0.4).r;
		// Turned off the axes, so the marks never line up with the tiles.
		vec2 q = vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6);
		float patches = texture(grain, q * 0.067).r;
		float deep = smoothstep(0.40, 0.60, patches + (pool - 0.5) * 0.4);
		warmth = mix(smoothstep(0.38, 0.62, pool), 0.5, smoothstep(0.1, 0.5, px));
		col = muted(col, 0.72) * mix(vec3(0.80, 0.87, 0.88), vec3(0.95, 0.98, 0.90), deep);
		col *= mix(vec3(0.92, 0.98, 1.03), vec3(1.07, 1.03, 0.88), warmth);
#ifdef NO_GLASS
		// Mown bands, their edges as uneven as the hand that pushed the mower.
		float swath = abs(fract(p.x / 3.0 + (patches - 0.5) * 0.22) - 0.5) - 0.25;
		float soft = 0.012 + px * 0.5;
		col *= mix(vec3(1.0), mix(vec3(0.91, 0.94, 0.95), vec3(1.05, 1.04, 0.99), smoothstep(-soft, soft, swath)), 1.0 - smoothstep(0.25, 0.8, px));
#endif
		if (near > 0.0) {
			float dab = texture(grain, vec2(q.x, q.y * 0.36) * 0.9 + patches * 0.06).r;
			col *= 1.0 + 0.13 * (smoothstep(0.46, 0.56, dab) - 0.5) * near;
#ifdef NO_GLASS
			// Single strokes that taper to a tip, some darker and some lighter than the ground; the hills go without.
			vec2 s = vec2(q.x / 0.085 + patches * 6.0, q.y / 0.30);
			s.y += fract(floor(s.x) * 0.618);
			float luck = hash(floor(s));
			vec2 f = fract(s);
			float blade = 0.40 * (1.0 - f.y) - abs(f.x - 0.5 + (luck - 0.5) * 0.4 * f.y);
			float stroke = smoothstep(0.0, 0.05 + px * 8.0, blade) * near;
			col *= 1.0 + stroke * (0.17 * step(0.74, luck) - 0.19 * step(luck, 0.34));
#endif
		}
#endif
	} else if (kind == STONE) {
		col = muted(col, 0.12) * 0.90;
		rough = 0.78;
#ifndef NO_STONE
#ifndef NO_GROUND
		if (!floor_like && world.y < -0.06) {
			// Embankment: coursed blocks, moss that climbs in flat steps and a wet band over the water.
			vec2 b = bond(p, 1.0, 0.4);
			float g = texture(grain, p * vec2(0.11, 0.05)).r;
			col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.16 * near;
			col *= 1.0 - 0.36 * line(b.x, 0.024, px);
			col = mix(col, col * vec3(0.72, 0.80, 0.60), smoothstep(-px, px, -0.80 + (g - 0.5) * 1.5 - world.y));
			float wet = -1.24 + (g - 0.5) * 0.30;
			col = mix(col, col * vec3(0.46, 0.55, 0.54), smoothstep(-px, px, wet - world.y));
			col *= 1.0 - 0.40 * line(abs(world.y - wet), 0.03, px);
			rough = mix(0.80, 0.30, smoothstep(-px, px, wet - world.y));
			relief = 0.010 * groove(b.x, 0.034, px) * near;
		} else
#endif
		if (dist < 80.0 && (max(UV2.x, UV2.y) > 1.3 || UV2 == vec2(0.0))) {
			// Dressed blocks fitted to the face, or laid in level courses where the face carries no size.
			float calm = 1.0 - smoothstep(50.0, 80.0, dist);
			bool fitted = min(UV2.x, UV2.y) > 0.001;
			vec2 block = floor_like ? vec2(0.9, 0.85) : vec2(1.0, 0.4);
			if (fitted) {
				block = UV2 / max(vec2(1.0), floor(UV2 / block + 0.5));
			}
			if (fitted || !floor_like) {
				vec2 q = fitted ? at : p;
				// Faces of another size start their joints elsewhere, so a flight of steps has no seam down it.
				q.x += UV2.x > 2.5 && UV2.y < 0.7 ? style * block.x : 0.0;
				vec2 b = UV2.x > 1.3 || !fitted ? bond(q, block.x, block.y) : grid(q, block.x, block.y);
				float g = b.y;
				col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.11 * calm;
				col *= mix(vec3(0.95, 0.965, 0.985), vec3(1.03, 1.02, 0.995), smoothstep(0.40, 0.60, g));
				col *= 1.0 - 0.36 * line(b.x, 0.020, px) * calm;
				rough = 0.84 - 0.18 * g;
				relief = 0.007 * groove(b.x, 0.026, px) * near;
				if (fitted) {
					vec2 e2 = min(at, UV2 - at);
					// Edges rubbed pale, the foot kept darker by splashes.
					col *= 1.0 + 0.09 * (1.0 - smoothstep(0.02, 0.05 + 0.10 * g, min(e2.x, e2.y))) * calm;
					if (!floor_like && UV2.y > 0.7) {
						col *= mix(vec3(0.80, 0.82, 0.84), vec3(1.0), smoothstep(0.10, 0.42 + 0.3 * g, at.y));
					}
				}
			}
		}
#endif
#ifndef NO_WALLS
	} else if (kind == PLASTER || kind == BRICK || kind == PANEL) {
		col = muted(col, kind == BRICK ? 0.80 : 0.58) * 0.93;
		rough = kind == PANEL ? 0.70 : 0.88;
		// Warm from the pavement below, cool from the sky above.
		col *= mix(vec3(0.97, 0.935, 0.91), vec3(0.98, 1.0, 1.025), smoothstep(0.0, 9.0, world.y));
		// Whole walls know their foot and their top; gables and offcuts only take the module.
		bool whole = UV2.y > 2.8;
		float rise = whole ? at.y : 9.0;
		if (dist < 80.0) {
			float calm = 1.0 - smoothstep(50.0, 80.0, dist);
			float across = whole ? at.x - UV2.x * 0.5 : p.x;
			float level = world.y - 3.38;
			float wash = texture(grain, p * vec2(0.030, 0.041) + facing.x * 0.3).r;
			warmth = 0.25 + 0.5 * smoothstep(0.34, 0.66, wash);
			col *= mix(vec3(1.0), mix(vec3(0.970, 0.976, 0.988), vec3(1.012, 1.006, 0.996), smoothstep(0.38, 0.62, wash)), calm);
			bool rendered = kind == PLASTER && style > 0.42 && style < 0.76;
			if (rendered) {
				// Smooth render without joints: two broad washes, the darker one gathering low where the wall stays damp.
				float dry = smoothstep(0.33, 0.67, wash + 0.34 * (smoothstep(0.4, 4.6, rise) - 0.5));
				col *= mix(vec3(1.0), mix(vec3(0.86, 0.875, 0.89), vec3(1.04, 1.03, 1.005), dry), calm);
				if (near > 0.0) {
					relief = texture(grain, p * 0.9).r * 0.012 * near; // the strokes of the trowel
				}
			} else if (kind == PLASTER) {
				// Joints fitted to the wall: tiles or boards.
				float boards = step(0.76, style);
				float wide = whole ? UV2.x / max(1.0, floor(UV2.x / 0.95 + 0.5)) : 0.95;
				vec2 b = grid(vec2(whole ? at.x : p.x, level), boards > 0.5 ? 400.0 : wide, boards > 0.5 ? 0.3389 : 0.50833);
				col *= 1.0 + (floor(b.y * 5.0) * 0.25 - 0.5) * 0.085 * calm;
				col *= mix(vec3(1.0), vec3(0.90, 0.92, 0.96), step(0.93, b.y) * calm);
				col *= 1.0 - 0.36 * line(b.x, 0.02, px) * calm;
				// A thin lit lip under every joint gives the plates some thickness.
				col *= 1.0 + 0.09 * line(abs(b.x - 0.032), 0.02, px) * near;
				// Boards and tiles are painted or glazed, unlike render.
				rough = boards > 0.5 ? 0.62 : 0.50 + b.y * 0.12;
				relief = 0.006 * groove(b.x, 0.030, px) * near;
			} else if (kind == BRICK) {
				if (near > 0.0) {
					vec2 b = bond(p, 0.46, 0.155);
					col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.24 * near;
					col *= 1.0 - 0.34 * line(b.x, 0.018, px) * near;
					rough = 0.92 - 0.22 * b.y * near;
					relief = 0.007 * groove(b.x, 0.022, px) * near;
				}
			} else {
				// Cast panels: the joints are fine seams, not a drawn grid, and fade with the distance.
				vec2 b = grid(vec2(across, level), 1.6, 1.01667);
				col *= 1.0 + (b.y - 0.5) * 0.08;
				col *= 1.0 - 0.22 * line(b.x, 0.014, px) * calm;
				relief = 0.005 * groove(b.x, 0.020, px) * near;
			}
			// Age is a thin wash kept to where water goes: the foot, and under each floor line on some walls and every rendered one.
			if (whole) {
				if (rise < 2.2) {
					float tide = 0.62 + 0.35 * fract(style * 5.3) + (wash - 0.5) * 1.4;
					col *= mix(vec3(1.0), vec3(0.87, 0.885, 0.875), (1.0 - smoothstep(tide - 0.25, tide + 0.65 + px, rise)) * calm);
				}
				float hang = (1.0 - fract(level / 3.05)) * 3.05;
				if (level < 0.0) {
					hang = -level;
				}
				hang = min(hang, UV2.y - at.y);
				col *= 1.0 - 0.11 * (1.0 - smoothstep(0.05, 0.55 + px, hang)) * calm;
				if ((rendered || fract(style * 13.7) > 0.6) && hang < 1.1 && px < 0.12) {
					vec2 run = vec2(at.x / mix(0.16, 0.30, style), floor(level / 3.05) + style * 31.0);
					float soak = step(rendered ? 0.52 : 0.70, hash(vec2(floor(run.x / 5.0), run.y)));
					float reach = max(hash(vec2(floor(run.x), run.y)) - 0.25, 0.0) * 1.4 * soak + 0.001;
					float left = max(1.0 - hang / reach, 0.0);
					float tongue = 0.5 * sqrt(left) - abs(fract(run.x) - 0.5);
					col *= 1.0 - (rendered ? 0.16 : 0.08) * smoothstep(0.0, 0.35 + px * 6.0, tongue) * smoothstep(0.0, 0.5, left) * (1.0 - smoothstep(0.05, 0.12, px));
				}
			}
			if (rise < 0.72) {
				// Stone course at the foot: darker blocks under a pale lip.
				vec2 b = bond(vec2(at.x, rise), 0.62, 0.31);
				vec3 foot = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 0.4) * vec3(0.60, 0.61, 0.65);
				foot *= (1.0 + (b.y - 0.5) * 0.16 * near) * (1.0 - 0.38 * line(b.x, 0.02, px));
				foot *= mix(0.72, 1.0, smoothstep(0.0, 0.34, rise));
				float lip = smoothstep(0.62 - px, 0.62 + px, rise);
				col = mix(foot, col * 1.10, lip);
				col *= 1.0 - 0.5 * line(abs(rise - 0.62), 0.03, px);
				rough = 0.80;
				relief = 0.006 * groove(b.x, 0.026, px) * near * (1.0 - lip);
			}
		}
#endif
#ifndef NO_CLAD
	} else if (kind == CLAD) {
		// Lit by the sky above, dusty below; plates in two rows with rain marks under every joint.
		vec2 e2 = min(at, UV2 - at);
		float rise = at.y / max(UV2.y, 0.001);
		col *= mix(vec3(0.86, 0.88, 0.93), vec3(1.02, 1.01, 0.99), smoothstep(0.0, 0.85, rise));
		rough = 0.42;
		if (dist < 110.0 && UV2.x > 0.01) {
			float calm = 1.0 - smoothstep(60.0, 110.0, dist);
			float rows = max(1.0, floor(UV2.y / 1.7 + 0.5));
			float columns = max(1.0, floor(UV2.x / 2.6 + 0.5));
			vec2 q = at / UV2 * vec2(columns, rows);
			vec2 e = min(fract(q), 1.0 - fract(q)) * UV2 / vec2(columns, rows);
			float luck = hash(floor(q) + floor(world.xz * 0.37));
			col *= 1.0 + (floor(luck * 4.0) / 3.0 - 0.5) * 0.06 * calm;
			col *= 1.0 - 0.38 * line(min(e.x, e.y), 0.03, px) * calm;
			rough = 0.36 + 0.14 * luck;
			relief = 0.006 * groove(min(e.x, e.y), 0.034, px) * near;
			// Light catches the lower lip of each plate.
			col *= 1.0 + 0.10 * line(abs(fract(q.y) * UV2.y / rows - 0.07), 0.05, px) * calm;
			float hang = 1.0 - fract(q.y);
			float rain = texture(grain, vec2(at.x * 0.33 + luck * 3.0 + world.x * 0.07, at.y * 0.025)).r;
			col = mix(col, col * vec3(0.84, 0.86, 0.90), smoothstep(0.55, 0.59, rain) * (1.0 - smoothstep(0.25, 0.95, hang)) * calm);
			col *= mix(0.86, 1.0, smoothstep(0.0, 0.5, min(e2.y, 0.5)));
		}
#endif
#ifndef NO_METAL
	} else if (kind == METAL) {
		vec2 e2 = min(at, UV2 - at);
		float rise = at.y / max(UV2.y, 0.001);
		// Greys are bare steel and the rest is enamel over it.
		float high = max(col.r, max(col.g, col.b));
		metal = (1.0 - smoothstep(0.16, 0.34, 1.0 - min(col.r, min(col.g, col.b)) / max(high, 0.001))) * smoothstep(0.03, 0.10, high) * (1.0 - smoothstep(0.50, 0.70, high));
		rough = mix(0.34, 0.42, metal);
		col *= floor_like ? vec3(1.0) : mix(vec3(0.84, 0.86, 0.92), vec3(1.04, 1.03, 1.0), smoothstep(0.0, 1.0, rise));
		if (dist < 45.0 && min(UV2.x, UV2.y) > 0.24) {
			float calm = 1.0 - smoothstep(25.0, 45.0, dist);
			float rim = min(e2.x, e2.y);
			col *= 1.0 + 0.16 * (1.0 - smoothstep(0.018, 0.026 + px, rim)) * calm;
			if (min(UV2.x, UV2.y) > 0.42) {
				// Pressed panel line, one diagonal sheen and worn paint near the foot.
				col *= 1.0 - 0.30 * line(abs(rim - 0.075), 0.012, px) * step(0.07, rim) * calm;
				float slant = (at.x + at.y * 0.6) / (UV2.x + UV2.y * 0.6);
				float sheen = smoothstep(0.52 - px, 0.52 + px, slant) - smoothstep(0.66 - px, 0.66 + px, slant) + smoothstep(0.70 - px, 0.70 + px, slant) - smoothstep(0.73 - px, 0.73 + px, slant);
				col *= 1.0 + 0.055 * sheen * step(0.08, rim) * calm;
				// Rubbed paint: one or two broad patches near the foot, never a speckle.
				relief = 0.004 * groove(abs(rim - 0.075), 0.014, px) * near;
				float scuff = texture(grain, at * vec2(0.10, 0.05) + UV2 * 1.7).r;
				col = mix(col, col * vec3(0.84, 0.83, 0.84), smoothstep(0.60, 0.62, scuff + 0.16 * (1.0 - smoothstep(0.0, 0.35, rise))) * near * step(UV2.x, 4.0));
			}
		}
#endif
#ifndef NO_WOOD
	} else if (kind == WOOD) {
		vec2 c = UV2.x > UV2.y ? at : at.yx;
		float fibre = texture(grain, vec2(c.x * 0.22 + world.y, c.y * 2.6 + world.x * 0.3)).r;
		col = muted(col, 0.8) * (1.0 + (smoothstep(0.50, 0.52, fibre) - 0.5) * 0.08 * near);
		rough = 0.66 - fibre * 0.16;
		relief = fibre * 0.004 * near;
#endif
	}

	// Relief leans the face, so joints and stones catch the light on one side only. The ink keeps the true one.
	vec3 flat_normal = NORMAL;
	vec3 step_x = dFdx(VERTEX);
	vec3 step_y = dFdy(VERTEX);
	vec3 over_x = cross(step_y, NORMAL);
	vec3 over_y = cross(NORMAL, step_x);
	float area = dot(step_x, over_x);
	vec3 lean = sign(area) * (dFdx(relief) * over_x + dFdy(relief) * over_y);
	NORMAL = normalize(max(abs(area), 1e-9) * NORMAL - lean);
	rough = clamp(rough, 0.08, 1.0);
	glint = mix(vec3(mix(0.085, 0.04, smoothstep(0.35, 0.6, rough))), col, metal);
	// The street and the sky seen in every surface: faint head on, stronger along it, blurred by its roughness.
	// Glass paints its own.
	if (kind != GLASS && kind != NEON && kind != GRASS && dist < 42.0 && rough < 0.80) {
		float turned = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float slant = turned * turned;
		vec3 share = glint + (max(vec3(1.0 - rough), glint) - glint) * slant * slant * turned;
		vec3 bounce = reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
		vec2 round_about = vec2(atan(bounce.x, -bounce.z) / TAU + 0.5, 0.5 - asin(clamp(bounce.y, -1.0, 1.0)) / PI);
		vec3 seen = textureLod(street, round_about, 1.5 + rough * 5.5).rgb;
		share *= (1.0 - smoothstep(26.0, 42.0, dist)) * (1.0 - smoothstep(0.72, 0.80, rough));
		col = col * (1.0 - 0.45 * metal) * (vec3(1.0) - share);
		shine = seen * share;
	} else {
		col *= 1.0 - 0.25 * metal;
	}

	// Weight: whatever stands on the street darkens at its foot.
	if (!floor_like && world.y > 0.0 && world.y < 0.5 && kind != NEON) {
		vec3 foot = mix(vec3(0.70, 0.72, 0.79), vec3(1.0), smoothstep(0.03, 0.42, world.y));
		col *= foot;
		shine *= foot;
	}
	// Faces that look down keep the cool of the street.
	if (kind != NEON && kind != GLASS) {
		vec3 under = mix(vec3(1.0), vec3(0.80, 0.83, 0.90), smoothstep(0.2, 1.0, -facing.y));
		col *= under;
		shine *= under;
	}

	// Ink: one line from each face of a shared edge; thin parts fade before clogging.
	vec2 pa = vec2(length(vec2(dFdx(at.x), dFdy(at.x))), length(vec2(dFdx(at.y), dFdy(at.y)))) + 1e-5;
	float side = clamp(dot(flat_normal, VIEW), 0.0, 1.0);
	float bend = fwidth(side) + 1e-4;
	if (dist < ink_range && (kind < ASPHALT || kind == STONE || kind == GLASS || kind == PANEL || kind == METAL || kind == CLAD)) {
		vec2 away = min(UV, 1.0 - UV) * UV2 / pa;
		// The brush presses harder on what stands close.
		float w = ink_width + 1.4 * (1.0 - smoothstep(4.0, 22.0, dist));
		vec2 room = smoothstep(vec2(3.0), vec2(9.0), UV2 / pa);
		vec2 stroke = (1.0 - smoothstep(vec2(w - 0.6), vec2(w + 0.5), away)) * room;
		float mark = max(stroke.x, stroke.y);
		if (UV2.x < 0.001) {
			mark = max(mark, 1.0 - smoothstep(w - 0.1, w + 0.9, side / bend));
			// Poles have few sides, so their outline starts before the normal turns fully away.
			mark = max(mark, (1.0 - smoothstep(0.36, 0.43, side)) * step(0.005, bend));
		}
		mark *= 1.0 - smoothstep(ink_range * 0.2, ink_range, dist);
		col = mix(col, mix(col * 0.25, ink, 0.6), mark * 0.85);
		shine *= 1.0 - mark * 0.85;
	}
	// Air: distant faces drift to sky blue.
	// The air is thicker near the ground, so far streets melt before their roofs.
	float air = (1.0 - exp(-max(dist - 34.0, 0.0) * mix(0.0044, 0.0030, smoothstep(2.0, 45.0, world.y)))) * 0.86;
	ALBEDO = col * (1.0 - air);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = (glow + shine) * (1.0 - air) + haze * air + (kind == GLASS ? col * 0.18 * (1.0 - air) : vec3(0.0));
}

void light() {
	float turn = dot(NORMAL, LIGHT);
	float open = smoothstep(0.26, 0.72, ATTENUATION);
	float w = max(fwidth(turn), 0.002);
	float lit = smoothstep(0.04 - w, 0.04 + w, turn) * open;
	float mid = smoothstep(-0.40 - w, -0.40 + w, turn);
	vec3 cool_shadow = vec3(0.86, 0.92, 1.06) * (0.02 + 0.03 * mid);
	// Shade takes the sky from above and sunlit pavement from below, strongest where the paint is warm.
	float low = (1.0 - smoothstep(0.3, 7.0, world.y)) * (1.0 - abs(facing.y));
	cool_shadow += vec3(0.044, 0.028, 0.010) * low * (0.6 + 0.8 * warmth);
	cool_shadow += mix(vec3(0.007, 0.014, 0.027), vec3(0.042, 0.030, 0.015), warmth) * max(facing.y, 0.0);
	// Sunlight creeps under the edge of every cast shadow.
	cool_shadow += vec3(0.050, 0.022, 0.0) * min(ATTENUATION * 4.0, 1.0) * step(0.0, turn);
	// The sun falls thinner on whatever turns away from it.
	DIFFUSE_LIGHT += (lit * (0.265 + 0.155 * turn) + cool_shadow * (1.0 - lit)) * LIGHT_COLOR;
	// One highlight for every material: tight and bright on glass and enamel, wide and faint on stone, tinted on metal.
	if (lit > 0.0 && kind != NEON && rough < 0.95) {
		vec3 between = normalize(LIGHT + VIEW);
		float tight = rough * rough * rough * rough;
		float peak = clamp(dot(NORMAL, between), 0.0, 1.0);
		float spread = peak * peak * (tight - 1.0) + 1.0001;
		float reach = max(dot(LIGHT, between), 0.32);
		float hit = tight / (spread * spread * reach * reach * (rough * 4.0 + 2.0));
		// Rolled off instead of clipped, so the sun on glass is a glint and not a hole.
		SPECULAR_LIGHT += glint * (hit / (1.0 + hit * 0.06)) * 0.32 * lit * LIGHT_COLOR;
	}
}
