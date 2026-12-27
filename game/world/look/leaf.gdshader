shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Leaves, needles, grass: every leaf is one dab of the brush. A whole clump is lit as one round shape, like a painter would.
// COLOR: colour, alpha = how much the wind moves it.
#include "res://world/look/world.gdshaderinc"
#include "res://world/look/wind.gdshaderinc"
#include "res://world/look/thin.gdshaderinc"
uniform float fill = 0.16;
varying vec3 round_normal;
varying vec3 tint;
varying float yard;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	VERTEX = thin(VERTEX, CUSTOM0, MODEL_MATRIX, CAMERA_POSITION_WORLD);
	VERTEX += wind(VERTEX, root, COLOR.a);
	round_normal = normalize(NORMAL);
	yard = smoothstep(47.0, 33.0, length(root.xz));
	// Every plant is mixed from a slightly different puddle of colour
	float a = hash3(floor(root * 3.7) + 5.0), b = hash3(floor(root * 5.1) + 17.0);
	tint = mix(vec3(0.90, 0.97, 1.03), vec3(1.10, 1.02, 0.86), a) * (0.86 + 0.26 * b);
}

void fragment() {
	// Leaves right in front of the lens come apart into dabs and are gone, so they never hide him
	if (dot(VERTEX, VERTEX) < 6.0) {
		float gone = 1.0 - smoothstep(0.9, 2.4, length(VERTEX));
		if (hash3(vec3(floor(FRAGCOORD.xy / 5.0), 3.0)) < gone) discard;
	}
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * tint * mix(vec3(1.0), vec3(0.84, 0.92, 0.98), yard);
	base = mix(base, vec3(dot(base, vec3(0.30, 0.55, 0.15))), yard * 0.50) * mix(1.0, 0.74, yard);     // leaves go grey round the arena
	ALBEDO = base;
	EMISSION = base * fill;
	NORMAL = normalize((VIEW_MATRIX * vec4(round_normal, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0) * mix(0.35, 1.0, ATTENUATION);
	float shade = smoothstep(0.34, 0.36, lit) * 0.55 + smoothstep(0.10, 0.12, lit) * 0.45;
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / PI;
}
