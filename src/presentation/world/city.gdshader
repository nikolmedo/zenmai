shader_type spatial;
render_mode cull_back, specular_disabled;
// Engine 2.0 World Surface Shader:
// Rich procedural multi-channel noise, micro-bump relief, multi-scale ambient occlusion,
// smooth soft-shadow penumbras with warm scatter, HDRI sky & ground bounce IBL, and Mie aerial perspective.
// COLOR.a = material id, UV/UV2 = place on the face and its size in meters.
// CityMaterials compiles lighter variants: each NO_* symbol leaves out surfaces a mesh never uses.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
// Panorama of the street baked by tools/bake_street.gd; every pane reflects it.
uniform sampler2D street : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.4155, 0.6691, 0.6161);
uniform vec3 ink : source_color = vec3(0.145, 0.120, 0.168);
uniform vec3 haze : source_color = vec3(0.588, 0.800, 0.894);
uniform float ink_width = 0.0;
uniform float ink_range = 0.0;
// Squares, water and lawns as x, z, width, depth: panes that face them keep the wide panorama.
uniform vec4 open_places[5];
varying vec3 world;
varying vec3 facing;
varying flat int kind;
varying flat float style; // one number for each wall, so neighbors are built from different modules
#ifndef NO_GLASS
varying float walled; // 1 where a pane faces a narrow street
#endif
varying float warmth; // share of sunlit bounce in the shade of this spot, painted in fragment()
varying float rough; // 0 polished, 1 chalk
varying float occ; // multi-scale surface + contact ambient occlusion (0..1)
varying vec3 glint; // what the surface reflects head on: 4% of white for stone, twice that for lacquer, its own color for metal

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
const int BARK = 16; // tree trunks & boughs: seamless procedural organic bark

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float apart(vec2 p, vec4 place) {
	vec2 gap = max(place.xy - p, p - place.xy - place.zw);
	return max(gap.x, gap.y);
}

// Fast analytical HDRI sky dome matching sky.gdshader for crisp IBL reflections and ambient shading.
vec3 hdri_sky(vec3 dir, float r) {
	float up = max(dir.y, 0.0);
	vec3 sdir = normalize(sun_dir);
	float sdot = max(dot(dir, sdir), 0.0);
	vec3 zenith = vec3(0.07, 0.26, 0.68);
	vec3 mid = vec3(0.24, 0.56, 0.88);
	vec3 hor = vec3(0.62, 0.81, 0.92);
	vec3 ground = vec3(0.24, 0.25, 0.27);
	vec3 sky = mix(hor, mid, smoothstep(0.0, 0.24 + r * 0.25, up));
	sky = mix(sky, zenith, smoothstep(0.16, 0.85, up));
	// Sunward Mie glow in reflections; sharpens as roughness decreases.
	float glow_pow = mix(36.0, 4.0, r);
	sky += vec3(0.75, 0.58, 0.32) * pow(sdot, glow_pow) * (1.0 - r * 0.72);
	sky += vec3(0.20, 0.15, 0.08) * pow(sdot, 4.0) * (1.0 - up * 0.4);
	return mix(ground, sky, smoothstep(-0.18 - r * 0.25, 0.06 + r * 0.15, dir.y));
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

// Coverage of a line of `width` meters at distance d from its center.
float line(float d, float width, float px) {
	return (1.0 - smoothstep(width * 0.5, width * 0.5 + px, d)) * clamp(width / px, 0.0, 1.0);
}

// Height of a groove `width` meters to each side, at distance d from its middle. It widens and flattens before it
// gets thinner than a pixel, or its slopes would sparkle.
float groove(float d, float width, float px) {
	float wide = width + 2.5 * px;
	return (smoothstep(0.0, wide, d) - 1.0) * width / wide;
}

vec3 muted(vec3 c, float keep) {
	return mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.03, 1.0, 0.95), c, keep);
}

// Courses of w x h meters, every other row shifted. Returns joint distance and a tile hash.
vec2 bond(vec2 p, float w, float h) {
	vec2 q = p / vec2(w, h);
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 e = min(fract(q), 1.0 - fract(q)) * vec2(w, h);
	return vec2(min(e.x, e.y), hash(floor(q)));
}

// Upright grid of w x h meters. Returns joint distance and a tile hash.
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
	return mix(front, hdri_sky(bounce, 0.12), smoothstep(-soft, soft, q.y - 7.5 - 4.0 * house));
}

