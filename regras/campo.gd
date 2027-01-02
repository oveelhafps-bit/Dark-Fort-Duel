extends RefCounted
## O lado de um jogador: caminho, torres, herói, inimigos, ouro e almas.
## Não sabe nada de tela. "eventos" conta à tela o que aconteceu no passo.

const D = preload("res://regras/dados.gd")


class Inimigo:
	var id := 0
	var tipo := ""
	var vida := 1.0
	var vida_max := 1.0
	var prog := 0.0
	var pos := Vector2.ZERO
	var antes := Vector2.ZERO
	var ar := false
	## Por qual estrada ele vem (só a Ponte Quebrada tem duas)
	var rota := 0
	var enviado := false
	var erguido := false
	var lento := 0.0
	var lento_tempo := 0.0
	var queima := 0.0
	var queima_tempo := 0.0
	## Ácido do Caldeirão: 0 a 1
	var acido := 0.0
	var acido_tempo := 0.0
	## Praga (dano por segundo enquanto há ácido) e Ouro Podre (parte a mais do ouro)
	var veneno := 0.0
	var cobica := 0.0
	## Silêncio: tempo que falta parado, e quanto falta para poder parar de novo
	var parado := 0.0
	var folga := 0.0
	## Guerra: parado na frente de uma tropa inimiga
	var briga := false
	## Fantasma na hora em que ninguém o vê
	var sumido := false
	## Rei com fúria: já passou da metade da vida, e se o próximo golpe é o segundo
	var furioso := false
	var troca := false
	var preso := false
	var relogio := 0.0
	var morto := false


class Torre:
	var tipo := ""
	var nivel := 0
	## Escolha da última melhoria: 0 ou 1 (-1: ainda não escolheu)
	var caminho := -1
	var gasto := 0
	## Tiros já dados: o da Forja Dourada sai a cada tantos
	var tiros := 0
	var espera := 0.0
	var apagada := 0.0


class Heroi:
	var pos := Vector2.ZERO
	var antes := Vector2.ZERO
	var destino := Vector2.ZERO
	var vida: float = D.HEROI.vida
	var espera := 0.0
	var volta := 0.0
	var golpe := 0.0
	var muralha := 0.0
	var segurando := 0


var mapa := 0
## Quem luta neste campo, e os números dele
var heroi_tipo := "guardiao"
var H: Dictionary = D.HEROI
## Até onde o herói pode ir para os lados
var anda_x := Vector2(20, 985)
## Nível do herói e o que os dons dele mudam (ver D.DONS). No online fica sempre no nível 1
var treino := 1
var dons := {}
## O rei que vem aqui tem mais vida e um segundo golpe
var com_furia := false
## Multiplica a vida de quem nasce aqui (Guerra e Sem Fim)
var dureza := 1.0
## O mesmo, só para as ondas: faz cada uma pesar mais que a anterior (ver aperto_da_onda no duelo)
var aperto := 1.0
## Meteoros caindo, e quanto dura a prece da Fúria
var meteoros: Array[Dictionary] = []
var furia := 0.0
var caminho: Array
var lugares: Array
var forte: Vector2
var heroi_inicio: Vector2
var chama: int = D.CHAMA
var ouro: int = D.OURO
var almas := 0
var ouro_mult := 1.0
var troco := 0.0
var forja := {}
var mortes := 0
var chefes := 0
var onda := 0
var tempo := 0.0
var envio_espera := 0.0
## O golpe do dono deste campo (só rivais da escada) e quanto falta para poder usar
var poder := ""
var poder_espera: float = D.PODER_PRIMEIRO
## Golpe do rival a caminho deste campo, e o tempo que resta de cada efeito
var poder_vem: Array[Dictionary] = []
var feitico := {}
var inimigos: Array[Inimigo] = []
var torres: Array[Torre] = []
var heroi := Heroi.new()
var fila: Array[Dictionary] = []
var corpos: Array[Dictionary] = []
var muralhas: Array[Dictionary] = []
## Chão em chamas dos Braseiros de Brasas: uma mancha por torre
var brasas := {}
var eventos: Array[Dictionary] = []
## Relíquias que o dono deste campo escolheu
var reliquias: Array[String] = []

## A Build de quem joga aqui (ver D.ARMAS e D.SELOS): as torres que levou (vazio: todas), a arma e o selo
var leva: Array = []
var arma := 0
var selo := ""

## As quatro preces deste campo (números de D.PRECES)
var preces := [0, 1, 2, 3]
## A regra do Desafio do Dia (ver D.REGRAS_DIA). Vazia nos outros modos
var regra := {}

## O que a Forja Dourada já contou ou gastou nesta partida
var magias := 0
var pagas := 0
var renasceu := false
var reacendeu := false
var _onda_vista := 0

var _proximo_id := 1
## Uma entrada por estrada; "total" e "total_ar" são os da primeira
var estradas: Array = []
var _trechos: Array = []
var _totais: Array[float] = []
var total := 0.0
var total_ar := 0.0
var _vez := 0


func _init(qual_mapa := 0, lado := 0) -> void:
	mapa = qual_mapa
	var m: Dictionary = D.campo(mapa, lado)
	anda_x = m.get("anda", anda_x)
	caminho = m.caminho
	lugares = m.lugares
	forte = m.forte
	heroi_inicio = m.heroi
	heroi.pos = heroi_inicio
	heroi.antes = heroi_inicio
	heroi.destino = heroi_inicio
	torres.resize(lugares.size())
	estradas = D.Mapas.estradas(m)
	for cam in estradas:
		var pedacos: Array[float] = []
		var soma := 0.0
		for i in range(1, cam.size()):
			pedacos.append(cam[i - 1].distance_to(cam[i]))
			soma += pedacos[-1]
		_trechos.append(pedacos)
		_totais.append(soma)
	total = _totais[0]
	total_ar = caminho[0].distance_to(forte)


