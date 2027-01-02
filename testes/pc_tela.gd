extends "res://testes/fotos_modos.gd"
## Menu e luta como no monitor do PC, com todos os botões. Rodar: --resolution 1920x1080 -s res://testes/pc_tela.gd -- C:/pasta x

func _x() -> void:
	Rede.endereco = "http://127.0.0.1:1"
	cena.progresso.liberado = 9
	cena.progresso.cinzas = 340
	cena.progresso.conta = {"id": "x", "chave": "x", "login": "teste", "versao": 1, "sujo": false}
	cena.convite = "Atualizar"
	cena._escolhe(5)
	cena.t += 9.0
	for i in 20:
		await process_frame
	await foto("pcm_menu_web")
	cena.no_app = true
	cena.rato = cena.R_OPCOES.get_center()
	for i in 20:
		await process_frame
	await foto("pcm_menu")
	cena._abre_opcoes("menu")
	cena.t += 5.0
	for i in 10:
		await process_frame
	await foto("pcm_opcoes")
	cena._volta()
	cena.comeca(5)
	cena.set_process(false)
	var c = cena.duelo.campos[0]
	c.ouro = 900
	c.leva.clear()
	for i in 3:
		c.construir(i, D.ORDEM_TORRES[i])
	cena.duelo.onda = 2
	c.almas = 60
	c.reliquias.append(D.RELIQUIAS[0].id)
	c.reliquias.append(D.RELIQUIAS[1].id)
	for i in 60:
		cena._process(0.05)
		await process_frame
	await foto("pcm_luta")
	fecha()
