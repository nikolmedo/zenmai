shader_type sky;
// Summer noon gradient plus a baked cloud panorama (r: light, g: coverage).
uniform sampler2D clouds : repeat_enable, filter_linear;
uniform vec3 zenith : source_color = vec3(0.10, 0.47, 0.83);
uniform vec3 middle : source_color = vec3(0.32, 0.76, 0.94);
uniform vec3 horizon : source_color = vec3(0.83, 0.96, 0.95);
uniform vec3 cloud_light : source_color = vec3(1.0, 0.995, 0.97);
uniform vec3 cloud_mid : source_color = vec3(0.80, 0.88, 0.97);
uniform vec3 cloud_dark : source_color = vec3(0.62, 0.71, 0.91);

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 col = mix(horizon, middle, smoothstep(0.0, 0.22, up));
	col = mix(col, zenith, smoothstep(0.15, 0.85, up));
	float lat = asin(clamp(EYEDIR.y, -1.0, 1.0)) / radians(60.0);
	if (lat > 0.0 && lat < 1.0) {
		vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5 + TIME * 0.00025, 1.0 - lat);
		vec4 c = textureLod(clouds, uv, 0.0);
		vec3 tone = mix(cloud_dark, cloud_mid, smoothstep(0.18, 0.42, c.r));
		tone = mix(tone, cloud_light, smoothstep(0.48, 0.66, c.r));
		tone = mix(horizon, tone, smoothstep(0.0, 0.16, lat) * 0.6 + 0.4);
		col = mix(col, tone, c.g);
	}
	COLOR = col;
}
