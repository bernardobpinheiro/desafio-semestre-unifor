shader_type canvas_item;
// Crise de ansiedade (Storyboard #15 / #50): cena dessaturada e vinheta escura nas bordas.
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float forca : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 c = textureLod(tela, SCREEN_UV, 0.0).rgb;
	float cinza = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(cinza), 0.75 * forca);
	float d = distance(SCREEN_UV, vec2(0.5));
	float v = smoothstep(0.35, 0.8, d);
	c = mix(c, vec3(0.12, 0.02, 0.05), v * 0.85 * forca);
	COLOR = vec4(c, 1.0);
}
