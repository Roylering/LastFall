// Soft parts move out of the way of solid ones, so nothing cuts through anything.
// 1 sleeve: gives way to the arms.   2 clothing on the body: gives way to the arms and the scabbard.
// 3 hair: lies on top of the chest and shoulders.
uniform int cloth = 0;
uniform vec4 arm_from[5];        // xyz position, w radius. The fifth is the scabbard
uniform vec4 arm_to[5];
uniform vec4 body_from[4];       // chest, ribs, both shoulders
uniform vec4 body_to[4];
uniform vec3 hip_at = vec3(0.0, 1.0, 0.0);
uniform vec3 chest_at = vec3(0.0, 1.3, 0.0);

vec3 make_room(vec3 v) {
	if (cloth == 0) return v;
	if (cloth == 3) {
		vec3 across = normalize(body_to[0].xyz - body_from[0].xyz);     // toward his left
		vec3 front = cross(across, vec3(0.0, 1.0, 0.0));
		vec3 centre = 0.5 * (body_to[0].xyz + body_from[0].xyz);
		// Hair never lies on a shoulder: it slides off to the front or the back
		for (int i = 2; i < 4; i++) {
			vec3 a = body_from[i].xyz;
			vec3 ab = body_to[i].xyz - a;
			vec3 slide = front * (dot(v - a, front) < -0.01 ? -1.0 : 1.0) - across * sign(dot(a - centre, across)) * 0.9;
			slide = normalize(slide);
			for (int n = 0; n < 6; n++) {
				float t = clamp(dot(v - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
				float deep = body_from[i].w - length(v - a - t * ab);
				if (deep <= 0.0) break;
				v += slide * deep * 1.2;
			}
		}
		for (int i = 0; i < 2; i++) {
			vec3 a = body_from[i].xyz;
			vec3 ab = body_to[i].xyz - a;
			float t = clamp(dot(v - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
			vec3 q = v - a - t * ab;
			float deep = mix(body_from[i].w, body_to[i].w, t) - length(q);
			if (deep > 0.0) v += q / (length(q) + 0.000001) * deep;
		}
		v.y = max(v.y, 0.015);
		return v;
	}
	int solids = cloth == 1 ? 4 : 5;
	for (int i = 0; i < solids; i++) {
		vec3 a = arm_from[i].xyz;
		vec3 ab = arm_to[i].xyz - a;
		for (int n = 0; n < 5; n++) {
			float t = clamp(dot(v - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
			vec3 q = v - a - t * ab;
			float deep = mix(arm_from[i].w, arm_to[i].w, t) - length(q);
			if (deep <= 0.0) break;
			if (cloth == 1) {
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
