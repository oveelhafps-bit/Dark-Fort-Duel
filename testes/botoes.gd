extends "res://testes/fotos_modos.gd"
## Os botões de magia dos três heróis, perto: prontos, esperando, mirando e acendendo.
## Rodar: godot --path . --resolution 1280x720 -s res://testes/botoes.gd -- C:/pasta x

func _x() -> void:
	var folha := Image.create(4 * 330, 3 * 220, false, Image.FORMAT_RGB8)
	var l := 0
	for h in ["guardiao", "arqueira", "mago"]:
		await prepara("duelo", h)
		joga(45.0)
		var z = cena.duelo.campos[0].heroi
		for e in 4:
			z.volta = 0.0
			z.golpe = [0.0, 9.3, 0.0, 0.0][e]
			z.muralha = [0.0, 5.1, 0.0, 0.0][e]
			cena.mirando = e == 2
			cena.aviso_t = 0.0
			if e == 3:
				cena.estava = [false, false]
			for i in 3:
				await process_frame
			if e == 3:
				cena.acendeu = [cena.t - 0.2, cena.t - 0.3]
				await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			folha.blit_rect(im, Rect2i(950, 500, 330, 220), Vector2i(e * 330, l * 220))
			if e == 1:
				im.save_png(pasta.path_join("botoes_%s.png" % h))
		l += 1
	folha.save_png(pasta.path_join("botoes.png"))
	print("BOTOES prontos")
	quit()
