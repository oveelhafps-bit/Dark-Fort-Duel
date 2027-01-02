shader_type canvas_item;
// Pintura viva: o fogo dança, os brilhos pulsam, a névoa passa na frente e a cena balança como se tivesse fundo.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec3 nevoa = vec3(0.30, 0.32, 0.38);
uniform float forca_nevoa = 0.30;
// Para onde se olha (-1 a 1): quem está perto anda para um lado e o fundo para o outro, como se houvesse distância
uniform vec2 olhar = vec2(0.0);

void fragment() {
	vec2 uv = UV;
	// A cor do desenho traz na transparência o quanto esta pintura já apareceu: ela chega queimando a anterior
	float veio = COLOR.a;
	float r = texture(ruido, uv * vec2(0.8, 0.5) + vec2(TIME * 0.010, -TIME * 0.006)).r;
	// O meio da pintura (quem está perto) anda mais que as beiradas
	float perto = smoothstep(0.75, 0.15, distance(uv, vec2(0.68, 0.55)));
	uv.x += sin(TIME * 0.33) * 0.0055 * perto;
	uv.y += sin(TIME * 0.21 + 1.0) * 0.0030 * perto;
	uv -= olhar * (vec2(0.0150, 0.0090) * perto - vec2(0.0050, 0.0030));
	vec3 base = texture(TEXTURE, uv).rgb;
	// Só chama de verdade treme: bem clara e amarela. Metal dourado, pano vermelho e céu ficam parados
	float fogo = smoothstep(0.80, 0.97, base.r) * smoothstep(0.38, 0.60, base.g) * smoothstep(0.35, 0.65, base.r - base.b);
	vec2 onda = vec2(texture(ruido, vec2(uv.x * 2.2, uv.y * 1.6 + TIME * 0.22)).r - 0.5,
		texture(ruido, vec2(uv.x * 1.9 + 0.4, uv.y * 1.4 + TIME * 0.27)).r - 0.5);
	vec3 cor = texture(TEXTURE, uv + onda * 0.007 * fogo).rgb;
	cor *= 1.0 + fogo * (0.13 * sin(TIME * 7.3 + r * 9.0) + 0.09 * sin(TIME * 12.1));
	// Olhos e magias: cor forte pulsa devagar
	float maior = max(cor.r, max(cor.g, cor.b));
	float menor = min(cor.r, min(cor.g, cor.b));
	float viva = smoothstep(0.55, 0.9, maior - menor) * smoothstep(0.6, 0.95, maior);
	cor += cor * viva * 0.30 * (0.5 + 0.5 * sin(TIME * 2.1));
	// Duas camadas de névoa, mais fechadas embaixo
	float n = texture(ruido, vec2(UV.x * 0.9 - TIME * 0.013, UV.y * 1.3)).r * 0.6 + texture(ruido, vec2(UV.x * 0.45 + TIME * 0.008, UV.y * 0.8 + 0.3)).r * 0.6;
	float densa = smoothstep(0.42, 0.95, n) * smoothstep(0.25, 1.0, UV.y) * forca_nevoa;
	vec3 tom = mix(nevoa, texture(TEXTURE, vec2(0.12, 0.35), 5.0).rgb * 1.5 + 0.04, 0.65);
	cor = mix(cor, tom, densa);
	float alfa = 1.0;
	if (veio < 0.999) {
		float papel = textureLod(ruido, UV * vec2(0.62, 0.35), 2.0).r * 0.72 + textureLod(ruido, UV * vec2(1.7, 0.96) + 0.3, 1.0).b * 0.10 + (1.0 - UV.x) * 0.40;
		float d = veio * 1.45 - 0.12 - papel;
		alfa = smoothstep(0.0, 0.012, d);
		// Beirada em brasa: branca no corte, laranja, e um escuro de papel queimado atrás
		cor *= mix(0.25, 1.0, smoothstep(0.02, 0.16, d));
		cor += vec3(1.0, 0.42, 0.08) * smoothstep(0.075, 0.0, d) * 1.7 + vec3(1.0, 0.85, 0.55) * smoothstep(0.022, 0.0, d);
	}
	COLOR = vec4(cor, alfa);
}
