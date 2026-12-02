shader_type canvas_item;
// Correção de cores para daltonismo (algoritmo "daltonize"):
// simula como a pessoa vê, mede o que se perdeu e joga essa diferença
// para cores que ela consegue distinguir.
// modo: 1 protanopia · 2 deuteranopia · 3 tritanopia

uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform int modo = 0;

void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	mat3 rgb_lms = mat3(vec3(17.8824, 3.45565, 0.0299566),
						vec3(43.5161, 27.1554, 0.184309),
						vec3(4.11935, 3.86714, 1.46709));
	mat3 lms_rgb = mat3(vec3(0.0809444479, -0.0102485335, -0.000365296938),
						vec3(-0.130504409, 0.0540193266, -0.00412161469),
						vec3(0.116721066, -0.113614708, 0.693511405));
	vec3 lms = rgb_lms * c;
	vec3 sim = lms;
	if (modo == 1) {
		sim.x = 2.02344 * lms.y - 2.52581 * lms.z;
	} else if (modo == 2) {
		sim.y = 0.494207 * lms.x + 1.24827 * lms.z;
	} else if (modo == 3) {
		sim.z = -0.395913 * lms.x + 0.801109 * lms.y;
	}
	vec3 erro = c - lms_rgb * sim;
	vec3 ajuste = vec3(0.0, 0.7 * erro.r + erro.g, 0.7 * erro.r + erro.b);
	if (modo == 3) {
		ajuste = vec3(erro.r + 0.7 * erro.b, erro.g + 0.7 * erro.b, 0.0);
	}
	COLOR = vec4(clamp(c + ajuste, 0.0, 1.0), 1.0);
}
