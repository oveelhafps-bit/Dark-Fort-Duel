shader_type spatial;
// O chão: pinturas de chão, estrada e líquido (arte/cena/pinta_*.jpg) juntadas por uma máscara.
// "camada" liga as técnicas uma a uma (0 = cor chapada, 12 = tudo).

uniform int camada = 12;
// R = distância até o meio da estrada, G = sombra de contato, B = lago (0.5 na beira)
uniform sampler2D mascara : filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D neve_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D pintura_chao : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D pintura_terra : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D pintura_agua : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D espelho : source_color, filter_linear;
// O clima (jogo/climas.gd)
uniform int liquido = 0; // 0 gelo, 1 água, 2 lava
uniform vec3 tom_chao = vec3(1.0);
uniform vec3 tom_terra = vec3(1.0);
uniform vec3 tom_agua = vec3(1.0);
// Neve fofa, limo, cinza ou capim liso: cobre parte da pintura, para o olho descansar
uniform vec3 manto = vec3(0.5);
uniform float manto_forca = 0.0;
uniform float molhado_forca = 1.0;
uniform vec3 agua_a = vec3(0.05, 0.10, 0.13);
uniform vec3 agua_b = vec3(0.20, 0.30, 0.35);
uniform vec3 faisca = vec3(1.0, 0.86, 0.7);
uniform vec3 atravessa = vec3(0.12, 0.07, 0.055);

