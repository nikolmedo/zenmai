shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Inverted hull with roughly constant screen width. Needs smooth normals.
uniform vec3 ink : source_color = vec3(0.169, 0.141, 0.188);
uniform float width = 2.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 dir = normalize((PROJECTION_MATRIX * vec4(n, 0.0)).xy + vec2(1e-5));
	clip.xy += dir * width * 2.0 / VIEWPORT_SIZE * min(clip.w, 14.0);
	POSITION = clip;
}

void fragment() {
	ALBEDO = ink;
}