vec3 glass_color(vec4 tag, vec2 at, vec2 size, vec3 eye, vec3 n, float px) {
	vec3 bounce = reflect(eye, n);
	vec2 room = at + vec2(dot(eye.xz, vec2(-n.z, n.x)), eye.y) * 0.62;
	// Moving panes bring their own number instead of one from their place.
	float cell = tag.r < 0.5 ? tag.g : hash(floor(world.xz * 0.31) + floor(world.y * 0.33));
	// Deeper interior gradient with subtle warm ceiling lamp & shopfront depth.
	vec3 inside = mix(vec3(0.035, 0.065, 0.105), vec3(0.095, 0.165, 0.225), at.y / max(size.y, 0.01));
	inside += vec3(0.42, 0.28, 0.12) * smoothstep(0.65, 0.15, length((room - size * vec2(0.5, 0.74)) * vec2(2.2, 2.6))) * step(0.45, cell) * step(size.x, 2.5) * step(size.y, 2.2);
	if (world.y < 3.6 && size.y > 1.8) {
		inside += mix(vec3(0.06, 0.15, 0.20), vec3(0.22, 0.16, 0.08), step(0.5, cell)) * smoothstep(0.0, 0.85, 1.0 - at.y / max(size.y, 0.01));
	}
	vec3 seen = vec3(0.0);
	if (walled < 1.0) {
		vec2 round_about = vec2(atan(bounce.x, -bounce.z) / TAU + 0.5, 0.5 - asin(clamp(bounce.y, -1.0, 1.0)) / PI);
		round_about += vec2(dot(world.xz, vec2(0.0031, 0.0043)), (6.0 - world.y) * 0.004);
		// Subtle old-glass distortion.
		round_about += vec2(sin(at.y * 2.4 + cell * 6.0), sin(at.x * 1.8 + cell * 9.0)) * 0.0028;
		seen = textureLod(street, round_about, 0.6 + px * 18.0).rgb;
		vec3 sky_refl = hdri_sky(bounce, 0.08);
		seen = mix(seen, sky_refl, 0.42 + 0.28 * smoothstep(0.05, 0.55, bounce.y));
	}
	if (walled > 0.0) {
		seen = mix(seen, street_front(bounce, n, px), walled);
	}
	// Physical Schlick Fresnel blend for architectural glass.
	float ndv = clamp(abs(dot(eye, n)), 0.0, 1.0);
	float fres = 0.08 + 0.84 * pow(1.0 - ndv, 3.2);
	vec3 col = mix(inside, seen * vec3(0.94, 0.99, 1.05), clamp(0.26 + fres * 0.72, 0.0, 0.96));
	// Soft diagonal glass sheen rather than hard white bars.
	float slope = fract((at.x + at.y * 0.58) / 2.2 + cell);
	float diag = smoothstep(0.18, 0.22, slope) * (1.0 - smoothstep(0.32, 0.36, slope))
		+ (smoothstep(0.39, 0.41, slope) * (1.0 - smoothstep(0.44, 0.46, slope))) * 0.7;
	col += vec3(0.09, 0.13, 0.17) * diag;
	// Deeper physical frame recess AO around the perimeter of the pane (replaces exterior window ink outlines).
	vec2 rim_d = min(at, size - at);
	col *= mix(0.54, 1.0, smoothstep(0.0, 0.11, min(rim_d.x, rim_d.y)));
	// Ribbon windows carry their own frames.
	if (size.x > 2.5) {
		float n_bars = floor(size.x / 1.25);
		float w = size.x / n_bars;
		float bar = max(line(abs(fract(at.x / w + 0.5) - 0.5) * w, 0.09, px), line(abs(at.y - size.y * 0.7), 0.07, px));
		col = mix(col, vec3(0.065, 0.072, 0.085), bar);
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
	float near = 1.0 - smoothstep(0.025, 0.10, px);
	vec3 glow = vec3(0.0);
	vec3 shine = vec3(0.0);
	warmth = 0.5;
	rough = 0.72;
	occ = 1.0;
	float metal = 0.0;
	float relief = 0.0; // meters out of the face

	if (kind == NEON) {
		glow = col * 1.65;
		col *= 0.24;
#ifndef NO_GLASS
	} else if (kind == GLASS) {
		col = glass_color(COLOR, at, UV2, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), facing, px);
		rough = 0.08;
#endif
#ifndef NO_TOWER
	} else if (kind == TOWER) {
		float f = fract(at.y / 3.4);
		float w = px / 3.4;
		float band = smoothstep(0.34 - w, 0.34 + w, f) * (1.0 - smoothstep(0.84 - w, 0.84 + w, f));
		float bay = floor(at.x / 1.7);
		float tint = hash(vec2(bay, floor(at.y / 3.4)) + floor(world.xz * 0.02));
		vec3 pane = mix(vec3(0.09, 0.19, 0.29), vec3(0.24, 0.44, 0.58), step(0.58, tint));
		pane = mix(pane, muted(col, 0.5) * 0.58, line(abs(fract(at.x / 1.7) - 0.5) * 1.7, 0.16, px) * (1.0 - smoothstep(0.2, 0.7, px)));
		float glazed = band * step(1.0, at.x) * step(1.0, UV2.x - at.x);
		col = mix(muted(col, 0.6), pane, glazed);
		rough = mix(0.84, 0.18, glazed);
#endif
#ifndef NO_PAVE
	} else if (kind == PAVE) {
		// Small cool pavers with multi-channel procedural stone pores, subtle wear polish, and deep joint AO.
		vec2 b = bond(p.yx, 0.42, 0.21);
		vec4 g_mac = texture(grain, p * 0.021 + 0.6);
		float worn = g_mac.r;
		float micro = near > 0.0 ? (texture(grain, p * 0.65 + b.y * 0.37).b * 0.65 + texture(grain, p * 0.38).g * 0.35) : 0.5;
		col *= 0.88;
		col *= mix(vec3(0.90, 0.92, 0.96), vec3(1.04, 1.01, 0.96), smoothstep(0.42, 0.58, worn));
		warmth = smoothstep(0.36, 0.64, worn);
		col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.18 * near;
		col *= 1.0 + (micro - 0.5) * 0.12 * near;
		col *= mix(vec3(1.0), vec3(1.0, 0.86, 0.76), step(0.84, b.y) * near);
		col *= mix(vec3(1.0), vec3(0.80, 0.85, 0.92), step(b.y, 0.10) * near);
		float seam = line(b.x, 0.015, px);
		col *= 1.0 - 0.46 * seam;
		occ *= 1.0 - 0.36 * seam;
		rough = mix(0.82, 0.50, warmth) + (b.y - 0.5) * 0.15 * near + (micro - 0.5) * 0.14 * near + seam * 0.22;
		relief = (0.0055 * groove(b.x, 0.024, px) + (micro - 0.5) * 0.0024) * near;
#ifndef NO_GROUND
		if (UV2.x > 50.0) {
			float off = abs(UV2.x - 100.0);
			float strip = 1.0 - smoothstep(0.2, 0.2 + px, off);
			float step_along = abs(fract(UV2.y / 0.4) - 0.5) * 0.4;
			float bar = (1.0 - smoothstep(0.028, 0.028 + px, abs(fract(off / 0.1) - 0.5) * 0.1)) * (1.0 - smoothstep(0.16, 0.16 + px, step_along));
			vec3 yellow = vec3(0.45, 0.305, 0.092) * (0.93 + 0.14 * hash(vec2(floor(UV2.y / 0.4), 3.0)));
			yellow *= 1.0 + 0.28 * (bar - 0.4) * near;
			yellow *= 1.0 - 0.38 * line(0.2 - step_along, 0.014, px);
			col = mix(col, yellow, strip);
			rough = mix(rough, 0.50, strip);
			relief = mix(relief, 0.005 * bar * near, strip);
			col *= 1.0 - 0.48 * line(abs(off - 0.21), 0.022, px);
		}
#endif
#endif
#if !defined(NO_GROUND) && !defined(NO_SLAB)
	} else if (kind == SLAB) {
		vec2 b = bond(p, 0.9, 0.6);
		vec4 g_mac = texture(grain, p * 0.017 + 0.2);
		float worn = g_mac.r;
		float grit = near > 0.0 ? (texture(grain, p * 0.52 + b.y * 0.23).b * 0.65 + texture(grain, p * 0.28).g * 0.35) : 0.5;
		float soft = 0.008 + px * 0.06;
		warmth = smoothstep(0.36, 0.64, worn);
		vec3 plate = col * 0.87 * (1.0 + (floor(b.y * 5.0) * 0.25 - 0.5) * 0.17);
		plate *= 1.0 + (grit - 0.5) * 0.12 * near;
		plate *= mix(vec3(1.0), vec3(0.80, 0.84, 0.90), step(0.91, b.y));
		plate *= mix(vec3(1.0), vec3(1.02, 0.92, 0.82), step(b.y, 0.10));
		// Old damp pools with glossy sky reflection and moss in surrounding crevices.
		float damp = 1.0 - smoothstep(0.425 - soft, 0.445 + soft, worn + (b.y - 0.5) * 0.05);
		plate *= mix(vec3(1.0), vec3(0.81, 0.85, 0.88), damp);
		float joint = line(b.x, mix(0.016, 0.032, damp), px);
		plate = mix(plate, plate * mix(vec3(0.50), vec3(0.44, 0.54, 0.38), damp), joint);
		occ *= 1.0 - 0.38 * joint;
		rough = mix(mix(0.82, 0.56, warmth) + (b.y - 0.5) * 0.12 + (grit - 0.5) * 0.11 * near, 0.26, damp) + joint * 0.28;
		relief = (0.006 * groove(b.x, 0.028, px) + (grit - 0.5) * 0.0028) * near;
		if (UV2.y > 7.0) {
			vec2 lane = abs(fract(p / 8.0 + 0.5) - 0.5) * 8.0;
			float course = min(lane.x, lane.y);
			vec2 c = grid(p, 0.21, 0.21);
			vec3 paver = col * 0.87 * mix(vec3(0.80, 0.68, 0.58), vec3(0.64, 0.58, 0.56), step(0.55, c.y)) * (1.0 - 0.42 * line(c.x, 0.014, px));
			plate = mix(plate, paver, 1.0 - smoothstep(0.42, 0.42 + px, course));
			plate *= 1.0 - 0.46 * line(abs(course - 0.42), 0.02, px);
		}
		col = plate * mix(vec3(0.91, 0.93, 0.965), vec3(1.03, 1.01, 0.97), smoothstep(0.44, 0.56, worn));
#endif
#if !defined(NO_GROUND) && !defined(NO_ASPHALT)
	} else if (kind == ASPHALT) {
		// Multi-scale procedural asphalt: weathered macro pools, fine non-repeating aggregate, tire polish & oil sheen.
		vec4 g_mac = texture(grain, p * 0.013 + 0.3);
		float pool = g_mac.r;
		float soft = 0.015 + px * 0.05;
		col *= mix(vec3(0.90, 0.93, 0.98), vec3(1.04, 1.01, 0.98), smoothstep(0.5 - soft, 0.5 + soft, pool));
		warmth = 0.2 + 0.5 * smoothstep(0.36, 0.64, pool);
		rough = mix(0.86, 0.62, warmth);
		if (near > 0.0) {
			vec2 p_rot = vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6);
			float f1 = texture(grain, p * 0.85).b;
			float f2 = texture(grain, p_rot * 2.15 + vec2(0.37, 0.61)).b;
			float pebble = f1 * 0.58 + f2 * 0.42;
			col *= 1.0 + (pebble - 0.5) * 0.11 * near;
			rough += (0.5 - pebble) * 0.15 * near;
			relief = (pebble - 0.5) * 0.0075 * near;
		}
		if (UV2.x > 150.0 && dist < 90.0) {
			vec2 lane = vec2(UV2.x - 200.0, UV2.y);
			float far = 1.0 - smoothstep(45.0, 90.0, dist);
			float wheel = abs(abs(abs(lane.x) - 1.9) - 0.78);
			float worn = texture(grain, vec2(lane.x * 0.05, lane.y * 0.012)).r;
			float track = (1.0 - smoothstep(0.16, 0.46, wheel + (worn - 0.5) * 0.5)) * far;
			col *= 1.0 - 0.16 * track;
			rough = mix(rough, 0.46, track * 0.65);
			float oil = (1.0 - smoothstep(0.1, 0.36, abs(abs(lane.x) - 1.9) + (worn - 0.5) * 0.8)) * far;
			col *= 1.0 - 0.10 * oil;
			rough = mix(rough, 0.38, oil * 0.5);
			// Concrete gutter & curb contact occlusion.
			float curb_ao = smoothstep(3.10, 3.80, abs(lane.x)) * far;
			occ *= 1.0 - 0.24 * curb_ao;
			float gutter = smoothstep(3.66 - px, 3.66 + px, abs(lane.x));
			float cast = abs(fract(lane.y / 2.0) - 0.5) * 2.0;
			vec3 channel = vec3(0.27, 0.27, 0.265) * (1.0 - 0.38 * line(1.0 - cast, 0.025, px));
			vec2 mouth = vec2(abs(lane.x) - 3.60, (fract(lane.y / 17.0 + 0.3 * step(0.0, lane.x)) - 0.5) * 17.0);
			float drain = step(abs(mouth.x), 0.2) * step(abs(mouth.y), 0.42);
			channel = mix(channel, vec3(0.035, 0.038, 0.048) + vec3(0.13) * (smoothstep(0.022, 0.022 + px, abs(fract(mouth.y / 0.12) - 0.5) * 0.12) * near + 0.4 * (1.0 - near)), drain);
			col = mix(col, channel, max(gutter, drain));
			col *= 1.0 - 0.42 * line(abs(abs(lane.x) - 3.66), 0.025, px) * (1.0 - drain);
			vec2 slot = vec2(floor((lane.x + 8.0) / 4.0), floor(lane.y / 9.0));
			float luck = hash(slot + 3.0);
			if (luck > 0.62) {
				vec2 half_size = vec2(0.55 + 0.9 * fract(luck * 17.0), 0.8 + 2.4 * fract(luck * 31.0));
				vec2 mid = (slot + vec2(0.5, 0.5)) * vec2(4.0, 9.0) - vec2(8.0, 0.0);
				vec2 gap = half_size - abs(lane - mid);
				float inside = min(gap.x, gap.y);
				float mended = smoothstep(-px, px, inside);
				col *= mix(1.0, luck > 0.8 ? 0.78 : 1.09, mended * far);
				float tar = line(abs(inside), 0.055, px) * far;
				col *= 1.0 - 0.36 * tar;
				rough = mix(rough, 0.24, tar * 0.7);
			}
		}
		if (near > 0.0 && dist < 34.0 && hash(floor(p / 6.0)) > 0.68) {
			float vein = textureLod(grain, p * 0.05, max(0.0, log2(px * 12.8))).r;
			float crack = 1.0 - smoothstep(0.0, 0.005 + px * 0.06, abs(vein - 0.5));
			col *= 1.0 - 0.42 * crack * near;
			occ *= 1.0 - 0.30 * crack * near;
			relief -= 0.005 * crack * near;
		}
#endif
#ifndef NO_GRASS
	} else if (kind == GRASS) {
		float pool = texture(grain, p * 0.019 + 0.4).r;
		vec2 q = vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6);
		vec4 p_noise = texture(grain, q * 0.067);
		float patches = p_noise.r;
		float deep = smoothstep(0.36, 0.64, patches + (pool - 0.5) * 0.44);
		warmth = mix(smoothstep(0.36, 0.64, pool), 0.5, smoothstep(0.1, 0.5, px));
		// Richer emerald-meadow grass depth so sunlit lawns never bleach to pale pastel mint.
		col = muted(col, 0.86) * mix(vec3(0.62, 0.78, 0.72), vec3(0.92, 0.97, 0.76), deep);
		col *= mix(vec3(0.88, 0.96, 1.01), vec3(1.06, 1.02, 0.82), warmth);
		rough = 0.88;
