extends "res://testes/fotos.gd"
## Peso do quadro com o rei em campo e os botões de magia prontos, nas peças leves do celular.
## Rodar: godot --path . --disable-vsync --resolution 932x430 -s res://testes/peso_rei.gd -- C:/pasta

func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_peso_%d.json" % OS.get_process_id()
	cena = load("res://jogo/principal.tscn").instantiate()
	cena.reliquias = false
	root.add_child(cena)
	await process_frame
	cena.som.set_process(false)
	cena.progresso.liberado = 10
	for n in [1, 4, 9]:
		# 1: prontos; 4: esperando; 9: acendendo (o relógio fica parado no meio do clarão)
		seed(3)
		cena.comeca(n)
		cena.cena.alivia(2)
		var c = cena.duelo.campos[0]
		c.inimigos.clear()
		c.nascer(cena.rival.chefe, true, 200.0)
		for i in 60:
			cena._process(0.05)
		c.heroi.golpe = 7.0 if n == 4 else 0.0
		c.heroi.muralha = 7.0 if n == 4 else 0.0
		if "acendeu" in cena:
			cena.estava = [true, true]
			cena.acendeu = [cena.t - 0.2, cena.t - 0.2] if n == 9 else [-9.0, -9.0]
		cena.set_process(false)
		for q in 20:
			await process_frame
		var t0 := Time.get_ticks_usec()
		for q in 240:
			cena.hud.queue_redraw()
			await process_frame
		print("PESO %s: %d triângulos, %d chamadas, %.2f ms, %d em campo" % [cena.rival.chefe, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), (Time.get_ticks_usec() - t0) / 240000.0, c.inimigos.size()])
		cena.set_process(true)
	DirAccess.remove_absolute(Progresso.arquivo)
	quit()
