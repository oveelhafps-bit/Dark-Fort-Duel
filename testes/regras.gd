extends SceneTree
## Confere as regras. Rodar: godot --headless --path . -s res://testes/regras.gd

const D = preload("res://regras/dados.gd")
const Campo = preload("res://regras/campo.gd")
const Duelo = preload("res://regras/duelo.gd")

var certos := 0
var erros := 0


func confere(nome: String, ok: bool) -> void:
	if ok:
		certos += 1
	else:
		erros += 1
		print("ERRO: ", nome)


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
	for par in [["braseiro", false], ["sino", false], ["arqueiros", true], ["balista", true]]:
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
	for q in D.MAPAS.size():
		var m: Dictionary = D.MAPAS[q]
		c = Campo.new(q)
		var perto := 999.0
		var vizinho := 999.0
		for a in m.lugares:
			for k in range(1, m.caminho.size()):
				perto = minf(perto, Geometry2D.get_closest_point_to_segment(a, m.caminho[k - 1], m.caminho[k]).distance_to(a))
			for b in m.lugares:
				if a != b:
					vizinho = minf(vizinho, a.distance_to(b))
			vizinho = minf(vizinho, a.distance_to(m.forte))
		confere("%s: lugares (estrada %.0f, vizinho %.0f)" % [m.nome, perto, vizinho], perto >= 74.0 and vizinho >= 95.0)
		confere(m.nome + ": tela", m.lugares.all(func(a): return Rect2(60, 160, 900, 530).has_point(a)))
		confere(m.nome + ": portão por baixo", m.caminho[-1] == m.forte + Vector2(0, 50) and m.caminho[-2].x == m.forte.x)
		confere(m.nome + ": tamanho %.0f" % c.total, c.total > 1650.0 and c.total < 2350.0)
		d = Duelo.new(q)
		d.poe_rival(0, "normal", 5)
		d.poe_rival(1, "normal", 6)
		while d.vencedor == -1:
			d.anda()
		confere(m.nome + ": partida inteira", d.onda >= 5)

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
	for q in D.MAPAS.size():
		var o := Duelo.new(q)
		o.poe_rival(0, "normal", 21 + q)
		o.poe_rival(1, "normal", 31 + q)
		while o.vencedor == -1:
			o.anda()
		var texto := G.escreve(o.ordens, 0)
		var lista := G.le(texto, q)
		confere("gravação %d lê tudo (%d ordens, %d letras)" % [q, lista.size(), texto.length()],
			lista.size() == o.ordens.filter(func(x): return x.lado == 0).size() and texto.length() < 8000)
		var g := Duelo.new(q)
		g.poe_gravacao(1, lista, o.passo, {})
		g.poe_rival(0, "facil", 41)
		while g.vencedor == -1:
			g.anda()
		var fez := g.ordens.filter(func(x): return x.lado == 1 and x.ordem.o == "construir").size()
		confere("gravação %d luta e vence o fácil (%d obras, chama %d x %d)" % [q, fez, g.campos[1].chama, g.campos[0].chama], fez >= 4 and g.vencedor == 1)
	# Sem ordem nenhuma o computador assume
	var s := Duelo.new()
	s.poe_gravacao(1, [], 0, {})
	while s.vencedor == -1:
		s.anda()
	confere("gravação vazia: o computador assume", s.vencedor == 1)
	for ruim in ["", "{}", "[1]", "[[0]]", "[[0,9]]", "[[0,0,99,0]]", "[[0,0,1,7]]", "[[5,4],[1,4]]", "[[0,6,-1]]", "[[0,3,\"a\",2]]", "[[0,4,1]]", "[[0,1,1.0e999]]"]:
		confere("recusa " + ruim, G.le(ruim, 0).is_empty())
	confere("forja de fora é limitada", G.le_forja({"heroi": 999.0, "x": 5.0, "sino": "a"}) == {"arqueiros": 0, "braseiro": 0, "balista": 0, "heroi": D.FORJA_MAX, "forte": 0, "cofre": 0})

	print("REGRAS: %d certos, %d erros" % [certos, erros])
	quit(1 if erros > 0 else 0)
