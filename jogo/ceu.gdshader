shader_type sky;
// O céu de cada clima: cor no horizonte, no meio e no alto (jogo/climas.gd).
uniform vec3 alto = vec3(0.16, 0.22, 0.38);
uniform vec3 meio = vec3(0.52, 0.40, 0.46);
uniform vec3 baixo = vec3(1.0, 0.60, 0.34);
uniform vec3 cor_nuvem = vec3(0.85, 0.58, 0.50);
uniform vec3 cor_sol = vec3(1.0, 0.55, 0.25);
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(baixo, meio, smoothstep(0.0, 0.22, h));
	c = mix(c, alto, smoothstep(0.15, 0.7, h));
	vec2 p = EYEDIR.xz / (h + 0.18);
	float n = texture(ruido, p * 0.06).r * 0.65 + texture(ruido, p * 0.17 + 0.3).r * 0.35;
	float nuvem = smoothstep(0.42, 0.72, n) * smoothstep(0.0, 0.25, h);
	c = mix(c, cor_nuvem, nuvem * 0.55);
	if (LIGHT0_ENABLED) {
		float d = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		c += cor_sol * (pow(d, 6.0) * 0.5 + pow(d, 90.0) * 2.0);
	}
	COLOR = mix(meio * 0.5, c, smoothstep(-0.12, 0.02, EYEDIR.y));
}
