extends "res://testes/fotos.gd"
## Mede uma partida cheia em cada nível de qualidade: triângulos, chamadas de desenho e tempo.
## Rodar: godot --path . --disable-vsync --resolution 1280x720 -s res://testes/peso.gd -- C:/pasta

func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_peso_%d.json" % OS.get_process_id()
	cena = load("res://jogo/principal.tscn").instantiate()
	cena.reliquias = false
	root.add_child(cena)
	cena.progresso.liberado = 10
	cena.comeca(2)
	var a = cena.duelo.campos[0]
	a.ouro = 9000
	for l in 3:
		a.construir(l, D.ORDEM_TORRES[l % 6])
	# Torres fracas e chama sobrando: a estrada enche, como no pior momento de um duelo
	cena.duelo.campos[0].chama = 30
	await adianta(118)
	for q in 3:
		cena.duelo.campos[1].almas = 400
		cena.duelo.campos[1].envio_espera = 0.0
		cena.duelo.manda(1, {"o": "enviar", "qual": q})
	await adianta(9)
	for n in 4:
		cena.cena.alivia(n)
		for q in 10:
			await process_frame
		var t0 := Time.get_ticks_usec()
		for q in 60:
			await process_frame
		print("nível %d: %d mil triângulos, %d chamadas, %.2f ms, %d monstros" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), (Time.get_ticks_usec() - t0) / 60000.0, a.inimigos.size()])
		cena.duelo.campos[0].feitico.clear()
		await process_frame
		await foto("peso%d" % n)
	DirAccess.remove_absolute(Progresso.arquivo)
	quit()
