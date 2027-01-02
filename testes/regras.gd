extends SceneTree
## Confere as regras. Rodar: godot --headless --path . -s res://testes/regras.gd

const D = preload("res://regras/dados.gd")
const Campo = preload("res://regras/campo.gd")
const Duelo = preload("res://regras/duelo.gd")
const Gravacao = preload("res://regras/gravacao.gd")

var certos := 0
var erros := 0


func confere(nome: String, ok: bool) -> void:
	if ok:
		certos += 1
	else:
		erros += 1
		print("ERRO: ", nome)


## Torres, monstros, chefe e golpes dos rivais que entraram na versão 2.
func _novidades() -> void:
	# O raio salta de um em um, só até o limite, e cada salto perde força
	var c := Campo.new()
	c.ouro = 999
	c.heroi.volta = 999.0
	c.construir(0, "obelisco")
	var base := 0.0
	for k in 200:
		if c.ponto(k * 10.0).distance_to(c.lugares[0]) < 120.0:
			base = k * 10.0
			break
	for k in 5:
		c.nascer("esqueleto", false, base + k * 5.0)
	c._torres_atiram(D.PASSO)
	var danos := c.inimigos.map(func(x): return snappedf(x.vida_max - x.vida, 0.01)).filter(func(v): return v > 0.0)
	danos.sort()
	confere("raio salta três vezes", danos == [snappedf(17 * 0.64, 0.01), snappedf(17 * 0.8, 0.01), 17.0])

	# Ácido tira armadura
	c = Campo.new()
	var e := c.nascer("cavaleiro", false)
	e.acido = 0.5
	e.acido_tempo = 1.0
	c.ferir(e, 10.0, false)
	confere("ácido derrete armadura", is_equal_approx(e.vida, 130.0 - 10.0 * (1.0 - 0.55 * 0.5) * (1.0 + D.ACIDO_DANO * 0.5)))

	# Inchado fere o Guardião ao estourar; longe, não
	for longe in [false, true]:
		c = Campo.new()
		e = c.nascer("inchado", false, 300.0)
		c.heroi.pos = e.pos + Vector2(200.0 if longe else 40.0, 0)
		c.ferir(e, 9999.0, true)
		confere("estouro do inchado", c.heroi.vida == D.HEROI.vida - (0.0 if longe else D.ESTOURO_DANO) and c.corpos.is_empty())

	# Fantasma some, ninguém acerta, depois volta; o Guardião não segura
	c = Campo.new()
	e = c.nascer("fantasma", false, 500.0)
	c.heroi.pos = e.pos
	c.heroi.destino = e.pos
	c.anda(D.PASSO)
	confere("guardião não segura fantasma", not e.preso)
	c.heroi.volta = 999.0
	var viu := 0
	var sumiu := 0
	for i in int((D.FANTASMA_VISTO + D.FANTASMA_SUMIDO) * 30):
		c.anda(D.PASSO)
		viu += int(not e.sumido)
		sumiu += int(e.sumido)
		if e.sumido:
			var v := e.vida
			c.ferir(e, 5.0, true)
			if e.vida != v or c._alvo(e.pos, 50.0, true) != null:
				confere("fantasma sumido não apanha", false)
	confere("fantasma some e volta", viu > 60 and sumiu > 40)

	# Bruxa cura os outros, não a si mesma
	c = Campo.new()
	c.heroi.volta = 999.0
	var bruxa := c.nascer("bruxa", false, 100.0)
	e = c.nascer("cavaleiro", false, 120.0)
	bruxa.vida = 50.0
	e.vida = 50.0
	bruxa.relogio = 0.0
	c.anda(D.PASSO)
	confere("bruxa cura", is_equal_approx(e.vida, 50.0 + 130.0 * D.BRUXA_CURA) and bruxa.vida == 50.0)

	# Dragão voa e apaga só duas torres
	c = Campo.new()
	c.ouro = 9999
	c.heroi.volta = 999.0
	for l in c.lugares.size():
		c.construir(l, "sino")
	e = c.nascer("dragao", false, c.total_ar * 0.6)
	e.relogio = 0.0
	c.anda(D.PASSO)
	c.anda(D.PASSO)
	confere("dragão apaga duas torres", c.torres.filter(func(x): return x.apagada > 3.0).size() == 2)
	confere("cada mapa tem ondas, chefe e quatro cartas", D.ONDAS.size() == D.TODOS.size() and D.CARTAS.size() == D.TODOS.size() \
		and range(D.TODOS.size()).all(func(q): return D.ONDAS[q].size() == (D.GUERRA.ondas if q == D.MAPA_GUERRA else D.TOTAL_ONDAS) and D.chefe(q) != "" and D.CARTAS[q].size() == 4))

	# Golpes dos rivais: avisa, espera e cai no campo do outro
	confere("dez rivais, dez golpes", D.PODERES.size() == D.NOMES_RIVAIS.size())
	for q in D.PODERES:
		var d := Duelo.new()
		confere("sem dono, sem golpe", not d.manda(1, {"o": "poder"}))
		d.campos[1].poder = q.id
		confere("golpe espera a hora", not d.manda(1, {"o": "poder"}))
		d.campos[1].poder_espera = 0.0
		var a := d.campos[0]
		a.ouro = 180
		a.construir(0, "sino")
		var m := a.nascer("cavaleiro", false, 100.0)
		m.vida = 50.0
		confere(q.nome + " sai uma vez", d.manda(1, {"o": "poder"}) and not d.manda(1, {"o": "poder"}))
		for i in 45:
			d.anda()
		confere(q.nome + " avisa antes", a.feitico.is_empty() and a.torres[0].apagada <= 0.0 and a.heroi.vida == D.HEROI.vida and a.ouro == 90)
		for i in 20:
			d.anda()
		var fez: bool = {"guarda": a.inimigos.size() + a.fila.size() == 5, "caes": a.inimigos.size() + a.fila.size() == 7, "imposto": a.ouro == 63 and d.campos[1].ouro == D.OURO + 27,
			"choro": m.vida > 90.0, "machado": a.heroi.vida < D.HEROI.vida * 0.5, "gelo": a.torres[0].apagada > 5.0}.get(q.id, a.feitico.has(q.id))
		confere(q.nome + " acerta", fez and d.campos[1].feitico.is_empty())
		if q.id == "teia":
			confere("teia prende", not a.mover(Vector2(300, 300)))
		for i in 30 * 9:
			d.anda()
		confere(q.nome + " passa", a.feitico.is_empty())


