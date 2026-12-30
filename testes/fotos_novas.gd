extends "res://testes/fotos_modos.gd"
## Treino dos heróis, Build, fúria dos reis e abas do online, no formato do iPhone.
## Rodar: godot --path . --resolution 932x430 -s res://testes/fotos_novas.gd -- C:/pasta parte   (menus, reis1, reis2, tres, ponte)

func tira(nome: String) -> void:
	await process_frame
	await process_frame
	cena.t += 5.0
	cena.toque_t = 0.0
	for i in 3:
		await process_frame
	await foto("nv_" + nome)


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_fnovas_%d.json" % OS.get_process_id()
	Rede.endereco = "http://127.0.0.1:1"
	cena = load("res://jogo/principal.tscn").instantiate()
	cena.recorte = 0.137
	root.add_child(cena)
	await process_frame
	cena.progresso.liberado = 11
	call("_" + OS.get_cmdline_user_args()[1])


func _menus() -> void:
	var p = cena.progresso
	p.liberado = 6
	cena._escolhe(6)
	await tira("01_menu_preso")
	p.treino.arqueira.xp = 800
	p.treino.guardiao.xp = 470
	p.treino.guardiao.dons = [0, -1, -1]
	p.escolhe_heroi("arqueira")
	await toca(cena.R_HEROI.get_center())
	confere("abriu a build", cena.estado == "build")
	await tira("b1_build")
	await toca(cena._r_parte(1).get_center())
	await tira("b2_torres")
	await toca(cena._r_seis(2).get_center())
	await toca(cena._r_seis(4).get_center())
	confere("trocou sino por obelisco", p.build().torres.has("obelisco") and not p.build().torres.has("sino"))
	await toca(cena.R_VOLTAR.get_center())
	await toca(cena._r_parte(2).get_center())
	await tira("b3_arma")
	await toca(cena._r_heroi(1).get_center())
	confere("besta em uso", p.build().arma == 1)
	await toca(cena.R_VOLTAR.get_center())
	await toca(cena._r_parte(3).get_center())
	await toca(cena._r_seis(1).get_center())
	confere("selo da brasa em uso", p.build().selo == "brasa")
	await tira("b4_selo")
	await toca(cena.R_VOLTAR.get_center())
	await toca(cena._r_build(1).get_center())
	confere("trocou de build", p.qual_build == 1)
	await toca(cena._r_build(0).get_center())
	await tira("b5_build")
	await toca(cena._r_parte(0).get_center())
	await tira("03_herois")
	await toca(cena._r_treinar(1).get_center())
	confere("abre o treino", cena.estado == "treino" and cena.aluno == "arqueira")
	await tira("04_treino_escolher")
	await toca(cena._r_dom(0, 1).get_center())
	await toca(cena._r_dom(2, 1).get_center())
	confere("só escolhe o que aprendeu", p.treino.arqueira.dons == [1, -1, -1])
	await tira("05_treino")
	await toca(cena.R_VOLTAR.get_center())
	confere("volta aos heróis", cena.estado == "herois")
	for i in [0, 2]:
		await toca(cena._r_treinar(i).get_center())
		await tira("06_treino_%d" % i)
		await toca(cena.R_VOLTAR.get_center())
	await toca(cena.R_VOLTAR.get_center())
	cena.estado = "online"
	cena._pinta("heroi")
	cena.aba = "guerra"
	cena.rol = {"fase": "pronto", "eu": {"nome": "Lobo das Cinzas 7", "rosto": 3, "pontos": 1032, "lugar": 2}, "melhores": [{"nome": "Bruxo do Trovão 12", "rosto": 6, "pontos": 1060}, {"nome": "Lobo das Cinzas 7", "rosto": 3, "pontos": 1032, "eu": 1}], "texto": ""}
	await tira("07_online")
	fecha()


func _reis1() -> void:
	await _reis([1, 2, 3, 4, 5])


func _reis2() -> void:
	await _reis([6, 7, 8, 9, 10])


func _reis(quais: Array) -> void:
	cena.reliquias = false
	for n in quais:
		cena._escolhe(n)
		cena.progresso.heroi = D.ORDEM_HEROIS[n % 3]
		cena.comeca(n)
		cena.duelo.campos[0].com_furia = true
		cena.duelo.campos[0].leva = []
		var c = cena.duelo.campos[0]
		c.onda = 6
		c.ouro = 5000
		c.chama = 20
		for i in c.lugares.size():
			cena.duelo.manda(0, {"o": "construir", "lugar": i, "tipo": ["sino", "caldeirao", "braseiro"][i % 3]})
		for k in 7:
			c.nascer("inchado" if k % 2 else "esqueleto", false, c.total * 0.42 - 40.0 - k * 30.0)
		var e = c.nascer(cena.rival.chefe, false, c.total * 0.42)
		cena.menu_lugar = -1
		joga(1.0)
		e.vida = e.vida_max * 0.49
		var id: String = D.FURIAS[n - 1].id
		var viu := [false]
		for k in 60:
			cena._process(0.05)
			if e.furioso and e.relogio < D.INIMIGOS[e.tipo].cada * D.REI.cada - 2.15:
				viu[0] = true
				break
		confere("fúria de %s" % e.tipo, viu[0] and e.furioso)
		for k in 3:
			await process_frame
		await foto("nv_rei_%02d_%s" % [n, id])
	cena.duelo.campos[1].chama = 0
	joga(4.0)
	await tira("fim_rei_%d" % quais[-1])
	await toca(cena._r_final(0).get_center())
	confere("próximo rei", cena.numero == quais[-1] + 1)
	fecha()