#ifdef NO_GLASS
		float swath = abs(fract(p.x / 3.0 + (patches - 0.5) * 0.22) - 0.5) - 0.25;
		float soft = 0.014 + px * 0.5;
		col *= mix(vec3(1.0), mix(vec3(0.90, 0.94, 0.95), vec3(1.06, 1.05, 0.99), smoothstep(-soft, soft, swath)), 1.0 - smoothstep(0.25, 0.8, px));
#endif
		if (near > 0.0) {
			vec4 dab = texture(grain, vec2(q.x, q.y * 0.36) * 0.95 + patches * 0.06);
			col *= 1.0 + 0.14 * (smoothstep(0.44, 0.58, dab.r) - 0.5) * near;
			relief = (dab.b - 0.5) * 0.008 * near;
#ifdef NO_GLASS
			vec2 s = vec2(q.x / 0.085 + patches * 6.0, q.y / 0.30);
			s.y += fract(floor(s.x) * 0.618);
			float luck = hash(floor(s));
			vec2 f = fract(s);
			float blade = 0.40 * (1.0 - f.y) - abs(f.x - 0.5 + (luck - 0.5) * 0.4 * f.y);
			float stroke = smoothstep(0.0, 0.05 + px * 8.0, blade) * near;
			col *= 1.0 + stroke * (0.19 * step(0.72, luck) - 0.22 * step(luck, 0.34));
#endif
		}
