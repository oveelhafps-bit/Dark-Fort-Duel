extends RefCounted
## Todos os números do jogo ficam aqui. Para equilibrar, mexa só neste arquivo
## e rode testes/simula.gd.

const PASSO := 1.0 / 30.0

## Mudou algum número ou mapa? Some 1: as partidas gravadas na regra antiga deixam de aparecer no online.
const VERSAO := 1

const MAPAS := preload("res://regras/mapas.gd").MAPAS

const CHAMA := 20
const OURO := 180
const PRIMEIRA_ONDA := 10.0
const ENTRE_ONDAS := 24.0
const TEMPO_MAXIMO := 340.0
const VENDA := 0.7

const ORDEM_TORRES := ["arqueiros", "braseiro", "sino", "balista"]
const TORRES := {
	"arqueiros": {
		"nome": "Arqueiros", "dica": "Acerta voador", "ar": true, "fura": false,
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
const GOLPE := {"espera": 14.0, "dano": 75.0, "raio": 115.0}
const MURALHA := {"espera": 22.0, "dano": 26.0, "raio": 44.0, "lento": 0.5, "dura": 5.0}

## Melhorias que ficam para sempre, pagas com cinzas.
const FORJA := [
	{"id": "arqueiros", "nome": "Arqueiros", "dica": "+6% de dano"},
	{"id": "braseiro", "nome": "Braseiro", "dica": "+6% de dano"},
	{"id": "sino", "nome": "Sino Maldito", "dica": "+6% dano e tempo"},
	{"id": "balista", "nome": "Balista", "dica": "+6% de dano"},
	{"id": "heroi", "nome": "Guardião", "dica": "+6% vida e dano"},
	{"id": "forte", "nome": "Forte", "dica": "+1 de chama"},
	{"id": "cofre", "nome": "Cofre", "dica": "+8 ouro no início"},
]
const FORJA_MAX := 10
const FORJA_PASSO := 0.06

## A escada de duelos: cada número tem um rival, um pouco mais forte que o anterior.
const NOMES_RIVAIS := ["Escudeiro", "Monge Cego", "Barão Negro", "Irmãs do Poço", "Carrasco", "Rainha Pálida",
	"Bispo de Ferro", "Senhor dos Cães", "Viúva Cinzenta", "Rei Afogado"]


## Um rival por linha, medido com testes/roda_carreira.sh.
## pensa: segundos entre uma decisão e outra; ouro: quanto ele ganha; envia: vontade de atacar;
## mira: quantas vezes constrói e ataca como quem joga bem; forja: níveis espalhados pelas melhorias
const ESCADA := [
	{"pensa": 4.0, "ouro": 0.48, "envia": 0.10, "mira": 0.00, "forja": 0},
	{"pensa": 3.6, "ouro": 0.58, "envia": 0.20, "mira": 0.00, "forja": 0},
	{"pensa": 3.3, "ouro": 0.70, "envia": 0.30, "mira": 0.00, "forja": 0},
	{"pensa": 3.0, "ouro": 0.74, "envia": 0.40, "mira": 0.10, "forja": 0},
	{"pensa": 2.7, "ouro": 0.74, "envia": 0.50, "mira": 0.20, "forja": 1},
	{"pensa": 2.5, "ouro": 0.75, "envia": 0.50, "mira": 0.30, "forja": 3},
	{"pensa": 2.2, "ouro": 0.84, "envia": 0.60, "mira": 0.45, "forja": 5},
	{"pensa": 2.0, "ouro": 0.82, "envia": 0.65, "mira": 0.50, "forja": 7},
	{"pensa": 1.8, "ouro": 0.84, "envia": 0.70, "mira": 0.50, "forja": 8},
	{"pensa": 1.6, "ouro": 0.85, "envia": 0.80, "mira": 0.55, "forja": 9},
]


static func forja_custo(nivel: int) -> int:
	return int(round(40.0 * pow(1.32, nivel) / 5.0)) * 5


static func rival_do_duelo(n: int) -> Dictionary:
	var e: Dictionary = ESCADA[mini(n, ESCADA.size()) - 1]
	# Depois do último, os nomes voltam e cada duelo fica um pouco mais forte
	var alem := maxi(n - ESCADA.size(), 0)
	var nomes := NOMES_RIVAIS.size()
	var volta := int((n - 1) / float(nomes))
	var forja := {}
	var pontos: int = e.forja + alem * 2
	for i in mini(pontos, FORJA.size() * FORJA_MAX):
		var id: String = FORJA[i % FORJA.size()].id
		forja[id] = forja.get(id, 0) + 1
	return {"mapa": mapa_do_duelo(n), "nome": NOMES_RIVAIS[(n - 1) % nomes] + (" " + "I".repeat(volta + 1) if volta in [1, 2] else (" %d" % (volta + 1) if volta > 2 else "")),
		"pensa": maxf(e.pensa - alem * 0.2, 0.8), "ouro": minf(e.ouro + alem * 0.03, 1.2), "envia": minf(e.envia + alem * 0.05, 1.0),
		"mira": minf(e.mira + alem * 0.05, 1.0), "forja": forja}


## Cada duelo é num campo; depois do último, começa de novo.
static func mapa_do_duelo(n: int) -> int:
	return (n - 1) % MAPAS.size()


static func premio(n: int, vencedor: int, onda: int) -> int:
	if vencedor == 0:
		return 60 + 8 * mini(n, 40)
	return (30 if vencedor == 2 else 12) + 2 * onda + 2 * mini(n, 40)


const RIVAIS := {
	"facil": {"nome": "Escudeiro", "pensa": 3.2, "ouro": 0.8, "envia": 0.35},
	"normal": {"nome": "Barão Negro", "pensa": 1.7, "ouro": 1.0, "envia": 0.65},
	"dificil": {"nome": "Rainha Pálida", "pensa": 0.8, "ouro": 1.2, "envia": 1.0},
}
