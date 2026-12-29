shader_type sky;
// Engine 2.0 HDRI atmospheric sky: physically-inspired Rayleigh/Mie scattering, crisp HDR solar disk & aureole,
// volumetric-lit summer cumulus with silver lining, and high-altitude procedural cirrus wisps.
uniform sampler2D clouds : repeat_enable, filter_linear;
uniform vec3 sun_dir = vec3(0.4155, 0.6691, 0.6161);
uniform vec3 zenith : source_color = vec3(0.07, 0.26, 0.68);
uniform vec3 middle : source_color = vec3(0.24, 0.56, 0.88);
uniform vec3 horizon : source_color = vec3(0.62, 0.81, 0.92);
uniform vec3 ground_bounce : source_color = vec3(0.22, 0.30, 0.38);
uniform vec3 cloud_light : source_color = vec3(1.12, 1.04, 0.92);
uniform vec3 cloud_mid : source_color = vec3(0.66, 0.77, 0.90);
uniform vec3 cloud_dark : source_color = vec3(0.32, 0.45, 0.68);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm3(vec2 p) {
	float v = vnoise(p) * 0.54;
	p = p * 2.07 + vec2(17.3, 9.1);
	v += vnoise(p) * 0.30;
	p = p * 2.13 + vec2(5.7, 23.4);
	v += vnoise(p) * 0.16;
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sdir = normalize(sun_dir);
	float up = max(dir.y, 0.0);
	float sun_dot = max(dot(dir, sdir), 0.0);

	// Rayleigh optical depth approximation: rich cerulean zenith melting into luminous coastal mist at the horizon.
	float rayleigh_t = pow(1.0 - up, 2.6);
	vec3 col = mix(zenith, middle, smoothstep(0.86, 0.14, up));
	col = mix(col, horizon, pow(1.0 - up, 3.8) * 0.92 + rayleigh_t * 0.14);

	// Subtle horizon warmth on the sunward azimuth and cool depth opposite the sun.
	float horizon_band = exp(-up * 5.2);
	float sun_az = max(dot(normalize(vec2(dir.x, dir.z) + 1e-5), normalize(vec2(sdir.x, sdir.z) + 1e-5)), 0.0);
	col += vec3(0.24, 0.17, 0.09) * pow(sun_az, 3.0) * horizon_band * 0.72;
	col = mix(col, col * vec3(0.92, 0.96, 1.04), (1.0 - sun_az) * 0.12 * (1.0 - horizon_band));

	// Mie forward scattering: broad atmospheric glow, golden corona, and true HDR sun disk.
	col += vec3(0.16, 0.12, 0.06) * pow(sun_dot, 4.0) * (1.0 - up * 0.35);
	col += vec3(0.40, 0.30, 0.15) * pow(sun_dot, 22.0);
	col += vec3(0.95, 0.74, 0.42) * pow(sun_dot, 128.0);
	float sun_disk = smoothstep(0.99935, 0.99975, sun_dot) * smoothstep(-0.02, 0.05, dir.y);
	col += vec3(4.2, 3.55, 2.65) * sun_disk;

	// High-altitude windswept cirrus wisps for photographic depth.
	if (dir.y > 0.06) {
		vec2 dome_uv = dir.xz / (dir.y + 0.18);
		vec2 cirrus_uv = dome_uv * vec2(0.55, 1.45) + vec2(TIME * 0.0018, -TIME * 0.0006);
		float w1 = fbm3(cirrus_uv * 1.4);
		float w2 = fbm3(cirrus_uv * 2.9 + vec2(w1 * 1.3, 4.2));
		float cirrus = smoothstep(0.54, 0.84, w1 * 0.55 + w2 * 0.45);
		cirrus *= smoothstep(0.06, 0.24, dir.y) * (1.0 - smoothstep(0.68, 0.98, dir.y));
		vec3 cirrus_col = mix(vec3(0.90, 0.95, 1.02), vec3(1.22, 1.12, 0.96), pow(sun_dot, 2.5));
		col = mix(col, cirrus_col, cirrus * 0.28);
	}

	// Volumetric-lit summer cumulus panorama with procedural wisp edges and silver-lining scatter.
	float lat = asin(clamp(dir.y, -1.0, 1.0)) / radians(64.0);
	if (lat > 0.0 && lat < 1.0) {
		vec2 uv = vec2(atan(dir.x, -dir.z) / TAU + 0.5 + TIME * 0.00025, 1.0 - lat);
		vec4 c = textureLod(clouds, uv, 0.0);
		float detail = fbm3(vec2(uv.x * 46.0, uv.y * 14.0) + vec2(TIME * 0.004, 0.0));
		float density = clamp(c.g + (detail - 0.5) * 0.22 * smoothstep(0.05, 0.6, c.g), 0.0, 1.0);
		float alpha = smoothstep(0.20, 0.58, density);
		if (alpha > 0.001) {
			float lit = clamp(c.r + (detail - 0.5) * 0.16, 0.0, 1.0);
			// Smooth multi-stop volumetric cloud lighting instead of hard posterized steps.
			vec3 tone = mix(cloud_dark, cloud_mid, smoothstep(0.16, 0.48, lit));
			tone = mix(tone, cloud_light, smoothstep(0.42, 0.78, lit));
			// Cool cerulean sky bounce in deep cloud undersides.
			tone += zenith * 0.16 * (1.0 - lit);
			// Henyey-Greenstein silver lining along thin sun-facing edges.
			float rim = (1.0 - smoothstep(0.45, 0.92, density)) * smoothstep(0.18, 0.55, density);
			tone += vec3(0.55, 0.44, 0.24) * pow(sun_dot, 5.0) * (0.45 + 0.85 * rim);
			tone += vec3(0.22, 0.18, 0.10) * pow(sun_dot, 2.0) * smoothstep(0.45, 0.82, lit);
			// Atmospheric perspective blends distant low clouds softly into the coastal horizon.
			float h_mix = smoothstep(0.0, 0.18, lat) * 0.72 + 0.28;
			vec3 far_haze = mix(horizon, horizon + vec3(0.18, 0.13, 0.06), pow(sun_az, 3.0) * 0.7);
			tone = mix(far_haze, tone, h_mix);
			// Occlude the sun disk smoothly behind thick cloud cores.
			col = mix(col, tone, alpha);
		}
	}

	// Ground hemisphere bounce below horizon so SKY IBL & specular reflections carry coastal sea/stone warmth.
	if (dir.y < 0.0) {
		float down = clamp(-dir.y, 0.0, 1.0);
		vec3 below = mix(horizon * 0.92, ground_bounce, smoothstep(0.0, 0.35, down));
		col = mix(col, below, smoothstep(0.0, 0.06, down));
	}

	COLOR = col;
}
