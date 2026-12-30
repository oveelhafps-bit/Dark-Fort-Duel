extends "res://testes/fotos_modos.gd"
## Conta com login e senha contra o servidor local: criar, entrar em outro aparelho, guardar, conflito, senha e apagar.
## Rodar: bash testes/roda_online.sh C:/pasta 8793 conta   (a janela em si só existe no navegador)

const PROVA := "aa"
var tela_disse := ""

class TelaFalsa extends "res://jogo/tela_conta.gd":
	var aberta := ""
	var disse := ""
	var dados := {}
	func abre(qual: String, d := {}) -> void:
		aberta = qual
		disse = ""
		dados = d
	var caiu := false
	func erro(s: String, c := false) -> void:
		disse = s
		caiu = c
	func fecha() -> void:
		aberta = ""


func aparelho(nome: String) -> void:
	if cena != null:
		cena.queue_free()
		await process_frame
	Progresso.arquivo = "user://teste_conta_%s_%d.json" % [nome, OS.get_process_id()]
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.som.set_process(false)
	cena.conta.tela = TelaFalsa.new()
	cena.conta.obrigatorio = false


func espera(f: Callable) -> bool:
	var ate := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < ate:
		if f.call():
			return true
		await process_frame
	return false


func _roda() -> void:
	Rede.endereco = OS.get_cmdline_user_args()[1]
	await aparelho("a")
	cena.progresso.liberado = 5
	cena.progresso.cinzas = 120
	cena.progresso.guarda()
	cena.conta.abre()
	confere("quem já jogou é convidado a criar", cena.conta.tela.aberta == "cria")
	await cena.conta._pediu({"acao": "cria", "login": "teste.um", "prova": PROVA.repeat(32)})
	confere("criou", cena.progresso.com_login() and cena.conta.tela.aberta == "")
	confere("subiu", await espera(func(): return not cena.progresso.conta.sujo))
	cena.progresso.sons.musica = 0.5
	cena.progresso.guarda()
	confere("volume não vai para a conta", not cena.progresso.conta.sujo)
	cena.conta.abre()
	confere("painel", cena.conta.tela.aberta == "painel" and not cena.conta.tela.dados.has("numeros"))
	var conta_a: String = Progresso.arquivo
	# Outro aparelho, zerado
	await aparelho("b")
	cena.conta.abre()
	confere("aparelho novo é convidado a entrar", cena.conta.tela.aberta == "entra")
	await cena.conta._pediu({"acao": "entra", "login": "teste.um", "prova": "bb".repeat(32)})
	confere("senha errada", cena.conta.tela.disse.contains("errados") and not cena.progresso.com_login())
	await cena.conta._pediu({"acao": "cria", "login": "teste.um", "prova": PROVA.repeat(32)})
	confere("login repetido", cena.conta.tela.disse.contains("já tem dono"))
	await cena.conta._pediu({"acao": "entra", "login": "teste.um", "prova": PROVA.repeat(32)})
	confere("o progresso veio", cena.progresso.liberado == 5 and cena.progresso.cinzas == 120 and cena.numero == 5)
	confere("o volume é de cada aparelho", cena.progresso.sons.musica == 1.0)
	cena.progresso.fecha(5, 0, 10)
	confere("venceu e subiu", cena.progresso.conta.sujo and await espera(func(): return not cena.progresso.conta.sujo))
	var tem: int = cena.progresso.cinzas
	var conta_b: String = Progresso.arquivo
	# O primeiro aparelho abre de novo
	await aparelho("a")
	confere("o outro aparelho recebe ao abrir", await espera(func(): return cena.progresso.liberado == 6 and cena.progresso.cinzas == tem))
	# Os dois jogam sem internet: fica o que andou mais
	var certo := Rede.endereco
	Rede.endereco = "http://127.0.0.1:1"
	cena.progresso.cinzas += 900
	cena.progresso.guarda()
	await cena.conta.sincroniza()
	confere("sem internet fica marcado", cena.progresso.conta.sujo)
	await aparelho("b")
	Rede.endereco = certo
	cena.progresso.cinzas += 5
	cena.progresso.guarda()
	await espera(func(): return not cena.progresso.conta.sujo)
	await aparelho("a")
	confere("conflito: fica o mais adiantado", await espera(func(): return not cena.progresso.conta.sujo) and cena.progresso.cinzas == tem + 900)
	await aparelho("b")
	confere("e chega no outro", await espera(func(): return cena.progresso.cinzas == tem + 900))
	cena._recomeca()
	confere("recomeçar vale na conta", await espera(func(): return not cena.progresso.conta.sujo) and cena.progresso.liberado == 1)
	# Aparelho mais adiantado que a conta: a pessoa escolhe
	await aparelho("c")
	cena.progresso.liberado = 4
	cena.progresso.guarda()
	await cena.conta._pediu({"acao": "entra", "login": "teste.um", "prova": PROVA.repeat(32)})
	confere("pergunta qual fica", cena.conta.tela.aberta == "escolhe" and not cena.progresso.com_login())
	cena.conta._pediu({"acao": "fica", "qual": "aqui"})
	confere("ficou o daqui", await espera(func(): return not cena.progresso.conta.sujo) and cena.progresso.liberado == 4)
	# O ranking continua funcionando com a conta
	cena._abre_online()
	confere("online com a conta", await espera(func(): return cena.rol.fase == "pronto"))
	cena._volta()
	await cena.conta._pediu({"acao": "senha", "prova": PROVA.repeat(32), "nova": "cc".repeat(32)})
	confere("trocou a senha", cena.conta.tela.aberta == "" and cena.conta.tela.disse == "")
	var conta_c: String = Progresso.arquivo
	await aparelho("b")
	confere("o outro aparelho sai", await espera(func(): return not cena.progresso.com_login()) and cena.aviso.contains("Entre de novo"))
	await aparelho("c")
	await cena.conta._pediu({"acao": "sai"})
	confere("sair deixa o jogo no aparelho", cena.progresso.conta.is_empty() and cena.progresso.liberado == 4)
	await cena.conta._pediu({"acao": "entra", "login": "teste.um", "prova": "cc".repeat(32)})
	confere("entrou de novo", cena.progresso.com_login())
	await cena.conta._pediu({"acao": "apaga", "prova": PROVA.repeat(32)})
	confere("apagar pede a senha certa", cena.conta.tela.disse.contains("errada") and cena.progresso.com_login())
	await cena.conta._pediu({"acao": "apaga", "prova": "cc".repeat(32)})
	confere("apagou", cena.progresso.conta.is_empty())
	await cena.conta._pediu({"acao": "entra", "login": "teste.um", "prova": "cc".repeat(32)})
	confere("a conta não existe mais", cena.conta.tela.disse.contains("errados"))
	# Conta obrigatória: a janela aparece sozinha no menu e só some com a conta
	await aparelho("d")
	cena.conta.obrigatorio = true
	await process_frame
	await process_frame
	confere("pede a conta ao abrir", cena.conta.tela.aberta != "" and cena.conta.tela.dados.obrigatorio)
	Rede.endereco = "http://127.0.0.1:1"
	await cena.conta._pediu({"acao": "cria", "login": "teste.dois", "prova": PROVA.repeat(32)})
	confere("servidor caído libera a saída", cena.conta.tela.disse.contains("Sem conexão") and cena.conta.tela.caiu)
	Rede.endereco = certo
	await cena.conta._pediu({"acao": "cria", "login": "teste.dois", "prova": PROVA.repeat(32)})
	await process_frame
	await process_frame
	confere("com a conta não pede mais", cena.conta.tela.aberta == "")
	await cena.conta._pediu({"acao": "sai"})
	await process_frame
	await process_frame
	confere("saiu: pede para entrar", cena.conta.tela.aberta == "entra")
	cena.comeca(1)
	cena.conta.tela.aberta = ""
	cena.conta._aberta = false
	await process_frame
	confere("não aparece no meio da luta", cena.conta.tela.aberta == "")
	DirAccess.remove_absolute(Progresso.arquivo)
	for a in [conta_a, conta_b, conta_c]:
		DirAccess.remove_absolute(a)
	fecha()