#endif
	} else if (kind == STONE) {
		col = muted(col, 0.14) * 0.90;
		rough = 0.78;
#ifndef NO_STONE
#ifndef NO_GROUND
		if (!floor_like && world.y < -0.06) {
			// Embankment: coursed blocks, climbing moss, and a wet glossy tidal band over the water.
			vec2 b = bond(p, 1.0, 0.4);
			vec4 g_emb = texture(grain, p * vec2(0.11, 0.05));
			float g = g_emb.r;
			col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.16 * near;
			col *= 1.0 + (g_emb.g - 0.5) * 0.12 * near;
			float seam = line(b.x, 0.024, px);
			col *= 1.0 - 0.40 * seam;
			occ *= 1.0 - 0.32 * seam;
			col = mix(col, col * vec3(0.68, 0.79, 0.56), smoothstep(-px, px, -0.78 + (g - 0.5) * 1.5 - world.y));
			float wet = -1.20 + (g - 0.5) * 0.30;
			float wetness = smoothstep(-0.08 - px, 0.08 + px, wet - world.y);
			col = mix(col, col * vec3(0.42, 0.52, 0.52), wetness);
			col *= 1.0 - 0.38 * line(abs(world.y - wet), 0.03, px);
			rough = mix(0.80, 0.16, wetness);
			relief = (0.011 * groove(b.x, 0.036, px) + (g_emb.g - 0.5) * 0.004) * near;
		} else
#endif
		if (dist < 85.0 && (max(UV2.x, UV2.y) > 1.3 || UV2 == vec2(0.0))) {
			float calm = 1.0 - smoothstep(52.0, 85.0, dist);
			bool fitted = min(UV2.x, UV2.y) > 0.001;
			vec2 block = floor_like ? vec2(0.9, 0.85) : vec2(1.0, 0.4);
			if (fitted) {
				block = UV2 / max(vec2(1.0), floor(UV2 / block + 0.5));
			}
			if (fitted || !floor_like) {
				vec2 q = fitted ? at : p;
				q.x += UV2.x > 2.5 && UV2.y < 0.7 ? style * block.x : 0.0;
				vec2 b = UV2.x > 1.3 || !fitted ? bond(q, block.x, block.y) : grid(q, block.x, block.y);
				float g = b.y;
				vec4 pore = near > 0.0 ? texture(grain, q * 0.52) : vec4(0.5);
				col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.11 * calm;
				col *= 1.0 + (pore.g - 0.5) * 0.11 * near;
				col *= mix(vec3(0.95, 0.965, 0.985), vec3(1.03, 1.02, 0.995), smoothstep(0.40, 0.60, g));
				float seam = line(b.x, 0.020, px) * calm;
				col *= 1.0 - 0.40 * seam;
				occ *= 1.0 - 0.30 * seam;
				rough = 0.84 - 0.18 * g + (pore.b - 0.5) * 0.12 * near;
				relief = (0.008 * groove(b.x, 0.028, px) + (pore.g - 0.5) * 0.003) * near;
				if (fitted) {
					vec2 e2 = min(at, UV2 - at);
					col *= 1.0 + 0.10 * (1.0 - smoothstep(0.02, 0.05 + 0.10 * g, min(e2.x, e2.y))) * calm;
					if (!floor_like && UV2.y > 0.7) {
						float base_ao = smoothstep(0.08, 0.46 + 0.3 * g, at.y);
						col *= mix(vec3(0.76, 0.78, 0.82), vec3(1.0), base_ao);
						occ *= mix(0.76, 1.0, base_ao);
					}
				}
			}
		}
#endif
#ifndef NO_WALLS
	} else if (kind == PLASTER || kind == BRICK || kind == PANEL) {
		col = muted(col, kind == BRICK ? 0.82 : 0.60) * 0.93;
		rough = kind == PANEL ? 0.68 : 0.88;
		// Warm bounce from sunlit pavement below, cool skylight from above.
		col *= mix(vec3(0.97, 0.935, 0.91), vec3(0.98, 1.0, 1.025), smoothstep(0.0, 9.0, world.y));
		bool whole = UV2.y > 2.8;
		float rise = whole ? at.y : 9.0;
		if (dist < 85.0) {
			float calm = 1.0 - smoothstep(52.0, 85.0, dist);
			float across = whole ? at.x - UV2.x * 0.5 : p.x;
			float level = world.y - 3.38;
			vec4 w_tex = texture(grain, p * vec2(0.030, 0.041) + facing.x * 0.3);
			float wash = w_tex.r;
			warmth = 0.25 + 0.5 * smoothstep(0.34, 0.66, wash);
			col *= mix(vec3(1.0), mix(vec3(0.965, 0.974, 0.988), vec3(1.015, 1.008, 0.995), smoothstep(0.38, 0.62, wash)), calm);
			bool rendered = kind == PLASTER && style > 0.42 && style < 0.76;
			if (rendered) {
				float dry = smoothstep(0.33, 0.67, wash + 0.34 * (smoothstep(0.4, 4.6, rise) - 0.5));
				col *= mix(vec3(1.0), mix(vec3(0.84, 0.86, 0.89), vec3(1.04, 1.03, 1.005), dry), calm);
				if (near > 0.0) {
					vec4 stucco = texture(grain, p * 0.95);
					col *= 1.0 + (stucco.b - 0.5) * 0.08 * near;
					rough = 0.86 + (stucco.g - 0.5) * 0.14 * near;
					relief = (stucco.r * 0.6 + stucco.b * 0.4) * 0.016 * near;
				}
			} else if (kind == PLASTER) {
				float boards = step(0.76, style);
				float wide = whole ? UV2.x / max(1.0, floor(UV2.x / 0.95 + 0.5)) : 0.95;
				vec2 b = grid(vec2(whole ? at.x : p.x, level), boards > 0.5 ? 400.0 : wide, boards > 0.5 ? 0.3389 : 0.50833);
				col *= 1.0 + (floor(b.y * 5.0) * 0.25 - 0.5) * 0.085 * calm;
				col *= mix(vec3(1.0), vec3(0.90, 0.92, 0.96), step(0.93, b.y) * calm);
				float seam = line(b.x, 0.02, px) * calm;
				col *= 1.0 - 0.38 * seam;
				occ *= 1.0 - 0.26 * seam;
				col *= 1.0 + 0.10 * line(abs(b.x - 0.032), 0.02, px) * near;
				rough = boards > 0.5 ? 0.58 : 0.46 + b.y * 0.14;
				relief = 0.007 * groove(b.x, 0.030, px) * near;
			} else if (kind == BRICK) {
				if (near > 0.0) {
					vec2 b = bond(p, 0.46, 0.155);
					float clay = texture(grain, p * 1.1 + b.y * 0.3).g;
					col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.26 * near;
					col *= 1.0 + (clay - 0.5) * 0.12 * near;
					float seam = line(b.x, 0.019, px) * near;
					col *= 1.0 - 0.44 * seam;
					occ *= 1.0 - 0.36 * seam;
					rough = 0.90 - 0.22 * b.y * near + (clay - 0.5) * 0.08 * near;
					relief = (0.010 * groove(b.x, 0.024, px) + (clay - 0.5) * 0.003) * near;
				}
			} else {
				vec2 b = grid(vec2(across, level), 1.6, 1.01667);
				col *= 1.0 + (b.y - 0.5) * 0.08;
				float seam = line(b.x, 0.015, px) * calm;
				col *= 1.0 - 0.26 * seam;
				occ *= 1.0 - 0.22 * seam;
				relief = 0.006 * groove(b.x, 0.022, px) * near;
			}
			// Architectural overhang AO under every floor ledge and cornice, plus weathered runoff streaks.
			if (whole) {
				if (rise < 2.2) {
					float tide = 0.62 + 0.35 * fract(style * 5.3) + (wash - 0.5) * 1.4;
					col *= mix(vec3(1.0), vec3(0.86, 0.88, 0.875), (1.0 - smoothstep(tide - 0.25, tide + 0.65 + px, rise)) * calm);
				}
				float hang = (1.0 - fract(level / 3.05)) * 3.05;
				if (level < 0.0) {
					hang = -level;
				}
				hang = min(hang, UV2.y - at.y);
				float ledge_ao = (1.0 - smoothstep(0.04, 0.68 + px, hang)) * calm;
				col *= 1.0 - 0.15 * ledge_ao;
				occ *= 1.0 - 0.24 * ledge_ao;
				// Subtle edge-corner AO where adjacent facades meet, replacing cartoon outlines naturally.
				float side_edge = min(at.x, UV2.x - at.x);
				float corner_grad = smoothstep(0.0, 0.46, side_edge);
				occ *= mix(0.76, 1.0, corner_grad);
				col *= mix(vec3(0.92, 0.935, 0.97), vec3(1.0), corner_grad);
				if ((rendered || fract(style * 13.7) > 0.55) && hang < 1.2 && px < 0.12) {
					vec2 run = vec2(at.x / mix(0.16, 0.30, style), floor(level / 3.05) + style * 31.0);
					float soak = step(rendered ? 0.50 : 0.68, hash(vec2(floor(run.x / 5.0), run.y)));
					float reach = max(hash(vec2(floor(run.x), run.y)) - 0.25, 0.0) * 1.45 * soak + 0.001;
					float left = max(1.0 - hang / reach, 0.0);
					float tongue = 0.5 * sqrt(left) - abs(fract(run.x) - 0.5);
					col *= 1.0 - (rendered ? 0.17 : 0.09) * smoothstep(0.0, 0.35 + px * 6.0, tongue) * smoothstep(0.0, 0.5, left) * (1.0 - smoothstep(0.05, 0.12, px));
				}
			}
			if (rise < 0.72) {
				vec2 b = bond(vec2(at.x, rise), 0.62, 0.31);
				vec3 foot = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 0.4) * vec3(0.58, 0.60, 0.64);
				float seam = line(b.x, 0.02, px);
				foot *= (1.0 + (b.y - 0.5) * 0.16 * near) * (1.0 - 0.40 * seam);
				foot *= mix(0.66, 1.0, smoothstep(0.0, 0.36, rise));
				float lip = smoothstep(0.62 - px, 0.62 + px, rise);
				col = mix(foot, col * 1.10, lip);
				col *= 1.0 - 0.5 * line(abs(rise - 0.62), 0.03, px);
				occ *= mix(0.84, 1.0, smoothstep(0.0, 0.42, rise));
				rough = 0.80;
				relief = 0.007 * groove(b.x, 0.026, px) * near * (1.0 - lip);
			}
		}