## Melhorias permanentes de quem joga neste campo. Só antes de a partida começar.
func poe_forja(f: Dictionary) -> void:
	forja = f.duplicate()
	chama = D.CHAMA + int(forja.get("forte", 0))
	ouro = D.OURO + 8 * int(forja.get("cofre", 0))
	almas = int(fj("ceifador"))
	heroi.vida = heroi_max()


## Só antes de a partida começar.
func poe_heroi(tipo: String) -> void:
	heroi_tipo = tipo
	H = D.HEROIS[tipo].numeros
	heroi.vida = heroi_max()


## Nível e dons do herói. "escolhas" tem 0, 1 ou -1 para cada dom. Só antes de a partida começar, depois de poe_heroi.
func poe_treino(nivel: int, escolhas: Array) -> void:
	treino = clampi(nivel, 1, D.TREINO_MAX)
	dons = {}
	for i in D.TREINO_DONS.size():
		if treino >= D.TREINO_DONS[i] and i < escolhas.size() and escolhas[i] in [0, 1]:
			dons.merge(D.DONS[heroi_tipo][i][escolhas[i]].muda)
	H = H.duplicate()
	for k in ["vel", "alcance", "espera", "dano"]:
		H[k] *= dom(k)
	H.segura += int(dons.get("segura", 0))
	heroi.vida = heroi_max()


## A Build. Só antes de a partida começar, depois de poe_treino.
func poe_build(torres_: Array, qual_arma: int, qual_selo: String) -> void:
	leva = torres_.duplicate()
	arma = clampi(qual_arma, 0, D.ARMAS[heroi_tipo].size() - 1)
	selo = qual_selo if D.SELOS.has(qual_selo) else ""
	var a: Dictionary = D.ARMAS[heroi_tipo][arma]
	H = H.duplicate()
	dons = dons.duplicate()
	for k in a.get("muda", {}):
		if H.has(k):
			H[k] *= a.muda[k]
		else:
			dons[k] = dom(k) * a.muda[k]
	H.segura += int(a.get("segura", 0))
	heroi.vida = heroi_max()


## O número do selo, se ele estiver aqui; senão o que não muda nada.
func sel(id: String, chave: String, sem: Variant = 1.0) -> Variant:
	return D.SELOS[id][chave] if selo == id else sem


func _caca(tipo: String, chave: String) -> float:
	return D.SELOS.caca[chave] if selo == "caca" and D.SELOS.caca.torres.has(tipo) else 1.0


func dom(chave: String) -> float:
	return dons.get(chave, 1.0)


## A regra do dia. Só antes de a partida começar.
func poe_regra(r: Dictionary) -> void:
	regra = r
	chama = r.get("chama", chama)
	ouro = r.get("ouro", ouro)
	ouro_mult *= r.get("paga", 1.0)
	heroi.vida = heroi_max()


## Dá para construir esta torre hoje?
func pode_torre(tipo: String) -> bool:
	return (not regra.has("torres") or regra.torres.has(tipo)) and (leva.is_empty() or leva.has(tipo))


## Quanto um item da segunda página da forja soma aqui. Sem nível nenhum, zero.
func fj(id: String) -> float:
	var n: int = forja.get(id, 0)
	return n * D.forja_vale(id) if n > 0 else 0.0


## O item chegou ao nível 10 e ganhou o poder dourado?
func lenda(id: String) -> bool:
	return forja.get(id, 0) >= D.FORJA_MAX


## Quanto a magia demora para voltar. Com o Grimório dourado, uma a cada três volta quase na hora.
func _gasta_magia(espera: float) -> float:
	magias += 1
	if lenda("grimorio") and magias % int(D.LENDAS.grimorio.cada) == 0:
		eventos.append({"e": "lenda", "id": "grimorio", "p": heroi.pos})
		return minf(espera, D.LENDAS.grimorio.espera)
	return espera


func _comeca_onda() -> void:
	if lenda("cofre"):
		ouro += int(D.LENDAS.cofre.ouro * ouro_mult)
		eventos.append({"e": "lenda", "id": "cofre", "p": forte})
	if lenda("engrenagem"):
		furia = maxf(furia, D.LENDAS.engrenagem.dura)


## Para os monstros em volta de "p". Chefe para menos tempo.
func _congela(p: Vector2, raio: float, tempo_: float) -> void:
	for e in inimigos:
		if not e.morto and e.pos.distance_to(p) <= raio:
			e.parado = maxf(e.parado, tempo_ * (0.4 if D.CHEFES.has(e.tipo) else 1.0))


## A força do herói: forja e nível.
func bravura() -> float:
	return forca("heroi") * (1.0 + D.TREINO_PASSO * (treino - 1)) * sel("sangue", "heroi")


func forca(id: String) -> float:
	return (1.0 + D.FORJA_PASSO * forja.get(id, 0)) * regra.get("heroi" if id == "heroi" else "torre", 1.0)


## O número de uma relíquia, se ela estiver aqui; senão o que não muda nada.
func rel(id: String, chave: String, sem: Variant = 1.0) -> Variant:
	return D.reliquia(id)[chave] if reliquias.has(id) else sem


func pega_reliquia(id: String) -> void:
	reliquias.append(id)
	if id == "vela":
		chama += int(D.reliquia(id).chama)
	eventos.append({"e": "reliquia", "id": id, "p": forte})


## Alcance de uma torre deste campo, com a relíquia
func alcance_de(t: Torre) -> float:
	return D.num(t, "alcance") * rel("olho", "alcance") * _caca(t.tipo, "alcance") * (1.0 + fj("alcance"))


func golpe_espera() -> float:
	return D.HEROIS[heroi_tipo].um_espera * rel("furia", "espera") * dom("um_espera") * (1.0 - fj("grimorio"))


