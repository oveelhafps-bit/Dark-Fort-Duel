extends SceneTree
## Treino dos heróis, reis que crescem, Builds e gravação da Guerra. Rodar: godot --headless --path . -s res://testes/regras_novas.gd

const D = preload("res://regras/dados.gd")
const Desafio = preload("res://regras/desafio.gd")
const Torre = preload("res://regras/torre.gd")
const SemFim = preload("res://regras/semfim.gd")
const Duelo = preload("res://regras/duelo.gd")
const Guerra = preload("res://regras/guerra.gd")
const Campo = preload("res://regras/campo.gd")
const Gravacao = preload("res://regras/gravacao.gd")
const Rival = preload("res://regras/rival.gd")
const Progresso = preload("res://jogo/progresso.gd")

var certos := 0
var erros := 0


func confere(nome: String, ok: bool) -> void:
	if ok:
		certos += 1
	else:
		erros += 1
		print("ERRO: " + nome)


func _init() -> void:
	_treino()
	_furias()
	_evolui()
	_builds()
	_guerra()
	_guardado()
	_semfim()
	_arsenal()
	_dourada()
	print("NOVAS: %d certos, %d erros" % [certos, erros])
	quit(1 if erros > 0 else 0)


func _treino() -> void:
	confere("nível 1 sem nada", D.treino_nivel(0) == [1, 0])
	confere("nível 2 na conta certa", D.treino_nivel(D.treino_custo(1)) == [2, 0] and D.treino_nivel(D.treino_custo(1) - 1)[0] == 1)
	confere("para no máximo", D.treino_nivel(999999) == [D.TREINO_MAX, 0])
	for h in D.ORDEM_HEROIS:
		var base := Campo.new(0)
		base.poe_heroi(h)
		var igual := Campo.new(0)
		igual.poe_heroi(h)
		igual.poe_treino(1, [0, 1, 0])
		confere(h + " nível 1 é igual ao de antes", igual.heroi.vida == base.heroi.vida and igual.H == base.H and igual.dons.is_empty() and igual.golpe_espera() == base.golpe_espera())
		confere(h + " tem três pares de dons", D.DONS[h].size() == 3 and D.DONS[h].all(func(l): return l.size() == 2))
		var forte := Campo.new(0)
		forte.poe_heroi(h)
		forte.poe_treino(10, [-1, -1, -1])
		confere(h + " nível 10 tem mais vida", is_equal_approx(forte.heroi.vida, base.heroi.vida * 1.36))
		for i in 3:
			for k in 2:
				var c := Campo.new(0)
				c.poe_heroi(h)
				var e := [-1, -1, -1]
				e[i] = k
				c.poe_treino(D.TREINO_DONS[i] - 1, e)
				confere("dom não vale antes do nível", c.dons.is_empty())
				c.poe_treino(D.TREINO_DONS[i], e)
				confere("%s %s vale" % [h, D.DONS[h][i][k].nome], not c.dons.is_empty() and D.DONS[h][i][k].muda.keys().all(func(x): return c.dons.has(x)))
				var antes: float = _dano(h, [-1, -1, -1], i)
				confere("%s não quebra a luta" % D.DONS[h][i][k].nome, _dano(h, e, i) > 0.0 and antes > 0.0)
	confere("os números originais não mudam", D.HEROI.vel == 135.0 and D.HEROIS.arqueira.numeros.alcance == 180.0)


## Solta os dois poderes num bando e devolve quanto feriu.
func _dano(h: String, e: Array, i: int) -> float:
	var c := Campo.new(0)
	c.poe_heroi(h)
	c.poe_treino(D.TREINO_DONS[i], e)
	c.heroi.pos = c.ponto(200.0)
	c.heroi.destino = c.heroi.pos
	for k in 8:
		c.nascer("inchado", false, 130.0 + k * 15.0)
	var soma := func() -> float: return c.inimigos.reduce(func(a, x): return a + x.vida, 0.0)
	var tinha: float = soma.call()
	c.golpe()
	c.muralha(c.ponto(200.0))
	for k in 90:
		c.anda(D.PASSO)
	return tinha - soma.call()


