extends SceneTree
## Treino dos heróis, Difícil e gravação da Guerra. Rodar: godot --headless --path . -s res://testes/regras_novas.gd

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
	_dificil()
	_guerra()
	_guardado()
	_semfim()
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


func _dificil() -> void:
	confere("dez fúrias diferentes", D.FURIAS.size() == 10 and D.FURIAS.all(func(f): return D.PODERES.all(func(p): return p.id != f.id)))
	for n in range(1, 11):
		var r := D.rival_do_duelo(n, true)
		var normal := D.rival_do_duelo(n)
		confere("rival %d mais forte" % n, r.ouro > normal.ouro and r.pensa < normal.pensa and r.forja.values().reduce(func(a, b): return a + b, 0) > normal.forja.values().reduce(func(a, b): return a + b, 0))
		var d := Duelo.new(r.mapa)
		d.poe_rival(1, r, 5)
		var c = d.campos[0]
		confere("só o seu campo é difícil", c.dificil and not d.campos[1].dificil)
		for i in c.torres.size():
			c.ouro = 999
			c.construir(i, "arqueiros")
		c.torres.map(func(x): x.apagada = 0.0)
		var id: String = D.FURIAS[n - 1].id
		confere("dono de " + id, D.dono_do_poder(id) == r.chefe and D.dono_do_poder(r.poder) == r.chefe)
		var e = c.nascer(r.chefe, false, c.total * 0.4)
		var comum: float = D.INIMIGOS[r.chefe].vida * D.DIFICIL.dureza[n - 1]
		confere("rei com mais vida", is_equal_approx(e.vida_max, comum * D.DIFICIL.vida))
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
	c.dificil = true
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
	confere("rival normal não enfurece", not D.rival_do_duelo(3).dificil)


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
	confere("começa no nível 1, sem coroa", p.treino_de("mago")[0] == 1 and p.coroas.is_empty() and not p.tem_dificil(1))
	p.liberado = 4
	confere("difícil abre no vencido", p.tem_dificil(3) and not p.tem_dificil(4))
	confere("sem nível, sem dom", not p.escolhe_dom("guardiao", 0, 1))
	var r := p.treina("guardiao", 380)
	confere("sobe e aprende dom", r.subiu == 3 and r.dom and p.falta_dom("guardiao"))
	confere("escolhe o dom", p.escolhe_dom("guardiao", 0, 1) and not p.falta_dom("guardiao"))
	r = p.fecha_dificil(3, 0, 10)
	confere("coroa na primeira vitória", r.coroa and r.cinzas == int(D.premio(3, 0, 10) * 1.5) + 150 and p.liberado == 4)
	confere("a segunda não dá coroa", not p.fecha_dificil(3, 0, 10).coroa and not p.fecha_dificil(2, 1, 5).coroa)
	p = Progresso.new()
	confere("tudo volta do arquivo", p.treino_de("guardiao")[0] == 3 and p.treino.guardiao.dons == [-1, 1, -1] or p.treino.guardiao.dons == [1, -1, -1] and p.coroas == [3])
	var f := FileAccess.open(Progresso.arquivo, FileAccess.WRITE)
	f.store_string(JSON.stringify({"liberado": 2, "treino": {"mago": {"xp": -5, "dons": [7, "a", 1]}, "x": 3}, "coroas": [0, 99, "b", 2, 2]}))
	f.close()
	p = Progresso.new()
	confere("arquivo estranho não quebra", p.treino.mago == {"xp": 0, "dons": [-1, -1, 1]} and p.coroas == [2])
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

