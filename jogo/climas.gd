extends RefCounted
## O clima de cada campo de batalha, na mesma ordem de regras/mapas.gd. Só aparência.
## lagos: [meio, raio] em pixels das regras. liquido: 0 gelo, 1 água, 2 lava.
## arvores: peças sorteadas em roda. mato: [peça, quantas, tamanho].

const CLIMAS := [
	{
		"lagos": [[Vector2(180, 620), Vector2(165, 77.5)]], "liquido": 0,
		"margem": true,
		"arvores": ["pinheiro_0", "pinheiro_1", "pinheiro_2"], "mato": [],
		"chao_a": Color(0.66, 0.73, 0.84), "chao_b": Color(0.95, 0.96, 0.98), "moita": Color(0.25, 0.26, 0.24), "moita_forca": 0.45,
		"terra_a": Color(0.085, 0.066, 0.058), "terra_b": Color(0.21, 0.165, 0.135), "resto": 0.7, "molhado": 1.0,
		"agua_a": Color(0.05, 0.10, 0.13), "agua_b": Color(0.20, 0.30, 0.35), "racha": Color(0.6, 0.72, 0.78),
		"faisca": Color(1.0, 0.86, 0.7), "atravessa": Color(0.12, 0.07, 0.055),
		"ceu_alto": Color(0.16, 0.22, 0.38), "ceu_meio": Color(0.52, 0.40, 0.46), "ceu_baixo": Color(1.0, 0.60, 0.34),
		"nuvem": Color(0.85, 0.58, 0.50), "ceu_sol": Color(1.0, 0.55, 0.25),
		"sol": Color(1.0, 0.70, 0.46), "sol_forca": 1.35, "sol_giro": Vector3(-27, -118, 0), "ambiente": 0.62,
		"nevoa": Color(0.62, 0.45, 0.44), "nevoa_forca": 0.0055, "exposicao": 0.92, "saturacao": 1.12,
		"facho": Color(1.0, 0.62, 0.32), "contorno": Color(1.0, 0.72, 0.48), "frente": Color(0.86, 0.90, 1.0),
		"neve": 1.0, "cor_neve": Color(0.80, 0.84, 0.95), "copa": Color(1, 1, 1, 0), "tinta": Color(1, 1, 1),
		"cai": "neve",
	},
	{
		"lagos": [[Vector2(70, 320), Vector2(110, 75)], [Vector2(330, 650), Vector2(165, 62)], [Vector2(745, 195), Vector2(115, 62)]], "liquido": 1,
		"margem": false,
		"arvores": ["seca", "pinheiro_0", "seca", "pinheiro_2", "pinheiro_1"], "mato": [["junco", 46, 1.0], ["cogumelo", 26, 1.0], ["capim", 110, 1.0]],
		"chao_a": Color(0.060, 0.080, 0.045), "chao_b": Color(0.165, 0.190, 0.095), "moita": Color(0.03, 0.05, 0.035), "moita_forca": 0.6,
		"terra_a": Color(0.17, 0.125, 0.085), "terra_b": Color(0.42, 0.32, 0.215), "resto": 0.2, "molhado": 0.35,
		"agua_a": Color(0.012, 0.03, 0.028), "agua_b": Color(0.03, 0.07, 0.055), "racha": Color(0.045, 0.085, 0.03),
		"faisca": Color(0.0, 0.0, 0.0), "atravessa": Color(0.03, 0.05, 0.02),
		"ceu_alto": Color(0.05, 0.10, 0.15), "ceu_meio": Color(0.17, 0.24, 0.27), "ceu_baixo": Color(0.34, 0.44, 0.42),
		"nuvem": Color(0.22, 0.36, 0.34), "ceu_sol": Color(0.35, 0.50, 0.50),
		"sol": Color(0.78, 0.92, 0.95), "sol_forca": 1.35, "sol_giro": Vector3(-40, -140, 0), "ambiente": 1.25,
		"nevoa": Color(0.20, 0.31, 0.28), "nevoa_forca": 0.010, "exposicao": 1.15, "saturacao": 1.02,
		"facho": Color(0.45, 0.85, 0.75), "contorno": Color(0.62, 1.0, 0.86), "frente": Color(0.80, 1.0, 0.95),
		"neve": 0.55, "cor_neve": Color(0.10, 0.17, 0.05), "copa": Color(0.13, 0.22, 0.13, 0.85), "tinta": Color(0.92, 1.0, 0.92),
		"cai": "vagalume",
	},
	{
		"lagos": [[Vector2(770, 430), Vector2(68, 72)], [Vector2(420, 90), Vector2(170, 46)], [Vector2(110, 640), Vector2(135, 62)]], "liquido": 2,
		"margem": false,
		"arvores": ["seca", "espigao_0", "seca", "espigao_1", "seca"], "mato": [["espigao_0", 16, 0.34], ["espigao_1", 16, 0.30]],
		"chao_a": Color(0.055, 0.050, 0.052), "chao_b": Color(0.17, 0.155, 0.155), "moita": Color(0.30, 0.28, 0.27), "moita_forca": 0.55,
		"terra_a": Color(0.20, 0.135, 0.10), "terra_b": Color(0.46, 0.34, 0.26), "resto": 0.15, "molhado": 0.0,
		"agua_a": Color(0.85, 0.09, 0.01), "agua_b": Color(1.0, 0.45, 0.06), "racha": Color(0.05, 0.03, 0.03),
		"faisca": Color(0.9, 0.25, 0.05), "atravessa": Color(0.0, 0.0, 0.0),
		"ceu_alto": Color(0.16, 0.13, 0.17), "ceu_meio": Color(0.34, 0.23, 0.24), "ceu_baixo": Color(0.90, 0.42, 0.22),
		"nuvem": Color(0.30, 0.18, 0.17), "ceu_sol": Color(1.0, 0.40, 0.12),
		"sol": Color(1.0, 0.76, 0.60), "sol_forca": 1.6, "sol_giro": Vector3(-30, -62, 0), "ambiente": 1.05,
		"nevoa": Color(0.34, 0.19, 0.15), "nevoa_forca": 0.006, "exposicao": 1.08, "saturacao": 1.02,
		"facho": Color(1.0, 0.35, 0.12), "contorno": Color(1.0, 0.50, 0.25), "frente": Color(1.0, 0.92, 0.86),
		"neve": 0.6, "cor_neve": Color(0.30, 0.28, 0.27), "copa": Color(1, 1, 1, 0), "tinta": Color(0.72, 0.68, 0.68),
		"cai": "cinza",
	},
	{
		"lagos": [[Vector2(735, 180), Vector2(120, 62)], [Vector2(90, 640), Vector2(120, 58)]], "liquido": 1,
		"margem": false,
		"arvores": ["bordo_0", "bordo_1", "bordo_2", "bordo_1", "bordo_0", "pinheiro_1", "bordo_2"], "mato": [["capim", 150, 1.0], ["junco", 22, 0.9]],
		"chao_a": Color(0.155, 0.185, 0.055), "chao_b": Color(0.38, 0.37, 0.12), "moita": Color(0.62, 0.24, 0.05), "moita_forca": 0.75,
		"terra_a": Color(0.13, 0.08, 0.05), "terra_b": Color(0.33, 0.215, 0.135), "resto": 0.25, "molhado": 0.35,
		"agua_a": Color(0.03, 0.09, 0.12), "agua_b": Color(0.08, 0.19, 0.22), "racha": Color(0.55, 0.28, 0.08),
		"faisca": Color(0.0, 0.0, 0.0), "atravessa": Color(0.06, 0.05, 0.01),
		"ceu_alto": Color(0.22, 0.38, 0.62), "ceu_meio": Color(0.62, 0.62, 0.62), "ceu_baixo": Color(1.0, 0.78, 0.48),
		"nuvem": Color(1.0, 0.88, 0.72), "ceu_sol": Color(1.0, 0.72, 0.38),
		"sol": Color(1.0, 0.86, 0.62), "sol_forca": 1.75, "sol_giro": Vector3(-38, -125, 0), "ambiente": 0.75,
		"nevoa": Color(0.72, 0.56, 0.36), "nevoa_forca": 0.0045, "exposicao": 0.98, "saturacao": 1.12,
		"facho": Color(1.0, 0.76, 0.40), "contorno": Color(1.0, 0.82, 0.55), "frente": Color(1.0, 0.96, 0.88),
		"neve": 0.55, "cor_neve": Color(0.34, 0.27, 0.07), "copa": Color(0.22, 0.30, 0.10, 0.8), "tinta": Color(1, 1, 1),
		"cai": "folha",
	},
]


## Cor que o shader recebe já como está, sem conversão.
static func v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## Menor que 1 = dentro de um lago (em pixels das regras).
static func no_lago(mapa: int, px: Vector2) -> float:
	var menor := 99.0
	for l in CLIMAS[mapa].lagos:
		menor = minf(menor, ((px - l[0]) / l[1]).length())
	return menor