## O rival e a tropa crescem com quem joga; o online fica igual.
func _evolui() -> void:
	confere("evolução soma forja, herói e build", D.evolucao({"sino": 3, "forte": 2}, 4, true) == 5 + 3 * D.EVOLUI.nivel + D.EVOLUI.build)
	for n in range(1, 11):
		var parado := D.rival_do_duelo(n)
		confere("sem evolução nada muda", not parado.furia and parado.dureza == 1.0)
		var antes := D.rival_do_duelo(n, 0.0)
		for p in [10.0, 30.0, 60.0]:
			var r := D.rival_do_duelo(n, p)
			confere("o rei %d cresce" % n, r.dureza > antes.dureza and r.forja.values().reduce(func(a, b): return a + b, 0) >= antes.forja.values().reduce(func(a, b): return a + b, 0))
			antes = r
	for n in range(31, 60):
		confere("depois do trigésimo, cada volta pesa mais", D.dureza_rei(n) > D.dureza_rei(n - 10))
	var t := Torre.new(0, 1)
	var antes: float = t.dureza_da_onda(6)
	t.evoluiu = 20.0
	confere("a Torre cresce junto", t.dureza_da_onda(6) > antes and t.dureza_da_onda(8) > t.dureza_da_onda(6))


func _builds() -> void:
	var c := Campo.new(0)
	c.ouro = 999
	confere("sem build, as seis torres", D.ORDEM_TORRES.all(func(x): return c.pode_torre(x)))
	c.poe_build(D.BUILDS[0], 0, "")
	confere("com build, só as quatro", D.ORDEM_TORRES.filter(func(x): return c.pode_torre(x)).size() == 4 and not c.construir(0, "obelisco") and c.construir(0, "sino"))
	for b in D.BUILDS:
		confere("build pronta tem quatro e acerta voador", b.size() == D.BUILD_TORRES and b.any(func(x): return D.TORRES[x].ar))
	for h in D.ORDEM_HEROIS:
		var base := Campo.new(0)
		base.poe_heroi(h)
		var vida: float = base.heroi_max()
		var igual := Campo.new(0)
		igual.poe_heroi(h)
		igual.poe_build([], 0, "")
		confere("a primeira arma não muda nada", igual.H == base.H and is_equal_approx(igual.heroi_max(), vida) and igual.golpe_espera() == base.golpe_espera())
		confere("três armas", D.ARMAS[h].size() == 3 and not D.ARMAS[h][0].has("muda"))
		for k in [1, 2]:
			var x := Campo.new(0)
			x.poe_heroi(h)
			x.poe_build([], k, "")
			confere("%s muda o herói" % D.ARMAS[h][k].nome, x.H != base.H)
			confere("a vida começa cheia", is_equal_approx(x.heroi.vida, x.heroi_max()))
	# O machado acerta quem está em volta; a espada, um só
	for k in [0, 1]:
		var x := Campo.new(0)
		x.poe_build([], k, "")
		var a = x.nascer("esqueleto", false, 300.0)
		var b = x.nascer("esqueleto", false, 312.0)
		x.heroi.pos = a.pos
		x.heroi.destino = a.pos
		for i in int(1.6 / D.PASSO):
			x.anda(D.PASSO)
		var feridos := [a, b].filter(func(e): return e.vida < e.vida_max).size()
		confere("%s fere %d" % [D.ARMAS.guardiao[k].nome, feridos], feridos == k + 1)
	# Selos
	for s in D.ORDEM_SELOS:
		confere("selo %s completo" % s, D.SELOS[s].has("nome") and D.SELOS[s].has("dica") and D.SELOS[s].has("abre"))
	var fere := func(selo: String, lento: float) -> float:
		var x := Campo.new(0)
		x.poe_build([], 0, selo)
		var e = x.nascer("brutamonte" if D.INIMIGOS.has("brutamonte") else "cavaleiro", false, 300.0)
		e.lento_tempo = lento
		var antes: float = e.vida
		x.ferir(e, 10.0, true)
		return antes - e.vida
	confere("gelo só no lento", is_equal_approx(fere.call("gelo", 2.0), fere.call("", 2.0) * D.SELOS.gelo.dano) and is_equal_approx(fere.call("gelo", 0.0), fere.call("", 0.0)))
	var p := Campo.new(0)
	p.poe_build([], 0, "praga")
	var m = p.nascer("esqueleto", false, 300.0)
	var v = p.nascer("esqueleto", false, 330.0)
	m.acido = 0.3
	m.acido_tempo = 2.0
	p.ferir(m, 9999.0, true)
	confere("a praga passa para o vizinho", v.acido_tempo > 0.0 and v.veneno > 0.0)
	# Guardado
	Progresso.arquivo = "user://teste_build_%d.json" % OS.get_process_id()
	var g := Progresso.new()
	confere("três builds, fechadas no começo", g.builds.size() == 3 and not g.tem_build() and not g.build_nova())
	g.liberado = 3
	confere("abre no terceiro duelo e avisa", g.tem_build() and g.build_nova())
	g.viu_build()
	confere("avisa uma vez só", not g.build_nova())
	confere("arma presa não entra", not g.escolhe_arma(1) and not g.escolhe_selo("brasa") and g.build().arma == 0)
	g.liberado = 5
	confere("arma ganha entra", g.escolhe_arma(1) and g.escolhe_selo("brasa") and g.build_nova())
	confere("quinta torre não entra", not g.troca_torre("caldeirao") and g.build().torres.size() == 4)
	confere("troca de torre", g.troca_torre("sino") and g.troca_torre("caldeirao"))
	g.fecha_torres()
	g.troca_build(1)
	confere("cada build é uma", g.build().arma == 0 and g.build().selo == "caca")
	g.escolhe_heroi("arqueira")
	g.troca_build(0)
	confere("a build traz o herói dela", g.heroi == "guardiao")
	var volta := Progresso.new()
	confere("builds voltam do arquivo", volta.builds == g.builds and volta.qual_build == 0)
	g.troca_torre("balista")
	g.fecha_torres()
	confere("faltando uma, completa", g.build().torres.size() == 4)
	var f := FileAccess.open(Progresso.arquivo, FileAccess.WRITE)
	f.store_string(JSON.stringify({"liberado": 2, "builds": [{"heroi": "mago", "torres": ["x", 3], "arma": 7, "selo": "nada"}, 5, {"arma": 2}], "qual_build": 9, "coroas": [1, 2]}))
	f.close()
	g = Progresso.new()
	confere("build estranha não quebra", g.builds.all(func(b): return b.heroi == "guardiao" and b.torres.size() == 4 and b.arma == 0 and b.selo == "caca") and g.qual_build == 2)
	DirAccess.remove_absolute(Progresso.arquivo)


