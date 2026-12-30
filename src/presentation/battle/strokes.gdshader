shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Flat drawn shapes on a quad: hard two-tone fill inside a charcoal line.
// kind: 0 ring, 1 slash, 2 impact star, 3 seal, 4 smoke, 5 needle flash.
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform vec3 ink : source_color = vec3(0.169, 0.141, 0.188);
uniform float t : hint_range(0.0, 1.0) = 0.0;
uniform float turn = 0.0;

float hash(float n) {
	return fract(sin(n * 12.9898 + floor(turn * 7.0)) * 43758.5453);
}

// Distance inside a star whose points all differ in length.
float star(vec2 p, float points, float valley, float reach) {
	float a = (atan(p.y, p.x) + turn) / TAU * points;
	float i = floor(a);
	float f = fract(a);
	float tip = reach * (0.62 + 0.38 * hash(mod(i, points)));
	return mix(tip, valley, abs(f - 0.5) * 2.0) - length(p);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float r = length(p);
	float a = atan(p.y, p.x);
	float fill = -1.0;
	float heart = -1.0;
	float rim = 0.02;
	if (kind == 0) {
		float outer = mix(0.2, 0.95, 1.0 - pow(1.0 - t, 3.0));
		float thick = 0.17 * (1.0 - t) * (0.75 + 0.25 * sin(a * 2.0 + turn));
		fill = thick * 0.5 - abs(r - outer + thick * 0.5);
		heart = fill - thick * 0.24;
	} else if (kind == 1) {
		// Crescent: a disc with a shifted disc cut out, so both tips are needles.
		// Squashed sideways, it reads as a blade's path and not as a hoop. It opens nearly complete so hit-stop shows it.
		p.x = p.x * 1.75 + 0.28;
		r = length(p);
		a = atan(p.y, p.x);
		float close = smoothstep(0.30, 1.0, t);
		float outer = 0.94 - r;
		vec2 bite = vec2(mix(-0.21, -0.08, close), mix(0.0, 0.05, close));
		float inner = length(p - bite) - mix(0.90, 1.0, close);
		fill = min(outer, inner);
		float front = mix(0.9, 2.3, smoothstep(0.0, 0.2, t));
		fill = min(fill, (front - a) * 0.4);
		heart = min(inner - 0.035, outer - 0.085);
	} else if (kind == 2) {
		float grow = 0.72 + 0.28 * min(t * 4.0, 1.0);
		float gone = smoothstep(0.45, 1.0, t);
		fill = min(star(p, 11.0, 0.40 * grow, 0.98 * grow), r - gone * 1.0);
		heart = min(star(p, 11.0, 0.22 * grow, 0.62 * grow), r - gone * 1.0 - 0.03);
	} else if (kind == 4) {
		// Round billows that shrink away; light comes from the upper left.
		float cloud = -1.0;
		float lit = -1.0;
		float grow = 1.0 - pow(1.0 - min(t * 2.2, 1.0), 2.0);
		float gone = smoothstep(0.5, 1.0, t);
		for (int i = 0; i < 6; i++) {
			float b = float(i) * 1.047 + turn;
			vec2 at = vec2(cos(b), sin(b) * 0.8) * (i == 0 ? 0.0 : 0.42) * grow * (1.0 - gone * 0.75);
			float size = (0.30 + 0.16 * hash(float(i))) * grow * (1.0 - gone * gone);
			cloud = max(cloud, size - length(p - at));
			lit = max(lit, size * 0.80 - length(p - at - vec2(-0.09, 0.13) * grow));
		}
		fill = cloud - 0.02;
		heart = min(lit, fill - 0.02);
		rim = 0.028;
	} else if (kind == 5) {
		// Four long needles and a small bright heart.
		float grow = 0.7 + 0.3 * min(t * 5.0, 1.0);
		float thin = 0.075 * (1.0 - smoothstep(0.2, 1.0, t));
		vec2 q = abs(p);
		float cross_a = thin * (1.0 - q.x / (0.98 * grow + 0.001)) - q.y;
		float cross_b = thin * (1.0 - q.y / (0.62 * grow + 0.001)) - q.x;
		fill = max(cross_a, cross_b);
		heart = fill - 0.012;
		rim = 0.0;
	} else {
		float spiral = abs(fract(r * 3.2 - a / TAU + turn * 0.1) - 0.5) - 0.24;
		fill = max(0.05 - abs(r - 0.9), min(spiral * 0.3, 0.72 - r));
		fill -= smoothstep(0.75, 1.0, t);
		rim = 0.0;
	}
	float w = max(fwidth(r), 0.004);
	float shape = smoothstep(-w * 1.4, w * 1.4, fill);
	if (shape < 0.01) discard;
	if (kind == 4) {
		// Soft volumetric 3D smoke puffs with sunlit crest and cool shaded base, zero charcoal outline.
		float lit_amt = smoothstep(-0.08, 0.12, heart);
		vec3 shadow_puff = tint * vec3(0.74, 0.78, 0.88);
		ALBEDO = mix(shadow_puff, core, lit_amt);
		ALPHA = shape * smoothstep(0.0, 0.06, fill);
	} else {
		// Clean luminous energy slashes, shockwaves, and impact stars without black cartoon outlines.
		float hot = smoothstep(-0.015, max(0.04, w * 2.5), heart);
		float glow_edge = smoothstep(0.0, max(rim * 1.6, 0.03), fill);
		ALBEDO = mix(tint * 0.92, mix(tint, core, hot), glow_edge);
		ALPHA = shape;
	}
}
