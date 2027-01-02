extends RefCounted
## A partida: dois campos no mesmo relógio, as ondas e as almas que viram ataque.
## Toda ordem passa por manda() e fica gravada em "ordens". Refazer as mesmas ordens
## com a mesma semente dá a mesma partida: é a base do duelo contra gravações.

const D = preload("res://regras/dados.gd")
const Campo = preload("res://regras/campo.gd")
const Rival = preload("res://regras/rival.gd")
const Gravacao = preload("res://regras/gravacao.gd")

## "duelo", "guerra", "semfim", "torre" ou "desafio"
var modo := "duelo"
## Um castelo só, sem rival: as almas viram preces
var sozinho := false
var total: int = D.TOTAL_ONDAS
var limite: float = D.TEMPO_MAXIMO
var mapa := 0
var campos: Array[Campo] = []
var rivais: Array = [null, null]
var passo := 0
var tempo := 0.0
var onda := 0
## -1 em jogo, 0 ou 1 quem venceu, 2 empate
var vencedor := -1
var ordens: Array[Dictionary] = []
## As ondas deste duelo (as do mapa, com a tropa do rival) e o chefe que vem em cada campo ("" = o do mapa)
var ondas: Array = []
var chefes := ["", ""]
## Relíquias: quem recebe a escolha, e as três que estão na mesa de cada lado (vazio: nada a escolher)
var com_reliquia := [false, false]
var oferta := [[], []]
## A dificuldade nunca desce de uma onda para outra. Desligado no online: as gravações foram jogadas sem isto
var crescente := false
var _pesos: Array[float] = []
var _sorte := RandomNumberGenerator.new()


## Os dois lados lutam no mesmo mapa.
func _init(qual_mapa := 0) -> void:
	mapa = qual_mapa
	campos = [Campo.new(mapa, 0), Campo.new(mapa, 1)]
	ondas = D.ONDAS[mapa].duplicate()


## "quem" é o nome de um perfil pronto (D.RIVAIS) ou o perfil inteiro.
func poe_rival(lado: int, quem: Variant, semente: int) -> void:
	var perfil: Dictionary = D.RIVAIS[quem] if quem is String else quem
	rivais[lado] = Rival.new(self, lado, perfil, semente)
	campos[lado].ouro_mult = perfil.ouro
	campos[lado].poder = perfil.get("poder", "")
	chefes[1 - lado] = perfil.get("chefe", "")
	campos[1 - lado].com_furia = perfil.get("furia", false)
	campos[1 - lado].dureza *= perfil.get("dureza", 1.0)
	var tropa: Dictionary = perfil.get("tropa", {})
	for k in tropa:
		ondas[k] = tropa[k]
	if perfil.has("forja"):
		campos[lado].poe_forja(perfil.forja)


func liga_reliquias(eu: bool, rival: bool, semente: int) -> void:
	com_reliquia = [eu, rival]
	_sorte.seed = semente


## O que entra na onda "n", contando de 1.
func tropa_da_onda(n: int) -> Array:
	return ondas[n - 1]


## Quanto pesa a onda "n" sem ajuste, só com a vida que cresce a cada onda.
func _peso_cru(n: int) -> float:
	var p := 0.0
	for g in _tropa_que_pesa(n):
		var quem := chefe_da_onda(n) if D.CHEFES.has(g[0]) else str(g[0])
		p += D.peso_do_grupo(quem, D.INIMIGOS[quem].get("quantos", 1) if D.CHEFES.has(g[0]) else g[1])
	return p * pow(D.VIDA_POR_ONDA, n - 1) * dureza_da_onda(n)


func _tropa_que_pesa(n: int) -> Array:
	return tropa_da_onda(n)


## O que cada modo soma de vida na onda "n".
func dureza_da_onda(_n: int) -> float:
	return 1.0


func chefe_da_onda(_n: int) -> String:
	return chefe_de(0)


## Onda mais leve que a anterior ganha vida até passar dela: a dificuldade só sobe.
func peso_da_onda(n: int) -> float:
	while _pesos.size() < n:
		var k := _pesos.size() + 1
		_pesos.append(maxf(_peso_cru(k), _pesos[-1] * D.CRESCE if k > 1 else 0.0))
	return _pesos[n - 1]


func aperto_da_onda(n: int) -> float:
	return peso_da_onda(n) / _peso_cru(n) if crescente and n > 0 else 1.0


## Relíquias que este modo não oferece
func _sem_reliquias() -> Array:
	return []


func _oferece() -> void:
	for lado in 2:
		if not com_reliquia[lado] or (lado == 1 and onda == D.RELIQUIA_ONDAS[0]):
			continue
		var livres := D.RELIQUIAS.map(func(r): return r.id).filter(func(id): return not campos[lado].reliquias.has(id) and not _sem_reliquias().has(id))
		var mesa := []
		while mesa.size() < 3 and not livres.is_empty():
			mesa.append(livres.pop_at(_sorte.randi_range(0, livres.size() - 1)))
		oferta[lado] = mesa


