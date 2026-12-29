extends "res://testes/fotos_modos.gd"
## Treino dos heróis, Difícil e abas do online, no formato do iPhone.
## Rodar: godot --path . --resolution 932x430 -s res://testes/fotos_novas.gd -- C:/pasta parte   (menus, reis1, reis2)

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
	p.coroas = [3, 4]
	cena._escolhe(6)
	await tira("01_menu_preso")
	await toca(cena._r_grau(1).get_center())
	confere("difícil preso não liga", not cena.dificil)
	cena._escolhe(5)
	await toca(cena._r_grau(1).get_center())
	confere("difícil liga", cena.dificil)
	await tira("02_menu_dificil")
	await toca(cena._r_rosto(0).get_center())
	confere("trocar de rei volta ao normal", not cena.dificil and cena.numero != 5)
	p.treino.arqueira.xp = 800
	p.treino.guardiao.xp = 470
	p.treino.guardiao.dons = [0, -1, -1]
	p.escolhe_heroi("arqueira")
	await toca(cena.R_HEROI.get_center())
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
		cena.dificil = true
		cena.progresso.heroi = D.ORDEM_HEROIS[n % 3]
		cena.comeca(n)
		confere("rei %d no difícil" % n, cena.rival.dificil and cena.duelo.campos[0].dificil)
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
			if e.furioso and e.relogio < D.INIMIGOS[e.tipo].cada * 0.75 - 2.15:
				viu[0] = true
				break
		confere("fúria de %s" % e.tipo, viu[0] and e.furioso)
		for k in 3:
			await process_frame
		await foto("nv_rei_%02d_%s" % [n, id])
	cena.duelo.campos[1].chama = 0
	joga(4.0)
	await tira("fim_coroa_%d" % quais[-1])
	confere("ganhou a coroa", cena.progresso.coroas.has(quais[-1]) and cena.ganho.coroa)
	await toca(cena._r_final(0).get_center())
	confere("próximo rei no difícil", cena.numero == mini(quais[-1] + 1, 10) and cena.rival.dificil)
	fecha()
