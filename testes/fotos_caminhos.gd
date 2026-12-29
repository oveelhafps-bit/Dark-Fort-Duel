extends "res://testes/fotos.gd"
## Toca na escolha do caminho e fotografa os doze em ação: seis por foto, de dois em dois mapas.
## Rodar: godot --path . --resolution 1280x720 -s res://testes/fotos_caminhos.gd -- C:/pasta


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_caminhos_%d.json" % OS.get_process_id()
	cena = load("res://jogo/principal.tscn").instantiate()
	cena.reliquias = false
	root.add_child(cena)
	cena.progresso.liberado = 10
	# A escolha pelo toque, nas seis torres
	for i in 6:
		cena.comeca(1)
		var c = cena.duelo.campos[0]
		c.ouro = 5000
		var qual: int = i % 2
		c.construir(3, D.ORDEM_TORRES[i])
		c.melhorar(3)
		await toca(cena._p_lugar(3))
		cena.aviso_t = 0.0
		for q in 12:
			await process_frame
		await foto("e%d_%s" % [i, D.ORDEM_TORRES[i]])
		await toca(cena._r_opcao(qual, 3).get_center())
		confere("escolhe " + D.CAMINHOS[D.ORDEM_TORRES[i]][qual].nome, c.torres[3].nivel == 2 and c.torres[3].caminho == qual and cena.menu_lugar == -1)
		await toca(cena._p_lugar(3))
		if i == 0:
			for q in 12:
				await process_frame
			await foto("e6_maximo")
		await toca(cena._r_opcao(1, 2).get_center())
		confere("vende depois da escolha", c.torres[3] == null)
		cena._vai_menu("menu")
	# Cada caminho na hora do tiro
	for i in 6:
		for cam in 2:
			cena.comeca(1)
			var c = cena.duelo.campos[0]
			c.ouro = 90000
			c.construir(3, D.ORDEM_TORRES[i])
			c.melhorar(3)
			c.melhorar(3, cam)
			for q in 30:
				cena._process(1.0 / 30.0)
			for k in 7:
				var e = c.nascer("corvo" if i == 0 and k % 2 == 0 else ("rei" if i == 3 and cam == 1 and k == 3 else "esqueleto"), false)
				e.vida_max = 9000.0
				e.vida = e.vida_max
				# O trecho da estrada que passa perto da torre
				var melhor := 0.0
				for m in int(c.total / 10.0):
					if c.ponto(m * 10.0).distance_to(c.lugares[3]) < c.ponto(melhor).distance_to(c.lugares[3]):
						melhor = m * 10.0
				e.prog = maxf(melhor - 110.0 + k * 32.0, 0.0)
				if e.ar:
					e.prog = c.total_ar * (0.22 + 0.03 * k)
			var pronto := false
			for q in 240:
				cena._process(1.0 / 60.0)
				if q > 20 and cena.efeitos.any(func(x): return x.tipo == D.ORDEM_TORRES[i] and x.t / x.dura > [0.45, 0.45, 0.5, 0.12, 0.12, 0.45][i]):
					pronto = true
					break
			confere("atira " + D.CAMINHOS[D.ORDEM_TORRES[i]][cam].nome, pronto)
			cena.aviso_t = 0.0
			cena.set_process(false)
			await foto("k%d_%d" % [i, cam])
			cena.set_process(true)
			cena._vai_menu("menu")
	DirAccess.remove_absolute(Progresso.arquivo)
	print("CAMINHOS: %d erros" % erros)
	quit(1 if erros > 0 else 0)
