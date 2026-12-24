shader_type spatial;
render_mode unshaded, shadows_disabled;
// Spectators drawn in two flat tones. One mesh: UV2.x picks the layer, UV.x marks an arm and its side,
// UV.y > 0 hair that hangs in long styles, < 0 tufts of short ones. Layer 6 is a forearm, bare or sleeved; 7 a face, 8 the front of the top. INSTANCE_CUSTOM = skin, hair colour, phase, temper.
uniform vec3 ink : source_color = vec3(0.169, 0.141, 0.188);
uniform vec3 haze : source_color = vec3(0.706, 0.878, 0.949);
uniform float air = 0.0;
varying flat vec3 paint;
varying flat float depth; // 0 for onlookers on the street, up to 1 in the top row of a stand
varying flat vec3 shade; // what the unlit side is multiplied by: warm on skin, cool on cloth
varying vec3 world_normal;

const vec3 SKIN[4] = { vec3(0.96, 0.76, 0.60), vec3(0.87, 0.62, 0.45), vec3(0.62, 0.39, 0.26), vec3(0.42, 0.25, 0.17) };
const vec3 HAIR[6] = { vec3(0.10, 0.09, 0.14), vec3(0.21, 0.12, 0.08), vec3(0.36, 0.19, 0.09), vec3(0.62, 0.38, 0.15), vec3(0.13, 0.17, 0.33), vec3(0.55, 0.56, 0.62) };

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
	VERTEX.y -= max(UV.y, 0.0) * step(0.55, style) * 0.30;
	if (UV.y < -0.5 && style >= 0.55) VERTEX = vec3(0.0, 1.16, 0.0);
	VERTEX.y += up * abs(sin(beat)) * 0.10;
	VERTEX.x += sin(beat * 0.3) * 0.012 * VERTEX.y;
	int layer = int(UV2.x + 0.5);
	paint = COLOR.rgb;
	bool bare = layer == 1 || layer == 7 || (layer == 6 && who.z < 0.5);
	shade = bare ? vec3(0.70, 0.52, 0.52) : vec3(0.46, 0.48, 0.66);
	if (bare) paint = SKIN[int(who.x * 3.99)];
	if (layer == 2) paint = HAIR[int(who.y * 5.99)];
	if (layer == 3) paint = ink;
	if (layer == 4) paint = mix(vec3(0.20, 0.25, 0.42), who.w < 0.4 ? vec3(0.66, 0.55, 0.41) : vec3(0.36, 0.27, 0.23), step(0.55, who.z));
	float open = fract(who.z * 5.0);
	if (layer == 8 && open > 0.4 && open < 0.6) paint *= 0.35;
	if (layer == 5 || (layer == 8 && open <= 0.4)) paint = vec3(0.93, 0.92, 0.88);
	if (layer == 1 || layer == 7 || layer == 6 && bare || layer == 2 || layer == 4 || layer == 5 || layer == 8 && open <= 0.4) paint = pow(paint, vec3(2.2));
	// Faces are lit almost flat, as those of the cast are.
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL + (layer == 7 ? vec3(0.15, 0.75, 0.2) : vec3(0.0)));
}

void fragment() {
	float turn = dot(normalize(world_normal), normalize(vec3(0.37, 0.82, 0.44)));
	vec3 col = paint * mix(shade, vec3(1.0), smoothstep(0.22, 0.27, turn));
	float edge = dot(NORMAL, VIEW);
	col = mix(mix(col * 0.3, ink, 0.5), col, smoothstep(0.16, 0.30, edge));
	// Higher rows sit under the roof and behind more air: less colour and less light, so the fighters own the frame.
	col = mix(col, vec3(dot(col, vec3(0.3, 0.6, 0.1))), 0.10 + 0.14 * depth) * mix(vec3(1.0), vec3(0.76, 0.81, 0.93), depth);
	ALBEDO = mix(col, haze * 0.92, air * (0.5 + 0.7 * depth));
}