const float CHAO_M = 0.135; // repetições por metro
const float TERRA_M = 0.19;
const vec3 LUZ = vec3(0.30, 0.59, 0.11);

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 m = texture(mascara, UV).rgb;
	float dist = m.r * 2.0;
	vec2 p = mundo.xz;
	vec3 r1 = texture(ruido, p * 0.07).rgb;
	vec3 r2 = texture(ruido, p * 0.31).rgb;
	float agua_b_ = m.b + (r2.r - 0.5) * 0.10 + (r1.r - 0.5) * 0.10;
	float gelo = smoothstep(0.485, 0.515, agua_b_);

	if (camada < 1) {
		vec3 c = mix(vec3(0.42, 0.33, 0.26), vec3(0.86, 0.9, 0.95), step(0.55, dist));
		ALBEDO = mix(c, vec3(0.55, 0.72, 0.85), step(0.5, m.b));
		ROUGHNESS = 1.0;
	} else {
		// 1. Pinturas. O chão usa duas leituras giradas, para a repetição não aparecer
		vec2 u1 = p * CHAO_M;
		vec2 u2 = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) * CHAO_M * 0.83 + 0.37;
		float troca = smoothstep(0.46, 0.56, r1.r + (r2.b - 0.5) * 0.25);
		vec3 chao = mix(texture(pintura_chao, u1).rgb, texture(pintura_chao, u2).rgb, troca) * tom_chao;
		chao *= mix(0.78, 1.16, r1.b);
		float coberto = smoothstep(0.36, 0.60, r1.g * 0.35 + r1.r * 0.65 + (r2.r - 0.5) * 0.25) * manto_forca;
		chao = mix(chao, manto * mix(0.86, 1.08, r2.r), coberto);
		vec2 ut = p * TERRA_M;
		vec3 terra_crua = texture(pintura_terra, ut).rgb;
		vec3 terra = terra_crua * tom_terra;
		// As pedras da estrada (mais claras) avançam na beira e o chão entra nas frestas
		float alto_t = dot(terra_crua, LUZ);
		float borda = dist + (r1.r - 0.5) * 0.24 + (r2.r - 0.5) * 0.20 - (alto_t - 0.18) * 0.5;
		float estrada = 1.0 - smoothstep(0.56, 0.64, borda);
		float sulco = exp(-pow((dist - 0.22) * 9.0, 2.0));
		terra *= 1.0 - 0.28 * sulco;
		terra = mix(terra, manto, smoothstep(0.60, 0.72, r2.r * 0.6 + r1.b * 0.4) * manto_forca * 0.7);
		vec3 cor = mix(chao, terra, estrada);

		// 2. Relevo tirado da própria pintura
		vec2 n = vec2(0.0);
		if (camada >= 2) {
			const float PASSO = 0.0035;
			vec3 a, b, c;
			if (estrada > 0.5) {
				a = textureLod(pintura_terra, ut, 1.0).rgb;
				b = textureLod(pintura_terra, ut + vec2(PASSO, 0.0), 1.0).rgb;
				c = textureLod(pintura_terra, ut + vec2(0.0, PASSO), 1.0).rgb;
			} else {
				a = textureLod(pintura_chao, u1, 1.0).rgb;
				b = textureLod(pintura_chao, u1 + vec2(PASSO, 0.0), 1.0).rgb;
				c = textureLod(pintura_chao, u1 + vec2(0.0, PASSO), 1.0).rgb;
			}
			float forca = estrada > 0.5 ? 3.0 : 2.2 * (1.0 - troca);
			n = vec2(dot(a - b, LUZ), dot(c - a, LUZ)) * forca * (1.0 - coberto * (1.0 - estrada) * 0.8);
			n += (texture(neve_n, p * 0.11).xy * 2.0 - 1.0) * mix(0.6, 0.35, estrada);
		}

		// O líquido
		float fundo = smoothstep(0.50, 0.95, agua_b_);
		vec3 agua = mix(agua_b, agua_a, fundo);
		vec3 quente = vec3(0.0);
		float sujo = 0.0;
		float onda_brilho = 0.0;
		if (liquido == 0) {
			vec3 g = texture(pintura_agua, p * 0.15).rgb * tom_agua;
			agua = g;
			sujo = smoothstep(0.35, 0.75, dot(g, LUZ));
		} else if (liquido == 1) {
			// Raso deixa ver o chão; limo e folhas boiam perto da beira
			agua = mix(chao * 0.45, agua, smoothstep(0.0, 0.35, fundo));
			sujo = smoothstep(0.60, 0.66, r2.r + (0.35 - fundo) * 0.25) * (1.0 - smoothstep(0.3, 0.7, fundo));
			agua = mix(agua, chao, sujo * 0.8);
		} else {
			vec2 anda = vec2(TIME * 0.008, TIME * 0.005);
			vec3 l = texture(pintura_agua, p * 0.17 + anda + (r1.rb - 0.5) * 0.08).rgb;
			agua = l * 0.3;
			float calor = smoothstep(0.10, 0.75, l.r - l.b * 0.5);
			quente = l * tom_agua * calor * (1.5 + 0.3 * sin(TIME * 1.3 + p.x + r1.r * 6.0));
			quente += agua_a * (1.0 - fundo) * 0.5;
		}
		cor = mix(cor, agua, gelo);

		// 3. Rugosidade: lama molhada e gelo brilham, neve não
		float rug = 0.95;
		// Margem: terra encharcada antes da água, com um degrau de sombra
		float margem = smoothstep(0.30, 0.47, agua_b_) * (1.0 - gelo);
		if (camada >= 3) {
			float molhado = molhado_forca * estrada * smoothstep(0.42, 0.66, r1.b * 0.5 + (1.0 - r2.r) * 0.6) * smoothstep(0.30, 0.10, alto_t);
			rug = mix(0.92, 0.22, molhado);
			cor = mix(cor, cor * 0.6, molhado);
			cor *= 1.0 - margem * (liquido == 0 ? 0.35 : 0.55);
			rug = mix(rug, 0.45, margem);
			rug = mix(rug, liquido == 2 ? 0.9 : mix(0.08, 0.7, sujo), gelo);
			SPECULAR = mix(0.4, liquido == 2 ? 0.1 : (liquido == 1 ? 0.12 : 0.6) * (1.0 - sujo * 0.8), gelo);
		}
		if (camada >= 2) {
			vec2 onda_n = vec2(0.0);
			if (liquido == 1) {
				// Ondinhas cruzadas: é nelas que o sol faísca
				onda_n = (texture(neve_n, p * 0.55 + TIME * vec2(0.018, 0.011)).xy + texture(neve_n, p * 0.43 - TIME * vec2(0.013, 0.016)).xy - 1.0) * 0.9;
				onda_brilho = pow(max(0.0, onda_n.x * 0.8 - onda_n.y * 0.6), 2.0);
			}
			NORMAL_MAP = vec3(mix(n, onda_n * 0.5, gelo) * 0.5 + 0.5, 1.0);
			NORMAL_MAP_DEPTH = 1.0;
		}
		// 4. Oclusão: escurece onde a luz não entra, e a estrada fica afundada no chão
		if (camada >= 4) {
			cor *= mix(vec3(0.36, 0.40, 0.55), vec3(1.0), m.g);
			cor *= 1.0 - 0.42 * smoothstep(0.42, 0.58, borda) * (1.0 - smoothstep(0.60, 0.82, borda)) * (1.0 - gelo);
		}
		// Linha clara onde a água encosta: espuma, ou neve na beira do gelo
		float linha = smoothstep(0.490, 0.512, agua_b_) * (1.0 - smoothstep(0.515, 0.55 + 0.012 * sin(TIME * 1.4 + p.x * 3.0), agua_b_));
		if (liquido < 2) {
			cor = mix(cor, mix(chao * 1.3, vec3(0.75, 0.82, 0.88), liquido == 0 ? 0.6 : 0.25), linha * (liquido == 0 ? 0.8 : 0.45));
		}
		// 8. Dispersão: a neve acende por dentro contra o sol
		if (camada >= 8) {
			BACKLIGHT = atravessa * (1.0 - estrada) * (1.0 - gelo);
			float brilho = step(0.90, texture(ruido, p * 2.3 + VIEW.xy * 0.02).b);
			EMISSION += faisca * brilho * 0.12 * (1.0 - estrada) * (1.0 - gelo) * m.g;
		}
		// 7. Reflexo: o gelo vira espelho
		if (camada >= 7 && liquido < 2) {
			vec2 onda = liquido == 1 ? vec2(sin(TIME * 0.9 + p.y * 9.0 + r1.r * 9.0), cos(TIME * 0.7 + p.x * 5.0)) * 0.0022 : vec2(0.0);
			vec2 q = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + (r2.rb - 0.5) * 0.012 + onda;
			float f = 0.75 + 0.25 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
			float limpo = gelo * (1.0 - sujo) * (1.0 - linha) * smoothstep(0.0, 0.3, fundo + 0.08);
			vec3 refletido = texture(espelho, q).rgb * (liquido == 1 ? 0.35 + agua_b * 3.4 : vec3(1.0));
			EMISSION += refletido * f * limpo * (liquido == 1 ? 0.30 + onda_brilho * 2.2 : 0.6);
			// A água tem cor própria: sem isto, fica cinza de tanto refletir o céu
			EMISSION += liquido == 1 ? agua_b * limpo * 0.55 : vec3(0.0);
			cor *= 1.0 - limpo * (liquido == 1 ? 0.7 : 0.45);
		}
		if (liquido == 2 && camada >= 5) {
			// A lava brilha e esquenta o chão em volta
			float beira = smoothstep(0.12, 0.5, agua_b_) * (1.0 - gelo);
			EMISSION += quente * gelo + agua_a * beira * beira * 0.6;
		}
		ALBEDO = cor;
		ROUGHNESS = rug;
	}
}
