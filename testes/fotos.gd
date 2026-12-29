extends SceneTree
## Joga pela tela, com toques de verdade, confere cada um e tira fotos.
## Rodar: godot --path . --position 5000,5000 -s res://testes/fotos.gd -- C:/pasta

const D = preload("res://regras/dados.gd")
const Progresso = preload("res://jogo/progresso.gd")

var pasta := "user://"
var cena
var erros := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	_roda()


func confere(nome: String, ok: bool) -> void:
	print(("certo: " if ok else "ERRO: ") + nome)
	if not ok:
		erros += 1


func toca(p: Vector2) -> void:
	var tela: Vector2 = root.get_final_transform() * (p + cena.position)
	for aperta in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = aperta
		ev.position = tela
		ev.global_position = tela
		Input.parse_input_event(ev)
		await process_frame
	await process_frame


func foto(nome: String) -> void:
	cena.pintura_t = 1.0  # sem esperar a troca de pintura
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


## Adianta a partida sem esperar o relógio da tela.
func adianta(segundos: float) -> void:
	for i in int(segundos / D.PASSO):
		cena.duelo.anda()
		if i % 30 == 0:
			cena._ouve(cena.duelo.campos[0], 0)
			cena.efeitos.clear()
	cena.duelo.campos[0].eventos.clear()
	# O tempo adiantado empilharia corpos e moedas que na tela já teriam sumido
	cena.cena.mortos.clear()
	cena.numeros.clear()
	for i in 12:
		await process_frame


