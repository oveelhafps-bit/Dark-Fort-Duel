extends "res://testes/fotos.gd"
## Joga o online pela tela, contra o servidor local. Rodar: bash testes/roda_online.sh C:/pasta

const Rede = preload("res://jogo/rede.gd")
const Rival = preload("res://regras/rival.gd")


func espera(cond: Callable, segundos := 8.0) -> bool:
	var ate := Time.get_ticks_msec() + int(segundos * 1000)
	while Time.get_ticks_msec() < ate:
		if cond.call():
			return true
		await process_frame
	return false


func abre(quem: String) -> void:
	if cena != null:
		cena.free()
	Progresso.arquivo = "user://teste_%s_%d.json" % [quem, OS.get_process_id()]
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	for i in 5:
		await process_frame


func entra(foto_nome := "") -> void:
	await toca(cena.R_ONLINE.get_center())
	confere("convite antes de entrar", cena.estado == "online" and cena.rol.fase == "convite" and cena.progresso.conta.is_empty())
	if foto_nome != "":
		cena.t += 3.0
		await foto(foto_nome)
	await toca(cena.R_BUSCA.get_center())
	confere("entra e recebe apelido", await espera(func(): return cena.rol.fase == "pronto" and cena.rol.eu.get("nome", "") != "" and not cena.progresso.conta.is_empty()))
	confere("conta guardada no aparelho", Progresso.new().conta == cena.progresso.conta)


## Um computador joga no lugar da pessoa, sem esperar o relógio.
func joga(perfil: String) -> void:
	await toca(cena.R_BUSCA.get_center())
	confere("começa duelo online", await espera(func(): return cena.estado == "jogo" and cena.online))


func ate_o_fim(perfil: String) -> void:
	# O servidor recusa vitória rápida demais; no relógio acelerado do teste, 25 s são 0,42 s
	await create_timer(0.7).timeout
	var d = cena.duelo
	d.rivais[0] = Rival.new(d, 0, D.RIVAIS[perfil], 5)
	while d.vencedor == -1:
		d.anda()
	d.campos[0].eventos.clear()
	d.campos[1].eventos.clear()
	confere("chega ao fim", await espera(func(): return cena.estado == "fim"))


