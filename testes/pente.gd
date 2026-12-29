extends "res://testes/fotos_modos.gd"
## Pente fino: todas as telas no tamanho e com o recorte de câmera de um iPhone deitado.
## Rodar: godot --path . --resolution 932x430 -s res://testes/pente.gd -- C:/pasta

func tira(nome: String) -> void:
	await process_frame
	await process_frame
	cena.t += 5.0
	cena.toque_t = 0.0
	for i in 3:
		await process_frame
	await foto("pf_" + nome)


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_pente_%d.json" % OS.get_process_id()
	Rede.endereco = "http://127.0.0.1:1"
	cena = load("res://jogo/principal.tscn").instantiate()
	cena.recorte = 0.137
	root.add_child(cena)
	await process_frame
	cena.progresso.liberado = 5
	cena.progresso.cinzas = 1234
	cena.progresso.recorde = 14
	for i in D.FORJA.size():
		cena.progresso.forja[D.FORJA[i].id] = i + 2
	cena._escolhe(5)
	await tira("01_menu")
	for par in [["02_modos", "R_MODOS"], ["03_herois", "R_HEROI"], ["04_missoes", "R_MISSOES"], ["05_forja", "R_FORJA"], ["06_online", "R_ONLINE"]]:
		await toca(cena.get(par[1]).get_center())
		await tira(par[0])
		await toca(cena.R_VOLTAR.get_center())
		confere("voltou de " + par[0], cena.estado == "menu")
	# Guerra: o menu de torre no lugar mais à esquerda e no mais baixo
	cena.progresso.heroi = "guardiao"
	cena.comeca(5, "guerra")
	for i in 90:
		cena._process(0.05)
	var c = cena.duelo.campos[0]
	c.ouro = 3000
	var l: Array = range(c.lugares.size())
	l.sort_custom(func(a, b): return c.lugares[a].y > c.lugares[b].y)
	await toca(cena._p_lugar(l[0]))
	confere("abriu o menu da torre", cena.menu_lugar == l[0])
	await tira("07_guerra_construir_baixo")
	cena.menu_lugar = l[-1]
	await tira("08_guerra_construir_cima")
	cena.menu_lugar = -1
	for k in l.size():
		cena.duelo.manda(0, {"o": "construir", "lugar": l[k], "tipo": D.ORDEM_TORRES[k % 6]})
	cena.duelo.manda(0, {"o": "melhorar", "lugar": l[0]})
	cena.menu_lugar = l[0]
	await tira("09_guerra_caminhos")
	cena.menu_lugar = l[1]
	await tira("10_guerra_melhorar")
	cena.menu_lugar = -1
	cena.duelo.rivais[0] = Pessoa.new(cena.duelo, 0, Pessoa.GENTE.bom, 11)
	joga(100.0)
	await tira("11_guerra_luta")
	await toca(cena.R_PAUSA.get_center())
	await tira("12_guerra_pausa")
	await toca(cena._r_final(0).get_center())
	cena.duelo.campos[0].chama = 0
	joga(3.0)
	await tira("13_guerra_derrota")
	# Sem Fim: preces, chefe, encerrar
	cena.progresso.heroi = "mago"
	await prepara("semfim", "mago", 5, 4)
	joga(125.0)
	cena.duelo.campos[0].almas = 90
	joga(2.0)
	await tira("14_semfim_chefe")
	await toca(cena.R_PAUSA.get_center())
	await tira("15_semfim_pausa")
	var onda: int = cena.duelo.onda
	await toca(cena._r_final(2).get_center())
	confere("encerrar o Sem Fim vai para o fim e conta", cena.estado == "fim" and cena.ganho.cinzas == D.premio_semfim(onda))
	await tira("16_semfim_fim")
	# Duelo com relíquias, campo do rival e vitória
	cena.progresso.heroi = "arqueira"
	cena.comeca(5)
	var gente = Pessoa.new(cena.duelo, 0, Pessoa.GENTE.medio, 3)
	cena.duelo.rivais[0] = gente
	while cena.duelo.onda < 2 and cena.estado == "jogo":
		if cena.duelo.falta_onda() < 0.3 and cena.duelo.onda == 1:
			cena.duelo.rivais[0] = null
		cena._process(0.1)
	for i in 10:
		cena._process(0.1)
	confere("mesa de relíquias", cena.estado == "escolha")
	await tira("17_reliquias")
	await toca(cena._r_reliquia(1).get_center())
	cena.duelo.rivais[0] = gente
	joga(40.0)
	await tira("18_duelo")
	await toca(cena.R_RIVAL.get_center())
	for i in 10:
		await process_frame
	await tira("19_campo_rival")
	cena._ve(0)
	await toca(cena.R_MURALHA)
	await tira("20_mirando")
	cena.mirando = false
	cena.duelo.campos[1].chama = 0
	joga(4.0)
	await tira("21_vitoria")
	fecha()
