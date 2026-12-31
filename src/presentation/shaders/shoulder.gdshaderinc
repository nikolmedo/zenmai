// The shoulder of an arm, see MeshKit.sew(): the turn that takes the trunk to it, where the trunk lies with the size of
// the limb, and the size of the trunk. Whoever draws arms includes this, the outline too.
instance uniform vec4 shoulder_turn = vec4(0.0, 0.0, 0.0, 1.0);
instance uniform vec4 shoulder_seat = vec4(0.0, 0.0, 0.0, 1.0);
instance uniform vec3 shoulder_size = vec3(1.0);

vec3 turned(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

void sew(vec4 own, vec3 face, inout vec3 at, inout vec3 normal) {
	if (own.w > 0.0) {
		at += turned(shoulder_turn, own.xyz * shoulder_size + own.w * shoulder_seat.xyz) - own.xyz * vec3(shoulder_seat.w, 1.0, shoulder_seat.w);
		normal = normalize(mix(normal, turned(shoulder_turn, face), own.w));
	}
}
