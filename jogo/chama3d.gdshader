shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Labareda: um quadro em pé que sempre olha para a câmera, com o fogo desenhado por ruído que sobe.
// A base fica na origem; a escala da peça é a altura da chama.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float roxo = 0.0;
varying float semente;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float larg = length(MODEL_MATRIX[0].xyz);
	float alt = length(MODEL_MATRIX[1].xyz);
	semente = fract(base.x * 0.731 + base.z * 0.417);
	vec3 lado = INV_VIEW_MATRIX[0].xyz;
	// Meio em pé, meio virada para a câmera: de cima ela continua alta
	vec3 cima = normalize(vec3(0.0, 1.0, 0.0) + INV_VIEW_MATRIX[1].xyz * 0.8);
	vec3 frente = INV_VIEW_MATRIX[2].xyz;
	vec3 mundo = base + lado * VERTEX.x * larg + cima * VERTEX.y * alt + frente * 0.12 * alt;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mundo, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float tt = TIME * 0.85 + semente * 7.0;
	float n1 = texture(ruido, vec2(x * 0.16 + semente, -y * 0.20 + 0.0) + vec2(0.0, tt * 0.33)).r;
	float n2 = texture(ruido, vec2(x * 0.34 - semente, -y * 0.42) + vec2(0.03 * tt, tt * 0.62)).r;
	// A ponta dança mais que a base
	x += (n1 - 0.5) * 1.5 * y + (n2 - 0.5) * 0.7 * y;
	// Gota: larga embaixo, afina em línguas
	float larg = 0.62 * pow(max(1.0 - y, 0.0), 0.75) * smoothstep(-0.05, 0.16, y);
	float corpo = 1.0 - abs(x) / max(larg, 0.001);
	corpo -= (n2 - 0.35) * 1.5 * smoothstep(0.15, 1.0, y);
	float quente = clamp(corpo * (1.15 - y * 0.75), 0.0, 1.0);
	float a = smoothstep(0.02, 0.20, corpo) * smoothstep(1.0, 0.8, y);
	vec3 cor = mix(vec3(0.75, 0.05, 0.0), vec3(1.0, 0.27, 0.02), smoothstep(0.0, 0.30, quente));
	cor = mix(cor, vec3(1.0, 0.62, 0.12), smoothstep(0.25, 0.55, quente));
	cor = mix(cor, vec3(1.0, 0.92, 0.62), smoothstep(0.50, 0.85, quente));
	cor = mix(cor, vec3(0.62 * cor.r + 0.4 * cor.b, 0.55 * cor.g, cor.r), roxo);
	// Fagulhas soltas por cima da ponta
	vec2 g = vec2(UV.x * 7.0 + semente * 9.0, y * 6.0 - TIME * 2.2);
	vec2 cel = floor(g);
	float sorte = fract(sin(dot(cel, vec2(12.99, 78.23))) * 43758.5);
	vec2 dentro = fract(g) - vec2(0.3 + 0.4 * sorte, 0.5);
	float fagulha = step(0.86, sorte) * smoothstep(0.13, 0.03, length(dentro)) * smoothstep(0.35, 0.6, y) * smoothstep(1.0, 0.75, y) * smoothstep(1.0, 0.5, abs(UV.x - 0.5) * 2.0);
	// Metade cobre, metade soma: tem corpo até em cima da neve
	ALBEDO = cor * a * 1.25 * COLOR.rgb + vec3(1.0, 0.5, 0.12) * fagulha;
	ALPHA = a * 0.72;
}
