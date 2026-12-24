shader_type spatial;
render_mode world_vertex_coords;
// The ground: earth, needles, moss and ash in loose brush strokes. Its colours come from ground_map.
#include "res://world/look/world.gdshaderinc"
varying vec3 at;
varying vec3 up;

void vertex() {
	at = VERTEX;
	up = NORMAL;
}

void fragment() {
	vec2 wobble = vec2(grain3(at * 1.3), grain3(at * 1.3 + 20.0)) - 0.5;
	vec2 fine = vec2(grain3(at * 5.0), grain3(at * 5.0 + 31.0)) - 0.5;
	vec3 base = texture(ground_map, (at.xz + wobble * 1.1 + fine * 0.35 - map_rect.xy) / map_rect.zw).rgb;
	float pool = grain3(at * 0.7) * 0.6 + grain3(at * 2.3) * 0.4;
	base *= 0.88 + 0.22 * smoothstep(0.42, 0.52, pool);
	// Short strokes lying across each other
	float a = grain3(vec3(at.x * 2.2 + at.z * 0.9, 1.0, at.z * 11.0 - at.x * 4.0));
	float b = grain3(vec3(at.x * 9.0 + at.z * 5.0, 7.0, at.z * 2.0 - at.x * 1.1));
	// On a steep bank the strokes lie across it, like layers of earth
	float steep = 1.0 - smoothstep(0.62, 0.84, normalize(up).y);
	a = mix(a, grain3(at * vec3(2.1, 9.0, 2.1) + wobble.xyx), steep);
	b = mix(b, grain3(at * vec3(4.0, 5.0, 4.0) + 13.0), steep);
	base *= 1.0 + 0.10 * smoothstep(0.62, 0.72, a) - 0.12 * smoothstep(0.66, 0.76, b);
	ALBEDO = base;
	EMISSION = base * 0.18;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	lit += lit * (grain3(at * 5.0) - 0.5) * 0.5;
	float shade = smoothstep(0.30, 0.34, lit) * 0.6 + smoothstep(0.02, 0.06, lit) * 0.4;
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / PI;
}
