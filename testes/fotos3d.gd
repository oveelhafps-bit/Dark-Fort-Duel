extends SceneTree
## Fotografa o cenário 3D com as técnicas ligadas uma a uma.
## Rodar: godot --path . --position 6000,6000 -s res://testes/fotos3d.gd -- C:/pasta [0,6,12]


func _init() -> void:
	_roda()


func _roda() -> void:
	var args := OS.get_cmdline_user_args()
	var quais := args[1].split(",") if args.size() > 1 else PackedStringArray(["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "12"])
	await process_frame
	var c = load("res://jogo/cena3d.gd").new()
	root.add_child(c)
	for q in quais:
		c.aplica(int(q))
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join("c%02d.png" % int(q)))
	var ini := Time.get_ticks_usec()
	for i in 200:
		await process_frame
	print("quadro médio 3D: %.2f ms, desenhos: %d, triângulos: %d" % [(Time.get_ticks_usec() - ini) / 200000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
