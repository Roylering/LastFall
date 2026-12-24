shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A drawn fire: three flat tongues of colour with an ink-dark edge, turning to face him.
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(vec3(to.x, 0.0, to.z)), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float h = 1.0 - UV.y;
	float t = TIME * 1.9;
	float sway = (grain(vec2(h * 2.6 - t, 1.0)) - 0.5) * 0.45 * h;
	float x = abs(UV.x - 0.5 - sway) * 2.0;
	float lick = grain(vec2(UV.x * 5.0, h * 2.4 - t * 1.5)) * 0.65 + grain(vec2(UV.x * 11.0 + 4.0, h * 5.0 - t * 2.4)) * 0.35;
	float heat = (1.0 - x * (1.0 + 0.5 * h)) - h * 0.95 + (lick - 0.42) * 0.85;
	if (heat < 0.10) discard;
	vec3 c = vec3(0.10, 0.025, 0.010);
	c = mix(c, vec3(0.62, 0.115, 0.022), step(0.15, heat));
	c = mix(c, vec3(0.90, 0.30, 0.050), step(0.32, heat));
	c = mix(c, vec3(1.00, 0.68, 0.230), step(0.54, heat));
	ALBEDO = c;
}
