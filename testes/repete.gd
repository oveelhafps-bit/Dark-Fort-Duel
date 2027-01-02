extends "res://testes/fotos_modos.gd"
## Repetir a fase vencida: o botão, a dificuldade que sobe, o prêmio e o que fica guardado. Rodar: --resolution 1280x720 -s res://testes/repete.gd -- C:/pasta x
func _acabou(quem: int) -> void:
	cena.duelo.vencedor = quem
	cena._acaba()
	await process_frame
	await process_frame

func _x() -> void:
	var p = cena.progresso
	p.liberado = 3
	p.repete.clear()
	confere("fase nova é a primeira vez; vencida antes conta uma", p.vezes(3) == 0 and p.vezes(2) == 1)
	cena.comeca(3)
	var antes := 0.0
	var pago := 0
	for k in 4:
		confere("vez %d" % k, cena.vez == k)
		var d: float = cena.duelo.campos[0].dureza
		confere("vida da tropa sobe: %.2f > %.2f" % [d, antes], d > antes)
		antes = d
		await _acabou(1)
		confere("perder não muda", p.vezes(3) == k and not cena._pode_repetir())
		cena.comeca(3)
		confere("tentar de novo é igual", absf(cena.duelo.campos[0].dureza - d) < 0.001)
		var tinha: int = p.cinzas
		await _acabou(0)
		confere("prêmio sobe", p.cinzas - tinha > pago)
		pago = p.cinzas - tinha
		confere("vitória conta", p.vezes(3) == k + 1)
		for i in 4:
			for j in i:
				confere("botões separados", not cena._r_final(i).intersects(cena._r_final(j)))
		if k == 1:
			for i in 90:
				await process_frame
			await foto("repete_fim")
		await toca(cena._r_final(3).get_center())
		for i in 200:
			if cena.estado == "jogo":
				break
			await process_frame
		confere("Repetir volta à mesma fase", cena.estado == "jogo" and cena.numero == 3 and cena.vez == k + 1)
	confere("liberou só a seguinte", p.liberado == 4)
	confere("fica guardado", Progresso.new().vezes(3) == 4)
	# Nos outros modos nada muda
	cena.comeca(3, "guerra")
	confere("guerra sem repetição", cena.vez == 0)
	cena.estado = "menu"
	cena._escolhe(3)
	for i in 60:
		await process_frame
	await foto("repete_menu")
	fecha()
