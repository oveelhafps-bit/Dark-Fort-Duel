extends RefCounted
## Todos os números do jogo ficam aqui. Para equilibrar, mexa só neste arquivo
## e rode testes/simula.gd.

const PASSO := 1.0 / 30.0

## Mudou algum número ou mapa? Some 1: as partidas gravadas na regra antiga deixam de aparecer no online.
const VERSAO := 3
## As partidas da Guerra online têm numeração própria (de 1000 para cima). Mudou número da Guerra? Some 1.
const VERSAO_GUERRA := 1001

const MAPAS := preload("res://regras/mapas.gd").MAPAS
## Os do online e os novos: escada, Sem Fim e Guerra usam estes
const Mapas = preload("res://regras/mapas.gd")
const TODOS := preload("res://regras/mapas.gd").TODOS
const MAPA_GUERRA := 6

const CHAMA := 20
const OURO := 180
const PRIMEIRA_ONDA := 10.0
const ENTRE_ONDAS := 24.0
const TEMPO_MAXIMO := 340.0
const VENDA := 0.7

## Torre nova entra no fim: a ordem é o número dela nas partidas gravadas
const ORDEM_TORRES := ["arqueiros", "braseiro", "sino", "balista", "obelisco", "caldeirao"]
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
	# O raio pula de um monstro para outro, cada vez mais fraco
	"obelisco": {
		"nome": "Obelisco", "dica": "Raio que salta", "ar": true, "fura": false,
		"custo": [120, 100, 160], "dano": [17.0, 28.0, 46.0],
		"saltos": [3, 4, 5], "salto": 95.0, "perde": 0.8,
		"alcance": [150.0, 160.0, 172.0], "espera": [1.3, 1.22, 1.12],
	},
	# O ácido tira armadura e faz todas as torres baterem mais forte em quem está sujo dele
	"caldeirao": {
		"nome": "Caldeirão", "dica": "Derrete armadura", "ar": false, "fura": false,
		"custo": [95, 80, 130], "dano": [7.0, 12.0, 20.0], "raio": 60.0,
		"acido": [0.5, 0.7, 0.9], "acido_tempo": 3.5,
		"alcance": [140.0, 150.0, 162.0], "espera": [1.8, 1.7, 1.6],
	},
}
## A última melhoria é uma escolha: estes números tomam o lugar dos do nível 3.
const CAMINHOS := {
	"arqueiros": [
		{"nome": "Chuva", "dica": "Três alvos", "dano": 17.0, "alvos": 3},
		{"nome": "Águia", "dica": "Caça voador", "dano": 60.0, "espera": 0.75, "alcance": 265.0, "voador": 2.0},
	],
	"braseiro": [
		{"nome": "Inferno", "dica": "Fogo bem maior", "raio": 92.0, "dano": 36.0},
		{"nome": "Brasas", "dica": "Chão em chamas", "dano": 26.0, "chao": 26.0, "chao_raio": 46.0, "chao_tempo": 3.0},
	],
	"sino": [
		{"nome": "Fúnebre", "dica": "Fere todos", "dano": 46.0, "lento": 0.48},
		{"nome": "Silêncio", "dica": "Paralisa", "dano": 30.0, "lento": 0.6, "espera": 2.1, "para": 1.0},
	],
	"balista": [
		{"nome": "Lança", "dica": "Atravessa a fila", "dano": 130.0, "linha": 24.0},
		{"nome": "Matadora", "dica": "Dobro em chefe", "dano": 190.0, "chefe": 2.0},
	],
	"obelisco": [
		{"nome": "Tempestade", "dica": "Salta em nove", "dano": 42.0, "saltos": 9, "perde": 0.86},
		{"nome": "Fulminante", "dica": "Um raio enorme", "dano": 140.0, "saltos": 1},
	],
	"caldeirao": [
		{"nome": "Praga", "dica": "Veneno forte", "veneno": 15.0, "acido_tempo": 5.0},
		{"nome": "Ouro Podre", "dica": "Morto paga mais", "dano": 30.0, "cobica": 0.5},
	],
}


## O número que vale para esta torre agora: o do caminho, ou o do nível dela.
static func num(torre, chave: String, falta: Variant = 0.0) -> Variant:
	if torre.nivel == 2 and torre.caminho >= 0 and CAMINHOS[torre.tipo][torre.caminho].has(chave):
		return CAMINHOS[torre.tipo][torre.caminho][chave]
	var v = TORRES[torre.tipo].get(chave, falta)
	return v[torre.nivel] if v is Array else v


## Quanto o ácido mais forte aumenta o dano recebido
const ACIDO_DANO := 0.35

const INIMIGOS := {
	"esqueleto": {"nome": "Esqueleto", "vida": 40.0, "vel": 58.0, "armadura": 0.0, "ouro": 6, "almas": 2, "chama": 1, "golpe": 8.0, "ar": false},
	"cao": {"nome": "Cão morto", "vida": 30.0, "vel": 105.0, "armadura": 0.0, "ouro": 6, "almas": 2, "chama": 1, "golpe": 7.0, "ar": false},
	"cavaleiro": {"nome": "Cavaleiro caído", "vida": 130.0, "vel": 42.0, "armadura": 0.55, "ouro": 14, "almas": 5, "chama": 2, "golpe": 18.0, "ar": false},
	"corvo": {"nome": "Corvo", "vida": 42.0, "vel": 62.0, "armadura": 0.0, "ouro": 9, "almas": 3, "chama": 1, "golpe": 0.0, "ar": true},
	"coveiro": {"nome": "Coveiro", "vida": 115.0, "vel": 45.0, "armadura": 0.0, "ouro": 16, "almas": 6, "chama": 2, "golpe": 10.0, "ar": false},
	"rei": {"nome": "Rei Sem Rosto", "vida": 720.0, "vel": 36.0, "armadura": 0.2, "ouro": 120, "almas": 20, "chama": 10, "golpe": 45.0, "ar": false},
	"inchado": {"nome": "Inchado", "vida": 200.0, "vel": 34.0, "armadura": 0.0, "ouro": 18, "almas": 6, "chama": 3, "golpe": 14.0, "ar": false},
	"fantasma": {"nome": "Fantasma", "vida": 62.0, "vel": 60.0, "armadura": 0.0, "ouro": 10, "almas": 4, "chama": 1, "golpe": 0.0, "ar": false},
	"bruxa": {"nome": "Bruxa", "vida": 95.0, "vel": 44.0, "armadura": 0.0, "ouro": 16, "almas": 6, "chama": 2, "golpe": 8.0, "ar": false},
	"dragao": {"nome": "Dragão de Ossos", "vida": 560.0, "vel": 21.0, "armadura": 0.1, "ouro": 120, "almas": 20, "chama": 10, "golpe": 0.0, "ar": true},
	# Cada rival entra em pessoa na última onda do duelo dele. "poder" é o mesmo do menu; "cada", de quantos em quantos segundos
	"escudeiro": {"nome": "Escudeiro", "vida": 620.0, "vel": 36.0, "armadura": 0.3, "ouro": 120, "almas": 20, "chama": 10, "golpe": 35.0, "ar": false, "poder": "guarda", "cada": 9.0},
	"monge": {"nome": "Monge Cego", "vida": 640.0, "vel": 36.0, "armadura": 0.1, "ouro": 120, "almas": 20, "chama": 10, "golpe": 30.0, "ar": false, "poder": "cego", "cada": 12.0},
	"barao": {"nome": "Barão Negro", "vida": 680.0, "vel": 32.0, "armadura": 0.5, "ouro": 120, "almas": 20, "chama": 10, "golpe": 60.0, "ar": false, "poder": "imposto", "cada": 10.0},
	"irmas": {"nome": "Irmãs do Poço", "vida": 380.0, "vel": 38.0, "armadura": 0.0, "ouro": 60, "almas": 10, "chama": 5, "golpe": 20.0, "ar": false, "poder": "choro", "cada": 9.0, "quantos": 2},
	"carrasco": {"nome": "Carrasco", "vida": 780.0, "vel": 34.0, "armadura": 0.25, "ouro": 120, "almas": 20, "chama": 10, "golpe": 50.0, "ar": false, "poder": "machado", "cada": 10.0},
	"rainha": {"nome": "Rainha Pálida", "vida": 720.0, "vel": 36.0, "armadura": 0.15, "ouro": 120, "almas": 20, "chama": 10, "golpe": 40.0, "ar": false, "poder": "gelo", "cada": 10.0},
	"bispo": {"nome": "Bispo de Ferro", "vida": 720.0, "vel": 33.0, "armadura": 0.45, "ouro": 120, "almas": 20, "chama": 10, "golpe": 35.0, "ar": false, "poder": "ferro", "cada": 12.0},
	"senhor": {"nome": "Senhor dos Cães", "vida": 760.0, "vel": 38.0, "armadura": 0.2, "ouro": 120, "almas": 20, "chama": 10, "golpe": 45.0, "ar": false, "poder": "caes", "cada": 10.0},
	"viuva": {"nome": "Viúva Cinzenta", "vida": 600.0, "vel": 40.0, "armadura": 0.1, "ouro": 120, "almas": 20, "chama": 10, "golpe": 40.0, "ar": false, "poder": "teia", "cada": 11.0},
	"afogado": {"nome": "Rei Afogado", "vida": 860.0, "vel": 33.0, "armadura": 0.25, "ouro": 120, "almas": 20, "chama": 10, "golpe": 50.0, "ar": false, "poder": "mare", "cada": 12.0},
}
## Na ordem de NOMES_RIVAIS
const RIVAIS_EM_CAMPO := ["escudeiro", "monge", "barao", "irmas", "carrasco", "rainha", "bispo", "senhor", "viuva", "afogado"]
const CHEFES := ["rei", "dragao", "escudeiro", "monge", "barao", "irmas", "carrasco", "rainha", "bispo", "senhor", "viuva", "afogado"]
## Quem o chefe chama nasce ao lado dele
const CHEFE_CHAMA := {"guarda": ["esqueleto", 3], "caes": ["cao", 4], "poco": ["fantasma", 4], "uivo": ["corvo", 4]}
const VIDA_POR_ONDA := 1.14

