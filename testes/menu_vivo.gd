extends "res://testes/fotos_modos.gd"
## O menu em movimento: entrada, cursor passando, troca de tela e o portão da luta, quadro a quadro.
## Rodar: godot --path . --resolution 1280x720 -s res://testes/menu_vivo.gd -- C:/pasta x

var quadro := 0

func filma(passos: int, rato = null) -> void:
	for i in passos:
		if rato != null:
			var ev := InputEventMouseMotion.new()
			ev.position = root.get_final_transform() * (rato.call(float(i) / passos) + cena.position)
			ev.global_position = ev.position
			Input.parse_input_event(ev)
			await process_frame
		cena._process(1.0 / 30.0)
		await RenderingServer.frame_post_draw
		if quadro % 2 == 0:
			var im := root.get_texture().get_image()
			im.resize(800, 450, Image.INTERPOLATE_BILINEAR)
			im.save_jpg(pasta.path_join("v_%03d.jpg" % (quadro / 2)), 0.85)
		quadro += 1


func _x() -> void:
	cena.portao_vivo = true
	cena.progresso.liberado = 9
	cena.progresso.cinzas = 340
	cena._escolhe(4)
	cena.entrou = cena.t
	cena.set_process(false)
	await filma(36)
	await filma(50, func(k): return Vector2(1100, 200).lerp(cena.R_MODOS.get_center(), k))
	await foto("vivo_menu")
	await toca(cena._r_rosto(3).get_center())
	confere("trocou de rei", cena.numero == 5)
	await filma(20)
	await foto("vivo_rei")
	await toca(cena.R_FORJA.get_center())
	confere("abriu a Forja", cena.estado == "forja")
	await filma(8)
	await filma(16)
	confere("a Forja assentou", cena.hud.position == Vector2.ZERO and cena.hud.modulate.a == 1.0)
	await toca(cena.R_VOLTAR.get_center())
	await filma(24)
	await toca(cena.R_LUTAR.get_center())
	confere("o portão começou a fechar com o menu ainda atrás", cena._portao_t >= 0.0 and cena.estado == "menu")
	await toca(cena.R_FORJA.get_center())
	confere("com o portão fechando nenhum botão responde", cena.estado == "menu")
	for i in 40:
		await filma(1)
		if cena._portao_abrindo:
			break
	confere("a luta começou atrás do portão", cena.estado == "jogo")
	await foto("vivo_portao")
	await filma(12)
	await foto("vivo_fresta")
	await filma(24)
	confere("o portão sumiu", cena._portao_t < 0.0)
	await foto("vivo_luta")
	fecha()