func muralha_espera() -> float:
	return D.HEROIS[heroi_tipo].dois_espera * rel("furia", "espera") * dom("dois_espera") * (1.0 - fj("grimorio"))


func heroi_max() -> float:
	return H.vida * bravura()


## Ponto do caminho a "d" pixels da entrada. O que sobra de um trecho passa para o próximo.
func ponto(d: float, rota := 0) -> Vector2:
	var cam: Array = estradas[rota]
	if d <= 0.0:
		return cam[0]
	for i in _trechos[rota].size():
		var t: float = _trechos[rota][i]
		if d <= t:
			return cam[i].lerp(cam[i + 1], d / t)
		d -= t
	return cam[-1]


func tamanho(rota: int) -> float:
	return _totais[rota]


func fracao(e: Inimigo) -> float:
	return e.prog / (estradas[e.rota][0].distance_to(forte) if e.ar else _totais[e.rota])


# ---------- ordens do jogador ----------

func construir(lugar: int, tipo: String) -> bool:
	if lugar < 0 or lugar >= torres.size() or torres[lugar] != null or not D.TORRES.has(tipo) or not pode_torre(tipo):
		return false
	var custo: int = D.TORRES[tipo].custo[0]
	if ouro < custo:
		return false
	ouro -= custo
	var t := Torre.new()
	t.tipo = tipo
	t.gasto = custo
	torres[lugar] = t
	eventos.append({"e": "construiu", "p": lugares[lugar]})
	return true


func melhorar(lugar: int, qual := 0) -> bool:
	if lugar < 0 or lugar >= torres.size() or torres[lugar] == null:
		return false
	var t := torres[lugar]
	if t.nivel >= 2 or qual < 0 or qual > 1:
		return false
	var custo: int = D.TORRES[t.tipo].custo[t.nivel + 1]
	if ouro < custo:
		return false
	ouro -= custo
	t.gasto += custo
	t.nivel += 1
	if t.nivel == 2:
		t.caminho = qual
	eventos.append({"e": "construiu", "p": lugares[lugar]})
	return true


func vender(lugar: int) -> bool:
	if lugar < 0 or lugar >= torres.size() or torres[lugar] == null:
		return false
	ouro += int(torres[lugar].gasto * D.VENDA)
	torres[lugar] = null
	brasas.erase(lugar)
	return true


func mover(p: Vector2) -> bool:
	if heroi.volta > 0.0 or feitico.has("teia"):
		return false
	heroi.destino = Vector2(clampf(p.x, anda_x.x, anda_x.y), clampf(p.y, 90, 700))
	return true


func golpe() -> bool:
	if heroi.volta > 0.0 or heroi.golpe > 0.0:
		return false
	heroi.golpe = _gasta_magia(golpe_espera())
	var forte_ := pow(1.08, onda) * bravura()
	match heroi_tipo:
		"arqueira":
			var r: Dictionary = D.HEROIS.arqueira.rajada
			var ja := []
			var pontos := []
			for k in int(r.flechas * dom("um_quantos")):
				var alvo := _alvo(heroi.pos, r.raio, true, ja)
				if alvo == null:
					# Menos alvos que flechas: as que sobram voltam nos mesmos
					if ja.is_empty() or ja.all(func(x): return x.morto):
						break
					ja.clear()
					alvo = _alvo(heroi.pos, r.raio, true, ja)
				ja.append(alvo)
				pontos.append(alvo.pos)
				ferir(alvo, r.dano * forte_, true)
			eventos.append({"e": "rajada", "p": heroi.pos, "pontos": pontos})
			return true
		"mago":
			var n: Dictionary = D.HEROIS.mago.nevasca
			eventos.append({"e": "nevasca", "p": heroi.pos, "raio": n.raio * dom("um_raio")})
			for e in inimigos:
				if e.pos.distance_to(heroi.pos) <= n.raio * dom("um_raio") and not e.sumido:
					e.parado = maxf(e.parado, n.para * dom("um_para") * (0.4 if D.CHEFES.has(e.tipo) else 1.0))
					ferir(e, n.dano * forte_, true)
			return true
	eventos.append({"e": "golpe", "p": heroi.pos, "raio": D.GOLPE.raio * dom("um_raio")})
	for e in inimigos:
		if not e.ar and e.pos.distance_to(heroi.pos) <= D.GOLPE.raio * dom("um_raio"):
			ferir(e, D.GOLPE.dano * pow(1.08, onda) * bravura(), true)
	return true


func muralha(p: Vector2) -> bool:
	if heroi.volta > 0.0 or heroi.muralha > 0.0:
		return false
	heroi.muralha = _gasta_magia(muralha_espera())
	if heroi_tipo == "mago":
		var m: Dictionary = D.HEROIS.mago.meteoro
		meteoros.append({"p": p, "t": m.cai})
		eventos.append({"e": "meteoro", "p": p})
		return true
	if heroi_tipo == "arqueira":
		var s: Dictionary = D.HEROIS.arqueira.espinhos
		eventos.append({"e": "espinhos", "p": p})
		muralhas.append({"p": p, "t": s.dura, "raio": s.raio * dom("dois_raio"), "lento": s.lento, "dano": s.dano * dom("dois_dano")})
		return true
	eventos.append({"e": "muralha", "p": p})
	muralhas.append({"p": p, "t": D.MURALHA.dura * dom("dois_dura")})
	return true


# ---------- inimigos ----------

func por_na_fila(tipo: String, quantos: int, intervalo: float, atraso: float, enviado: bool, vida := 1.0) -> void:
	for i in quantos:
		fila.append({"t": tempo + atraso + i * intervalo, "tipo": tipo, "enviado": enviado, "vida": vida})


