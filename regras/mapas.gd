extends RefCounted
## Os campos de batalha: por onde o inimigo anda, onde fica o forte e onde dá para construir.
## O clima de cada um (cores, árvores, lagos) fica em jogo/climas.gd, na mesma ordem.
## Mudou caminho, lugar ou lago? Rode testes/faz_texturas.gd (pinta o chão) e testes/regras.gd (confere).
## A estrada chega ao forte sempre por baixo: é lá que fica o portão.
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
