extends "res://testes/fotos_modos.gd"
## Os doze caminhos do último nível das torres, em duas fotos (caminho 0 e caminho 1), com monstros para atirar.
## Rodar: godot --path . --resolution 1688x780 -s res://testes/torres_finais.gd -- C:/pasta x nome mapa heroi [leveza]

func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	seed(5)
	await process_frame
	Progresso.arquivo = "user://teste_finais_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.som.set_process(false)
	cena.set_process(false)
	cena.cena.minimo = 0
	cena.progresso.liberado = 11
	for cam in 2:
		await prepara("semfim", a[4], 3, int(a[3]))
		cena.duelo.rivais.clear()
		cena.reliquias = false
		var c = cena.duelo.campos[0]
		c.ouro = 99999
		var tipos := ["arqueiros", "braseiro", "sino", "balista", "caldeirao", "obelisco"]
		for i in 6:
			c.construir(i, tipos[i])
			c.torres[i].nivel = 2
			c.torres[i].caminho = cam
		var total: float = c._trechos[0].reduce(func(s, x): return s + x, 0.0)
		for i in 9:
			var e = c.nascer(["cavaleiro", "esqueleto", "coveiro"][i % 3], false, total * (0.12 + 0.08 * i))
			e.vida = 90000.0
			e.vida_max = 90000.0
		cena.estado = "jogo"
		cena.cena.alivia(int(a[5]) if a.size() > 5 else 0)
		for k in 3:
			for i in [10, 45, 20][k]:
				cena._process(1.0 / 30.0)
				await process_frame
			await foto("%s%d_%d" % [a[2], cam, k])
	fecha()
