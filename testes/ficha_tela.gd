extends "res://testes/fotos_modos.gd"
## A ficha de números debaixo do mouse, em tudo o que tem uma. Rodar: --resolution 1920x1080 -s res://testes/ficha_tela.gd -- C:/pasta x

func olha(p: Vector2, nome: String, comeco: String) -> void:
	cena.rato = p
	cena._process(0.01)
	await process_frame
	cena._process(0.5)
	cena.rato = p
	await process_frame
	await process_frame
	confere(nome + " (%s)" % cena.ficha_de, cena.ficha_de.begins_with(comeco))
	await foto("fic_" + nome)


func _x() -> void:
	cena.set_process(false)
	cena.no_celular = false
	cena.progresso.liberado = 12
	cena.progresso.cinzas = 340
	for i in D.FORJA.size():
		cena.progresso.forja[D.FORJA[i].id] = [3, 10, 0, 6][i % 4]
	cena.comeca(5)
	var c = cena.duelo.campos[0]
	c.ouro = 900
	c.leva.clear()
	for i in 6:
		c.torres[i] = cena.Ficha.faz_torre(D.ORDEM_TORRES[i], i % 3, i % 2 if i % 3 == 2 else -1)
	cena.duelo.onda = 3
	c.onda = 3
	c._onda_vista = 3
	c.almas = 60
	for id in ["flecha", "tambor", "olho"]:
		c.pega_reliquia(id)
	for tipo in ["cavaleiro", "bruxa", "corvo", "escudeiro"]:
		c.nascer(tipo, tipo == "corvo", 260.0 + 90.0 * c.inimigos.size())
	for i in 20:
		cena._process(0.05)
		await process_frame
	c.furia = 6.0
	c.feitico["cego"] = 5.0
	c.torres[1].apagada = 3.0
	for i in 6:
		await olha(cena._p_lugar(i) - Vector2(0, 50), "torre_%d" % i, "jogotorre0_%d" % i)
	c.feitico.clear()
	for e in c.inimigos:
		e.queima = 12.0
		e.queima_tempo = 2.0
		e.lento = 0.4
		e.lento_tempo = 1.5
		if not e.ar:
			e.acido = 0.7
			e.acido_tempo = 3.0
	for e in c.inimigos.duplicate():
		await olha(cena._p_px(e.pos + cena.cena.desvio.get(e.id, Vector2.ZERO), cena.Partida3D.B.CORPOS[e.tipo].alto * 0.45), "monstro_" + e.tipo, "jogomonstro")
	await olha(cena._p_px(c.heroi.pos, 0.95), "heroi", "jogoheroi0")
	await olha(cena._p_px(c.forte), "castelo", "jogocastelo0")
	await olha(cena.R_GOLPE, "magia_1", "jogomagia0")
	await olha(cena.R_MURALHA, "magia_2", "jogomagia1")
	for i in 4:
		await olha(cena._r_envio(i).get_center(), "carta_%d" % i, "jogoenvio%d" % i)
	await olha(cena._r_tem(0).get_center(), "reliquia", "jogotem0")
	# Menus da torre: construir, melhorar e escolher caminho
	c.torres[0] = null
	cena.menu_lugar = 0
	await olha(cena._r_opcao(1, 6).get_center(), "construir", "jogoopcao1")
	cena.menu_lugar = 3
	await olha(cena._r_opcao(0, 2).get_center(), "melhorar", "jogomelhora0")
	cena.menu_lugar = 4
	await olha(cena._r_opcao(0, 3).get_center(), "caminho", "jogomelhora0")
	cena.menu_lugar = -1
	cena.mirando = true
	await olha(cena._p_lugar(2) - Vector2(0, 50), "mirando", "")
	confere("mirando não abre ficha", cena.ficha_de == "")
	cena.mirando = false
	cena.duelo.oferta[0] = ["ossos", "renasce", "sede"]
	cena.estado = "escolha"
	await olha(cena._r_reliquia(1).get_center(), "escolha", "escolhaescolha1")
	cena.duelo.oferta[0] = []
	for x in [["forja", cena._r_forja(1), "forja"], ["herois", cena._r_heroi(0), "herois"], ["b_arma", cena._r_heroi(1), "b_arma"], ["b_torres", cena._r_seis(0), "b_torres"], ["b_selo", cena._r_seis(5), "b_selo"]]:
		cena.estado = x[0]
		cena._process(0.1)
		cena.t += 5.0
		await olha(x[1].get_center(), "menu_" + x[0], x[2])
	# No celular nada disso aparece
	cena.estado = "jogo"
	cena.no_celular = true
	cena.ficha_de = ""
	await olha(cena._p_lugar(2) - Vector2(0, 50), "celular", "")
	confere("no celular não abre ficha", cena.ficha_de == "")
	fecha()