## "rota" -1: a vez da próxima estrada.
func nascer(tipo: String, enviado: bool, prog := 0.0, parte := 1.0, rota := -1) -> Inimigo:
	var d: Dictionary = D.INIMIGOS[tipo]
	var e := Inimigo.new()
	e.id = _proximo_id
	_proximo_id += 1
	e.tipo = tipo
	e.vida_max = d.vida * pow(D.VIDA_POR_ONDA, maxi(onda - 1, 0)) * parte * dureza * regra.get("vida", 1.0) * (1.0 if enviado else aperto)
	if com_furia and d.has("poder"):
		e.vida_max *= D.REI.vida
	e.vida = e.vida_max
	e.ar = d.ar
	e.enviado = enviado
	if rota < 0:
		rota = _vez % estradas.size()
		_vez += 1
	e.rota = rota
	e.prog = prog
	e.pos = ponto(prog, rota)
	e.antes = e.pos
	e.relogio = D.FANTASMA_VISTO if tipo == "fantasma" else 4.0
	inimigos.append(e)
	if d.has("poder"):
		eventos.append({"e": "chefe", "tipo": tipo, "p": e.pos})
	return e


func ferir(e: Inimigo, dano: float, fura: bool) -> void:
	if e.morto or e.sumido:
		return
	var acido := e.acido if e.acido_tempo > 0.0 else 0.0
	if not fura:
		dano *= 1.0 - D.INIMIGOS[e.tipo].armadura * (1.0 - acido)
	dano *= 1.0 + D.ACIDO_DANO * acido
	if selo == "gelo" and (e.lento_tempo > 0.0 or e.parado > 0.0):
		dano *= D.SELOS.gelo.dano
	if feitico.has("ferro"):
		dano *= D.poder("ferro").vale
	if D.CHEFES.has(e.tipo):
		dano *= rel("reis", "dano") * (1.0 + fj("matareis"))
		if lenda("matareis") and e.vida <= e.vida_max * 0.5:
			dano *= D.LENDAS.matareis.dano
		if feitico.has("escudo"):
			dano *= D.poder("escudo").vale
	e.vida -= dano
	if e.vida > 0.0:
		return
	e.morto = true
	mortes += 1
	chefes += int(D.CHEFES.has(e.tipo))
	var ev := {"e": "morreu", "p": e.pos, "tipo": e.tipo, "id": e.id, "ouro": 0}
	eventos.append(ev)
	if reliquias.has("ossos"):
		var o := D.reliquia("ossos")
		eventos.append({"e": "ossos", "p": e.pos, "ar": e.ar})
		for x in inimigos:
			if not x.morto and x.ar == e.ar and x.pos.distance_to(e.pos) <= o.raio:
				ferir(x, o.dano * pow(1.12, onda), false)
	if selo == "praga" and e.acido_tempo > 0.0:
		var pr: Dictionary = D.SELOS.praga
		eventos.append({"e": "praga", "p": e.pos})
		for x in inimigos:
			if not x.morto and not x.ar and x.pos.distance_to(e.pos) <= pr.raio:
				x.acido = maxf(x.acido, e.acido * 0.6)
				x.acido_tempo = maxf(x.acido_tempo, pr.tempo)
				x.veneno = maxf(x.veneno, pr.veneno * forca("caldeirao"))
	if e.tipo == "inchado":
		eventos.append({"e": "estourou", "p": e.pos})
		if heroi.volta <= 0.0 and heroi.pos.distance_to(e.pos) <= D.ESTOURO_RAIO:
			heroi.vida -= D.ESTOURO_DANO
	# Morto que o coveiro ergueu não paga de novo; enviado pelo rival paga metade e não dá almas.
	if e.erguido:
		return
	var ganho: float = D.INIMIGOS[e.tipo].ouro * ouro_mult * rel("moeda", "ouro") * (1.0 + fj("saque"))
	if e.acido_tempo > 0.0:
		ganho *= 1.0 + e.cobica
	if feitico.has("avareza"):
		ganho = 0.0
	pagas += 1
	if lenda("saque") and pagas % int(D.LENDAS.saque.cada) == 0:
		ganho *= D.LENDAS.saque.ouro
		eventos.append({"e": "lenda", "id": "saque", "p": e.pos})
	if lenda("ceifador") and pagas % int(D.LENDAS.ceifador.cada) == 0:
		almas += D.LENDAS.ceifador.almas
		eventos.append({"e": "lenda", "id": "ceifador", "p": e.pos})
	if e.enviado:
		ganho *= 0.5
	else:
		almas += D.INIMIGOS[e.tipo].almas * int(rel("almas", "almas"))
	if forja.get("saque", 0) > 0:
		# Os centavos do Saque ficam guardados até virar uma moeda inteira
		ganho += troco
		troco = ganho - floorf(ganho)
		ev.ouro = int(ganho)
	else:
		ev.ouro = int(round(ganho))
	ouro += ev.ouro
	if not e.ar and not D.CHEFES.has(e.tipo) and not e.tipo in ["inchado", "fantasma"]:
		corpos.append({"p": e.pos, "prog": e.prog, "rota": e.rota, "t": D.CORPO_DURA})


