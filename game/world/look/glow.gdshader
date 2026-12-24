shader_type spatial;
render_mode unshaded;
// Lit paper and embers.
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 1.25;
}
