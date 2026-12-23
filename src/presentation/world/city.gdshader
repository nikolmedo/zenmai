shader_type spatial;
render_mode cull_back, specular_disabled;
// Painted world surfaces. COLOR.a = material id, UV/UV2 = place on the face and its
// size in metres, so ink follows every edge without a second pass.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 ink : source_color = vec3(0.10, 0.11, 0.22);
uniform float ink_width = 1.15;
uniform float ink_range = 46.0;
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

vec3 glass_colour(vec2 at, vec2 size, vec3 eye, vec3 n, float g) {
	vec3 bounce = reflect(eye, n);
	// Dim room with a shelf line and a warm lamp glow, shifted by the view for depth.
	vec2 room = at + vec2(dot(eye.xz, vec2(-n.z, n.x)), eye.y) * 0.55;
	float cell = hash(floor(world.xz * 0.31) + floor(world.y * 0.33));
	vec3 inside = mix(vec3(0.030, 0.075, 0.16), vec3(0.075, 0.17, 0.27), clamp(at.y / max(size.y, 0.1), 0.0, 1.0));
	float shelf = step(0.8, fract(room.y * 1.35)) * step(0.35, fract(room.x * 0.9 + cell));
	inside = mix(inside, vec3(0.16, 0.13, 0.15), shelf * 0.55);
	inside += vec3(0.34, 0.20, 0.07) * smoothstep(0.75, 0.1, length((room - size * vec2(0.5, 0.72)) * vec2(0.8, 1.3))) * step(0.45, cell);
	float up = clamp(bounce.y * 1.4 + 0.25, 0.0, 1.0);
	vec3 sky = mix(vec3(0.62, 0.86, 0.93), vec3(0.10, 0.42, 0.78), up);
	float cloud = texture(grain, bounce.xz / (abs(bounce.y) + 0.45) * 0.16 + at * 0.03).r;
	sky = mix(sky, vec3(0.93, 0.96, 1.0), smoothstep(0.54, 0.60, cloud) * 0.7);
	float fresnel = 0.20 + 0.55 * pow(1.0 - abs(dot(eye, n)), 3.0);
	vec3 col = mix(inside, sky, fresnel);
	float slope = fract((at.x + at.y * 0.55) / 1.9 + cell);
	col += vec3(0.20, 0.27, 0.30) * (step(0.20, slope) - step(0.38, slope) + (step(0.43, slope) - step(0.47, slope))) * 0.55;
	return col * mix(0.82, 1.05, g);
}

