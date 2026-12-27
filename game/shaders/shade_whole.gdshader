shader_type spatial;
render_mode unshaded, shadows_disabled;
// A body that only casts its shadow
#include "res://shaders/make_room.gdshaderinc"

void vertex() {
	VERTEX = make_room(VERTEX, int(CUSTOM0.y * 255.0 + 0.5));
}

void fragment() {
	ALBEDO = vec3(0.0);
}
