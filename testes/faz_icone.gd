extends SceneTree
## Desenha o ícone do jogo (forte com a chama) e grava em arte/marca.
## Rodar: godot --path . --position 6000,6000 -s res://testes/faz_icone.gd

const A = preload("res://jogo/desenho.gd")
const D = preload("res://regras/dados.gd")


func _init() -> void:
	_roda()


func _pinta(nome: String, lado: int, fundo: bool, frente: bool, escala: float) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(lado, lado)
	v.transparent_bg = true
	v.msaa_2d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(v)
	var n := Node2D.new()
	v.add_child(n)
	var meio := Vector2(lado, lado) / 2.0
	n.draw.connect(func():
		if fundo:
			n.draw_rect(Rect2(0, 0, lado, lado), Color("15131d"))
			A.brilho(n, meio + Vector2(0, -lado * 0.08), lado * 0.62, Color(1, 0.42, 0.1, 0.75)))
	var f := Node2D.new()
	v.add_child(f)
	f.scale = Vector2.ONE * escala
	f.position = meio - (D.MAPAS[0].forte + Vector2(0, -22)) * escala
	f.draw.connect(func():
		if frente:
			A.forte(f, 1.0, 0.35))
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png("res://arte/marca/" + nome + ".png")
	v.queue_free()


func _roda() -> void:
	DirAccess.make_dir_recursive_absolute("res://arte/marca")
	await process_frame
	await _pinta("icone_512", 512, true, true, 2.9)
	await _pinta("icone_192", 192, true, true, 1.09)
	# O Android recorta as bordas: a frente fica dentro do miolo seguro
	await _pinta("android_frente", 432, false, true, 1.55)
	await _pinta("android_fundo", 432, true, false, 1.0)
	quit()