func _roda() -> void:
	await process_frame
	# Nunca mexe no progresso de quem joga neste PC
	Progresso.arquivo = "user://teste_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(Progresso.arquivo)
	cena = load("res://jogo/principal.tscn").instantiate()
	cena.reliquias = false
	root.add_child(cena)
	await process_frame
	if not cena.has_method("_p_lugar"):
		print("ERRO: a tela não carregou")
		quit(1)
		return
	for i in 40:
		cena.duelo.anda()
	await adianta(50)
	await foto("1_menu")
	await toca(cena.R_DEPOIS.get_center())
	confere("não pula rival", cena.numero == 1)
	await toca(cena.R_SOM.get_center())
	confere("desliga o som", not cena.progresso.som and AudioServer.is_bus_mute(0))
	await toca(cena.R_SOM.get_center())
	confere("liga o som", cena.progresso.som and not AudioServer.is_bus_mute(0) and cena.som._musica.playing)
	cena.progresso.cinzas = 100
	await toca(cena.R_FORJA.get_center())
	cena.t += 3.0
	await foto("1b_forja")
	await toca(cena._r_forja(6).get_center())
	await toca(cena._r_forja(7).get_center())
	await toca(cena._r_forja(0).get_center())
	confere("forja cobra e recusa sem cinzas", cena.progresso.nivel("heroi") == 1 and cena.progresso.nivel("forte") == 1 and cena.progresso.nivel("arqueiros") == 0 and cena.progresso.cinzas == 20)
	var lido := Progresso.new()
	confere("progresso fica guardado", lido.cinzas == 20 and lido.nivel("heroi") == 1)
	await toca(cena.R_VOLTAR.get_center())
	await toca(cena.R_LUTAR.get_center())
	confere("começa o duelo 1", cena.estado == "jogo" and cena.numero == 1)
	confere("melhoria vale na partida", cena.duelo.campos[0].chama == 21 and cena.duelo.campos[0].heroi.vida > 250.0)
	var c = cena.duelo.campos[0]
	await toca(cena._p_lugar(4))
	confere("abre o menu de construir", cena.menu_lugar == 4)
	await foto("2_construir")
	await toca(cena._r_opcao(0, 6).get_center())
	confere("constrói arqueiros", c.torres[4] != null and c.torres[4].tipo == "arqueiros" and cena.menu_lugar == -1)
	await toca(cena._p_lugar(2))
	await toca(cena._r_opcao(1, 6).get_center())
	confere("constrói braseiro", c.torres[2] != null and c.torres[2].tipo == "braseiro")
	await toca(cena._p_px(Vector2(500, 330)))
	confere("herói anda", c.heroi.destino.distance_to(Vector2(500, 330)) < 2.0)
	await adianta(24)
	await foto("3_onda1")
	c.ouro += 2000
	c.almas += 200
	await toca(cena._p_lugar(1))
	await toca(cena._r_opcao(2, 6).get_center())
	await toca(cena._p_lugar(5))
	await toca(cena._r_opcao(3, 6).get_center())
	await toca(cena._p_lugar(6))
	await toca(cena._r_opcao(3, 6).get_center())
	confere("constrói sino e balistas", c.torres[1].tipo == "sino" and c.torres[5].tipo == "balista" and c.torres[6].tipo == "balista")
	await toca(cena._p_lugar(4))
	await foto("4_melhorar")
	await toca(cena._r_opcao(0, 2).get_center())
	confere("melhora", c.torres[4].nivel == 1)
	await toca(cena._r_envio(0).get_center())
	confere("envia a matilha", cena.duelo.campos[1].fila.any(func(f): return f.enviado))
	confere("a tela vai junto para o campo do rival", cena.vendo == 1)
	for i in 40:
		cena._process(0.1)
	await foto("4b_ataque")
	confere("tropas enviadas aparecem em campo", cena.duelo.campos[1].inimigos.filter(func(e): return e.enviado).size() >= 3)
	await toca(Vector2(500, 400))
	confere("um toque volta para o seu campo", cena.vendo == 0 and c.heroi.destino.distance_to(cena.cena.chao_em(Vector2(500, 400) + cena.position)) > 1.0)
	await toca(cena.R_RIVAL.get_center())
	confere("botão do rival mostra o rival", cena.vendo == 1)
	cena.duelo.campos[0].eventos.append({"e": "chegou", "p": cena.duelo.campos[0].forte, "enviado": false, "dano": 1})
	cena._process(0.06)
	cena._process(0.06)
	confere("chama atacada: avisa e continua mostrando o ataque", cena.vendo == 1 and cena.alarme > 0.0)
	await foto("4c_alarme")
	for i in 210:
		cena._process(0.1)
	confere("volta sozinho depois de um tempo", cena.vendo == 0)
	cena._ve(0)
	cena.ferida = 0.0
	cena.cena.ferida = 0.0
	await adianta(105)
	cena.efeitos.clear()
	for i in 60:
		await process_frame
	# O rival é sorteado: às vezes o herói está caído nesta hora
	print("herói caído antes dos poderes: ", c.heroi.volta > 0.0)
	c.heroi.volta = 0.0
	c.heroi.vida = c.heroi_max()
	await toca(cena.R_MURALHA)
	confere("mira a muralha", cena.mirando)
	await toca(cena._p_px(Vector2(480, 300)))
	confere("ergue a muralha", c.muralhas.size() == 1 and not cena.mirando)
	await toca(cena.R_GOLPE)
	confere("golpe", c.heroi.golpe > 0.0)
	for i in 15:
		await process_frame
	await foto("5_briga")
	await toca(cena.R_PAUSA.get_center())
	var passo: int = cena.duelo.passo
	for i in 10:
		await process_frame
	confere("pausa para o jogo", cena.estado == "pausa" and cena.duelo.passo == passo)
	await toca(cena._r_final(0).get_center())
	confere("continua", cena.estado == "jogo")
	c.chama = 20
	while cena.duelo.vencedor == -1 and not c.inimigos.any(func(e): return e.tipo == cena.rival.chefe and e.prog > 420.0):
		cena.duelo.anda()
	c.eventos.clear()
	for i in 8:
		await process_frame
	await foto("6_rei")
	# Quadros por segundo com a tela cheia
	var ini := Time.get_ticks_usec()
	for i in 120:
		await process_frame
	print("quadro médio: %.1f ms" % ((Time.get_ticks_usec() - ini) / 120000.0))
	# A versão mais leve, para aparelho fraco
	cena.cena.alivia(3)
	for i in 8:
		await process_frame
	await foto("6b_leve")
	cena.cena.alivia(0)
	while cena.duelo.vencedor == -1:
		cena.duelo.anda()
	for i in 5:
		await process_frame
	confere("chega ao fim", cena.estado == "fim")
	confere("ganha cinzas", cena.progresso.cinzas > 20 and Progresso.new().cinzas == cena.progresso.cinzas)
	cena.t += 3.0
	await foto("7_fim")
	await toca(cena._r_final(2).get_center())
	confere("volta ao menu", cena.estado == "menu")
	# Vitória libera o duelo seguinte
	cena.comeca(1)
	var lib: int = cena.progresso.liberado
	cena.duelo.campos[1].chama = 0
	cena.duelo.anda()
	for i in 40:
		await process_frame
	confere("vitória libera o próximo", cena.estado == "fim" and cena.progresso.liberado == lib + (1 if lib == 1 else 0))
	cena.t += 3.0
	await foto("7b_vitoria")
	await toca(cena._r_final(0).get_center())
	confere("vai para o próximo duelo", cena.estado == "jogo" and cena.numero == 2)
	await toca(cena.R_PAUSA.get_center())
	await foto("7c_pausa")
	await toca(cena._r_final(2).get_center())
	confere("desiste e volta", cena.estado == "menu")
	# Todo monstro com apresentação existe, e cada um só é apresentado uma vez
	confere("apresentações certas", cena.APRESENTA.keys().all(func(q): return D.INIMIGOS.has(q)) and cena.progresso.vistos.size() > 0)
	# Missões do dia
	var tres: Array = cena.progresso.missoes()
	confere("partidas contaram nas missões", not cena.progresso.feito.is_empty())
	cena.progresso.pagas = []
	cena.progresso.feito[tres[0].id] = tres[0].meta
	cena.progresso.feito[tres[1].id] = 0
	cena.progresso.feito[tres[2].id] = tres[2].meta
	await foto("7d_menu_missao")
	await toca(cena.R_MISSOES.get_center())
	confere("abre as missões", cena.estado == "missoes")
	var tinha: int = cena.progresso.cinzas
	await toca(cena._r_recebe(0).get_center())
	await toca(cena._r_recebe(0).get_center())
	await toca(cena._r_recebe(1).get_center())
	confere("recebe uma vez, e só a pronta", cena.progresso.cinzas == tinha + tres[0].cinzas)
	cena.t += 3.0
	cena.toque_t = 0.0
	await process_frame
	await foto("7e_missoes")
	await toca(cena.R_VOLTAR.get_center())
	confere("Voltar das missões", cena.estado == "menu")
	# Cada golpe de rival na tela, com monstros e torres em campo
	for n in 10:
		cena.progresso.liberado = 10
		cena.comeca(n + 1)
		var a = cena.duelo.campos[0]
		a.ouro = 3000
		for l in a.lugares.size():
			a.construir(l, D.ORDEM_TORRES[(l + n) % 6])
			a.melhorar(l)
			if l % 2:
				a.melhorar(l)
		await adianta(12 + 24 * [3, 5, 8, 3, 8, 5, 6, 7, 8, 8][n] + 8)
		cena.aviso_t = 0.0
		cena.duelo.campos[1].poder_espera = 0.0
		cena.duelo.vencedor = -1
		confere("golpe de " + cena.rival.nome, cena.duelo.manda(1, {"o": "poder"}))
		for q in 4:
			cena._process(0.05)
		var disse: String = cena.aviso
		for q in 21:
			cena._process(0.1)
		for q in 2:
			await process_frame
		confere("avisa: " + disse, disse == D.poder(cena.rival.poder).aviso)
		await foto("g%02d" % (n + 1))
		cena.estado = "menu"
	cena._vai_menu("menu")
	# O Dragão chegando
	cena.comeca(4)
	var z = cena.duelo.campos[0]
	z.ouro = 9000
	for l in z.lugares.size():
		z.construir(l, D.ORDEM_TORRES[[5, 4, 1, 0, 3, 2][l % 6]])
		z.melhorar(l)
		z.melhorar(l)
	z.chama = 500
	cena.duelo.campos[1].chama = 500
	cena.duelo.chefes[0] = ""  # sem o rival em pessoa vem o chefe do mapa, como no online
	while cena.duelo.vencedor == -1 and not z.inimigos.any(func(e): return e.tipo == "dragao" and e.prog > z.total_ar * 0.42):
		cena.duelo.anda()
	z.chama = 20
	cena.aviso_t = 0.0
	confere("o Dragão aparece", z.inimigos.any(func(e): return e.tipo == "dragao"))
	z.eventos.clear()
	for i in 14:
		await process_frame
	await foto("g11_dragao")
	# O sopro, e as torres apagadas por ele
	while not z.eventos.any(func(e): return e.e == "dragao") and cena.duelo.vencedor == -1:
		z.chama = 20
		z.eventos.clear()
		cena.duelo.anda()
	for q in 5:
		cena._process(0.05)
	await process_frame
	await foto("g12_sopro")
	# Uma vitória que cumpre missão: a faixa aparece no fim
	cena.progresso.dia = ""
	for m in cena.progresso.missoes():
		cena.progresso.feito[m.id] = m.meta - 1
	cena.duelo.campos[0].chama = 18
	cena.duelo.campos[1].chama = 1
	while cena.duelo.vencedor == -1:
		cena.duelo.campos[0].chama = 18
		cena.duelo.anda()
	for q in 8:
		cena._process(0.2)
	await process_frame
	confere("o fim avisa a missão cumprida (%d)" % cena.missoes_fim, cena.missoes_fim >= 1)
	await foto("g13_fim_missao")
	cena._vai_menu("menu")
	cena.progresso.liberado = 1
	cena._escolhe(1)
	# Celular comprido (20:9) e tablet (4:3)
	for f in [[Vector2i(1600, 720), "8_comprido"], [Vector2i(1024, 768), "9_tablet"]]:
		root.size = f[0]
		for i in 5:
			await process_frame
		await toca(cena.R_LUTAR.get_center())
		confere("toque certo em " + f[1], cena.estado == "jogo")
		await adianta(25)
		await foto(f[1])
		cena.estado = "menu"
	# iPhone deitado e em pé
	root.size = Vector2i(844, 390)
	for i in 5:
		await process_frame
	await toca(cena.R_LUTAR.get_center())
	confere("toque certo no iPhone deitado", cena.estado == "jogo")
	await adianta(20)
	await toca(cena._p_lugar(4))
	await foto("10_iphone")
	# A Forja nos mesmos tamanhos, com um pouco de tudo: subindo, no máximo e sem cinzas
	cena.progresso.cinzas = 60
	cena.progresso.forja.sino = 10
	cena.progresso.forja.balista = 6
	cena.estado = "forja"
	await foto("12_forja_iphone")
	root.size = Vector2i(1024, 768)
	for i in 5:
		await process_frame
	await foto("13_forja_tablet")
	await toca(cena.R_VOLTAR.get_center())
	confere("Voltar da Forja no tablet", cena.estado == "menu")
	cena.estado = "jogo"
	root.size = Vector2i(390, 844)
	for i in 8:
		await process_frame
	confere("em pé: pausa e pede para girar", cena.em_pe and cena.estado == "pausa")
	await foto("11_em_pe")
	DirAccess.remove_absolute(Progresso.arquivo)
	print("TELA: %d erros" % erros)
	quit(1 if erros > 0 else 0)
