shader_type canvas_item;
// Campus desfocado atrás do tablet e do celular (Storyboard #08, #09, #32...).
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float forca : hint_range(0.0, 6.0) = 3.0;

void fragment() {
	vec4 c = vec4(0.0);
	vec2 px = SCREEN_PIXEL_SIZE * 6.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			c += textureLod(tela, SCREEN_UV + vec2(float(x), float(y)) * px, forca);
		}
	}
	COLOR = vec4(c.rgb / 25.0 * 0.85, 1.0);
}
