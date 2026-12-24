shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Far hills: flat washes of ink, paler the farther they stand. Vertex alpha = how much of the mist they are.
uniform vec3 ink : source_color = vec3(0.30, 0.34, 0.33);
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	FOG = vec4(0.0);
}
