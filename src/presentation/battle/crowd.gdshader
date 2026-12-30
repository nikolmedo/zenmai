shader_type spatial;
render_mode unshaded, shadows_disabled;
// Spectators drawn in two flat tones. One mesh: UV2.x picks the layer, UV.x marks an arm and its side,
// UV.y > 0 hair that hangs in long styles, < 0 tufts of short ones. Layer 6 is a forearm, bare or sleeved; 7 a face, 8 the front of the top.
// 9 collar and hem, 10 yoke, 11 band across the chest, 12 the end of a short sleeve, 13 shin, 14 shoe, 15 iris,
// 16 highlight of the hair, 17 blush. INSTANCE_CUSTOM = skin, hair colour, phase, temper.
uniform vec3 ink : source_color = vec3(0.169, 0.141, 0.188);
uniform vec3 haze : source_color = vec3(0.706, 0.878, 0.949);
uniform float air = 0.0;
varying flat vec3 paint;
varying flat float depth; // 0 for onlookers on the street, up to 1 in the top row of a stand
varying flat vec3 shade; // what the unlit side is multiplied by: warm on skin, cool on cloth
varying vec3 world_normal;

const vec3 SKIN[4] = { vec3(0.96, 0.76, 0.60), vec3(0.87, 0.62, 0.45), vec3(0.62, 0.39, 0.26), vec3(0.42, 0.25, 0.17) };
const vec3 HAIR[6] = { vec3(0.10, 0.09, 0.14), vec3(0.21, 0.12, 0.08), vec3(0.36, 0.19, 0.09), vec3(0.62, 0.38, 0.15), vec3(0.13, 0.17, 0.33), vec3(0.55, 0.56, 0.62) };

const vec3 LEGS[6] = { vec3(0.20, 0.25, 0.42), vec3(0.66, 0.55, 0.41), vec3(0.36, 0.27, 0.23), vec3(0.25, 0.34, 0.41), vec3(0.42, 0.45, 0.36), vec3(0.23, 0.22, 0.28) };
const vec3 SHOES[4] = { vec3(0.20, 0.17, 0.22), vec3(0.54, 0.35, 0.24), vec3(0.88, 0.33, 0.23), vec3(0.90, 0.88, 0.83) };
const vec3 EYES[4] = { vec3(0.60, 0.40, 0.26), vec3(0.28, 0.53, 0.60), vec3(0.38, 0.52, 0.30), vec3(0.36, 0.42, 0.66) };
const vec3 CREAM = vec3(0.95, 0.91, 0.82);

vec3 linear(vec3 srgb) {
	return pow(srgb, vec3(2.2));
}