## Os modos novos: cartas, Torre dos Reis, Desafio do Dia e a aba dele no online.
func _tres() -> void:
	var p = cena.progresso
	cena._escolhe(8)
	p.torre = 4
	p.recorde = 22
	await toca(cena.R_MODOS.get_center())
	await tira("20_modos")
	await toca(cena._r_modo(3).get_center())
	confere("começou a torre", cena.duelo.modo == "torre" and cena.rival.is_empty())
	cena.comeca(8, "torre")
	var c = cena.duelo.campos[0]
	c.ouro = 2500
	for i in 7:
		c.construir(i, D.ORDEM_TORRES[i % 6])
		c.melhorar(i)
	c.eventos.clear()
	joga(60.0, func(): return c.inimigos.any(func(e): return e.tipo == "escudeiro" and e.prog > 500.0))
	confere("o rei está no campo e a torre espera", cena.duelo.esperando())
	await tira("21_torre_rei")
	c.ouro = 6000
	joga(40.0, func(): return not cena.duelo.oferta[0].is_empty())
	confere("rei caído dá relíquia", cena.duelo.oferta[0].size() == 3 and cena.duelo.passados == 1)
	await tira("22_torre_reliquia")
	await toca(cena._r_reliquia(0).get_center())
	confere("pegou a relíquia", c.reliquias.size() == 1)
	cena.estado = "pausa"
	await tira("23_torre_pausa")
	cena.estado = "jogo"
	c.chama = 0
	joga(2.0)
	confere("fim da torre", cena.estado == "fim" and cena.ganho.cinzas == D.premio_torre(1))
	await tira("24_torre_fim")
	cena.comeca(8, "torre")
	cena.duelo.vencedor = 0
	cena.duelo.passados = 10
	cena._acaba()
	confere("torre vencida guarda", p.torre == 10 and Progresso.new().torre == 10)
	await tira("25_torre_vitoria")
	# Desafio com torre proibida
	cena.comeca(8, "desafio")
	confere("desafio não usa a forja", cena.duelo.modo == "desafio" and cena.duelo.campos[0].forja.is_empty())
	cena.duelo = cena.Desafio.new(20000)
	cena._troca_cena(cena.duelo.mapa)
	cena._avisa("Hoje: %s. %s" % [cena.duelo.regra.nome, cena.duelo.regra.dica], 60.0)
	cena.menu_lugar = 4
	await tira("26_desafio_menu")
	await toca(cena._r_opcao(1, 6).get_center())
	confere("torre proibida não sai", cena.duelo.campos[0].torres[4] == null)
	await toca(cena._r_opcao(0, 6).get_center())
	confere("arqueiros saem", cena.duelo.campos[0].torres[4] != null)
	cena.duelo = cena.Desafio.new(20004)
	cena._limpa()
	cena._troca_cena(cena.duelo.mapa)
	cena.cena.tamanho = 1.35
	c = cena.duelo.campos[0]
	for i in 3:
		c.construir(i, "arqueiros")
	c.eventos.clear()
	joga(46.0)
	await tira("27_desafio_gigantes")
	cena.estado = "pausa"
	await tira("28_desafio_pausa")
	cena.duelo.vencedor = 1
	cena._acaba()
	cena.pontos_fim = "Você está em 3º no ranking de hoje"
	await tira("29_desafio_fim")
	cena._vai_menu("online")
	cena.estado = "online"
	cena._pinta("heroi")
	cena.aba = "desafio"
	cena.rol = {"fase": "pronto", "eu": {"nome": "Lobo das Cinzas 7", "rosto": 3, "onda": 14, "lugar": 2}, "melhores": [{"nome": "Bruxo do Trovão 12", "rosto": 6, "onda": 19}, {"nome": "Lobo das Cinzas 7", "rosto": 3, "onda": 14, "eu": 1}], "texto": ""}
	await tira("30_online_desafio")
	fecha()


func _ponte() -> void:
	cena.reliquias = false
	cena._escolhe(8)
	await tira("31_ponte_menu")
	cena.comeca(8)
	confere("o Senhor dos Cães mora na ponte", D.TODOS[cena.duelo.mapa].nome == "Ponte Quebrada" and cena.duelo.crescente)
	cena.aviso_t = 0.0
	await tira("32_ponte_vazia")
	var c = cena.duelo.campos[0]
	c.ouro = 1500
	for i in 7:
		c.construir(i, D.ORDEM_TORRES[i % 6])
		if i % 2:
			c.melhorar(i)
	c.eventos.clear()
	joga(170.0, func(): return cena.duelo.onda >= 4 and c.inimigos.size() >= 7 and c.inimigos.any(func(e): return e.prog > 400.0))
	confere("vêm pelas duas estradas", c.inimigos.any(func(e): return e.rota == 0) and c.inimigos.any(func(e): return e.rota == 1))
	await tira("33_ponte_luta")
	fecha()

