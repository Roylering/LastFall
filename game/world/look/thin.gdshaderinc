// Leaves and blades far away: fewer dabs, each larger, so a clump keeps its weight while most of its triangles are gone. No dab ever pops:
// as he walks away the last in the queue shrink to nothing. The cheaper meshes (tools/world_builder/lighten.gd) leave out only what is gone.
// dab: xyz = its middle, w = its class + its place in the queue (0 to 1). Class: from 7 * 1.4 ^ class metres on it thins out. Negative = a blade: it grows wider, not taller.
uniform float sooner = 1.0;      // more than 1: everything thins out as if it stood that much further away (scripts/graphics.gd)
vec3 thin(vec3 at, vec4 dab, mat4 model, vec3 eye) {
	float kind = floor(abs(dab.w));
	if (kind < 0.5) return at;
	float from = 7.0 * pow(1.4, kind);
	float far = distance(eye, model[3].xyz) / length(model[0].xyz) * sooner;
	float keep = clamp(from / far, 0.10, 1.0);
	if (keep >= 1.0) return at;
	float here = clamp((keep - fract(abs(dab.w)) * 0.92) / 0.08, 0.0, 1.0);
	vec3 middle = (model * vec4(dab.xyz, 1.0)).xyz;
	vec3 off = at - middle;
	if (dab.w < 0.0) off.xz *= here * min(1.0 / keep, 3.0);
	else off *= here * inversesqrt(keep);
	return middle + off;
}
