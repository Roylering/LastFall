shader_type spatial;
render_mode world_vertex_coords;
// Rocks, wood, plaster, thatch: flat light with a dry-brush shadow edge. Vertex colour is the colour, its alpha says how much moss may settle.
#include "res://world/look/world.gdshaderinc"
uniform vec3 moss : source_color = vec3(0.33, 0.35, 0.22);
uniform float moss_amount = 0.5;
uniform vec4 soot = vec4(-1.9, -19.5, 7.5, 0.55);   // x, z, how far, how dark: smoke stains round Ganzo's fire
uniform float fill = 0.24;
uniform vec3 soil : source_color = vec3(0.45, 0.38, 0.29);
varying vec3 at;
varying vec3 up;

void vertex() {
	at = VERTEX;
	up = NORMAL;
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec3 n = normalize(up);
	vec3 moss_here = moss;
	float amount = moss_amount;
	float foot = 0.0;
	vec3 soil_here = soil;
	if (map_rect.z > 0.0) {
		vec2 q = (at.xz - map_rect.xy) / map_rect.zw;
		vec4 g = texture(ground_map, q);
		vec4 a = texture(area_map, q);
		moss_here = a.rgb;
		amount = a.a;
		soil_here = g.rgb;
		foot = at.y - g.a;
	} else {
		foot = at.y;
	}
	// Washes: big uneven pools of pigment, and the grain of the brush
	float pool = grain3(at * 0.9) * 0.6 + grain3(at * 2.7) * 0.4;
	float hair = grain3(at * vec3(5.0, 38.0, 5.0));
	base *= 0.86 + 0.24 * smoothstep(0.40, 0.56, pool);
	base *= mix(vec3(1.05, 1.0, 0.93), vec3(0.93, 0.99, 1.05), smoothstep(0.35, 0.60, grain3(at * 0.37 + 9.0)));   // warm and cool stretches
	base *= 1.0 + 0.10 * (smoothstep(0.66, 0.80, hair) - smoothstep(0.80, 0.66, 1.0 - hair));
	// Mended straw, fallen plaster, flaked paint: a second surface with a torn, inked edge
	if (UV.y > 0.1) {
		float torn = UV.x - 0.5 + (grain3(at * vec3(6.0, 11.0, 6.0)) - 0.5) * 0.34 + (grain3(at * 23.0) - 0.5) * 0.18;
		vec3 other = UV.y < 0.3 ? vec3(0.440, 0.350, 0.190) : (UV.y < 0.6 ? vec3(0.215, 0.150, 0.098) : (UV.y < 0.8 ? vec3(0.235, 0.185, 0.135) : vec3(0.500, 0.440, 0.335)));
		other *= 0.95 + 0.09 * smoothstep(0.35, 0.65, grain3(at * vec3(3.0, 9.0, 3.0)));
		float edge = smoothstep(0.0, 0.012, torn) * (1.0 - smoothstep(0.012, 0.055, torn));
		base = mix(base, other, smoothstep(0.0, 0.015, torn)) * (1.0 - 0.55 * edge);
	}
	// Moss lies on whatever faces up in the world, in ragged patches with a dark rim
	float ragged = grain3(at * 3.1) * 0.50 + grain3(at * 9.0) * 0.30 + grain3(at * 24.0) * 0.20;
	float bed = n.y * 0.95 + (ragged - 0.5) * 1.25 - mix(1.45, 0.25, amount);
	bed *= 1.0;
	float cover = smoothstep(0.0, 0.035, bed) * step(0.01, COLOR.a) * smoothstep(0.0, 0.5, COLOR.a);
	float rim = smoothstep(0.0, 0.02, bed) * (1.0 - smoothstep(0.03, 0.08, bed));
	vec3 pad = moss_here * (0.80 + 0.40 * smoothstep(0.42, 0.55, grain3(at * 13.0))) * (1.0 - 0.45 * rim);
	base = mix(base, pad, cover);
	// Earth splashed up where a piece enters the ground
	float splash = 1.0 - smoothstep(0.02, 0.05, foot - 0.16 * grain3(vec3(at.x, 0.0, at.z) * 7.0) - 0.05 * ragged);
	base = mix(base, soil_here * 0.80, splash * 0.85 * step(0.01, COLOR.a));
	float stained = 1.0 - smoothstep(soot.z * 0.45, soot.z, length(at.xz - soot.xy) + 2.4 * (ragged - 0.5));
	base *= 1.0 - soot.w * stained;
	ALBEDO = base;
	EMISSION = base * fill * (0.75 + 0.25 * n.y);      // light thrown back by the ground, so shade is never black
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	lit += lit * ((grain3(at * vec3(9.0, 46.0, 9.0)) - 0.5) * 0.45 + (grain3(at * 6.0) - 0.5) * 0.35);
	float shade = smoothstep(0.30, 0.33, lit) * 0.6 + smoothstep(0.02, 0.05, lit) * 0.4;
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / PI;
}
