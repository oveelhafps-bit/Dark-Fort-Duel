shader_type spatial;
// O chão: neve, estrada de terra batida e lago congelado, tudo num material só.
// "camada" liga as técnicas uma a uma (0 = cor chapada, 12 = tudo).

uniform int camada = 12;
uniform sampler2D mascara : filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D neve_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D pedra_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D grao_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D espelho : source_color, filter_linear;
uniform vec3 sol = vec3(0.0, 1.0, 0.0);
// O clima (jogo/climas.gd)
uniform int liquido = 0; // 0 gelo, 1 água, 2 lava
uniform vec3 chao_a = vec3(0.66, 0.73, 0.84);
uniform vec3 chao_b = vec3(0.95, 0.96, 0.98);
uniform vec3 moita_cor = vec3(0.25, 0.26, 0.24);
uniform float moita_forca = 0.45;
uniform vec3 terra_a = vec3(0.085, 0.066, 0.058);
uniform vec3 terra_b = vec3(0.21, 0.165, 0.135);
uniform float resto_forca = 0.7;
uniform float molhado_forca = 1.0;
uniform vec3 agua_a = vec3(0.05, 0.10, 0.13);
uniform vec3 agua_b = vec3(0.20, 0.30, 0.35);
uniform vec3 racha_cor = vec3(0.6, 0.72, 0.78);
uniform vec3 faisca = vec3(1.0, 0.86, 0.7);
uniform vec3 atravessa = vec3(0.12, 0.07, 0.055);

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
	float gelo = smoothstep(0.35, 0.65, m.b + (camada >= 1 ? (r2.r - 0.5) * 0.35 : 0.0));

	if (camada < 1) {
		vec3 c = mix(vec3(0.42, 0.33, 0.26), vec3(0.86, 0.9, 0.95), step(0.55, dist));
		ALBEDO = mix(c, vec3(0.55, 0.72, 0.85), step(0.5, m.b));
		ROUGHNESS = 1.0;
	} else {
		// 1. Ruído procedural: borda irregular, terra e neve misturadas
		float borda = dist + (r1.r - 0.5) * 0.42 + (r2.r - 0.5) * 0.22;
		float estrada = 1.0 - smoothstep(0.42, 0.72, borda);
		float sulco = exp(-pow((abs(dist - 0.2) - 0.0) * 13.0, 2.0));
		float resto = smoothstep(0.60, 0.85, r2.r * 0.7 + r1.r * 0.45 - sulco * 0.45);
		vec3 neve = mix(chao_a, chao_b, smoothstep(0.2, 0.75, r1.r * 0.6 + r2.r * 0.4));
		vec3 terra = mix(terra_a, terra_b, r1.b * 0.5 + r2.r * 0.5);
		terra = mix(terra, neve * 0.8, resto * resto_forca);
		float moita = smoothstep(0.66, 0.80, r1.r) * (1.0 - estrada);
		neve = mix(neve, moita_cor * (0.6 + r2.b), moita * moita_forca);
		vec3 cor = mix(neve, terra, estrada);

		vec3 agua = mix(agua_a, agua_b, r1.r);
		float racha = (1.0 - smoothstep(0.0, 0.035, texture(ruido, p * 0.10 + (r1.rb - 0.5) * 0.10).g)) * smoothstep(0.35, 0.65, r1.b);
		float placa = smoothstep(0.66, 0.85, r2.r) * 0.3;
		vec3 quente = vec3(0.0);
		if (liquido == 1) {
			// Folhas e limo boiando perto da beira
			racha = 0.0;
			placa = smoothstep(0.62, 0.70, r2.r) * (1.0 - smoothstep(0.75, 1.0, m.b)) * 0.8;
		} else if (liquido == 2) {
			// Crosta escura que anda devagar, com o fogo aparecendo nas fendas
			vec2 anda = p * 0.16 + vec2(TIME * 0.010, TIME * 0.006) + (r1.rb - 0.5) * 0.12;
			float fenda = 1.0 - smoothstep(0.02, 0.24, texture(ruido, anda).g);
			float mole = smoothstep(0.45, 0.75, texture(ruido, p * 0.09 - TIME * 0.006).r);
			float calor = clamp(fenda + mole * 0.65, 0.0, 1.0);
			racha = 0.0;
			placa = 0.0;
			agua = racha_cor;
			quente = mix(agua_a, agua_b, calor * calor) * calor * (1.5 + 0.25 * sin(TIME * 1.3 + p.x));
		}
		agua = mix(agua, racha_cor, racha * 0.35 + placa);
		cor = mix(cor, agua, gelo);

		// 3. Rugosidade: lama molhada e gelo brilham, neve não
		float rug = 0.95;
		if (camada >= 3) {
			float molhado = molhado_forca * estrada * (1.0 - resto) * smoothstep(0.35, 0.62, r1.b * 0.5 + (1.0 - r2.r) * 0.6);
			rug = mix(0.9, 0.24, molhado);
			cor = mix(cor, cor * 0.55, molhado);
			rug = mix(rug, 0.07 + racha * 0.4 + smoothstep(0.6, 0.8, r2.r) * 0.4, gelo);
			if (liquido == 2) {
				rug = mix(rug, 0.9, gelo);
			}
			SPECULAR = mix(0.4, 0.6, gelo);
			if (liquido == 1) {
				rug = mix(rug, mix(0.10, 0.95, step(0.05, placa)), gelo);
				SPECULAR = mix(SPECULAR, 0.08, step(0.05, placa) * gelo);
			}
		}
		// 2. Normais: a neve ondula, a estrada tem pedra e sulco de carroça
		if (camada >= 2) {
			vec3 n1 = texture(neve_n, p * 0.11).rgb * 2.0 - 1.0;
			vec3 n2 = texture(grao_n, p * 0.45).rgb * 2.0 - 1.0;
			vec3 n3 = texture(pedra_n, p * 0.5).rgb * 2.0 - 1.0;
			vec2 n = mix(n1.xy * 0.85 + n2.xy * 0.30, n3.xy * 0.30 + n1.xy * 0.7 + n2.xy * 0.22, estrada);
			n += vec2(dFdx(sulco), -dFdy(sulco)) * 1.6 * estrada * (1.0 - gelo);
			n = mix(n, n2.xy * 0.05, gelo);
			NORMAL_MAP = vec3(n * 0.5 + 0.5, 1.0);
			NORMAL_MAP_DEPTH = 1.0;
		}
		// 4. Oclusão: escurece onde a luz não entra
		if (camada >= 4) {
			cor *= mix(vec3(0.42, 0.46, 0.62), vec3(1.0), m.g);
			cor *= 1.0 - 0.22 * smoothstep(0.35, 0.55, borda) * (1.0 - smoothstep(0.55, 0.85, borda));
		}
		// 8. Dispersão: a neve acende por dentro contra o sol
		if (camada >= 8) {
			BACKLIGHT = atravessa * (1.0 - estrada) * (1.0 - gelo);
			float brilho = step(0.90, texture(ruido, p * 2.3 + VIEW.xy * 0.02).b);
			EMISSION += faisca * brilho * 0.12 * (1.0 - estrada) * (1.0 - gelo) * m.g;
		}
		// 7. Reflexo: o gelo vira espelho
		if (camada >= 7 && liquido < 2) {
			vec2 q = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + (r2.rb - 0.5) * 0.012;
			float f = 0.75 + 0.25 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
			float limpo = gelo * (1.0 - racha * 0.6) * (1.0 - (liquido == 1 ? placa : smoothstep(0.6, 0.8, r2.r) * 0.7));
			EMISSION += texture(espelho, q).rgb * f * limpo * (liquido == 1 ? 0.55 : 1.0);
			cor *= 1.0 - limpo * 0.8;
		}
		if (liquido == 2 && camada >= 5) {
			// A lava brilha e esquenta o chão em volta
			float beira = smoothstep(0.02, 0.5, m.b) * (1.0 - gelo);
			EMISSION += quente * gelo + agua_a * beira * 0.55;
		}
		ALBEDO = cor;
		ROUGHNESS = rug;
	}
}
