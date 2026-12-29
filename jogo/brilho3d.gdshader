shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Luz somada por cima da cena. A cor vem de cada cópia.
// forma: 0 = mancha redonda, 1 = anel, 2 = rastro (forte na ponta, some para trás)
uniform int forma = 0;

void fragment() {
	float a;
	if (forma == 0) {
		float d = length(UV - 0.5) * 2.0;
		a = pow(max(1.0 - d, 0.0), 2.0);
	} else if (forma == 1) {
		float d = length(UV - 0.5) * 2.0;
		a = smoothstep(0.80, 0.94, d) * (1.0 - smoothstep(0.95, 1.0, d)) + 0.10 * step(d, 0.95);
	} else {
		a = pow(UV.y, 1.6) * pow(max(1.0 - abs(UV.x - 0.5) * 2.0, 0.0), 1.2);
	}
	ALBEDO = COLOR.rgb * COLOR.a * a;
}