func _anda_inimigos(dt: float) -> void:
	var espinho := fj("espinheiro")
	var segura := lenda("espinheiro")
	heroi.segurando = 0
	for i in inimigos.size():
		var e := inimigos[i]
		if e.morto:
			continue
		var d: Dictionary = D.INIMIGOS[e.tipo]
		e.antes = e.pos
		if e.queima_tempo > 0.0:
			e.queima_tempo -= dt
			ferir(e, e.queima * sel("brasa", "fogo") * dt, false)
			if e.morto:
				continue
		if e.acido_tempo > 0.0 and e.veneno > 0.0:
			ferir(e, e.veneno * dt, true)
			if e.morto:
				continue
		e.acido_tempo = maxf(e.acido_tempo - dt, 0.0)
		if e.acido_tempo <= 0.0:
			e.veneno = 0.0
			e.cobica = 0.0
		if not e.ar and not brasas.is_empty():
			# Duas manchas no mesmo lugar não somam: vale a mais forte
			var arde := 0.0
			for b in brasas.values():
				if e.pos.distance_to(b.p) <= b.raio:
					arde = maxf(arde, b.dano)
			if arde > 0.0:
				ferir(e, arde * sel("brasa", "fogo") * dt, false)
				if e.morto:
					continue
		if espinho > 0.0 and e.pos.distance_to(forte) <= D.ESPINHEIRO_RAIO:
			ferir(e, espinho * pow(1.12, onda) * dt, false)
			if e.morto:
				continue
		e.folga = maxf(e.folga - dt, 0.0)
		var fator := 1.0
		if e.lento_tempo > 0.0:
			e.lento_tempo -= dt
			fator = 1.0 - e.lento * (0.5 if D.CHEFES.has(e.tipo) and not e.ar else 1.0)
		fator *= rel("geada", "vel") * regra.get("vel", 1.0)
		if segura and not e.ar and e.pos.distance_to(forte) <= D.ESPINHEIRO_RAIO:
			fator *= D.LENDAS.espinheiro.vel
		if feitico.has("mare"):
			fator *= D.poder("mare").vale
		if not e.ar:
			for m in muralhas:
				if e.pos.distance_to(m.p) <= m.get("raio", D.MURALHA.raio):
					fator = minf(fator, 1.0 - m.get("lento", D.MURALHA.lento))
					ferir(e, m.get("dano", D.MURALHA.dano * dom("dois_dano")) * pow(1.08, onda) * bravura() * (sel("brasa", "fogo") if heroi_tipo == "guardiao" else 1.0) * dt, true)
			if e.morto:
				continue
		if e.tipo != "fantasma":
			e.sumido = feitico.has("sumico") and not D.CHEFES.has(e.tipo)
		e.preso = false
		if not e.ar and e.tipo != "fantasma" and heroi.volta <= 0.0 and heroi.segurando < H.segura \
				and e.pos.distance_to(heroi.pos) <= H.raio:
			e.preso = true
			heroi.segurando += 2 if D.CHEFES.has(e.tipo) else 1
			heroi.vida -= d.golpe * dt
		match e.tipo:
			"coveiro": _coveiro(e, dt)
			"rei": _rei(e, dt)
			"fantasma": _fantasma(e, dt)
			"bruxa": _bruxa(e, dt)
			"dragao": _dragao(e, dt)
			_:
				if d.has("poder"):
					_rival_em_campo(e, dt)
		if e.parado > 0.0:
			e.parado -= dt
			continue
		if e.preso or e.briga:
			continue
		e.prog += d.vel * fator * dt
		if e.ar:
			e.pos = estradas[e.rota][0].lerp(forte, minf(fracao(e), 1.0))
		else:
			e.pos = ponto(e.prog, e.rota)
		if fracao(e) >= 1.0:
			e.morto = true
			var antes := chama
			chama = maxi(chama - int(d.chama), 0)
			eventos.append({"e": "chegou", "p": e.pos, "enviado": e.enviado, "dano": int(d.chama)})
			if antes > 0 and chama == 0 and lenda("forte") and not reacendeu:
				_reacende()


## Última Chama: uma vez por partida o castelo não cai, e a labareda fere todo mundo no campo.
func _reacende() -> void:
	var l: Dictionary = D.LENDAS.forte
	reacendeu = true
	chama = l.chama
	eventos.append({"e": "lenda", "id": "forte", "p": forte})
	for x in inimigos:
		if not x.morto:
			x.parado = maxf(x.parado, l.para * (0.4 if D.CHEFES.has(x.tipo) else 1.0))
			if not D.CHEFES.has(x.tipo):
				ferir(x, x.vida_max * l.dano, true)


func _coveiro(e: Inimigo, dt: float) -> void:
	e.relogio -= dt
	if e.relogio > 0.0:
		return
	for i in corpos.size():
		if corpos[i].p.distance_to(e.pos) <= D.COVEIRO_RAIO:
			var n := nascer("esqueleto", e.enviado, corpos[i].prog, 0.6, corpos[i].rota)
			n.erguido = true
			eventos.append({"e": "ergueu", "p": corpos[i].p})
			corpos.remove_at(i)
			e.relogio = D.COVEIRO_ESPERA
			return
	e.relogio = 0.5


func _rei(e: Inimigo, dt: float) -> void:
	e.relogio -= dt
	if e.relogio > 0.0:
		return
	e.relogio = D.REI_ESPERA
	eventos.append({"e": "rei", "p": e.pos})
	for i in torres.size():
		if torres[i] != null and lugares[i].distance_to(e.pos) <= D.REI_RAIO:
			torres[i].apagada = D.REI_APAGA


## O rival em pessoa: anuncia o golpe dele e solta. Se cair antes, o golpe não vem.
func _rival_em_campo(e: Inimigo, dt: float) -> void:
	e.relogio -= dt
	if com_furia and not e.furioso and e.vida <= e.vida_max * 0.5:
		# Ferido, ele se enfurece: o segundo golpe vem na hora
		e.furioso = true
		e.troca = true
		e.relogio = 0.0
		eventos.append({"e": "furioso", "tipo": e.tipo, "p": e.pos})
	if e.relogio > 0.0:
		return
	var d: Dictionary = D.INIMIGOS[e.tipo]
	e.relogio = d.cada * (D.REI.cada if e.furioso else 1.0)
	var qual: String = D.FURIAS[D.RIVAIS_EM_CAMPO.find(e.tipo)].id if e.troca else d.poder
	if e.furioso:
		e.troca = not e.troca
	poder_vem.append({"id": qual, "t": D.PODER_AVISO, "dono": weakref(null), "de": e})
	eventos.append({"e": "vem_poder", "id": qual, "p": e.pos, "chefe": e.tipo})


