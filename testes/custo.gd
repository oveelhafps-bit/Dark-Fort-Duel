extends "res://testes/fotos_modos.gd"
## Quanto custa cada parte de um quadro (ms de processador) na hora mais cheia de cada modo.
## Rodar: godot --path . --resolution 932x430 --disable-vsync -s res://testes/custo.gd -- C:/pasta

func mede(f: Callable, n := 60) -> float:
	var ini := Time.get_ticks_usec()
	for i in n:
		f.call()
	return (Time.get_ticks_usec() - ini) / 1000.0 / n


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_custo_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.progresso.liberado = 10
	for modo in ["duelo", "guerra", "semfim"]:
		seed(5)
		await prepara(modo, "guardiao", 8, 1 if modo == "semfim" else -1)
		var c = cena.duelo.campos
		var pico := func() -> bool: return c[0].inimigos.size() + (c[1].inimigos.size() if modo == "guerra" else 0) >= (44 if modo == "guerra" else 24)
		joga(260.0, pico)
		var gente: int = c[0].inimigos.size() + c[1].inimigos.size()
		for nivel in [0, 3]:
			cena.cena.alivia(nivel)
			for i in 3:
				await process_frame
			var d := mede(func(): cena._mostra(0.0))
			var e := mede(func(): cena.cena._process(0.001))
			var h := 0.0
			var ini := Time.get_ticks_usec()
			for i in 60:
				cena.set_process(false)
				cena.hud.queue_redraw()
				cena.mundo.queue_redraw()
				await process_frame
			h = (Time.get_ticks_usec() - ini) / 60000.0
			cena.set_process(true)
			print("CUSTO %s nível %d: %d monstros | mostra %.2f | cena %.2f | quadro vazio+hud %.2f | desenhos %d" % [modo, nivel, gente, d, e, h, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		var copia = cena.duelo
		copia.campos[0].chama = 9999
		copia.campos[1].chama = 9999
		print("CUSTO %s regras: %.2f ms por passo de %.3f s" % [modo, mede(func(): copia.anda(), 60), D.PASSO])
	DirAccess.remove_absolute(Progresso.arquivo)
	quit()