void fragment() {
	vec3 col = COLOR.rgb;
	float dist = length(VERTEX);
	bool floor_like = abs(facing.y) > 0.7;
	vec2 p = floor_like ? world.xz : vec2(dot(world.xz, normalize(vec2(-facing.z, facing.x) + vec2(1e-5))), world.y);
	float px = max(length(dFdx(p)), length(dFdy(p))) + 1e-5;
	float g = texture(grain, p * 0.085).r;
	bool speckled = kind == PLASTER || kind == ASPHALT || kind == PAVE || kind == STONE || kind == GRASS;
	float f = speckled && dist < 36.0 ? textureLod(grain, p * 0.6 + 0.37, max(0.0, log2(px * 154.0))).r : 0.5;
	float wash = smoothstep(0.42, 0.50, g) * 0.5 + smoothstep(0.55, 0.62, g) * 0.5;
	vec2 at = UV * UV2;

	if (kind == GLASS) {
		vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		col = glass_colour(at, UV2, eye, facing, g);
	} else if (kind != PLAIN) {
		col *= 0.965 + 0.07 * wash;
		if (dist < 60.0 && (kind == PLASTER || kind == BRICK || kind == PANEL)) {
			// Rain marks hang from each storey band.
			float storey = fract((world.y - 3.38) / 3.05);
			float drip = textureLod(grain, vec2(p.x * 0.55, p.y * 0.035), max(0.0, log2(px * 140.0))).r;
			col *= 1.0 - 0.20 * smoothstep(0.52, 0.66, drip) * (1.0 - smoothstep(40.0, 60.0, dist)) * smoothstep(0.25, 0.95, storey);
			col *= mix(vec3(0.90, 0.91, 1.04), vec3(1.045, 1.01, 0.95), clamp(world.y / 11.0, 0.0, 1.0));
		}
		if (kind == PLASTER) {
			float chip = smoothstep(0.66, 0.68, f) * smoothstep(0.56, 0.62, g);
			col = mix(col, col * vec3(0.86, 0.84, 0.90), chip * 0.8);
			float rim = smoothstep(0.645, 0.66, f) * (1.0 - smoothstep(0.66, 0.675, f)) * smoothstep(0.56, 0.62, g);
			col = mix(col, col * 0.62, rim * (1.0 - smoothstep(0.02, 0.06, px)));
		} else if (kind == BRICK) {
			vec2 q = p / vec2(0.46, 0.155);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 id = floor(q);
			vec2 e = min(fract(q), 1.0 - fract(q)) * vec2(0.46, 0.155);
			float near = 1.0 - smoothstep(0.02, 0.07, px);
			float h = hash(id);
			col *= 1.0 + (h - 0.5) * 0.22 * near;
			col = mix(col, col * vec3(1.22, 1.12, 1.02), step(0.9, h) * near * 0.6);
			float joint = line(min(e.x, e.y), 0.02, px);
			col = mix(col, col * vec3(0.66, 0.62, 0.74), joint * near * (0.45 + 0.55 * wash));
		} else if (kind == PANEL) {
			vec2 q = p / vec2(1.6, 1.0167) + vec2(0.0, -0.32);
			vec2 e = min(fract(q), 1.0 - fract(q)) * vec2(1.6, 1.0167);
			col *= 1.0 + (hash(floor(q)) - 0.5) * 0.07;
			col = mix(col, col * vec3(0.62, 0.62, 0.74), line(min(e.x, e.y), 0.022, px) * 0.8);
		} else if (kind == WOOD) {
			vec2 c = UV2.x > UV2.y ? at : at.yx;
			float fibre = texture(grain, vec2(c.x * 0.22 + world.y, c.y * 2.6 + world.x * 0.3)).r;
			float near = 1.0 - smoothstep(0.01, 0.05, px);
			col *= 1.0 + (fibre - 0.5) * 0.42 * near;
			col = mix(col, col * 0.66, (smoothstep(0.60, 0.63, fibre) - smoothstep(0.65, 0.68, fibre)) * near * 0.7);
		} else if (kind == ASPHALT && dist < 30.0) {
			float mend = step(0.86, hash(floor(p * 0.55)));
			col *= 1.0 - 0.055 * mend;
			float vein = texture(grain, p * 0.055 + (f - 0.5) * 0.035).r;
			float crack = 1.0 - smoothstep(0.0, 0.0045 + px * 0.05, abs(vein - 0.5));
			col = mix(col, col * 0.62, crack * smoothstep(0.50, 0.60, g) * (1.0 - smoothstep(0.02, 0.05, px)));
		} else if (kind == PAVE || kind == STONE) {
			col *= 1.0 + (f - 0.5) * 0.12;
			float chip = smoothstep(0.60, 0.62, f);
			col *= 1.0 - 0.10 * chip * (1.0 - smoothstep(0.01, 0.05, px));
			if (kind == STONE && !floor_like) {
				col = mix(col, col * vec3(0.62, 0.78, 0.72), smoothstep(-0.7, -1.5, world.y) * (0.5 + 0.5 * wash));
			}
		} else if (kind == GRASS) {
			col *= 0.93 + 0.16 * smoothstep(0.44, 0.52, f);
			col = mix(col, col * vec3(1.16, 1.08, 0.72), smoothstep(0.56, 0.6, g) * 0.5);
		}
	}

	// Ink: two lines per shared edge, one from each face; thin parts fade before clogging.
	vec2 pa = vec2(length(vec2(dFdx(at.x), dFdy(at.x))), length(vec2(dFdx(at.y), dFdy(at.y)))) + 1e-5;
	float side = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bend = fwidth(side) + 1e-4;
	if (dist < ink_range && kind != ASPHALT && kind != GRASS && kind != PLAIN) {
		vec2 away = min(UV, 1.0 - UV) * UV2 / pa;
		vec2 room = smoothstep(vec2(2.5), vec2(8.0), UV2 / pa);
		vec2 stroke = (1.0 - smoothstep(vec2(ink_width - 0.6), vec2(ink_width + 0.5), away)) * room;
		float mark = max(stroke.x, stroke.y);
		if (UV2.x < 0.001) {
			mark = max(mark, 1.0 - smoothstep(0.9, 2.0, side / bend));
		}
		mark *= 1.0 - smoothstep(ink_range * 0.35, ink_range, dist);
		if (kind == PAVE) {
			col = mix(col, col * vec3(0.70, 0.66, 0.76), mark * 0.75);
		} else {
			col = mix(col, mix(col * 0.22, ink, 0.7), mark * 0.88);
		}
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = kind == GLASS ? col * 0.22 : col * pow(1.0 - side, 4.0) * 0.08;
}

void light() {
	float lit = smoothstep(0.0, 0.06, dot(NORMAL, LIGHT)) * smoothstep(0.2, 0.8, ATTENUATION);
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * 0.26;
}