#endif
#ifndef NO_CLAD
	} else if (kind == CLAD) {
		vec2 e2 = min(at, UV2 - at);
		float rise = at.y / max(UV2.y, 0.001);
		col *= mix(vec3(0.85, 0.87, 0.93), vec3(1.03, 1.015, 0.99), smoothstep(0.0, 0.85, rise));
		rough = 0.38;
		if (dist < 115.0 && UV2.x > 0.01) {
			float calm = 1.0 - smoothstep(65.0, 115.0, dist);
			float rows = max(1.0, floor(UV2.y / 1.7 + 0.5));
			float columns = max(1.0, floor(UV2.x / 2.6 + 0.5));
			vec2 q = at / UV2 * vec2(columns, rows);
			vec2 e = min(fract(q), 1.0 - fract(q)) * UV2 / vec2(columns, rows);
			float luck = hash(floor(q) + floor(world.xz * 0.37));
			float seam = line(min(e.x, e.y), 0.03, px) * calm;
			col *= 1.0 + (floor(luck * 4.0) / 3.0 - 0.5) * 0.06 * calm;
			col *= 1.0 - 0.40 * seam;
			occ *= 1.0 - 0.30 * seam;
			float brushed = near > 0.0 ? texture(grain, at * vec2(0.18, 0.42)).b : 0.5;
			rough = 0.34 + 0.14 * luck + (brushed - 0.5) * 0.08 * near;
			relief = 0.007 * groove(min(e.x, e.y), 0.034, px) * near;
			col *= 1.0 + 0.11 * line(abs(fract(q.y) * UV2.y / rows - 0.07), 0.05, px) * calm;
			float hang = 1.0 - fract(q.y);
			float rain = texture(grain, vec2(at.x * 0.24 + luck * 3.0 + world.x * 0.05, at.y * 0.04)).a;
			col = mix(col, col * vec3(0.86, 0.88, 0.92), smoothstep(0.58, 0.66, rain) * (1.0 - smoothstep(0.20, 0.92, hang)) * calm);
			col *= mix(0.84, 1.0, smoothstep(0.0, 0.5, min(e2.y, 0.5)));
		}
#endif
#ifndef NO_METAL
	} else if (kind == METAL) {
		vec2 e2 = min(at, UV2 - at);
		float rise = at.y / max(UV2.y, 0.001);
		// Grays are bare steel and the rest is gloss enamel over it.
		float high = max(col.r, max(col.g, col.b));
		metal = (1.0 - smoothstep(0.16, 0.34, 1.0 - min(col.r, min(col.g, col.b)) / max(high, 0.001))) * smoothstep(0.03, 0.10, high) * (1.0 - smoothstep(0.50, 0.70, high));
		float brushed = near > 0.0 ? texture(grain, at * vec2(0.45, 0.95) + UV2 * 0.3).b : 0.5;
		rough = mix(0.30, 0.38, metal) + (brushed - 0.5) * 0.08 * near;
		col *= floor_like ? vec3(1.0) : mix(vec3(0.83, 0.85, 0.92), vec3(1.05, 1.03, 1.0), smoothstep(0.0, 1.0, rise));
		if (dist < 48.0 && min(UV2.x, UV2.y) > 0.24) {
			float calm = 1.0 - smoothstep(26.0, 48.0, dist);
			float rim = min(e2.x, e2.y);
			// Edge-wear highlight on bevelled rims.
			float edge_wear = (1.0 - smoothstep(0.016, 0.028 + px, rim)) * calm;
			col *= 1.0 + 0.18 * edge_wear;
			rough = mix(rough, 0.20, edge_wear * 0.5);
			if (min(UV2.x, UV2.y) > 0.42) {
				float p_seam = line(abs(rim - 0.075), 0.012, px) * step(0.07, rim) * calm;
				col *= 1.0 - 0.32 * p_seam;
				occ *= 1.0 - 0.24 * p_seam;
				float slant = (at.x + at.y * 0.6) / (UV2.x + UV2.y * 0.6);
				float sheen = smoothstep(0.52 - px, 0.52 + px, slant) - smoothstep(0.66 - px, 0.66 + px, slant) + smoothstep(0.70 - px, 0.70 + px, slant) - smoothstep(0.73 - px, 0.73 + px, slant);
				col *= 1.0 + 0.06 * sheen * step(0.08, rim) * calm;
				relief = (0.005 * groove(abs(rim - 0.075), 0.015, px) + (brushed - 0.5) * 0.0012) * near;
				float scuff = texture(grain, at * vec2(0.10, 0.05) + UV2 * 1.7).r;
				col = mix(col, col * vec3(0.83, 0.82, 0.84), smoothstep(0.59, 0.63, scuff + 0.16 * (1.0 - smoothstep(0.0, 0.35, rise))) * near * step(UV2.x, 4.0));
			}
		}
#endif
#ifndef NO_WOOD
	} else if (kind == WOOD) {
		vec2 c = UV2.x > UV2.y ? at : at.yx;
		// Rich organic varnished timber grain + plank seam relief for benches, shutters, crates, and piers.
		vec4 wg = texture(grain, vec2(c.x * 0.24 + world.y * 0.25, c.y * 1.15 + world.x * 0.18));
		float fiber = wg.a * 0.50 + wg.r * 0.30 + wg.b * 0.20;
		col = muted(col, 0.86) * (1.0 + (smoothstep(0.32, 0.68, fiber) - 0.5) * 0.22 * near);
		if (min(UV2.x, UV2.y) > 0.22 && dist < 45.0) {
			float plank = abs(fract(c.y / 0.18) - 0.5) * 0.18;
			float seam = line(0.09 - plank, 0.008, px) * near;
			col *= 1.0 - 0.28 * seam;
			occ *= 1.0 - 0.22 * seam;
			relief = (0.004 * groove(0.09 - plank, 0.012, px) + (fiber - 0.5) * 0.0065) * near;
		} else {
			relief = (fiber - 0.5) * 0.0065 * near;
		}
		rough = 0.58 - fiber * 0.18;
#endif
#ifndef NO_BARK
	} else if (kind == BARK) {
		// Engine 2.0 Seamless Cylindrical Procedural Bark:
		// Triplanar-safe bark coordinates wrapped smoothly around trunks & boughs with zero scale artifacts.
		vec2 bp = vec2(world.x * 0.78 + world.z * 0.62, world.y);
		vec2 bp2 = vec2(world.z * 0.78 - world.x * 0.62, world.y);
		float blend_x = abs(facing.x);
		vec2 bark_uv = mix(bp, bp2, smoothstep(0.25, 0.75, blend_x));
		// Detect smooth satiny cherry bark (purplish tint) vs furrowed oak/pine/cedar bark.
		float is_cherry = smoothstep(0.02, 0.08, col.b - col.g * 0.88) * step(col.r, 0.42);
		vec4 b_coarse = texture(grain, vec2(bark_uv.x * 1.65, bark_uv.y * 0.42));
		vec4 b_fine = texture(grain, vec2(bark_uv.x * 3.8, bark_uv.y * 1.15) + vec2(b_coarse.r * 0.22, 0.0));
		// Furrowed vertical bark ridges with organic domain-warped fissures.
		float ridge = b_coarse.a * 0.52 + b_fine.g * 0.30 + b_fine.b * 0.18;
		float furrow = smoothstep(0.24, 0.62, ridge);
		// Subtle horizontal lenticel rings for cherry trees.
		float lenticel = is_cherry * smoothstep(0.72, 0.88, texture(grain, vec2(bark_uv.x * 0.7, bark_uv.y * 6.5)).r) * 0.35;
		float pat = mix(furrow, 0.55 + (b_fine.b - 0.5) * 0.35 + lenticel, is_cherry * 0.72);
		// Rich deep crevices & sunlit bark crests.
		col *= mix(vec3(0.46, 0.40, 0.42), vec3(1.16, 1.10, 1.02), pat);
		occ *= mix(0.66, 1.0, pat);
		// Subtle climbing moss on the shaded cool side near the lower trunk.
		float moss_mask = smoothstep(0.35, 0.75, b_coarse.r + (1.0 - smoothstep(0.0, 1.4, world.y)) * 0.38)
			* smoothstep(-0.2, 0.6, -dot(facing.xz, normalize(sun_dir.xz))) * (1.0 - smoothstep(0.8, 2.2, world.y));
		col = mix(col, vec3(0.22, 0.34, 0.17), moss_mask * 0.52);
		rough = mix(0.92, 0.76, pat) - is_cherry * 0.14;
		relief = (pat - 0.5) * mix(0.015, 0.005, is_cherry) * near;
#endif
	} else {
		// PAINT & PLAIN: eliminate flat plastic look with granular soil on earthy beds & fine matte finish elsewhere.
		if (kind == PLAIN && floor_like && col.r > col.b * 1.18 && col.r < 0.38) {
			// Tree-bed earth & planter soil: organic dark clods, damp patches, and fine gravel relief.
			vec4 s1 = texture(grain, p * 0.75);
			vec4 s2 = texture(grain, p * 2.3 + vec2(0.41, 0.19));
			float clod = s1.g * 0.52 + s2.b * 0.48;
			col *= mix(vec3(0.68, 0.62, 0.58), vec3(1.14, 1.06, 0.96), smoothstep(0.25, 0.78, clod));
			col *= mix(vec3(0.80, 0.78, 0.76), vec3(1.04, 1.02, 0.98), smoothstep(0.35, 0.68, s1.r));
			occ *= mix(0.76, 1.0, clod);
			rough = 0.92 - clod * 0.10;
			relief = (clod - 0.5) * 0.009 * near;
		} else {
			// Painted urban furniture, awnings, shop trims, moldings, and signage:
			// subtle vertical weathering gradient, satin enamel, and tactile bevel clarity without outlines.
			// No relief: grain as fine as a pixel leans each one its own way, and a face the sun grazes turns to speckle.
			if (!floor_like && UV2.y > 0.08) {
				float rise = clamp(at.y / max(UV2.y, 0.001), 0.0, 1.0);
				col *= mix(vec3(0.90, 0.92, 0.96), vec3(1.03, 1.02, 0.995), smoothstep(0.0, 0.95, rise));
			}
			if (near > 0.0) {
				vec4 mg = texture(grain, p * 0.95);
				float macro = texture(grain, p * 0.14 + vec2(0.31, 0.57)).r;
				col *= 1.0 + (mg.b - 0.5) * 0.030 * near + (macro - 0.5) * 0.052 * near;
				rough = 0.56 + (mg.b - 0.5) * 0.12 * near + (macro - 0.5) * 0.08 * near;
			} else {
				rough = 0.58;
			}
		}
	}

	// Relief leans the face, so joints, stones, and micro-grain catch light directionally.
	relief *= 1.32;
	vec3 flat_normal = NORMAL;
	vec3 step_x = dFdx(VERTEX);
	vec3 step_y = dFdy(VERTEX);
	vec3 over_x = cross(step_y, NORMAL);
	vec3 over_y = cross(NORMAL, step_x);
	float area = dot(step_x, over_x);
	vec3 lean = sign(area) * (dFdx(relief) * over_x + dFdy(relief) * over_y);
	NORMAL = normalize(max(abs(area), 1e-9) * NORMAL - lean);
	rough = clamp(rough, 0.08, 1.0);
	glint = mix(vec3(mix(0.09, 0.04, smoothstep(0.32, 0.62, rough))), col, metal);

	// Two-stage ground contact AO & soffit/overhang ambient occlusion.
	if (!floor_like && world.y > -0.05 && world.y < 1.05 && kind != NEON) {
		float tight = smoothstep(0.0, 0.18, world.y);
		float broad = smoothstep(0.05, 0.98, world.y);
		float foot_ao = mix(0.60, 1.0, tight) * mix(0.78, 1.0, broad);
		occ *= foot_ao;
		vec3 foot_tint = mix(vec3(0.80, 0.83, 0.92), vec3(1.0), broad);
		col *= mix(vec3(0.74, 0.77, 0.87), vec3(1.0), tight) * foot_tint;
	}
	// Downward-facing undersides & eaves stay richly occluded and cool.
	if (kind != NEON && kind != GLASS) {
		float under_amt = smoothstep(0.15, 1.0, -facing.y);
		occ *= mix(1.0, 0.58, under_amt);
		col *= mix(vec3(1.0), vec3(0.76, 0.80, 0.90), under_amt);
	}

	// HDRI sky + street panorama IBL reflections on every non-chalk surface.
	vec3 world_eye = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	if (kind != GLASS && kind != NEON && kind != GRASS && dist < 60.0 && rough < 0.84) {
		float turned = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float slant = turned * turned;
		vec3 share = glint + (max(vec3(1.0 - rough), glint) - glint) * slant * slant * turned;
		vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 bounce = reflect(world_eye, world_n);
		vec2 round_about = vec2(atan(bounce.x, -bounce.z) / TAU + 0.5, 0.5 - asin(clamp(bounce.y, -1.0, 1.0)) / PI);
		vec3 street_seen = textureLod(street, round_about, 1.2 + rough * 5.2).rgb;
		vec3 sky_seen = hdri_sky(bounce, rough);
		// Blend street panorama (buildings below) with live HDRI sky (sky/sun above).
		vec3 seen = mix(street_seen, sky_seen, smoothstep(-0.08, 0.35, bounce.y) * 0.68 + 0.18);
		share *= (1.0 - smoothstep(38.0, 60.0, dist)) * (1.0 - smoothstep(0.74, 0.84, rough));
		col = col * (1.0 - 0.45 * metal) * (vec3(1.0) - share);
		shine = seen * share * occ;
	} else {
		col *= 1.0 - 0.25 * metal;
	}

	// Natural outline-free architectural & furniture edge definition:
	// Curvature micro-AO grounds cylindrical posts, railings, awnings, and trim seams;
	// subtle sunlit chamfer glints replace cartoon ink outlines on real box edges.
	vec2 pa = vec2(length(vec2(dFdx(at.x), dFdy(at.x))), length(vec2(dFdx(at.y), dFdy(at.y)))) + 1e-5;
	float side = clamp(dot(flat_normal, VIEW), 0.0, 1.0);
	float bend = fwidth(side) + 1e-4;
	bool is_ground = kind == ASPHALT || kind == PAVE || kind == SLAB || kind == GRASS;
	if (!is_ground && kind != NEON && kind != GLASS && kind != BARK && dist < 56.0) {
		float edge_fade = 1.0 - smoothstep(28.0, 56.0, dist);
		// Curvature micro-AO separates curved posts, planters, barrels, and overlapping architectural trims.
		vec3 dnx = dFdx(flat_normal);
		vec3 dny = dFdy(flat_normal);
		float curv = clamp(dot(dnx, dnx) + dot(dny, dny), 0.0, 1.0);
		float curv_ao = smoothstep(0.015, 0.24, curv) * edge_fade;
		occ *= 1.0 - 0.26 * curv_ao;
		col *= mix(vec3(1.0), vec3(0.82, 0.85, 0.93), curv_ao * 0.42);
		// Physical face-edge micro-chamfer catch + soft seam grounding on rectangular blocks & moldings.
		if (UV2.x > 0.06 && UV2.y > 0.06) {
			vec2 edge_d = min(at, UV2 - at);
			float d_min = min(edge_d.x, edge_d.y);
			float chamfer = (1.0 - smoothstep(0.004, 0.024 + px * 1.4, d_min)) * edge_fade;
			float sun_face = smoothstep(-0.15, 0.45, dot(facing, normalize(sun_dir))) * smoothstep(-0.35, 0.25, facing.y);
			// Lit upper chamfers catch a crisp subtle highlight; shaded edges softly ground into adjacent trim.
			col *= 1.0 + chamfer * (0.090 * sun_face - 0.072 * (1.0 - sun_face));
			rough = clamp(rough - chamfer * 0.12 * sun_face, 0.08, 1.0);
			float border_ao = (1.0 - smoothstep(0.0, min(0.10, min(UV2.x, UV2.y) * 0.26), d_min)) * edge_fade;
			occ *= 1.0 - 0.17 * border_ao * (1.0 - sun_face * 0.60);
		}
	}
	if (ink_range > 0.0 && dist < ink_range && (kind < ASPHALT || kind == STONE || kind == GLASS || kind == PANEL || kind == METAL || kind == CLAD)) {
		vec2 away = min(UV, 1.0 - UV) * UV2 / pa;
		float w = ink_width + 1.15 * (1.0 - smoothstep(4.0, 20.0, dist));
		vec2 room = smoothstep(vec2(3.0), vec2(9.0), UV2 / pa);
		vec2 stroke = (1.0 - smoothstep(vec2(w - 0.6), vec2(w + 0.5), away)) * room;
		float mark = max(stroke.x, stroke.y);
		if (UV2.x < 0.001) {
			mark = max(mark, 1.0 - smoothstep(w - 0.1, w + 0.9, side / bend));
			mark = max(mark, (1.0 - smoothstep(0.36, 0.43, side)) * step(0.005, bend));
		}
		mark *= 1.0 - smoothstep(ink_range * 0.22, ink_range, dist);
		col = mix(col, mix(col * 0.28, ink, 0.56), mark * 0.72);
		shine *= 1.0 - mark * 0.72;
	}

	// Engine 2.0 Atmospheric Mie Aerial Perspective & low-altitude coastal mist.
	// Starts past 42m so foreground & midground architecture stays crisp, rich, and saturated.
	float height_factor = mix(0.0034, 0.0020, smoothstep(1.0, 50.0, world.y));
	float air = (1.0 - exp(-max(dist - 42.0, 0.0) * height_factor)) * 0.82;
	float mie = pow(max(dot(world_eye, normalize(sun_dir)), 0.0), 4.0);
	vec3 air_col = mix(haze, vec3(0.96, 0.91, 0.80), mie * 0.48);
	float mist = (1.0 - smoothstep(-1.5, 8.0, world.y)) * smoothstep(48.0, 165.0, dist) * 0.08;
	air = clamp(air + mist * (1.0 - air), 0.0, 0.86);

	ALBEDO = col * (1.0 - air);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = (glow + shine) * (1.0 - air) + air_col * air + (kind == GLASS ? col * 0.12 * (1.0 - air) : vec3(0.0));
}