func _furias() -> void:
	confere("dez fúrias diferentes", D.FURIAS.size() == 10 and D.FURIAS.all(func(f): return D.PODERES.all(func(p): return p.id != f.id)))
	for n in range(1, 11):
		var r := D.rival_do_duelo(n, 12.0)
		confere("fúria a partir do rei %d" % D.REI.de, r.furia == (n >= D.REI.de))
		r.furia = true
		var d := Duelo.new(r.mapa)
		d.poe_rival(1, r, 5)
		var c = d.campos[0]
		confere("só o seu campo tem fúria", c.com_furia and not d.campos[1].com_furia)
		for i in c.torres.size():
			c.ouro = 999
			c.construir(i, "arqueiros")
		c.torres.map(func(x): x.apagada = 0.0)
		var id: String = D.FURIAS[n - 1].id
		confere("dono de " + id, D.dono_do_poder(id) == r.chefe and D.dono_do_poder(r.poder) == r.chefe)
		var e = c.nascer(r.chefe, false, c.total * 0.4)
		var comum: float = D.INIMIGOS[r.chefe].vida * r.dureza
		confere("rei com mais vida", is_equal_approx(e.vida_max, comum * D.REI.vida))
		for k in 4:
			c.nascer("inchado", false, c.total * 0.4 - 20.0 - k * 20.0)
		e.relogio = 99.0
		var viu := []
		var antes := {"ouro": 0}
		c.torres.fill(null)
		c.construir(0, "sino")
		c.ouro = 500
		e.vida = e.vida_max * 0.45
		for k in int(40.0 / D.PASSO):
			c.anda(D.PASSO)
			for ev in c.eventos:
				if ev.e == "poder":
					viu.append(ev.id)
				if ev.e == "furioso":
					viu.append("furioso")
			c.eventos.clear()
			e.vida = maxf(e.vida, e.vida_max * 0.3)
			e.prog = minf(e.prog, c.total * 0.6)
			c.chama = 20
		confere("%s: enfurece uma vez e solta %s (%s)" % [r.chefe, id, viu], viu.count("furioso") == 1 and viu.size() >= 3 and viu[1] == id and viu.has(r.poder))
	# Cada efeito
	var c := Campo.new(0)
	c.com_furia = true
	var e = c.nascer("bispo", false, 200.0)
	e.vida = e.vida_max * 0.4
	c._sofre_poder("milagre", null, e)
	confere("milagre cura", is_equal_approx(e.vida, e.vida_max * 0.54))
	c.feitico["escudo"] = 1.0
	var v: float = e.vida
	c.ferir(e, 100.0, true)
	confere("escudo segura três quartos", is_equal_approx(v - e.vida, 25.0))
	c.feitico.clear()
	var x = c.nascer("esqueleto", false, 100.0)
	c._sofre_poder("ressaca", null, e)
	confere("ressaca empurra", is_equal_approx(x.prog, 175.0) and e.prog == 200.0)
	v = x.vida_max
	c._sofre_poder("casulo", null, e)
	confere("casulo endurece", is_equal_approx(x.vida_max, v * 1.4))
	c.feitico["sumico"] = 1.0
	c.anda(D.PASSO)
	confere("sumiço esconde os monstros, não o rei", x.sumido and not e.sumido)
	c.feitico.clear()
	c.anda(D.PASSO)
	confere("e eles voltam", not x.sumido)
	c.feitico["avareza"] = 5.0
	var o: int = c.ouro
	c.ferir(x, 9999.0, true)
	confere("avareza não paga", c.ouro == o and x.morto)
	c.feitico.clear()
	c.ouro = 999
	c.construir(0, "arqueiros")
	c.construir(1, "arqueiros")
	c.construir(2, "arqueiros")
	e.pos = c.lugares[1]
	c._sofre_poder("execucao", null, e)
	confere("execução cala as duas mais perto", c.torres[1].apagada > 0.0 and range(3).filter(func(i): return c.torres[i].apagada > 0.0).size() <= 2)
	confere("no online o rei não enfurece", not D.rival_do_duelo(3).furia)


