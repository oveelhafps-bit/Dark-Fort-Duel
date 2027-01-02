extends SceneTree
## Os números da ficha (jogo/ficha.gd) contra o que acontece de verdade no campo.
## Rodar: godot --headless --path . -s res://testes/ficha.gd
const D = preload("res://regras/dados.gd")
const Campo = preload("res://regras/campo.gd")
const Ficha = preload("res://jogo/ficha.gd")
var erros := 0
var contas := 0


func igual(nome: String, ficha: float, real: float, folga := 0.01) -> void:
	contas += 1
	if absf(ficha - real) > maxf(absf(real) * folga, 0.001):
		erros += 1
		print("ERRO: %s: a ficha diz %.3f, o campo fez %.3f" % [nome, ficha, real])


func campo(rico: bool, heroi := "guardiao") -> Campo:
	var c := Campo.new(0)
	var f := {}
	if rico:
		for x in D.FORJA:
			f[x.id] = 7
	c.poe_forja(f)
	c.poe_heroi(heroi)
	c.poe_treino(8 if rico else 1, [0, 0, 0])
	if rico:
		c.poe_build([], 0, "caca")
		for id in ["tambor", "olho", "sede", "furia", "reis", "moeda", "almas", "geada"]:
			c.pega_reliquia(id)
		c.onda = 6
	c._onda_vista = c.onda
	c.heroi.pos = Vector2(-5000, -5000)
	c.heroi.destino = c.heroi.pos
	return c


## Um alvo que não morre, parado na frente da torre
func alvo(c: Campo, tipo: String, p: Vector2) -> Campo.Inimigo:
	var e := c.nascer(tipo, false)
	e.vida_max = 1e9
	e.vida = 1e9
	e.pos = p
	e.prog = 200.0
	return e


func _torres(rico: bool, feitico: String) -> void:
	for tipo in D.ORDEM_TORRES:
		for forma in [[0, -1], [1, -1], [2, 0], [2, 1]]:
			var c := campo(rico)
			if feitico != "":
				c.feitico[feitico] = 999.0
			c.torres[0] = Ficha.faz_torre(tipo, forma[0], forma[1])
			var f := Ficha.torre(c, c.torres[0])
			var nome := "%s %s %s %s" % [tipo, forma, "rico" if rico else "novo", feitico]
			var e := alvo(c, "esqueleto", c.lugares[0] + Vector2(f.n.alcance - 1.0, 0))
			c._torres_atiram(D.PASSO)
			igual(nome + " dano", f.n.dano, 1e9 - e.vida)
			igual(nome + " sofre", Ficha.sofre(c, e), (func():
				var antes := e.vida
				c.ferir(e, 1000.0, false)
				return (antes - e.vida) / 1000.0).call())
			if f.n.has("fogo"):
				igual(nome + " fogo", f.n.fogo, e.queima * c.sel("brasa", "fogo"))
			if f.n.has("lento"):
				igual(nome + " lento", f.n.lento, e.lento)
			# Ritmo: tiros em 120 segundos
			c.torres[0].tiros = 0
			for i in 3600:
				c._torres_atiram(D.PASSO)
				c.eventos.clear()
			igual(nome + " ritmo", f.n.espera, 120.0 / c.torres[0].tiros, 0.03)
			# Um passo além do alcance ela não atira
			e.pos = c.lugares[0] + Vector2(f.n.alcance + 1.0, 0)
			c.torres[0].tiros = 0
			c.torres[0].espera = 0.0
			c._torres_atiram(D.PASSO)
			igual(nome + " alcance", 0, c.torres[0].tiros)


func _heroi(rico: bool) -> void:
	for quem in D.ORDEM_HEROIS:
		for arma in 3:
			var c := campo(rico, quem)
			c.poe_build([], arma, "caca")
			c.heroi.pos = Vector2(400, 400)
			c.heroi.destino = c.heroi.pos
			var f := Ficha.heroi(c)
			var e := alvo(c, "esqueleto", c.heroi.pos + Vector2(20, 0))
			c._heroi(D.PASSO)
			igual("%s %d dano" % [quem, arma], f.n.dano, 1e9 - e.vida)
			var n := 0
			c.eventos.clear()
			for i in 3600:
				c._heroi(D.PASSO)
			n = c.eventos.filter(func(x): return x.e in ["espada", "flechada", "magia"]).size()
			igual("%s %d ritmo" % [quem, arma], f.n.espera, 120.0 / n, 0.06)
			if arma > 0:
				continue
			for qual in 2:
				var m := Ficha.magia(c, qual)
				e.vida = 1e9
				if qual == 0:
					c.golpe()
					igual(quem + " magia 1", m.n.dano * (int(D.HEROIS.arqueira.rajada.flechas * c.dom("um_quantos")) if quem == "arqueira" else 1), 1e9 - e.vida)
				else:
					c.muralha(e.pos)
					if quem == "mago":
						for i in 25:
							c._meteoros(D.PASSO)
						igual("meteoro", m.n.dano, 1e9 - e.vida)
					else:
						c.heroi.pos = Vector2(-5000, -5000)
						e.pos = c.muralhas[0].p
						e.queima_tempo = 0.0
						c._anda_inimigos(D.PASSO)
						igual(quem + " magia 2", m.n.dano, (1e9 - e.vida) / D.PASSO)