func _fantasma(e: Inimigo, dt: float) -> void:
	e.relogio -= dt
	if e.relogio <= 0.0:
		e.sumido = not e.sumido
		e.relogio = D.FANTASMA_SUMIDO if e.sumido else D.FANTASMA_VISTO


func _bruxa(e: Inimigo, dt: float) -> void:
	e.relogio -= dt
	if e.relogio > 0.0:
		return
	e.relogio = 0.5
	var curou := false
	for x in inimigos:
		if x != e and not x.morto and x.vida < x.vida_max and x.pos.distance_to(e.pos) <= D.BRUXA_RAIO:
			# Em chefe a cura vale um quarto
			x.vida = minf(x.vida + x.vida_max * D.BRUXA_CURA * (0.25 if D.CHEFES.has(x.tipo) else 1.0), x.vida_max)
			curou = true
	if curou:
		e.relogio = D.BRUXA_ESPERA
		eventos.append({"e": "curou", "p": e.pos})


func _dragao(e: Inimigo, dt: float) -> void:
	e.relogio -= dt
	if e.relogio > 0.0:
		return
	var perto := range(torres.size()).filter(func(i): return torres[i] != null and lugares[i].distance_to(e.pos) <= D.DRAGAO_RAIO)
	perto.sort_custom(func(a, b): return lugares[a].distance_squared_to(e.pos) < lugares[b].distance_squared_to(e.pos))
	if perto.is_empty():
		e.relogio = 0.5
		return
	e.relogio = D.DRAGAO_ESPERA
	var onde := []
	for i in perto.slice(0, 2):
		torres[i].apagada = D.DRAGAO_APAGA
		onde.append(lugares[i])
	eventos.append({"e": "dragao", "p": e.pos, "onde": onde})


# ---------- golpe do rival ----------

## "dono" é o campo de quem mandou: o imposto vai para ele.
func avisa_poder(id: String, dono) -> void:
	poder_vem.append({"id": id, "t": D.PODER_AVISO, "dono": weakref(dono)})
	eventos.append({"e": "vem_poder", "id": id, "p": heroi.pos})


func _sofre_poder(id: String, dono, de: Inimigo = null) -> void:
	var d := D.poder(id)
	var ev := {"e": "poder", "id": id, "p": forte}
	if de != null:
		ev.de = de.pos
		if D.CHEFE_CHAMA.has(id):
			# Os chamados nascem em volta dele e não pagam ouro
			var chama_quem: Array = D.CHEFE_CHAMA[id]
			for k in chama_quem[1]:
				nascer(chama_quem[0], false, maxf(de.prog - 20.0 - k * 22.0, 0.0), 1.0, de.rota).erguido = true
			ev.p = de.pos
			eventos.append(ev)
			return
	match id:
		"milagre":
			de.vida = minf(de.vida + de.vida_max * d.vale, de.vida_max)
			ev.p = de.pos
		"execucao":
			var perto := range(torres.size()).filter(func(i): return torres[i] != null and lugares[i].distance_to(de.pos) <= d.raio)
			perto.sort_custom(func(a, b): return lugares[a].distance_squared_to(de.pos) < lugares[b].distance_squared_to(de.pos))
			ev.onde = []
			for i in perto.slice(0, 2):
				torres[i].apagada = maxf(torres[i].apagada, d.dura)
				ev.onde.append(lugares[i])
		"casulo":
			for x in inimigos:
				if not x.morto and not D.CHEFES.has(x.tipo):
					var mais: float = x.vida_max * d.vale
					x.vida_max += mais
					x.vida += mais
		"ressaca":
			for x in inimigos:
				# Ninguém é jogado para dentro do castelo
				if not x.morto and not x.ar and not D.CHEFES.has(x.tipo) and x.prog < _totais[x.rota] * 0.8:
					x.prog = minf(x.prog + d.vale, _totais[x.rota] * 0.8)
					x.pos = ponto(x.prog, x.rota)
		"guarda":
			por_na_fila("esqueleto", 4, 0.7, 0.0, true)
			ev.p = caminho[0]
		"caes":
			por_na_fila("cao", 6, 0.5, 0.0, true)
			ev.p = caminho[0]
		"imposto":
			var leva := mini(int(ouro * d.vale), d.maximo)
			ouro -= leva
			if dono != null:
				dono.ouro += leva
			ev.ouro = leva
		"choro":
			for x in inimigos:
				if not x.morto:
					x.vida = minf(x.vida + x.vida_max * d.vale * (0.25 if D.CHEFES.has(x.tipo) else 1.0), x.vida_max)
		"machado":
			if heroi.volta <= 0.0:
				heroi.vida -= heroi_max() * d.vale
			ev.p = heroi.pos
		"gelo":
			var qual := -1
			for i in torres.size():
				if torres[i] != null and (qual < 0 or torres[i].gasto > torres[qual].gasto):
					qual = i
			if qual >= 0:
				torres[qual].apagada = maxf(torres[qual].apagada, d.dura)
				ev.p = lugares[qual]
				ev.lugar = qual
		_:
			feitico[id] = d.dura
			if id == "teia":
				heroi.destino = heroi.pos
				ev.p = heroi.pos
	eventos.append(ev)


# ---------- torres e herói ----------

## Alvo: quem está mais perto de chegar ao forte.
func _alvo(p: Vector2, alcance: float, ar: bool, fora := []) -> Inimigo:
	var melhor: Inimigo = null
	var maior := -1.0
	for e in inimigos:
		if e.morto or e.sumido or (e.ar and not ar) or e.pos.distance_to(p) > alcance or fora.has(e):
			continue
		var f := fracao(e)
		if f > maior:
			maior = f
			melhor = e
	return melhor