## A vida no Sem Fim sobe sempre, mas sem pulo: já houve uma parede na onda 22.
func _semfim() -> void:
	_crescente()
	_torre()
	_desafio()


func _guerra() -> void:
	# Grava uma guerra e joga contra ela
	var g := Guerra.new()
	g.rivais[0] = Rival.new(g, 0, D.RIVAIS.dificil, 3)
	g.poe_rival(1, D.rival_do_duelo(4), 9)
	while g.vencedor == -1:
		g.anda()
	var texto := Gravacao.escreve(g.ordens, 0)
	confere("cabe no servidor (%d letras)" % texto.length(), texto.length() < 16000)
	var lista := Gravacao.le(texto, D.MAPA_GUERRA, true)
	confere("lê todas as ordens", lista.size() == g.ordens.filter(func(q): return q.lado == 0).size())
	confere("gravação de guerra não entra em duelo", Gravacao.le(texto, D.MAPA_GUERRA).is_empty() and Gravacao.le("[]", 0, true).is_empty())
	var meu: Dictionary = g.ordens.filter(func(q): return q.lado == 0 and q.ordem.o in ["mover", "muralha"])[0]
	var dele: Dictionary = lista.filter(func(q): return q.ordem.o in ["mover", "muralha"])[0]
	confere("o chão vai espelhado", absf(meu.ordem.p.x + dele.ordem.p.x - 1000.0) <= 1.0 and absf(meu.ordem.p.y - dele.ordem.p.y) <= 1.0)
	var m := D.campo(D.MAPA_GUERRA, 0)
	var n := D.campo(D.MAPA_GUERRA, 1)
	confere("os lugares são espelhados na mesma ordem", range(7).all(func(i): return m.lugares[i].x + n.lugares[i].x == 1000.0 and m.lugares[i].y == n.lugares[i].y))
	var h := Guerra.new()
	h.rivais[0] = Rival.new(h, 0, D.RIVAIS.normal, 4)
	h.poe_gravacao(1, lista, g.passo, {"forte": 2})
	h.campos[1].poe_heroi("mago")
	var torres := 0
	var mandou := 0
	while h.vencedor == -1:
		h.anda()
		torres = maxi(torres, h.campos[1].torres.filter(func(q): return q != null).size())
		h.campos[0].eventos.map(func(ev): mandou += int(ev.e == "invasao"))
		mandou += h.campos[0].eventos.filter(func(ev): return ev.e == "invasao").size()
		for c in h.campos:
			c.eventos.clear()
	confere("a gravação constrói (%d) e ataca (%d)" % [torres, mandou], torres >= 3 and mandou > 0)
	confere("o herói gravado luta", h.campos[1].heroi_tipo == "mago" and h.campos[1].chama <= 22)


