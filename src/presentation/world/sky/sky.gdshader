shader_type sky;
// Luminous anime summer sky: deep cerulean zenith, warm horizon glow and crisp cumulus clouds.
uniform sampler2D clouds : repeat_enable, filter_linear;
uniform vec3 zenith : source_color = vec3(0.20, 0.49, 0.84);
uniform vec3 middle : source_color = vec3(0.44, 0.72, 0.94);
uniform vec3 horizon : source_color = vec3(0.78, 0.91, 0.97);
uniform vec3 cloud_light : source_color = vec3(1.03, 1.01, 0.98);
uniform vec3 cloud_mid : source_color = vec3(0.82, 0.90, 0.98);
uniform vec3 cloud_dark : source_color = vec3(0.56, 0.70, 0.88);

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 col = mix(horizon, middle, smoothstep(0.0, 0.20, up));
	col = mix(col, zenith, smoothstep(0.14, 0.82, up));
	// Soft warm atmospheric glow toward the sun direction.
	vec3 sun_dir = normalize(vec3(-0.415, 0.669, -0.616));
	float sun_dot = max(dot(EYEDIR, sun_dir), 0.0);
	col += vec3(0.18, 0.13, 0.06) * pow(sun_dot, 5.0) * (1.0 - up * 0.5);
	col += vec3(0.35, 0.28, 0.16) * pow(sun_dot, 36.0);
	float lat = asin(clamp(EYEDIR.y, -1.0, 1.0)) / radians(64.0);
	if (lat > 0.0 && lat < 1.0) {
		vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5 + TIME * 0.00025, 1.0 - lat);
		vec4 c = textureLod(clouds, uv, 0.0);
		vec3 tone = mix(cloud_dark, cloud_mid, smoothstep(0.27, 0.32, c.r));
		tone = mix(tone, cloud_light, smoothstep(0.50, 0.55, c.r));
		// Sun-facing cloud rims catch a warm highlight.
		tone += vec3(0.09, 0.07, 0.03) * pow(sun_dot, 3.0) * smoothstep(0.45, 0.65, c.r);
		tone = mix(horizon, tone, smoothstep(0.0, 0.14, lat) * 0.65 + 0.35);
		col = mix(col, tone, smoothstep(0.22, 0.55, c.g) * max(c.g, 0.0));
	}
	COLOR = col;
}
