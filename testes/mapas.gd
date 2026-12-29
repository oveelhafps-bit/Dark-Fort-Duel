extends SceneTree
## Fotografa um campo de batalha com torres e uma onda andando, e mede o quadro.
## Rodar: godot --path . --position 6000,6000 --disable-vsync -s res://testes/mapas.gd -- C:/pasta 2

const D = preload("res://regras/dados.gd")
const Progresso = preload("res://jogo/progresso.gd")


func _init() -> void:
	_roda()


func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[1])
	await process_frame
	seed(7)
	Progresso.arquivo = "user://teste_%d.json" % OS.get_process_id()
	var cena = load("res://jogo/principal.tscn").instantiate()
	cena.reliquias = false
	root.add_child(cena)
	await process_frame
	cena.progresso.liberado = 9
	cena._escolhe(n)
	for i in 90:
		await process_frame
	await _foto(a[0], "%d_menu" % n)
	if n == 1:
		cena.progresso.cinzas = 90
		cena.estado = "forja"
		for i in 5:
			await process_frame
		await _foto(a[0], "forja")
		cena.estado = "menu"
	var ini := Time.get_ticks_usec()
	cena.comeca(n + 1)
	print("trocar de mapa: %.0f ms" % ((Time.get_ticks_usec() - ini) / 1000.0))
	cena.comeca(n)
	for i in 20:
		await process_frame
	cena.aviso_t = 0.0
	await _foto(a[0], "%d_vazio" % n)
	var c = cena.duelo.campos[0]
	c.ouro = 5000
	var tipos: Array = D.ORDEM_TORRES
	for i in 7:
		c.construir(i, tipos[i % 4])
		for k in i % 3:
			c.melhorar(i)
	while cena.duelo.tempo < 92.0:
		cena.duelo.anda()
	c.eventos.clear()
	for i in 60:
		await process_frame
	await _foto(a[0], "%d_jogo" % n)
	ini = Time.get_ticks_usec()
	for i in 200:
		await process_frame
	print("mapa %d (%s): quadro médio %.2f ms, triângulos %d" % [n, D.TODOS[D.mapa_do_duelo(n)].nome, (Time.get_ticks_usec() - ini) / 200000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	DirAccess.remove_absolute(Progresso.arquivo)
	quit()


func _foto(pasta: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
