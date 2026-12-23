shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Inverted hull with roughly constant screen width. Needs smooth normals.
uniform vec3 ink : source_color = vec3(0.169, 0.141, 0.188);
uniform float width = 2.0;
// Metres the hull steps back when far, so only the silhouette and big overlaps keep a line.
uniform float calm = 0.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 dir = normalize((PROJECTION_MATRIX * vec4(n, 0.0)).xy + vec2(1e-5));
	// Figures far away get a thinner line, or it would swallow their colours.
	float thin = calm > 0.0 && PROJECTION_MATRIX[3][3] < 0.5 ? mix(1.0, 0.5, smoothstep(3.4, 7.2, clip.w / PROJECTION_MATRIX[1][1])) : 1.0;
	clip.xy += dir * width * thin * 2.0 / VIEWPORT_SIZE * min(clip.w, 14.0);
	if (calm > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) {
		vec4 spot = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		float back = calm * smoothstep(3.4, 5.4, -spot.z / PROJECTION_MATRIX[1][1]);
		vec4 deep = PROJECTION_MATRIX * vec4(spot.xyz + normalize(spot.xyz) * back, 1.0);
		clip.z = deep.z / deep.w * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	ALBEDO = ink;
}