func _guardado() -> void:
	Progresso.arquivo = "user://teste_novas_%d.json" % OS.get_process_id()
	var p := Progresso.new()
	confere("começa no nível 1", p.treino_de("mago")[0] == 1 and p.evolucao() == 0.0)
	p.liberado = 4
	confere("sem nível, sem dom", not p.escolhe_dom("guardiao", 0, 1))
	var r := p.treina("guardiao", 380)
	confere("sobe e aprende dom", r.subiu == 3 and r.dom and p.falta_dom("guardiao"))
	confere("escolhe o dom", p.escolhe_dom("guardiao", 0, 1) and not p.falta_dom("guardiao"))
	p = Progresso.new()
	confere("tudo volta do arquivo", p.treino_de("guardiao")[0] == 3 and p.treino.guardiao.dons == [-1, 1, -1] or p.treino.guardiao.dons == [1, -1, -1])
	var f := FileAccess.open(Progresso.arquivo, FileAccess.WRITE)
	f.store_string(JSON.stringify({"liberado": 2, "treino": {"mago": {"xp": -5, "dons": [7, "a", 1]}, "x": 3}, "coroas": [0, 99, "b", 2, 2]}))
	f.close()
	p = Progresso.new()
	confere("arquivo estranho não quebra", p.treino.mago == {"xp": 0, "dons": [-1, -1, 1]})
	DirAccess.remove_absolute(Progresso.arquivo)


## A dificuldade só sobe: de onda em onda em todos os modos.
func _crescente() -> void:
	for n in range(1, 21):
		var r := D.rival_do_duelo(n)
		var d := Duelo.new(r.mapa)
		d.poe_rival(1, r, 1)
		d.crescente = true
		confere("duelo %d: toda onda pesa mais que a anterior" % n, range(2, 11).all(func(k): return d.peso_da_onda(k) > d.peso_da_onda(k - 1)) and range(1, 11).all(func(k): return d.aperto_da_onda(k) >= 1.0 and d.aperto_da_onda(k) < 2.2))
	for m in D.JOGAVEIS:
		var s := SemFim.new(m, 3)
		confere("Sem Fim %d: só sobe" % m, range(2, 60).all(func(k): return s.peso_da_onda(k) > s.peso_da_onda(k - 1)))
		confere("Sem Fim %d: a vida acompanha o peso" % m, range(1, 60).all(func(k): return is_equal_approx(s._peso_cru(k) * s.aperto_da_onda(k), D.peso_semfim(k))))
	var o := Duelo.new(0)
	confere("no online nada muda", o.aperto_da_onda(5) == 1.0)


func _torre() -> void:
	var d := Torre.new(0, 4)
	d.liga_reliquias(true, false, 4)
	var c = d.campos[0]
	confere("torre: escolta e rei pesam mais a cada andar", range(3, 21).all(func(k): return d.peso_da_onda(k) > d.peso_da_onda(k - 2)))
	c.dureza = 1.0
	confere("torre não tem vela", not c.preces.has(2) and d._sem_reliquias() == ["vela"])
	var viu := []
	var chama: int = c.chama
	var mesas := 0
	var voltas := 0
	while d.vencedor == -1 and voltas < 60000:
		voltas += 1
		d.anda()
		for e in c.inimigos:
			if e.tipo in D.RIVAIS_EM_CAMPO and not viu.has(e.tipo):
				viu.append(e.tipo)
			if e.prog > 60.0:
				c.ferir(e, 1e9, true)
		confere_calado(c.chama == chama)
		if not d.oferta[0].is_empty():
			mesas += 1
			confere_calado(not d.oferta[0].has("vela"))
			d.manda(0, {"o": "reliquia", "qual": 0})
	confere("torre: os dez reis, na ordem", viu == D.RIVAIS_EM_CAMPO)
	confere("torre: uma relíquia entre um rei e outro (%d)" % mesas, mesas == 9 and c.reliquias.size() == 9)
	confere("torre: vence quem derruba os dez", d.vencedor == 0 and d.passados == 10 and d.onda == 20)
	d = Torre.new(0, 4)
	while d.vencedor == -1:
		d.anda()
	confere("torre: parado perde", d.vencedor == 1 and d.passados < 5)


var _calados := 0

