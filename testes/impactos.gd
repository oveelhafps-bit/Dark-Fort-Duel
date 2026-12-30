extends "res://testes/fotos_modos.gd"
## Só os impactos, com o campo vazio: fumaça, poeira e lascas de cada golpe.
## Rodar: godot --path . --resolution 1688x780 -s res://testes/impactos.gd -- C:/pasta x nome mapa heroi [leveza]

func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	seed(5)
	await process_frame
	Progresso.arquivo = "user://teste_impactos_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.som.set_process(false)
	cena.set_process(false)
	cena.cena.minimo = 0
	cena.progresso.liberado = 11
	await prepara("semfim", a[4], 3, int(a[3]))
	cena.duelo.rivais.clear()
	cena.reliquias = false
	var c = cena.duelo.campos[0]
	cena.estado = "jogo"
	cena.cena.alivia(int(a[5]) if a.size() > 5 else 0)
	for i in 6:
		cena._process(1.0 / 30.0)
		await process_frame
	var l: Array = c.lugares
	var ev := [{"e": "meteoro_caiu", "p": l[0], "raio": 90.0}, {"e": "golpe", "p": l[1]}, {"e": "nevasca", "p": l[2], "raio": 110.0},
		{"e": "estourou", "p": l[3]}, {"e": "espinhos", "p": l[4], "raio": 90.0, "pontos": []}, {"e": "ossos", "p": l[5], "ar": false}, {"e": "espada", "p": l[6 % l.size()]}]
	for x in ev:
		cena.cena.ouve(x)
	for k in 5:
		for i in [2, 3, 5, 8, 12][k]:
			cena._process(1.0 / 30.0)
			await process_frame
		await foto("%s_%d" % [a[2], k])
	fecha()
