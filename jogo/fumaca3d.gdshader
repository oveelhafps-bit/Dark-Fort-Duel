shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Um tufo de fumaça, poeira ou fogo. Cobre o que está atrás (as outras luzes só somam), por isso aparece até na neve.
// INSTANCE_CUSTOM: idade (0 a 1), calor (1 = bola de fogo, 0 = fumaça fria), semente.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 jeito;

void vertex() {
	jeito = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	vec2 q = UV - 0.5;
	float d = length(q) * 2.0;
	vec2 onde = vec2(jeito.z * 7.3, jeito.z * 3.1);
	float n1 = texture(ruido, q * 0.42 + onde + vec2(0.0, jeito.x * 0.10)).r;
	float n2 = texture(ruido, q * 0.95 - onde + vec2(jeito.x * 0.08, 0.0)).r;
	float n = n1 * 0.62 + n2 * 0.38;
	// Miolo cheio, beirada comida pelo ruído; com a idade o buraco cresce
	float corpo = 1.0 - d + (n - 0.5) * 1.15;
	float a = smoothstep(0.06 + jeito.x * 0.42, 0.42 + jeito.x * 0.48, corpo) * smoothstep(1.0, 0.82, d);
	// Luz de cima, sombra embaixo: o tufo fica redondo
	float luz = mix(1.22, 0.58, clamp(UV.y + (n2 - 0.5) * 0.5, 0.0, 1.0));
	vec3 cor = COLOR.rgb * luz;
	float quente = clamp(jeito.y * 1.5 - d * 0.55 + (n - 0.5) * 1.3, 0.0, 1.0);
	vec3 fogo = mix(vec3(0.55, 0.05, 0.0), vec3(1.0, 0.33, 0.03), smoothstep(0.10, 0.45, quente));
	fogo = mix(fogo, vec3(1.0, 0.80, 0.34), smoothstep(0.45, 0.95, quente));
	cor = mix(cor, fogo * 1.7, smoothstep(0.04, 0.30, quente));
	a *= COLOR.a;
	ALBEDO = cor * a;
	ALPHA = a;
}
