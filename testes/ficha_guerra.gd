extends "res://testes/ficha_tela.gd"
## A ficha na Guerra (dois campos na mesma tela), na visita ao rival e no Sem Fim

func _x() -> void:
	cena.set_process(false)
	cena.progresso.liberado = 12
	cena.progresso.recorde = 9
	cena.comeca(5, "guerra")
	cena.duelo.onda = 4
	for lado in 2:
		var c = cena.duelo.campos[lado]
		c.onda = 4
		c._onda_vista = 4
		c.torres[0] = cena.Ficha.faz_torre("balista", 1)
		c.nascer("cavaleiro", false, 150.0)
	for i in 6:
		cena._process(0.05)
		await process_frame
	for lado in 2:
		var c = cena.duelo.campos[lado]
		var e = c.inimigos[0]
		await olha(cena._p_px(e.pos + cena.cena.desvio.get(e.id, Vector2.ZERO), cena.Partida3D.B.CORPOS[e.tipo].alto * 0.45), "guerra_tropa_%d" % lado, "jogomonstro%d" % e.id)
		await olha(cena._p_px(c.lugares[0]) - Vector2(0, 50), "guerra_torre_%d" % lado, "jogotorre%d_0" % lado)
	await olha(cena._r_envio(1).get_center(), "guerra_carta", "jogoenvio1")
	cena.comeca(5)
	cena.duelo.campos[1].torres[1] = cena.Ficha.faz_torre("sino", 2, 1)
	cena.vendo = 1
	cena.vendo_t = 60.0
	for i in 20:
		cena._process(0.05)
		await process_frame
	await olha(cena._p_px(cena.duelo.campos[1].lugares[1]) - Vector2(0, 50), "visita", "jogotorre1_1")
	cena.comeca(5, "semfim")
	for i in 10:
		cena._process(0.05)
		await process_frame
	await olha(cena._r_envio(3).get_center(), "prece", "jogoprece3")
	fecha()
