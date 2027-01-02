extends Node
## Conta com login e senha: cria, entra, e leva o progresso para o servidor e de volta.
## Quem decide o que mudar no jogo é este arquivo; a janela é jogo/tela_conta.gd.

const Progresso = preload("res://jogo/progresso.gd")
const Rede = preload("res://jogo/rede.gd")
const Tela = preload("res://jogo/tela_conta.gd")
const TelaPc = preload("res://jogo/tela_pc.gd")

## Trocou o progresso inteiro: o jogo precisa abrir o arquivo de novo
signal trocou
signal avisa(texto: String)

var jogo
## Página por cima do jogo no navegador; no app de PC, janela do próprio jogo
var tela = TelaPc.new() if TelaPc.tem() else Tela.new()
## Esta conta vê quantos jogadores o jogo tem
var dono := false
var _ocupado := false
## Quanto falta para a próxima conversa com o servidor
var _falta := 1.0
var _olhar := true
## Entrou, mas ainda não escolheu qual progresso fica
var _chegou := {}


static func tem() -> bool:
	return Rede.tem() and (Tela.tem() or TelaPc.tem())


## Só joga quem tem conta
var obrigatorio := tem()
var _aberta := false
## O servidor caiu e a pessoa entrou assim mesmo: vale até fechar o jogo
var _passou := false
var _saiu := false


func _ready() -> void:
	tela.pediu.connect(_pediu)
	if tela is Node:
		add_child(tela)


func _process(dt: float) -> void:
	var p = jogo.progresso
	if obrigatorio and not _aberta and not _passou and not p.com_login() and jogo._no_menu():
		abre()
		return
	if not p.com_login() or _ocupado or not Rede.tem() or not _chegou.is_empty():
		return
	_falta -= dt
	if _falta <= 0.0 and (p.conta.sujo or (_olhar and jogo._no_menu())):
		sincroniza()


## Voltou para o jogo: pode ter jogado em outro aparelho.
func olha() -> void:
	_olhar = true
	_falta = minf(_falta, 0.5)


## Uma conversa: manda o que mudou aqui ou pergunta se mudou lá.
func sincroniza() -> void:
	if _ocupado:
		return
	_ocupado = true
	_falta = 4.0
	var p = jogo.progresso
	var c: Dictionary = p.conta
	var r: Dictionary
	if c.sujo:
		# Só deixa de estar "sujo" quando o servidor confirma: fechar o jogo no meio não perde nada
		var foi: Dictionary = p.para_conta()
		var texto := JSON.stringify(foi)
		r = await jogo.rede.pede("/conta/guarda", {"id": c.id, "chave": c.chave, "versao": c.versao, "progresso": foi})
		if r.codigo == 200:
			c.versao = int(r.versao)
			if r.get("progresso") is Dictionary:
				# Outro aparelho guardou antes: fica o que andou mais
				if Progresso.avanco(r.progresso) > Progresso.avanco(jogo.progresso.para_conta()) and jogo._no_menu() and is_same(jogo.progresso.conta, c):
					_troca(r.progresso, c)
				else:
					_falta = 0.0
			elif is_same(jogo.progresso.conta, c) and JSON.stringify(jogo.progresso.para_conta()) == texto:
				c.sujo = false
		else:
			_falta = 30.0
	else:
		_olhar = false
		r = await jogo.rede.pede("/conta/puxa", {"id": c.id, "chave": c.chave, "versao": c.versao})
		if r.codigo == 200:
			dono = r.get("dono") == true
			if r.get("progresso") is Dictionary and is_same(jogo.progresso.conta, c):
				if c.sujo or not jogo._no_menu():
					_olhar = true  # começou a jogar enquanto a resposta vinha
				else:
					c.versao = int(r.versao)
					_troca(r.progresso, c)
		elif r.codigo == 0 or r.codigo >= 500:
			_olhar = true
			_falta = 30.0
	if r.codigo in [401, 404] and is_same(jogo.progresso.conta, c):
		_esquece()
		avisa.emit("Você saiu da conta neste aparelho. Entre de novo")
	elif is_same(jogo.progresso.conta, c):
		jogo.progresso.guarda()
	_ocupado = false


func _troca(d: Dictionary, conta: Dictionary) -> void:
	conta.sujo = false
	jogo.progresso.recebe_da_conta(d, conta)
	trocou.emit()


func _esquece() -> void:
	_saiu = true
	jogo.progresso.conta = {}
	dono = false
	jogo.progresso.guarda()


