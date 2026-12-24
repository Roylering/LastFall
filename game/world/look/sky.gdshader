shader_type sky;
// Paper sky: a wash from warm to cool and a few long dry-brush clouds.
uniform vec3 low : source_color = vec3(0.90, 0.85, 0.72);
uniform vec3 high : source_color = vec3(0.70, 0.75, 0.73);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec2 q = EYEDIR.xz / (0.22 + up);
	vec3 c = mix(low, high, smoothstep(0.02, 0.62, up + 0.05 * (grain(q * 1.1) - 0.5)));
	float cloud = grain(q * vec2(0.34, 1.5) + 4.0) * 0.72 + grain(q * vec2(0.9, 4.2)) * 0.18 + grain(q * vec2(2.2, 21.0)) * 0.12;
	float where_ = smoothstep(0.04, 0.16, up) * (1.0 - smoothstep(0.34, 0.60, up));      // none overhead, where they would smear
	float band = smoothstep(0.58, 0.70, cloud) * where_;
	c = mix(c, mix(low, vec3(1.0), 0.30), band * 0.42);
	
	COLOR = c;
}
