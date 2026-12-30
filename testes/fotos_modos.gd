extends "res://testes/fotos.gd"
## Os modos novos pela tela, com toques: menu, heróis, Guerra e Sem Fim. Quem constrói é o jogador simulado.
## Rodar: godot --path . --resolution 1280x720 -s res://testes/fotos_modos.gd -- C:/pasta parte
## Partes: menus, guerra, semfim, mago, arqueira, cripta, porto

const Pessoa = preload("res://testes/pessoa.gd")


## Joga "segundos" com alguém bom no lugar da pessoa, passando tudo pela tela.
func joga(segundos: float, serve := Callable()) -> void:
	for i in int(segundos / 0.1):
		if cena.estado == "escolha":
			cena.duelo.manda(0, {"o": "reliquia", "qual": 1})
			cena.estado = "jogo"
		if cena.estado != "jogo":
			return
		cena._process(0.1)
		if serve.is_valid() and serve.call():
			return


func prepara(modo: String, heroi: String, numero := 3, mapa := -1) -> void:
	cena.progresso.heroi = heroi
	cena.comeca(numero, modo)
	if mapa >= 0:
		cena.duelo = cena.SemFim.new(mapa, 7) if modo == "semfim" else cena.Duelo.new(mapa)
		cena.duelo.campos[0].poe_heroi(heroi)
		if modo == "duelo":
			cena.duelo.poe_rival(1, cena.rival, 5)
		cena._limpa()
		cena.cena.traz_chefe(cena._proximo_chefe())
	cena.duelo.rivais[0] = Pessoa.new(cena.duelo, 0, Pessoa.GENTE.bom, 11)
	await process_frame


func _roda() -> void:
	var parte: String = OS.get_cmdline_user_args()[1]
	await process_frame
	Progresso.arquivo = "user://teste_modos_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.som.set_process(false)
	cena.cena.minimo = 0
	call("_" + parte)


const Rede = preload("res://jogo/rede.gd")

func fecha() -> void:
	DirAccess.remove_absolute(Progresso.arquivo)
	print("TELA: %d erros" % erros)
	quit(1 if erros > 0 else 0)


func _menus() -> void:
	Rede.endereco = "http://127.0.0.1:1"
	cena.t += 5.0
	await process_frame
	await foto("mo_menu")
	await toca(cena.R_HEROI.get_center())
	confere("abriu os heróis", cena.estado == "herois")
	cena.t += 5.0
	await process_frame
	await foto("mo_herois_preso")
	await toca(cena._r_heroi(1).get_center())
	confere("herói preso não troca", cena.progresso.heroi == "guardiao")
	cena.progresso.liberado = 6
	cena.progresso.recorde = 14
	await toca(cena._r_heroi(2).get_center())
	confere("trocou para o mago", cena.progresso.heroi == "mago" and Progresso.new().heroi == "mago")
	await toca(cena._r_heroi(1).get_center())
	confere("trocou para a arqueira", cena.progresso.heroi == "arqueira")
	cena.toque_t = 0.0
	await process_frame
	await foto("mo_herois")
	await toca(cena.R_VOLTAR.get_center())
	confere("voltou para a build", cena.estado == "build")
	await toca(cena.R_VOLTAR.get_center())
	confere("voltou", cena.estado == "menu")
	cena._escolhe(5)
	cena.t += 5.0
	await process_frame
	await foto("mo_menu2")
	await toca(cena.R_MODOS.get_center())
	confere("abriu os modos", cena.estado == "modos")
	cena.t += 5.0
	await process_frame
	await foto("mo_modos")
	await toca(cena._r_modo(1).get_center())
	confere("o modo abre a preparação", cena.estado in ["build", "herois"] and cena.preparo != "")
	await toca(cena._r_partir().get_center())
	confere("começou a guerra", cena.estado == "jogo" and cena.duelo.modo == "guerra" and cena.duelo.campos[0].heroi_tipo == "arqueira")
	cena._vai_menu("menu")
	await toca(cena.R_MODOS.get_center())
	await toca(cena._r_modo(2).get_center())
	confere("o modo abre a preparação", cena.estado in ["build", "herois"] and cena.preparo != "")
	await toca(cena._r_partir().get_center())
	confere("começou o Sem Fim", cena.duelo.modo == "semfim")
	cena._vai_menu("menu")
	await toca(cena.R_MODOS.get_center())
	await toca(cena._r_modo(0).get_center())
	confere("o modo abre a preparação", cena.estado in ["build", "herois"] and cena.preparo != "")
	await toca(cena._r_partir().get_center())
	confere("começou o duelo", cena.duelo.modo == "duelo" and cena.duelo.mapa == cena.rival.mapa)
	fecha()


