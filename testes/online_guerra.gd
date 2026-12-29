extends "res://testes/online.gd"
## Guerra online: uma pessoa joga e a outra enfrenta a gravação dela. Rodar: bash testes/roda_online.sh C:/pasta 8792 online_guerra

func _roda() -> void:
	await process_frame
	Rede.endereco = OS.get_cmdline_user_args()[1]
	await abre("ga")
	cena.progresso.liberado = 6
	cena.progresso.treino.mago.xp = 2000
	cena.progresso.escolhe_heroi("mago")
	await entra()
	await toca(cena._r_aba(1).get_center())
	confere("aba Guerra", await espera(func(): return cena.rol.fase == "pronto" and cena.aba == "guerra"))
	await joga("dificil")
	confere("sem gravação: guerra contra o computador", cena.duelo.modo == "guerra" and cena.rival.pontos == 0)
	confere("meu herói vai, o treino não", cena.duelo.campos[0].heroi_tipo == "mago" and cena.duelo.campos[0].treino == 1)
	await ate_o_fim("dificil")
	confere("guardou", await espera(func(): return cena.pontos_fim.begins_with("Contra o computador")))
	var nome: String = cena.rol.eu.nome
	await toca(cena._r_final(0).get_center())
	confere("volta ao online na aba Guerra", await espera(func(): return cena.estado == "online" and cena.rol.fase == "pronto" and cena.aba == "guerra"))

	await abre("gb")
	await entra()
	# No Duelo a gravação de guerra não aparece
	await joga("dificil")
	confere("duelo não usa gravação de guerra", cena.duelo.modo != "guerra" and cena.rival.pontos == 0)
	await ate_o_fim("dificil")
	await espera(func(): return cena.pontos_fim.begins_with("Contra o computador"))
	await toca(cena._r_final(0).get_center())
	await espera(func(): return cena.rol.fase == "pronto")
	await toca(cena._r_aba(1).get_center())
	await espera(func(): return cena.rol.fase == "pronto" and cena.aba == "guerra")
	await joga("dificil")
	confere("rival é a gravação da outra pessoa", cena.duelo.modo == "guerra" and cena.rival.nome == nome and cena.duelo.rivais[1].get("obras") != null)
	confere("com o herói dela", cena.duelo.campos[1].heroi_tipo == "mago")
	await adianta(60)
	await foto("g1_guerra_online")
	confere("a gravação construiu", cena.duelo.campos[1].torres.any(func(x): return x != null))
	await toca(cena.R_PAUSA.get_center())
	await foto("g2_pausa")
	await toca(cena._r_final(0).get_center())
	await ate_o_fim("dificil")
	confere("pontos chegam", await espera(func(): return cena.pontos_fim.contains("pontos: agora")))
	print("fim: ", cena.pontos_fim)
	cena.t += 3.0
	await foto("g3_fim")
	Rede.endereco = ""
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("teste_g") and f.ends_with("_%d.json" % OS.get_process_id()):
			DirAccess.remove_absolute("user://" + f)
	print("ONLINE: %d erros" % erros)
	quit(1 if erros > 0 else 0)
