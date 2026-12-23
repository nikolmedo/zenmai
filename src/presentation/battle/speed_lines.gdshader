shader_type canvas_item;
// Drawn focus lines: needles from the screen edge towards the blow. Pale ones lead, a few are ink so they read over a bright sky.
uniform vec2 centre = vec2(0.5);
uniform float aspect = 1.78;
uniform float power = 1.0;
uniform float roll = 0.0;
uniform float t : hint_range(0.0, 1.0) = 0.0;
uniform vec3 pale : source_color = vec3(0.97, 1.0, 1.0);
uniform vec3 ink : source_color = vec3(0.169, 0.141, 0.188);

float hash(float n) {
	return fract(sin(n * 78.233 + roll) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - centre) * vec2(aspect, 1.0);
	float r = length(p);
	float cell = (atan(p.y, p.x) / TAU + 0.5) * 96.0;
	float i = mod(floor(cell), 96.0);
	float beat = floor(t * 4.0);
	float pick = hash(i + beat * 31.0);
	float start = 0.42 + 0.34 * hash(i * 1.7 + beat * 13.0) + t * 0.35;
	float width = 0.42 * clamp((r - start) * 2.2, 0.0, 1.0);
	float off = abs(fract(cell) - 0.5);
	float w = fwidth(cell);
	w = w > 1.0 ? 0.02 : w;
	float line = step(1.0 - 0.55 * power, pick) * (1.0 - smoothstep(width - w, width + w, off)) * step(start, r);
	COLOR = vec4(mix(pale, ink, step(0.86, hash(i * 3.1 + beat))), line * 0.82 * (1.0 - t * t));
}
