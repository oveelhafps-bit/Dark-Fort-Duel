extends "res://testes/fotos.gd"
## Escolhe relíquias pelo toque e fotografa a mesa, a fila e o campo com elas.
## Rodar: godot --path . --resolution 1280x720 -s res://testes/fotos_reliquias.gd -- C:/pasta


func _ate_a_mesa() -> bool:
	for k in 4000:
		if cena.estado != "jogo":
			break
		cena.duelo.campos[0].chama = 20
		cena.duelo.campos[1].chama = 20
		cena._process(0.1)
	return cena.estado == "escolha"


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_reliquias_%d.json" % OS.get_process_id()
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.som.set_process(false)
	cena.progresso.liberado = 10
	cena.comeca(5)
	var c = cena.duelo.campos[0]
	c.ouro = 9000
	for l in c.lugares.size():
		c.construir(l, D.ORDEM_TORRES[l % 6])
		c.melhorar(l)
	for vez in 3:
		confere("a mesa abre (%d)" % vez, _ate_a_mesa())
		confere("na onda certa", cena.duelo.onda == D.RELIQUIA_ONDAS[vez])
		var passo: int = cena.duelo.passo
		# As doze passam pela mesa, para ver todas as cartas
		if vez < 2:
			for q in 2:
				cena.duelo.oferta[0] = D.RELIQUIAS.slice((vez * 2 + q) * 3, (vez * 2 + q) * 3 + 3).map(func(r): return r.id)
				cena.t += 5.0
				for k in 3:
					await process_frame
				await foto("rel_%d" % (vez * 2 + q))
		cena.entrou = cena.t
		await toca(cena._r_reliquia(1).get_center())
		confere("toque apressado não escolhe", cena.estado == "escolha")
		cena.entrou = cena.t - 3.0
		await toca(Vector2(20, 400))
		confere("toque fora não escolhe", cena.estado == "escolha" and cena.duelo.passo == passo)
		var qual: String = cena.duelo.oferta[0][1]
		await toca(cena._r_reliquia(1).get_center())
		confere("escolheu " + qual, cena.estado == "jogo" and c.reliquias[-1] == qual and c.reliquias.size() == vez + 1)
		if vez == 0:
			for k in 8:
				await process_frame
			await foto("rel_pegou")
	for k in 60:
		cena._process(0.05)
	await foto("rel_jogo")
	await toca(cena._r_tem(0).get_center())
	confere("toque na relíquia explica", cena.aviso.begins_with(D.reliquia(c.reliquias[0]).nome))
	confere("o rival tem as dele", cena.duelo.campos[1].reliquias.size() == 2)
	for r in D.RELIQUIAS:
		if not c.reliquias.has(r.id):
			c.reliquias.append(r.id)
	cena.aviso_t = 0.0
	cena.entrada = {}
	await process_frame
	await foto("rel_icones")
	DirAccess.remove_absolute(Progresso.arquivo)
	print("TELA: %d erros" % erros)
	quit(1 if erros > 0 else 0)