func _guerra() -> void:
	cena.progresso.liberado = 6
	await prepara("guerra", "guardiao", 5)
	await foto("mo_guerra0")
	await toca(cena.R_RIVAL.get_center())
	confere("na guerra não troca de campo", cena.vendo == 0)
	var b = cena.duelo.campos[1]
	var quer := func() -> bool: return cena.duelo.campos[0].inimigos.filter(func(e): return e.briga).size() >= 3
	joga(70.0)
	joga(40.0, quer)
	confere("as tropas brigam", quer.call())
	for k in 6:
		await process_frame
	await foto("mo_guerra1")
	joga(90.0)
	joga(30.0, quer)
	for k in 6:
		await process_frame
	await foto("mo_guerra2")
	confere("o rival construiu", b.torres.any(func(x): return x != null))
	cena.duelo.campos[1].chama = 0
	joga(3.0)
	confere("vitória na guerra", cena.estado == "fim" and cena.duelo.vencedor == 0 and cena.progresso.liberado == 6)
	cena.t += 5.0
	cena.toque_t = 0.0
	await process_frame
	await foto("mo_guerra_fim")
	await toca(cena._r_final(0).get_center())
	confere("lutar de novo volta à guerra", cena.duelo.modo == "guerra" and cena.estado == "jogo")
	fecha()


func _semfim() -> void:
	cena.progresso.liberado = 6
	cena.progresso.recorde = 3
	await prepara("semfim", "guardiao", 5, 1)
	joga(118.0)
	cena.duelo.campos[0].almas = 60
	for k in 40:
		cena._process(0.05)
	await foto("mo_semfim1")
	var antes: int = cena.duelo.campos[0].ouro
	cena.duelo.campos[0].envio_espera = 0.0
	cena.duelo.campos[0].almas = 60
	await toca(cena._r_envio(0).get_center())
	confere("prece do tesouro", cena.duelo.campos[0].ouro >= antes + 60)
	for k in 5:
		await process_frame
	await foto("mo_semfim_ouro")
	joga(5.0)
	cena.duelo.campos[0].envio_espera = 0.0
	cena.duelo.campos[0].almas = 60
	joga(20.0, func(): return cena.duelo.campos[0].inimigos.size() > 5)
	cena.duelo.campos[0].envio_espera = 0.0
	cena.duelo.campos[0].almas = 60
	await toca(cena._r_envio(3).get_center())
	for k in 3:
		await process_frame
	await foto("mo_semfim_ira")
	joga(5.0)
	cena.duelo.campos[0].envio_espera = 0.0
	cena.duelo.campos[0].almas = 60
	await toca(cena._r_envio(1).get_center())
	confere("prece da fúria", cena.duelo.campos[0].furia > 5.0)
	for k in 12:
		await process_frame
	await foto("mo_semfim_furia")
	cena.estado = "pausa"
	cena.toque_t = 0.0
	cena.t += 1.0
	await process_frame
	await foto("mo_semfim_pausa")
	cena.estado = "jogo"
	cena.duelo.campos[0].chama = 0
	joga(3.0)
	confere("fim com recorde", cena.estado == "fim" and cena.ganho.recorde and cena.progresso.recorde == cena.duelo.onda)
	cena.t += 5.0
	await process_frame
	await foto("mo_semfim_fim")
	fecha()


func _poder(heroi: String, nomes: Array) -> void:
	cena.progresso.liberado = 6
	await prepara("duelo", heroi, 2, 0)
	joga(80.0)
	var c = cena.duelo.campos[0]
	c.heroi.vida = 9999.0
	joga(30.0, func(): return c.inimigos.filter(func(e): return e.prog > 250.0).size() > 4)
	cena.duelo.rivais[0] = null
	c.heroi.volta = 0.0
	c.heroi.pos = c.inimigos[c.inimigos.size() / 2].pos + Vector2(60, 50)
	c.heroi.antes = c.heroi.pos
	c.heroi.destino = c.heroi.pos
	joga(0.6)
	for k in 3:
		await process_frame
	await foto("mo_%s_ataque" % heroi)
	c.heroi.golpe = 0.0
	await toca(cena.R_GOLPE)
	confere(nomes[0], c.heroi.golpe > 0.0)
	for k in 7:
		await process_frame
	await foto("mo_%s_um" % heroi)
	joga(1.5)
	c.heroi.muralha = 0.0
	if not c.inimigos.is_empty():
		await toca(cena.R_MURALHA)
		await foto("mo_%s_mira" % heroi)
		await toca(cena._p_px(c.inimigos[0].pos))
		confere(nomes[1], c.heroi.muralha > 0.0)
	joga(0.6)
	for k in 2:
		await process_frame
	await foto("mo_%s_dois" % heroi)
	joga(0.4)
	await process_frame
	await foto("mo_%s_dois2" % heroi)
	fecha()


func _mago() -> void:
	_poder("mago", ["nevasca", "meteoro"])


func _arqueira() -> void:
	_poder("arqueira", ["rajada", "espinhos"])


func _cripta() -> void:
	_mapa(4)


func _porto() -> void:
	_mapa(5)


func _mapa(m: int) -> void:
	cena.progresso.liberado = 6
	await prepara("duelo", "guardiao", 4, m)
	cena.aviso_t = 0.0
	for k in 10:
		await process_frame
	await foto("mo_mapa%d_0" % m)
	joga(100.0)
	for k in 10:
		await process_frame
	await foto("mo_mapa%d_1" % m)
	fecha()
