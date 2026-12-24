shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, world_vertex_coords;
// The ink outline of everything in the world, equally thick on a pebble and on a cliff.
#include "res://world/look/world.gdshaderinc"

void vertex() {
	vec3 dir = normalize(MODEL_NORMAL_MATRIX * unpack_dir(UV2));
	float far = max(-(VIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.3);
	VERTEX += dir * ink_width(far, abs(PROJECTION_MATRIX[1][1]), VIEWPORT_SIZE.y) * swell(VERTEX) * (1.0 - step(0.5, PROJECTION_MATRIX[3][3]));   // no width in the shadow map
}

void fragment() {
	ALBEDO = vec3(0.016, 0.012, 0.010);
}
