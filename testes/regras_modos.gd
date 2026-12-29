extends "res://testes/regras.gd"
## Confere as regras dos heróis novos, da Guerra e do Sem Fim, e o progresso guardado.
## Rodar: godot --headless --path . -s res://testes/regras_modos.gd

const Guerra = preload("res://regras/guerra.gd")
const SemFim = preload("res://regras/semfim.gd")
const Progresso = preload("res://jogo/progresso.gd")


func _init() -> void:
	_herois()
	_guerra()
	_semfim()
	_guardado()
	print("MODOS: %d certos, %d erros" % [certos, erros])
	quit(1 if erros > 0 else 0)


func _com(heroi: String) -> Campo:
	var c := Campo.new()
	c.poe_heroi(heroi)
	return c


func _no_heroi(c: Campo, tipo: String, longe := 40.0) -> Object:
	var e = c.nascer(tipo, false, 300.0)
	e.pos = c.heroi.pos + Vector2(longe, 0)
	e.antes = e.pos
	return e


func _herois() -> void:
	confere("três heróis com texto", D.ORDEM_HEROIS.size() == 3 and D.ORDEM_HEROIS.all(func(h): return D.HEROIS[h].dicas.size() == 3 and D.HEROIS[h].nome != ""))
	var g := Campo.new()
	confere("sem escolher, é o Guardião de sempre", g.heroi_tipo == "guardiao" and g.H == D.HEROI and g.heroi.vida == D.HEROI.vida)
	var acerta := {}
	for h in D.ORDEM_HEROIS:
		var c := _com(h)
		confere(h + " nasce com a vida dele", is_equal_approx(c.heroi.vida, D.HEROIS[h].numeros.vida))
		var e = _no_heroi(c, "corvo", 45.0)
		c._heroi(D.PASSO)
		acerta[h] = e.vida < e.vida_max
	confere("só quem atira acerta voador", acerta == {"guardiao": false, "arqueira": true, "mago": true})
	var c := _com("arqueira")
	var e = _no_heroi(c, "inchado", 150.0)
	e.vida_max = 9999.0
	e.vida = 9999.0
	c._heroi(D.PASSO)
	confere("arqueira alcança de longe", e.vida < e.vida_max and c.eventos[-1].e == "flechada")
	confere("rajada fere e gasta", c.golpe() and c.eventos[-1].e == "rajada" and c.eventos[-1].pontos.size() == D.HEROIS.arqueira.rajada.flechas and not c.golpe())
	c = _com("arqueira")
	confere("rajada sem alvo não quebra", c.golpe() and c.eventos[-1].pontos.is_empty())
	c = _com("arqueira")
	e = c.nascer("cavaleiro", false, 300.0)
	var livre := Campo.new()
	var e2 = livre.nascer("cavaleiro", false, 300.0)
	confere("espinhos no chão", c.muralha(e.pos))
	c.heroi.volta = 99.0
	livre.heroi.volta = 99.0
	for k in 30:
		c.anda(D.PASSO)
		livre.anda(D.PASSO)
	confere("espinhos seguram e ferem", e.prog < e2.prog - 5.0 and e.vida < e2.vida)
	c = _com("mago")
	e = _no_heroi(c, "cavaleiro", 60.0)
	var outro = _no_heroi(c, "esqueleto", 75.0)
	c._heroi(D.PASSO)
	confere("magia pega em bando e fura armadura", outro.vida < outro.vida_max and is_equal_approx(e.vida_max - e.vida, D.HEROIS.mago.numeros.dano))
	confere("nevasca para quem está perto", c.golpe() and e.parado > 2.0)
	c = _com("mago")
	e = c.nascer("inchado", false, 300.0)
	c.heroi.pos = Vector2(900, 650)
	c.heroi.destino = c.heroi.pos
	confere("meteoro sai", c.muralha(e.pos) and e.vida == e.vida_max)
	for k in 27:
		c.anda(D.PASSO)
	confere("meteoro cai e queima", e.vida < e.vida_max - 50.0 and e.queima_tempo > 0.0 and c.meteoros.is_empty())


