extends "res://testes/fotos_modos.gd"
## Uma cena fixa para comparar antes e depois: todos os monstros, um herói e as torres atirando.
## Rodar: godot --path . --resolution 1688x780 -s res://testes/vitrine.gd -- C:/pasta x nome mapa heroi

func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	seed(5)
	await process_frame
	Progresso.arquivo = "user://teste_vitrine_%d.json" % OS.get_process_id()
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
	c.ouro = 99999
	var tipos := ["arqueiros", "braseiro", "sino", "balista", "obelisco", "caldeirao"]
	for i in mini(c.lugares.size(), 9):
		c.construir(i, tipos[i % 6])
		if c.torres[i] != null:
			c.torres[i].nivel = i % 3
	var total: float = c._trechos[0].reduce(func(s, x): return s + x, 0.0)
	var lista := ["esqueleto", "cao", "cavaleiro", "corvo", "coveiro", "inchado", "fantasma", "bruxa", "esqueleto", "cavaleiro", "esqueleto", "inchado"]
	for i in lista.size():
		var e = c.nascer(lista[i], false, total * (0.10 + 0.062 * i))
		e.vida = 9000.0
		e.vida_max = 9000.0
	cena.estado = "jogo"
	cena.cena.alivia(int(a[5]) if a.size() > 5 else 0)
	for k in 5:
		for i in [14, 5, 4, 5, 6][k]:
			cena._process(1.0 / 30.0)
			await process_frame
		if k == 2:
			for e in c.inimigos.slice(0, 5):
				e.vida = 1.0
			c.heroi.pos = c.inimigos[7].pos
			cena.duelo.manda(0, {"o": "golpe"})
		await foto("%s_%d" % [a[2], k])
	fecha()