func abre() -> void:
	var p = jogo.progresso
	if not p.com_login():
		_mostra("entra" if _saiu or (not p.tem_jogo() and Tela.ja_e_app()) else "cria", {"obrigatorio": obrigatorio and not _passou})
		return
	var d := {"login": p.conta.login, "recado": "Seu progresso está guardado nesta conta." if not p.conta.sujo else "Seu progresso vai para a conta assim que houver internet."}
	if dono:
		var r: Dictionary = await jogo.rede.pede("/conta/numeros", {"id": p.conta.id, "chave": p.conta.chave})
		if r.codigo == 200:
			d.numeros = [["Contas criadas", str(int(r.contas))], ["Contas novas hoje", str(int(r.novas))], ["Jogaram hoje", str(int(r.hoje))], ["Jogaram em 7 dias", str(int(r.semana))], ["Total de jogadores", str(int(r.online))]]
	_mostra("painel", d)


func _mostra(qual: String, d := {}) -> void:
	_aberta = true
	tela.abre(qual, d)


func _fecha() -> void:
	_aberta = false
	tela.fecha()


## O passo a passo para pôr o jogo na tela do celular.
func ensina_app() -> void:
	var p = jogo.progresso
	_mostra("app", {"login": p.conta.login} if p.com_login() else {})


const ERROS := {0: "Sem conexão com o servidor. Tente de novo.", 403: "Login ou senha errados.", 409: "Este login já tem dono. Escolha outro.", 429: "Muitas tentativas. Espere 10 minutos."}

func _erro(r: Dictionary) -> void:
	tela.erro(ERROS.get(r.codigo, "O servidor não respondeu direito. Tente de novo."), r.codigo == 0 or r.codigo >= 500)


func _pediu(d: Dictionary) -> void:
	var p = jogo.progresso
	match d.get("acao", ""):
		"fechou":
			_aberta = false
		"passa":
			_aberta = false
			_passou = true
		"cria":
			var pede := {"login": d.login, "prova": d.prova, "progresso": p.para_conta()}
			if p.conta.has("id"):
				pede.merge({"id": p.conta.id, "chave": p.conta.chave})
			var r: Dictionary = await jogo.rede.pede("/conta/cria", pede)
			if r.codigo == 401 and pede.has("id"):
				# O jogador antigo do online não existe mais: nasce outro
				pede.erase("id")
				pede.erase("chave")
				r = await jogo.rede.pede("/conta/cria", pede)
			if r.codigo == 429:
				tela.erro("Muita gente criando conta agora. Tente daqui a pouco.", true)
				return
			if r.codigo != 200:
				_erro(r)
				return
			jogo.progresso.conta = {"id": r.id, "chave": r.chave, "login": r.login, "versao": int(r.versao), "sujo": true}
			jogo.progresso.guarda()
			_fecha()
			avisa.emit("Conta criada! Seu progresso está guardado")
		"entra":
			var r: Dictionary = await jogo.rede.pede("/conta/entra", {"login": d.login, "prova": d.prova})
			if r.codigo != 200 or not r.get("progresso") is Dictionary:
				_erro(r)
				return
			_chegou = {"progresso": r.progresso, "conta": {"id": r.id, "chave": r.chave, "login": r.login, "versao": int(r.versao), "sujo": false}}
			dono = r.get("dono") == true
			if Progresso.avanco(p.para_conta()) > Progresso.avanco(r.progresso):
				_mostra("escolhe")
			else:
				_fica("conta")
		"fica":
			_fica(d.get("qual", "conta"))
		"senha":
			var r: Dictionary = await jogo.rede.pede("/conta/senha", {"id": p.conta.id, "chave": p.conta.chave, "prova": d.prova, "nova": d.nova})
			if r.codigo != 200:
				tela.erro("A senha de agora está errada.") if r.codigo == 403 else _erro(r)
				return
			p.conta.chave = r.chave
			p.guarda()
			_fecha()
			avisa.emit("Senha trocada. Os outros aparelhos saíram da conta")
		"sai":
			while _ocupado:
				await get_tree().process_frame
			if p.conta.sujo:
				await sincroniza()
			p = jogo.progresso
			if p.com_login():
				await jogo.rede.pede("/conta/sai", {"id": p.conta.id, "chave": p.conta.chave})
			_esquece()
			_fecha()
			avisa.emit("Você saiu da conta")
		"apaga":
			var r: Dictionary = await jogo.rede.pede("/apaga", {"id": p.conta.id, "chave": p.conta.chave, "prova": d.prova})
			if r.codigo != 200:
				tela.erro("A senha está errada.") if r.codigo == 403 else _erro(r)
				return
			_esquece()
			_saiu = false
			_fecha()
			avisa.emit("Conta apagada")


func _fica(qual: String) -> void:
	if _chegou.is_empty():
		return
	var c: Dictionary = _chegou.conta
	if qual == "aqui":
		c.sujo = true
		jogo.progresso.conta = c
		jogo.progresso.guarda()
	else:
		_troca(_chegou.progresso, c)
	_chegou = {}
	_fecha()
	avisa.emit("Bem-vindo de volta, %s!" % c.login)
