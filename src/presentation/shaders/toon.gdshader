shader_type spatial;
render_mode cull_back;
// Cel shading in steps: base, mid shadow, core shadow and a sharp rim. On top of them the surface answers as what it is:
// `gloss` is how polished it is, and the greys of a machine are bare metal when `metal` says so.
// Vertex color multiplies tint.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float rim : hint_range(0.0, 1.0) = 0.15;

varying float rough;
varying vec3 glint; // what it reflects head on: white for lacquer, its own colour for metal

// The town around a robot, blurred: warm paving below, pale horizon, deep sky above.
vec3 surroundings(vec3 to, float blur) {
	vec3 seen = mix(vec3(0.30, 0.27, 0.24), vec3(0.72, 0.84, 0.92), smoothstep(-0.05 - blur, 0.05 + blur * 0.5, to.y));
	return mix(seen, vec3(0.16, 0.36, 0.68), smoothstep(0.10 - blur * 0.2, 0.85, to.y) * 0.8);
}

// Step with about one pixel of smoothing, so edges stay sharp without crawling.
float band(float edge, float value) {
	float w = max(fwidth(value), 0.002);
	return smoothstep(edge - w, edge + w, value);
}

// Painted panel lines carry alpha 0: far away they sink into the plate, leaving clean colour areas.
void vertex() {
	if (COLOR.a < 0.5 && PROJECTION_MATRIX[3][3] < 0.5) {
		float reach = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z / PROJECTION_MATRIX[1][1];
		VERTEX -= NORMAL * 0.012 * smoothstep(2.5, 3.7, reach);
	}
}

void fragment() {
	vec3 col = tint * COLOR.rgb;
	rough = 1.0 - 0.8 * sqrt(gloss);
	glint = vec3(0.05);
	vec3 shine = vec3(0.0);
	if (gloss > 0.0) {
		// Frames, rods and bolts are the only greys: white armour is lighter and has less blue in it.
		float high = max(col.r, max(col.g, col.b));
		float grey = 1.0 - smoothstep(0.42, 0.60, 1.0 - min(col.r, min(col.g, col.b)) / max(high, 0.001));
		float steel = metal * grey * max(1.0 - smoothstep(0.26, 0.40, high), smoothstep(0.13, 0.19, 1.0 - col.r / max(high, 0.001)) * (1.0 - smoothstep(0.66, 0.76, high)));
		// White armour stays white: lifted over what the grade holds back, and still short of burning out in the sun.
		float white = metal * (1.0 - steel) * smoothstep(0.45, 0.65, high) * smoothstep(0.55, 0.75, min(col.r, min(col.g, col.b)) / max(high, 0.001));
		col *= 1.0 + 0.20 * white;
		rough = mix(rough, 0.42, steel);
		glint = mix(glint, col, steel);
		float turned = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 share = glint + (max(vec3(0.75 - 0.75 * rough), glint) - glint) * turned * turned * turned * turned;
		vec3 bounce = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		shine = surroundings(bounce, rough) * share;
		col *= (1.0 - 0.45 * steel) * (vec3(1.0) - share);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = emission_color * emission_energy + shine;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float open = smoothstep(0.38, 0.62, ATTENUATION);
	float lit = band(0.05, facing) * open;
	// Mid-tone separates planes facing away from the sun; core shadow stays cool and clean.
	float mid = band(-0.38, facing);
	vec3 shadow_fill = vec3(0.84, 0.90, 1.06) * (0.04 + 0.04 * mid);
	DIFFUSE_LIGHT += (lit * 0.29 + shadow_fill * (1.0 - lit)) * LIGHT_COLOR;
	// Crisp anime rim light on sunlit edges to pop characters and robots off the background.
	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = band(0.70, fresnel) * band(-0.18, facing) * mix(0.4, 1.0, open);
	DIFFUSE_LIGHT += edge * max(rim, 0.18) * LIGHT_COLOR * 0.72;
	// The sun on lacquer or metal: a highlight as wide as the surface is rough, with a crisp core.
	if (gloss > 0.0) {
		vec3 between = normalize(LIGHT + VIEW);
		float peak = clamp(dot(NORMAL, between), 0.0, 1.0);
		float tight = rough * rough * rough * rough;
		float spread = peak * peak * (tight - 1.0) + 1.0001;
		float reach = max(dot(LIGHT, between), 0.32);
		float hit = tight / (spread * spread * reach * reach * (rough * 4.0 + 2.0));
		float core = band(0.972, peak) * gloss * 0.14;
		SPECULAR_LIGHT += (glint * hit / (1.0 + hit * 0.16) * 0.22 + core) * lit * LIGHT_COLOR;
	}
}
