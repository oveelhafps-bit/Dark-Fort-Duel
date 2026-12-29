extends SceneTree
## Joga até o rival entrar em pessoa e fotografa a entrada, a caminhada e o golpe.
## Rodar: godot --path . --position 6000,6000 -s res://testes/fotos_chefes.gd -- C:/pasta 1 2 3
const D := preload("res://regras/dados.gd")

var cena
var pasta: String


func _init() -> void:
	_roda.call_deferred()


func _foto(nome: String) -> void:
	cena.set_process(false)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	cena.set_process(true)


func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	cena = load("res://jogo/principal.tscn").instantiate()
	cena.reliquias = false
	root.add_child(cena)
	await process_frame
	cena.som.set_process(false)
	for n in a.slice(1):
		cena.progresso.liberado = 10
		cena.comeca(int(n))
		var c = cena.duelo.campos[0]
		c.ouro = 9000
		for l in c.lugares.size():
			c.construir(l, D.ORDEM_TORRES[l % 6])
			c.melhorar(l)
		c.chama = 900
		cena.duelo.campos[1].chama = 900
		var viu := {}
		var chefe: String = cena.rival.chefe
		while cena.duelo.onda < 10:
			cena.duelo.anda()
			for l in 2:
				cena.duelo.campos[l].eventos.clear()
		for k in cena.duelo.campos[1].inimigos.size():
			cena.duelo.campos[1].inimigos[k].morto = true
		c.chama = 20
		cena.duelo.campos[1].chama = 20
		var prazo := 0.0
		var ultimo := ""
		while prazo < 40.0 and viu.size() < 5:
			c.chama = 20
			cena._process(0.033)
			prazo += 0.033
			var e = null
			for x in c.inimigos:
				if x.tipo == chefe:
					x.vida = maxf(x.vida, x.vida_max * 0.6)
					e = x
			if e != null and not viu.has("entra") and cena.entrada.get("t", 9.0) < 2.6:
				viu["entra"] = true
				await _foto("c%s_1entra" % n)
			elif e != null and not viu.has("golpe") and c.poder_vem.any(func(v): return v.t < 0.7):
				viu["golpe"] = true
				await _foto("c%s_2golpe" % n)
			elif viu.has("golpe") and c.poder_vem.is_empty() and not viu.has("cai"):
				viu["cai"] = true
				cena._process(0.15)
				await _foto("c%s_3cai" % n)
			if viu.size() == 4 and not viu.has("fim"):
				# A queda, em três tempos
				viu["fim"] = true
				for x in c.inimigos.duplicate():
					if x.tipo == chefe:
						c.ferir(x, 99999.0, true)
				for q in [["a", 0.25], ["b", 0.45], ["c", 0.5]]:
					for k in int(q[1] / 0.033):
						c.chama = 20
						cena._process(0.033)
					await _foto("c%s_5cai%s" % [n, q[0]])
			if e != null and e.prog > 330.0 and not viu.has("anda"):
				viu["anda"] = true
				await _foto("c%s_4anda" % n)
				# Recorte em volta do rival, no tamanho cheio da janela
				var im := Image.load_from_file(pasta.path_join("c%s_4anda.png" % n))
				var esc := im.get_width() / 1280.0
				var meio: Vector2 = cena._p_px(e.pos, 1.5) * esc
				var lado := Vector2(300, 300) * esc
				im.get_region(Rect2i(Rect2(meio - lado / 2.0, lado).intersection(Rect2(Vector2.ZERO, im.get_size())))).save_png(pasta.path_join("z%s.png" % n))
			ultimo = str(viu)
		print("certo: " if viu.size() == 5 else "ERRO: ", chefe, " ", ultimo)
	print("CHEFES prontos")
	quit()
