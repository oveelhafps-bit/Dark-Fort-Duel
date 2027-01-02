extends "res://testes/fotos_modos.gd"
## Toca em tudo ao acaso, em todas as telas, e confere a cada passo se o que se vê bate com a partida.
## Rodar: godot --path . --resolution 844x390 -s res://testes/macaco.gd -- C:/pasta semente [segundos]

var rng := RandomNumberGenerator.new()
var falhas := {}
var visitas := {}
var trilha: Array[String] = []


func falha(nome: String) -> void:
	if not falhas.has(nome):
		falhas[nome] = 0
		erros += 1
		print("ERRO: %s | trilha: %s" % [nome, " > ".join(trilha.slice(-8))])
		foto("macaco_%s_%d" % [OS.get_cmdline_user_args()[1], erros])
	falhas[nome] += 1


## Um lugar para tocar: quase sempre um botão da tela de agora, às vezes qualquer canto.
func _onde() -> Vector2:
	if rng.randf() < 0.12:
		return Vector2(rng.randf_range(cena.esquerda, 1280.0 + cena.lado), rng.randf_range(cena.topo, cena.baixo))
	var l: Array[Rect2] = []
	match cena.estado:
		"menu": l = [cena.R_LUTAR, cena.R_MODOS, cena.R_MODOS, cena.R_HEROI, cena.R_MISSOES, cena.R_FORJA, cena.R_OPCOES, cena._r_rosto(rng.randi_range(0, 4))]
		"build": l = [cena._r_build(rng.randi_range(0, 2)), cena._r_parte(0), cena._r_parte(1), cena._r_parte(2), cena._r_parte(3), cena._r_partir(), cena._r_partir(), cena.R_VOLTAR]
		"b_torres", "b_selo": l = [cena._r_seis(rng.randi_range(0, 5)), cena._r_seis(rng.randi_range(0, 5)), cena._r_seis(rng.randi_range(0, 5)), cena.R_VOLTAR]
		"b_arma": l = [cena._r_heroi(rng.randi_range(0, 2)), cena.R_VOLTAR]
		"modos": l = [cena._r_modo(0), cena._r_modo(1), cena._r_modo(2), cena._r_modo(3), cena._r_modo(4), cena.R_VOLTAR]
		"treino": l = [cena._r_dom(rng.randi_range(0, 2), rng.randi_range(0, 1)), cena.R_VOLTAR]
		"herois": l = [cena._r_treinar(rng.randi_range(0, 2)), cena._r_heroi(0), cena._r_heroi(1), cena._r_heroi(2), cena._r_partir(), cena.R_VOLTAR]
		"missoes": l = [cena._r_recebe(0), cena._r_recebe(1), cena.R_VOLTAR]
		"forja": l = [cena._r_pagina(rng.randi_range(0, 1)), cena._r_forja(rng.randi_range(0, 8)), cena._r_forja(rng.randi_range(0, 8)), cena.R_VOLTAR]
		"opcoes": l = [cena._r_volume(rng.randi_range(0, 2)), cena._r_grafico(rng.randi_range(0, 2)), cena._r_treme(), cena._r_apaga(), cena.R_VOLTAR, cena.R_VOLTAR]
		"pausa": l = [cena._r_final(0), cena._r_final(0), cena._r_final(0), cena._r_final(1), cena._r_final(2)]
		"fim": l = [cena._r_final(0), cena._r_final(1), cena._r_final(2)]
		"escolha": l = [cena._r_reliquia(0), cena._r_reliquia(1), cena._r_reliquia(2)]
		"jogo":
			if rng.randf() < 0.45:
				if cena.menu_lugar >= 0:
					return cena._p_lugar(cena.menu_lugar) + Vector2(rng.randf_range(-230, 230), rng.randf_range(-190, 120))
				return cena._p_lugar(rng.randi_range(0, cena.duelo.campos[0].lugares.size() - 1))
			l = [cena._r_envio(rng.randi_range(0, 3)), cena.R_VELOCIDADE, cena.R_RIVAL, Rect2(cena.R_GOLPE, Vector2.ONE), Rect2(cena.R_MURALHA, Vector2.ONE), Rect2(200, 200, 800, 300)]
			if rng.randf() < 0.03:
				l = [cena.R_PAUSA]
	if l.is_empty():
		return Vector2(640, 360)
	var r: Rect2 = l[rng.randi_range(0, l.size() - 1)]
	return r.position + r.size * Vector2(rng.randf_range(0.1, 0.9), rng.randf_range(0.1, 0.9))