void light() {
	float turn = dot(NORMAL, LIGHT);
	// Preserve wide hardware PCF soft shadows (shadow_blur > 2.0) with a velvety penumbra transition.
	float open = smoothstep(0.04, 0.96, ATTENUATION);
	float w = max(fwidth(turn), 0.014);
	// Softly wrapped sunlight terminator instead of a harsh 1-pixel binary step.
	float lit = smoothstep(-0.04 - w, 0.14 + w, turn) * open;
	float mid = smoothstep(-0.48, 0.08, turn);

	// Directional HDRI sky & warm ground bounce inside shadowed areas, grounded by multi-scale AO.
	vec3 sky_fill = mix(vec3(0.56, 0.70, 0.96), vec3(0.76, 0.86, 1.04), mid) * (0.028 + 0.024 * max(facing.y, 0.0));
	float low = (1.0 - smoothstep(0.2, 7.5, world.y)) * (1.0 - abs(facing.y));
	vec3 ground_fill = vec3(0.042, 0.026, 0.010) * low * (0.65 + 0.75 * warmth);
	vec3 top_warm = mix(vec3(0.005, 0.012, 0.028), vec3(0.032, 0.022, 0.010), warmth) * max(facing.y, 0.0);
	vec3 shadow_bounce = (sky_fill + ground_fill + top_warm) * occ;

	// Warm atmospheric scattering right across the soft shadow penumbra edge.
	float penumbra = sin(open * PI) * smoothstep(-0.05, 0.25, turn);
	shadow_bounce += vec3(0.048, 0.024, 0.005) * penumbra;

	// Natural grazing silhouette separation on architectural forms and urban furniture (never applied to ground planes).
	bool is_ground = kind == ASPHALT || kind == PAVE || kind == SLAB || kind == GRASS;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = 1.0 - ndv;
	float edge_depth = is_ground ? 1.0 : (1.0 - pow(fresnel, 3.0) * (1.0 - lit * 0.72) * 0.20);
	float sun_rim = is_ground ? 0.0 : pow(fresnel, 3.4) * smoothstep(-0.10, 0.42, turn) * mix(0.15, 1.0, open) * (1.0 - rough * 0.65) * 0.12;

	// Crisp sunlit punch with stronger AO grounding in architectural recesses and furniture seams.
	float direct = lit * (0.27 + 0.24 * max(turn, 0.0)) * mix(0.64, 1.0, occ);
	DIFFUSE_LIGHT += ((direct + shadow_bounce * (1.0 - lit * 0.90)) * edge_depth + sun_rim) * LIGHT_COLOR;

	// Physically-inspired GGX microfacet sun specular highlight across all non-matte surfaces.
	if (lit > 0.01 && kind != NEON && rough < 0.95) {
		vec3 between = normalize(LIGHT + VIEW);
		float tight = rough * rough * rough * rough;
		float peak = clamp(dot(NORMAL, between), 0.0, 1.0);
		float spread = peak * peak * (tight - 1.0) + 1.0001;
		float reach = max(dot(LIGHT, between), 0.30);
		float hit = tight / (spread * spread * reach * reach * (rough * 4.0 + 2.0));
		SPECULAR_LIGHT += glint * (hit / (1.0 + hit * 0.05)) * 0.42 * lit * occ * LIGHT_COLOR;
	}
}
