shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Brush marks painted on a quad. kind: 0 ring, 1 crescent, 2 burst, 3 seal.
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform vec3 ink : source_color = vec3(0.12, 0.14, 0.25);
uniform float t : hint_range(0.0, 1.0) = 0.0;
uniform float turn = 0.0;

float bristle(float a) {
	return sin(a * 7.0 + turn) * 0.5 + sin(a * 17.0 - turn * 2.0) * 0.3 + sin(a * 41.0) * 0.2;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float r = length(p);
	float a = atan(p.y, p.x);
	float fill = -1.0;
	float heart = -1.0;
	if (kind == 0) {
		float outer = mix(0.15, 0.9, 1.0 - pow(1.0 - t, 3.0)) + sin(a * 5.0 + turn) * 0.015;
		float thick = 0.16 * (1.0 - t) * (1.0 + 0.35 * sin(a * 3.0 - turn));
		fill = thick * 0.5 - abs(r - outer + thick * 0.5);
		heart = fill - thick * 0.22;
	} else if (kind == 1) {
		// Sweep from one tip to the other, then thin out from the tail.
		float span = a / 1.9;
		float front = mix(-1.2, 1.3, smoothstep(0.0, 0.45, t));
		float tail = mix(-1.3, 1.2, smoothstep(0.35, 1.0, t));
		float body = clamp(1.0 - span * span, 0.0, 1.0);
		float gate = step(span, front) * smoothstep(tail - 0.05, tail + 0.5, span);
		float thick = 0.3 * body * gate * (1.0 + 0.15 * bristle(a * 2.0));
		fill = thick * 0.5 - abs(r - 0.82 + thick * 0.5);
		if (abs(span) > 1.0) fill = -1.0;
		heart = fill - thick * 0.2;
	} else if (kind == 2) {
		float spikes = pow(abs(cos(a * 4.5 + turn)), 3.0) * 0.55 + pow(abs(cos(a * 6.5 - turn)), 8.0) * 0.4;
		float grow = 1.0 - pow(1.0 - min(t * 2.5, 1.0), 3.0);
		float edge = (0.3 + 0.62 * spikes) * grow;
		float hole = smoothstep(0.35, 1.0, t) * 1.05;
		fill = min(edge - r, r - hole);
		heart = min(edge * 0.62 - r, r - hole);
	} else {
		float spiral = abs(fract(r * 3.2 - a / TAU + turn * 0.1) - 0.5) - 0.24;
		fill = max(0.05 - abs(r - 0.9), min(spiral * 0.3, 0.72 - r));
		fill -= smoothstep(0.75, 1.0, t);
		heart = -1.0;
	}
	float w = fwidth(r) + 0.002;
	float shape = smoothstep(-w, w, fill);
	if (shape < 0.01) discard;
	float line = kind == 3 ? 1.0 : smoothstep(0.018, 0.018 + w * 2.0, fill);
	ALBEDO = mix(ink, mix(tint, core, smoothstep(0.0, w * 2.0, heart)), line);
	ALPHA = shape;
}