const COVEIRO_ESPERA := 4.0
const COVEIRO_RAIO := 170.0
const CORPO_DURA := 6.0
const REI_ESPERA := 9.0
const REI_RAIO := 230.0
const REI_APAGA := 4.0
## O Inchado estoura ao morrer e fere o Guardião que estiver perto
const ESTOURO_RAIO := 85.0
const ESTOURO_DANO := 80.0
## O Fantasma some por uns segundos: nada acerta nele, e o Guardião não o segura nunca
const FANTASMA_VISTO := 3.0
const FANTASMA_SUMIDO := 1.8
## A Bruxa cura quem anda perto dela
const BRUXA_ESPERA := 3.0
const BRUXA_RAIO := 150.0
const BRUXA_CURA := 0.16
## O Dragão sopra nas duas torres mais próximas
const DRAGAO_ESPERA := 8.0
const DRAGAO_RAIO := 260.0
const DRAGAO_APAGA := 4.5

## Cada grupo: [tipo, quantos, segundos entre um e outro, atraso do grupo]
## Cada mapa tem as suas ondas e o seu chefe; todos têm o mesmo número de ondas.
const ONDAS := [
	[
		[["esqueleto", 6, 1.4, 0.0]],
		[["esqueleto", 10, 1.0, 0.0]],
		[["cao", 9, 0.8, 0.0]],
		[["esqueleto", 8, 0.9, 0.0], ["cavaleiro", 2, 2.5, 4.0]],
		[["corvo", 7, 1.2, 0.0]],
		[["esqueleto", 9, 0.9, 0.0], ["coveiro", 2, 3.0, 3.0]],
		[["cao", 10, 0.7, 0.0], ["cavaleiro", 4, 2.0, 3.0]],
		[["corvo", 8, 1.0, 0.0], ["esqueleto", 10, 0.8, 2.0]],
		[["cavaleiro", 6, 1.8, 0.0], ["coveiro", 3, 3.0, 2.0], ["inchado", 2, 3.0, 8.0]],
		[["esqueleto", 10, 1.0, 0.0], ["rei", 1, 1.0, 4.0], ["corvo", 5, 1.2, 8.0]],
	],
	[
		[["esqueleto", 6, 1.4, 0.0]],
		[["esqueleto", 10, 1.0, 0.0]],
		[["cao", 9, 0.8, 0.0]],
		[["esqueleto", 8, 0.9, 0.0], ["inchado", 1, 1.0, 4.0]],
		[["corvo", 7, 1.2, 0.0]],
		[["fantasma", 7, 1.3, 0.0]],
		[["cao", 10, 0.7, 0.0], ["cavaleiro", 4, 2.0, 3.0]],
		[["corvo", 8, 1.0, 0.0], ["inchado", 3, 3.0, 2.0]],
		[["cavaleiro", 5, 1.8, 0.0], ["fantasma", 8, 1.2, 3.0]],
		[["esqueleto", 10, 1.0, 0.0], ["dragao", 1, 1.0, 4.0], ["cao", 7, 0.7, 9.0]],
	],
	[
		[["esqueleto", 6, 1.4, 0.0]],
		[["cao", 7, 1.0, 0.0]],
		[["esqueleto", 11, 0.9, 0.0]],
		[["esqueleto", 8, 0.9, 0.0], ["cavaleiro", 2, 2.5, 4.0]],
		[["corvo", 7, 1.2, 0.0]],
		[["esqueleto", 10, 0.9, 0.0], ["bruxa", 1, 1.0, 3.0]],
		[["inchado", 3, 3.0, 0.0], ["cao", 8, 0.7, 4.0]],
		[["corvo", 8, 1.0, 0.0], ["esqueleto", 10, 0.8, 2.0]],
		[["cavaleiro", 6, 1.8, 0.0], ["bruxa", 2, 4.0, 2.0], ["cao", 6, 0.7, 8.0]],
		[["esqueleto", 10, 1.0, 0.0], ["rei", 1, 1.0, 4.0], ["corvo", 5, 1.2, 8.0]],
	],
	[
		[["esqueleto", 6, 1.4, 0.0]],
		[["esqueleto", 10, 1.0, 0.0]],
		[["cao", 9, 0.8, 0.0]],
		[["fantasma", 5, 1.5, 0.0]],
		[["corvo", 7, 1.2, 0.0]],
		[["cavaleiro", 4, 2.0, 0.0], ["bruxa", 1, 1.0, 3.0]],
		[["cao", 9, 0.7, 0.0], ["coveiro", 3, 3.0, 2.0]],
		[["corvo", 8, 1.0, 0.0], ["fantasma", 6, 1.2, 2.0]],
		[["cavaleiro", 4, 1.8, 0.0], ["inchado", 3, 3.0, 2.0], ["bruxa", 2, 4.0, 3.0]],
		[["esqueleto", 10, 1.0, 0.0], ["dragao", 1, 1.0, 4.0], ["fantasma", 5, 1.2, 8.0]],
	],
	[
		[["esqueleto", 6, 1.4, 0.0]],
		[["esqueleto", 10, 1.0, 0.0]],
		[["fantasma", 6, 1.3, 0.0]],
		[["esqueleto", 8, 0.9, 0.0], ["coveiro", 1, 1.0, 4.0]],
		[["corvo", 7, 1.2, 0.0]],
		[["esqueleto", 10, 0.8, 0.0], ["coveiro", 2, 3.0, 3.0]],
		[["cavaleiro", 4, 2.0, 0.0], ["fantasma", 5, 1.2, 3.0]],
		[["corvo", 8, 1.0, 0.0], ["esqueleto", 10, 0.8, 2.0]],
		[["cavaleiro", 5, 1.8, 0.0], ["coveiro", 3, 3.0, 2.0], ["bruxa", 1, 1.0, 6.0]],
		[["esqueleto", 10, 1.0, 0.0], ["rei", 1, 1.0, 4.0], ["fantasma", 5, 1.2, 8.0]],
	],
	[
		[["esqueleto", 6, 1.4, 0.0]],
		[["cao", 7, 1.0, 0.0]],
		[["esqueleto", 11, 0.9, 0.0]],
		[["esqueleto", 7, 0.9, 0.0], ["inchado", 1, 1.0, 4.0]],
		[["corvo", 7, 1.2, 0.0]],
		[["inchado", 3, 2.5, 0.0], ["cao", 5, 0.8, 4.0]],
		[["fantasma", 9, 1.0, 0.0]],
		[["corvo", 8, 1.0, 0.0], ["inchado", 3, 3.0, 2.0]],
		[["cavaleiro", 5, 1.8, 0.0], ["fantasma", 6, 1.2, 3.0], ["inchado", 2, 3.0, 7.0]],
		[["esqueleto", 10, 1.0, 0.0], ["rei", 1, 1.0, 4.0], ["corvo", 5, 1.2, 8.0]],
	],
	# Guerra: a marcha que sai de cada castelo, igual para os dois lados. O "rei" é o campeão de cada um
	[
		[["esqueleto", 4, 1.0, 0.0]],
		[["esqueleto", 5, 0.9, 0.0]],
		[["esqueleto", 4, 0.9, 0.0], ["cao", 3, 0.7, 3.0]],
		[["esqueleto", 5, 0.9, 0.0], ["cavaleiro", 1, 1.0, 3.0]],
		[["esqueleto", 6, 0.8, 0.0], ["bruxa", 1, 1.0, 4.0]],
		[["esqueleto", 4, 0.8, 0.0], ["rei", 1, 1.0, 3.0]],
		[["cao", 6, 0.6, 0.0], ["cavaleiro", 2, 1.5, 3.0]],
		[["esqueleto", 7, 0.7, 0.0], ["inchado", 1, 1.0, 3.0]],
		[["cavaleiro", 4, 1.5, 0.0], ["bruxa", 1, 1.0, 4.0]],
		[["esqueleto", 8, 0.7, 0.0], ["corvo", 4, 1.0, 3.0]],
		[["cavaleiro", 4, 1.5, 0.0], ["inchado", 2, 2.0, 3.0]],
		[["cavaleiro", 4, 1.2, 0.0], ["rei", 1, 1.0, 3.0], ["esqueleto", 8, 0.7, 5.0]],
	],
	# Ponte Quebrada: cada grupo se divide entre as duas estradas
	[
		[["esqueleto", 6, 1.2, 0.0]],
		[["esqueleto", 10, 0.9, 0.0]],
		[["cao", 8, 0.9, 0.0]],
		[["esqueleto", 8, 0.9, 0.0], ["cavaleiro", 2, 2.0, 4.0]],
		[["corvo", 8, 1.1, 0.0]],
		[["esqueleto", 8, 0.9, 0.0], ["bruxa", 2, 2.0, 3.0]],
		[["cao", 10, 0.7, 0.0], ["cavaleiro", 4, 2.0, 3.0]],
		[["corvo", 8, 1.0, 0.0], ["inchado", 2, 2.0, 2.0]],
		[["cavaleiro", 6, 1.6, 0.0], ["coveiro", 2, 3.0, 2.0], ["cao", 6, 0.8, 8.0]],
		[["esqueleto", 10, 1.0, 0.0], ["rei", 1, 1.0, 4.0], ["cao", 6, 0.8, 9.0]],
	],
]
const TOTAL_ONDAS := 10
## A tropa de cada rival: troca estas ondas do mapa (a primeira é 0). O "rei" vira o próprio rival.
const TROPAS := [
	{2: [["esqueleto", 13, 0.75, 0.0]], 8: [["cavaleiro", 6, 1.8, 0.0], ["esqueleto", 12, 0.7, 3.0]], 9: [["esqueleto", 14, 0.9, 0.0], ["rei", 1, 1.0, 4.0]]},
	{3: [["fantasma", 5, 1.4, 0.0]], 5: [["fantasma", 8, 1.2, 0.0]], 8: [["fantasma", 8, 1.1, 0.0], ["coveiro", 3, 3.0, 2.0], ["cavaleiro", 3, 2.0, 6.0]], 9: [["fantasma", 7, 1.2, 0.0], ["rei", 1, 1.0, 4.0], ["esqueleto", 7, 1.0, 8.0]]},
	{3: [["cavaleiro", 3, 2.4, 0.0]], 5: [["cavaleiro", 4, 2.0, 0.0], ["cao", 4, 0.8, 4.0]], 8: [["cavaleiro", 8, 1.7, 0.0]], 9: [["cavaleiro", 4, 2.0, 0.0], ["rei", 1, 1.0, 4.0], ["corvo", 5, 1.2, 8.0]]},
	{3: [["esqueleto", 8, 0.9, 0.0], ["bruxa", 1, 1.0, 4.0]], 5: [["cavaleiro", 3, 2.0, 0.0], ["bruxa", 2, 3.0, 2.0]], 8: [["fantasma", 7, 1.2, 0.0], ["bruxa", 3, 3.0, 2.0], ["cavaleiro", 3, 2.0, 4.0]], 9: [["esqueleto", 10, 1.0, 0.0], ["rei", 1, 2.5, 4.0], ["bruxa", 2, 4.0, 7.0]]},
	{5: [["cavaleiro", 3, 2.0, 0.0], ["inchado", 2, 3.0, 3.0]], 8: [["cavaleiro", 6, 1.8, 0.0], ["inchado", 3, 3.0, 3.0]], 9: [["cavaleiro", 4, 2.0, 0.0], ["rei", 1, 1.0, 4.0], ["cao", 7, 0.7, 9.0]]},
	{3: [["fantasma", 6, 1.4, 0.0]], 5: [["fantasma", 9, 1.1, 0.0]], 8: [["fantasma", 9, 1.0, 0.0], ["bruxa", 2, 4.0, 2.0], ["cavaleiro", 3, 2.0, 5.0]], 9: [["fantasma", 8, 1.1, 0.0], ["rei", 1, 1.0, 4.0], ["corvo", 5, 1.2, 8.0]]},
	{3: [["cavaleiro", 3, 2.4, 0.0], ["esqueleto", 4, 1.0, 3.0]], 5: [["cavaleiro", 4, 2.0, 0.0], ["bruxa", 1, 1.0, 3.0]], 8: [["cavaleiro", 7, 1.7, 0.0], ["bruxa", 2, 4.0, 3.0]], 9: [["cavaleiro", 5, 2.0, 0.0], ["rei", 1, 1.0, 4.0], ["esqueleto", 8, 1.0, 8.0]]},
	{3: [["cao", 11, 0.7, 0.0]], 5: [["cao", 11, 0.6, 0.0], ["inchado", 2, 3.0, 3.0]], 8: [["cao", 15, 0.55, 0.0], ["cavaleiro", 4, 1.8, 3.0]], 9: [["cao", 10, 0.7, 0.0], ["rei", 1, 1.0, 4.0], ["cao", 9, 0.7, 10.0]]},
	{3: [["corvo", 6, 1.2, 0.0]], 5: [["corvo", 6, 1.2, 0.0], ["coveiro", 2, 3.0, 2.0]], 8: [["corvo", 7, 1.0, 0.0], ["cavaleiro", 4, 1.8, 3.0]], 9: [["corvo", 5, 1.2, 0.0], ["rei", 1, 1.0, 4.0], ["esqueleto", 7, 1.0, 8.0]]},
	{3: [["inchado", 2, 3.0, 0.0], ["esqueleto", 6, 1.0, 1.0]], 5: [["inchado", 3, 2.5, 0.0], ["coveiro", 2, 3.0, 2.0]], 8: [["inchado", 5, 2.2, 0.0], ["fantasma", 7, 1.2, 3.0]], 9: [["inchado", 3, 2.5, 0.0], ["rei", 1, 1.0, 4.0], ["coveiro", 3, 3.0, 7.0]]},
]