func confere_calado(ok: bool) -> void:
	if not ok:
		_calados += 1
		if _calados == 1:
			confere("algo que devia ser sempre verdade falhou na torre", false)


func _desafio() -> void:
	confere("o dia vira à meia-noite de Brasília", D.dia_de(3 * 3600 + 86400 * 5) == 5 and D.dia_de(3 * 3600 + 86400 * 5 - 1) == 4)
	for k in D.REGRAS_DIA.size():
		var d := Desafio.new(20000 + k)
		var e := Desafio.new(20000 + k)
		var c = d.campos[0]
		var r: Dictionary = d.regra
		c.ouro += 500
		e.campos[0].ouro += 500
		for x in [d, e]:
			x.liga_reliquias(true, false, x.dia)
			for i in 5:
				x.manda(0, {"o": "construir", "lugar": i, "tipo": D.ORDEM_TORRES[i]})
			while x.vencedor == -1 and x.tempo < 150.0:
				x.anda()
				if not x.oferta[0].is_empty():
					x.manda(0, {"o": "reliquia", "qual": 1})
		confere("desafio %s: igual para todos" % r.nome, d.onda == e.onda and c.mortes == e.campos[0].mortes and c.chama == e.campos[0].chama and c.ouro == e.campos[0].ouro and c.reliquias == e.campos[0].reliquias)
		if r.has("torres"):
			confere("desafio %s: só as torres de hoje" % r.nome, c.torres.all(func(x): return x == null or r.torres.has(x.tipo)) and c.torres.any(func(x): return x != null))
	var a := Desafio.new(20001)
	confere("monstros em dobro", a.regra.id == "dobro" and a.tropa_da_onda(1)[0][1] == 2 * D.onda_semfim(a.mapa, 1)[0][1])
	var ids := {}
	for k in 210:
		var x := D.desafio_do_dia(k)
		ids["%s %d %s" % [x.regra.id, x.mapa, x.heroi]] = true
	confere("210 dias sem repetir a combinação", ids.size() == 210)


func _campo_forja(f: Dictionary, heroi := "guardiao") -> Campo:
	var c := Campo.new(0)
	c.poe_forja(f)
	c.poe_heroi(heroi)
	c.onda = 5
	return c


