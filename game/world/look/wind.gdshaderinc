// A light wind: slow for a whole tree, quicker for a blade of grass.
vec3 wind(vec3 at, vec3 root, float loose) {
	float t = TIME * 0.9 + dot(root.xz, vec2(0.21, 0.17));
	float flutter = sin(TIME * 2.7 + at.x * 2.1 + at.z * 1.7 + at.y * 1.3);
	return vec3(sin(t) * 0.05 + flutter * 0.018, flutter * 0.010, cos(t * 0.8) * 0.035 + flutter * 0.012) * loose;
}