## O que as almas compram: monstros no caminho do rival.
const ENVIOS := [
	{"nome": "Matilha", "custo": 14, "tipo": "cao", "quantos": 4},
	{"nome": "Revoada", "custo": 20, "tipo": "corvo", "quantos": 4},
	{"nome": "Caídos", "custo": 28, "tipo": "cavaleiro", "quantos": 3},
	{"nome": "Coveiros", "custo": 34, "tipo": "coveiro", "quantos": 3},
	{"nome": "Fantasmas", "custo": 22, "tipo": "fantasma", "quantos": 4},
	{"nome": "Inchados", "custo": 32, "tipo": "inchado", "quantos": 2},
	{"nome": "Bruxas", "custo": 36, "tipo": "bruxa", "quantos": 4},
]
## Quatro cartas por mapa (números da lista de cima), da mais barata para a mais cara
const CARTAS := [[0, 1, 2, 3], [0, 4, 2, 5], [0, 1, 2, 6], [0, 4, 5, 3], [0, 4, 2, 3], [0, 1, 4, 5], [0, 1, 2, 5], [0, 1, 2, 6]]
const ENVIO_ESPERA := 4.0

const HEROI := {
	"vida": 240.0, "vel": 135.0, "dano": 16.0, "espera": 0.6, "alcance": 62.0,
	"segura": 2, "raio": 36.0, "volta": 12.0, "cura": 14.0,
}
const GOLPE := {"espera": 14.0, "dano": 75.0, "raio": 115.0}
const MURALHA := {"espera": 22.0, "dano": 26.0, "raio": 44.0, "lento": 0.5, "dura": 5.0}

