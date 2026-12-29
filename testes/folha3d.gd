extends SceneTree
## Junta as fotos das etapas numa folha só, com o nome de cada técnica.

const NOMES := {0: "0. Cara de papel", 1: "1. Ruído procedural", 2: "2. Mapa de normais", 3: "3. Mapa de rugosidade", 4: "4. Oclusão de ambiente",
	5: "5. Céu de fim de tarde", 6: "6. Sombras suaves", 7: "7. Reflexo no gelo", 8: "8. Dispersão de luz", 9: "9. Partículas", 10: "10. Luz volumétrica", 12: "12. Correção de cor"}


func _init() -> void:
	_roda()


func _roda() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0]
	await process_frame
	var f: Font = load("res://fontes/AlegreyaSans-ExtraBold.ttf")
	var v := SubViewport.new()
	v.size = Vector2i(1920, 1440)
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(v)
	var n := Node2D.new()
	v.add_child(n)
	var tx := {}
	for k in NOMES:
		tx[k] = ImageTexture.create_from_image(Image.load_from_file(pasta.path_join("c%02d.png" % k)))
	n.draw.connect(func():
		var i := 0
		for k in NOMES:
			var p := Vector2((i % 3) * 640, int(i / 3.0) * 360)
			n.draw_texture_rect(tx[k], Rect2(p, Vector2(636, 356)), false)
			n.draw_rect(Rect2(p, Vector2(330, 44)), Color(0, 0, 0, 0.65))
			n.draw_string(f, p + Vector2(12, 32), NOMES[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 28)
			i += 1)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(pasta.path_join("etapas.png"))
	quit()
