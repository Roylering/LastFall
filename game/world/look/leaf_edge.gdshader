shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
// The ink round leaves. Each dab gets a slightly bigger black twin pushed back behind it, so ink shows
// only where a clump ends or one bunch lies over another, never round every single leaf.
#include "res://world/look/world.gdshaderinc"
#include "res://world/look/wind.gdshaderinc"
#include "res://world/look/thin.gdshaderinc"
uniform float behind = 0.22;

void vertex() {
	VERTEX = thin(VERTEX, CUSTOM0, MODEL_MATRIX, CAMERA_POSITION_WORLD);
	VERTEX += wind(VERTEX, MODEL_MATRIX[3].xyz, COLOR.a);
	vec3 dir = normalize(MODEL_NORMAL_MATRIX * unpack_dir(UV2));
	vec3 view = VERTEX - CAMERA_POSITION_WORLD;
	float far = max(length(view), 0.3);
	float shadow_map = step(0.5, PROJECTION_MATRIX[3][3]);
	VERTEX += (dir * ink_width(far, abs(PROJECTION_MATRIX[1][1]), VIEWPORT_SIZE.y) * 1.15 + view / far * behind * UV.x) * (1.0 - shadow_map);
}

void fragment() {
	if (dot(VERTEX, VERTEX) < 6.0) {
		float gone = 1.0 - smoothstep(0.9, 2.4, length(VERTEX));
		if (hash3(vec3(floor(FRAGCOORD.xy / 5.0), 3.0)) < gone) discard;
	}
	ALBEDO = vec3(0.016, 0.012, 0.010);
}
