shader_type spatial;
// Traço escuro em volta do personagem: a mesma malha, um pouco inchada, vista por dentro.
render_mode unshaded, cull_front, shadows_disabled;
#include "res://jogo/balanca.gdshaderinc"
uniform float largura = 0.014;
uniform vec3 cor : source_color = vec3(0.045, 0.025, 0.05);

void vertex() {
	VERTEX = balanca(VERTEX, UV2.x, MODEL_MATRIX[3].xyz, TIME) + NORMAL * largura;
}

void fragment() {
	ALBEDO = cor;
}
