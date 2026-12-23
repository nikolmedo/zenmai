shader_type spatial;
render_mode cull_back, specular_disabled;
// Painted world surfaces in hard light steps. COLOR.a = material id, UV/UV2 = place on
// the face and its size in metres, so ink follows every edge without a second pass.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 ink : source_color = vec3(0.169, 0.141, 0.188);
uniform vec3 haze : source_color = vec3(0.706, 0.878, 0.949);
uniform float ink_width = 0.8;
uniform float ink_range = 60.0;
varying vec3 world;
varying vec3 facing;
varying flat int kind;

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

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	kind = int(COLOR.a * 255.0 + 0.5);
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Coverage of a line of `width` metres at distance d from its centre.
float line(float d, float width, float px) {
	return (1.0 - smoothstep(width * 0.5, width * 0.5 + px, d)) * clamp(width / px, 0.0, 1.0);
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

vec3 glass_colour(vec2 at, vec2 size, vec3 eye, vec3 n, float px) {
	vec3 bounce = reflect(eye, n);
	vec2 room = at + vec2(dot(eye.xz, vec2(-n.z, n.x)), eye.y) * 0.55;
	float cell = hash(floor(world.xz * 0.31) + floor(world.y * 0.33));
	vec3 inside = mix(vec3(0.035, 0.065, 0.095), vec3(0.075, 0.13, 0.17), step(size.y * 0.5, at.y));
	inside += vec3(0.30, 0.19, 0.08) * step(length((room - size * vec2(0.5, 0.75)) * vec2(0.7, 1.6)), 0.5) * step(0.5, cell) * step(size.x, 2.5) * step(size.y, 2.2);
	vec3 sky = mix(vec3(0.42, 0.62, 0.72), vec3(0.12, 0.34, 0.52), step(0.35, bounce.y));
	float cloud = texture(grain, bounce.xz / (abs(bounce.y) + 0.45) * 0.16 + at * 0.03).r;
	sky = mix(sky, vec3(0.74, 0.84, 0.90), step(0.55, cloud) * 0.7);
	vec3 col = mix(inside, sky, 0.24 + 0.5 * pow(1.0 - abs(dot(eye, n)), 3.0));
	float slope = fract((at.x + at.y * 0.55) / 2.3 + cell);
	col += vec3(0.10, 0.15, 0.17) * (step(0.20, slope) - step(0.36, slope) + step(0.41, slope) - step(0.45, slope));
	// Ribbon windows carry their own frames.
	if (size.x > 2.5) {
		float n_bars = floor(size.x / 1.25);
		float w = size.x / n_bars;
		float bar = max(line(abs(fract(at.x / w + 0.5) - 0.5) * w, 0.09, px), line(abs(at.y - size.y * 0.7), 0.07, px));
		col = mix(col, vec3(0.075, 0.08, 0.09), bar);
	}
	return col;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float dist = length(VERTEX);
	bool floor_like = abs(facing.y) > 0.7;
	vec2 p = floor_like ? world.xz : vec2(dot(world.xz, normalize(vec2(-facing.z, facing.x) + vec2(1e-5))), world.y);
	float px = max(length(dFdx(p)), length(dFdy(p))) + 1e-5;
	vec2 at = UV * UV2;
	float near = 1.0 - smoothstep(0.025, 0.09, px);
	vec3 glow = vec3(0.0);

	if (kind == GLASS) {
		col = glass_colour(at, UV2, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), facing, px);
	} else if (kind == NEON) {
		glow = col * 1.3;
		col *= 0.2;
	} else if (kind == TOWER) {
		float f = fract(at.y / 3.4);
		float w = px / 3.4;
		float band = smoothstep(0.34 - w, 0.34 + w, f) * (1.0 - smoothstep(0.84 - w, 0.84 + w, f));
		float bay = floor(at.x / 1.7);
		float tint = hash(vec2(bay, floor(at.y / 3.4)) + floor(world.xz * 0.02));
		vec3 pane = mix(vec3(0.10, 0.20, 0.28), vec3(0.24, 0.42, 0.52), step(0.6, tint));
		pane = mix(pane, muted(col, 0.5) * 0.6, line(abs(fract(at.x / 1.7) - 0.5) * 1.7, 0.16, px) * (1.0 - smoothstep(0.2, 0.7, px)));
		col = mix(muted(col, 0.6), pane, band * step(1.0, at.x) * step(1.0, UV2.x - at.x));
	} else if (kind == PAVE) {
		vec2 b = bond(p.yx, 0.62, 0.31);
		col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.20 * near;
		col = mix(col, col * vec3(0.92, 0.80, 0.74), step(0.82, b.y) * near);
		col *= 1.0 - 0.42 * line(b.x, 0.022, px);
	} else if (kind == SLAB) {
		vec2 b = bond(p, 1.2, 1.2);
		col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.10;
		col *= 1.0 - 0.40 * line(b.x, 0.026, px);
	} else if (kind == ASPHALT) {
		float mend = step(0.88, hash(floor(p / vec2(3.1, 2.3))));
		col *= 1.0 - 0.07 * mend;
		// Brushed washes in two flat steps, long strokes over broad pools.
		float pool = texture(grain, p * 0.013 + 0.3).r;
		float stroke = texture(grain, vec2(p.x * 0.024 + p.y * 0.01, p.y * 0.12)).r;
		float soft = 0.012 + px * 0.05;
		col *= mix(vec3(0.93, 0.945, 0.985), vec3(1.035, 1.02, 0.99), smoothstep(0.5 - soft, 0.5 + soft, pool));
		col *= 1.0 + 0.045 * (smoothstep(0.56 - soft, 0.56 + soft, stroke) - smoothstep(0.44 + soft, 0.44 - soft, stroke)) * (1.0 - smoothstep(35.0, 70.0, dist));
		if (dist < 30.0) {
			float vein = texture(grain, p * 0.05).r;
			float crack = 1.0 - smoothstep(0.0, 0.003 + px * 0.05, abs(vein - 0.5));
			col *= 1.0 - 0.32 * crack * step(0.80, hash(floor(p / 6.0))) * near;
		}
	} else if (kind == GRASS) {
		float g = texture(grain, p * 0.16).r;
		col = muted(col, 0.72) * (0.88 + 0.06 * smoothstep(0.47, 0.49, g) + 0.05 * smoothstep(0.55, 0.57, g));
	} else if (kind == STONE) {
		col = muted(col, 0.12) * 0.90;
		if (!floor_like) {
			// Waterline and moss in flat steps.
			float g = texture(grain, p * vec2(0.11, 0.05)).r;
			col = mix(col, col * vec3(0.72, 0.78, 0.62), step(world.y, -0.85 + (g - 0.5) * 1.6));
			// Formwork joints and tie holes instead of stains.
			vec2 cell = fract(p / vec2(2.4, 1.2));
			vec2 e = min(cell, 1.0 - cell) * vec2(2.4, 1.2);
			col *= 1.0 - 0.16 * line(min(e.x, e.y), 0.02, px) * near;
			vec2 tie = (abs(cell - 0.5) - vec2(0.25, 0.22)) * vec2(2.4, 1.2);
			col *= 1.0 - 0.22 * step(length(tie), 0.035) * near;
		}
	} else if (kind == PLASTER || kind == BRICK || kind == PANEL) {
		col = muted(col, kind == BRICK ? 0.80 : 0.58) * 0.93;
		col *= mix(vec3(0.91, 0.93, 0.98), vec3(1.0), smoothstep(0.0, 6.0, world.y));
		if (dist < 60.0) {
			float storey = fract((world.y - 3.38) / 3.05);
			float drip = textureLod(grain, vec2(p.x * 0.42, p.y * 0.03), max(0.0, log2(px * 110.0))).r;
			// Repainted patches: broad, two-step and slightly warmer or cooler.
			float wash = texture(grain, p * vec2(0.030, 0.041) + facing.x * 0.3).r;
			float brush = texture(grain, vec2(p.x * 0.16, p.y * 0.035) + 0.5).r;
			col *= mix(vec3(0.945, 0.955, 0.985), vec3(1.025, 1.01, 0.985), smoothstep(0.485, 0.515, wash));
			col *= 1.0 + 0.035 * smoothstep(0.55, 0.575, brush) * near;
			col *= 1.0 - 0.055 * smoothstep(0.60, 0.62, drip) * step(0.45, storey) * (1.0 - smoothstep(40.0, 60.0, dist));
		}
		if (kind == BRICK) {
			vec2 b = bond(p, 0.46, 0.155);
			col *= 1.0 + (floor(b.y * 4.0) / 3.0 - 0.5) * 0.24 * near;
			col *= 1.0 - 0.34 * line(b.x, 0.018, px) * near;
		} else if (kind == PANEL) {
			vec2 q = p / vec2(1.6, 1.0167) + vec2(0.0, -0.32);
			vec2 e = min(fract(q), 1.0 - fract(q)) * vec2(1.6, 1.0167);
			col *= 1.0 + (hash(floor(q)) - 0.5) * 0.05;
			col *= 1.0 - 0.36 * line(min(e.x, e.y), 0.02, px);
		}
	} else if (kind == WOOD) {
		vec2 c = UV2.x > UV2.y ? at : at.yx;
		float fibre = texture(grain, vec2(c.x * 0.22 + world.y, c.y * 2.6 + world.x * 0.3)).r;
		col = muted(col, 0.8) * (1.0 + (smoothstep(0.50, 0.52, fibre) - 0.5) * 0.08 * near);
	}

	// Ink: one line from each face of a shared edge; thin parts fade before clogging.
	vec2 pa = vec2(length(vec2(dFdx(at.x), dFdy(at.x))), length(vec2(dFdx(at.y), dFdy(at.y)))) + 1e-5;
	float side = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bend = fwidth(side) + 1e-4;
	if (dist < ink_range && (kind < ASPHALT || kind == STONE || kind == GLASS || kind == PANEL)) {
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
	}
	// Air: distant faces drift to sky blue.
	float air = (1.0 - exp(-max(dist - 45.0, 0.0) * 0.0032)) * 0.86;
	ALBEDO = col * (1.0 - air);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = glow * (1.0 - air) + haze * air + (kind == GLASS ? col * 0.18 * (1.0 - air) : vec3(0.0));
}

void light() {
	float turn = dot(NORMAL, LIGHT);
	float open = smoothstep(0.4, 0.6, ATTENUATION);
	float w = max(fwidth(turn), 0.002);
	float lit = smoothstep(0.04 - w, 0.04 + w, turn) * open;
	float mid = smoothstep(-0.45 - w, -0.45 + w, turn);
	DIFFUSE_LIGHT += (lit * 0.30 + mid * 0.03) * LIGHT_COLOR;
}