## Os heróis. "um" é o poder na hora, "dois" o que se mira no chão. O Guardião usa os números de cima;
## no online só ele luta, porque as partidas gravadas não dizem o herói. "duelo": até onde chegar para liberar.
const HEROIS := {
	"guardiao": {"nome": "Guardião", "titulo": "Segura a linha", "duelo": 1, "numeros": HEROI, "ar": false, "fura": false, "area": 0.0,
		"um": "Golpe", "dois": "Muralha", "um_espera": 14.0, "dois_espera": 22.0,
		"dicas": ["Prende dois monstros por vez", "Golpe: fere todos em volta", "Muralha: fogo na estrada"]},
	"arqueira": {"nome": "Arqueira", "titulo": "Atira de longe", "duelo": 3, "ar": true, "fura": false, "area": 0.0,
		"numeros": {"vida": 170.0, "vel": 150.0, "dano": 15.0, "espera": 0.6, "alcance": 180.0, "segura": 1, "raio": 30.0, "volta": 12.0, "cura": 12.0},
		"um": "Rajada", "dois": "Espinhos", "um_espera": 14.0, "dois_espera": 20.0,
		"rajada": {"flechas": 8, "dano": 50.0, "raio": 260.0}, "espinhos": {"dura": 8.0, "raio": 58.0, "lento": 0.65, "dano": 16.0},
		"dicas": ["Acerta de longe, até quem voa", "Rajada: oito flechas certeiras", "Espinhos: prendem na estrada"]},
	"mago": {"nome": "Mago", "titulo": "Fere em bando", "duelo": 5, "ar": true, "fura": true, "area": 45.0,
		"numeros": {"vida": 150.0, "vel": 125.0, "dano": 15.0, "espera": 1.1, "alcance": 160.0, "segura": 1, "raio": 30.0, "volta": 12.0, "cura": 12.0},
		"um": "Nevasca", "dois": "Meteoro", "um_espera": 16.0, "dois_espera": 20.0,
		"nevasca": {"raio": 150.0, "dano": 30.0, "para": 2.2}, "meteoro": {"cai": 0.8, "raio": 85.0, "dano": 120.0, "queima": 16.0},
		"dicas": ["Magia que fura armadura", "Nevasca: congela em volta", "Meteoro: fogo que cai do céu"]},
}
const ORDEM_HEROIS := ["guardiao", "arqueira", "mago"]

## A Build: quatro torres das seis, uma arma para o herói e um selo. Vale fora do online e do Desafio do Dia.
## Abre quando o duelo BUILD_DUELO é vencido. "abre" diz o que libera cada arma e selo (duelo vencido ou reis da Torre).
const BUILD_DUELO := 2
const BUILD_TORRES := 4
## A primeira arma não muda nada. "muda" multiplica os números do herói e dos poderes; "segura" soma; "area", "fura" e "gela" valem no ataque comum.
const ARMAS := {
	"guardiao": [
		{"id": "espada", "nome": "Espada", "dica": "Boa em tudo", "mas": "Sem ponto fraco"},
		{"id": "machado", "nome": "Machado", "dica": "Acerta vários de uma vez", "mas": "Bate devagar", "abre": {"duelo": 3}, "area": 62.0, "muda": {"espera": 1.7, "dano": 1.25}},
		{"id": "torre", "nome": "Escudo Torre", "dica": "Segura dois monstros a mais", "mas": "Bate fraco", "abre": {"torre": 3}, "segura": 2, "muda": {"vida": 1.5, "dano": 0.55}},
	],
	"arqueira": [
		{"id": "arco", "nome": "Arco", "dica": "Bom em tudo", "mas": "Sem ponto fraco"},
		{"id": "besta", "nome": "Besta", "dica": "Tiro forte que fura armadura", "mas": "Atira devagar", "abre": {"duelo": 5}, "fura": true, "muda": {"espera": 2.2, "dano": 2.7}},
		{"id": "adagas", "nome": "Adagas", "dica": "Ataca rápido e corre mais", "mas": "Só acerta de perto", "abre": {"torre": 5}, "muda": {"espera": 0.5, "alcance": 0.55, "vel": 1.25, "vida": 1.2}},
	],
	"mago": [
		{"id": "cajado", "nome": "Cajado", "dica": "Bom em tudo", "mas": "Sem ponto fraco"},
		{"id": "grimorio", "nome": "Grimório", "dica": "Poderes voltam bem mais cedo", "mas": "Magia fraca", "abre": {"duelo": 7}, "muda": {"um_espera": 0.68, "dois_espera": 0.68, "dano": 0.6}},
		{"id": "orbe", "nome": "Orbe Gelado", "dica": "Magia deixa lento", "mas": "Fere menos", "abre": {"torre": 7}, "gela": 0.4, "muda": {"dano": 0.7}},
	],
}
const GELA_TEMPO := 1.6
const SELOS := {
	"caca": {"nome": "Selo da Caça", "dica": "Arqueiros e Balista mais fortes", "abre": {}, "alcance": 1.1, "dano": 1.12, "torres": ["arqueiros", "balista"]},
	"brasa": {"nome": "Selo da Brasa", "dica": "Todo fogo queima o dobro", "abre": {"duelo": 4}, "fogo": 2.0, "torres": ["braseiro"]},
	"gelo": {"nome": "Selo do Gelo", "dica": "Monstro lento ou parado sofre mais", "abre": {"duelo": 6}, "dano": 1.25, "torres": ["sino"]},
	"trovao": {"nome": "Selo do Trovão", "dica": "Raio salta em mais dois", "abre": {"torre": 2}, "saltos": 2, "torres": ["obelisco"]},
	"praga": {"nome": "Selo da Praga", "dica": "Quem morre no ácido espalha veneno", "abre": {"duelo": 8}, "raio": 80.0, "veneno": 14.0, "tempo": 3.0, "torres": ["caldeirao"]},
	"sangue": {"nome": "Selo de Sangue", "dica": "Seu herói luta com mais força", "abre": {"duelo": 10}, "heroi": 1.5, "torres": []},
}
## As três Builds de quem nunca mexeu
const BUILDS := [["arqueiros", "braseiro", "sino", "balista"], ["arqueiros", "sino", "balista", "obelisco"], ["arqueiros", "braseiro", "balista", "caldeirao"]]
const ORDEM_SELOS := ["caca", "brasa", "gelo", "trovao", "praga", "sangue"]