func _torres_atiram(dt: float) -> void:
	for i in torres.size():
		var t := torres[i]
		if t == null:
			continue
		if t.apagada > 0.0:
			t.apagada -= dt
			continue
		t.espera -= dt * (D.poder("inverno").vale if feitico.has("inverno") else 1.0)
		if t.espera > 0.0:
			continue
		var d: Dictionary = D.TORRES[t.tipo]
		var p: Vector2 = lugares[i]
		var alvo := _alvo(p, alcance_de(t) * (D.poder("cego").vale if feitico.has("cego") else 1.0), d.ar)
		if alvo == null:
			t.espera = 0.0
			continue
		t.espera += D.num(t, "espera") * rel("tambor", "espera") / (1.0 + fj("engrenagem")) * (D.PRECES[1].vale if furia > 0.0 else 1.0)
		var dano: float = D.num(t, "dano") * forca(t.tipo) * _caca(t.tipo, "dano")
		t.tiros += 1
		var ouro_: bool = lenda(t.tipo) and t.tiros % D.LENDA_TIRO == 0
		var l: Dictionary = D.LENDAS[t.tipo]
		if ouro_:
			dano *= l.get("dano", 1.0) if t.tipo != "arqueiros" else 1.0
		if lenda("alcance") and alvo.pos.distance_to(p) >= alcance_de(t) * D.LENDAS.alcance.longe:
			dano *= D.LENDAS.alcance.dano
		var tiro := {"e": "tiro", "dourado": ouro_, "tipo": t.tipo, "de": p, "p": alvo.pos, "lugar": i, "caminho": t.caminho}
		eventos.append(tiro)
		match t.tipo:
			"braseiro":
				var centro := alvo.pos
				for e in inimigos:
					if not e.morto and not e.ar and e.pos.distance_to(centro) <= D.num(t, "raio") * (l.raio if ouro_ else 1.0):
						e.queima = maxf(d.queima[t.nivel] * forca("braseiro"), e.queima if e.queima_tempo > 0.0 else 0.0)
						e.queima_tempo = d.queima_tempo
						ferir(e, dano, false)
				if D.num(t, "chao") > 0.0:
					brasas[i] = {"p": centro, "raio": D.num(t, "chao_raio"), "dano": D.num(t, "chao") * forca("braseiro"), "t": D.num(t, "chao_tempo")}
			"caldeirao":
				var centro := alvo.pos
				for e in inimigos:
					if not e.morto and not e.sumido and not e.ar and e.pos.distance_to(centro) <= d.raio * (l.raio if ouro_ else 1.0):
						e.acido = maxf(d.acido[t.nivel], e.acido if e.acido_tempo > 0.0 else 0.0)
						e.acido_tempo = D.num(t, "acido_tempo") * forca("caldeirao")
						e.veneno = maxf(e.veneno, D.num(t, "veneno") * forca("caldeirao"))
						e.cobica = maxf(e.cobica, D.num(t, "cobica"))
						ferir(e, dano, false)
			"obelisco":
				tiro.pontos = []
				var levou := []
				while alvo != null and levou.size() < D.num(t, "saltos") + sel("trovao", "saltos", 0) + (l.saltos if ouro_ else 0):
					levou.append(alvo)
					tiro.pontos.append(alvo.pos)
					ferir(alvo, dano, false)
					dano *= D.num(t, "perde") if not ouro_ else 1.0
					var aqui := alvo.pos
					alvo = null
					var melhor: float = d.salto
					for e in inimigos:
						if not e.morto and not e.sumido and not levou.has(e) and e.pos.distance_to(aqui) < melhor:
							melhor = e.pos.distance_to(aqui)
							alvo = e
			"sino":
				for e in inimigos:
					if not e.morto and not e.ar and e.pos.distance_to(p) <= alcance_de(t):
						e.lento = maxf(D.num(t, "lento"), e.lento if e.lento_tempo > 0.0 else 0.0)
						e.lento_tempo = d.lento_tempo * forca("sino")
						# Vários Sinos do Silêncio não prendem o mesmo monstro para sempre
						var para: float = maxf(D.num(t, "para"), l.para if ouro_ else 0.0)
						if para > 0.0 and e.folga <= 0.0:
							e.parado = para * (0.4 if D.CHEFES.has(e.tipo) else 1.0)
							e.folga = e.parado + 1.0
						ferir(e, dano, false)
			"arqueiros":
				var ja := []
				tiro.pontos = []
				while alvo != null and ja.size() < int(D.num(t, "alvos", 1)):
					ja.append(alvo)
					tiro.pontos.append(alvo.pos)
					ferir(alvo, dano * (D.num(t, "voador", 1.0) if alvo.ar else 1.0), false)
					if reliquias.has("flecha") and not alvo.morto:
						var brasa := D.reliquia("flecha")
						alvo.queima = maxf(brasa.queima[t.nivel] * forca("arqueiros"), alvo.queima if alvo.queima_tempo > 0.0 else 0.0)
						alvo.queima_tempo = maxf(alvo.queima_tempo, brasa.tempo)
					alvo = _alvo(p, alcance_de(t), true, ja) if D.num(t, "alvos", 1) > 1 else null
				if ouro_:
					for e in inimigos:
						if not e.morto and not e.sumido and e.pos.distance_to(tiro.p) <= l.raio:
							ferir(e, dano * l.dano, false)
			_:
				if D.num(t, "linha") > 0.0:
					# A lança segue reto até o fim do alcance e fere todos no caminho
					var ate: Vector2 = p + (alvo.pos - p).normalized() * alcance_de(t)
					tiro.pontos = [ate]
					for e in inimigos:
						if not e.morto and Geometry2D.get_closest_point_to_segment(e.pos, p, ate).distance_to(e.pos) <= D.num(t, "linha"):
							ferir(e, dano, d.fura)
				else:
					ferir(alvo, dano * (D.num(t, "chefe", 1.0) if D.CHEFES.has(alvo.tipo) else 1.0), d.fura)


