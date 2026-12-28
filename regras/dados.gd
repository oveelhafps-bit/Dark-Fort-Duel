extends RefCounted
## Todos os números do jogo ficam aqui. Para equilibrar, mexa só neste arquivo
## e rode testes/simula.gd.

const PASSO := 1.0 / 30.0

const CAMINHO: Array[Vector2] = [
	Vector2(-40, 190), Vector2(250, 190), Vector2(250, 420), Vector2(480, 420),
	Vector2(480, 170), Vector2(720, 170), Vector2(720, 520), Vector2(930, 520),
	Vector2(930, 340),
]
const FORTE := Vector2(930, 290)

## Lugares onde dá para construir.
const LUGARES: Array[Vector2] = [
	Vector2(155, 280), Vector2(365, 225), Vector2(365, 335), Vector2(365, 505),
	Vector2(600, 255), Vector2(600, 385), Vector2(820, 415), Vector2(820, 255),
	Vector2(620, 555),
]

const CHAMA := 20
const OURO := 180
const PRIMEIRA_ONDA := 10.0
const ENTRE_ONDAS := 24.0
const TEMPO_MAXIMO := 340.0
const VENDA := 0.7

const ORDEM_TORRES := ["arqueiros", "braseiro", "sino", "balista"]
const TORRES := {
	"arqueiros": {
		"nome": "Arqueiros", "dica": "Rápida, acerta voador", "ar": true, "fura": false,
		"custo": [70, 60, 110], "dano": [9.0, 15.0, 25.0],
		"alcance": [165.0, 178.0, 192.0], "espera": [0.55, 0.5, 0.44],
	},
	"braseiro": {
		"nome": "Braseiro", "dica": "Queima em área", "ar": false, "fura": false,
		"custo": [100, 85, 140], "dano": [14.0, 23.0, 38.0], "raio": 62.0,
		"queima": [6.0, 10.0, 17.0], "queima_tempo": 2.5,
		"alcance": [140.0, 148.0, 158.0], "espera": [1.4, 1.35, 1.25],
	},
	"sino": {
		"nome": "Sino Maldito", "dica": "Deixa lento", "ar": false, "fura": false,
		"custo": [90, 70, 110], "dano": [4.0, 8.0, 14.0],
		"lento": [0.40, 0.48, 0.56], "lento_tempo": 1.6,
		"alcance": [130.0, 142.0, 156.0], "espera": [2.2, 2.1, 2.0],
	},
	"balista": {
		"nome": "Balista", "dica": "Fura armadura", "ar": true, "fura": true,
		"custo": [130, 110, 170], "dano": [60.0, 100.0, 165.0],
		"alcance": [230.0, 245.0, 262.0], "espera": [2.4, 2.25, 2.1],
	},
}

const INIMIGOS := {
	"esqueleto": {"nome": "Esqueleto", "vida": 40.0, "vel": 58.0, "armadura": 0.0, "ouro": 6, "almas": 2, "chama": 1, "golpe": 8.0, "ar": false},
	"cao": {"nome": "Cão morto", "vida": 30.0, "vel": 105.0, "armadura": 0.0, "ouro": 6, "almas": 2, "chama": 1, "golpe": 7.0, "ar": false},
	"cavaleiro": {"nome": "Cavaleiro caído", "vida": 130.0, "vel": 42.0, "armadura": 0.55, "ouro": 14, "almas": 5, "chama": 2, "golpe": 18.0, "ar": false},
	"corvo": {"nome": "Corvo", "vida": 42.0, "vel": 62.0, "armadura": 0.0, "ouro": 9, "almas": 3, "chama": 1, "golpe": 0.0, "ar": true},
	"coveiro": {"nome": "Coveiro", "vida": 115.0, "vel": 45.0, "armadura": 0.0, "ouro": 16, "almas": 6, "chama": 2, "golpe": 10.0, "ar": false},
	"rei": {"nome": "Rei Sem Rosto", "vida": 720.0, "vel": 36.0, "armadura": 0.2, "ouro": 120, "almas": 20, "chama": 10, "golpe": 45.0, "ar": false},
}
const VIDA_POR_ONDA := 1.14

const COVEIRO_ESPERA := 4.0
const COVEIRO_RAIO := 170.0
const CORPO_DURA := 6.0
const REI_ESPERA := 9.0
const REI_RAIO := 230.0
const REI_APAGA := 4.0

## Cada grupo: [tipo, quantos, segundos entre um e outro, atraso do grupo]
const ONDAS := [
	[["esqueleto", 6, 1.4, 0.0]],
	[["esqueleto", 10, 1.0, 0.0]],
	[["cao", 9, 0.8, 0.0]],
	[["esqueleto", 8, 0.9, 0.0], ["cavaleiro", 2, 2.5, 4.0]],
	[["corvo", 7, 1.2, 0.0]],
	[["esqueleto", 9, 0.9, 0.0], ["coveiro", 2, 3.0, 3.0]],
	[["cao", 10, 0.7, 0.0], ["cavaleiro", 4, 2.0, 3.0]],
	[["corvo", 8, 1.0, 0.0], ["esqueleto", 10, 0.8, 2.0]],
	[["cavaleiro", 6, 1.8, 0.0], ["coveiro", 3, 3.0, 2.0], ["cao", 6, 0.7, 8.0]],
	[["esqueleto", 10, 1.0, 0.0], ["rei", 1, 1.0, 4.0], ["corvo", 5, 1.2, 8.0]],
]

## O que as almas compram: monstros no caminho do rival.
const ENVIOS := [
	{"nome": "Matilha", "custo": 14, "tipo": "cao", "quantos": 4},
	{"nome": "Revoada", "custo": 20, "tipo": "corvo", "quantos": 4},
	{"nome": "Caídos", "custo": 28, "tipo": "cavaleiro", "quantos": 3},
	{"nome": "Coveiros", "custo": 34, "tipo": "coveiro", "quantos": 3},
]
const ENVIO_ESPERA := 4.0

const HEROI := {
	"vida": 240.0, "vel": 135.0, "dano": 16.0, "espera": 0.6, "alcance": 62.0,
	"segura": 2, "raio": 36.0, "volta": 12.0, "cura": 14.0,
}
const HEROI_INICIO := Vector2(720, 330)
const GOLPE := {"espera": 14.0, "dano": 75.0, "raio": 115.0}
const MURALHA := {"espera": 22.0, "dano": 26.0, "raio": 44.0, "lento": 0.5, "dura": 5.0}

const RIVAIS := {
	"facil": {"nome": "Escudeiro", "pensa": 3.2, "ouro": 0.8, "envia": 0.35},
	"normal": {"nome": "Barão Negro", "pensa": 1.7, "ouro": 1.0, "envia": 0.65},
	"dificil": {"nome": "Rainha Pálida", "pensa": 0.8, "ouro": 1.2, "envia": 1.0},
}
