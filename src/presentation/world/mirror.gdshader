shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
// Engine 2.0 Planar Reflection Town Shader:
// Renders the reflected city above WATER_Y with synchronized sun lighting, HDRI sky bounce,
// reflective windows, luminous neon accents, and matching Mie aerial perspective.
uniform float level = -1.5;
uniform vec3 sun_dir = vec3(0.4155, 0.6691, 0.6161);
uniform vec3 haze : source_color = vec3(0.588, 0.800, 0.894);
varying vec3 world;
varying vec3 facing;
varying flat int kind;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	kind = int(COLOR.a * 255.0 + 0.5);
}

void fragment() {
	if (world.y < level + 0.02) {
		discard;
	}
	vec3 col = COLOR.rgb;
	vec3 sdir = normalize(sun_dir);
	if (kind == 7) {
		vec2 at = UV * UV2;
		vec3 sky_pane = mix(vec3(0.18, 0.36, 0.54), vec3(0.48, 0.74, 0.92), smoothstep(0.0, 1.0, fract((at.x + at.y * 0.52) / 2.6)));
		col = mix(vec3(0.08, 0.15, 0.22), sky_pane, 0.68);
	}
	float ndl = dot(facing, sdir);
	float lit = smoothstep(-0.08, 0.22, ndl);
	// Hemisphere sky + warm sunlit face shading matching city.gdshader.
	vec3 shade_col = mix(vec3(0.44, 0.50, 0.66), vec3(0.56, 0.64, 0.78), max(facing.y, 0.0));
	vec3 sun_col = vec3(1.04, 0.97, 0.86) * (0.90 + 0.18 * max(ndl, 0.0));
	// Ground/waterline contact AO at the base of reflected walls.
	float foot_ao = mix(0.76, 1.0, smoothstep(level, level + 1.4, world.y));
	col *= kind == 11 ? vec3(1.45) : mix(shade_col, sun_col, lit) * foot_ao;

	// Matching Mie aerial perspective in the reflection.
	float dist = length(VERTEX);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	float air = (1.0 - exp(-max(dist - 42.0, 0.0) * mix(0.0034, 0.0020, smoothstep(1.0, 50.0, world.y)))) * 0.82;
	float mie = pow(max(dot(eye, sdir), 0.0), 4.0);
	vec3 air_col = mix(haze, vec3(0.96, 0.91, 0.80), mie * 0.48);
	ALBEDO = mix(col, air_col, air);
}