## O rival entra em pessoa na última onda, com o poder que o menu anuncia.
func _rivais_em_campo() -> void:
	for n in range(1, 11):
		var r := D.rival_do_duelo(n)
		var i: Dictionary = D.INIMIGOS[r.chefe]
		confere("chefe do duelo %d é %s com o poder dele" % [n, r.nome], i.nome == r.nome and i.poder == r.poder and D.CHEFES.has(r.chefe))
		var d := Duelo.new(r.mapa)
		d.poe_rival(1, r, 5)
		d.rivais[1] = null
		confere("ondas do duelo %d" % n, d.ondas.size() == D.TOTAL_ONDAS and d.ondas.all(func(o): return not o.is_empty()) and d.ondas[9].any(func(g): return D.CHEFES.has(g[0])))
		d.onda = 9
		d.passo = int((D.PRIMEIRA_ONDA + 9 * D.ENTRE_ONDAS) / D.PASSO)
		for c in d.campos:
			c.chama = 9999
			c.heroi.volta = 9999.0
			c.tempo = d.passo * D.PASSO
		var viu := {}
		for q in 30 * 14:
			d.anda()
			for l in 2:
				for ev in d.campos[l].eventos:
					viu["%d_%s_%s" % [l, ev.e, ev.get("id", "")]] = true
				d.campos[l].eventos.clear()
		confere("%s em campo e usando %s" % [r.nome, r.poder], d.campos[0].inimigos.filter(func(e): return e.tipo == r.chefe).size() == i.get("quantos", 1) and viu.has("0_poder_" + r.poder))
		confere("no campo de %s não vem ele mesmo" % r.nome, not d.campos[1].inimigos.any(func(e): return e.tipo == r.chefe) and d.campos[1].inimigos.any(func(e): return D.CHEFES.has(e.tipo)))
		confere("em campo, não manda o golpe do castelo", not d.manda(1, {"o": "poder"}))
	# Derrubar a tempo cancela o golpe
	var c := Campo.new()
	c.heroi.volta = 9999.0
	var e = c.nascer("rainha", false, 100.0)
	e.relogio = 0.0
	c.anda(D.PASSO)
	confere("o golpe é anunciado", c.poder_vem.size() == 1)
	c.ferir(e, 99999.0, true)
	c.eventos.clear()
	for q in 90:
		c.anda(D.PASSO)
	confere("derrubar o rival cancela o golpe", not c.eventos.any(func(x): return x.e == "poder"))


