extends SceneTree
## As nove armas na mão dos três heróis, em campo. Rodar: godot --path . -s res://testes/fotos_armas.gd -- C:/pasta

const D = preload("res://regras/dados.gd")
const Progresso = preload("res://jogo/progresso.gd")


func _init() -> void:
	_roda()


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_armas_%d.json" % OS.get_process_id()
	var cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	var p = cena.progresso
	p.liberado = 11
	p.torre = 10
	cena.reliquias = false
	for h in D.ORDEM_HEROIS:
		for k in 3:
			p.escolhe_heroi(h)
			p.escolhe_arma(k)
			cena._escolhe(1)
			cena.comeca(1)
			var c = cena.duelo.campos[0]
			c.heroi.pos = c.caminho[2]
			c.heroi.antes = c.heroi.pos
			c.heroi.destino = c.heroi.pos
			for i in 20:
				cena._process(0.05)
				await process_frame
			var ponto: Vector2 = cena.cena.camera.unproject_position(cena.cena.lugar3(c.heroi.pos, 0.6)) if "camera" in cena.cena else Vector2(640, 360)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var esc := img.get_width() / root.get_visible_rect().size.x
			print("arma %s %d em %s" % [h, k, ponto * esc])
			img.save_png(OS.get_cmdline_user_args()[0].path_join("arma_%s_%d.png" % [h, k]))
	DirAccess.remove_absolute(Progresso.arquivo)
	quit()
