shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
// The town as the water sees it: same meshes, two flat tones and the same air. Nothing below the surface.
uniform float level = -1.5;
uniform vec3 haze : source_color = vec3(0.706, 0.878, 0.949);
varying vec3 world;
varying vec3 facing;
varying flat int kind;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	kind = int(COLOR.a * 255.0 + 0.5);
}

void fragment() {
	if (world.y < level + 0.03) {
		discard;
	}
	vec3 col = COLOR.rgb;
	if (kind == 7) {
		vec2 at = UV * UV2;
		col = mix(vec3(0.08, 0.15, 0.20), vec3(0.22, 0.38, 0.47), step(0.5, fract((at.x + at.y * 0.55) / 2.3)));
	}
	// Sun direction of Toon.add_daylight.
	float lit = smoothstep(0.0, 0.08, dot(facing, vec3(0.369, 0.819, 0.439)));
	col *= kind == 11 ? vec3(1.2) : mix(vec3(0.46, 0.50, 0.62), vec3(0.98, 0.93, 0.84), lit);
	float air = (1.0 - exp(-max(length(VERTEX) - 34.0, 0.0) * mix(0.0044, 0.0030, smoothstep(2.0, 45.0, world.y)))) * 0.86;
	ALBEDO = mix(col, haze, air);
}
