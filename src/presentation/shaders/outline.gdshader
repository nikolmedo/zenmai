shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Inverted hull with roughly constant screen width. Needs smooth normals.
uniform vec3 ink : source_color = vec3(0.169, 0.141, 0.188);
uniform float width = 2.0;
// Meters the hull steps back when far, so only the silhouette and big overlaps keep a line.
uniform float calm = 0.0;
// Whether this goes round a person: then the line of a thigh gives way to the shirt over it, see human.gdshader.
uniform bool dressed = false;

#ifdef ARM
#include "res://src/presentation/shaders/shoulder.gdshaderinc"
#endif

float yields(vec2 uv, float y) {
	if (abs(abs(uv.y) - 1.0) > 0.01) {
		return 0.0;
	}
	int cut = int(uv.x + 0.5);
	return cut == 1 ? 0.045 : (cut == 4 || cut == 9 ? 0.045 * smoothstep(-0.17, -0.09, y) : 0.0);
}

void vertex() {
#ifdef ARM
	sew(CUSTOM1, CUSTOM2.xyz, VERTEX, NORMAL);
#endif
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 dir = normalize((PROJECTION_MATRIX * vec4(n, 0.0)).xy + vec2(1e-5));
	// Figures far away get a thinner line, or it would swallow their colors.
	float thin = calm > 0.0 && PROJECTION_MATRIX[3][3] < 0.5 ? mix(1.0, 0.5, smoothstep(2.2, 5.6, clip.w / PROJECTION_MATRIX[1][1])) : 1.0;
	clip.xy += dir * width * thin * 2.0 / VIEWPORT_SIZE * min(clip.w, 14.0);
	if ((calm > 0.0 || dressed) && PROJECTION_MATRIX[3][3] < 0.5) {
		vec4 spot = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		float back = calm * smoothstep(2.3, 4.0, -spot.z / PROJECTION_MATRIX[1][1]) + (dressed ? yields(UV, UV.x > 7.5 ? CUSTOM0.y : VERTEX.y) : 0.0);
		vec4 deep = PROJECTION_MATRIX * vec4(spot.xyz + normalize(spot.xyz) * back, 1.0);
		clip.z = deep.z / deep.w * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	ALBEDO = ink;
}
