extends CanvasLayer
## A janela de cadastro e login do app de PC: as mesmas telas da página (jogo/tela_conta.gd), feitas no próprio jogo.
## A senha é embaralhada aqui do mesmo jeito (PBKDF2), então a conta do celular entra no PC e a do PC entra no celular.

signal pediu(d: Dictionary)

const VOLTAS := 600000
const FUNDO := Color("120f19")
const OURO := Color("ffc46b")
const PAPEL := Color("f3e6cf")

var dados := {}
var qual := ""
var _caixa: PanelContainer
var _fundo: ColorRect
var _dentro: VBoxContainer
var _erro: Label
var _porta: Button
var _campos := {}
var _botoes: Array[Button] = []
var _espera := false
var _forte: Font = load("res://fontes/AlegreyaSans-ExtraBold.ttf")
var _titulo: Font = load("res://fontes/GrenzeGotisch.ttf")


static func tem() -> bool:
	return OS.has_feature("app_pc")


func _ready() -> void:
	layer = 20
	hide()
	_fundo = ColorRect.new()
	_fundo.color = Color(0.016, 0.012, 0.03, 0.74)
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fundo)
	var meio := CenterContainer.new()
	meio.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.add_child(meio)
	_caixa = PanelContainer.new()
	_caixa.custom_minimum_size.x = 560
	_caixa.add_theme_stylebox_override("panel", _estilo(FUNDO, Color(1, 0.75, 0.43, 0.45), 20, 26))
	meio.add_child(_caixa)
	_dentro = VBoxContainer.new()
	_dentro.add_theme_constant_override("separation", 10)
	_caixa.add_child(_dentro)