## A segunda página da Forja: cada item faz o que diz, e sem ele nada muda.
func _arsenal() -> void:
	confere("dezoito itens, nove por página", D.FORJA.size() == 18 and D.FORJA_PAGINA == 9)
	confere("a lista dos novos bate com a Forja", D.FORJA.slice(9).map(func(i): return i.id) == D.NOVOS)
	var zero := _campo_forja({})
	for i in D.NOVOS:
		confere("sem nível, %s não muda nada" % i, zero.fj(i) == 0.0)
	var t := Campo.Torre.new()
	t.tipo = "arqueiros"
	confere("Olho de Águia", is_equal_approx(_campo_forja({"alcance": 10}).alcance_de(t), zero.alcance_de(t) * 1.15))
	var g := _campo_forja({"grimorio": 10})
	confere("Grimório", is_equal_approx(g.golpe_espera(), zero.golpe_espera() * 0.7) and is_equal_approx(g.muralha_espera(), zero.muralha_espera() * 0.7))
	confere("Ceifador", zero.almas == 0 and _campo_forja({"ceifador": 4}).almas == 12)
	var volta := []
	for c in [zero, _campo_forja({"folego": 10})]:
		c.heroi.vida = 0.0
		c.anda(D.PASSO)
		volta.append(c.heroi.volta)
	confere("Fôlego", is_equal_approx(volta[1], volta[0] * 0.5))
	# Dez mortes de 4 de ouro: os centavos também contam
	var ouro := []
	for c in [_campo_forja({}), _campo_forja({"saque": 5})]:
		var antes: int = c.ouro
		for k in 10:
			c.ferir(c.nascer("esqueleto", false), 99999.0, true)
		ouro.append(c.ouro - antes)
	confere("Saque (%d e %d)" % ouro, absi(ouro[1] - int(ouro[0] * 1.15)) <= 1 and ouro[1] > ouro[0])
	var dano := []
	for c in [_campo_forja({}), _campo_forja({"matareis": 10})]:
		for tipo in ["rei", "esqueleto"]:
			var e = c.nascer(tipo, false)
			e.vida = 1000.0
			c.ferir(e, 10.0, true)
			dano.append(1000.0 - e.vida)
	confere("Mata-Reis só vale em rei", is_equal_approx(dano[2], dano[0] * 1.4) and is_equal_approx(dano[3], dano[1]))
	var tiros := []
	for c in [_campo_forja({}), _campo_forja({"engrenagem": 10})]:
		c.ouro = 999
		c.construir(0, "arqueiros")
		var n := 0
		var e = c.nascer("esqueleto", false)
		e.vida_max = 1.0e9
		e.vida = e.vida_max
		c.heroi.volta = 9999.0
		for k in int(40.0 / D.PASSO):
			e.pos = c.lugares[0]
			e.antes = e.pos
			c._torres_atiram(D.PASSO)
			n += c.eventos.filter(func(ev): return ev.e == "tiro").size()
			c.eventos.clear()
		tiros.append(n)
	confere("Engrenagens (%d e %d tiros)" % tiros, tiros[1] > tiros[0] * 1.15 and tiros[1] < tiros[0] * 1.26)
	var vidas := []
	for f in [{}, {"estandarte": 10}]:
		var d := Duelo.new(0)
		d.campos[0].poe_forja(f)
		d.onda = 1
		d.campos[0].almas = 500
		confere("manda a tropa", d.manda(0, {"o": "enviar", "qual": D.CARTAS[0][0]}))
		d.campos[1].tempo += 3.0
		d.campos[1].anda(D.PASSO)
		vidas.append(d.campos[1].inimigos[0].vida_max)
	confere("Estandarte", is_equal_approx(vidas[1], vidas[0] * 1.6))
	var perto := []
	for c in [_campo_forja({}), _campo_forja({"espinheiro": 10})]:
		for prog in [c.total - 60.0, 50.0]:
			var e = c.nascer("cavaleiro", false, prog)
			c._anda_inimigos(D.PASSO)
			perto.append(e.vida_max - e.vida)
	confere("Espinheiro fere só perto do castelo", perto[0] == 0.0 and perto[1] == 0.0 and perto[2] > 0.0 and perto[3] == 0.0)
	confere("item novo pesa menos no rei, e os dois pesam", D.evolucao({"alcance": 1}, 1, false) > 0.0 and D.evolucao({"alcance": 1}, 1, false) < D.evolucao({"sino": 1}, 1, false))
	var antes_ := -1.0
	for n in 91:
		var v := {}
		for k in n:
			v[D.NOVOS[k % 9]] = v.get(D.NOVOS[k % 9], 0) + 1
		var e := D.evolucao(v, 1, false)
		confere_calado(e > antes_)
		antes_ = e
	var cheio := D.rival_do_duelo(400, 600.0)
	confere("rival com a Forja toda não passa do máximo", cheio.forja.values().max() <= D.FORJA_MAX)
	var p := Progresso.new()
	p.cinzas = 40
	confere("compra com cinzas", p.forjar("espinheiro") and p.nivel("espinheiro") == 1 and p.cinzas == 0)