func _pega(lado: int, qual: int) -> bool:
	if qual < 0 or qual >= oferta[lado].size():
		return false
	campos[lado].pega_reliquia(oferta[lado][qual])
	oferta[lado] = []
	return true


## Quem fecha o duelo no campo deste lado.
func chefe_de(lado: int) -> String:
	return chefes[lado] if chefes[lado] != "" else D.chefe(mapa)


## Põe neste lado a partida gravada de outra pessoa.
func poe_gravacao(lado: int, lista: Array, fim: int, forja: Dictionary) -> void:
	rivais[lado] = Gravacao.new(self, lado, lista, fim)
	campos[lado].poe_forja(forja)


func manda(lado: int, ordem: Dictionary) -> bool:
	if vencedor != -1:
		return false
	var c := campos[lado]
	var ok := false
	match ordem.o:
		"construir": ok = c.construir(ordem.lugar, ordem.tipo)
		"melhorar": ok = c.melhorar(ordem.lugar, ordem.get("caminho", 0))
		"vender": ok = c.vender(ordem.lugar)
		"mover": ok = c.mover(ordem.p)
		"golpe": ok = c.golpe()
		"muralha": ok = c.muralha(ordem.p)
		"enviar": ok = _enviar(lado, ordem.qual)
		"poder": ok = _poder(lado)
		"reliquia": ok = _pega(lado, ordem.qual)
		"prece": ok = sozinho and lado == 0 and onda > 0 and c.reza(ordem.qual)
	if ok:
		ordens.append({"passo": passo, "lado": lado, "ordem": ordem})
	return ok


func _enviar(lado: int, qual: int) -> bool:
	if sozinho or not D.CARTAS[mapa].has(qual):
		return false
	var c := campos[lado]
	var d: Dictionary = D.ENVIOS[qual]
	if c.almas < d.custo or c.envio_espera > 0.0 or onda == 0:
		return false
	c.almas -= d.custo
	c.envio_espera = D.ENVIO_ESPERA
	campos[1 - lado].por_na_fila(d.tipo, d.quantos + (D.LENDAS.estandarte.mais if c.lenda("estandarte") else 0), 0.7, 1.5, modo != "guerra", 1.0 + c.fj("estandarte"))
	campos[1 - lado].eventos.append({"e": "invasao", "qual": qual, "p": campos[1 - lado].caminho[0]})
	return true


## O golpe só do rival: avisa agora e cai no outro campo daqui a pouco.
func _poder(lado: int) -> bool:
	var c := campos[lado]
	if c.poder == "" or c.poder_espera > 0.0:
		return false
	# Na última onda o rival está no campo em pessoa e usa o poder de lá
	if onda >= total and chefes[1 - lado] != "":
		return false
	c.poder_espera = D.PODER_ESPERA
	campos[1 - lado].avisa_poder(c.poder, c)
	return true


func falta_onda() -> float:
	if onda >= total:
		return 0.0
	return D.PRIMEIRA_ONDA + onda * D.ENTRE_ONDAS - tempo


func anda() -> void:
	if vencedor != -1:
		return
	for r in rivais:
		if r != null:
			r.anda(D.PASSO)
	passo += 1
	tempo = passo * D.PASSO
	if onda < total and falta_onda() <= 0.0:
		onda += 1
		for c in _em_luta():
			c.onda = onda
			c.aperto = 1.0 if sozinho else aperto_da_onda(onda)
			if onda > 1:
				c.ouro += int((20 + 5 * onda) * c.ouro_mult)
			for g in tropa_da_onda(onda):
				if D.CHEFES.has(g[0]):
					var quem := chefe_de(campos.find(c))
					c.por_na_fila(quem, D.INIMIGOS[quem].get("quantos", 1), 2.5, g[3], false)
				else:
					c.por_na_fila(g[0], g[1], g[2], g[3], false)
			c.eventos.append({"e": "onda", "p": c.caminho[0]})
		if _tem_reliquia(onda):
			_oferece()
	for c in campos:
		c.anda(D.PASSO)
	_confere_fim()


## Os campos que recebem ondas.
func _em_luta() -> Array:
	return campos


func _tem_reliquia(n: int) -> bool:
	return D.RELIQUIA_ONDAS.has(n)


func _confere_fim() -> void:
	var a := campos[0]
	var b := campos[1]
	if a.chama <= 0 or b.chama <= 0:
		vencedor = 2 if a.chama == b.chama else (1 if a.chama <= 0 else 0)
		return
	var limpo := onda >= total and a.fila.is_empty() and b.fila.is_empty() \
		and a.inimigos.is_empty() and b.inimigos.is_empty()
	if not limpo and tempo < limite:
		return
	if a.chama != b.chama:
		vencedor = 0 if a.chama > b.chama else 1
	elif a.mortes != b.mortes:
		vencedor = 0 if a.mortes > b.mortes else 1
	else:
		vencedor = 2