## Cada herói sobe de nível lutando. Em três níveis ele aprende um dom: a pessoa escolhe um de dois e pode trocar.
## Vale fora do online. "muda" multiplica o número do herói ou do poder; "segura" soma.
const TREINO_MAX := 10
const TREINO_PASSO := 0.04
const TREINO_DONS := [3, 6, 9]
const DONS := {
	"guardiao": [
		[{"nome": "Muro Vivo", "dica": "Prende três monstros", "muda": {"segura": 1}}, {"nome": "Passo Largo", "dica": "Anda 40% mais rápido", "muda": {"vel": 1.4}}],
		[{"nome": "Golpe Largo", "dica": "Golpe alcança 40% mais", "muda": {"um_raio": 1.4}}, {"nome": "Fôlego", "dica": "Golpe volta mais cedo", "muda": {"um_espera": 0.65}}],
		[{"nome": "Fogo Longo", "dica": "Muralha dura mais", "muda": {"dois_dura": 1.8}}, {"nome": "Fogo Vivo", "dica": "Muralha queima o dobro", "muda": {"dois_dano": 2.0}}],
	],
	"arqueira": [
		[{"nome": "Arco Longo", "dica": "Atira 30% mais longe", "muda": {"alcance": 1.3}}, {"nome": "Mãos Rápidas", "dica": "Atira 25% mais rápido", "muda": {"espera": 0.8}}],
		[{"nome": "Aljava Cheia", "dica": "Rajada de 12 flechas", "muda": {"um_quantos": 1.5}}, {"nome": "Corda Leve", "dica": "Rajada volta mais cedo", "muda": {"um_espera": 0.65}}],
		[{"nome": "Espinheiro", "dica": "Espinhos 40% maiores", "muda": {"dois_raio": 1.4}}, {"nome": "Veneno", "dica": "Espinhos ferem o dobro", "muda": {"dois_dano": 2.0}}],
	],
	"mago": [
		[{"nome": "Estouro", "dica": "Magia pega área maior", "muda": {"area": 1.5}}, {"nome": "Foco", "dica": "Magia 35% mais forte", "muda": {"dano": 1.35}}],
		[{"nome": "Inverno", "dica": "Nevasca congela mais", "muda": {"um_para": 1.5}}, {"nome": "Ventania", "dica": "Nevasca vai mais longe", "muda": {"um_raio": 1.35}}],
		[{"nome": "Cometa", "dica": "Meteoro 60% mais forte", "muda": {"dois_dano": 1.6}}, {"nome": "Chuva de Fogo", "dica": "Meteoro volta mais cedo", "muda": {"dois_espera": 0.6}}],
	],
}


## Experiência para sair deste nível.
static func treino_custo(nivel: int) -> int:
	return 60 + 50 * nivel


## [nível, quanto já tem para o próximo]
static func treino_nivel(xp: int) -> Array:
	var n := 1
	while n < TREINO_MAX and xp >= treino_custo(n):
		xp -= treino_custo(n)
		n += 1
	return [n, xp if n < TREINO_MAX else 0]


static func treino_premio(onda: int, venceu: bool) -> int:
	return 10 * onda + (50 if venceu else 0)


## Modo Sem Fim: uma onda atrás da outra até o castelo cair. As almas pagam preces, não ataques.
const SEMFIM_CHEFE := 5
const SEMFIM_RELIQUIAS := [2, 5, 8, 12, 16, 20, 24, 28]
const PRECES := [
	{"id": "ouro", "nome": "Tesouro", "custo": 22, "ouro": 70, "dica": "Mais 70 de ouro"},
	{"id": "furia", "nome": "Fúria", "custo": 26, "dura": 9.0, "vale": 0.6, "dica": "Torres atiram bem mais rápido"},
	{"id": "vela", "nome": "Vela", "custo": 34, "chama": 2, "dica": "O castelo ganha 2 de chama"},
	{"id": "raio", "nome": "Ira", "custo": 42, "dano": 60.0, "dica": "Raios em todos os monstros"},
	# Na Torre dos Reis nada devolve a chama: entra no lugar da Vela
	{"id": "gelo", "nome": "Nevasca", "custo": 34, "para": 2.5, "dica": "Congela todos os monstros"},
]

## Modo Guerra: os dois castelos no mesmo campo. "briga" multiplica o golpe quando tropa encontra tropa.
## "dureza": a tropa aguenta mais que os monstros do duelo, para as torres não resolverem tudo sozinhas
const GUERRA := {"dureza": 1.7, "ondas": 12, "tempo": 330.0, "briga": 2.0, "perto": 34.0, "almas": 14, "almas_seg": 0.9, "ouro_seg": 1.6, "passa": 60.0}

## Melhorias que ficam para sempre, pagas com cinzas.
const FORJA := [
	{"id": "arqueiros", "nome": "Arqueiros", "dica": "+6% de dano"},
	{"id": "braseiro", "nome": "Braseiro", "dica": "+6% de dano"},
	{"id": "sino", "nome": "Sino Maldito", "dica": "+6% dano e tempo"},
	{"id": "balista", "nome": "Balista", "dica": "+6% de dano"},
	{"id": "obelisco", "nome": "Obelisco", "dica": "+6% de dano"},
	{"id": "caldeirao", "nome": "Caldeirão", "dica": "+6% dano e tempo"},
	{"id": "heroi", "nome": "Herói", "dica": "+6% vida e dano"},
	{"id": "forte", "nome": "Forte", "dica": "+1 de chama"},
	{"id": "cofre", "nome": "Cofre", "dica": "+8 ouro no início"},
	# Segunda página. "vale" é quanto cada nível soma
	{"id": "alcance", "nome": "Olho de Águia", "dica": "+1,5% de alcance", "vale": 0.015},
	{"id": "engrenagem", "nome": "Engrenagens", "dica": "+2% de ritmo", "vale": 0.02},
	{"id": "grimorio", "nome": "Grimório", "dica": "Magias 3% antes", "vale": 0.03},
	{"id": "folego", "nome": "Fôlego", "dica": "Volta 5% antes", "vale": 0.05},
	{"id": "saque", "nome": "Saque", "dica": "+3% ouro por morte", "vale": 0.03},
	{"id": "ceifador", "nome": "Ceifador", "dica": "+3 almas no início", "vale": 3},
	{"id": "estandarte", "nome": "Estandarte", "dica": "Tropa: +6% vida", "vale": 0.06},
	{"id": "matareis", "nome": "Mata-Reis", "dica": "+4% dano em reis", "vale": 0.04},
	{"id": "espinheiro", "nome": "Espinheiro", "dica": "Espinhos no portão", "vale": 2.5},
]
## Os primeiros itens são os de sempre: os níveis do rival caem neles antes, como os reis foram medidos
const FORJA_PAGINA := 9
## Um nível da segunda página ajuda menos que um da primeira: também faz o rei crescer menos (medido com testes/roda_forja.sh)
const FORJA_PESO_NOVO := 0.2
const NOVOS := ["alcance", "engrenagem", "grimorio", "folego", "saque", "ceifador", "estandarte", "matareis", "espinheiro"]
const ESPINHEIRO_RAIO := 150.0
const FORJA_MAX := 10

