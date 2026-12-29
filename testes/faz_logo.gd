extends SceneTree
## Grava a máscara do logotipo em arte/menu/logo.png: R = letra, G = letra afastada da borda (relevo), B = calor em volta.
## O fogo e o metal são feitos na hora por jogo/logo.gdshader.
## Rodar: godot --path . --position 6000,6000 -s res://testes/faz_logo.gd

const T := Vector2i(1200, 360)


func _init() -> void:
	_roda()


func _roda() -> void:
	await process_frame
	var v := SubViewport.new()
	v.size = T
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	fundo.size = T
	v.add_child(fundo)
	var f := FontVariation.new()
	f.base_font = load("res://fontes/GrenzeGotisch.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	var l := Label.new()
	l.text = "Dark Fort Duel"
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", 200)
	l.size = Vector2(T.x, 230)
	l.position = Vector2(0, 118)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(l)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_L8)
	var relevo := _borra(im, 5)
	var calor := _borra(im, 26)
	var fora := Image.create(T.x, T.y, false, Image.FORMAT_RGB8)
	for y in T.y:
		for x in T.x:
			fora.set_pixel(x, y, Color(im.get_pixel(x, y).r, relevo.get_pixel(x, y).r, minf(calor.get_pixel(x, y).r * 1.6, 1.0)))
	fora.save_png("res://arte/menu/logo.png")
	print("LOGO pronto ", l.get_minimum_size())
	quit()


## Três passadas de média, na horizontal e na vertical: quase um desfoque gaussiano.
func _borra(im: Image, r: int) -> Image:
	var d := im.get_data()
	var w := im.get_width()
	var h := im.get_height()
	for passada in 3:
		for eixo in 2:
			var fora := PackedByteArray()
			fora.resize(d.size())
			var n := w if eixo == 0 else h
			var passo := 1 if eixo == 0 else w
			for linha in (h if eixo == 0 else w):
				var ini := linha * w if eixo == 0 else linha
				var soma := 0
				for i in range(-r, n):
					if i + r < n:
						soma += d[ini + (i + r) * passo]
					if i - r - 1 >= 0:
						soma -= d[ini + (i - r - 1) * passo]
					if i >= 0:
						fora[ini + i * passo] = soma / (2 * r + 1)
			d = fora
	return Image.create_from_data(w, h, false, Image.FORMAT_L8, d)
