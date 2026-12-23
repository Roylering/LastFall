shader_type canvas_item;
// While you plan, the world turns into an ink drawing on paper.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount = 0.0;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 paper = mix(vec3(0.10, 0.12, 0.17), vec3(0.80, 0.84, 0.88), smoothstep(0.05, 0.9, g));
	COLOR = vec4(mix(c, paper, amount * 0.9), 1.0);
}
