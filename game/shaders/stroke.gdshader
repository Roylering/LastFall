shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// One stroke of a loaded brush in the air: a line of ink (or red: cannot be guarded) in front, flat colour, a core of bare paper, and dry hairs behind.
// UV.x runs along the stroke, UV.y from its front edge (0) to its back (1). Edges are hard: nothing here glows or blurs.
uniform vec3 body : source_color = vec3(0.2, 0.3, 0.4);
uniform vec3 core : source_color = vec3(0.96, 0.93, 0.85);
uniform vec3 edge : source_color = vec3(0.10, 0.08, 0.07);
uniform float edge_wide = 0.09;
uniform float core_at = 0.40;
uniform float core_wide = 0.13;
uniform float dry = 0.55;       // how far the hairs come apart
uniform float hairs = 26.0;     // how many of them along the stroke
uniform float life = 1.0;       // 0 = nothing left of it
uniform float reach = 1.0;      // how much of the stroke is painted already
uniform float along = 0.0;      // 0: it moves sideways, hairs trail behind it. 1: it was drawn from end to end, hairs at the end
uniform float seed = 0.0;

float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	float u = UV.x, v = UV.y;
	float calm = grain(vec2(u * hairs * 0.22 + seed, 3.0));
	float worn = clamp(1.0 - life, 0.0, 1.0);
	float cut;                    // > 0: painted
	if (along < 0.5) {
		float hair = smoothstep(0.22, 0.62, grain(vec2(u * hairs * 1.6 + seed, v * 1.2))) * 0.55 + smoothstep(0.35, 0.65, grain(vec2(u * hairs * 4.3 - seed, v * 0.7))) * 0.45;      // bristles, not spikes
		cut = min(1.0 - dry * hair - worn * (0.35 + 0.9 * hair) - v, v - 0.05 * calm);
	} else {
		float hair = grain(vec2(v * 9.0 + seed, u * 5.0)) * 0.7 + grain(vec2(v * 23.0 - seed, u * 11.0)) * 0.3;
		cut = min(min(v, 1.0 - v) - 0.06 * calm, (1.0 - dry * hair * smoothstep(0.35, 1.0, u)) - u * smoothstep(0.0, 0.6, u));
		cut = min(cut, 0.95 - hair - worn * 1.15);
	}
	cut = min(cut, reach - u);
	float soft = max(fwidth(cut), 0.0015);
	vec3 c = body * (0.92 + 0.14 * step(0.55, grain(vec2(u * hairs * 0.6 + seed, v * 7.0))));
	float white = core_wide * (0.55 + 0.9 * calm) - abs(v - core_at - 0.10 * (calm - 0.5));
	c = mix(c, core, smoothstep(0.0, max(fwidth(white), 0.002), white));
	float rim = edge_wide * (0.65 + 0.7 * calm) - (along < 0.5 ? v : min(v, 1.0 - v) - 0.06 * calm);
	c = mix(c, edge, smoothstep(0.0, max(fwidth(rim), 0.002), rim));
	ALBEDO = c;
	ALPHA = smoothstep(0.0, soft, cut);
}
