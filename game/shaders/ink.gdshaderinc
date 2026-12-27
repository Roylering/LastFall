// Draws a slightly larger black shell behind each shape: the ink outline.
uniform float width = 0.022;
uniform float vary = 0.0; // 1 = the line swells and thins like a brush pen
uniform int shape = 0; // 0 round, 1 box, 2 cylinder
#include "res://shaders/make_room.gdshaderinc"

#ifndef WHOLE
uniform vec4 hide_past = vec4(0.0);
uniform int cloth = 0;
varying vec3 where;
#endif

void vertex() {
	vec3 dir = NORMAL;
	if (shape == 1) dir = sign(VERTEX);
	if (shape == 2) dir = vec3(normalize(VERTEX.xz + vec2(0.00001)), sign(VERTEX.y)).xzy;
	float press_ = 1.0;
	if (vary > 0.0) {
		vec3 q = VERTEX * 19.0;
		press_ = mix(1.0, 1.0 + 0.62 * sin(q.x + 1.7 * sin(q.y * 0.9)) * sin(q.y * 0.8 + 1.3 * sin(q.z)), vary);
	}
#ifdef WHOLE
	VERTEX = make_room(VERTEX, int(CUSTOM0.y * 255.0 + 0.5)) + dir * width * press_;
#else
	VERTEX = make_room(VERTEX, cloth) + dir * width * press_;
	where = VERTEX;
#endif
}

void fragment() {
#ifndef WHOLE
	if (dot(hide_past.xyz, where) > hide_past.w && dot(hide_past.xyz, hide_past.xyz) > 0.5) discard;
#endif
	ALBEDO = vec3(0.016, 0.012, 0.010);
}