static func _estilo(cor: Color, borda: Color, canto: int, folga: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(2)
	s.set_corner_radius_all(canto)
	s.set_content_margin_all(folga)
	return s


func _texto(s: String, tam: int, cor: Color, fonte: Font) -> Label:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", fonte)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _campo(nome: String, rotulo: String, senha: bool) -> void:
	_dentro.add_child(_texto(rotulo, 24, PAPEL, _forte))
	var c := LineEdit.new()
	c.secret = senha
	c.max_length = 72 if senha else 20
	c.custom_minimum_size.y = 52
	c.add_theme_font_override("font", _forte)
	c.add_theme_font_size_override("font_size", 26)
	c.add_theme_stylebox_override("normal", _estilo(Color("08070c"), Color(1, 1, 1, 0.24), 12, 10))
	c.add_theme_stylebox_override("focus", _estilo(Color(0, 0, 0, 0), Color("ff9a3c"), 12, 10))
	c.text_submitted.connect(func(_s): _envia())
	_dentro.add_child(c)
	_campos[nome] = c


func _botao(s: String, cor: String, faz: Callable, onde: Node = null) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size.y = 54
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", _forte)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color("ff9c8d") if cor == "perigo" else PAPEL)
	var chapa := Color("c4501a") if cor == "forte" else Color("1b1724")
	var borda := OURO if cor == "forte" else Color(1, 0.35, 0.27, 0.5) if cor == "perigo" else Color(1, 1, 1, 0.24)
	b.add_theme_stylebox_override("normal", _estilo(chapa, borda, 13, 8))
	b.add_theme_stylebox_override("hover", _estilo(chapa.lightened(0.12), OURO, 13, 8))
	b.add_theme_stylebox_override("pressed", _estilo(chapa.darkened(0.2), OURO, 13, 8))
	b.add_theme_stylebox_override("disabled", _estilo(chapa.darkened(0.35), Color(borda, 0.2), 13, 8))
	b.add_theme_stylebox_override("focus", _estilo(Color(0, 0, 0, 0), OURO, 13, 8))
	b.pressed.connect(faz)
	(onde if onde != null else _dentro).add_child(b)
	_botoes.append(b)
	return b


func _linha() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_dentro.add_child(h)
	return h


func _explica(s: String) -> void:
	_dentro.add_child(_texto(s, 22, Color("cdbfa9"), _forte))


func abre(tela: String, d := {}) -> void:
	dados = d
	_mostra(tela)


func aberta() -> bool:
	return visible


func _mostra(tela: String) -> void:
	qual = tela
	_espera = false
	for n in _dentro.get_children():
		_dentro.remove_child(n)
		n.queue_free()
	_campos.clear()
	_botoes.clear()
	_porta = null
	var preso: bool = dados.get("obrigatorio", false)
	var titulos := {"entra": "Entrar na conta", "cria": "Criar conta", "senha": "Trocar senha", "apaga": "Apagar conta", "escolhe": "Qual progresso fica?"}
	_dentro.add_child(_texto(titulos.get(tela, "Conta: %s" % dados.get("login", "")), 46, OURO, _titulo))
	match tela:
		"entra":
			_campo("login", "Login", false)
			_campo("senha", "Senha", true)
		"cria":
			_explica(("Crie sua conta para jogar, é rápido. Ela guarda" if preso else "Guarda") + " seu progresso e leva para qualquer aparelho. Anote a senha, porque sem ela não dá para recuperar a conta.")
			_campo("login", "Login (3 a 20 letras ou números)", false)
			_campo("senha", "Senha (8 letras ou mais)", true)
			_campo("senha2", "Repita a senha", true)
		"senha":
			_campo("antiga", "Senha de agora", true)
			_campo("senha", "Senha nova (8 letras ou mais)", true)
			_campo("senha2", "Repita a senha nova", true)
		"apaga":
			_explica("Apaga a conta, os pontos e o lugar no ranking. Não tem volta. O progresso continua só neste aparelho.")
			_campo("antiga", "Senha", true)
		"escolhe":
			_explica("Este aparelho está mais adiantado do que a conta. O outro progresso será trocado.")
		"painel":
			_explica(dados.get("recado", ""))
			for par in dados.get("numeros", []):
				var h := _linha()
				var a := _texto(par[0], 24, Color("cdbfa9"), _forte)
				a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				h.add_child(a)
				var b := _texto(par[1], 24, OURO, _forte)
				b.autowrap_mode = TextServer.AUTOWRAP_OFF
				h.add_child(b)
	_erro = _texto("", 22, Color("ff9c8d"), _forte)
	_erro.hide()
	_dentro.add_child(_erro)
	match tela:
		"entra":
			_botao("Entrar", "forte", _envia)
			_botao("Criar conta nova", "", _mostra.bind("cria"))
		"cria":
			_botao("Criar conta", "forte", _envia)
			_botao("Já tenho conta", "", _mostra.bind("entra"))
		"senha":
			_botao("Trocar", "forte", _envia)
			_botao("Voltar", "", _mostra.bind("painel"))
		"apaga":
			_botao("Apagar para sempre", "perigo", _envia)
			_botao("Voltar", "", _mostra.bind("painel"))
		"escolhe":
			_botao("O deste aparelho", "forte", _manda.bind({"acao": "fica", "qual": "aqui"}))
			_botao("O da conta", "", _manda.bind({"acao": "fica", "qual": "conta"}))
		"painel":
			var h := _linha()
			_botao("Trocar senha", "", _mostra.bind("senha"), h)
			_botao("Sair da conta", "", _manda.bind({"acao": "sai"}), h)
			_botao("Apagar conta", "perigo", _mostra.bind("apaga"))
	if preso:
		_porta = _botao("Jogar sem conta desta vez", "", func():
			fecha()
			pediu.emit({"acao": "passa"}))
		_porta.hide()
	elif tela != "escolhe":
		_botao("Fechar", "", func():
			fecha()
			pediu.emit({"acao": "fechou"}))
	show()
	_caixa.reset_size()
	if not _campos.is_empty():
		_campos.values()[0].grab_focus()


func _trava(sim: bool) -> void:
	_espera = sim
	for b in _botoes:
		b.disabled = sim
	for c in _campos.values():
		c.editable = not sim


func _manda(d: Dictionary) -> void:
	erro("")
	_trava(true)
	pediu.emit(d)


func _envia() -> void:
	if _espera:
		return
	var v := {}
	for k in _campos:
		v[k] = _campos[k].text
	if v.has("login"):
		v.login = v.login.strip_edges().to_lower()
		var r := RegEx.create_from_string("^[a-z0-9._-]{3,20}$")
		if r.search(v.login) == null:
			return erro("O login precisa de 3 a 20 letras sem acento, números, ponto ou traço.")
	if qual != "entra" and v.has("senha") and v.senha.length() < 8:
		return erro("A senha precisa de 8 letras ou mais.")
	if v.has("senha2") and v.senha != v.senha2:
		return erro("As duas senhas não são iguais.")
	if v.get("senha", "-") == "" or v.get("antiga", "-") == "":
		return erro("Escreva a senha.")
	erro("")
	_trava(true)
	var tela := qual
	var login: String = v.get("login", dados.get("login", ""))
	var provas := {}
	for k in ["antiga", "senha"]:
		if v.has(k):
			var conta := Thread.new()
			conta.start(prova.bind(login, v[k]))
			while conta.is_alive():
				await get_tree().process_frame
			provas[k] = conta.wait_to_finish()
	match tela:
		"entra", "cria": pediu.emit({"acao": tela, "login": login, "prova": provas.senha})
		"senha": pediu.emit({"acao": "senha", "prova": provas.antiga, "nova": provas.senha})
		"apaga": pediu.emit({"acao": "apaga", "prova": provas.antiga})


## PBKDF2-SHA256, igual ao crypto.subtle da página. Leva perto de 1 segundo, por isso corre fora da tela.
static func prova(login: String, senha: String) -> String:
	var c := Crypto.new()
	var chave := senha.to_utf8_buffer()
	var u := ("dark-fort-duel/" + login).to_utf8_buffer()
	u.append_array([0, 0, 0, 1])
	u = c.hmac_digest(HashingContext.HASH_SHA256, chave, u)
	var s := [u.decode_s64(0), u.decode_s64(8), u.decode_s64(16), u.decode_s64(24)]
	var a: int = s[0]
	var b: int = s[1]
	var d: int = s[2]
	var e: int = s[3]
	for i in VOLTAS - 1:
		u = c.hmac_digest(HashingContext.HASH_SHA256, chave, u)
		a ^= u.decode_s64(0)
		b ^= u.decode_s64(8)
		d ^= u.decode_s64(16)
		e ^= u.decode_s64(24)
	for i in 4:
		u.encode_s64(i * 8, [a, b, d, e][i])
	return u.hex_encode()


func erro(s: String, caiu := false) -> void:
	_erro.text = s
	_erro.visible = s != ""
	_trava(false)
	# O servidor falhou, e não a pessoa: ninguém fica sem jogar por isso
	if _porta != null and caiu:
		_porta.show()


func fecha() -> void:
	hide()
	_campos.clear()