func _guerra() -> void:
	var d = Guerra.new()
	confere("dois castelos no mesmo chão", d.campos[0].forte == D.TODOS[6].forte and d.campos[1].forte == D.TODOS[6].forte2)
	confere("cada um tem os seus lugares", d.campos[0].lugares.size() == 7 and d.campos[1].lugares.size() == 7 and not d.campos[0].lugares.any(func(l): return d.campos[1].lugares.has(l)))
	confere("a estrada é uma só, nos dois sentidos", is_equal_approx(d.campos[0].total, d.campos[1].total) and d.campos[0].caminho[0] == d.campos[1].caminho[-1])
	var meio: float = d.campos[0].total / 2.0
	var a = d.campos[0].nascer("cavaleiro", false, meio - 12.0)
	var b = d.campos[1].nascer("cavaleiro", false, meio - 12.0)
	var f = d.campos[1].nascer("corvo", false, 10.0)
	for c in d.campos:
		c.heroi.volta = 99.0
	var onde: float = a.prog
	for k in 30:
		d.anda()
	confere("quem se encontra para e briga", a.briga and b.briga and a.prog < onde + 4.0)
	confere("os dois apanham igual", a.vida < a.vida_max and is_equal_approx(a.vida, b.vida))
	confere("voador passa por cima", f.prog > 40.0 and not f.briga)
	d.campos[1].ferir(b, 1e9, true)
	for k in 30:
		d.anda()
	confere("sem inimigo volta a andar", not a.briga and a.prog > onde + 10.0)
	d.campos[0].heroi.volta = 0.0
	d.manda(0, {"o": "mover", "p": Vector2(980, 300)})
	confere("herói não vai morar no castelo do rival", d.campos[0].heroi.destino.x <= 500.0 + D.GUERRA.passa)
	d.manda(1, {"o": "mover", "p": Vector2(20, 300)})
	confere("nem o do rival no seu", d.campos[1].heroi.destino.x >= 500.0 - D.GUERRA.passa)
	# Refazer as ordens dá a mesma guerra
	var x = Guerra.new()
	x.poe_rival(0, "normal", 11)
	x.poe_rival(1, "normal", 12)
	while x.vencedor == -1:
		x.anda()
	var y = Guerra.new()
	var i := 0
	while y.vencedor == -1:
		while i < x.ordens.size() and x.ordens[i].passo == y.passo:
			y.manda(x.ordens[i].lado, x.ordens[i].ordem)
			i += 1
		y.anda()
	confere("guerra se repete igual", x.passo == y.passo and x.vencedor == y.vencedor and x.campos[0].mortes == y.campos[0].mortes and x.campos[1].chama == y.campos[1].chama)
	confere("guerra acaba no tempo", x.tempo <= D.GUERRA.tempo + 1.0)
	var ids := {}
	for c in x.campos:
		for e in c.inimigos:
			confere("número repetido", not ids.has(e.id))
			ids[e.id] = true
	for n in range(1, 11):
		x = Guerra.new()
		x.poe_rival(1, D.rival_do_duelo(n), 3)
		confere("guerra %d: chefe só na metade e no fim" % n, range(1, 13).filter(func(k): return x.tropa_da_onda(k).any(func(g): return D.CHEFES.has(g[0]))) == [6, 12])
	x = Guerra.new()
	x.poe_rival(1, D.rival_do_duelo(1), 3)
	while x.vencedor == -1:
		x.anda()
	confere("parado perde a guerra", x.vencedor == 1)


