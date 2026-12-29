extends "res://testes/fotos.gd"
## Fotografa o menu com cada um dos dez rivais, mais Forja, Online e Vitória, em tela de celular.
## Rodar: godot --path . -s res://testes/telas.gd -- C:/pasta


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_telas_%d.json" % OS.get_process_id()
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	root.size = Vector2i(1688, 780)
	cena.progresso.liberado = 10
	for i in 10:
		cena.numero = i + 1
		cena._pinta(cena._retrato(i + 1))
		cena.t += 3.0
		for q in 70:
			await process_frame
		await foto("m%02d" % (i + 1))
	cena._abre_online()
	for q in 70:
		await process_frame
	await foto("m11")
	cena.estado = "forja"
	cena._pinta("forja")
	cena.progresso.cinzas = 900
	for q in 70:
		await process_frame
	cena.t += 5.0
	await process_frame
	await foto("m12")
	cena._vai_menu("menu")
	cena.progresso.feito[cena.progresso.missoes()[0].id] = 99
	cena.estado = "missoes"
	cena._pinta("missoes")
	for q in 70:
		await process_frame
	cena.t += 5.0
	await process_frame
	await foto("m13")
	DirAccess.remove_absolute(Progresso.arquivo)
	quit()
