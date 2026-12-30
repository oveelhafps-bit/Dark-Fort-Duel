extends RefCounted
## O clima de cada campo de batalha, na mesma ordem de regras/mapas.gd. Só aparência.
## lagos: [meio, raio] em pixels das regras. liquido: 0 gelo, 1 água, 2 lava.
## pinta: pinturas de arte/cena (chão, estrada, líquido); tom_*: cor que multiplica cada uma.
## manto: neve fofa, limo ou cinza lisa por cima do chão, e quanto cobre.
## arvores: peças sorteadas em roda. mato: [peça, quantas, tamanho].

const CLIMAS := [
	{
		"lagos": [[Vector2(180, 620), Vector2(165, 77.5)]], "liquido": 0,
		"margem": true,
		"arvores": ["pinheiro_0", "pinheiro_1", "pinheiro_2"], "mato": [],
		"pinta": ["neve", "terra0", "gelo"], "tom_chao": Color(1.05, 1.05, 1.05), "tom_terra": Color(0.62, 0.74, 0.95), "tom_agua": Color(1.0, 1.0, 1.0),
		"manto": Color(0.80, 0.86, 0.95, 0.88),
		"molhado": 1.0,
		"agua_a": Color(0.05, 0.10, 0.13), "agua_b": Color(0.20, 0.30, 0.35),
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
		"pinta": ["brejo", "terra1", "brejo"], "tom_chao": Color(1.15, 1.25, 1.0), "tom_terra": Color(1.25, 1.2, 1.0), "tom_agua": Color(1, 1, 1),
		"manto": Color(0.032, 0.058, 0.026, 0.72),
		"molhado": 0.35,
		"agua_a": Color(0.012, 0.03, 0.028), "agua_b": Color(0.03, 0.07, 0.055),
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
		"pinta": ["cinza", "terra2", "lava"], "tom_chao": Color(1.35, 1.15, 1.10), "tom_terra": Color(1.15, 1.10, 1.12), "tom_agua": Color(1.15, 1, 1),
		"manto": Color(0.085, 0.078, 0.080, 0.5),
		"molhado": 0.0,
		"agua_a": Color(0.85, 0.09, 0.01), "agua_b": Color(1.0, 0.45, 0.06),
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
		"pinta": ["bosque", "terra3", "bosque"], "tom_chao": Color(1.9, 1.35, 1.2), "tom_terra": Color(1.35, 1.2, 1.15), "tom_agua": Color(1, 1, 1),
		"manto": Color(0.105, 0.085, 0.018, 0.5),
		"molhado": 0.35,
		"agua_a": Color(0.01, 0.075, 0.10), "agua_b": Color(0.05, 0.20, 0.20),
		"faisca": Color(0.0, 0.0, 0.0), "atravessa": Color(0.06, 0.05, 0.01),
		"ceu_alto": Color(0.22, 0.38, 0.62), "ceu_meio": Color(0.62, 0.62, 0.62), "ceu_baixo": Color(1.0, 0.78, 0.48),
		"nuvem": Color(1.0, 0.88, 0.72), "ceu_sol": Color(1.0, 0.72, 0.38),
		"sol": Color(1.0, 0.86, 0.62), "sol_forca": 1.75, "sol_giro": Vector3(-38, -125, 0), "ambiente": 0.75,
		"nevoa": Color(0.72, 0.56, 0.36), "nevoa_forca": 0.0045, "exposicao": 0.98, "saturacao": 1.12,
		"facho": Color(1.0, 0.76, 0.40), "contorno": Color(1.0, 0.82, 0.55), "frente": Color(1.0, 0.96, 0.88),
		"neve": 0.55, "cor_neve": Color(0.34, 0.27, 0.07), "copa": Color(0.22, 0.30, 0.10, 0.8), "tinta": Color(1, 1, 1),
		"cai": "folha",
	},
	# Cripta Verde: pilares e sarcófagos no escuro, com água parada que brilha
	{
		"lagos": [[Vector2(320, 690), Vector2(190, 52)], [Vector2(560, 90), Vector2(230, 50)], [Vector2(60, 660), Vector2(90, 60)]], "liquido": 1,
		"margem": false, "vento": 0.0, "seca": false,
		"arvores": ["coluna_0", "coluna_1", "coluna_0", "coluna_0", "coluna_1"], "mato": [["cogumelo", 34, 1.1]],
		"soltos": [["tumba_0", 0.95], ["coluna_1", 0.6], ["tumba_0", 0.85]],
		"fixos": [["coluna_1", Vector3(-6.0, 0, 1.0), 0.8, 0.4], ["coluna_1", Vector3(-2.4, 0, 5.3), 0.8, 1.9], ["coluna_1", Vector3(1.2, 0, -4.4), 0.8, 2.6], ["coluna_1", Vector3(5.6, 0, 5.4), 0.8, 0.9]],
		"tochas": [[Vector3(-6.0, 0.98, 1.0), 0.6], [Vector3(-2.4, 0.98, 5.3), 0.6], [Vector3(1.2, 0.98, -4.4), 0.6], [Vector3(5.6, 0.98, 5.4), 0.6]],
		"pinta": ["cripta", "terra4", "brejo"], "tom_chao": Color(1.25, 1.45, 1.35), "tom_terra": Color(2.3, 2.15, 1.75), "tom_agua": Color(0.7, 1.3, 1.0),
		"manto": Color(0.028, 0.050, 0.040, 0.45),
		"molhado": 0.5,
		"agua_a": Color(0.01, 0.10, 0.06), "agua_b": Color(0.05, 0.34, 0.20),
		"faisca": Color(0.0, 0.1, 0.05), "atravessa": Color(0.01, 0.07, 0.03),
		"ceu_alto": Color(0.04, 0.09, 0.10), "ceu_meio": Color(0.10, 0.20, 0.19), "ceu_baixo": Color(0.16, 0.34, 0.28),
		"nuvem": Color(0.12, 0.26, 0.22), "ceu_sol": Color(0.25, 0.55, 0.42),
		"sol": Color(0.70, 1.0, 0.86), "sol_forca": 1.25, "sol_giro": Vector3(-48, -120, 0), "ambiente": 1.45,
		"nevoa": Color(0.08, 0.20, 0.16), "nevoa_forca": 0.012, "exposicao": 1.2, "saturacao": 1.10,
		"facho": Color(0.30, 0.95, 0.65), "contorno": Color(0.55, 1.0, 0.78), "frente": Color(0.90, 1.0, 0.94),
		"neve": 0.35, "cor_neve": Color(0.10, 0.24, 0.13), "copa": Color(1, 1, 1, 0), "tinta": Color(0.70, 0.80, 0.76),
		"cai": "vagalume",
	},
	# Porto Afundado: o mar dos dois lados, estrada de tábuas e barcos naufragados
	{
		"lagos": [[Vector2(60, 700), Vector2(330, 105)], [Vector2(560, 60), Vector2(330, 88)], [Vector2(-40, 90), Vector2(200, 70)], [Vector2(620, 730), Vector2(260, 60)]], "liquido": 1,
		"margem": false, "vento": 0.004,
		"arvores": ["poste_0", "seca", "poste_0", "poste_0", "barril_0"], "mato": [["capim", 60, 0.9], ["junco", 40, 1.0], ["barril_0", 9, 0.75]],
		"soltos": [["barril_0", 0.95], ["poste_0", 0.7], ["barril_0", 0.8]],
		"fixos": [["barco_0", Vector3(-6.6, -0.12, 5.9), 1.0, 1.9], ["barco_0", Vector3(0.6, -0.12, -5.5), 0.95, -1.1], ["barco_0", Vector3(3.6, -0.15, 6.4), 0.8, 1.2]],
		"pinta": ["porto", "terra5", "brejo"], "tom_chao": Color(1.05, 1.10, 1.15), "tom_terra": Color(2.1, 1.8, 1.55), "tom_agua": Color(0.6, 1.0, 1.25),
		"manto": Color(0.10, 0.105, 0.095, 0.45),
		"molhado": 0.8,
		"agua_a": Color(0.01, 0.055, 0.09), "agua_b": Color(0.05, 0.20, 0.27),
		"faisca": Color(0.25, 0.3, 0.35), "atravessa": Color(0.02, 0.05, 0.05),
		"ceu_alto": Color(0.12, 0.20, 0.32), "ceu_meio": Color(0.34, 0.42, 0.50), "ceu_baixo": Color(0.72, 0.66, 0.58),
		"nuvem": Color(0.44, 0.50, 0.56), "ceu_sol": Color(0.85, 0.75, 0.60),
		"sol": Color(0.92, 0.95, 1.0), "sol_forca": 1.5, "sol_giro": Vector3(-38, -135, 0), "ambiente": 1.0,
		"nevoa": Color(0.34, 0.42, 0.48), "nevoa_forca": 0.0085, "exposicao": 1.05, "saturacao": 1.05,
		"facho": Color(0.70, 0.85, 1.0), "contorno": Color(0.75, 0.92, 1.0), "frente": Color(0.95, 0.98, 1.0),
		"neve": 0.35, "cor_neve": Color(0.20, 0.26, 0.18), "copa": Color(0.20, 0.26, 0.16, 0.5), "tinta": Color(0.92, 0.95, 1.0),
		"cai": "nevoeiro",
	},
	# Vale da Guerra: lama pisada ao entardecer
	{
		"lagos": [[Vector2(500, 660), Vector2(120, 45)]], "liquido": 1,
		"margem": false,
		"arvores": ["seca", "pinheiro_0", "seca", "pinheiro_2"], "mato": [["capim", 90, 0.9]],
		"soltos": [["barril_0", 0.9], ["coluna_1", 0.6]],
		"pinta": ["guerra", "terra4", "brejo"], "tom_chao": Color(0.86, 0.90, 0.92), "tom_terra": Color(2.7, 2.15, 1.65), "tom_agua": Color(1, 0.9, 0.9),
		"manto": Color(0.115, 0.080, 0.050, 0.45),
		"molhado": 0.4,
		"agua_a": Color(0.05, 0.03, 0.025), "agua_b": Color(0.22, 0.10, 0.07),
		"faisca": Color(0.4, 0.15, 0.08), "atravessa": Color(0.05, 0.02, 0.01),
		"ceu_alto": Color(0.22, 0.14, 0.24), "ceu_meio": Color(0.60, 0.28, 0.24), "ceu_baixo": Color(1.0, 0.50, 0.24),
		"nuvem": Color(0.62, 0.26, 0.20), "ceu_sol": Color(1.0, 0.48, 0.18),
		"sol": Color(1.0, 0.86, 0.72), "sol_forca": 1.5, "sol_giro": Vector3(-42, -122, 0), "ambiente": 1.05,
		"nevoa": Color(0.48, 0.24, 0.18), "nevoa_forca": 0.005, "exposicao": 1.05, "saturacao": 0.98,
		"facho": Color(1.0, 0.50, 0.22), "contorno": Color(1.0, 0.70, 0.45), "frente": Color(1.0, 0.95, 0.90),
		"neve": 0.4, "cor_neve": Color(0.24, 0.17, 0.10), "copa": Color(0.20, 0.17, 0.08, 0.6), "tinta": Color(0.95, 0.90, 0.88),
		"cai": "cinza",
	},
	# Ponte Quebrada: noite de lua, urze roxa e um rio que corta as duas estradas; no meio, a ponte que caiu
	{
		"lagos": [[Vector2(92, 40), Vector2(70, 100)], [Vector2(80, 170), Vector2(62, 105)], [Vector2(84, 300), Vector2(66, 100)], [Vector2(78, 420), Vector2(62, 100)], [Vector2(62, 550), Vector2(66, 105)], [Vector2(40, 690), Vector2(92, 95)]], "liquido": 1,
		"margem": false, "pontes": true,
		"arvores": ["pinheiro_0", "seca", "pinheiro_1", "pinheiro_2", "pinheiro_0"], "mato": [["capim", 120, 1.0], ["junco", 34, 1.0]],
		"soltos": [["coluna_1", 0.6], ["pedra_1", 1.2]],
		"fixos": [["ponte_0", Vector3(-9.75, -0.05, -0.45), 0.9, 0.0], ["ponte_0", Vector3(-6.75, -0.05, -0.35), 0.9, PI]],
		"tochas": [[Vector3(-6.1, 1.28, -0.86), 0.5], [Vector3(-6.1, 1.28, 0.15), 0.5]],
		"pinta": ["ponte", "terra6", "brejo"], "tom_chao": Color(0.60, 0.58, 0.46), "tom_terra": Color(0.86, 0.80, 0.70), "tom_agua": Color(0.7, 0.9, 1.0),
		"manto": Color(0.030, 0.045, 0.042, 0.55),
		"molhado": 0.6,
		"agua_a": Color(0.010, 0.040, 0.060), "agua_b": Color(0.05, 0.14, 0.19),
		"faisca": Color(0.2, 0.25, 0.4), "atravessa": Color(0.04, 0.03, 0.08),
		"ceu_alto": Color(0.05, 0.07, 0.18), "ceu_meio": Color(0.16, 0.18, 0.36), "ceu_baixo": Color(0.42, 0.36, 0.56),
		"nuvem": Color(0.24, 0.24, 0.42), "ceu_sol": Color(0.62, 0.66, 0.95),
		"sol": Color(0.90, 0.92, 1.0), "sol_forca": 1.75, "sol_giro": Vector3(-42, -128, 0), "ambiente": 1.15,
		"nevoa": Color(0.18, 0.20, 0.32), "nevoa_forca": 0.006, "exposicao": 1.12, "saturacao": 1.10,
		"facho": Color(0.60, 0.70, 1.0), "contorno": Color(0.72, 0.82, 1.0), "frente": Color(0.95, 0.95, 1.0),
		"neve": 0.4, "cor_neve": Color(0.16, 0.15, 0.28), "copa": Color(0.10, 0.14, 0.20, 0.6), "tinta": Color(0.86, 0.88, 1.0),
		"cai": "vagalume",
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
