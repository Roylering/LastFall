shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
// Brush lines drawn on a surface: struck edges of rocks, wood grain, straw. Stored without a width; it gets one here.
#include "res://world/look/world.gdshaderinc"
uniform float seen_to = 55.0;
varying float tone;

void vertex() {
	vec3 side = normalize(mat3(MODEL_MATRIX) * unpack_dir(UV2));
	vec3 view = CAMERA_POSITION_WORLD - VERTEX;
	float far = max(length(view), 0.3);
	float w = ink_width(far, abs(PROJECTION_MATRIX[1][1]), VIEWPORT_SIZE.y) * 0.78 * swell(VERTEX * 1.7);
	w *= 1.0 - smoothstep(seen_to * 0.55, seen_to, far) * (0.4 + 0.6 * UV.y);
	// A line that is short on screen steps back, so small and distant pieces stay clean
	float length_seen = COLOR.r * 4.0 * length(MODEL_MATRIX[0].xyz) / (far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * 720.0));
	w *= smoothstep(6.0, 22.0, length_seen);
	// Small marks (tone above 0) show in some places of the world and not in others, so copies carry different marks
	w *= mix(1.0, smoothstep(0.42, 0.50, grain3(VERTEX * 0.45 + 40.0)), step(0.01, UV.y));
	w *= 1.0 - step(0.5, PROJECTION_MATRIX[3][3]);      // no width when the sun draws its shadow map: lines cast no shadow
	VERTEX += side * UV.x * w + view / far * (0.004 + 0.0016 * far) * (1.0 - step(0.5, PROJECTION_MATRIX[3][3]));
	tone = UV.y;
}

void fragment() {
	ALBEDO = mix(vec3(0.016, 0.012, 0.010), vec3(0.13, 0.105, 0.085), tone);
}
