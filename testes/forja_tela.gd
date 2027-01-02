extends "res://testes/fotos_modos.gd"
## A Forja nas duas páginas, com toques, e o Espinheiro na luta.
## Rodar: godot --path . --resolution 1280x720 -s res://testes/forja_tela.gd -- C:/pasta x

func _x() -> void:
	cena.progresso.cinzas = 900
	for i in D.FORJA.size():
		cena.progresso.forja[D.FORJA[i].id] = [0, 3, 10, 5, 1][i % 5]
	cena._escolhe(3)
	await toca(cena.R_FORJA.get_center())
	confere("abriu a Forja", cena.estado == "forja")
	cena.t += 5.0
	for i in 10:
		await process_frame
	await foto("forja_1")
	await toca(cena._r_pagina(1).get_center())
	confere("abriu o Arsenal", cena.pagina_forja == 1)
	for i in 30:
		await process_frame
	await foto("forja_2")
	await toca(cena._r_forja(9).get_center())
	confere("toque compra o item da segunda página", cena.progresso.nivel("alcance") == 2 and cena.progresso.nivel("arqueiros") == 0)
	await toca(cena.R_VOLTAR.get_center())
	confere("voltou", cena.estado == "menu")
	cena.progresso.cinzas = 5000
	cena.progresso.forja["braseiro"] = 9
	await toca(cena.R_FORJA.get_center())
	if cena.pagina_forja != 0:
		await toca(cena._r_pagina(0).get_center())
	cena.t += 5.0
	await toca(cena._r_forja(1).get_center())
	confere("nível 10 conta o poder", cena.progresso.nivel("braseiro") == 10 and cena.conta_t > 0.0)
	for i in 40:
		await process_frame
	await foto("forja_dourou")
	await toca(cena.R_VOLTAR.get_center())
	cena.progresso.forja["espinheiro"] = 8
	for caso in [["duelo", 1], ["duelo", 3], ["guerra", 1]]:
		cena.comeca(caso[1], caso[0])
		var c = cena.duelo.campos[0]
		c.onda = 3
		for i in 20:
			cena._process(0.05)
		if caso[1] == 1:
			c.nascer("cavaleiro", true, c.total - 130.0)
		for i in 4:
			cena._process(0.05)
		cena.set_process(false)
		await foto("espinheiro_%s_%d" % caso)
		cena.set_process(true)
	# As seis torres de ouro ao lado das comuns
	for rica in [false, true]:
		for x in D.ORDEM_TORRES:
			cena.progresso.forja[x] = 10 if rica else 5
		cena.comeca(4)
		var c = cena.duelo.campos[0]
		c.leva = []
		c.ouro = 99999
		for i in 6:
			c.construir(i, D.ORDEM_TORRES[i])
			if i % 2 == 0 or i == 5:
				c.melhorar(i)
				c.melhorar(i, i % 4 / 2)
		for i in 40:
			cena._process(0.05)
		cena.set_process(false)
		await foto("torres_ouro" if rica else "torres_comuns")
		cena.set_process(true)
	print("TELA: %d erros" % erros)
	quit()
