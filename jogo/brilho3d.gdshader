shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Luz somada por cima da cena. A cor vem de cada cópia.
// forma: 0 = mancha redonda, 1 = anel, 2 = rastro (forte na ponta, some para trás), 3 = estrela do impacto
uniform int forma = 0;
// Aparelho sem o brilho da tela (glow): cada luz ganha o próprio halo e um pouco mais de força
uniform float halo = 0.0;

void fragment() {
	float a;
	if (forma == 0) {
		float d = length(UV - 0.5) * 2.0;
		a = pow(max(1.0 - d, 0.0), 2.0 - 0.45 * halo);
	} else if (forma == 1) {
		float d = length(UV - 0.5) * 2.0;
		// Fio claro de espessura igual em qualquer tamanho, com um halo para dentro
		float fio = max(fwidth(d) * 1.6, 0.012);
		float linha = 1.0 - smoothstep(0.0, fio, abs(d - 0.95));
		float traco = 0.72 + 0.28 * sin(atan(UV.y - 0.5, UV.x - 0.5) * 12.0 + TIME * 1.5);
		a = linha * traco + 0.34 * pow(min(d / 0.95, 1.0), 7.0) * step(d, 0.95);
	} else if (forma == 3) {
		// Estrela do impacto: quatro pontas finas e um miolo
		vec2 q = abs(UV - 0.5) * 2.0;
		float d = length(q);
		a = pow(max(1.0 - d, 0.0), 3.0) + max(0.0, 1.0 - q.x * 14.0 / max(1.0 - q.y, 0.05)) * (1.0 - q.y) + max(0.0, 1.0 - q.y * 14.0 / max(1.0 - q.x, 0.05)) * (1.0 - q.x);
	} else {
		a = pow(UV.y, 1.6) * pow(max(1.0 - abs(UV.x - 0.5) * 2.0, 0.0), 1.2);
	}
	ALBEDO = COLOR.rgb * COLOR.a * a * (1.0 + 0.35 * halo);
}
