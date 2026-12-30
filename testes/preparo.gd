extends "res://testes/fotos_modos.gd"
## A preparação dos modos: herói, build e o botão Lutar, com e sem build aberta.
## Rodar: godot --path . --resolution 844x390 -s res://testes/preparo.gd -- C:/pasta

func _tela(nome: String) -> void:
	cena.t += 5.0
	cena.toque_t = 0.0
	await process_frame
	await foto(nome)


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_preparo_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	var g = cena.progresso
	# Começo do jogo: ainda sem build, só os heróis
	await toca(cena.R_MODOS.get_center())
	await toca(cena._r_modo(2).get_center())
	confere("sem build abre os heróis", cena.estado == "herois" and cena.preparo == "semfim")
	await _tela("pr_herois")
	await toca(cena.R_VOLTAR.get_center())
	confere("voltar cai nos modos", cena.estado == "modos" and cena.preparo == "")
	await toca(cena._r_modo(2).get_center())
	await toca(cena._r_partir().get_center())
	confere("Lutar começa o Sem Fim", cena.estado == "jogo" and cena.duelo.modo == "semfim")
	cena._vai_menu("menu")
	# Com build e outros heróis
	g.liberado = 9
	cena._escolhe(9)
	for i in 4:
		var modo: String = ["duelo", "guerra", "semfim", "torre"][i]
		await toca(cena.R_MODOS.get_center())
		if i == 0:
			await _tela("pr_modos")
		await toca(cena._r_modo(i).get_center())
		confere(modo + " abre a preparação", cena.estado == "build" and cena.preparo == modo)
		await toca(cena._r_build(i % 3).get_center())
		await toca(cena._r_parte(0).get_center())
		await toca(cena._r_heroi(i % 3).get_center())
		await toca(cena.R_VOLTAR.get_center())
		confere("escolhido o herói, volta para a preparação", cena.estado == "build" and cena.preparo == modo)
		await toca(cena._r_parte(1).get_center())
		await toca(cena._r_seis(5).get_center())
		await toca(cena.R_VOLTAR.get_center())
		if i == 1 or i == 3:
			await _tela("pr_" + modo)
		var b: Dictionary = g.build().duplicate(true)
		await toca(cena._r_partir().get_center())
		var c = cena.duelo.campos[0]
		confere("%s com %s e a build escolhida" % [modo, b.heroi], cena.estado == "jogo" and cena.duelo.modo == modo and c.heroi_tipo == b.heroi and c.leva == b.torres and c.selo == b.selo)
		cena._vai_menu("menu")
	await toca(cena.R_MODOS.get_center())
	await toca(cena._r_modo(4).get_center())
	confere("o Desafio começa direto", cena.estado == "jogo" and cena.duelo.modo == "desafio")
	cena._vai_menu("menu")
	await toca(cena.R_HEROI.get_center())
	confere("pela carta do herói não tem Lutar", cena.estado == "build" and cena.preparo == "")
	await toca(Vector2(640, 673))
	confere("e tocar ali não começa nada", cena.estado == "build")
	await toca(cena.R_VOLTAR.get_center())
	confere("e volta ao menu", cena.estado == "menu")
	fecha()