## Forja Dourada: o item no nível 10 ganha um poder. "dica" cabe na carta; "conta" é a explicação inteira.
## As torres soltam um tiro dourado a cada LENDA_TIRO disparos.
const LENDA_TIRO := 5
## Quantos níveis comuns um poder dourado vale no crescimento do rei (medido com testes/roda_forja.sh)
const LENDA_PESO := 4.0
const LENDAS := {
	"arqueiros": {"dica": "Chuva de flechas", "conta": "A cada 5 tiros, flechas caem em volta do alvo", "dano": 1.0, "raio": 75.0},
	"braseiro": {"dica": "Fogo em dobro", "conta": "A cada 5 tiros, explosão maior e com o dobro do dano", "dano": 2.0, "raio": 1.4},
	"sino": {"dica": "Badalada que para", "conta": "A cada 5 toques, os monstros em volta param", "para": 0.8},
	"balista": {"dica": "Lança em brasa", "conta": "A cada 5 tiros, uma lança com o dobro do dano", "dano": 2.0},
	"obelisco": {"dica": "Raio sem fim", "conta": "A cada 5 raios, um pula em mais 3 monstros sem perder força", "saltos": 3},
	"caldeirao": {"dica": "Transborda", "conta": "A cada 5 tiros, a poça é maior e fere o triplo", "dano": 3.0, "raio": 1.4},
	"heroi": {"dica": "Renasce na hora", "conta": "Na primeira vez que o herói cai, ele levanta na hora"},
	"forte": {"dica": "Última chama", "conta": "Uma vez por partida, a chama que ia apagar volta com 3", "chama": 3, "para": 2.5, "dano": 0.5},
	"cofre": {"dica": "+12 ouro por onda", "conta": "Cada onda que começa traz mais 12 de ouro", "ouro": 12},
	"alcance": {"dica": "Mira de longe", "conta": "As torres ferem 15% mais quem está longe delas", "dano": 1.15, "longe": 0.6},
	"engrenagem": {"dica": "Fúria a cada onda", "conta": "No começo de cada onda, as torres disparam por 5 segundos", "dura": 5.0},
	"grimorio": {"dica": "Terceira é grátis", "conta": "A cada 3 magias, uma volta na hora", "cada": 3, "espera": 1.0},
	"folego": {"dica": "Volta congelando", "conta": "O herói volta e para os monstros perto do castelo", "raio": 190.0, "para": 2.0},
	"saque": {"dica": "Bolsa de ouro", "conta": "Cada décimo monstro morto paga 5 vezes mais ouro", "cada": 10, "ouro": 5.0},
	"ceifador": {"dica": "Colheita de almas", "conta": "Cada décimo monstro morto dá mais 3 almas", "cada": 10, "almas": 3},
	"estandarte": {"dica": "+1 em cada envio", "conta": "Cada tropa que você manda leva um monstro a mais", "mais": 1},
	"matareis": {"dica": "Rei ferido: +25%", "conta": "Rei com menos de metade da vida sofre 25% a mais", "dano": 1.25},
	"espinheiro": {"dica": "Espinhos seguram", "conta": "Quem passa pelos espinhos anda 25% mais devagar", "vel": 0.75},
}
const FORJA_PASSO := 0.06

## Relíquias: no começo destas ondas a partida para e cada um escolhe uma de três. Só na escada; no online ninguém tem.
const RELIQUIA_ONDAS := [2, 5, 8]
## A partir deste duelo o rival também pega as dele, menos a da primeira vez: você sai na frente
const RELIQUIA_RIVAL := 4
const RELIQUIAS := [
	{"id": "flecha", "nome": "Flecha de Brasa", "dica": "Arqueiros põem fogo nos monstros", "queima": [5.0, 9.0, 15.0], "tempo": 2.5},
	{"id": "renasce", "nome": "Pena de Fênix", "dica": "O herói caído volta em 3 segundos", "volta": 3.0},
	{"id": "sede", "nome": "Lâmina Sedenta", "dica": "Herói bate mais forte e se cura a cada golpe", "dano": 1.8, "cura": 9.0},
	{"id": "furia", "nome": "Punho da Fúria", "dica": "Os dois poderes do herói voltam bem mais cedo", "espera": 0.5},
	{"id": "moeda", "nome": "Moeda Maldita", "dica": "Monstro morto paga 30% mais ouro", "ouro": 1.3},
	{"id": "almas", "nome": "Foice de Almas", "dica": "Monstro morto dá o dobro de almas", "almas": 2},
	{"id": "tambor", "nome": "Tambor de Guerra", "dica": "Suas torres atiram 15% mais rápido", "espera": 0.87},
	{"id": "olho", "nome": "Olho do Corvo", "dica": "Suas torres alcançam 20% mais longe", "alcance": 1.2},
	{"id": "vela", "nome": "Vela Negra", "dica": "O castelo ganha 4 de chama agora", "chama": 4},
	{"id": "ossos", "nome": "Ossos Malditos", "dica": "Monstro morto explode e fere os vizinhos", "dano": 14.0, "raio": 70.0},
	{"id": "geada", "nome": "Geada Eterna", "dica": "Os monstros andam 15% mais devagar", "vel": 0.85},
	{"id": "reis", "nome": "Fim dos Reis", "dica": "Metade a mais de dano em chefes", "dano": 1.5},
]

## A escada de duelos: cada número tem um rival, um pouco mais forte que o anterior.
const NOMES_RIVAIS := ["Escudeiro", "Monge Cego", "Barão Negro", "Irmãs do Poço", "Carrasco", "Rainha Pálida",
	"Bispo de Ferro", "Senhor dos Cães", "Viúva Cinzenta", "Rei Afogado"]

## O golpe de cada rival, na ordem dos nomes. Só o computador usa; no online ninguém tem.
## "dica" aparece no menu; "aviso", na partida, dois segundos antes de acontecer.
const PODER_PRIMEIRO := 40.0
const PODER_ESPERA := 36.0
const PODER_AVISO := 2.0
const PODERES := [
	{"id": "guarda", "nome": "Reforço", "dica": "manda quatro esqueletos", "aviso": "O Escudeiro chama a guarda!"},
	{"id": "cego", "nome": "Escuridão", "dica": "suas torres enxergam menos", "aviso": "O Monge escurece o campo!", "dura": 7.0, "vale": 0.7},
	{"id": "imposto", "nome": "Imposto", "dica": "rouba parte do seu ouro", "aviso": "O Barão cobra imposto!", "vale": 0.3, "maximo": 80},
	{"id": "choro", "nome": "Choro", "dica": "cura os monstros", "aviso": "As Irmãs choram pelos mortos!", "vale": 0.35},
	{"id": "machado", "nome": "Machado", "dica": "fere o seu herói", "aviso": "O Carrasco mira no seu herói!", "vale": 0.6},
	{"id": "gelo", "nome": "Gelo", "dica": "congela sua melhor torre", "aviso": "A Rainha congela uma torre!", "dura": 7.0},
	{"id": "ferro", "nome": "Bênção de Ferro", "dica": "monstros apanham menos", "aviso": "O Bispo abençoa os monstros!", "dura": 6.0, "vale": 0.5},
	{"id": "caes", "nome": "Caçada", "dica": "solta seis cães", "aviso": "O Senhor solta a caçada!"},
	{"id": "teia", "nome": "Teia", "dica": "prende o seu herói", "aviso": "A Viúva tece uma teia!", "dura": 7.0},
	{"id": "mare", "nome": "Maré", "dica": "os monstros correm", "aviso": "O Rei Afogado sobe a maré!", "dura": 6.0, "vale": 1.5},
]