func _semfim() -> void:
	for m in 6:
		for n in range(1, 60):
			var t := D.onda_semfim(m, n)
			var tem: bool = t.any(func(g): return D.CHEFES.has(g[0]))
			if tem != (n % 5 == 0) or t.is_empty():
				confere("onda %d do mapa %d" % [n, m], false)
	var d = SemFim.new(2, 9)
	confere("prece só depois da onda 1", not d.manda(0, {"o": "prece", "qual": 0}))
	confere("não há ataque ao rival", not d.manda(0, {"o": "enviar", "qual": D.CARTAS[2][0]}))
	var c: Campo = d.campos[0]
	c.chama = 100000
	c.heroi.volta = 1e9
	var vieram := []
	var nomes := []
	while d.onda < 21:
		var prox: String = d.proximo_chefe()
		var antes: int = d.onda
		d.anda()
		if d.onda != antes and d.onda % 5 == 0:
			nomes.append(prox)
			confere("chefe anunciado é o que vem", d.chefe_de(0) == prox)
		c.eventos.clear()
	confere("quatro chefes, sem repetir em seguida (%s)" % ", ".join(nomes), nomes.size() == 4 and range(3).all(func(k): return nomes[k] != nomes[k + 1]))
	confere("o outro campo fica vazio", d.campos[1].inimigos.is_empty() and d.campos[1].fila.is_empty())
	confere("não acaba sozinho", d.vencedor == -1 and d.tempo > D.TEMPO_MAXIMO)
	c.inimigos.clear()
	var e = c.nascer("inchado", false)
	for k in 4:
		c.almas = 100
		c.envio_espera = 0.0
		var antes := [c.ouro, c.chama, e.vida]
		confere("prece %d" % k, d.manda(0, {"o": "prece", "qual": k}) and c.almas == 100 - D.PRECES[k].custo)
		confere("prece %d faz efeito" % k, [c.ouro > antes[0], c.furia > 0.0, c.chama > antes[1], e.vida < antes[2]][k])
	c.envio_espera = 0.0
	c.almas = 0
	confere("sem almas, sem prece", not d.manda(0, {"o": "prece", "qual": 0}) and not d.manda(0, {"o": "prece", "qual": 9}))
	c.chama = 0
	d.anda()
	confere("castelo caiu, acabou", d.vencedor == 1)
	confere("duelo comum não tem prece", not Duelo.new().manda(0, {"o": "prece", "qual": 0}))


func _guardado() -> void:
	Progresso.arquivo = "user://teste_guardado_%d.json" % OS.get_process_id()
	# Arquivo de quem já jogava antes dos heróis
	var f := FileAccess.open(Progresso.arquivo, FileAccess.WRITE)
	f.store_string(JSON.stringify({"versao": 1, "liberado": 5, "cinzas": 77, "forja": {"heroi": 2}, "vitorias": 4, "som": true}))
	f.close()
	var p := Progresso.new()
	confere("progresso antigo continua", p.liberado == 5 and p.cinzas == 77 and p.forja.heroi == 2 and p.heroi == "guardiao" and p.recorde == 0)
	confere("no duelo 5 os três estão livres", D.ORDEM_HEROIS.all(p.tem_heroi))
	p.escolhe_heroi("mago")
	var g := p.fecha_semfim(9)
	confere("recorde novo paga", g.recorde and g.cinzas == D.premio_semfim(9) and p.recorde == 9)
	confere("onda menor não é recorde", not p.fecha_semfim(4).recorde and p.recorde == 9)
	p = Progresso.new()
	confere("herói e recorde voltam", p.heroi == "mago" and p.recorde == 9)
	p.premia(0, 10, 2)
	confere("guerra não libera rival", p.liberado == 5)
	f = FileAccess.open(Progresso.arquivo, FileAccess.WRITE)
	f.store_string(JSON.stringify({"liberado": 1, "heroi": "mago", "recorde": -4}))
	f.close()
	p = Progresso.new()
	confere("herói preso não entra por arquivo", p.heroi == "guardiao" and p.recorde == 0 and not p.escolhe_heroi("arqueira"))
	DirAccess.remove_absolute(Progresso.arquivo)