func _monstros() -> void:
	for rico in [false, true]:
		for tipo in D.INIMIGOS:
			for estado in ["", "acido", "lento", "ferro", "mare", "escudo"]:
				var c := campo(rico)
				var e := alvo(c, tipo, c.ponto(200.0))
				e.relogio = 999.0
				if estado == "acido":
					e.acido = 0.7
					e.acido_tempo = 5.0
					e.cobica = 0.5
				elif estado == "lento":
					e.lento = 0.5
					e.lento_tempo = 5.0
				elif estado != "":
					c.feitico[estado] = 99.0
				var f := Ficha.monstro(c, e)
				var nome := "%s %s %s" % [tipo, estado, "rico" if rico else "novo"]
				var v := e.vida
				c.ferir(e, 1000.0, false)
				igual(nome + " sofre", f.n.sofre, (v - e.vida) / 1000.0)
				var p := e.prog
				c._anda_inimigos(D.PASSO)
				igual(nome + " anda", f.n.anda, (e.prog - p) / D.PASSO)
				c.forja.erase("saque")
				f = Ficha.monstro(c, e)
				var ouro := c.ouro
				var almas := c.almas
				e.vida = 0.001
				c.ferir(e, 1000.0, true)
				igual(nome + " ouro", roundf(f.n.ouro), c.ouro - ouro)
				igual(nome + " almas", f.n.almas, c.almas - almas)


func _cartas() -> void:
	for guerra in [false, true]:
		for onda in [1, 7]:
			var d = (load("res://regras/guerra.gd").new() if guerra else load("res://regras/duelo.gd").new(0))
			var c: Campo = d.campos[0]
			var la: Campo = d.campos[1]
			c.poe_forja({"estandarte": 10 if onda == 7 else 4})
			d.onda = onda
			la.onda = onda
			la.aperto = 1.3
			for qual in D.CARTAS[d.mapa]:
				var f := Ficha.envio(c, la, qual, guerra)
				c.almas = 999
				c.envio_espera = 0.0
				la.fila.clear()
				la.inimigos.clear()
				if not d._enviar(0, qual):
					erros += 1
					print("ERRO: não mandou a carta ", qual)
					continue
				igual("carta %d quantos" % qual, f.n.quantos, la.fila.size())
				var x: Dictionary = la.fila[0]
				igual("carta %d vida" % qual, f.n.vida, la.nascer(x.tipo, x.enviado, 0.0, x.vida).vida_max)
	var c := campo(true)
	var e := alvo(c, "cavaleiro", c.ponto(200.0))
	c.almas = 999
	var f := Ficha.prece(c, 3)
	c.reza(3)
	igual("ira", f.n.dano, 1e9 - e.vida)


## Toda ficha abre, com todo texto preenchido
func _todas() -> void:
	var fichas := []
	for rico in [false, true]:
		var c := campo(rico)
		for tipo in D.ORDEM_TORRES:
			fichas.append(Ficha.torre_toda(c, tipo))
			fichas.append(Ficha.nova(c, tipo))
			fichas.append(Ficha.melhoria(c, Ficha.faz_torre(tipo, 0)))
			for k in 2:
				fichas.append(Ficha.melhoria(c, Ficha.faz_torre(tipo, 1), k))
		for r in D.RELIQUIAS:
			fichas.append(Ficha.reliquia(c, r.id))
		for i in D.PRECES.size():
			fichas.append(Ficha.prece(c, i))
		fichas.append(Ficha.castelo(c))
	for x in D.FORJA:
		for n in [0, 5, 10]:
			fichas.append(Ficha.forja(x.id, n))
	for s in D.SELOS:
		fichas.append(Ficha.selo(s))
	for f in fichas:
		contas += 1
		if f.linhas.is_empty() or f.linhas.any(func(l): return l[1].is_empty()) or f.efeitos.any(func(e): return e[0] == "" or "%s" in e[0] or "%d" in e[0]):
			erros += 1
			print("ERRO: ficha quebrada ", f)


func _init() -> void:
	for rico in [false, true]:
		_torres(rico, "")
		_heroi(rico)
	_torres(true, "cego")
	_torres(true, "inverno")
	_monstros()
	_cartas()
	_todas()
	print("FICHA: %d contas, %d erros" % [contas, erros])
	quit(1 if erros > 0 else 0)