## Cada caminho faz o que a carta promete.
func _caminhos() -> void:
	var monta := func(tipo: String, qual: int) -> Campo:
		var c := Campo.new()
		c.heroi.volta = 9999.0
		c.ouro = 9999
		c.construir(0, tipo)
		c.melhorar(0)
		c.melhorar(0, qual)
		c.ouro = 0
		return c
	# Um monstro parado perto da torre; devolve quem apanhou depois de "s" segundos
	var poe := func(c: Campo, tipo: String, desloca: Vector2) -> Object:
		var e = c.nascer(tipo, false)
		e.vida = 99999.0
		e.vida_max = 99999.0
		e.pos = c.lugares[0] + desloca
		return e
	var atira := func(c: Campo) -> void:
		c.torres[0].espera = 0.0
		c._torres_atiram(D.PASSO)
	confere("dois caminhos por torre, todos com nome e dica", D.ORDEM_TORRES.all(func(x): return D.CAMINHOS[x].size() == 2 and D.CAMINHOS[x].all(func(y): return y.nome != "" and y.dica != "")))
	var c: Campo = Campo.new()
	c.ouro = 9999
	c.construir(0, "sino")
	confere("caminho que não existe é recusado", not c.melhorar(0, 2) and not c.melhorar(0, -1) and c.torres[0].nivel == 0)
	confere("só escolhe na última", c.melhorar(0, 1) and c.torres[0].caminho == -1 and c.melhorar(0, 1) and c.torres[0].caminho == 1)
	c = monta.call("arqueiros", 0)
	var l := [poe.call(c, "cao", Vector2(20, 0)), poe.call(c, "cao", Vector2(40, 0)), poe.call(c, "corvo", Vector2(60, 0)), poe.call(c, "cao", Vector2(80, 0))]
	atira.call(c)
	confere("Chuva acerta três", l.filter(func(e): return e.vida < e.vida_max).size() == 3)
	c = monta.call("arqueiros", 1)
	var ave = poe.call(c, "corvo", Vector2(250, 0))
	atira.call(c)
	confere("Águia alcança longe e dobra em voador", is_equal_approx(ave.vida_max - ave.vida, 120.0))
	c = monta.call("braseiro", 0)
	var x = poe.call(c, "cao", Vector2(20, 0))
	var y = poe.call(c, "cao", Vector2(105, 0))
	x.prog = 50.0
	atira.call(c)
	confere("Inferno queima longe", y.vida < y.vida_max)
	c = monta.call("braseiro", 1)
	x = poe.call(c, "cao", Vector2(20, 0))
	atira.call(c)
	confere("Brasas deixam o chão em chamas", c.brasas.size() == 1)
	x.pos = c.brasas[0].p
	x.queima_tempo = 0.0
	var v: float = x.vida
	c._anda_inimigos(D.PASSO)
	confere("o chão em chamas fere", x.vida < v)
	c.vender(0)
	confere("vender apaga o chão", c.brasas.is_empty())
	c = monta.call("sino", 1)
	x = poe.call(c, "cao", Vector2(20, 0))
	atira.call(c)
	v = x.prog
	c._anda_inimigos(D.PASSO)
	confere("Silêncio paralisa", x.parado > 0.0 and x.prog == v)
	x.parado = 0.0
	atira.call(c)
	confere("Silêncio não prende sem parar", x.parado == 0.0)
	c = monta.call("balista", 0)
	l = [poe.call(c, "cao", Vector2(60, 0)), poe.call(c, "cao", Vector2(120, 5)), poe.call(c, "cao", Vector2(200, -5)), poe.call(c, "cao", Vector2(100, 80))]
	atira.call(c)
	confere("Lança atravessa a fila", l.map(func(e): return e.vida < e.vida_max) == [true, true, true, false])
	c = monta.call("balista", 1)
	x = poe.call(c, "rei", Vector2(60, 0))
	atira.call(c)
	confere("Matadora dobra em chefe", is_equal_approx(x.vida_max - x.vida, 380.0))
	c = monta.call("obelisco", 0)
	l = range(11).map(func(i): return poe.call(c, "cao", Vector2(i * 20, 0)))
	atira.call(c)
	confere("Tempestade salta em nove", l.filter(func(e): return e.vida < e.vida_max).size() == 9)
	c = monta.call("obelisco", 1)
	l = [poe.call(c, "cao", Vector2(10, 0)), poe.call(c, "cao", Vector2(30, 0))]
	atira.call(c)
	confere("Fulminante acerta um só", l.filter(func(e): return e.vida < e.vida_max).size() == 1)
	c = monta.call("caldeirao", 0)
	x = poe.call(c, "cavaleiro", Vector2(20, 0))
	atira.call(c)
	v = x.vida
	c._anda_inimigos(1.0)
	confere("Praga corrói com o tempo", v - x.vida > 14.0)
	c = monta.call("caldeirao", 1)
	x = poe.call(c, "cavaleiro", Vector2(20, 0))
	atira.call(c)
	x.vida = 1.0
	c.ferir(x, 50.0, true)
	confere("Ouro Podre paga mais (%d)" % c.ouro, c.ouro == roundi(D.INIMIGOS.cavaleiro.ouro * 1.5))
	# A escolha vai e volta na gravação
	var lista: Array = Gravacao.le(Gravacao.escreve([{"passo": 5, "lado": 0, "ordem": {"o": "melhorar", "lugar": 2, "caminho": 1}}], 0), 0)
	confere("gravação guarda o caminho", lista.size() == 1 and lista[0].ordem.caminho == 1)
	confere("gravação recusa caminho falso", Gravacao.le("[[5,1,2,7]]", 0).is_empty() and Gravacao.le("[[5,1,2]]", 0).is_empty())