func _olha() -> void:
	var d = cena.duelo
	for c in d.campos:
		if c.ouro < 0 or c.almas < 0:
			falha("ouro ou almas negativos")
		if not c.heroi.pos.is_finite():
			falha("herói fora do mundo")
		if c.heroi.vida > c.heroi_max() + 0.1:
			falha("herói com vida demais")
		for e in c.inimigos:
			if not e.pos.is_finite() or e.prog < -1.0:
				falha("monstro fora do mundo")
	if cena.estado == "jogo":
		var c = d.campos[cena.vendo]
		cena.cena.outro = d.campos[1] if d.modo == "guerra" else null
		for i in cena.cena.torres_no.size():
			var tr = cena.cena._tr(c, i)
			if cena.cena.torres_no[i].visible != (tr != null):
				falha("torre desenhada não bate com a partida (%s)" % d.modo)
			if tr != null and not cena.cena.torres_no[i].mesh:
				falha("torre sem corpo")
	if cena.estado == "jogo" and d.vencedor != -1 and cena.lento_t <= 0.0 and d.tempo > 0 and cena.acumulado > 1.0:
		falha("partida acabou e a tela não")
	if cena.numero < 1 or cena.numero > cena.progresso.liberado:
		falha("duelo que ainda não liberou")


func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	rng.seed = int(a[1])
	seed(int(a[1]))
	var dura := float(a[2]) if a.size() > 2 else 45.0
	await process_frame
	Progresso.arquivo = "user://teste_macaco_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.progresso.liberado = 1 + int(a[1]) % 14
	cena.progresso.cinzas = 500
	cena._escolhe(cena.progresso.liberado)
	var ini := Time.get_ticks_msec()
	var nos := 0
	var toques := 0
	while Time.get_ticks_msec() - ini < dura * 1000.0:
		var antes: String = cena.estado
		cena.toca(_onde())
		toques += 1
		if cena.estado != antes:
			trilha.append(cena.estado if cena.estado != "jogo" else "jogo:" + cena.duelo.modo)
			visitas[trilha[-1]] = visitas.get(trilha[-1], 0) + 1
		# Um palpite de vez em quando de quem sabe jogar, para a partida andar até o fim
		if cena.estado == "jogo" and cena.duelo.rivais[0] == null and rng.randf() < 0.4:
			cena.duelo.rivais[0] = Pessoa.new(cena.duelo, 0, Pessoa.GENTE[["novato", "medio", "bom"][rng.randi_range(0, 2)]], rng.randi())
		if rng.randf() < 0.02:
			cena.cena.alivia(rng.randi_range(0, 3))
		for i in rng.randi_range(1, 12):
			cena._process(0.1)
			cena.cena._process(0.034)
		await process_frame
		_olha()
		if toques == 200:
			nos = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var fim := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if fim > nos + 60:
		falha("nós acumulando: %d para %d" % [nos, fim])
	var p := Progresso.new()
	if p.cinzas != cena.progresso.cinzas or p.recorde != cena.progresso.recorde or p.heroi != cena.progresso.heroi:
		falha("progresso guardado diferente do da tela")
	print("MACACO %s: %d erros | %d toques | %s" % [a[1], erros, toques, visitas])
	DirAccess.remove_absolute(Progresso.arquivo)
	quit(1 if erros > 0 else 0)
