// Flat anime light with brushed shadow edges. Vertex colour carries dye fading, dust and wear.
uniform vec3 glow : source_color = vec3(0.0);
#ifdef WHOLE
// A whole body in one piece (tools/armor_builder/whole.gd): what differs from part to part is read from a small picture, two points for each part
uniform sampler2D palette : filter_nearest, repeat_disable;
varying flat vec3 color;
varying flat vec3 stain;
varying flat float hatch;
varying flat float brush;
#else
uniform vec3 color : source_color = vec3(0.8);
uniform float hatch = 1.0;
uniform vec4 hide_past = vec4(0.0); // plane at the mouth of the scabbard: the blade past it is inside
varying vec3 where;
uniform vec3 stain : source_color = vec3(0.0);  // a second dye with a sharp brushed edge. Vertex colour alpha 1 = none, 0 = all of it
uniform float brush = 0.0;       // 1 = cloth: dry-brush shadow edges and a woven grain (needs UVs)
uniform int cloth = 0;
#endif
#include "res://shaders/make_room.gdshaderinc"

float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
#ifdef WHOLE
	int part = int(CUSTOM0.x * 255.0 + 0.5);
	vec4 one = texelFetch(palette, ivec2(part, 0), 0), two = texelFetch(palette, ivec2(part, 1), 0);
	color = one.rgb;
	hatch = one.a;
	stain = two.rgb;
	brush = two.a;
	VERTEX = make_room(VERTEX, int(CUSTOM0.y * 255.0 + 0.5));
#else
	VERTEX = make_room(VERTEX, cloth);
	where = VERTEX;
#endif
}

void fragment() {
#ifndef WHOLE
	if (dot(hide_past.xyz, where) > hide_past.w && dot(hide_past.xyz, hide_past.xyz) > 0.5) discard;
#endif
	vec3 base = color * COLOR.rgb;
	if (brush > 0.0) {
		float fleck = smoothstep(0.74, 0.90, grain(UV * vec2(70.0, 520.0))) - smoothstep(0.80, 0.95, grain(UV * vec2(420.0, 60.0) + 9.0));
		float wash = smoothstep(0.42, 0.50, grain(UV * vec2(9.0, 6.0) + 0.6 * grain(UV * 60.0))) - 0.5;
		base *= 1.0 + brush * (0.07 * fleck + 0.07 * wash);
	}
	if (COLOR.a < 0.98) {
		float wet = 1.0 - COLOR.a + (grain(UV * vec2(190.0, 24.0)) - 0.5) * 0.16 * brush;
		float soft = max(fwidth(wet) * 0.7, 0.012);
		base = mix(base, stain * mix(1.0, 0.92 + 0.16 * grain(UV * vec2(60.0, 300.0)), brush), smoothstep(0.5 - soft, 0.5 + soft, wet));
	}
	ALBEDO = base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = glow;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	if (brush > 0.0) {
		lit += brush * lit * ((grain(UV * vec2(130.0, 16.0)) - 0.5) * 0.42 + (grain(UV * vec2(34.0, 22.0)) - 0.5) * 0.25);
	}
	float shade = smoothstep(0.30, 0.33, lit) * 0.6 + smoothstep(0.02, 0.05, lit) * 0.4;
	float line = step(0.72, fract((FRAGCOORD.x + FRAGCOORD.y) / 7.0));
	shade -= line * (1.0 - shade) * 0.35 * hatch;
	DIFFUSE_LIGHT += max(shade, 0.0) * LIGHT_COLOR / PI;
}