func _missoes() -> void:
	const P = preload("res://jogo/progresso.gd")
	const X = preload("res://regras/missoes.gd")
	P.arquivo = "user://teste_missoes_%d.json" % OS.get_process_id()
	var vistas := {}
	for i in 60:
		var dia := Time.get_date_string_from_unix_time(1798000000 + i * 86400)
		var tres := X.do_dia(dia)
		if tres.size() != 3 or tres != X.do_dia(dia):
			confere("três missões no dia " + dia, false)
		vistas[str(tres.map(func(m): return m.id))] = true
	confere("missões variam (%d combinações em 60 dias)" % vistas.size(), vistas.size() >= 10)
	# Uma partida inteira soma o que o jogador fez, e não o que o rival fez
	var d := Duelo.new()
	d.poe_rival(0, "normal", 5)
	d.poe_rival(1, "facil", 6)
	while d.vencedor == -1:
		d.anda()
	var s := X.soma(d)
	var fez := d.ordens.filter(func(x): return x.lado == 0 and x.ordem.o == "construir").size()
	confere("missões contam só o jogador", s.construir == fez and s.jogar == 1 and s.matar == d.campos[0].mortes and s.vencer == int(d.vencedor == 0))
	confere("toda missão é contada", X.GRUPOS.all(func(g): return g.all(func(m): return s.has(m.id))))
	var p := P.new()
	var m: Dictionary = p.missoes("2027-01-05")[0]
	confere("não paga antes da hora", not p.recebe(m) and p.cinzas == 0)
	# Data adiantada no arquivo: a de hoje não pode trazer de volta
	p.dia = "2099-01-01"
	m = p.missoes()[0]
	p.feito[m.id] = m.meta
	var artes := {}
	for i in 60:
		var tres := X.do_dia(Time.get_date_string_from_unix_time(1798000000 + i * 86400))
		var usadas := {}
		for q in tres:
			usadas[q.arte] = true
			artes[q.arte] = ResourceLoader.exists("res://arte/menu/carta_%s.jpg" % q.arte)
		if usadas.size() < 3:
			confere("três pinturas diferentes no dia: " + str(tres.map(func(q): return q.id)), false)
	confere("toda missão tem pintura", not artes.values().has(false))
	confere("missão paga uma vez só", p.recebe(m) and not p.recebe(m) and p.cinzas == m.cinzas)
	p = P.new()
	confere("missão paga fica guardada", p.dia == "2099-01-01" and p.pagas == [m.id] and not p.missao_pronta(m) and p.cinzas == m.cinzas)
	p.missoes("2099-01-02")
	confere("dia novo zera", p.feito.is_empty() and p.pagas.is_empty() and p.cinzas == m.cinzas)
	# Jogo guardado antes das missões continua abrindo
	var a := FileAccess.open(P.arquivo, FileAccess.WRITE)
	a.store_string('{"versao":1,"liberado":4,"cinzas":55,"forja":{"heroi":2},"vitorias":3,"som":true}')
	a.close()
	p = P.new()
	confere("progresso antigo abre", p.liberado == 4 and p.cinzas == 55 and p.nivel("heroi") == 2 and p.nivel("obelisco") == 0 and p.missoes().size() == 3)
	DirAccess.remove_absolute(P.arquivo)


