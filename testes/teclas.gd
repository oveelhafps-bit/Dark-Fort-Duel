extends "res://testes/fotos_modos.gd"
## Os números do teclado na luta. Rodar: godot --path . --resolution 1280x720 -s res://testes/teclas.gd -- C:/pasta x

func tecla(k: int) -> void:
	for aperta in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.pressed = aperta
		Input.parse_input_event(ev)
		await process_frame
	await process_frame


func _x() -> void:
	await tecla(KEY_1)
	confere("no menu o número não faz nada", cena.estado == "menu")
	cena.progresso.liberado = 6
	cena.comeca(3)
	cena.set_process(false)
	var c = cena.duelo.campos[0]
	c.leva = []
	c.ouro = 9999
	await toca(cena._p_lugar(0))
	confere("abriu o círculo", cena.menu_lugar == 0)
	cena._process(0.3)
	await foto("tec_construir")
	await tecla(KEY_9)
	confere("número sem carta não faz nada", cena.menu_lugar == 0 and c.torres[0] == null)
	await tecla(KEY_KP_2)
	confere("teclado numérico constrói a segunda torre", c.torres[0] != null and c.torres[0].tipo == D.ORDEM_TORRES[1] and cena.menu_lugar == -1)
	await toca(cena._p_lugar(0))
	await tecla(KEY_2)
	confere("vender não tem tecla", c.torres[0] != null and cena.menu_lugar == 0)
	await tecla(KEY_1)
	confere("1 melhora", c.torres[0].nivel == 1)
	await toca(cena._p_lugar(0))
	cena._process(0.05)
	await foto("tec_caminho")
	await tecla(KEY_KP_2)
	confere("2 escolhe o segundo caminho", c.torres[0].nivel == 2 and c.torres[0].caminho == 1)
	await tecla(KEY_7)
	confere("7 acelera", cena.velocidade == 2)
	cena.duelo.onda = 2
	c.almas = 500
	c.envio_espera = 0.0
	for i in 30:
		cena.hud.queue_redraw()
		await process_frame
	await foto("tec_luta")
	for i in 4:
		c.almas = 500
		c.envio_espera = 0.0
		await tecla(KEY_1 + i)
		confere("%d manda a tropa" % (i + 1), c.almas == 500 - D.ENVIOS[D.CARTAS[cena.duelo.mapa][i]].custo)
	cena._ve(0)
	await tecla(KEY_8)
	confere("8 mostra o rival", cena.vendo == 1)
	await tecla(KEY_8)
	confere("8 volta", cena.vendo == 0)
	c.heroi.golpe = 0.0
	c.heroi.muralha = 0.0
	await tecla(KEY_5)
	confere("5 usa a primeira magia", c.heroi.golpe > 0.0)
	await tecla(KEY_KP_6)
	confere("6 começa a mirar", cena.mirando and c.heroi.muralha <= 0.0)
	cena.rato = cena._p_lugar(1)
	await tecla(KEY_6)
	confere("o segundo 6 solta no cursor", not cena.mirando and c.heroi.muralha > 0.0)
	cena.duelo.oferta[0] = [D.RELIQUIAS[0].id, D.RELIQUIAS[1].id, D.RELIQUIAS[2].id]
	cena.estado = "escolha"
	cena._process(0.0)
	cena.entrou = cena.t - 5.0
	for i in 5:
		cena.hud.queue_redraw()
		await process_frame
	await foto("tec_reliquia")
	await tecla(KEY_2)
	confere("2 escolhe a relíquia do meio", cena.estado == "jogo" and c.reliquias.has(D.RELIQUIAS[1].id))
	fecha()
