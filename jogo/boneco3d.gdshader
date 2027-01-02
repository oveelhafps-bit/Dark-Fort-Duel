shader_type spatial;
render_mode cull_back;
#include "res://jogo/balanca.gdshaderinc"
// Material dos personagens. "camada" liga as técnicas uma a uma, como no cenário:
// 1 forma, 2 cor, 3 ruído, 4 relevo, 5 metal e rugosidade, 6 sombra nas dobras,
// 7 desgaste nas quinas, 8 luz de contorno e luz que atravessa, 9 luz própria.
//
// O que cada ponto traz da escultura:
// COLOR = cor + sombra nas dobras; UV = metal, luz própria; UV2 = quanto balança;
// CUSTOM0 = quina, ruído largo, ruído fino, sujeira.
uniform int camada = 9;
uniform sampler2D grao : repeat_enable, filter_linear_mipmap;
uniform vec3 contorno : source_color = vec3(1.0, 0.72, 0.48);
uniform float forca_contorno = 0.9;
// Na partida a estrada é escura e a câmera fica longe: os personagens ganham luz de presença
uniform float claro = 0.0;
// Neve assentada no que olha para cima (torres)
uniform float neve = 0.0;
uniform vec3 cor_neve = vec3(0.80, 0.84, 0.95);
// Outros climas: cor da folhagem e da neve que já vêm na malha (a = quanto troca) e tinta geral
uniform vec4 copa = vec4(1.0, 1.0, 1.0, 0.0);
// Neve já esculpida na malha vira a cobertura do clima (limo, cinza, folhas)
uniform float troca_neve = 0.0;
uniform vec3 tinta_geral = vec3(1.0);
// Castelo do rival na Guerra: o que é vermelho vira roxo
uniform float roxo = 0.0;
// Árvores: a copa balança devagar
uniform float vento = 0.0;
// Ouro Podre: o caldo verde que brilha vira ouro
uniform float dourado = 0.0;
// Item lendário: as mesmas cores, só que com acabamento melhor (pedra talhada, metal polido, quinas vivas)
uniform float lenda = 0.0;
varying float cima_local;
// Veneno, fogo, gelo: a cor sobe dos pés e acende a beirada; o desenho do boneco continua aparecendo.
// COLOR.a da cópia = 1 sem nada; abaixo disso, quanto do corpo está tomado (a cor vem em COLOR.rgb da cópia).
varying float altura;

varying vec4 estado;
uniform float gente = 0.0;

varying vec3 local;
varying vec4 extra;
varying vec3 tinta;

void vertex() {
	extra = CUSTOM0;
	altura = 0.0;
	estado = vec4(0.0);

	if (gente > 0.0) {
		estado = vec4(INSTANCE_CUSTOM.rgb, INSTANCE_CUSTOM.a);
		// Altura do ponto no corpo inteiro, para o volume e para o estado subir dos pés
		altura = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	}
	extra.x = extra.x * 2.0 - 1.0;
	VERTEX = balanca(VERTEX, UV2.x, MODEL_MATRIX[3].xyz, TIME);
	if (vento > 0.0) {
		vec3 onde = MODEL_MATRIX[3].xyz;
		VERTEX.xz += vento * VERTEX.y * VERTEX.y * vec2(sin(TIME * 1.1 + onde.x * 0.6 + onde.z), 0.6 * sin(TIME * 0.8 + onde.z * 0.7));
	}
	local = VERTEX;
	cima_local = NORMAL.y;
}