func _heroi(dt: float) -> void:
	var h := heroi
	h.antes = h.pos
	h.golpe = maxf(h.golpe - dt, 0.0)
	h.muralha = maxf(h.muralha - dt, 0.0)
	if h.volta > 0.0:
		h.volta -= dt
		if h.volta <= 0.0:
			h.vida = heroi_max()
			h.pos = forte + Vector2(0, 80)
			h.antes = h.pos
			h.destino = h.pos
			if lenda("folego"):
				_congela(forte, D.LENDAS.folego.raio, D.LENDAS.folego.para)
				eventos.append({"e": "lenda", "id": "folego", "p": forte})
		return
	if h.vida <= 0.0 and lenda("heroi") and not renasceu:
		renasceu = true
		h.vida = heroi_max()
		eventos.append({"e": "lenda", "id": "heroi", "p": h.pos})
	if h.vida <= 0.0:
		h.volta = rel("renasce", "volta", H.volta * (1.0 - fj("folego")))
		eventos.append({"e": "heroi_caiu", "p": h.pos})
		return
	h.pos = h.pos.move_toward(h.destino, H.vel * dt)
	if h.segurando == 0:
		h.vida = minf(h.vida + H.cura * dt, heroi_max())
	h.espera = maxf(h.espera - dt, 0.0)
	if h.espera <= 0.0:
		var alvo := _alvo(h.pos, H.alcance, D.HEROIS[heroi_tipo].ar)
		if alvo != null:
			h.espera = H.espera
			eventos.append({"e": {"guardiao": "espada", "arqueira": "flechada", "mago": "magia"}[heroi_tipo], "de": h.pos, "p": alvo.pos, "ar": alvo.ar})
			var dano: float = H.dano * pow(1.08, onda) * bravura() * rel("sede", "dano")
			var a: Dictionary = D.ARMAS[heroi_tipo][arma]
			var area: float = a.get("area", D.HEROIS[heroi_tipo].area) * dom("area")
			var fura: bool = a.get("fura", D.HEROIS[heroi_tipo].fura)
			if area > 0.0:
				var centro := alvo.pos
				for e in inimigos:
					if e.pos.distance_to(centro) <= area and (not e.ar or D.HEROIS[heroi_tipo].ar):
						if a.has("gela"):
							e.lento = maxf(a.gela, e.lento if e.lento_tempo > 0.0 else 0.0)
							e.lento_tempo = maxf(e.lento_tempo, D.GELA_TEMPO)
						ferir(e, dano, fura)
			else:
				ferir(alvo, dano, fura)
			h.vida = minf(h.vida + rel("sede", "cura", 0.0), heroi_max())


func _meteoros(dt: float) -> void:
	for m in meteoros:
		m.t -= dt
		if m.t > 0.0:
			continue
		var d: Dictionary = D.HEROIS.mago.meteoro
		eventos.append({"e": "meteoro_caiu", "p": m.p})
		for e in inimigos:
			if not e.ar and e.pos.distance_to(m.p) <= d.raio:
				e.queima = maxf(d.queima * bravura(), e.queima if e.queima_tempo > 0.0 else 0.0)
				e.queima_tempo = 3.0
				ferir(e, d.dano * dom("dois_dano") * pow(1.08, onda) * bravura(), true)
	meteoros = meteoros.filter(func(m): return m.t > 0.0)


## Prece do modo Sem Fim.
func reza(qual: int) -> bool:
	if not preces.has(qual) or envio_espera > 0.0:
		return false
	var d: Dictionary = D.PRECES[qual]
	if almas < d.custo:
		return false
	almas -= d.custo
	envio_espera = D.ENVIO_ESPERA
	var ev := {"e": "prece", "id": d.id, "p": forte}
	match d.id:
		"ouro": ouro += d.ouro
		"furia": furia = d.dura
		"vela": chama += d.chama
		"gelo":
			for e in inimigos:
				e.parado = maxf(e.parado, d.para * (0.4 if D.CHEFES.has(e.tipo) else 1.0))
		"raio":
			ev.pontos = []
			for e in inimigos:
				if not e.morto:
					ev.pontos.append(e.pos)
					ferir(e, d.dano * pow(1.12, onda), true)
	eventos.append(ev)
	return true


func anda(dt: float) -> void:
	tempo += dt
	furia = maxf(furia - dt, 0.0)
	envio_espera = maxf(envio_espera - dt, 0.0)
	poder_espera = maxf(poder_espera - dt, 0.0)
	if onda > _onda_vista:
		_onda_vista = onda
		_comeca_onda()
	for k in feitico.keys():
		feitico[k] -= dt
		if feitico[k] <= 0.0:
			feitico.erase(k)
	for v in poder_vem:
		v.t -= dt
		if v.t <= 0.0:
			var de: Inimigo = v.get("de")
			if de == null or not de.morto:
				_sofre_poder(v.id, v.dono.get_ref(), de)
	poder_vem = poder_vem.filter(func(v): return v.t > 0.0)
	for k in brasas.keys():
		brasas[k].t -= dt
		if brasas[k].t <= 0.0:
			brasas.erase(k)
	var i := 0
	while i < fila.size():
		if fila[i].t <= tempo:
			nascer(fila[i].tipo, fila[i].enviado, 0.0, fila[i].vida)
			fila.remove_at(i)
		else:
			i += 1
	for c in corpos:
		c.t -= dt
	corpos = corpos.filter(func(c): return c.t > 0.0)
	for m in muralhas:
		m.t -= dt
	muralhas = muralhas.filter(func(m): return m.t > 0.0)
	_anda_inimigos(dt)
	_torres_atiram(dt)
	_meteoros(dt)
	_heroi(dt)
	inimigos = inimigos.filter(func(e): return not e.morto)
