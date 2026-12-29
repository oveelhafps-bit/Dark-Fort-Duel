shader_type canvas_item;
render_mode blend_premul_alpha;
// O logotipo pintado, com a lava pulsando, os olhos acesos e o fogo subindo da coroa e das letras.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float forca = 1.0;
// Olhos da caveira, na medida de 0 a 1 da imagem
uniform vec2 olho_e = vec2(0.448, 0.327);
uniform vec2 olho_d = vec2(0.580, 0.327);

vec3 cor_fogo(float q) {
	return mix(mix(vec3(0.45, 0.04, 0.0), vec3(1.0, 0.36, 0.05), smoothstep(0.05, 0.5, q)), vec3(1.0, 0.86, 0.48), smoothstep(0.5, 1.0, q));
}

float quente(vec4 c) {
	return smoothstep(0.35, 0.75, c.r - c.b) * c.a;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float h = quente(c);
	// A lava respira: ondas claras correm pelas rachaduras
	float onda = texture(ruido, UV * 0.9 + vec2(TIME * 0.05, TIME * 0.11)).r;
	float pulso = 0.80 + 0.9 * smoothstep(0.35, 0.75, onda) + 0.10 * sin(TIME * 3.0);
	vec3 cor = c.rgb * mix(1.12, pulso, h);
	// Um brilho passa pelo metal de vez em quando
	float faixa = fract(TIME * 0.14) * 3.4 - 0.6;
	cor += vec3(1.0, 0.92, 0.75) * smoothstep(0.09, 0.0, abs(UV.x + UV.y * 0.35 - faixa)) * 0.45 * smoothstep(0.12, 0.5, dot(c.rgb, vec3(0.33)));
	// Línguas de fogo: procura brasa logo abaixo, entortando o caminho com o ruído que sobe
	float fogo = 0.0;
	float grao = fract(sin(dot(floor(UV / TEXTURE_PIXEL_SIZE), vec2(12.99, 78.23))) * 43758.5);
	for (int i = 1; i <= 7; i++) {
		float k = (float(i) - grao * 0.8) / 7.0;
		float torto = texture(ruido, vec2(UV.x * 1.1, UV.y * 0.8 + TIME * 0.23)).r - 0.5;
		float fino = texture(ruido, vec2(UV.x * 3.1 + 0.3, UV.y * 2.0 + TIME * 0.57)).b - 0.5;
		vec2 onde = UV + vec2((torto * 0.10 + fino * 0.04) * k, k * 0.11);
		if (onde.y < 1.0) {
			fogo += quente(texture(TEXTURE, onde)) * (1.0 - k) * 0.42;
		}
	}
	float vivo = texture(ruido, vec2(UV.x * 1.6, UV.y * 1.1 + TIME * 0.36)).r * 0.65 + texture(ruido, vec2(UV.x * 4.2, UV.y * 2.6 + TIME * 0.62)).b * 0.5;
	fogo = clamp(fogo * smoothstep(0.42, 0.85, vivo + fogo * 0.2), 0.0, 1.0) * forca;
	// Olhos: brasa que tremula lá no fundo
	vec2 q = vec2(1.0, 0.92);
	float olho = exp(-pow(length((UV - olho_e) * q) / 0.026, 2.0)) + exp(-pow(length((UV - olho_d) * q) / 0.026, 2.0));
	float halo = exp(-pow(length((UV - olho_e) * q) / 0.058, 2.0)) + exp(-pow(length((UV - olho_d) * q) / 0.058, 2.0));
	float treme = 0.82 + 0.18 * sin(TIME * 7.0 + sin(TIME * 2.3) * 3.0);
	vec3 luz = (vec3(1.0, 0.78, 0.30) * olho + vec3(0.95, 0.16, 0.02) * halo * 0.75) * treme * forca;
	// Dentro das letras o fogo quase não aparece, para ler bem
	float letra = smoothstep(0.50, 0.53, UV.y) * c.a;
	vec3 soma = cor_fogo(fogo) * fogo * mix(0.75, 0.10, max(letra, smoothstep(0.3, 0.9, c.a) * 0.6)) + luz;
	float a = max(c.a, fogo * 0.5 * (1.0 - c.a));
	COLOR = vec4(cor * c.a + soma, a) * COLOR.a;
}