func _roda() -> void:
	await process_frame
	Rede.endereco = OS.get_cmdline_user_args()[1]
	await abre("a")
	confere("botão Online no menu", cena.R_ONLINE.size.x > 0)
	await foto("o1_menu")
	await entra("o2_convite")
	var nome: String = cena.rol.eu.nome
	await toca(cena.R_NOME.get_center())
	await espera(func(): return cena.rol.fase == "pronto" and cena.rol.eu.nome != nome)
	confere("outro nome", cena.rol.eu.nome != nome)
	await espera(func(): return cena.rol.fase == "pronto")
	await foto("o3_vazio")
	await joga("dificil")
	confere("sem gravação: computador", cena.rival.pontos == 0)
	await ate_o_fim("dificil")
	confere("resultado do computador guardado", await espera(func(): return cena.pontos_fim.begins_with("Contra o computador")))
	var ordens_a: int = cena.duelo.ordens.filter(func(x): return x.lado == 0).size()
	var forja_a: String = cena.rol.eu.nome

	# Segunda pessoa enfrenta a gravação da primeira
	await abre("b")
	await entra()
	await joga("dificil")
	confere("rival é a gravação da outra pessoa", cena.rival.nome == forja_a and cena.rival.pontos == 1000 and cena.duelo.rivais[1].get("obras") != null)
	await adianta(70)
	await foto("o4_duelo")
	await toca(cena.R_RIVAL.get_center())
	for i in 20:
		await process_frame
	await foto("o5_campo_do_rival")
	confere("a gravação construiu", cena.duelo.campos[1].torres.any(func(x): return x != null))
	await toca(cena.R_PAUSA.get_center())
	await foto("o6_pausa")
	await toca(cena._r_final(0).get_center())
	await ate_o_fim("dificil")
	confere("pontos chegam na tela do fim", await espera(func(): return cena.pontos_fim.contains("pontos: agora")))
	print("fim: ", cena.pontos_fim, " | vencedor ", cena.duelo.vencedor, " | ordens gravadas da outra: ", ordens_a)
	cena.t += 3.0
	await foto("o7_fim")
	var liberado: int = cena.progresso.liberado
	confere("não libera rival da escada", liberado == 1)
	await toca(cena._r_final(0).get_center())
	confere("volta ao online com ranking", await espera(func(): return cena.estado == "online" and cena.rol.fase == "pronto" and cena.rol.melhores.size() >= 1))

	# Mais gente, para o ranking encher
	for i in 9:
		await abre("c%d" % i)
		cena._abre_online()
		cena._entra()
		await espera(func(): return cena.rol.fase == "pronto" and not cena.progresso.conta.is_empty())
		await espera(func(): return cena.rol.fase == "pronto")
		cena._procura_rival()
		await espera(func(): return cena.estado == "jogo")
		await ate_o_fim(["facil", "dificil", "normal"][i % 3])
		await espera(func(): return cena.pontos_fim.contains("pontos: agora") or cena.pontos_fim.begins_with("Contra"))
	await toca(cena._r_final(0).get_center())
	await espera(func(): return cena.rol.fase == "pronto" and cena.rol.melhores.size() >= 8)
	confere("ranking com oito", cena.rol.melhores.size() == 8)
	await foto("o8_ranking")

	# Sem Fim: joga, guarda a onda e aparece no outro ranking
	await toca(cena._r_aba(2).get_center())
	confere("ranking do Sem Fim vazio", await espera(func(): return cena.rol.fase == "pronto" and cena.aba == "semfim" and cena.rol.melhores.is_empty()))
	await toca(cena.R_BUSCA.get_center())
	confere("começa o Sem Fim", cena.duelo.modo == "semfim")
	confere("servidor abriu a partida", await espera(func(): return cena.recibo != ""))
	await create_timer(1.0).timeout
	await adianta(60)
	# Mesa de relíquias aberta segura o relógio da partida
	if await espera(func(): return cena.estado == "escolha", 1.0):
		cena.t += 3.0
		await create_timer(0.8).timeout
		await toca(cena._r_reliquia(0).get_center())
		await espera(func(): return cena.estado == "jogo", 3.0)
	cena.duelo.campos[0].chama = 0
	confere("Sem Fim guardado", await espera(func(): return cena.pontos_fim.contains("no ranking Sem Fim")))
	print("fim: %s | %s | onda %d" % [cena.pontos_fim, cena.estado, cena.duelo.onda])
	await foto("o9_semfim_fim")
	await toca(cena._r_final(2).get_center())
	await toca(cena.R_ONLINE.get_center())
	confere("estou no ranking Sem Fim", await espera(func(): return cena.rol.fase == "pronto" and cena.rol.melhores.size() == 1 and int(cena.rol.eu.get("lugar", 0)) == 1))
	await foto("o10_semfim")
	# Desafio do Dia: o mesmo caminho, no ranking de hoje
	await toca(cena._r_aba(3).get_center())
	confere("ranking do desafio vazio", await espera(func(): return cena.rol.fase == "pronto" and cena.aba == "desafio" and cena.rol.melhores.is_empty()))
	await toca(cena.R_BUSCA.get_center())
	confere("começa o desafio", cena.duelo.modo == "desafio")
	confere("servidor abriu o desafio", await espera(func(): return cena.recibo != ""))
	await create_timer(0.7).timeout
	await adianta(30)
	cena.duelo.campos[0].chama = 0
	confere("desafio guardado", await espera(func(): return cena.pontos_fim.contains("no ranking de hoje")))
	await toca(cena._r_final(2).get_center())
	await toca(cena.R_ONLINE.get_center())
	confere("estou no ranking de hoje", await espera(func(): return cena.rol.fase == "pronto" and cena.rol.melhores.size() == 1 and int(cena.rol.eu.get("lugar", 0)) == 1))
	await foto("o11_desafio")
	await toca(cena._r_aba(0).get_center())
	await espera(func(): return cena.rol.fase == "pronto" and cena.rol.melhores.size() == 8)

	# Desistir conta como derrota
	var antes: int = cena.rol.eu.pontos
	await joga("facil")
	await toca(cena.R_PAUSA.get_center())
	await toca(cena._r_final(2).get_center())
	confere("desistir volta ao online e tira pontos", await espera(func(): return cena.estado == "online" and int(cena.rol.eu.get("pontos", antes)) < antes))

	# Conta que o servidor não conhece mais
	var certo := Rede.endereco
	await espera(func(): return cena.rol.fase == "pronto")
	cena.progresso.conta = {"id": "nao", "chave": "existe"}
	cena._abre_online()
	confere("conta sumida volta ao convite", await espera(func(): return cena.rol.fase == "convite" and cena.progresso.conta.is_empty()))
	cena._entra()
	await espera(func(): return cena.rol.fase == "pronto" and not cena.progresso.conta.is_empty())
	await espera(func(): return cena.rol.fase == "pronto")

	# Internet cai no meio do duelo e na tela
	await joga("facil")
	Rede.endereco = "http://127.0.0.1:9"
	await ate_o_fim("facil")
	confere("sem conexão avisa no fim", await espera(func(): return cena.pontos_fim.begins_with("Sem conexão"), 45.0))
	confere("cinzas ficam mesmo sem conexão", cena.progresso.cinzas > 0)
	await toca(cena._r_final(0).get_center())
	confere("sem conexão avisa na tela", await espera(func(): return cena.rol.fase == "erro", 20.0))
	await foto("o9_sem_conexao")
	Rede.endereco = certo
	await toca(cena.R_BUSCA.get_center())
	confere("tenta de novo e volta", await espera(func(): return cena.rol.fase == "pronto"))
	root.size = Vector2i(844, 390)
	for i in 10:
		await process_frame
	await foto("o10_iphone")
	await toca(cena.R_VOLTAR.get_center())
	confere("Voltar vai ao menu", cena.estado == "menu")
	await foto("o11_menu_iphone")
	Rede.endereco = ""
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("teste_") and f.ends_with("_%d.json" % OS.get_process_id()):
			DirAccess.remove_absolute("user://" + f)
	print("ONLINE: %d erros" % erros)
	quit(1 if erros > 0 else 0)
