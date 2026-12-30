shader_type canvas_item;
render_mode blend_premul_alpha;
// O emblema, com as quatro tochas vivas, um brilho que atravessa o metal e faíscas subindo.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float forca = 1.0;
// Boca de cada tocha, na medida de 0 a 1 da imagem
const vec2 TOCHAS[4] = {vec2(0.2046, 0.381), vec2(0.800, 0.383), vec2(0.208, 0.679), vec2(0.789, 0.679)};

void fragment() {
	vec2 uv = UV;
	float luz = 0.0;
	float perto = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 d = UV - TOCHAS[i];
		float fi = float(i);
		// Da boca para cima a labareda entorta e estica; o metal da tocha fica parado
		float sobe = clamp(-d.y / 0.085, 0.0, 1.0);
		float dentro = smoothstep(0.050, 0.030, abs(d.x)) * smoothstep(0.0, 0.012, -d.y) * smoothstep(0.115, 0.085, -d.y);
		float torto = texture(ruido, vec2(fi * 0.31 + UV.x * 0.7, UV.y * 1.5 + TIME * 0.55)).r - 0.5;
		float fino = texture(ruido, vec2(fi * 0.17 + UV.x * 2.0, UV.y * 3.0 + TIME * 0.95)).b - 0.5;
		uv.x += (torto * 0.060 + fino * 0.022) * sobe * dentro;
		uv.y += (0.10 * sin(TIME * 9.0 + fi * 2.1) + 0.16 * sin(TIME * 5.3 + fi)) * d.y * dentro;
		float treme = 0.75 + 0.25 * sin(TIME * 8.0 + fi * 1.7 + sin(TIME * 3.1 + fi) * 2.0);
		perto = max(perto, dentro);
		luz += exp(-pow(length(d + vec2(0.0, 0.035)) / 0.085, 2.0)) * treme;
	}
	vec4 c = texture(TEXTURE, uv);
	float brasa = smoothstep(0.30, 0.70, c.r - c.b) * perto;
	vec3 cor = c.rgb * (1.12 + 0.55 * brasa * luz);
	// O clarão das tochas bate na pedra e no metal em volta
	cor += vec3(1.0, 0.42, 0.12) * luz * (0.10 + 0.55 * dot(c.rgb, vec3(0.33))) * forca;
	// De tempos em tempos um brilho atravessa o metal (o que é cinza e claro), da esquerda para a direita
	float faixa = fract(TIME * 0.13) * 3.2 - 0.5;
	float cinza = 1.0 - smoothstep(0.10, 0.22, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)));
	cor += vec3(1.0, 0.96, 0.86) * smoothstep(0.16, 0.0, abs(UV.x + UV.y * 0.35 - faixa)) * 1.1 * cinza * smoothstep(0.22, 0.65, dot(c.rgb, vec3(0.33)));
	// Faíscas
	float f = 0.0;
	for (int i = 0; i < 10; i++) {
		float n = float(i);
		float v = fract(TIME * (0.16 + 0.035 * mod(n, 4.0)) + n * 0.37);
		vec2 p = TOCHAS[i % 4] + vec2(0.03 * sin(v * 7.0 + n * 2.0) + 0.02 * (mod(n * 3.0, 5.0) - 2.0) * v, -0.05 - 0.30 * v);
		f += exp(-pow(length(UV - p) / (0.0042 * (1.0 - 0.5 * v)), 2.0)) * (1.0 - v) * smoothstep(0.0, 0.1, v);
	}
	COLOR = vec4(cor * c.a + vec3(1.0, 0.55, 0.18) * f * 1.6 * forca, c.a) * COLOR.a;
}
