extends "res://testes/fotos_modos.gd"
## Partidas seguidas: o campo da próxima tem de começar vazio, mesmo se a qualidade mudar na tela do fim.
## Rodar: godot --path . --resolution 1280x720 -s res://testes/seguidas.gd -- C:/pasta


func _a_vista() -> int:
	return cena.cena.torres_no.filter(func(x): return x.visible).size() + cena.cena.pecas_no.filter(func(x): return x.visible).size()


func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_seguidas_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.progresso.liberado = 9
	for modo in ["guerra", "duelo", "semfim", "torre", "desafio"]:
		for muda in [false, true]:
			await prepara(modo, "guardiao", 5)
			await joga(70.0)
			for i in 3:
				await process_frame
			var antes := _a_vista()
			cena.duelo.campos[0 if cena.duelo.sozinho else 1].chama = 0
			await espera_fim()
			if muda:
				# Como no celular: da vitória para a Forja, e lá o aparelho folga e troca a qualidade
				cena.estado = "forja"
				await process_frame
				cena.cena.alivia(1)
			for i in 5:
				await process_frame
			# No Sem Fim o mapa é sorteado: o mesmo mapa é o caso que interessa
			var mapa: int = cena.duelo.mapa
			if modo == "semfim":
				cena.duelo = cena.SemFim.new(mapa, 9)
				cena.estado = "jogo"
				cena._limpa()
			else:
				cena.comeca(5, modo)
			for i in 4:
				await process_frame
			var ficou := _a_vista()
			confere("%s, qualidade %s: campo vazio (antes %d, ficou %d)" % [modo, "mudou" if muda else "igual", antes, ficou], antes > 2 and ficou == 0)
			await foto("seg_%s_%d" % [modo, int(muda)])
	print("SEGUIDAS: %d erros" % erros)
	quit(1 if erros > 0 else 0)


func espera_fim() -> void:
	for i in 200:
		if cena.estado == "escolha":
			cena.duelo.manda(0, {"o": "reliquia", "qual": 0})
			cena.estado = "jogo"
		if cena.estado == "fim":
			return
		cena._process(0.1)
		await process_frame
