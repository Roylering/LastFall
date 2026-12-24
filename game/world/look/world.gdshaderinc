// Shared by every world shader. Everything here is worked out from where a point stands in the WORLD,
// never from the piece itself, so two copies of one rock never look the same.
uniform sampler2D ground_map : filter_linear, repeat_disable;   // rgb: colour of the ground, a: its height
uniform sampler2D area_map : filter_linear, repeat_disable;     // rgb: colour of moss or dust there, a: how much
uniform vec4 map_rect = vec4(0.0);                              // x, z of the corner, width, depth; 0 = no map
uniform float line_scale = 1.0;

float hash3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float grain3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 unpack_dir(vec2 e) {
	vec2 f = e * 2.0 - 1.0;
	vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
	float t = max(-n.z, 0.0);
	n.xy += mix(vec2(t), vec2(-t), step(vec2(0.0), n.xy));
	return normalize(n);
}
// How thick an ink line is, in metres, seen from this far away. Never thinner than a hair, never a bar.
float ink_width(float far, float zoom, float screen) {
	float pixel = far * 2.0 / (zoom * 720.0);
	return clamp(0.0075, 1.15 * pixel, 2.7 * pixel) * line_scale;
}
float swell(vec3 at) { return 1.0 + 0.55 * sin(at.x * 5.1 + 1.7 * sin(at.y * 3.3)) * sin(at.y * 4.3 + 1.3 * sin(at.z * 4.7)); }