func _init() -> void:
	# Construir, melhorar e vender
	var c := Campo.new()
	confere("constrói", c.construir(0, "arqueiros") and c.ouro == D.OURO - 70)
	confere("lugar ocupado", not c.construir(0, "sino"))
	confere("sem ouro", not c.construir(1, "balista") and c.torres[1] == null)
	c.ouro = 1000
	confere("melhora até o nível 3", c.melhorar(0) and c.melhorar(0) and not c.melhorar(0))
	var antes := c.ouro
	confere("vende por 70%", c.vender(0) and c.ouro == antes + int(240 * 0.7))
	confere("vender vazio", not c.vender(0))

	# Inimigo rápido não perde tempo nas curvas
	c = Campo.new()
	c.heroi.volta = 9999.0
	var e := c.nascer("cao", false)
	var passos := 0
	while c.chama == D.CHAMA and passos < 9999:
		c.anda(D.PASSO)
		passos += 1
	confere("tempo do caminho", absf(passos * D.PASSO - c.total / 105.0) <= 2.0 * D.PASSO)
	confere("quem chega tira a chama", c.chama == D.CHAMA - 1 and c.ouro == D.OURO)

	# Corvo: braseiro e sino não acertam; arqueiros acertam
	for par in [["braseiro", false], ["sino", false], ["arqueiros", true], ["balista", true], ["obelisco", true], ["caldeirao", false]]:
		c = Campo.new()
		c.ouro = 9999
		for l in c.lugares.size():
			c.construir(l, par[0])
		e = c.nascer("corvo", false)
		for i in 600:
			c.anda(D.PASSO)
		confere("corvo contra " + par[0], (c.mortes == 1) == par[1])

	# Balista fura armadura; o resto perde força
	c = Campo.new()
	e = c.nascer("cavaleiro", false)
	c.ferir(e, 10.0, false)
	confere("armadura", is_equal_approx(e.vida, 130.0 - 4.5))
	c.ferir(e, 10.0, true)
	confere("fura armadura", is_equal_approx(e.vida, 115.5))

	# Alvo é quem está mais adiantado, não o mais perto
	c = Campo.new()
	c.nascer("esqueleto", false, 300.0)
	var frente := c.nascer("esqueleto", false, 380.0)
	confere("mira no primeiro", c._alvo(c.ponto(300.0), 165.0, true) == frente)

	# Coveiro ergue o morto, e o erguido não paga de novo
	c = Campo.new()
	c.heroi.volta = 9999.0
	c.nascer("coveiro", false, 100.0)
	e = c.nascer("esqueleto", false, 120.0)
	c.ferir(e, 999.0, true)
	var ouro := c.ouro
	c.inimigos[0].relogio = 0.0
	c.anda(D.PASSO)
	var erguidos := c.inimigos.filter(func(x): return x.erguido)
	confere("coveiro ergue", erguidos.size() == 1)
	if erguidos.size() == 1:
		c.ferir(erguidos[0], 9999.0, true)
	confere("erguido não paga", c.ouro == ouro)

	# Rei apaga torres por um tempo
	c = Campo.new()
	c.ouro = 9999
	c.construir(0, "arqueiros")
	e = c.nascer("rei", false, 200.0)
	e.relogio = 0.0
	c.anda(D.PASSO)
	confere("rei apaga torre", c.torres[0].apagada > 3.0)

	_novidades()
	_caminhos()
	_rivais_em_campo()
	_missoes()

	# Herói segura dois e deixa o terceiro passar; cai e volta
	c = Campo.new()
	c.heroi.pos = c.ponto(600.0)
	c.heroi.destino = c.heroi.pos
	for i in 3:
		c.nascer("cavaleiro", false, 595.0)
	c.anda(D.PASSO)
	confere("herói segura 2", c.inimigos.filter(func(x): return x.preso).size() == 2)
	c.heroi.vida = 0.0
	c.anda(D.PASSO)
	confere("herói cai", c.heroi.volta > 0.0 and not c.mover(Vector2(100, 100)) and not c.golpe())
	c.inimigos.clear()
	for i in 30 * 13:
		c.anda(D.PASSO)
	confere("herói volta", c.heroi.volta <= 0.0 and c.heroi.vida == D.HEROI.vida)
	confere("golpe e espera", c.golpe() and not c.golpe())

	# Almas viram monstros no campo do rival
	var d := Duelo.new()
	d.campos[0].almas = 100
	confere("não envia antes da 1ª onda", not d.manda(0, {"o": "enviar", "qual": 0}))
	while d.onda == 0:
		d.anda()
	confere("envia", d.manda(0, {"o": "enviar", "qual": 0}) and d.campos[0].almas == 86)
	confere("espera entre envios", not d.manda(0, {"o": "enviar", "qual": 0}))
	confere("chega no rival", d.campos[1].fila.filter(func(f): return f.enviado).size() == 4)

	# Sem torre nenhuma, a chama apaga e a partida acaba
	d = Duelo.new()
	d.poe_rival(1, "normal", 3)
	while d.vencedor == -1:
		d.anda()
	confere("parado perde", d.vencedor == 1)

	# Mapas: torre longe da estrada, dos vizinhos e do forte, e tudo dentro da tela
	for q in D.TODOS.size():
		var m: Dictionary = D.TODOS[q]
		c = Campo.new(q)
		var perto := 999.0
		var vizinho := 999.0
		for a in m.lugares:
			perto = minf(perto, D.Mapas.ate_a_estrada(m, a))
			for b in m.lugares:
				if a != b:
					vizinho = minf(vizinho, a.distance_to(b))
			vizinho = minf(vizinho, a.distance_to(m.forte))
		confere("%s: lugares (estrada %.0f, vizinho %.0f)" % [m.nome, perto, vizinho], perto >= 74.0 and vizinho >= 95.0)
		confere(m.nome + ": tela", m.lugares.all(func(a): return Rect2(60, 160, 900, 530).has_point(a)))
		confere(m.nome + ": portão por baixo", m.caminho[-1] == m.forte + Vector2(0, 50) and m.caminho[-2].x == m.forte.x)
		for w in c.estradas.size():
			confere(m.nome + ": tamanho %.0f" % c.tamanho(w), c.tamanho(w) > 1650.0 and c.tamanho(w) < 2350.0)
			confere(m.nome + ": as estradas acabam no mesmo portão", c.estradas[w][-1] == m.caminho[-1])
		d = Duelo.new(q)
		d.poe_rival(0, "normal", 5)
		d.poe_rival(1, "normal", 6)
		while d.vencedor == -1:
			d.anda()
		confere(m.nome + ": partida inteira", d.onda >= 5)

	_reliquias()

	# Refazer as ordens gravadas dá a mesma partida
	d = Duelo.new(1)
	d.poe_rival(0, "normal", 11)
	d.poe_rival(1, "normal", 12)
	while d.vencedor == -1:
		d.anda()
	var r := Duelo.new(1)
	var i := 0
	while r.vencedor == -1 and r.passo < 99999:
		while i < d.ordens.size() and d.ordens[i].passo == r.passo:
			r.manda(d.ordens[i].lado, d.ordens[i].ordem)
			i += 1
		r.anda()
	confere("gravação repete a partida", r.vencedor == d.vencedor and r.passo == d.passo \
		and r.campos[0].chama == d.campos[0].chama and r.campos[1].chama == d.campos[1].chama \
		and r.campos[0].ouro == d.campos[0].ouro and r.campos[1].almas == d.campos[1].almas)

	# Partida gravada como rival: passa por texto e joga quase igual contra o mesmo adversário
	const G = preload("res://regras/gravacao.gd")
	var ganhou := 0
	for k in D.MAPAS.size() * 4:
		var q := k % D.MAPAS.size()
		var o := Duelo.new(q)
		o.poe_rival(0, "normal", 21 + k)
		o.poe_rival(1, "normal", 61 + k)
		while o.vencedor == -1:
			o.anda()
		var texto := G.escreve(o.ordens, 0)
		var lista := G.le(texto, q)
		confere("gravação %d lê tudo (%d ordens, %d letras)" % [q, lista.size(), texto.length()],
			lista.size() == o.ordens.filter(func(x): return x.lado == 0).size() and texto.length() < 8000)
		var g := Duelo.new(q)
		g.poe_gravacao(1, lista, o.passo, {})
		g.poe_rival(0, "facil", 101 + k)
		while g.vencedor == -1:
			g.anda()
		var fez := g.ordens.filter(func(x): return x.lado == 1 and x.ordem.o == "construir").size()
		confere("gravação %d constrói (%d obras)" % [k, fez], fez >= 4)
		ganhou += int(g.vencedor == 1)
	# Ao vivo, o "normal" vence o "fácil" em 72 de cada 100
	confere("gravações vencem o fácil na maioria (%d de 16)" % ganhou, ganhou >= 9)
	# Sem ordem nenhuma o computador assume
	var s := Duelo.new()
	s.poe_gravacao(1, [], 0, {})
	while s.vencedor == -1:
		s.anda()
	confere("gravação vazia: o computador assume", s.vencedor == 1)
	for ruim in ["", "{}", "[1]", "[[0]]", "[[0,9]]", "[[0,0,99,0]]", "[[0,0,1,7]]", "[[5,4],[1,4]]", "[[0,6,-1]]", "[[0,3,\"a\",2]]", "[[0,4,1]]", "[[0,1,1.0e999]]"]:
		confere("recusa " + ruim, G.le(ruim, 0).is_empty())
	var de_fora := G.le_forja({"heroi": 999.0, "x": 5.0, "sino": "a"})
	confere("forja de fora é limitada", de_fora.size() == D.FORJA.size() - 1 and de_fora.heroi == D.FORJA_MAX and de_fora.values().filter(func(v): return v > 0).size() == 1)

	print("REGRAS: %d certos, %d erros" % [certos, erros])
	quit(1 if erros > 0 else 0)