## O segundo golpe de cada rei, do duelo REI.de em diante: aparece quando a vida dele cai pela metade e daí em diante reveza com o primeiro.
const FURIAS := [
	{"id": "escudo", "nome": "Escudo Negro", "dica": "ergue um escudo quando ferido", "aviso": "O Escudeiro ergue o Escudo Negro!", "dura": 4.0, "vale": 0.25},
	{"id": "sumico", "nome": "Sumiço", "dica": "esconde os monstros quando ferido", "aviso": "O Monge esconde os monstros!", "dura": 2.5},
	{"id": "avareza", "nome": "Avareza", "dica": "monstro morto não paga ouro", "aviso": "O Barão tranca o ouro!", "dura": 8.0},
	{"id": "poco", "nome": "Vozes do Poço", "dica": "chamam fantasmas quando feridas", "aviso": "As Irmãs chamam o poço!"},
	{"id": "execucao", "nome": "Execução", "dica": "cala as torres perto dele", "aviso": "O Carrasco vai calar suas torres!", "dura": 5.0, "raio": 260.0},
	{"id": "inverno", "nome": "Inverno", "dica": "suas torres atiram devagar", "aviso": "A Rainha traz o inverno!", "dura": 7.0, "vale": 0.55},
	{"id": "milagre", "nome": "Milagre", "dica": "cura a si mesmo", "aviso": "O Bispo pede um milagre!", "vale": 0.14},
	{"id": "uivo", "nome": "Uivo", "dica": "chama os corvos quando ferido", "aviso": "O Senhor uiva para o céu!"},
	{"id": "casulo", "nome": "Casulo", "dica": "enrola os monstros em seda dura", "aviso": "A Viúva enrola os monstros em seda!", "vale": 0.4},
	{"id": "ressaca", "nome": "Ressaca", "dica": "arrasta os monstros para a frente", "aviso": "O Rei Afogado puxa a ressaca!", "vale": 75.0},
]
## Os rivais crescem junto com quem joga. A evolução soma a forja, os níveis do herói e a Build (ver "evolucao").
## A tropa e o rival ganham com ela, mas menos do que ela dá: evoluir ainda vale a pena.
## "dureza": vida da tropa a mais por ponto; "pontos": quantos pontos valem um nível de forja para o rival.
const EVOLUI := {"nivel": 2.0, "build": 4.0, "dureza": 0.010, "pontos": 6.0, "torre": 0.002}
## Vida da tropa contra cada rei, sem evolução nenhuma: acertada com testes/roda_carreira.sh para cada um ser mais difícil que o anterior.
const DUREZA_REI := [1.15, 1.35, 1.32, 1.24, 1.3, 1.45, 1.13, 1.2, 1.68, 1.3,
	1.5, 1.35, 1.0, 1.2, 1.1, 1.34, 0.86, 0.75, 1.12, 1.22,
	1.5, 0.9, 0.9, 1.3, 1.7, 1.6, 0.88, 0.65, 1.0, 1.5]
## Repetir uma fase já vencida: o que cada vitória nela soma de vida na tropa, de forja no rival e de cinzas no prêmio (até o dobro)
const REPETE := {"dureza": 0.12, "pontos": 2, "premio": 0.1}
## Depois do trigésimo os reis voltam aos números da terceira volta, e cada duelo pesa isto a mais
const DUREZA_ALEM := 1.03
## O rei em pessoa, a partir do duelo "de": mais vida, e um segundo golpe (FURIAS) quando ela cai pela metade
const REI := {"de": 3, "vida": 1.4, "cada": 0.75}


## Um rival por linha, medido com testes/roda_carreira.sh.
## pensa: segundos entre uma decisão e outra; ouro: quanto ele ganha; envia: vontade de atacar;
## mira: quantas vezes constrói e ataca como quem joga bem; forja: níveis espalhados pelas melhorias
const ESCADA := [
	{"pensa": 4.0, "ouro": 0.48, "envia": 0.10, "mira": 0.00, "forja": 0},
	{"pensa": 3.6, "ouro": 0.58, "envia": 0.20, "mira": 0.00, "forja": 0},
	{"pensa": 3.4, "ouro": 0.57, "envia": 0.25, "mira": 0.00, "forja": 0},
	{"pensa": 3.0, "ouro": 0.74, "envia": 0.40, "mira": 0.10, "forja": 0},
	{"pensa": 2.7, "ouro": 0.80, "envia": 0.55, "mira": 0.20, "forja": 1},
	{"pensa": 2.5, "ouro": 0.73, "envia": 0.45, "mira": 0.30, "forja": 3},
	{"pensa": 2.3, "ouro": 0.74, "envia": 0.55, "mira": 0.35, "forja": 5},
	{"pensa": 2.0, "ouro": 0.88, "envia": 0.65, "mira": 0.50, "forja": 7},
	{"pensa": 1.9, "ouro": 0.87, "envia": 0.66, "mira": 0.50, "forja": 7},
	{"pensa": 1.6, "ouro": 0.88, "envia": 0.72, "mira": 0.55, "forja": 9},
]


static func reliquia(id: String) -> Dictionary:
	for r in RELIQUIAS:
		if r.id == id:
			return r
	return {}


static func poder(id: String) -> Dictionary:
	for p in PODERES + FURIAS:
		if p.id == id:
			return p
	return {}


## Qual rei tem este golpe, seja o primeiro ou o da fúria.
static func dono_do_poder(id: String) -> String:
	for i in PODERES.size():
		if PODERES[i].id == id or FURIAS[i].id == id:
			return RIVAIS_EM_CAMPO[i]
	return ""


## O chefe que fecha o mapa.
static func chefe(mapa: int) -> String:
	for g in ONDAS[mapa][-1]:
		if CHEFES.has(g[0]):
			return g[0]
	return ""


## Quanto cada nível deste item soma
static func forja_vale(id: String) -> float:
	for f in FORJA:
		if f.id == id:
			return f.get("vale", FORJA_PASSO)
	return 0.0


static func forja_custo(nivel: int) -> int:
	return int(round(40.0 * pow(1.32, nivel) / 5.0)) * 5


static func dureza_rei(n: int) -> float:
	return DUREZA_REI[n - 1] if n <= DUREZA_REI.size() else DUREZA_REI[DUREZA_REI.size() - 10 + (n - 1) % 10] * pow(DUREZA_ALEM, n - DUREZA_REI.size())


## Quanto quem joga já evoluiu: cada nível da forja vale 1.
static func evolucao(forja: Dictionary, nivel: int, tem_build: bool) -> float:
	var p := 0.0
	var novos := 0.0
	for f in forja:
		if NOVOS.has(f):
			novos += forja[f]
		else:
			p += forja[f]
	# Juntos os itens novos se ajudam: o peso por nível sobe conforme eles se acumulam
	p += FORJA_PESO_NOVO * novos * (1.0 + novos / 30.0)
	# Juntos os poderes se ajudam, como os itens novos
	var ouros := forja.values().count(FORJA_MAX)
	p += LENDA_PESO * ouros * (1.0 + ouros / 14.0)
	return p + (nivel - 1) * EVOLUI.nivel + (EVOLUI.build if tem_build else 0.0)


## "evoluiu" vem de evolucao(); sem ele (online) o rival é o de sempre, sem fúria e sem crescer.
## "vez" é quantas vezes esta fase já foi vencida: cada repetição volta mais difícil.
static func rival_do_duelo(n: int, evoluiu := -1.0, vez := 0) -> Dictionary:
	var e: Dictionary = ESCADA[mini(n, ESCADA.size()) - 1]
	# Depois do último, os nomes voltam e cada duelo fica um pouco mais forte
	var alem := maxi(n - ESCADA.size(), 0)
	var nomes := NOMES_RIVAIS.size()
	var volta := int((n - 1) / float(nomes))
	var forja := {}
	var cresce := evoluiu >= 0.0
	var pontos: int = e.forja + alem * 2 + int(maxf(evoluiu, 0.0) / EVOLUI.pontos) + vez * REPETE.pontos
	for i in mini(pontos, FORJA.size() * FORJA_MAX):
		var base := FORJA_PAGINA * FORJA_MAX
		var id: String = FORJA[i % FORJA_PAGINA if i < base else FORJA_PAGINA + (i - base) % (FORJA.size() - FORJA_PAGINA)].id
		forja[id] = forja.get(id, 0) + 1
	return {"mapa": mapa_do_duelo(n), "nome": NOMES_RIVAIS[(n - 1) % nomes] + (" %d" % (volta + 1) if volta > 0 else ""),
		"pensa": maxf(e.pensa - alem * 0.2, 0.8), "ouro": minf(e.ouro + alem * 0.03, 1.2), "envia": minf(e.envia + alem * 0.05, 1.0),
		"mira": minf(e.mira + alem * 0.05, 1.0), "forja": forja, "furia": cresce and n >= REI.de, "dureza": dureza_rei(n) * (1.0 + evoluiu * EVOLUI.dureza) * (1.0 + vez * REPETE.dureza) if cresce else 1.0, "poder": PODERES[(n - 1) % nomes].id,
		"chefe": RIVAIS_EM_CAMPO[(n - 1) % nomes], "tropa": TROPAS[(n - 1) % nomes]}


