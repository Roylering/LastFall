shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
// Only casts a shadow, never seen itself. Vertex alpha = how much the wind moves it.
#include "res://world/look/wind.gdshaderinc"

void vertex() {
	VERTEX += wind(VERTEX, MODEL_MATRIX[3].xyz, COLOR.a);
}

void fragment() {
	ALBEDO = vec3(0.0);
}