func _campo_com(id: String) -> Campo:
	var c := Campo.new()
	c.ouro = 99999
	c.onda = 3
	if id != "":
		c.pega_reliquia(id)
	return c


## Cada relíquia faz o que a carta diz, e só ela.
func _reliquias() -> void:
	confere("doze relíquias com texto", D.RELIQUIAS.size() == 12 and D.RELIQUIAS.all(func(r): return r.nome != "" and r.dica != ""))
	var d := Duelo.new()
	d.poe_rival(1, "normal", 4)
	while d.onda < 3:
		d.anda()
	confere("sem ligar, ninguém recebe relíquia (online)", d.oferta == [[], []] and not d.manda(0, {"o": "reliquia", "qual": 0}))
	d = Duelo.new()
	d.poe_rival(1, "normal", 4)
	d.liga_reliquias(true, true, 9)
	while d.onda < 2:
		d.anda()
	var mesa: Array = d.oferta[0].duplicate()
	confere("três cartas diferentes na onda 2", mesa.size() == 3 and mesa[0] != mesa[1] and mesa[1] != mesa[2] and mesa[0] != mesa[2])
	confere("recusa carta que não existe", not d.manda(0, {"o": "reliquia", "qual": 3}) and not d.manda(0, {"o": "reliquia", "qual": -1}))
	confere("escolhe uma e a mesa some", d.manda(0, {"o": "reliquia", "qual": 1}) and d.campos[0].reliquias == [mesa[1]] and d.oferta[0].is_empty())
	confere("não escolhe duas vezes", not d.manda(0, {"o": "reliquia", "qual": 0}))
	for k in 300:
		d.anda()
	confere("na primeira vez só você escolhe", d.campos[1].reliquias.is_empty())
	while d.onda < 5 and d.vencedor == -1:
		d.anda()
	confere("não oferece a que já tem", d.oferta[0].size() == 3 and not d.oferta[0].has(mesa[1]))
	for k in 300:
		d.anda()
	confere("o rival também escolhe", d.campos[1].reliquias.size() == 1)

	var a := _campo_com("")
	confere("vela dá chama", _campo_com("vela").chama == a.chama + 4)
	var ganho := {}
	for id in ["", "moeda", "almas"]:
		var c := _campo_com(id)
		c.ouro = 0
		c.ferir(c.nascer("cavaleiro", false, 300.0), 99999.0, true)
		ganho[id] = [c.ouro, c.almas]
	confere("moeda paga mais (%d, %d)" % [ganho[""][0], ganho.moeda[0]], ganho.moeda[0] == roundi(ganho[""][0] * 1.3) and ganho.moeda[1] == ganho[""][1])
	confere("foice dobra as almas", ganho.almas[1] == ganho[""][1] * 2 and ganho.almas[0] == ganho[""][0])
	var anda := {}
	for id in ["", "geada"]:
		var c := _campo_com(id)
		var e = c.nascer("esqueleto", false)
		for k in 30:
			c.anda(D.PASSO)
		anda[id] = e.prog
	confere("geada segura os monstros", is_equal_approx(anda.geada, anda[""] * 0.85))
	var dano := {}
	for id in ["", "reis"]:
		for quem in ["rei", "esqueleto"]:
			var c := _campo_com(id)
			var e = c.nascer(quem, false, 300.0)
			c.ferir(e, 10.0, true)
			dano[id + quem] = e.vida_max - e.vida
	confere("fim dos reis só em chefe", is_equal_approx(dano.reisrei, dano.rei * 1.5) and is_equal_approx(dano.reisesqueleto, dano.esqueleto))
	var fura := {}
	for id in ["", "ossos"]:
		var c := _campo_com(id)
		var perto = c.nascer("inchado", false, 320.0)
		var longe = c.nascer("inchado", false, 600.0)
		c.ferir(c.nascer("esqueleto", false, 300.0), 999.0, true)
		fura[id] = [perto.vida_max - perto.vida, longe.vida_max - longe.vida]
	confere("ossos ferem só o vizinho", fura[""][0] == 0.0 and fura.ossos[0] > 10.0 and fura.ossos[1] == 0.0)
	var tiros := {}
	for id in ["", "tambor", "olho", "flecha"]:
		var c := _campo_com(id)
		c.construir(0, "arqueiros")
		var e = c.nascer("inchado", false)
		e.vida_max = 99999.0
		e.vida = e.vida_max
		var melhor := 0.0
		for m in int(c.total / 10.0):
			if absf(c.ponto(m * 10.0).distance_to(c.lugares[0]) - 180.0) < absf(c.ponto(melhor).distance_to(c.lugares[0]) - 180.0):
				melhor = m * 10.0
		var n := 0
		for k in 300:
			e.prog = melhor if id == "olho" else 0.0
			e.pos = c.ponto(melhor) if id == "olho" else c.lugares[0] + Vector2(60, 0)
			c._torres_atiram(D.PASSO)
		n = c.eventos.filter(func(x): return x.e == "tiro").size()
		tiros[id] = [n, e.queima_tempo]
	confere("tambor atira mais (%d, %d)" % [tiros[""][0], tiros.tambor[0]], tiros.tambor[0] > tiros[""][0] * 1.1)
	confere("olho alcança mais longe", tiros.olho[0] > 0)
	confere("flecha põe fogo", tiros.flecha[1] > 0.0 and tiros[""][1] == 0.0)
	var b := _campo_com("furia")
	b.golpe()
	b.muralha(Vector2(300, 300))
	confere("fúria encurta a espera", is_equal_approx(b.heroi.golpe, D.GOLPE.espera * 0.5) and is_equal_approx(b.heroi.muralha, D.MURALHA.espera * 0.5))
	b = _campo_com("renasce")
	b.heroi.vida = 0.0
	b.anda(D.PASSO)
	confere("fênix volta em 3 segundos", b.heroi.volta == 3.0)
	b = _campo_com("sede")
	b.heroi.vida = 100.0
	b.nascer("inchado", false).pos = b.heroi.pos
	b._heroi(D.PASSO)
	confere("lâmina cura", b.heroi.vida > 108.0)
