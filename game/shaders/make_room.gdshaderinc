// Soft parts move out of the way of solid ones, so nothing cuts through anything.
// 1 sleeve: gives way to the arms.   2 clothing on the body: gives way to the arms and the scabbard.
// 3 hair: lies on top of the chest and shoulders.
// Where the solid parts are now: a picture of 20 points, xyz position, w radius, written once per picture by ronin_model.gd (_make_room).
// 0 to 4: elbow, wrist, elbow, wrist, scabbard; 5 to 9: their other ends; 10 to 13: chest, ribs, both shoulders; 14 to 17: their other ends; 18 hip; 19 chest.
uniform highp sampler2D room : filter_nearest, repeat_disable;
vec4 solid(int i) { return texelFetch(room, ivec2(i, 0), 0); }

vec3 make_room(vec3 v, int kind) {
	if (kind == 0) return v;
	if (kind == 3) {
		vec4 chest_from = solid(10), chest_to = solid(14);
		vec3 across = normalize(chest_to.xyz - chest_from.xyz);     // toward his left
		vec3 front = cross(across, vec3(0.0, 1.0, 0.0));
		vec3 centre = 0.5 * (chest_to.xyz + chest_from.xyz);
		// Hair never lies on a shoulder: it slides off to the front or the back
		for (int i = 2; i < 4; i++) {
			vec4 one = solid(10 + i);
			vec3 a = one.xyz;
			vec3 ab = solid(14 + i).xyz - a;
			vec3 slide = front * (dot(v - a, front) < -0.05 ? -1.0 : 1.0) - across * sign(dot(a - centre, across)) * 0.9;
			slide = normalize(slide);
			for (int n = 0; n < 6; n++) {
				float t = clamp(dot(v - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
				float deep = one.w - length(v - a - t * ab);
				if (deep <= 0.0) break;
				v += slide * deep * 1.2;
			}
		}
		for (int i = 0; i < 2; i++) {
			vec4 one = solid(10 + i), two = solid(14 + i);
			vec3 a = one.xyz;
			vec3 ab = two.xyz - a;
			float t = clamp(dot(v - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
			vec3 q = v - a - t * ab;
			float deep = mix(one.w, two.w, t) - length(q);
			if (deep > 0.0) v += q / (length(q) + 0.000001) * deep;
		}
		v.y = max(v.y, 0.015);
		return v;
	}
	int solids = kind == 1 ? 4 : 5;
	vec3 hip_at = solid(18).xyz, chest_at = solid(19).xyz;
	for (int i = 0; i < solids; i++) {
		vec4 one = solid(i), two = solid(5 + i);
		vec3 a = one.xyz;
		vec3 ab = two.xyz - a;
		for (int n = 0; n < 5; n++) {
			float t = clamp(dot(v - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
			vec3 q = v - a - t * ab;
			float deep = mix(one.w, two.w, t) - length(q);
			if (deep <= 0.0) break;
			if (kind == 1) {
				v += q / (length(q) + 0.000001) * deep;
			} else {
				float h = clamp((v.y - hip_at.y) / max(chest_at.y - hip_at.y, 0.01), 0.0, 1.3);
				vec3 inward = mix(hip_at, chest_at, h) - v;
				inward.y = 0.0;
				v += inward / (length(inward) + 0.000001) * deep * 1.25;
			}
		}
	}
	v.y = max(v.y, 0.012);        // cloth lies on the ground, never under it
	return v;
}