## Forja Dourada: cada item no nível 10 faz o que a carta diz, e no nível 9 ainda não.
func _dourada() -> void:
	confere("todo item tem um poder dourado", D.FORJA.all(func(i): return D.LENDAS.has(i.id) and D.LENDAS[i.id].dica.length() <= 19) and D.LENDAS.size() == 18)
	for i in D.FORJA:
		confere_calado(not _campo_forja({i.id: 9}).lenda(i.id) and _campo_forja({i.id: 10}).lenda(i.id))
	# Torres: o quinto tiro é diferente dos outros; no nível 9 são todos iguais
	for tipo in D.ORDEM_TORRES:
		var tira := []
		for n in [9, 10]:
			var c := _campo_forja({tipo: n})
			c.ouro = 999
			c.construir(0, tipo)
			c.heroi.volta = 9999.0
			var todos := []
			for k in 6:
				# Um no centro, um perto e um mais longe
				var e = c.nascer("esqueleto", false)
				e.vida_max = 1.0e9
				e.vida = e.vida_max
				e.pos = c.lugares[0] + Vector2(20 + k * 14, 0)
				todos.append(e)
			var danos := []
			while danos.size() < 10:
				var antes := 0.0
				for e in todos:
					e.parado = 0.0
					e.folga = 0.0
					e.vida = e.vida_max
				c.eventos.clear()
				c._torres_atiram(D.PASSO)
				if c.eventos.any(func(ev): return ev.e == "tiro"):
					for e in todos:
						antes += e.vida_max - e.vida + (1.0e6 if e.parado > 0.0 else 0.0)
					danos.append(snappedf(antes, 1.0))
			tira.append(danos)
		var nove: Array = tira[0]
		var dez: Array = tira[1]
		confere("%s: nível 9 tem tiros iguais" % tipo, nove.all(func(x): return absf(x - nove[0]) <= 2.0))
		confere("%s: só o quinto e o décimo são dourados %s" % [tipo, dez], range(10).all(func(k): return (dez[k] > dez[0] * 1.3) == (k in [4, 9])))
	var h := _campo_forja({"heroi": 10})
	h.heroi.vida = 0.0
	h.anda(D.PASSO)
	confere("herói renasce na hora", h.heroi.volta <= 0.0 and h.heroi.vida > 0.0)
	h.heroi.vida = 0.0
	h.anda(D.PASSO)
	confere("mas só uma vez", h.heroi.volta > 0.0)
	var f := _campo_forja({"forte": 10})
	for vez in 2:
		f.chama = 1
		f.heroi.volta = 9999.0
		f.nascer("esqueleto", false, f.total - 0.1)
		for k in 30:
			f.anda(D.PASSO)
		confere("Última Chama %d" % vez, f.chama == (D.LENDAS.forte.chama if vez == 0 else 0))
	var o := _campo_forja({"cofre": 10, "engrenagem": 10})
	var antes_o := o.ouro
	o.onda = 6
	o._onda_vista = 5
	o.anda(D.PASSO)
	o.anda(D.PASSO)
	confere("ouro e fúria uma vez por onda", o.ouro == antes_o + 12 and o.furia > 4.5)
	var g := _campo_forja({"grimorio": 10})
	var esperas := []
	for k in 6:
		g.heroi.golpe = 0.0
		g.golpe()
		esperas.append(g.heroi.golpe <= 1.0)
	confere("terceira magia volta na hora", esperas == [false, false, true, false, false, true])
	var v := _campo_forja({"folego": 10})
	v.heroi.volta = 0.01
	var perto = v.nascer("esqueleto", false, v.total - 90.0)
	var longe = v.nascer("esqueleto", false, 30.0)
	v._heroi(D.PASSO)
	confere("volta congelando só quem está perto", perto.parado > 0.0 and longe.parado == 0.0)
	var s := _campo_forja({"saque": 10, "ceifador": 10})
	var almas_zero := _campo_forja({})
	var pago := []
	var almas_s: int = s.almas
	for k in 10:
		var tinha := s.ouro
		s.ferir(s.nascer("esqueleto", false), 99999.0, true)
		almas_zero.ferir(almas_zero.nascer("esqueleto", false), 99999.0, true)
		pago.append(s.ouro - tinha)
	confere("décima morte paga mais %s" % [pago], pago[9] >= pago[0] * 4 and pago.slice(0, 9).max() <= pago[0] + 1)
	confere("décima morte dá almas", s.almas - almas_s == almas_zero.almas + 3)
	var quantos := []
	for n in [9, 10]:
		var d := Duelo.new(0)
		d.campos[0].poe_forja({"estandarte": n})
		d.onda = 1
		d.campos[0].almas = 500
		d.manda(0, {"o": "enviar", "qual": D.CARTAS[0][0]})
		quantos.append(d.campos[1].fila.size())
	confere("envio leva um a mais", quantos[1] == quantos[0] + 1)
	var m := _campo_forja({"matareis": 10})
	var dano := []
	for vida in [1000.0, 400.0]:
		var r = m.nascer("rei", false)
		r.vida_max = 1000.0
		r.vida = vida
		m.ferir(r, 10.0, true)
		dano.append(vida - r.vida)
	confere("rei ferido sofre mais", is_equal_approx(dano[1], dano[0] * 1.25))
	var andou := []
	for n in [9, 10]:
		var c := _campo_forja({"espinheiro": n})
		c.heroi.volta = 9999.0
		var e = c.nascer("cavaleiro", false, c.total - 80.0)
		c._anda_inimigos(D.PASSO)
		andou.append(e.prog - c.total + 80.0)
	confere("espinhos seguram", is_equal_approx(andou[1], andou[0] * 0.75))
	confere("poder dourado também faz o rei crescer", D.evolucao({"sino": 10}, 1, false) >= D.evolucao({"sino": 9}, 1, false) + 1.0 + D.LENDA_PESO - 0.01)