## O campo de cada rival, na ordem dos nomes; depois do último, começa de novo.
const MAPA_DO_RIVAL := [0, 1, 2, 3, 4, 0, 2, 7, 4, 5]
## Os campos de um castelo só: Sem Fim, Torre dos Reis e Desafio do Dia
const JOGAVEIS := [0, 1, 2, 3, 4, 5, 7]

static func mapa_do_duelo(n: int) -> int:
	return MAPA_DO_RIVAL[(n - 1) % MAPA_DO_RIVAL.size()]


## Do ponto até o castelo mais perto.
static func ate_o_forte(m: Dictionary, p: Vector2) -> float:
	return minf(p.distance_to(m.forte), p.distance_to(m.get("forte2", m.forte)))


## O campo visto por um dos lados. Só no da Guerra eles são diferentes.
static func campo(mapa: int, lado: int) -> Dictionary:
	var m: Dictionary = TODOS[mapa]
	if not m.has("forte2"):
		return m
	var meio: int = m.lugares.size() / 2
	if lado == 0:
		return {"caminho": m.caminho, "lugares": m.lugares.slice(0, meio), "forte": m.forte, "heroi": m.heroi, "anda": Vector2(20, 500 + GUERRA.passa)}
	var volta: Array = m.caminho.duplicate()
	volta.reverse()
	return {"caminho": volta, "lugares": m.lugares.slice(meio), "forte": m.forte2, "heroi": Vector2(1000 - m.heroi.x, m.heroi.y), "anda": Vector2(500 - GUERRA.passa, 985)}


## Onda "n" do Sem Fim: as dez do mapa e, depois, elas de novo com mais gente. Chefe de cinco em cinco.
static func onda_semfim(mapa: int, n: int, cada := SEMFIM_CHEFE) -> Array:
	# Passada a décima, só voltam as ondas de tropa pesada (da quarta em diante)
	var volta := 0 if n <= TOTAL_ONDAS else 1 + int((n - TOTAL_ONDAS - 1) / 7.0)
	var qual := n - 1 if n <= TOTAL_ONDAS else 3 + (n - TOTAL_ONDAS - 1) % 7
	var saida := []
	for g in ONDAS[mapa][qual]:
		if not CHEFES.has(g[0]):
			saida.append([g[0], int(ceil(g[1] * (1.0 + 0.3 * volta))), g[2] / (1.0 + 0.2 * volta), g[3]])
	if n % cada == 0:
		saida.append(["rei", 1, 1.0, 4.0])
	return saida


## O peso que a onda "n" do Sem Fim tem de ter: uma curva só, que nunca desce, qualquer que seja o campo.
static func peso_semfim(n: int) -> float:
	return 258.0 * pow(1.40, mini(n - 1, 9)) * pow(1.21, clampi(n - 10, 0, 10)) * pow(1.24, maxi(n - 20, 0))


# ---------- Torre dos Reis ----------

## Dez andares: a escolta sobe, o rei vem atrás, e o próximo andar só abre quando ele sai do campo.
const TORRE := {"escolta": 14.0, "folga": 12.0, "facil": 1.0, "dificil": 10.0, "ouro": 40}

## Quanto a vida do andar "n" (de 1 a 10) muda em relação ao normal.
static func dureza_torre(n: int) -> float:
	return TORRE.facil * pow(TORRE.dificil / TORRE.facil, (n - 1) / 9.0)


static func premio_torre(reis: int) -> int:
	return 12 * reis + (60 if reis >= RIVAIS_EM_CAMPO.size() else 0)


# ---------- Desafio do Dia ----------

## A partida é a mesma para todo mundo: o dia escolhe a regra, o campo, o herói e as relíquias. Sem forja e sem treino.
const REGRAS_DIA := [
	{"id": "arqueiros", "nome": "Só arqueiros", "dica": "Nenhuma outra torre pode ser construída", "torres": ["arqueiros"], "torre": 1.35},
	{"id": "dobro", "nome": "Monstros em dobro", "dica": "Vem o dobro de monstros, com menos vida", "quantos": 2.0, "vida": 0.6, "paga": 0.6},
	{"id": "correria", "nome": "Correria", "dica": "Os monstros correm muito mais", "vel": 1.5, "vida": 0.75},
	{"id": "vidro", "nome": "Castelo de vidro", "dica": "O castelo começa com só 5 de chama", "chama": 5, "torre": 1.2},
	{"id": "gigantes", "nome": "Gigantes", "dica": "Metade dos monstros, com o dobro da vida", "quantos": 0.5, "vida": 2.2, "vel": 0.85, "paga": 1.8, "grande": 1.35},
	{"id": "cofre", "nome": "Cofre cheio", "dica": "Comece rico, mas monstro paga metade", "ouro": 700, "paga": 0.5},
	{"id": "ceu", "nome": "Céu negro", "dica": "Corvos em todas as ondas", "corvos": 4},
	{"id": "lenda", "nome": "Herói lendário", "dica": "Seu herói bate 4 vezes mais, as torres menos", "heroi": 4.0, "torre": 0.6},
	{"id": "desfile", "nome": "Desfile de reis", "dica": "Um chefe a cada três ondas", "cada": 3},
	{"id": "fuga", "nome": "Sem arqueiros", "dica": "Os arqueiros fugiram: use as outras torres", "torres": ["braseiro", "sino", "balista", "obelisco", "caldeirao"]},
]

const DESAFIO_PRIMEIRA := 30

## O dia vira à meia-noite de Brasília. Conta igual à do servidor.
static func dia_de(segundos: float) -> int:
	return int((segundos - 3 * 3600) / 86400.0)


static func desafio_do_dia(dia: int) -> Dictionary:
	return {"dia": dia, "regra": REGRAS_DIA[dia % REGRAS_DIA.size()], "mapa": JOGAVEIS[dia % JOGAVEIS.size()], "heroi": ORDEM_HEROIS[dia % ORDEM_HEROIS.size()]}


## ---------- dificuldade sempre crescente ----------

## O peso de um grupo da onda: a vida que ele traz, contando armadura, pressa e o que o monstro faz de ruim.
## Todo mundo sofre com ar, cura e fantasma; chefe pesa pelo poder.
static func peso_do_grupo(tipo: String, quantos: int) -> float:
	var d: Dictionary = INIMIGOS[tipo]
	var p: float = d.vida / (1.0 - d.armadura * 0.7) * sqrt(d.vel / 50.0) * quantos
	if CHEFES.has(tipo):
		return p * 1.4
	return p * {"corvo": 1.25, "fantasma": 1.35, "bruxa": 1.6, "coveiro": 1.3, "cao": 0.9}.get(tipo, 1.0)


## Cada onda pesa pelo menos isto a mais do que a anterior.
const CRESCE := 1.05


static func premio_semfim(onda: int) -> int:
	return 6 * maxi(onda - 1, 0)


static func premio(n: int, vencedor: int, onda: int, vez := 0) -> int:
	if vencedor == 0:
		return int((60 + 8 * mini(n, 40)) * (1.0 + REPETE.premio * mini(vez, 10)))
	return (30 if vencedor == 2 else 12) + 2 * onda + 2 * mini(n, 40)


const RIVAIS := {
	"facil": {"nome": "Escudeiro", "pensa": 3.2, "ouro": 0.8, "envia": 0.35},
	"normal": {"nome": "Barão Negro", "pensa": 1.7, "ouro": 1.0, "envia": 0.65},
	"dificil": {"nome": "Rainha Pálida", "pensa": 0.8, "ouro": 1.2, "envia": 1.0},
}
