shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Drawn smoke: a rising ribbon with torn brush edges. The sheet always turns to face him.
uniform vec3 color : source_color = vec3(0.80, 0.78, 0.74);
uniform float strength = 0.55;
uniform float speed = 0.16;
uniform vec3 wind = vec3(0.0);        // metres it drifts for every metre it rises

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x));
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * size, 0.0), vec4(wind.x, 1.0, wind.z, 0.0) * length(MODEL_MATRIX[1].xyz), vec4(normalize(vec3(to.x, 0.0, to.z)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float h = 1.0 - UV.y;
	float t = TIME * speed;
	float drift = (grain(vec2(h * 2.2 - t * 1.6, 3.0)) - 0.5) * 0.85 * h;
	float wide = mix(0.10, 0.46, pow(h, 0.7));
	float x = abs(UV.x - 0.5 - drift * 0.6) / wide;
	float curl = grain(vec2(UV.x * 3.5, h * 5.0 - t * 6.0)) * 0.6 + grain(vec2(UV.x * 9.0, h * 13.0 - t * 14.0)) * 0.4;
	float body = smoothstep(0.42, 0.50, curl + (1.0 - x) * 0.55 - 0.32 - 0.25 * h);
	float shade = smoothstep(0.50, 0.56, grain(vec2(UV.x * 5.0 + 7.0, h * 7.0 - t * 7.0)));
	ALBEDO = color * mix(0.80, 1.0, shade);
	ALPHA = body * strength * (1.0 - smoothstep(0.55, 1.0, h)) * smoothstep(0.0, 0.05, h);
}
