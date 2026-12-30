extends RefCounted
## Os campos de batalha: por onde o inimigo anda, onde fica o forte e onde dá para construir.
## O clima de cada um (cores, árvores, lagos) fica em jogo/climas.gd, na mesma ordem.
## Mudou caminho, lugar ou lago? Rode testes/faz_texturas.gd (pinta o chão) e testes/regras.gd (confere).
## A estrada chega ao forte sempre por baixo: é lá que fica o portão.
## MAPAS são os do online: a ordem e o conteúdo não mudam sem somar 1 em D.VERSAO. Mapa novo entra em EXTRAS.
## "forte2" só existe no campo da Guerra: um castelo de cada lado; a primeira metade dos lugares é do jogador.
## "caminho2" é uma segunda estrada, do mesmo castelo: os monstros se revezam entre as duas (Ponte Quebrada).
## "preferidos" é a ordem em que o rival constrói; sem ela, ele começa por onde a torre alcança mais estrada.

const MAPAS := [
	{
		"nome": "Campo Gelado",
		"caminho": [Vector2(-40, 190), Vector2(250, 190), Vector2(250, 420), Vector2(480, 420),
			Vector2(480, 170), Vector2(720, 170), Vector2(720, 520), Vector2(930, 520), Vector2(930, 340)],
		"forte": Vector2(930, 290),
		"heroi": Vector2(720, 330),
		"lugares": [Vector2(155, 280), Vector2(365, 225), Vector2(365, 335), Vector2(365, 505),
			Vector2(600, 255), Vector2(600, 385), Vector2(820, 415), Vector2(820, 255), Vector2(620, 555)],
		"preferidos": [4, 2, 5, 1, 6, 7, 3, 0, 8],
	},
	{
		"nome": "Brejo dos Mortos",
		"caminho": [Vector2(-40, 480), Vector2(150, 520), Vector2(300, 400), Vector2(230, 250), Vector2(420, 180),
			Vector2(560, 300), Vector2(480, 480), Vector2(620, 600), Vector2(800, 560), Vector2(900, 500), Vector2(900, 380)],
		"forte": Vector2(900, 330),
		"heroi": Vector2(560, 550),
		"lugares": [Vector2(160, 405), Vector2(300, 520), Vector2(345, 300), Vector2(440, 370),
			Vector2(560, 180), Vector2(590, 450), Vector2(710, 480), Vector2(800, 430), Vector2(790, 650)],
	},
	{
		"nome": "Terra Queimada",
		"caminho": [Vector2(-40, 330), Vector2(200, 330), Vector2(200, 190), Vector2(620, 190), Vector2(620, 370),
			Vector2(330, 370), Vector2(330, 560), Vector2(880, 560), Vector2(880, 340)],
		"forte": Vector2(880, 290),
		"heroi": Vector2(640, 560),
		"lugares": [Vector2(100, 420), Vector2(280, 280), Vector2(410, 280), Vector2(520, 280), Vector2(720, 280),
			Vector2(240, 460), Vector2(430, 465), Vector2(550, 465), Vector2(650, 480)],
	},
	{
		"nome": "Bosque Dourado",
		"caminho": [Vector2(-40, 400), Vector2(540, 400), Vector2(540, 200), Vector2(300, 200),
			Vector2(300, 590), Vector2(890, 590), Vector2(890, 370)],
		"forte": Vector2(890, 320),
		"heroi": Vector2(620, 590),
		"lugares": [Vector2(190, 180), Vector2(200, 300), Vector2(200, 500), Vector2(420, 300), Vector2(420, 500),
			Vector2(640, 300), Vector2(640, 490), Vector2(780, 480), Vector2(560, 680)],
	},
]

const EXTRAS := [
	{
		"nome": "Cripta Verde",
		"caminho": [Vector2(-40, 240), Vector2(200, 240), Vector2(200, 560), Vector2(440, 560), Vector2(440, 300),
			Vector2(680, 300), Vector2(680, 570), Vector2(900, 570), Vector2(900, 350)],
		"forte": Vector2(900, 300),
		"heroi": Vector2(680, 450),
		"lugares": [Vector2(100, 330), Vector2(100, 450), Vector2(320, 340), Vector2(320, 460), Vector2(560, 210),
			Vector2(560, 420), Vector2(560, 540), Vector2(790, 460), Vector2(790, 340)],
	},
	{
		"nome": "Porto Afundado",
		"caminho": [Vector2(-40, 200), Vector2(300, 200), Vector2(300, 350), Vector2(130, 350), Vector2(130, 540),
			Vector2(530, 540), Vector2(530, 300), Vector2(740, 300), Vector2(740, 540), Vector2(910, 540), Vector2(910, 370)],
		"forte": Vector2(910, 320),
		"heroi": Vector2(740, 420),
		"lugares": [Vector2(215, 440), Vector2(325, 440), Vector2(430, 440), Vector2(410, 280), Vector2(640, 400),
			Vector2(640, 510), Vector2(640, 200), Vector2(825, 450), Vector2(820, 200)],
	},
	{
		"nome": "Vale da Guerra",
		"caminho": [Vector2(910, 345), Vector2(910, 520), Vector2(700, 520), Vector2(700, 270), Vector2(300, 270),
			Vector2(300, 520), Vector2(90, 520), Vector2(90, 345)],
		"forte": Vector2(90, 295),
		"forte2": Vector2(910, 295),
		"heroi": Vector2(300, 400),
		"lugares": [Vector2(195, 420), Vector2(195, 300), Vector2(300, 170), Vector2(400, 170), Vector2(400, 370), Vector2(400, 490), Vector2(195, 620),
			Vector2(805, 420), Vector2(805, 300), Vector2(700, 170), Vector2(600, 170), Vector2(600, 370), Vector2(600, 490), Vector2(805, 620)],
	},
	{
		"nome": "Ponte Quebrada",
		"caminho": [Vector2(-40, 200), Vector2(180, 200), Vector2(180, 330), Vector2(400, 330), Vector2(400, 190),
			Vector2(640, 190), Vector2(640, 330), Vector2(780, 330), Vector2(780, 560), Vector2(900, 560), Vector2(900, 380)],
		"caminho2": [Vector2(-40, 480), Vector2(140, 480), Vector2(140, 640), Vector2(360, 640), Vector2(360, 480),
			Vector2(560, 480), Vector2(560, 640), Vector2(780, 640), Vector2(780, 560), Vector2(900, 560), Vector2(900, 380)],
		"forte": Vector2(900, 330),
		"heroi": Vector2(840, 560),
		"lugares": [Vector2(290, 245), Vector2(270, 420), Vector2(520, 275), Vector2(520, 395), Vector2(470, 575),
			Vector2(690, 425), Vector2(720, 240), Vector2(670, 555), Vector2(865, 650)],
	},
]
const TODOS := MAPAS + EXTRAS


## As estradas de um campo: quase sempre uma só.
static func estradas(m: Dictionary) -> Array:
	return [m.caminho, m.caminho2] if m.has("caminho2") else [m.caminho]


## Do ponto até a beira mais perto de qualquer estrada (no meio dela dá zero). "longe" estica a entrada para fora da tela.
static func ate_a_estrada(m: Dictionary, p: Vector2, longe := false) -> float:
	var menor := INF
	for cam in estradas(m):
		for i in range(1, cam.size()):
			var a: Vector2 = cam[i - 1]
			if i == 1 and longe and not m.has("forte2"):
				a.x = -900
			menor = minf(menor, Geometry2D.get_closest_point_to_segment(p, a, cam[i]).distance_to(p))
	return menor