void vertex() {
	vec4 who = INSTANCE_CUSTOM;
	vec3 seat = MODEL_MATRIX[3].xyz;
	depth = step(0.5, seat.y) * (0.3 + 0.7 * smoothstep(1.2, 4.0, seat.y));
	float beat = TIME * (4.2 + who.z * 1.6) + who.z * 40.0;
	// A wave runs around the stands; a few people cheer all the time.
	float wave = smoothstep(0.80, 0.97, sin(atan(seat.x, -seat.z) * 2.0 - TIME * 0.9));
	float fan = step(0.72, who.w) * smoothstep(-0.4, 0.5, sin(TIME * 0.7 + who.z * 20.0));
	float up = max(wave, fan);
	if (abs(UV.x) > 0.5) {
		float side = sign(UV.x);
		float turn = side * (0.12 + up * (2.45 + 0.25 * sin(beat)));
		vec2 joint = vec2(side * 0.19, 0.90);
		vec2 d = VERTEX.xy - joint;
		VERTEX.xy = joint + mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * d;
		VERTEX.z += up * 0.05;
	}
	float style = fract(who.w * 7.0);
	// Cropped, tousled, to the jaw or down the back.
	VERTEX.y -= max(UV.y, 0.0) * (step(0.55, style) * 0.10 + step(0.72, style) * 0.18);
	if (UV.y < -0.5 && (style >= 0.55 || style < 0.12)) VERTEX = vec3(0.0, 1.16, 0.0);
	VERTEX.y += up * abs(sin(beat)) * 0.10;
	VERTEX.x += sin(beat * 0.3) * 0.012 * VERTEX.y;
	int layer = int(UV2.x + 0.5);
	float open = fract(who.z * 5.0);
	if (layer == 8 && open >= 0.6) VERTEX.z -= 0.1; // buttoned up
	paint = COLOR.rgb;
	// Two numbers of their own, so that cut and colours do not go together.
	float cut = fract(who.x * 17.3 + who.y * 31.7);
	float pick = fract(who.y * 23.9 + who.z * 11.3);
	bool sleeveless = who.z < 0.5;
	bool shorts = pick < 0.24;
	bool bare = layer == 1 || layer == 7 || layer == 17 || (layer == 6 && sleeveless) || (layer == 13 && shorts);
	shade = bare ? vec3(0.70, 0.52, 0.52) : vec3(0.46, 0.48, 0.66);
	vec3 pale = mix(paint, linear(CREAM), 0.8);
	if (bare) paint = linear(SKIN[int(who.x * 3.99)]);
	if (layer == 17) paint = mix(paint, linear(vec3(0.94, 0.44, 0.36)), 0.42);
	if (layer == 2 || layer == 16) paint = linear(HAIR[int(who.y * 5.99)]);
	if (layer == 16) paint = mix(paint, vec3(1.0, 0.92, 0.85), 0.075);
	if (layer == 3) paint = ink;
	if (layer == 4 || (layer == 13 && !shorts)) paint = linear(LEGS[int(pick * 5.99)]);
	if (layer == 5) paint = linear(vec3(0.93, 0.92, 0.88));
	if (layer == 8 && open <= 0.4) paint = linear(vec3(0.93, 0.92, 0.88));
	if (layer == 8 && open > 0.4) paint *= 0.35;
	if (layer == 9) paint = cut < 0.5 ? pale : paint * 0.36;
	if (layer == 10 && cut > 0.62) paint *= 0.36;
	if (layer == 11 && (cut > 0.62 || cut < 0.22)) paint = pale;
	if (layer == 12 && sleeveless) paint = cut < 0.5 ? pale : paint * 0.36;
	if (layer == 14) paint = linear(SHOES[int(fract(cut * 7.0) * 3.99)]);
	if (layer == 15) paint = linear(EYES[int(fract(cut * 5.0) * 3.99)]);
	// Faces are lit almost flat, as those of the cast are.
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL + (layer == 7 || layer == 17 ? vec3(0.15, 0.75, 0.2) : vec3(0.0)));
}

void fragment() {
	vec3 n = normalize(world_normal);
	float turn = dot(n, normalize(vec3(0.37, 0.82, 0.44)));
	// Continuous sculptural 3D shading + subtle hemisphere grounding and grazing volume rolloff (zero ink outline).
	float wrap = clamp((turn + 0.22) / 1.22, 0.0, 1.0);
	float lit = mix(wrap, smoothstep(0.0, 1.0, wrap), 0.35);
	float hemi = mix(0.80, 1.0, smoothstep(-0.7, 0.5, n.y));
	vec3 col = paint * mix(shade * hemi, vec3(1.04, 1.02, 0.99), lit);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge_depth = 1.0 - pow(1.0 - ndv, 2.8) * (1.0 - lit * 0.65) * 0.24;
	col *= edge_depth;
	// Higher rows sit under the roof and behind more air: less colour and less light, so the fighters own the frame.
	col = mix(col, vec3(dot(col, vec3(0.3, 0.6, 0.1))), 0.10 + 0.14 * depth) * mix(vec3(1.0), vec3(0.76, 0.81, 0.93), depth);
	ALBEDO = mix(col, haze * 0.92, air * (0.5 + 0.7 * depth));
}
