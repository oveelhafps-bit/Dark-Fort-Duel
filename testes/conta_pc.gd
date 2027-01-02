extends "res://testes/conta.gd"
## A janela de conta do app de PC, digitando e clicando, contra o servidor local.
## Rodar: bash testes/roda_online.sh C:/pasta 8794 conta_pc

const TelaPc = preload("res://jogo/tela_pc.gd")


func liga(obriga := false) -> void:
	var tela = TelaPc.new()
	cena.conta.add_child(tela)
	cena.conta.tela = tela
	tela.pediu.connect(cena.conta._pediu)
	cena.conta._passou = false
	cena.conta._aberta = false
	cena.conta.obrigatorio = obriga
	await process_frame


func digita(campo: String, s: String) -> void:
	var c: LineEdit = cena.conta.tela._campos[campo]
	c.grab_focus()
	c.clear()
	for x in s:
		for aperta in [true, false]:
			var ev := InputEventKey.new()
			ev.unicode = x.unicode_at(0)
			ev.pressed = aperta
			Input.parse_input_event(ev)
	await process_frame
	await process_frame


func clica(nome: String) -> void:
	for b in cena.conta.tela._botoes:
		if b.text == nome and b.is_visible_in_tree():
			await process_frame
			await toca(b.get_global_rect().get_center() - cena.position)
			return
	confere("achar o botão " + nome, false)


func recado() -> String:
	return cena.conta.tela._erro.text


func _roda() -> void:
	Rede.endereco = OS.get_cmdline_user_args()[1]
	confere("a prova é a mesma da página", TelaPc.prova("junta.1", "senha teste é") == "27c2a95a436e22fb5d0b58aa53c5204684ed101d199f7c6cdbc7ff1c707d409e")
	confere("versão nova só quando é maior", cena_versao())
	await aparelho("pc_a")
	cena.portao_vivo = true
	await liga(true)
	for i in 3:
		await process_frame
	var tela = cena.conta.tela
	confere("abre sozinha pedindo para entrar", tela.visible and tela.qual in ["entra", "cria"])
	if tela.qual == "entra":
		await clica("Criar conta nova")
	confere("não dá para fechar quando é obrigatória", tela._botoes.all(func(b): return b.text != "Fechar"))
	await foto("pc_cria")
	await toca(Vector2(140, 625))
	confere("o menu atrás da janela não responde", cena.estado == "menu" and cena._portao_t < 0.0 and tela.qual == "cria")
	await digita("login", "Teste PC")
	await clica("Criar conta")
	confere("login com espaço é recusado", recado().contains("3 a 20"))
	await digita("login", "Teste.PC")
	await digita("senha", "curta")
	await clica("Criar conta")
	confere("senha curta é recusada", recado().contains("8 letras"))
	await digita("senha", "senha boa 1")
	await digita("senha2", "senha boa 2")
	await clica("Criar conta")
	confere("senhas diferentes", recado().contains("iguais"))
	await digita("senha2", "senha boa 1")
	await clica("Criar conta")
	confere("criou", await espera(func(): return cena.progresso.com_login()))
	confere("fechou a janela", not tela.visible and cena.progresso.conta.get("login") == "teste.pc")
	cena.progresso.cinzas = 77
	cena.progresso.guarda()
	confere("subiu", await espera(func(): return not cena.progresso.conta.sujo))
	cena.conta.abre()
	await process_frame
	confere("painel da conta", tela.visible and tela.qual == "painel")
	await foto("pc_painel")
	await clica("Trocar senha")
	await digita("antiga", "errada errada")
	await digita("senha", "senha nova 1")
	await digita("senha2", "senha nova 1")
	await clica("Trocar")
	confere("senha de agora errada", await espera(func(): return recado().contains("errada")))
	await digita("antiga", "senha boa 1")
	await clica("Trocar")
	confere("trocou a senha", await espera(func(): return not tela.visible))
	# Outro computador
	await aparelho("pc_b")
	await liga()
	cena.conta.abre()
	tela = cena.conta.tela
	if tela.qual == "cria":
		await clica("Já tenho conta")
	await digita("login", "teste.pc")
	await digita("senha", "senha boa 1")
	await clica("Entrar")
	confere("a senha antiga não entra", await espera(func(): return recado().contains("errados")))
	await digita("senha", "senha nova 1")
	await foto("pc_entra")
	await clica("Entrar")
	confere("entrou e trouxe o progresso", await espera(func(): return cena.progresso.com_login() and cena.progresso.cinzas == 77))
	await clica_painel_apaga()
	confere("apagou", await espera(func(): return not cena.progresso.com_login()))
	fecha()


func clica_painel_apaga() -> void:
	for i in 30:
		await process_frame
	cena.conta.abre()
	await clica("Apagar conta")
	await digita("antiga", "senha nova 1")
	await clica("Apagar para sempre")


func cena_versao() -> bool:
	var A = load("res://jogo/atualiza.gd")
	var bom := '{"versao":13,"pacote":"DarkFortDuel-13.pck","tamanho":50000000,"soma":"%s","motor":"4.8"}' % "ab".repeat(32)
	var ruins := ["", "<html>", "[]", "{}", bom.replace("DarkFortDuel-13", "../outro"), bom.replace("50000000", "5"), bom.replace("abab", "zz"), bom.replace("13,", "\"13\",")]
	return A.le(bom, 12).get("versao") == 13 and A.le(bom, 13).is_empty() and A.le(bom, 14).is_empty() and A.le(bom, 0).is_empty() and ruins.all(func(x): return A.le(x, 12).is_empty())
