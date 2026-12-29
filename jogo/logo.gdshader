shader_type canvas_item;
render_mode blend_premul_alpha;
// O nome do jogo em metal quente, com o fogo subindo pelas letras.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float forca = 1.0;
// Alto e pé de cada linha do nome, na medida da imagem
uniform vec2 linha1 = vec2(186.0, 314.0);
uniform vec2 linha2 = vec2(362.0, 536.0);
uniform float divisa = 336.0;

vec3 cor_fogo(float q) {
	return mix(mix(vec3(0.45, 0.04, 0.0), vec3(1.0, 0.36, 0.05), smoothstep(0.05, 0.5, q)), vec3(1.0, 0.86, 0.48), smoothstep(0.5, 1.0, q));
}

void fragment() {
	vec2 tam = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * tam / 360.0;
	vec3 m = texture(TEXTURE, UV).rgb;
	float letra = smoothstep(0.35, 0.65, m.r);

	// Línguas de fogo: procura letra logo abaixo, entortando o caminho com o ruído que sobe
	float fogo = 0.0;
	float grao = fract(sin(dot(floor(UV * tam), vec2(12.99, 78.23))) * 43758.5);
	for (int i = 1; i <= 9; i++) {
		float k = (float(i) - grao * 0.8) / 9.0;
		float sobe = TIME * 0.42;
		float torto = texture(ruido, vec2(p.x * 0.55, p.y * 0.42 + sobe * 0.55)).r - 0.5;
		float fino = texture(ruido, vec2(p.x * 1.6 + 0.3, p.y * 1.0 + sobe * 1.35)).b - 0.5;
		vec2 onde = UV + vec2((torto * 0.10 + fino * 0.035) * k, k * 0.16);
		if (onde.y < 1.0) {
			fogo += texture(TEXTURE, onde).r * (1.0 - k) * 0.42;
		}
	}
	// Buracos que sobem junto: a chama nasce, estica e se solta
	float vivo = texture(ruido, vec2(p.x * 0.8, p.y * 0.55 + TIME * 0.36)).r * 0.65 + texture(ruido, vec2(p.x * 2.1, p.y * 1.3 + TIME * 0.62)).b * 0.5;
	fogo = clamp(fogo * smoothstep(0.38, 0.80, vivo + fogo * 0.22) * 0.95, 0.0, 1.0) * forca;

	// Ouro derretido: claro no alto da letra, brasa no pé, quina iluminada de cima
	vec2 px = TEXTURE_PIXEL_SIZE * 1.5;
	vec2 g = vec2(texture(TEXTURE, UV + vec2(px.x, 0.0)).g - texture(TEXTURE, UV - vec2(px.x, 0.0)).g,
		texture(TEXTURE, UV + vec2(0.0, px.y)).g - texture(TEXTURE, UV - vec2(0.0, px.y)).g);
	float y = UV.y * tam.y;
	float alto = y < divisa ? smoothstep(linha1.x, linha1.y, y) : smoothstep(linha2.x, linha2.y, y);
	vec3 metal = mix(vec3(1.0, 0.95, 0.78), vec3(0.98, 0.66, 0.24), smoothstep(0.0, 0.50, alto));
	metal = mix(metal, vec3(0.62, 0.13, 0.03), smoothstep(0.48, 1.0, alto));
	float quina = clamp(dot(g, vec2(0.5, 1.0)) * 5.0, -1.0, 1.0);
	metal += vec3(1.0, 0.85, 0.55) * max(quina, 0.0) * 0.55;
	metal *= 1.0 + min(quina, 0.0) * 0.55;
	float treme = 0.75 + 0.25 * sin(TIME * 5.0 + p.x * 4.0) * texture(ruido, vec2(p.x * 0.4, TIME * 0.2)).r;
	// Um brilho passa pelo nome de vez em quando
	float faixa = fract(TIME * 0.16) * 3.2 - 0.6;
	metal += vec3(1.0, 0.9, 0.65) * smoothstep(0.10, 0.0, abs(UV.x + UV.y * 0.35 - faixa)) * 0.7;

	// Contorno escuro para ler em cima de qualquer pintura
	float volta = smoothstep(0.02, 0.30, m.g);
	vec3 cor = vec3(0.0);
	float a = volta * 0.92;
	cor = mix(cor, vec3(0.05, 0.02, 0.02) * a, 1.0);
	cor = mix(cor, metal, letra);
	a = max(a, letra);
	// Halo e chama somam luz
	cor += vec3(1.0, 0.32, 0.06) * m.b * 0.34 * treme * forca * (1.0 - letra);
	cor += cor_fogo(fogo) * fogo * mix(0.8, 0.07, letra);
	a = max(a, fogo * 0.55);
	COLOR = vec4(cor, a) * COLOR.a;
}