void fragment() {
	vec3 cor = pow(COLOR.rgb, vec3(2.2));
	float ao = COLOR.a;
	bool folha = COLOR.g > COLOR.r + 0.02 && UV.y < 0.1;
	if (copa.a > 0.0 && folha) {
		float forca = dot(cor, vec3(0.3, 0.6, 0.1));
		cor = mix(cor, copa.rgb * (0.35 + 2.6 * min(forca, 0.5)), copa.a);
	}
	cor *= tinta_geral;
	cor = mix(cor, vec3(cor.r * 0.62, cor.g * 0.85, max(cor.b, cor.r * 1.05)), roxo);
	if (dourado > 0.0 && COLOR.g > COLOR.r + 0.02 && UV.y >= 0.1) {
		cor = mix(cor, vec3(1.0, 0.55, 0.06) * (0.25 + max(cor.g, cor.r)), dourado);
	}
	float metal = UV.x;
	float luz = UV.y;
	if (troca_neve > 0.0) {
		float menor = min(COLOR.r, min(COLOR.g, COLOR.b));
		float maior = max(COLOR.r, max(COLOR.g, COLOR.b));
		float branco = smoothstep(0.55, 0.72, menor) * (1.0 - smoothstep(0.10, 0.18, maior - menor)) * (1.0 - step(0.12, luz)) * troca_neve;
		cor = mix(cor, cor_neve, branco);
		luz *= 1.0 - branco;
	}
	float quina = extra.x;
	vec3 n = NORMAL;
	float rug = 0.85;

	if (camada < 2) {
		cor = vec3(0.42);
	}
	vec3 g1 = texture(grao, local.xy * 2.6).rgb;
	vec3 g2 = texture(grao, local.zy * 2.6 + 0.37).rgb;
	float fino = mix(g1.b, g2.b, 0.5);
	if (camada >= 3) {
		// Manchas largas e grão fino: nada tem uma cor só
		cor *= 0.72 + 0.56 * extra.y;
		cor *= 0.84 + 0.32 * fino;
		vec3 sujeira = vec3(0.045, 0.03, 0.022);
		cor = mix(cor, sujeira, smoothstep(0.52, 0.78, extra.z) * 0.45 * extra.w);
	}
	if (camada >= 4) {
		vec3 torto = vec3(g1.r - 0.5, g2.b - 0.5, g1.b - 0.5) * mix(0.55, 0.28, metal);
		n = normalize(n + torto);
	}
	if (camada >= 5) {
		rug = mix(0.82, 0.30, metal) + (extra.y - 0.5) * 0.35 + (fino - 0.5) * 0.25;
		METALLIC = metal * 0.5;
		SPECULAR = mix(0.35, 0.6, metal);
	}
	if (camada >= 6) {
		// A dobra não fica preta: puxa para um tom frio e escuro
		cor *= mix(vec3(0.16, 0.13, 0.20), vec3(1.0), ao);
	}
	if (camada >= 7) {
		float gasta = smoothstep(0.16, 0.55, quina + (extra.z - 0.5) * 0.5);
		vec3 clara = mix(cor * 1.7 + 0.03, vec3(0.62, 0.64, 0.68), metal * 0.75);
		cor = mix(cor, clara, gasta * mix(0.45, 0.8, metal));
		rug = mix(rug, 0.22, gasta * metal);
		cor *= 1.0 - 0.55 * smoothstep(0.08, 0.5, -quina);
	}
	if (lenda > 0.0) {
		float livre = lenda * (1.0 - clamp(luz * 8.0, 0.0, 1.0));
		// Cor mais limpa e mais cheia, com mais diferença entre a luz e a sombra
		float tom = dot(cor, vec3(0.3, 0.55, 0.15));
		vec3 rica = max(mix(vec3(tom), cor, 1.18), vec3(0.0));
		rica *= mix(0.50, 1.75, smoothstep(0.30, 0.95, ao));
		// Veio fino da pedra e da madeira, que a comum não tem
		vec3 f1 = texture(grao, local.xy * 7.5).rgb;
		vec3 f2 = texture(grao, local.zy * 7.5 + 0.21).rgb;
		rica *= 0.72 + 0.56 * mix(f1.g, f2.g, 0.5);
		// Quinas lapidadas: um fio claro da própria cor
		float fio = smoothstep(0.10, 0.34, quina);
		rica = mix(rica, rica * 1.7 + 0.06, fio * 0.8);
		// Clarear sem estourar: o vermelho preso no máximo faria a madeira virar ouro
		rica *= 0.62 / max(0.62, max(rica.r, max(rica.g, rica.b)));
		cor = mix(cor, rica, livre);
		rug = mix(rug, mix(rug * 0.72, 0.16, metal), livre);
		METALLIC = mix(METALLIC, metal * 0.82, livre);
		SPECULAR = mix(SPECULAR, 0.72, livre);
		// Um brilho de coisa polida passa de baixo para cima de vez em quando, na própria cor
		float passa = fract(TIME * 0.16) * 7.0 - 1.0;
		EMISSION += (cor + 0.06) * smoothstep(0.22, 0.0, abs(local.y + local.x * 0.35 - passa)) * (0.35 + 0.9 * fio) * livre;
		n = normalize(n + (vec3(f1.r, f2.r, f1.b) - 0.5) * 0.16 * livre * (1.0 - metal));
	}
	if (camada >= 8) {
		float r = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
		vec3 cima = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
		EMISSION += contorno * r * forca_contorno * (0.35 + 0.65 * clamp(cima.y + 0.35, 0.0, 1.0)) * (0.10 + cor) * mix(0.15, 1.0, ao);
		BACKLIGHT = cor * 0.35 * (1.0 - metal);
	}
	if (gente > 0.0) {
		// Volume pintado: pés mais escuros, cabeça e ombros mais claros. De longe o corpo se lê de uma vez
		float sobe = smoothstep(0.0, 2.1, altura);
		cor *= mix(vec3(0.52, 0.48, 0.60), vec3(1.16, 1.12, 1.06), sobe);
		if (estado.a > 0.0) {
			float tom = dot(cor, vec3(0.35, 0.5, 0.15));
			float tomado = estado.a * (1.0 - smoothstep(0.05, 1.35, altura + (extra.y - 0.5) * 0.7));
			float beira = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.2);
			cor = mix(cor, estado.rgb * (0.25 + 1.5 * tom), tomado * 0.46);
			EMISSION += estado.rgb * (beira * 0.42 * estado.a + tomado * 0.05);
		}
	}
	if (camada >= 9) {
		vec3 brasa = pow(COLOR.rgb, vec3(2.2));
		if (dourado > 0.0 && COLOR.g > COLOR.r + 0.02) {
			brasa = vec3(1.0, 0.55, 0.06) * max(brasa.g, brasa.r);
		}
		EMISSION += brasa * luz * 2.4;
	}
	if (neve > 0.0) {
		float q = smoothstep(0.93, 1.03, cima_local + (extra.y - 0.5) * 0.7 + (fino - 0.5) * 0.25) * neve * (1.0 - clamp(luz * 20.0, 0.0, 1.0)) * smoothstep(0.35, 0.7, ao);
		cor = mix(cor, cor_neve, q);
		rug = mix(rug, 0.85, q);
		METALLIC *= 1.0 - q;
	}
	EMISSION += cor * claro * mix(0.35, 1.0, ao);
	NORMAL = n;
	ALBEDO = clamp(cor, 0.0, 1.0);
	ROUGHNESS = clamp(rug, 0.12, 1.0);
}
