extends "res://testes/fotos_modos.gd"
## O menu de opções: volumes, imagem, tremor, recomeçar, e a mesma tela aberta da pausa.
## Rodar: godot --path . --resolution 1688x780 -s res://testes/opcoes.gd -- C:/pasta

func _tela(nome: String) -> void:
	cena.t += 5.0
	cena.toque_t = 0.0
	await process_frame
	await foto(nome)


func arrasta(i: int, parte: float) -> void:
	var r: Rect2 = cena._r_volume(i)
	cena.toca(r.get_center())
	cena._puxa_volume(Vector2(r.position.x + r.size.x * parte, 0))
	cena._solta_volume()
	await process_frame


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_opcoes_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	# Quem tinha desligado o som na versão antiga continua sem som
	var a := FileAccess.open(Progresso.arquivo, FileAccess.WRITE)
	a.store_string(JSON.stringify({"versao": 1, "liberado": 6, "cinzas": 77, "som": false, "conta": {"id": "x", "chave": "y"}}))
	a.close()
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	confere("som antigo desligado vale", cena.progresso.sons.musica == 0.0 and AudioServer.is_bus_mute(0))
	await _tela("op_menu")
	await toca(cena.R_OPCOES.get_center())
	confere("abriu", cena.estado == "opcoes")
	await _tela("op_mudo")
	await arrasta(0, 0.6)
	await arrasta(1, 1.0)
	await arrasta(2, 0.8)
	confere("volumes", is_equal_approx(cena.progresso.sons.musica, 0.6) and cena.progresso.sons.efeitos == 1.0 and not AudioServer.is_bus_mute(0) and cena.som._musica.playing)
	confere("amostra da voz", not cena.som._vem.is_empty() or cena.som._voz.playing)
	await toca(cena._r_treme().get_center())
	confere("não treme", not cena.progresso.treme)
	for par in [[2, "leve", 2], [1, "bonita", 0], [0, "auto", 0]]:
		await toca(cena._r_grafico(par[0]).get_center())
		confere("imagem " + par[1], cena.progresso.grafico == par[1] and cena.cena.leveza == par[2] and cena.cena.fixo == (par[1] != "auto"))
	await toca(cena._r_grafico(1).get_center())
	await _tela("op_aberto")
	var guardado = Progresso.new()
	confere("ficou guardado", is_equal_approx(guardado.sons.musica, 0.6) and guardado.grafico == "bonita" and not guardado.treme and guardado.cinzas == 77)
	await toca(cena.R_VOLTAR.get_center())
	confere("volta ao menu", cena.estado == "menu")
	# Da pausa
	cena.reliquias = false
	cena.comeca(3)
	confere("a qualidade escolhida vale no outro mapa", cena.cena.fixo and cena.cena.leveza == 0)
	cena.estado = "pausa"
	await toca(cena._r_final(1).get_center())
	confere("abriu da pausa", cena.estado == "opcoes" and cena.na_pausa() and cena.som._musica == cena.som._musicas.musica_batalha)
	await _tela("op_pausa")
	var passo: int = cena.duelo.passo
	await create_timer(0.4).timeout
	confere("a luta fica parada", cena.duelo.passo == passo)
	await toca(cena._r_apaga().get_center())
	await toca(cena._r_apaga().get_center())
	confere("na luta não apaga nada", cena.progresso.cinzas == 77)
	await toca(cena.R_VOLTAR.get_center())
	confere("volta à pausa", cena.estado == "pausa")
	cena._vai_menu("menu")
	await toca(cena.R_OPCOES.get_center())
	await toca(cena._r_apaga().get_center())
	confere("o primeiro toque só avisa", cena.progresso.cinzas == 77)
	await _tela("op_apaga")
	await toca(cena._r_apaga().get_center())
	confere("com o relógio passado ainda avisa", cena.progresso.cinzas == 77)
	await toca(cena._r_apaga().get_center())
	confere("o segundo recomeça", cena.progresso.cinzas == 0 and cena.progresso.liberado == 1 and cena.numero == 1 and cena.estado == "menu")
	confere("conta e opções ficam", cena.progresso.conta.id == "x" and cena.progresso.grafico == "bonita")
	fecha()
