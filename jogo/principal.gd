extends Node2D
## A tela: menu, partida e fim. As regras ficam em res://regras; aqui só se desenha e se toca.

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Guerra = preload("res://regras/guerra.gd")
const SemFim = preload("res://regras/semfim.gd")
const Torre = preload("res://regras/torre.gd")
const Desafio = preload("res://regras/desafio.gd")
const Campo = preload("res://regras/campo.gd")
const A = preload("res://jogo/desenho.gd")
const Partida3D = preload("res://jogo/partida3d.gd")

const Som = preload("res://jogo/som.gd")
const Progresso = preload("res://jogo/progresso.gd")
const Rede = preload("res://jogo/rede.gd")
const Discord = preload("res://jogo/discord.gd")
const Conta = preload("res://jogo/conta.gd")
const Ficha = preload("res://jogo/ficha.gd")
const Atualiza = preload("res://jogo/atualiza.gd")
const Gravacao = preload("res://regras/gravacao.gd")

const PAPEL := Color("e9dfc8")
const APAGADO := Color("a39d92")
const PAINEL := Color(0.075, 0.08, 0.105, 0.94)
const BORDA := Color("4d4439")
const VERMELHO := Color("e0563f")
const FERRO_ESCURO := Color("3a3f4a")

var raio_poder: Array[float] = [58.0, 58.0]
## O aro de ferro em volta da pintura, em vezes o raio do botão
var aro_magia := 1.40
const PINTURA_HEROI := {"guardiao": "heroi", "arqueira": "varqueira", "mago": "vmago"}
## O painel da partida não tem fundo: as peças ficam presas às bordas da tela, em qualquer formato.
## "lado" é quanto o grupo da direita anda para a borda; "topo", quanto o de cima sobe; "esquerda", onde a tela começa.
var lado := 0.0
var topo := 0.0
var esquerda := 0.0
## Botão do rival: nome, chama e a troca de campo
var R_RIVAL := Rect2()
var R_GOLPE := Vector2()
var R_MURALHA := Vector2()
var R_PAUSA := Rect2()
var R_VELOCIDADE := Rect2()
var baixo := 720.0

var duelo: Duelo
var numero := 1
## O herói aberto na tela do treino, e o que ele aprendeu na partida que acabou
var aluno := "guardiao"
var licao := {}
## Os testes que adiantam o relógio desligam a escolha das relíquias
var reliquias := true
var rival := {}
var ganho := {}
var estado := "menu"  # menu, forja, online, missoes, modos, herois, treino, jogo, escolha, pausa, fim
var progresso: Progresso
var som: Som
var rede: Rede
var conta: Conta
## O que a tela Online mostra. "fase": convite, espera, pronto ou erro
var rol := {"fase": "convite", "eu": {}, "melhores": [], "texto": ""}
## A partida de agora é online? "bilhete" é o recibo que o servidor deu para ela.
var online := false
var bilhete := ""
## Recibo da partida Sem Fim no servidor ("" sem conta ou sem conexão) e qual ranking a tela Online mostra
var recibo := ""
var aba := "duelos"
## Pontos do duelo que acabou: texto pronto para a tela do fim
var pontos_fim := ""
## Quantas missões do dia a partida que acabou completou
var missoes_fim := 0
var _pedido := 0
## Resultado ainda a caminho do servidor: ranking e duelo novo esperam por ele
var _mandando := false
var numeros: Array[Dictionary] = []
var ferida := 0.0
var toque_p := Vector2.ZERO
var toque_t := 0.0
var contas := {}
var dadas := {}
var acumulado := 0.0
var velocidade := 1
var t := 0.0
var menu_lugar := -1
## Que campo está na tela: 0 o seu, 1 o do rival. "vendo_t" é quanto falta para voltar sozinho.
var vendo := 0
var vendo_t := 0.0
var alarme := 0.0
var mirando := false
var recuos := {}
var efeitos: Array[Dictionary] = []
var tremor := 0.0
var aviso := ""
var aviso_t := 0.0
## Item lendário (nível 10): a explicação aberta no alto da Forja, e a carta que acabou de virar
const LAVA := Color(1.0, 0.56, 0.28)
var conta_i := 0

## ---------- movimento do menu ----------
## Ponta do cursor no PC (longe de tudo no celular), e para onde a pintura "olha"
var rato := Vector2(-9999, -9999)
var olhar := Vector2.ZERO
var no_celular := false
## App de PC (Windows). Os testes ligam à mão para ver os botões dele
var no_app := OS.has_feature("app_pc")
## A peça embaixo do cursor cresce um pouco; a que ele deixou volta devagar
var _sobre := [Vector2(-1, -1), 0.0]
var _solta := [Vector2(-1, -1), 0.0]
## Galeria que desliza, e cinzas que correm até o número certo
var gal_x := 0.0
var cinzas_v := -1.0
var fagulhas: Array[Dictionary] = []
## O portão de ferro: fecha, a luta é montada atrás dele, e abre
const PORTAO_FECHA := 0.30
const PORTAO_ABRE := 0.75
var portao: Node2D
## Os testes dirigem o jogo por fora e não esperam o portão
var portao_vivo := true
var _portao_t := -1.0
var _portao_faz := Callable()
var _portao_abrindo := false

func _pelo_portao(faz: Callable) -> void:
	if not portao_vivo:
		faz.call()
		return
	_portao_faz = faz
	_portao_t = 0.0
	_portao_abrindo = false


func _anda_portao(dt: float) -> void:
	if _portao_t < 0.0:
		return
	_portao_t += minf(dt, 0.034)
	if not _portao_abrindo and _portao_t >= PORTAO_FECHA + 0.05:
		_portao_abrindo = true
		_portao_t = 0.0
		_portao_faz.call()
		_portao_faz = Callable()
		som.toca("muralha", 0.0)
		tremor = 7.0
	elif _portao_abrindo and _portao_t >= PORTAO_ABRE + 0.10:
		_portao_t = -1.0
	portao.queue_redraw()


func _desenha_portao() -> void:
	if _portao_t < 0.0:
		return
	var tela := get_viewport_rect().size
	var k := 0.0
	if _portao_abrindo:
		var a := clampf((_portao_t - 0.10) / PORTAO_ABRE, 0.0, 1.0)
		k = 1.0 - a * a * (3.0 - 2.0 * a)
	else:
		var f := clampf(_portao_t / PORTAO_FECHA, 0.0, 1.0)
		k = f * f * f
	var tx := _peca("portao.jpg")
	var tam := tx.get_size()
	var meia := Vector2(tela.x / 2.0, tela.y)
	# Cada folha mostra metade da pintura, na proporção certa
	var e := maxf(meia.x / (tam.x / 2.0), meia.y / tam.y)
	var parte := meia / e
	var y := (tam.y - parte.y) / 2.0
	var anda := meia.x * (1.0 - k)
	var org := -position
	portao.draw_rect(Rect2(org, tela), Color(0, 0, 0, 0.55 * k))
	portao.draw_texture_rect_region(tx, Rect2(org + Vector2(-anda, 0), meia), Rect2(tam.x / 2.0 - parte.x, y, parte.x, parte.y))
	portao.draw_texture_rect_region(tx, Rect2(org + Vector2(meia.x + anda, 0), meia), Rect2(tam.x / 2.0, y, parte.x, parte.y))
	# Fogo que passa pela fresta
	var luz := (1.0 - k) * clampf(k * 3.0, 0.0, 1.0)
	for s in [-1.0, 1.0]:
		var x: float = org.x + meia.x + s * anda
		portao.draw_polygon(PackedVector2Array([Vector2(x, org.y), Vector2(x + s * 90.0, org.y), Vector2(x + s * 90.0, org.y + tela.y), Vector2(x, org.y + tela.y)]),
			PackedColorArray([Color(1, 0.45, 0.12, 0.75 * luz), Color(1, 0.3, 0.05, 0), Color(1, 0.3, 0.05, 0), Color(1, 0.45, 0.12, 0.75 * luz)]))


## Peça do menu que chega de baixo, uma depois da outra.
func _chega(r: Rect2, i: int) -> Rect2:
	r.position.y += 70.0 * (1.0 - _surge(i))
	return r


const _FUNDURA := {"menu": 0, "treino": 2, "b_torres": 2, "b_arma": 2, "b_selo": 2, "build": 1}

func _move_menu(dt: float) -> void:
	_sobre[1] = minf(_sobre[1] + dt * 9.0, 1.0)
	_solta[1] = maxf(_solta[1] - dt * 7.0, 0.0)
	var alvo := Vector2(sin(t * 0.37), sin(t * 0.29 + 1.0) * 0.7) * 0.75
	if rato.x > -9000.0:
		var tela := get_viewport_rect().size
		alvo = ((rato + position) / tela * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	olhar = olhar.lerp(alvo, 1.0 - exp(-dt * 3.5))
	gal_x = lerpf(gal_x, float(_primeiro()), 1.0 - exp(-dt * 11.0))
	if cinzas_v < 0.0:
		cinzas_v = progresso.cinzas
	cinzas_v = move_toward(cinzas_v, progresso.cinzas, maxf(absf(cinzas_v - progresso.cinzas) * 7.0, 20.0) * dt)
	for f in fagulhas:
		f.t += dt
		f.p += f.v * dt
		f.v.y -= 26.0 * dt
	fagulhas = fagulhas.filter(func(f): return f.t < 0.7)
	if not _no_menu():
		hud.position = Vector2.ZERO
		hud.modulate.a = 1.0
		return
	fundo.material.set_shader_parameter("olhar", olhar)
	# A tela que entra desliza um pouco e acende; indo para a frente vem da direita, voltando vem da esquerda
	var k := clampf((t - entrou) / 0.26, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	hud.position.x = _sentido * 46.0 * (1.0 - k)
	hud.modulate.a = k
	if estado == "menu":
		var s := _surge(0)
		logo.pivot_offset = logo.size / 2.0
		logo.scale = Vector2.ONE * (0.80 + 0.20 * s) * (1.0 + 0.008 * sin(t * 1.1))
		logo.position = Vector2(coluna() - 8, -6) + Vector2(-olhar.x * 5.0, -olhar.y * 3.0 + 2.5 * sin(t * 0.9) - 40.0 * (1.0 - s))
		logo.modulate.a = k

var _sentido := 0.0


func _solta_fagulha(p: Vector2, n: int, forca: float) -> void:
	for i in n:
		if fagulhas.size() < 40:
			fagulhas.append({"p": p, "v": Vector2.from_angle(randf() * TAU) * randf() * forca + Vector2(0, -12), "t": randf() * 0.2, "r": randf_range(0.7, 1.5)})


func _desenha_fagulhas() -> void:
	for f in fagulhas:
		var a: float = 1.0 - f.t / 0.7
		A.brilho(hud, f.p, 9.0 * f.r, Color(1.0, 0.45, 0.12, 0.8 * a))
		hud.draw_circle(f.p, 1.5 * f.r * a + 0.3, Color(1.0, 0.85, 0.55, a))


var conta_t := 0.0
var dourou_i := -1
var dourou_t := 0.0
## A faixa do rival entrando em campo: quem é e quanto tempo falta para sumir
var entrada := {}
const ENTRADA_DURA := 4.0
## A queda do rival passa em câmera lenta
var lento_t := 0.0
var clarao_t := 0.0
var clarao_cor := Color.WHITE
const LENTO_DURA := 1.1
var espada_t := 0.0
var heroi_lado := 1.0
var em_pe := false

var cena: Partida3D
var logo: TextureRect
## Pinturas de tela cheia (arte/menu/tela_*.jpg): a de agora e a que está saindo
var pintura := ""
var pintura_antes := ""
var pintura_t := 1.0
var mundo: Node2D
var hud: Node2D
var fundo: Node2D
## Quando a tela de agora entrou, para as peças chegarem em sequência
var entrou := 0.0
var estado_antes := ""
var f_titulo: Font
var f_texto: Font
var f_forte: Font



## A flecha de aço no lugar da seta (ponta em 8, 8). É o cursor do sistema, que não atrasa; no celular não existe.
var _cursores := {}

func _poe_cursor(apertado := false) -> void:
	if no_celular:
		return
	var qual := "cursor_aperta" if apertado else "cursor"
	if not _cursores.has(qual):
		_cursores[qual] = load("res://arte/menu/%s.png" % qual)
	Input.set_custom_mouse_cursor(_cursores[qual], Input.CURSOR_ARROW, Vector2(8, 8))


func _ready() -> void:
	f_titulo = _fonte("GrenzeGotisch")
	f_texto = _fonte("AlegreyaSans-Bold")
	f_forte = _fonte("AlegreyaSans-ExtraBold")
	progresso = Progresso.new()
	numero = progresso.liberado
	_poe_cursor.call_deferred()
	som = Som.new()
	add_child(som)
	som.ajusta(progresso.sons)
	rede = Rede.new()
	add_child(rede)
	conta = Conta.new()
	conta.jogo = self
	conta.trocou.connect(_abre_progresso)
	conta.avisa.connect(func(s): _avisa(s, 4.0))
	add_child(conta)
	if Conta.tem() and not Conta.Tela.ja_e_app():
		if OS.has_feature("web_ios") or OS.has_feature("web_android"):
			convite = "Virar app"
		elif OS.has_feature("web_windows"):
			convite = "App de PC"
	if OS.has_feature("app_pc"):
		DisplayServer.window_set_min_size(Vector2i(960, 540))
		if Discord.tem():
			discord = Discord.new()
			add_child(discord)
		atualiza = Atualiza.new()
		add_child(atualiza)
	cena = Partida3D.new()
	cena.mapa = D.mapa_do_duelo(numero)
	mundo = Node2D.new()
	fundo = Node2D.new()
	fundo.material = ShaderMaterial.new()
	fundo.material.shader = load("res://jogo/fundo.gdshader")
	fundo.material.set_shader_parameter("ruido", load("res://arte/cena/ruido.png"))
	no_celular = OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")
	portao_vivo = get_tree().get_script() == null
	hud = Node2D.new()
	for n in [cena, mundo, fundo, hud]:
		add_child(n)
	_jeito_do_aparelho()
	logo = TextureRect.new()
	logo.texture = load("res://arte/menu/logo.png")
	logo.material = ShaderMaterial.new()
	logo.material.shader = load("res://jogo/logo.gdshader")
	logo.material.set_shader_parameter("ruido", load("res://arte/cena/ruido.png"))
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.size = Vector2(274, 281)
	add_child(logo)
	portao = Node2D.new()
	add_child(portao)
	portao.draw.connect(_desenha_portao)
	_peca("portao.jpg")  # já na memória: o portão não pode engasgar
	gal_x = _primeiro()
	_pinta(_retrato(numero))
	pintura_t = 1.0
	pintura_antes = pintura
	mundo.draw.connect(_desenha_mundo)
	hud.draw.connect(_desenha_hud)
	fundo.draw.connect(_desenha_fundo)
	get_viewport().size_changed.connect(_ajusta)
	_ajusta()
	_enche_fila()
	_prepara_demo()
	if OS.has_feature("web"):
		# A tela de carregando (pagina/casca_base.html) só sai quando o menu já foi desenhado
		for i in 3:
			await get_tree().process_frame
		JavaScriptBridge.eval("window.dfdPronto&&window.dfdPronto()", true)


func _fonte(parte: String) -> Font:
	for a in ResourceLoader.list_directory("res://fontes"):
		if a.begins_with(parte) and a.ends_with(".ttf"):
			# Algarismos todos da mesma altura
			var v := FontVariation.new()
			v.base_font = load("res://fontes/" + a)
			# O espaço destas letras é estreito: as palavras grudavam em tamanho de celular
			v.spacing_space = 3
			v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
			return v
	push_warning("Fonte não encontrada: " + parte)
	return ThemeDB.fallback_font


func _ajusta() -> void:
	var v := get_viewport_rect().size
	em_pe = v.y > v.x
	cena.visible = not em_pe
	cena.ajusta(v.y)
	if em_pe and estado == "jogo":
		estado = "pausa"
	position = Vector2(maxf(v.x - 1280.0, 0) / 2.0, maxf(v.y - 720.0, 0) / 2.0).round()
	# Celular comprido: deixa livre o recorte da câmera
	var folga := minf(position.x, maxf(44.0, _recorte() * v.y))
	lado = position.x - folga
	esquerda = -position.x + folga
	topo = -position.y
	baixo = 720.0 + position.y
	logo.position = Vector2(coluna() - 8, -6)
	R_PAUSA = Rect2(1222 + lado, 8 + topo, 48, 48)
	R_VELOCIDADE = Rect2(1168 + lado, 8 + topo, 48, 48)
	R_RIVAL = Rect2(872 + lado, 8 + topo, 288, 50)
	R_GOLPE = Vector2(1062 + lado, baixo - 112)
	R_MURALHA = Vector2(1206 + lado, baixo - 112)


## Quanto da altura da tela o recorte da câmera come de cada lado (iPhone deitado: perto de 0,14).
static var recorte := 0.0

func _recorte() -> float:
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("(()=>{const e=document.createElement('div');e.style.cssText='position:fixed;visibility:hidden;padding-left:env(safe-area-inset-left);padding-right:env(safe-area-inset-right)';document.body.append(e);const s=getComputedStyle(e);const m=Math.max(parseFloat(s.paddingLeft)||0,parseFloat(s.paddingRight)||0);e.remove();return m/Math.max(innerHeight,1)})()", true)
		return clampf(float(q), 0.0, 0.25) if q is float or q is int else 0.0
	return recorte


## No menu a partida fica parada: quem aparece é a pintura do mapa escolhido.
func _prepara_demo() -> void:
	duelo = Duelo.new(cena.mapa)
	_limpa()


## O dia de hoje no Desafio
func _hoje() -> int:
	return D.dia_de(Time.get_unix_time_from_system())


## Quantas vezes a fase em jogo já tinha sido vencida: cada repetição volta mais difícil
var vez := 0

## "qual" é o modo: duelo, guerra (os dois castelos no mesmo campo), ou um dos de castelo só (sem rival): semfim, torre e desafio.
func comeca(n: int, qual := "duelo") -> void:
	online = false
	preparo = ""
	_escolhe(n)
	vez = progresso.vezes(numero) if qual == "duelo" else 0
	rival = D.rival_do_duelo(numero, progresso.evolucao(), vez)
	recibo = ""
	pontos_fim = ""
	match qual:
		"guerra": duelo = Guerra.new()
		"semfim": duelo = SemFim.new(D.JOGAVEIS.pick_random(), randi())
		"torre": duelo = Torre.new(D.JOGAVEIS.pick_random(), randi())
		"desafio": duelo = Desafio.new(_hoje())
		_: duelo = Duelo.new(rival.mapa)
	if qual != "desafio":  # nele, todo mundo joga igual
		duelo.campos[0].poe_forja(progresso.forja)
		duelo.campos[0].poe_heroi(progresso.heroi)
		duelo.campos[0].poe_treino(progresso.treino_de(progresso.heroi)[0], progresso.treino[progresso.heroi].dons)
		if progresso.tem_build():
			duelo.campos[0].poe_build(progresso.build().torres, progresso.build().arma, progresso.build().selo)
	if qual == "torre":
		duelo.evoluiu = progresso.evolucao()
	if duelo.sozinho:
		rival = {}
	else:
		duelo.poe_rival(1, rival, randi())
		duelo.crescente = true
	duelo.liga_reliquias(reliquias, reliquias and not duelo.sozinho and numero >= D.RELIQUIA_RIVAL, duelo.dia if qual == "desafio" else randi())
	estado = "jogo"
	_enche_fila()
	_limpa()
	som.fala("comeca", 0.8)
	cena.tamanho = duelo.campos[0].regra.get("grande", 1.0)
	dadas.clear()
	cena.traz_chefe(_proximo_chefe())  # carrega já, para não engasgar na hora da luta
	if qual == "guerra":
		_avisa("As tropas brigam no meio. Construa torres e mande reforço!", 5.5)
		return
	if qual == "semfim":
		_avisa("%s: aguente o máximo de ondas que puder!" % D.TODOS[duelo.mapa].nome, 5.5)
		_abre_semfim()
		return
	if qual == "torre":
		_avisa("Derrube os dez reis. A chama do castelo não volta!", 5.5)
		return
	if qual == "desafio":
		_avisa("Hoje: %s. %s" % [duelo.regra.nome, duelo.regra.dica], 7.0)
		_abre_semfim()
		return
	_avisa(("" if numero == 1 else D.TODOS[rival.mapa].nome + ": ") + "toque num círculo de pedra e construa uma torre", 5.0)
	aviso = aviso[0].to_upper() + aviso.substr(1)


## O chefe que ainda vai entrar no seu campo.
func _proximo_chefe() -> String:
	return duelo.proximo_chefe() if duelo.sozinho else duelo.chefe_de(0)


## Avisa o servidor que uma partida do Sem Fim ou do Desafio começou. Sem conta ou sem conexão, vale só o recorde do aparelho.
func _abre_semfim() -> void:
	if progresso.conta.is_empty() or not Rede.tem():
		return
	var esta := duelo
	# A anterior ainda está sendo guardada: abrir outra antes jogaria fora o recibo dela
	while _mandando:
		await get_tree().process_frame
	if duelo != esta:
		return
	var r := await rede.pede("/%s/abre" % esta.modo, _com_conta({"dia": esta.dia} if esta.modo == "desafio" else {}))
	if duelo == esta and r.codigo == 200 and r.get("bilhete") is String:
		recibo = r.bilhete


## Manda a onda a que você chegou. Tenta três vezes.
func _fecha_semfim(onda: int, mortes: int) -> void:
	if not Rede.tem():
		return
	if progresso.conta.is_empty():
		pontos_fim = "Entre no Online para aparecer no ranking"
		return
	if recibo == "":
		pontos_fim = "Sem conexão: esta não foi para o ranking"
		return
	var esta := duelo
	var d := _com_conta({"bilhete": recibo, "onda": onda, "mortes": mortes})
	recibo = ""
	pontos_fim = "Guardando no ranking..."
	var texto := "Sem conexão: esta não foi para o ranking"
	_mandando = true
	for vez in 3:
		if vez > 0:
			await get_tree().create_timer(3.0).timeout
		var r := await rede.pede("/%s/fecha" % esta.modo, d)
		if r.codigo == 200:
			texto = "Você está em %dº no ranking %s" % [int(r.get("lugar", 0)), "de hoje" if esta.modo == "desafio" else "Sem Fim"]
			break
		if r.codigo != 0 and r.codigo < 500:
			texto = "Resultado já guardado" if r.codigo == 409 and vez > 0 else "O servidor recusou esta partida"
			break
	_mandando = false
	if duelo == esta:
		pontos_fim = texto


# ---------- online ----------

## Abre a tela e busca pontos e ranking.
func _abre_online() -> void:
	estado = "online"
	_pinta("heroi")
	if progresso.conta.is_empty():
		rol.fase = "convite"
	else:
		_mostra_aba()


func _mostra_aba() -> void:
	_busca("/%s/painel" % aba if aba in DE_ONDA else "/painel")


func _com_conta(mais := {}) -> Dictionary:
	var d := {"id": progresso.conta.id, "chave": progresso.conta.chave}
	d.merge(mais)
	return d


## Um pedido por vez; se a pessoa sair da tela, a resposta atrasada é ignorada.
func _busca(onde: String, mais := {}) -> Dictionary:
	_pedido += 1
	var este := _pedido
	rol.fase = "espera"
	rol.texto = "Guardando o resultado..."
	while _mandando and este == _pedido:
		await get_tree().process_frame
	rol.texto = {"/rival": "Procurando rival...", "/entra": "Entrando...", "/nome": "Trocando o nome..."}.get(onde, "Buscando o ranking...")
	var r := await rede.pede(onde, _com_conta(mais) if onde != "/entra" else {})
	if este != _pedido or estado != "online":
		return {}
	if r.codigo == 401:
		# O servidor não conhece mais esta conta: entra de novo
		progresso.conta = {}
		progresso.guarda()
		rol.fase = "convite"
		return {}
	if r.codigo != 200:
		rol.fase = "erro"
		rol.texto = "Sem conexão com o servidor" if r.codigo == 0 else "O servidor não respondeu direito"
		return {}
	if r.get("eu") is Dictionary:
		rol.eu = r.eu
	if r.get("melhores") is Array:
		rol.melhores = r.melhores.filter(func(m): return m is Dictionary)
	rol.fase = "pronto"
	return r


func _entra() -> void:
	var r := await _busca("/entra")
	if r.get("id") is String and r.get("chave") is String:
		progresso.conta = {"id": r.id, "chave": r.chave}
		progresso.guarda()
		_mostra_aba()


func _troca_nome() -> void:
	if not (await _busca("/nome")).is_empty():
		_mostra_aba()


func _procura_rival() -> void:
	var guerra := aba == "guerra"
	var r := await _busca("/rival", {"versao": D.VERSAO_GUERRA if guerra else D.VERSAO})
	if r.is_empty():
		return
	var mapa := D.MAPA_GUERRA if guerra else clampi(int(r.get("mapa", 0)), 0, D.MAPAS.size() - 1)
	var g = r.get("rival")
	var lista := Gravacao.le(str(g.get("ordens", "")), mapa, guerra) if g is Dictionary else []
	online = true
	bilhete = str(r.get("bilhete", ""))
	pontos_fim = ""
	duelo = Guerra.new() if guerra else Duelo.new(mapa)
	duelo.campos[0].poe_forja(progresso.forja)
	# Na Guerra a gravação diz o herói; os níveis de treino ficam de fora para os dois
	if guerra:
		duelo.campos[0].poe_heroi(progresso.heroi)
	if lista.is_empty():
		# Ninguém gravou ainda: o computador entra no lugar, e a pessoa fica sabendo
		rival = D.rival_do_duelo(progresso.liberado)
		rival.mapa = mapa
		rival.rosto = (progresso.liberado - 1) % 10 + 1
		rival.pontos = 0
		duelo.poe_rival(1, rival, randi())
	else:
		rival = {"nome": str(g.get("nome", "")).left(40), "mapa": mapa, "rosto": clampi(int(g.get("rosto", 1)), 1, 10), "pontos": int(g.get("pontos", 0))}
		duelo.poe_gravacao(1, lista, clampi(int(g.get("fim", 0)), 0, 20000), Gravacao.le_forja(g.get("forja")))
		if guerra and g.get("forja") is Dictionary:
			duelo.campos[1].poe_heroi(D.ORDEM_HEROIS[clampi(int(g.forja.get("quem", 0)), 0, 2)])
	estado = "jogo"
	_limpa()
	som.fala("comeca", 0.8)
	som.toca("onda", 0.0)
	_avisa("Nenhum jogador gravado por perto: rival do computador, não vale pontos" if lista.is_empty() else "%s, %d pontos. Construa uma torre!" % [rival.nome, rival.pontos], 5.0)


## Manda o resultado e a sua partida, que vira rival dos outros. Tenta três vezes antes de desistir.
func _manda_resultado(vencedor: int) -> void:
	var este := bilhete
	bilhete = ""
	if este == "":
		return
	_mandando = true
	pontos_fim = "Guardando o resultado..."
	var guerra: bool = duelo.modo == "guerra"
	var forja: Dictionary = progresso.forja.duplicate()
	if guerra:
		forja["quem"] = D.ORDEM_HEROIS.find(duelo.campos[0].heroi_tipo)
	var d := _com_conta({"bilhete": este, "versao": D.VERSAO_GUERRA if guerra else D.VERSAO, "vencedor": vencedor, "fim": duelo.passo,
		"forja": forja, "ordens": Gravacao.escreve(duelo.ordens, 0)})
	var contra: int = rival.get("pontos", 0)
	var texto := "Sem conexão: este duelo não valeu pontos"
	for vez in 3:
		if vez > 0:
			await get_tree().create_timer(3.0).timeout
		var r := await rede.pede("/resultado", d)
		if r.codigo == 200 and r.get("eu") is Dictionary:
			rol.eu = r.eu
			var muda := int(r.get("muda", 0))
			texto = "%s%d pontos: agora %d" % ["+" if muda >= 0 else "", muda, int(r.eu.get("pontos", 0))] if contra > 0 else "Contra o computador não vale pontos"
			break
		if r.codigo != 0 and r.codigo < 500:
			# A primeira tentativa pode ter chegado e só a resposta ter se perdido
			texto = "Resultado já guardado" if r.codigo == 409 and vez > 0 else "O servidor recusou este duelo"
			break
	pontos_fim = texto
	_mandando = false


## Número da pintura e do rosto de quem está do outro lado.
func _cara() -> int:
	return int(rival.get("rosto", 1)) if online else numero


## Telefone e tablet já começam na versão leve: na tela pequena não se nota, e esquenta menos.
## Vale também para a cena feita ao abrir o jogo, senão a primeira partida sai pesada.
func _jeito_do_aparelho() -> void:
	if OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android"):
		cena.minimo = 1
		# Sombra do tamanho de PC pesa demais no telefone
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		if progresso.grafico == "auto":
			cena.alivia(1)
	cena.fixo = progresso.grafico != "auto"
	if cena.fixo:
		cena.alivia(0 if progresso.grafico == "bonita" else 2)


## Cada mapa tem a sua cena; só refaz quando o mapa muda.
func _troca_cena(mapa: int) -> void:
	if cena.mapa == mapa:
		return
	var nova := Partida3D.new()
	nova.mapa = mapa
	var leveza: int = cena.leveza
	var folga: int = cena._folgados
	var onde := cena.get_index()
	cena.free()
	cena = nova
	add_child(cena)
	_jeito_do_aparelho()
	move_child(cena, onde)
	if leveza > cena.leveza and not cena.fixo:
		cena.alivia(leveza)
	cena._folgados = folga
	_ajusta()


func _limpa() -> void:
	_troca_cena(duelo.mapa)
	_ve(0)
	acumulado = 0.0
	velocidade = 1
	menu_lugar = -1
	mirando = false
	recuos.clear()
	efeitos.clear()
	numeros.clear()
	contas.clear()
	ferida = 0.0
	cena.limpa()
	cena.nova_chance()
	dadas.erase("voz_perigo")
	som.cala()
	aviso = ""
	aviso_t = 0.0
	entrada = {}
	lento_t = 0.0


## Troca o campo na tela. Só muda o que se vê: os dois continuam lutando.
func _ve(lado: int, tempo := 0.0) -> void:
	vendo_t = tempo
	if vendo == lado or duelo.modo != "duelo":
		return
	vendo = lado
	menu_lugar = -1
	mirando = false
	recuos.clear()
	efeitos.clear()
	numeros.clear()
	ferida = 0.0
	cena.limpa()
	cena.cor_enviado = A.ALMA if lado == 1 else Color(0.65, 0.3, 1.0)


func _avisa(texto: String, tempo := 2.2) -> void:
	aviso = texto
	aviso_t = tempo


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_WM_MOUSE_EXIT:
		rato = Vector2(-9999, -9999)
	if not (OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")):
		return
	if o_que == NOTIFICATION_APPLICATION_PAUSED or o_que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		AudioServer.set_bus_mute(0, true)
		if estado == "jogo":
			estado = "pausa"
	elif (o_que == NOTIFICATION_APPLICATION_RESUMED or o_que == NOTIFICATION_APPLICATION_FOCUS_IN) and progresso:
		AudioServer.set_bus_mute(0, not som.ligado)
		if conta:
			conta.olha()


func _process(dt: float) -> void:
	t += dt
	_adianta_cartas(dt)
	if _no_menu():
		_mede_tela(dt)
	if estado != estado_antes:
		_sentido = 0.0 if estado_antes == "" else signf(_FUNDURA.get(estado, 1) - _FUNDURA.get(estado_antes, 1) + 0.1)
		estado_antes = estado
		entrou = t
	_anda_portao(dt)
	_move_menu(dt)
	if discord:
		_conta_ao_discord()
	if atualiza:
		_segue_atualizacao()
	espada_t = maxf(espada_t - dt * 4.0, 0.0)
	cena.espada2 = maxf(cena.espada2 - dt * 4.0, 0.0)
	aviso_t = maxf(aviso_t - dt, 0.0)
	conta_t = maxf(conta_t - dt, 0.0)
	dourou_t = maxf(dourou_t - dt * 0.8, 0.0)
	if not entrada.is_empty():
		entrada.t -= dt
		if entrada.t <= 0.0:
			entrada = {}
	tremor = maxf(tremor - dt * 14.0, 0.0)
	ferida = maxf(ferida - dt * 1.5, 0.0)
	clarao_t = maxf(clarao_t - dt * 1.4, 0.0)
	alarme = maxf(alarme - dt, 0.0)
	toque_t = maxf(toque_t - dt * 4.0, 0.0)
	for k in contas:
		contas[k].pulo = maxf(contas[k].pulo - dt * 5.0, 0.0)
	for x in numeros:
		x.t += dt
	numeros = numeros.filter(func(x): return x.t < 0.9)
	som.clima(estado in ["jogo", "escolha", "pausa"] or na_pausa())
	for k in recuos.keys():
		recuos[k] = maxf(recuos[k] - dt * 3.5, 0.0)
	for e in efeitos:
		e.t += dt
	efeitos = efeitos.filter(func(e): return e.t < e.dura)
	get_viewport().disable_3d = _no_menu()
	logo.visible = estado == "menu" and not em_pe
	pintura_t = minf(pintura_t + dt * 2.2, 1.0)
	if estado == "jogo":
		lento_t = maxf(lento_t - dt, 0.0)
		acumulado += minf(dt, 0.1) * (0.3 if lento_t > 0.0 else float(velocidade))
		while acumulado >= D.PASSO:
			acumulado -= D.PASSO
			duelo.anda()
			for lado in 2:
				_ouve(duelo.campos[lado], lado)
			if not duelo.oferta[0].is_empty():
				break
		# O fim espera o rival terminar de cair
		if duelo.vencedor != -1 and lento_t <= 0.0:
			_acaba()
		elif not duelo.oferta[0].is_empty():
			# A partida para até a pessoa escolher
			_ve(0)
			estado = "escolha"
			acumulado = 0.0
			menu_lugar = -1
			mirando = false
			som.toca("feitico", 0.0)
	if estado == "jogo":
		if vendo == 1:
			vendo_t -= dt
			if vendo_t <= 0.0:
				_ve(0)
		_ensina()
	if not em_pe and not _no_menu():
		_mostra(dt)
	mundo.queue_redraw()
	hud.queue_redraw()
	fundo.visible = not em_pe and (_no_menu() or estado == "fim")
	if fundo.visible:
		fundo.queue_redraw()


## Fecha a partida: paga, guarda e mostra a tela do fim.
func _acaba() -> void:
	_ve(0)
	estado = "fim"
	_pinta(duelo.modo if duelo.sozinho else (PINTURA_HEROI[duelo.campos[0].heroi_tipo] if duelo.vencedor == 0 else _retrato(_cara())))
	if duelo.modo == "semfim":
		ganho = progresso.fecha_semfim(duelo.onda)
		_fecha_semfim(duelo.onda, duelo.campos[0].mortes)
	elif duelo.modo == "torre":
		ganho = progresso.fecha_torre(duelo.passados, duelo.vencedor)
	elif duelo.modo == "desafio":
		ganho = progresso.fecha_desafio(duelo.dia, duelo.onda)
		_fecha_semfim(duelo.onda, duelo.campos[0].mortes)
	elif online:
		ganho = progresso.premia(duelo.vencedor, mini(duelo.onda, D.TOTAL_ONDAS))
		_manda_resultado(duelo.vencedor)
	elif duelo.modo == "guerra":
		ganho = progresso.premia(duelo.vencedor, mini(duelo.onda, D.TOTAL_ONDAS), numero)
	else:
		ganho = progresso.fecha(numero, duelo.vencedor, duelo.onda)
	# O herói emprestado do desafio não treina se ainda não é seu
	licao = progresso.treina(duelo.campos[0].heroi_tipo, D.treino_premio(mini(duelo.onda, 40), duelo.vencedor == 0)) if progresso.tem_heroi(duelo.campos[0].heroi_tipo) else {}
	missoes_fim = progresso.conta_missoes(duelo)
	som.toca("vitoria" if duelo.vencedor == 0 or ganho.get("recorde", false) else "derrota", 0.0)
	if duelo.vencedor == 0 or not ganho.get("recorde", false):
		som.fala("vitoria" if duelo.vencedor == 0 else "derrota", 1.3, true)
	menu_lugar = -1
	mirando = false


func _no_menu() -> bool:
	return (estado == "opcoes" and not na_pausa()) or estado in ["menu", "forja", "online", "missoes", "modos", "herois", "treino", "build", "b_torres", "b_arma", "b_selo"]


## Quem luta por você, com o artigo: "O Guardião", "A Arqueira".
func _nosso() -> String:
	var h: String = duelo.campos[0].heroi_tipo
	return ("A " if h == "arqueira" else "O ") + D.HEROIS[h].nome


## Nos dois primeiros duelos, uma dica de cada vez, na hora em que ela serve.
func _ensina() -> void:
	if online or duelo.modo != "duelo" or numero > 2 or aviso_t > 0.0 or vendo == 1:
		return
	var c := duelo.campos[0]
	var dicas := [
		["almas", duelo.onda > 0 and c.almas >= D.ENVIOS[D.CARTAS[duelo.mapa][0]].custo, "Você tem almas: toque em Matilha e veja o ataque ao rival"],
		["golpe", c.heroi.segurando >= 2 and c.heroi.golpe <= 0.0, "Herói cercado: toque em " + D.HEROIS[c.heroi_tipo].um],
		["andar", duelo.onda >= 2, "Toque no chão para levar o herói até a briga"],
		["melhora", duelo.onda >= 3 and c.ouro >= 110, "Toque numa torre para melhorar"],
		["voa", duelo.onda == 4, "Corvos vêm aí: Arqueiros, Balista e Obelisco acertam voador"],
	]
	for d in dicas:
		if d[1] and not dadas.has(d[0]):
			dadas[d[0]] = true
			_avisa(d[2], 4.5)
			return


func _mostra(dt: float) -> void:
	var c := duelo.campos[vendo]
	var alcance := 0.0
	if menu_lugar >= 0 and c.torres[menu_lugar] != null:
		alcance = c.alcance_de(c.torres[menu_lugar])
	cena.outro = duelo.campos[1] if duelo.modo == "guerra" else null
	cena.desenha(c, efeitos, clampf(acumulado / D.PASSO, 0.0, 1.0) if estado != "fim" else 1.0, recuos,
		menu_lugar, alcance, not _no_menu() and vendo == 0, espada_t, tremor if progresso.treme else 0.0, dt if not estado in ["pausa", "escolha"] and not na_pausa() else 0.0)


## Onde um ponto do campo aparece no painel (medida 1280 x 720).
func _p_px(p: Vector2, altura := 0.0) -> Vector2:
	return cena.tela(p, altura) - position


func _p_lugar(i: int) -> Vector2:
	return _p_px(duelo.campos[0].lugares[i])


func _efeito(tipo: String, p: Vector2, dura: float, mais := {}) -> void:
	var e := {"tipo": tipo, "p": p, "t": 0.0, "dura": dura}
	e.merge(mais)
	efeitos.append(e)


func _ouve(c: Campo, lado: int) -> void:
	for ev in c.eventos:
		if estado == "jogo" and _noticia(ev, lado):
			continue
		if lado != vendo:
			if duelo.modo != "guerra":
				continue
			# Os dois lados na mesma tela: as torres do rival vêm depois das suas na lista do mapa
			if ev.has("lugar"):
				ev = ev.duplicate()
				ev.lugar += duelo.campos[0].torres.size()
		cena.ouve(ev, lado if duelo.modo == "guerra" else 0)
		if estado == "jogo" and (lado == vendo or not ev.e in ["tiro", "espada", "chegou"]):
			_soa(ev)
		match ev.e:
			"tiro":
				recuos[ev.lugar] = 1.0
				_efeito(ev.tipo, ev.p, {"arqueiros": 0.16, "obelisco": 0.3}.get(ev.tipo, 0.5), {"de": ev.de, "lugar": ev.lugar, "pontos": ev.get("pontos", []), "caminho": ev.caminho})
			"praga":
				_efeito("estouro", ev.p, 0.4)
			"estourou":
				_efeito("estouro", ev.p, 0.55)
				tremor = maxf(tremor, 3.0)
			"curou":
				_efeito("cura", ev.p, 0.7)
			"dragao":
				_efeito("sopro", ev.p, 0.9, {"onde": ev.onde})
				tremor = 6.0
			"poder":
				_mostra_poder(ev)
			"morreu":
				if Partida3D.COR_RIVAL.has(ev.tipo):
					clarao_cor = Partida3D.COR_RIVAL[ev.tipo]
					clarao_t = 1.0
					_efeito("queda", ev.p, 2.0, {"raio": 4.2, "cor": Partida3D.COR_RIVAL[ev.tipo]})
					tremor = 10.0
				if ev.ouro > 0 and lado == vendo:
					var junto := false
					for x in numeros:
						if x.t < 0.45 and x.p.distance_to(ev.p) < 85.0:
							x.n += ev.ouro
							x.t = minf(x.t, 0.12)
							junto = true
							break
					if not junto:
						numeros.append({"p": ev.p, "t": 0.0, "n": ev.ouro})
			"espada", "flechada", "magia":
				if lado == vendo:
					espada_t = 1.0
					heroi_lado = 1.0 if ev.p.x >= ev.de.x else -1.0
					cena.mira_heroi = ev.p
				else:
					cena.espada2 = 1.0
				if ev.e == "espada":
					_efeito("corte", ev.p, 0.2)
				else:
					_efeito(ev.e, ev.p, 0.16 if ev.e == "flechada" else 0.42, {"de": ev.de, "ar": ev.ar})
			"rajada":
				_efeito("rajada", ev.p, 0.8, {"pontos": ev.pontos})
				tremor = maxf(tremor, 3.0)
			"nevasca":
				_efeito("nevasca", ev.p, 0.9, {"raio": ev.raio})
				clarao_cor = Color(0.45, 0.8, 1.0)
				clarao_t = 0.7
				tremor = maxf(tremor, 4.0)
			"meteoro":
				_efeito("meteoro", ev.p, D.HEROIS.mago.meteoro.cai)
			"lenda":
				if ev.id in ["heroi", "forte", "folego"]:
					_efeito("queda", ev.p, 1.2, {"raio": 2.6, "cor": LAVA})
					clarao_cor = LAVA
					clarao_t = 0.8
				else:
					_efeito("brilho_ouro", ev.p, 0.7)
			"meteoro_caiu":
				_efeito("meteoro_caiu", ev.p, 0.7)
				tremor = 10.0
			"espinhos":
				_efeito("poeira", ev.p, 0.6)
				tremor = maxf(tremor, 3.0)
			"prece":
				clarao_cor = Partida3D.COR_PRECE[ev.id]
				clarao_t = 0.9
				if ev.id == "raio":
					_efeito("ira", ev.p, 0.55, {"pontos": ev.pontos})
					tremor = 9.0
				else:
					_efeito("queda", ev.p, 1.2, {"raio": 2.4, "cor": Partida3D.COR_PRECE[ev.id]})
			"golpe":
				_efeito("golpe", ev.p, 0.6, {"raio": ev.raio})
				tremor = 6.0
			"construiu":
				_efeito("poeira", ev.p, 0.6)
			"ergueu":
				_efeito("ergue", ev.p, 0.8)
			"rei":
				_efeito("grito", ev.p, 1.0)
				tremor = 7.0
			"chegou":
				tremor = maxf(tremor, 5.0 if lado == 0 else 2.0)
				if lado == 0:
					ferida = 1.0
	c.eventos.clear()


## O que precisa ser dito mesmo com a tela no outro campo. Devolve se o evento acaba aqui.
func _noticia(ev: Dictionary, lado: int) -> bool:
	if lado == 1:
		if ev.e == "reliquia" and aviso_t <= 0.5:
			_avisa("%s pegou: %s" % [rival.get("nome", "O rival"), D.reliquia(ev.id).nome], 3.0)
		if ev.e == "chegou" and (ev.enviado or duelo.modo == "guerra"):
			_avisa("Suas tropas tiraram %d da chama do rival!" % ev.dano, 2.5)
			som.toca("golpe")
			contas["rival"] = {"v": duelo.campos[1].chama, "pulo": 1.0}
		if ev.e == "heroi_caiu" and duelo.modo == "guerra":
			_avisa("O herói do rival caiu! Ataque agora")
		# A chegada das suas tropas já foi anunciada no toque do botão
		return ev.e in ["invasao", "onda"]
	match ev.e:
		"chegou":
			if duelo.campos[0].chama <= 6 and duelo.campos[0].chama > 0 and not dadas.has("voz_perigo"):
				dadas["voz_perigo"] = true
				som.fala("perigo", 0.5)
			# Olhando o rival: avisa em vermelho, mas quem decide voltar é o jogador
			if vendo == 1:
				ferida = 1.0
				alarme = 2.5
				som.toca("perdeu_chama")
		"rei":
			_avisa("O Rei apagou suas torres!")
		"dragao":
			_avisa("O Dragão apagou suas torres!" if ev.onde.size() > 1 else "O Dragão apagou uma torre!")
		"chefe":
			if entrada.is_empty():
				entrada = {"tipo": ev.tipo, "t": ENTRADA_DURA}
				aviso_t = 0.0
				som.toca("rei", 0.0)
				som.fala(ev.tipo, 0.9, true)
				tremor = 8.0
				if vendo == 0:
					_efeito("queda", ev.p, 1.4, {"raio": 2.8, "cor": Partida3D.COR_RIVAL[ev.tipo]})
					clarao_cor = Partida3D.COR_RIVAL[ev.tipo]
					clarao_t = 0.8
		"morreu":
			if Partida3D.COR_RIVAL.has(ev.tipo) and not duelo.campos[0].inimigos.any(func(e): return e.tipo == ev.tipo and not e.morto):
				entrada = {}
				lento_t = LENTO_DURA
				_avisa({"rainha": "A ", "viuva": "A ", "irmas": "As "}.get(ev.tipo, "O ") + D.INIMIGOS[ev.tipo].nome + (" caíram!" if ev.tipo == "irmas" else " caiu!"), 3.0)
				som.toca("golpe", 0.0)
		"furioso":
			clarao_cor = Color(1.0, 0.2, 0.08)
			clarao_t = 1.0
			tremor = 10.0
			som.toca("rei", 0.0)
			if vendo == 0:
				_efeito("queda", ev.p, 1.4, {"raio": 3.0, "cor": Color(1.0, 0.22, 0.08)})
		"vem_poder":
			if ev.has("chefe"):
				entrada = {}
			_avisa(D.poder(ev.id).aviso, 2.6)
			som.toca("feitico", 0.0)
		"poder":
			if ev.id == "imposto" and ev.ouro > 0:
				_avisa("O imposto levou %d de ouro" % ev.ouro)
		"lenda":
			if ev.id == "heroi":
				_avisa("%s renasceu na hora!" % _nosso(), 2.5)
			elif ev.id == "forte":
				_avisa("A Última Chama segurou o castelo!", 3.0)
				som.toca("rei", 0.0)
		"heroi_caiu":
			_avisa("%s caiu! Volta em %d segundos" % [_nosso(), ceili(duelo.campos[0].heroi.volta)])
		"invasao":
			if duelo.campos[0].poder_vem.is_empty():  # o aviso do golpe do rival manda mais
				_avisa("O rival mandou: " + D.ENVIOS[ev.qual].nome)
		"onda":
			var com_chefe := duelo.tropa_da_onda(duelo.onda).any(func(g): return D.CHEFES.has(g[0]))
			if not duelo.campos[0].poder_vem.is_empty():
				pass  # o aviso do golpe do rival manda mais
			elif duelo.sozinho:
				if duelo.modo == "torre":
					_avisa("%s vem aí!" % D.INIMIGOS[duelo.chefe_de(0)].nome if com_chefe else "%dº rei: a escolta chegou" % duelo.andar(), 2.5)
				else:
					_avisa("Onda %d: %s!" % [duelo.onda, D.INIMIGOS[duelo.chefe_de(0)].nome] if com_chefe else "Onda %d" % duelo.onda, 2.5)
			else:
				var chefe: String = D.INIMIGOS[duelo.chefe_de(0)].nome
				_avisa("Última onda: %s!" % chefe if duelo.onda >= duelo.total else ("Onda %d: %s!" % [duelo.onda, chefe] if com_chefe else "Onda %d" % duelo.onda), 2.5)
			if duelo.sozinho and not com_chefe:
				cena.traz_chefe(_proximo_chefe())
			for g in duelo.tropa_da_onda(duelo.onda):
				if D.CHEFES.has(g[0]) and duelo.chefe_de(0) != g[0]:
					continue
				if duelo.campos[0].poder_vem.is_empty() and APRESENTA.has(g[0]) and not progresso.vistos.has(g[0]):
					progresso.vistos.append(g[0])
					progresso.guarda()
					_avisa("%s: %s" % [D.INIMIGOS[g[0]].nome, APRESENTA[g[0]]], 5.0)
					break
	return false


## O golpe do rival visto no campo.
func _mostra_poder(ev: Dictionary) -> void:
	tremor = maxf(tremor, 4.0)
	if ev.has("de"):
		# A cor é a de quem tem este poder: no Sem Fim, o chefe em campo pode não ser mais o da vez
		var cor: Color = Partida3D.COR_RIVAL[D.dono_do_poder(ev.id)]
		_efeito("praga", ev.de, 0.7, {"raio": 1.7, "cor": cor})
		clarao_cor = cor
		clarao_t = 1.0
		tremor = maxf(tremor, 8.0)
		match ev.id:
			"gelo": _efeito("fio", ev.p, 0.9, {"de": ev.de, "cor": cor, "alto": 1.5})
			"teia", "machado": _efeito("fio", ev.p, 0.9, {"de": ev.de, "cor": cor, "alto": 0.8})
			"imposto": _efeito("fio", ev.de, 0.9, {"de": ev.p, "cor": Color(1.0, 0.78, 0.25), "alto": 1.6})
			"execucao":
				for q in ev.onde:
					_efeito("fio", q, 0.9, {"de": ev.de, "cor": cor, "alto": 1.4})
			"cego", "mare", "inverno", "ressaca", "sumico": _efeito("praga", ev.de, 1.3, {"raio": 9.0, "cor": cor, "so_anel": true})
			"choro", "ferro":
				# Um fio para cada um dos seis mais perto dele
				var perto := duelo.campos[0].inimigos.filter(func(x): return not D.CHEFES.has(x.tipo) and not x.sumido)
				perto.sort_custom(func(x, y): return x.pos.distance_squared_to(ev.de) < y.pos.distance_squared_to(ev.de))
				for e in perto.slice(0, 6):
					_efeito("fio", e.pos, 0.9, {"de": ev.de, "cor": cor})
	match ev.id:
		"machado":
			_efeito("machado", ev.p, 0.7)
			ferida = maxf(ferida, 0.4)
		"choro":
			for e in duelo.campos[0].inimigos:
				_efeito("praga", e.pos, 0.8, {"raio": 0.8, "cor": Color(0.35, 0.95, 0.8)})
		"gelo":
			_efeito("praga", ev.p, 0.8, {"raio": 2.0, "cor": Color(0.6, 0.9, 1.0)})
		"teia":
			_efeito("praga", ev.p, 0.8, {"raio": 1.6, "cor": Color(0.85, 0.85, 1.0)})
		"imposto":
			_efeito("praga", ev.p, 0.9, {"raio": 2.2, "cor": Color(1.0, 0.8, 0.3)})
		"avareza":
			_efeito("praga", ev.p, 0.9, {"raio": 2.2, "cor": Color(1.0, 0.8, 0.3)})
		"milagre":
			_efeito("queda", ev.p, 1.2, {"raio": 2.4, "cor": Color(1.0, 0.9, 0.5)})
		"inverno":
			for i in duelo.campos[0].torres.size():
				if duelo.campos[0].torres[i] != null:
					_efeito("praga", duelo.campos[0].lugares[i], 0.9, {"raio": 1.3, "cor": Color(0.6, 0.9, 1.0)})
		"casulo", "ressaca":
			for e in duelo.campos[0].inimigos:
				_efeito("praga", e.pos, 0.7, {"raio": 0.8, "cor": Color(0.95, 0.95, 1.0) if ev.id == "casulo" else Color(0.3, 0.8, 1.0)})
		"guarda", "caes", "poco", "uivo":
			_efeito("praga", ev.p if ev.has("de") else duelo.campos[0].ponto(60.0), 0.9, {"raio": 1.8, "cor": Color(0.7, 0.35, 1.0)})
		"ferro", "mare":
			for e in duelo.campos[0].inimigos:
				_efeito("praga", e.pos, 0.6, {"raio": 0.8, "cor": Color(1.0, 0.8, 0.4) if ev.id == "ferro" else Color(0.3, 0.8, 1.0)})


func _soa(ev: Dictionary) -> void:
	match ev.e:
		"tiro":
			som.toca({"arqueiros": "flecha", "braseiro": "fogo", "sino": "sino", "balista": "balista", "obelisco": "raio", "caldeirao": "acido"}[ev.tipo])
		"estourou": som.toca("estouro")
		"curou": som.toca("cura")
		"dragao": som.toca("dragao")
		"chegou":
			som.toca("perdeu_chama")
		"flechada": som.toca("flecha")
		"magia": som.toca("raio")
		"rajada": som.toca("balista", 0.0)
		"nevasca": som.toca("feitico", 0.0)
		"meteoro": som.toca("fogo", 0.0)
		"meteoro_caiu": som.toca("estouro", 0.0)
		"espinhos": som.toca("muralha", 0.0)
		"prece": som.toca("dragao" if ev.id == "raio" else "forja", 0.0)
		"morreu", "espada", "golpe", "muralha", "construiu", "rei", "heroi_caiu", "onda":
			som.toca("constroi" if ev.e == "construiu" else ("morte" if ev.e == "morreu" else ev.e))
		"invasao":
			som.toca("rei", 0.0)


# ---------- mundo ----------

## Por cima do 3D só vão as barras de vida.
func _desenha_mundo() -> void:
	if em_pe or _no_menu():
		return
	var c := duelo.campos[vendo]
	var guerra: bool = duelo.modo == "guerra"
	var meio: float = clampf(acumulado / D.PASSO, 0.0, 1.0)
	if guerra:
		var h2 := duelo.campos[1].heroi
		if h2.volta <= 0.0:
			A.barra(mundo, _p_px(h2.antes.lerp(h2.pos, meio), 2.15), 42, h2.vida / duelo.campos[1].heroi_max(), Color("c06aff"))
		for e in duelo.campos[1].inimigos:
			if e.vida < e.vida_max and not e.sumido:
				A.barra(mundo, _p_px(e.antes.lerp(e.pos, meio) + cena.desvio.get(e.id, Vector2.ZERO), Partida3D.B.CORPOS[e.tipo].alto), 64.0 if D.CHEFES.has(e.tipo) else 30.0, e.vida / e.vida_max, A.ALMA)
	for e in c.inimigos:
		if (e.vida < e.vida_max or Partida3D.COR_RIVAL.has(e.tipo)) and not e.sumido:
			var p := _p_px(e.antes.lerp(e.pos, meio) + cena.desvio.get(e.id, Vector2.ZERO), Partida3D.B.CORPOS[e.tipo].alto)
			if Partida3D.COR_RIVAL.has(e.tipo):
				p.y = maxf(p.y, 98.0 + topo)  # no alto do mapa o nome não some atrás do painel
			if Partida3D.COR_RIVAL.has(e.tipo) and e == c.inimigos.filter(func(x): return x.tipo == e.tipo)[0]:
				mundo.draw_string_outline(f_forte, p + Vector2(-110, -8), D.INIMIGOS[e.tipo].nome, HORIZONTAL_ALIGNMENT_CENTER, 220, 22, 7, Color(0.03, 0.015, 0.03, 0.9))
				mundo.draw_string(f_forte, p + Vector2(-110, -8), D.INIMIGOS[e.tipo].nome, HORIZONTAL_ALIGNMENT_CENTER, 220, 22, Partida3D.COR_RIVAL[e.tipo].lightened(0.7))
			A.barra(mundo, p, (96.0 if Partida3D.COR_RIVAL.has(e.tipo) else 64.0) if D.CHEFES.has(e.tipo) else 30.0, e.vida / e.vida_max, (cena.cor_enviado if vendo == 1 else Color("b06cff")) if e.enviado else Color("e2523c"))
	var h := c.heroi
	if h.volta <= 0.0:
		A.barra(mundo, _p_px(h.antes.lerp(h.pos, meio), 2.15), 42, h.vida / c.heroi_max(), Color("66d17a"))
	for x in numeros:
		var p := _p_px(x.p, 1.4 + x.t * 1.1)
		var a := clampf((0.9 - x.t) * 3.0, 0.0, 1.0)
		mundo.draw_string_outline(f_forte, p - Vector2(40, 0), "+%d" % x.n, HORIZONTAL_ALIGNMENT_CENTER, 80, 26, 7, Color(0.12, 0.06, 0.02, a))
		mundo.draw_string(f_forte, p - Vector2(40, 0), "+%d" % x.n, HORIZONTAL_ALIGNMENT_CENTER, 80, 26, Color(1.0, 0.82, 0.35, a))
	# Clarão vermelho nas bordas quando a chama perde vida; na cor do chefe quando o poder dele sai
	for par in [[Color(0.8, 0.08, 0.02), 0.6 * ferida], [clarao_cor, 0.5 * clarao_t]]:
		if par[1] <= 0.0:
			continue
		var v := Rect2(-position, get_viewport_rect().size)
		var forte := Color(par[0], par[1])
		var nada := Color(par[0], 0.0)
		for l in [[v.position, Vector2(v.end.x, v.position.y), Vector2(0, 170)], [Vector2(v.position.x, v.end.y), v.end, Vector2(0, -170)],
				[v.position, Vector2(v.position.x, v.end.y), Vector2(220, 0)], [Vector2(v.end.x, v.position.y), Vector2(v.end.x, v.end.y), Vector2(-220, 0)]]:
			mundo.draw_polygon(PackedVector2Array([l[0], l[1], l[1] + l[2], l[0] + l[2]]), PackedColorArray([forte, forte, nada, nada]))


# ---------- painel ----------

func _texto(p: Vector2, s: String, tam: int, cor := PAPEL, fonte: Font = null, largura := -1.0, lado := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	hud.draw_string(fonte if fonte else f_texto, p, s, lado, largura, tam, cor)


func _meio(p: Vector2, s: String, tam: int, cor := PAPEL, fonte: Font = null) -> void:
	_texto(p - Vector2(500, 0), s, tam, cor, fonte, 1000, HORIZONTAL_ALIGNMENT_CENTER)


## Número do topo: dá um pulo quando muda.
func _conta(qual: String, p: Vector2, v: int, cor := PAPEL) -> void:
	if not contas.has(qual):
		contas[qual] = {"v": v, "pulo": 0.0}
	if contas[qual].v != v:
		contas[qual] = {"v": v, "pulo": 1.0}
	var k: float = contas[qual].pulo
	_texto(p + Vector2(0, 3.0 * k), str(v), 26 + int(7.0 * k), cor.lerp(Color.WHITE, k), f_forte)


func _desenha_hud() -> void:
	if em_pe:
		_desenha_girar()
		return
	if estado == "menu":
		_desenha_menu()
		if atualiza and atualiza.fase == "abrindo":
			_veu(0.72)
			_titulo(Vector2(640, 350), "Abrindo a versão nova", 76, A.FOGO_CLARO, f_titulo)
			_meio(Vector2(640, 400), "O jogo volta sozinho em alguns segundos", 28, PAPEL, f_forte)
		_desenha_toque()
		return
	if estado == "forja":
		_desenha_forja()
		_desenha_toque()
		return
	if estado == "opcoes" and not na_pausa():
		_desenha_opcoes()
		_desenha_toque()
		return
	if estado == "online":
		_desenha_online()
		_desenha_toque()
		return
	if estado in ["missoes", "modos", "herois", "treino", "build", "b_torres", "b_arma", "b_selo"]:
		{"missoes": _desenha_missoes, "modos": _desenha_modos, "herois": _desenha_herois, "treino": _desenha_treino, "build": _desenha_build, "b_torres": _desenha_seis.bind(true), "b_selo": _desenha_seis.bind(false), "b_arma": _desenha_armas}[estado].call()
		_desenha_toque()
		return
	if estado == "fim":
		_desenha_fim()
		_desenha_toque()
		return
	var c := duelo.campos[0]
	_desenha_sombras()
	# Recursos
	var x := esquerda + 12.0
	# As almas moram ao lado das cartas que elas compram, não lá em cima
	for par in [["chama", c.chama, PAPEL if c.chama > 6 else VERMELHO], ["ouro", c.ouro, PAPEL], ["almas", c.almas, A.ALMA]]:
		var larg := 56.0 + 14.0 * str(par[1]).length()
		var p := Vector2(x, 11 + topo)
		if par[0] == "almas":
			p = Vector2(_r_envio(0).position.x - 10 - larg, baixo - 56)
		_vidro(Rect2(p, Vector2(larg, 40)), 20, Color(A.ALMA, 0.5) if par[0] == "almas" else LINHA)
		_arte(par[0], Rect2(p + Vector2(3, 0), Vector2(40, 40)))
		_conta(par[0], p + Vector2(45, 29), par[1], par[2])
		x += larg + 8.0
	# Onda: a barrinha embaixo mostra quanto falta para a próxima
	var falta := duelo.falta_onda()
	var vem := ""
	var espera_rei: bool = duelo.modo == "torre" and duelo.esperando()
	if espera_rei:
		vem = "Derrube o rei para subir"
	elif duelo.onda < duelo.total:
		var nomes := []
		for g in duelo.tropa_da_onda(duelo.onda + 1):
			var quem: String = _proximo_chefe() if D.CHEFES.has(g[0]) else g[0]
			nomes.append("%s x%d" % [D.INIMIGOS[quem].nome, g[1]] if g[1] > 1 else D.INIMIGOS[quem].nome)
		vem = "%d s: %s" % [ceili(maxf(falta, 0.0)), ", ".join(nomes)]
	var larg_o := maxf(168.0, f_forte.get_string_size(vem, HORIZONTAL_ALIGNMENT_LEFT, -1, _cabe(vem, f_forte, 22, 430)).x + 40.0)
	var r_onda := Rect2(640 - larg_o / 2.0, 8 + topo, larg_o, 66 if vem != "" else 38)
	_vidro(r_onda, 18)
	_meio(Vector2(640, 32 + topo), "Prepare-se" if duelo.onda == 0 else ("%dº rei de %d" % [mini(duelo.passados + 1, 10), D.RIVAIS_EM_CAMPO.size()] if duelo.modo == "torre" else "Onda %d" % duelo.onda if duelo.sozinho else "Onda %d/%d" % [duelo.onda, duelo.total]), 25, PAPEL, f_forte)
	if vem != "":
		var cor_o := A.FOGO_CLARO if falta < 5.0 else PAPEL.darkened(0.12)
		_meio(Vector2(640, 56 + topo), vem, _cabe(vem, f_forte, 22, 430), cor_o, f_forte)
		var cheia := 1.0 - clampf(falta / (D.PRIMEIRA_ONDA if duelo.onda == 0 else (D.TORRE.escolta if duelo.modo == "torre" else D.ENTRE_ONDAS)), 0.0, 1.0)
		var bx := r_onda.position.x + 18.0
		var bl := r_onda.size.x - 36.0
		hud.draw_line(Vector2(bx, 66 + topo), Vector2(bx + bl, 66 + topo), Color(1, 1, 1, 0.13), 3.0)
		hud.draw_line(Vector2(bx, 66 + topo), Vector2(bx + bl * cheia, 66 + topo), A.FOGO, 3.0)
	_vidro(R_VELOCIDADE, 24)
	_arte("ic_vel%d" % velocidade, R_VELOCIDADE.grow(-8.0))
	_vidro(R_PAUSA, 24)
	_arte("ic_pausa", R_PAUSA.grow(-8.0))
	if vendo == 1:
		_desenha_visita()
	_desenha_reliquias()
	if duelo.sozinho:
		_desenha_recorde()
	else:
		_desenha_rival()
	_desenha_feitico(c)
	if duelo.sozinho:
		_desenha_preces(c)
	else:
		_desenha_envios(c)
	_desenha_poderes(c)
	if estado == "escolha":
		pass  # o título da escolha fica no lugar dos avisos
	elif mirando:
		_meio_contornado(Vector2(640, 108 + topo), {"guardiao": "Toque na estrada para erguer a muralha", "arqueira": "Toque na estrada para soltar os espinhos", "mago": "Toque onde o meteoro vai cair"}[c.heroi_tipo], 24, A.FOGO_CLARO)
	elif not entrada.is_empty():
		_desenha_entrada()
	elif aviso_t > 0.0:
		var desce := 46.0 if vendo == 1 else 0.0
		var cor := PAPEL
		cor.a = minf(aviso_t * 2.0, 1.0)
		var larg := f_forte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 40
		_vidro(Rect2(640 - larg / 2, 84 + desce + topo, larg, 44), 22, LINHA, cor.a)
		_meio(Vector2(640, 114 + desce + topo), aviso, 26, cor, f_forte)
	if menu_lugar >= 0:
		_desenha_menu_torre(c)
	if estado == "opcoes":
		_desenha_opcoes()
	if estado == "pausa":
		_desenha_pausa()
	elif estado == "escolha":
		_desenha_escolha()
	_desenha_toque()


# ---------- relíquias ----------

const COR_RELIQUIA := {
	"flecha": Color(1.0, 0.5, 0.15), "renasce": Color(1.0, 0.8, 0.35), "sede": Color(1.0, 0.22, 0.2), "furia": Color(1.0, 0.45, 0.2),
	"moeda": Color(1.0, 0.78, 0.25), "almas": Color(0.3, 0.95, 0.85), "tambor": Color(1.0, 0.55, 0.25), "olho": Color(1.0, 0.7, 0.2),
	"vela": Color(1.0, 0.65, 0.3), "ossos": Color(1.0, 0.5, 0.2), "geada": Color(0.5, 0.85, 1.0), "reis": Color(1.0, 0.3, 0.25),
}

func _r_reliquia(i: int) -> Rect2:
	return Rect2(172 + i * 322, 176, 292, 404)


## Três cartas no meio da tela, com a partida parada atrás.
func _desenha_escolha() -> void:
	_veu(0.66 * minf((t - entrou) * 5.0, 1.0))
	A.brilho(hud, Vector2(640, 380), 620, Color(1.0, 0.42, 0.1, 0.20))
	_titulo(Vector2(640, 112), "Escolha uma relíquia", 72, A.FOGO_CLARO, f_titulo)
	_meio(Vector2(640, 152), "Ela vale até o fim desta partida", 25, PAPEL.darkened(0.1), f_forte)
	var mesa: Array = duelo.oferta[0]
	for i in mesa.size():
		var d := D.reliquia(mesa[i])
		var cor: Color = COR_RELIQUIA[d.id]
		var k := _surge(i * 2)
		var r := _aperta(_r_reliquia(i))
		r.position.y += 90.0 * (1.0 - k) + 4.0 * sin(t * 1.6 + i * 1.9)
		A.brilho(hud, r.get_center(), 280, Color(cor, 0.22 + 0.06 * sin(t * 2.4 + i)))
		_carta(r, 20, "reliquia_%s.jpg" % d.id, true, cor, Vector2(0.5, 0.4))
		_tecla(r.position + Vector2(26, 26), i + 1)
		var m := r.get_center().x
		_meio_contornado(Vector2(m, r.end.y - 92), d.nome, _cabe(d.nome, f_forte, 33, 268), cor.lightened(0.55))
		var alto := f_forte.get_multiline_string_size(d.dica, HORIZONTAL_ALIGNMENT_CENTER, 252, 25).y
		hud.draw_multiline_string(f_forte, Vector2(m - 126, r.end.y - 56 + (22 if alto < 40 else 8)), d.dica, HORIZONTAL_ALIGNMENT_CENTER, 252, 25, 2, PAPEL)


## As que já foram escolhidas ficam em fila embaixo dos recursos; as do rival, quando se olha o campo dele.
func _r_tem(i: int) -> Rect2:
	return Rect2(esquerda + 12 + i * 54, 60 + topo, 46, 46)


func _desenha_reliquias() -> void:
	var tem: Array = duelo.campos[vendo].reliquias
	for i in tem.size():
		var r := _r_tem(i)
		var tx := _peca("reliquia_%s.jpg" % tem[i])
		# As finas chegam mais perto, senão somem no tamanho pequeno
		var perto: Array = {"sede": [0.6, 0.27, 2.2], "almas": [0.62, 0.2, 1.7], "renasce": [0.55, 0.27, 1.7], "vela": [0.49, 0.32, 1.9], "reis": [0.5, 0.38, 1.6]}.get(tem[i], [0.5, 0.42, 1.3])
		_quadro(r, 22.9, tx, _corta(tx, r.size, Vector2(perto[0], perto[1]), perto[2]))
		_vidro(r, 23, Color(COR_RELIQUIA[tem[i]], 0.9), 1.0, Color(0, 0, 0, 0))


## Moldura e faixa enquanto a tela mostra o campo do rival.
func _desenha_visita() -> void:
	var tela := get_viewport_rect().size
	var cor := A.ALMA if alarme <= 0.0 else VERMELHO
	hud.draw_rect(Rect2(-position + Vector2(2, 2), tela - Vector2(4, 4)), cor, false, 4)
	var s := "Campo do rival: toque para voltar" if alarme <= 0.0 else "Sua chama está apanhando! Toque para voltar"
	var larg := f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 40
	_vidro(Rect2(640 - larg / 2, 82 + topo, larg, 42), 21, cor)
	_meio(Vector2(640, 111 + topo), s, 24, cor.lightened(0.35), f_forte)


## Só um escurecido nas bordas: o campo aparece por trás de tudo.
var _canto: GradientTexture2D
var _desce: GradientTexture2D

## Embaixo do nome do rival: o golpe dele que está valendo agora, e a barrinha do tempo que falta.
func _desenha_feitico(c: Campo) -> void:
	var quantos := 0
	for id in c.feitico:
		var d := D.poder(id)
		var r := Rect2(R_RIVAL.position + Vector2(0, 56 + 38 * quantos), Vector2(R_RIVAL.size.x, 34))
		_vidro(r, 17, Color(0.72, 0.42, 1.0, 0.7), 1.0, Color(0.13, 0.05, 0.2, 0.82))
		_meio(r.get_center() + Vector2(0, 5), d.nome, 24, PAPEL, f_forte)
		hud.draw_rect(Rect2(r.position.x + 16, r.end.y - 6, (r.size.x - 32) * clampf(c.feitico[id] / d.dura, 0.0, 1.0), 3), Color(0.75, 0.45, 1.0))
		quantos += 1


func _desenha_sombras() -> void:
	var tela := get_viewport_rect().size - position
	# Cantos escuros, como nas pinturas do menu: o olho vai para o meio do campo
	if _canto == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
		g.colors = PackedColorArray([Color(0.02, 0.012, 0.035, 0), Color(0.02, 0.012, 0.035, 0), Color(0.02, 0.012, 0.035, 0.72)])
		_canto = GradientTexture2D.new()
		_canto.gradient = g
		_canto.fill = GradientTexture2D.FILL_RADIAL
		_canto.fill_from = Vector2(0.5, 0.5)
		_canto.fill_to = Vector2(1.14, 0.5)
		_canto.width = 256
		_canto.height = 256
	hud.draw_texture_rect(_canto, Rect2(-position, get_viewport_rect().size), false)
	# Escuridão do Monge: a noite fecha em volta do campo
	if vendo == 0 and duelo.campos[0].feitico.has("cego"):
		var falta: float = duelo.campos[0].feitico.cego
		var a := minf(minf(falta, D.poder("cego").dura - falta) * 2.0, 1.0)
		hud.draw_rect(Rect2(-position, get_viewport_rect().size), Color(0.02, 0.0, 0.05, 0.34 * a))
		hud.draw_texture_rect(_canto, Rect2(-position, get_viewport_rect().size), false, Color(1, 1, 1, a))
	var f := Color(0.02, 0.015, 0.03, 0.5)
	var e := Color(f, 0)
	if _desce == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([f, e])
		_desce = GradientTexture2D.new()
		_desce.gradient = g
		_desce.fill_to = Vector2(0, 1)
		_desce.width = 4
	hud.draw_texture_rect(_desce, Rect2(-position.x, topo, tela.x + position.x, 80), false)
	hud.draw_texture_rect_region(_desce, Rect2(-position.x, tela.y - 120, tela.x + position.x, 120), Rect2(0, 0, 4, -64))


## Fundo de tudo no painel da partida: vidro escuro liso, canto redondo e um fio de borda.
const LINHA := Color(1, 1, 1, 0.14)

func _vidro(r: Rect2, canto: int, borda := LINHA, forca := 1.0, cor := Color(0.055, 0.05, 0.085, 0.74), sombra := Color(0, 0, 0, 0.30), larga := 6) -> void:
	A.placa(hud, r, canto, Color(cor, cor.a * forca), Color(borda, borda.a * forca), sombra, larga)


func _meio_contornado(p: Vector2, s: String, tam: int, cor: Color) -> void:
	hud.draw_string_outline(f_forte, p - Vector2(500, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 1000, tam, 7, Color(0.03, 0.015, 0.03, 0.85))
	_meio(p, s, tam, cor, f_forte)


## O rival entra em campo: retrato, nome e o golpe que ele usa.
func _desenha_entrada() -> void:
	var d: Dictionary = D.INIMIGOS[entrada.tipo]
	var a := minf(minf((ENTRADA_DURA - entrada.t) * 4.0, entrada.t * 2.5), 1.0)
	var cor: Color = Partida3D.COR_RIVAL[entrada.tipo]
	var texto: String = FALA_CHEFE[entrada.tipo]
	var larg := maxf(f_forte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, f_forte.get_string_size(d.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x) + 134.0
	var r := Rect2(640 - larg / 2.0, 84 + topo + (46.0 if vendo == 1 else 0.0) - 14.0 * (1.0 - a), larg, 96)
	_vidro(r, 26, Color(cor, 0.85 * a), a, Color(0.055, 0.05, 0.085, 0.86))
	_rosto(Rect2(r.position + Vector2(8, 8), Vector2(80, 80)), 20.0, D.RIVAIS_EM_CAMPO.find(entrada.tipo) + 1, Color(1, 1, 1, a))
	_texto(r.position + Vector2(106, 45), d.nome, 36, Color(cor.lightened(0.45), a), f_forte)
	_texto(r.position + Vector2(106, 77), texto, 24, Color(PAPEL, a), f_forte)


func _desenha_rival() -> void:
	var pulo: float = contas.rival.pulo if contas.has("rival") else 0.0
	var r := R_RIVAL
	_vidro(r, 24, Color(A.ALMA, 0.75) if vendo == 1 else LINHA)
	var nome: String = rival.get("nome", "")
	var tam := _cabe(nome, f_forte, 23, 152)
	_rosto(Rect2(r.position + Vector2(4, 4), Vector2(40, 40)), 19.9, _cara())
	_texto(r.position + Vector2(54, 23), nome, tam, PAPEL, f_forte)
	if duelo.modo != "guerra":
		_arte("ic_olho", Rect2(r.position + Vector2(50, 23), Vector2(26, 26)))
	_texto(r.position + Vector2(54 if duelo.modo == "guerra" else 80, 43), "Castelo roxo" if duelo.modo == "guerra" else ("Ver campo" if vendo == 0 else "Voltar"), 21, A.ALMA if duelo.modo != "guerra" else Color("d59bff"), f_forte)
	_arte("chama", Rect2(r.position + Vector2(208, 6), Vector2(38, 38)))
	_texto(r.position + Vector2(244, 34 + 3.0 * pulo), str(duelo.campos[1].chama), 25 + int(10.0 * pulo), (PAPEL if duelo.campos[1].chama > 6 else A.FOGO).lerp(A.ALMA, pulo), f_forte)


## No Sem Fim não há rival: ali ficam o seu recorde e quando vem o próximo chefe.
func _desenha_recorde() -> void:
	var r := R_RIVAL
	_vidro(r, 24)
	var quem := _proximo_chefe()
	var rosto: int = D.RIVAIS_EM_CAMPO.find(quem) + 1
	if rosto > 0:
		_rosto(Rect2(r.position + Vector2(4, 4), Vector2(40, 40)), 19.9, rosto)
	else:
		_arte("espadas", Rect2(r.position + Vector2(6, 5), Vector2(38, 38)))
	if duelo.modo == "torre":
		_texto(r.position + Vector2(54, 23), D.INIMIGOS[quem].nome, _cabe(D.INIMIGOS[quem].nome, f_forte, 23, 218), PAPEL, f_forte)
		_texto(r.position + Vector2(54, 43), "%d de %d vencidos" % [duelo.passados, D.RIVAIS_EM_CAMPO.size()], 21, A.FOGO_CLARO, f_forte)
		return
	var falta: int = duelo.cada - duelo.onda % int(duelo.cada)
	_texto(r.position + Vector2(54, 23), "Chefe em %d %s" % [falta, "onda" if falta == 1 else "ondas"], 23, PAPEL, f_forte)
	if duelo.modo == "desafio":
		_texto(r.position + Vector2(54, 43), duelo.regra.nome, _cabe(duelo.regra.nome, f_forte, 21, 218), A.FOGO_CLARO, f_forte)
		return
	var passou: bool = progresso.recorde > 0 and duelo.onda > progresso.recorde
	_texto(r.position + Vector2(54, 43), "Novo recorde!" if passou else ("Recorde: onda %d" % progresso.recorde if progresso.recorde > 0 else "Primeira tentativa"), 21, A.FOGO_CLARO, f_forte)


const ARTE_PRECE := ["reliquia_moeda.jpg", "reliquia_tambor.jpg", "reliquia_vela.jpg", "carta_ira.jpg", "poder_nevasca.jpg"]

## As almas do Sem Fim compram ajuda, nas mesmas quatro cartas onde ficam os ataques.
func _desenha_preces(c: Campo) -> void:
	for i in 4:
		var d: Dictionary = D.PRECES[c.preces[i]]
		_carta_de_almas(c, i, ARTE_PRECE[c.preces[i]], d.custo, d.nome, "", Partida3D.COR_PRECE[d.id])


const FALA_CHEFE := {
	"escudeiro": "Entrou em campo e chama esqueletos", "monge": "Entrou em campo e escurece as torres", "barao": "Entrou em campo e rouba seu ouro",
	"irmas": "Entraram em campo e curam os monstros", "carrasco": "Entrou em campo e fere o seu herói", "rainha": "Entrou em campo e congela torres",
	"bispo": "Entrou em campo e protege os monstros", "senhor": "Entrou em campo e solta os cães", "viuva": "Entrou em campo e prende o seu herói",
	"afogado": "Entrou em campo e apressa os monstros",
}
## O que contar na primeira vez que cada monstro aparece
const APRESENTA := {
	"cao": "corre muito. O Sino deixa lento", "corvo": "voa. Arqueiros, Balista e Obelisco acertam",
	"cavaleiro": "armadura grossa. Use Balista ou Caldeirão", "coveiro": "levanta os mortos. Derrube primeiro",
	"inchado": "estoura quando morre. Tire o herói de perto", "fantasma": "some por uns instantes",
	"bruxa": "cura os outros. Derrube primeiro", "rei": "apaga as torres por perto", "dragao": "voa e apaga suas torres",
}

var subida := [1.0, 1.0, 1.0, 1.0]
const CARTA_ENVIO := ["matilha", "revoada", "caidos", "coveiros", "fantasmas", "inchados", "bruxas"]

func _r_envio(i: int) -> Rect2:
	return Rect2(393 + i * 125, baixo - 118, 118, 110)


func _desenha_envios(c: Campo) -> void:
	for i in 4:
		var qual: int = D.CARTAS[duelo.mapa][i]
		var d: Dictionary = D.ENVIOS[qual]
		_carta_de_almas(c, i, "carta_%s.jpg" % CARTA_ENVIO[qual], d.custo, d.nome, "x%d" % d.quantos, A.ALMA)


func _carta_de_almas(c: Campo, i: int, arte: String, custo: int, nome: String, canto: String, brilho: Color) -> void:
	var r := _r_envio(i)
	var pode: bool = c.almas >= custo and c.envio_espera <= 0.0 and duelo.onda > 0
	# A carta que ainda não dá para usar fica mais baixa; sobe quando as almas chegam
	subida[i] = lerpf(subida[i], 0.0 if pode else 1.0, 0.18)
	r.position.y += 28.0 * subida[i]
	_carta(_aperta(r), 13, arte, pode, brilho)
	_contornado(r.position + Vector2(9, 25), canto, 22, PAPEL if pode else APAGADO)
	if subida[i] < 0.4:
		_meio_contornado(Vector2(r.get_center().x, r.position.y + 101), nome, 23, PAPEL if pode else APAGADO)
	var s := str(custo)
	var x := r.get_center().x - (30 + f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x) / 2.0
	_arte("almas", Rect2(x, r.position.y + 48, 28, 28))
	_contornado(Vector2(x + 30, r.position.y + 73), s, 26, A.ALMA if pode else PAPEL.darkened(0.25))
	var cheio: float = minf(c.almas / float(custo), 1.0) if c.envio_espera <= 0.0 else 1.0 - c.envio_espera / D.ENVIO_ESPERA
	if not pode and duelo.onda > 0 and cheio > 0.0:
		hud.draw_rect(Rect2(r.position.x + 12, r.position.y + 2, (r.size.x - 24) * cheio, 3), A.ALMA)
	_tecla(Vector2(r.end.x - 18, r.position.y + 19), i + 1)


func _contornado(p: Vector2, s: String, tam: int, cor: Color) -> void:
	hud.draw_string_outline(f_forte, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 7, Color(0.03, 0.015, 0.02, 0.9))
	_texto(p, s, tam, cor, f_forte)


## A cor de cada magia: o clarão em volta do botão e o anel de quando ela volta
const COR_PODER := {"Golpe": Color(1.0, 0.50, 0.14), "Muralha": Color(1.0, 0.36, 0.08), "Rajada": Color(0.75, 0.95, 0.25), "Espinhos": Color(0.35, 0.95, 0.40),
	"Nevasca": Color(0.35, 0.80, 1.0), "Meteoro": Color(1.0, 0.45, 0.15)}
## Quando cada magia ficou pronta (relógio da tela), para o botão dar o pulo
var acendeu := [-9.0, -9.0]
var estava := [true, true]

func _desenha_poderes(c: Campo) -> void:
	var h := c.heroi
	var quem: Dictionary = D.HEROIS[c.heroi_tipo]
	var i := 0
	for par in [[R_GOLPE, quem.um, h.golpe, c.golpe_espera()], [R_MURALHA, quem.dois, h.muralha, c.muralha_espera()]]:
		var pronto: bool = par[2] <= 0.0 and h.volta <= 0.0
		if pronto and not estava[i]:
			acendeu[i] = t
		estava[i] = pronto
		_botao_magia(par[0], par[1], pronto, mirando and i == 1, par[2], par[3], t - acendeu[i], raio_poder[i])
		_tecla(par[0] + Vector2(-0.82, -0.82) * raio_poder[i], 5 + i)
		i += 1
	if h.volta > 0.0:
		_meio_contornado((R_GOLPE + R_MURALHA) / 2.0 - Vector2(0, maxf(raio_poder[0], raio_poder[1]) + 18), "%s volta em %d" % [quem.nome, ceili(h.volta)], 23, VERMELHO)


## Anel (parte = 1.0) ou fatia, de raio 1, guardado pronto: arco feito a cada quadro engasga o celular.
var _formas := {}

func _forma(dentro: float, parte := 1.0) -> ArrayMesh:
	var chave := [dentro, parte]
	if not _formas.has(chave):
		var n := maxi(2, int(ceil(48.0 * parte)))
		var v := PackedVector2Array()
		var ix := PackedInt32Array()
		for i in n + 1:
			# A fatia termina no alto, no sentido do relógio
			var d := Vector2.from_angle(-PI / 2.0 - TAU * parte * (1.0 - float(i) / n))
			v.append(d * dentro)
			v.append(d)
			if i < n:
				ix.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_formas[chave] = m
	return _formas[chave]


func _desenha_forma(m: ArrayMesh, p: Vector2, raio: float, cor: Color) -> void:
	hud.draw_mesh(m, null, Transform2D(0.0, Vector2(raio, raio), 0.0, p), cor)


## Botão de magia: pintura redonda num aro de ferro. Esperando, a sombra gira e descobre a pintura;
## pronta, a pintura acende, dá um pulo e solta faíscas da cor dela.
func _botao_magia(p: Vector2, nome: String, pronto: bool, ativo: bool, falta: float, espera: float, desde: float, raio: float) -> void:
	var cor: Color = COR_PODER[nome]
	var vale := clampf(1.0 - desde / 0.55, 0.0, 1.0)
	var k := 1.0 + 0.16 * sin(vale * PI) + (0.035 * sin(t * 9.0) + 0.05 if ativo else 0.0)
	if toque_t > 0.0 and toque_p.distance_to(p) < raio:
		k -= 0.09 * toque_t
	if pronto:
		A.brilho(hud, p, raio * 1.9 + (9.0 * sin(t * 9.0) if ativo else 4.0 * sin(t * 2.6)), Color(cor, 0.85 if ativo else 0.50))
		if vale > 0.0:
			_desenha_forma(_forma(0.95), p, raio * (1.15 + 0.9 * (1.0 - vale)), Color(cor.lightened(0.4), vale * 0.9))
	hud.draw_set_transform(p, 0.0, Vector2(k, k))
	var tx := _peca("poder_%s.jpg" % nome.to_lower())
	var m := Vector2(raio, raio) * 0.96
	_quadro(Rect2(-m, m * 2.0), m.x - 0.05, tx, Rect2(Vector2.ZERO, tx.get_size()), Color.WHITE if pronto else Color(0.62, 0.60, 0.68))
	if falta > 0.0:
		# Em 120 passos: cada fatia é feita uma vez só e serve para sempre
		var parte := clampf(ceilf(falta / espera * 120.0) / 120.0, 1.0 / 120.0, 1.0)
		var de := -PI / 2.0 - TAU * parte
		_desenha_forma(_forma(0.0, parte), Vector2.ZERO, m.x, Color(0.03, 0.02, 0.05, 0.74))
		hud.draw_line(Vector2.from_angle(de) * m.x * 0.52, Vector2.from_angle(de) * m.x, Color(cor.lightened(0.35), 0.9), 3.0)
	elif not pronto:
		_desenha_forma(_forma(0.0), Vector2.ZERO, m.x, Color(0.03, 0.02, 0.05, 0.66))
	var aro := Vector2(raio, raio) * aro_magia
	hud.draw_texture_rect(_peca("aro_magia.png"), Rect2(-aro, aro * 2.0), false, Color.WHITE if pronto else Color(0.60, 0.59, 0.66))
	if ativo:
		_desenha_forma(_forma(0.94), Vector2.ZERO, raio, A.FOGO_CLARO)
	hud.draw_set_transform(Vector2.ZERO)
	if pronto:
		for q in 3:
			var a := t * 1.5 + q * TAU / 3.0
			A.brilho(hud, p + Vector2.from_angle(a) * raio * 1.04 * k, 9.0 + 3.0 * sin(t * 6.0 + q), Color(cor.lightened(0.45), 0.95))
	if falta > 0.0:
		_titulo(p + Vector2(0, 13), str(ceili(falta)), 38, PAPEL, f_forte)
	_meio_contornado(p + Vector2(0, raio * aro_magia * 0.84 + 19), nome, 22, PAPEL if pronto else APAGADO)


# ---------- construir e melhorar ----------

func _r_menu(quantos: int) -> Rect2:
	var p := _p_lugar(menu_lugar)
	var w := quantos * 188.0 + 8.0
	var y := p.y - 338.0 if p.y > 370.0 else p.y + 44.0
	return Rect2(clampf(p.x - w / 2.0, esquerda + 10, 1270 + lado - w), maxf(y, 78.0 + topo), w, 212)


func _r_opcao(i: int, quantos: int) -> Rect2:
	var r := _r_menu(quantos)
	return Rect2(r.position + Vector2(8 + i * 188, 8), Vector2(180, 196))


## Quantas cartas o menu mostra: as torres, a escolha do caminho ou só melhorar; e vender.
func _quantas(tr) -> int:
	if tr == null:
		return _torres_da_vez().size()
	return 3 if tr.nivel == 1 else 2


## As torres que o menu oferece: as da Build, ou todas.
func _torres_da_vez() -> Array:
	var c := duelo.campos[0]
	return D.ORDEM_TORRES if c.leva.is_empty() else c.leva


func _carta_caminho(r: Rect2, tipo: String, qual: int, pode: bool) -> void:
	var cam: Dictionary = D.CAMINHOS[tipo][qual]
	_carta(r, 12, "caminho_%s_%d.jpg" % [tipo, qual], pode, Partida3D.COR_CAMINHO[tipo][qual])
	var m := r.get_center().x
	_meio_contornado(Vector2(m, r.position.y + 132), cam.nome, _cabe(cam.nome, f_forte, 28, 168), PAPEL if pode else APAGADO)
	_meio_contornado(Vector2(m, r.position.y + 156), cam.dica, 22, PAPEL.darkened(0.1) if pode else APAGADO)


func _desenha_menu_torre(c: Campo) -> void:
	var tr = c.torres[menu_lugar]
	var rm := _r_menu(_quantas(tr))
	var pl := _p_lugar(menu_lugar)
	var px := clampf(pl.x, rm.position.x + 34, rm.end.x - 34)
	var acima := rm.position.y > pl.y
	var by := rm.position.y + 1 if acima else rm.end.y - 1
	hud.draw_colored_polygon(PackedVector2Array([Vector2(px - 15, by), Vector2(px + 15, by), Vector2(px, by + (-15 if acima else 15))]), Color(0.055, 0.05, 0.085, 0.86))
	if tr == null:
		var quais := _torres_da_vez()
		_vidro(_r_menu(quais.size()), 18, LINHA, 1.0, Color(0.055, 0.05, 0.085, 0.86))
		for i in quais.size():
			var tipo: String = quais[i]
			var d: Dictionary = D.TORRES[tipo]
			var r := _r_opcao(i, quais.size())
			var pode: bool = c.ouro >= d.custo[0] and c.pode_torre(tipo)
			_carta(_aperta(r), 12, "carta_%s.jpg" % tipo, pode, A.FOGO_CLARO)
			_tecla(r.position + Vector2(20, 20), i + 1)
			var mx := r.get_center().x
			_meio_contornado(Vector2(mx, r.position.y + 132), d.nome, 28, PAPEL if pode else APAGADO)
			_meio(Vector2(mx, r.position.y + 155), d.dica, _cabe(d.dica, f_forte, 22, r.size.x - 16.0), PAPEL.darkened(0.15) if pode else APAGADO, f_forte)
			if not c.pode_torre(tipo):
				_meio(Vector2(mx, r.position.y + 183), "Hoje não", 25, VERMELHO, f_forte)
				continue
			_arte("ouro", Rect2(r.position + Vector2(50, 160), Vector2(29, 29)))
			_texto(r.position + Vector2(82, 184), str(d.custo[0]), 27, PAPEL if pode else VERMELHO, f_forte)
		return
	var d: Dictionary = D.TORRES[tr.tipo]
	var quantas := _quantas(tr)
	_vidro(rm, 18, LINHA, 1.0, Color(0.055, 0.05, 0.085, 0.86))
	var r1 := _r_opcao(0, quantas)
	var m1 := r1.get_center().x
	if tr.nivel == 1:
		# A última melhoria é uma escolha entre dois caminhos
		var custo: int = d.custo[2]
		var pode: bool = c.ouro >= custo
		for i in 2:
			var r := _r_opcao(i, quantas)
			_carta_caminho(_aperta(r), tr.tipo, i, pode)
			_tecla(r.position + Vector2(20, 20), i + 1)
			_arte("ouro", Rect2(r.position + Vector2(50, 160), Vector2(29, 29)))
			_texto(r.position + Vector2(82, 184), str(custo), 27, PAPEL if pode else VERMELHO, f_forte)
		_meio_contornado(Vector2(rm.get_center().x, rm.position.y - 9 if not acima else rm.end.y + 27), "Escolha um caminho", 26, A.FOGO_CLARO)
	elif tr.nivel < 2:
		var custo: int = d.custo[tr.nivel + 1]
		var pode: bool = c.ouro >= custo
		_carta(_aperta(r1), 12, "carta_%s.jpg" % tr.tipo, pode, A.FOGO_CLARO)
		_tecla(r1.position + Vector2(20, 20), 1)
		_meio_contornado(Vector2(m1, r1.position.y + 104), "Melhorar", 29, PAPEL if pode else APAGADO)
		_meio_contornado(Vector2(m1, r1.position.y + 129), "nível %d" % (tr.nivel + 2), 23, PAPEL.darkened(0.2))
		_meio_contornado(Vector2(m1, r1.position.y + 154), "dano %d > %d" % [roundi(Ficha.dano_de(c, tr)), roundi(Ficha.dano_de(c, Ficha.faz_torre(tr.tipo, tr.nivel + 1)))], 23, A.FOGO_CLARO)
		_arte("ouro", Rect2(r1.position + Vector2(50, 160), Vector2(29, 29)))
		_texto(r1.position + Vector2(82, 184), str(custo), 27, PAPEL if pode else VERMELHO, f_forte)
	else:
		_carta_caminho(r1, tr.tipo, tr.caminho, true)
		_meio_contornado(Vector2(m1, r1.position.y + 182), "No máximo", 22, A.FOGO_CLARO)
	var r2 := _r_opcao(quantas - 1, quantas)
	_carta(_aperta(r2), 12, "carta_cofre.jpg", true, PAPEL.darkened(0.45))
	_meio_contornado(Vector2(r2.get_center().x, r2.position.y + 140), "Vender", 29, PAPEL)
	_arte("ouro", Rect2(r2.position + Vector2(43, 160), Vector2(29, 29)))
	_texto(r2.position + Vector2(75, 184), "+%d" % int(tr.gasto * D.VENDA), 27, PAPEL, f_forte)


# ---------- menu, pausa e fim ----------

## Onde começa a coluna do menu, à esquerda; o rival da pintura fica à direita.
func coluna() -> float:
	return esquerda + 64.0 if position.x > 0.0 else 72.0


## Cinco rostos de cada vez, com o rival de agora no meio quando dá.
func _primeiro() -> int:
	return maxi(numero - 2, 1)


func _r_rosto(i: int) -> Rect2:
	return Rect2(coluna() + i * 96, 422, 88, 108)


var R_ANTES: Rect2:
	get: return _r_rosto(numero - 1 - _primeiro())
var R_DEPOIS: Rect2:
	get: return _r_rosto(numero + 1 - _primeiro())
var R_LUTAR: Rect2:
	get: return Rect2(coluna(), 576, 332, 98)
var R_MODOS: Rect2:
	get: return Rect2(coluna() + 350, 578, 94, 94)
var R_ONLINE: Rect2:
	get: return Rect2(coluna() + 456, 578, 94, 94) if Rede.tem() else Rect2()
var R_MISSOES: Rect2:
	get: return Rect2(1264 + lado - 460, 578, 94, 94)
var R_FORJA: Rect2:
	get: return Rect2(1264 + lado - 354, 578, 94, 94)
## Quem luta por você, no canto de baixo
var R_HEROI: Rect2:
	get: return Rect2(1264 + lado - 236, 575, 236, 100)
## Uma linha só no canto de cima, da direita para a esquerda: sair (app de PC), opções, conta, cinzas e o convite
var R_SAIR: Rect2:
	get: return Rect2(1264 + lado - 54, topo + 16, 54, 54) if no_app else Rect2()
var R_OPCOES: Rect2:
	get: return Rect2(1264 + lado - (116 if no_app else 54), topo + 16, 54, 54)
## Entrar na conta; depois de entrar fica só o elmo
var R_CONTA: Rect2:
	get:
		var l := 54.0 if progresso.com_login() else 150.0
		return Rect2(R_OPCOES.position.x - 8 - l, topo + 16, l, 54) if _tem_conta() else Rect2()
## "Virar app" no celular, "App de PC" no navegador do computador, "Atualizar" no app de PC antigo; vazio não aparece
var convite := ""
var R_APP: Rect2:
	get: return Rect2(_fim_cinzas() - _larg_cinzas() - 210, topo + 16, 202, 54) if convite != "" else Rect2()
func _tem_conta() -> bool:
	return Conta.tem() or no_app


var R_VOLTAR: Rect2:
	get: return Rect2(esquerda + 16, topo + 16, 150, 54)


func _r_forja(i: int) -> Rect2:
	# Cinco em cima, quatro embaixo no meio, em cada página
	i %= D.FORJA_PAGINA
	return Rect2(42 + i * 241 if i < 5 else 162.5 + (i - 5) * 241, 98 if i < 5 else 366, 231, 254)


## Qual página da Forja está aberta, e as duas abas embaixo das cartas
var pagina_forja := 0

func _r_pagina(i: int) -> Rect2:
	return Rect2(392 + i * 254, 632, 242, 58)


func _r_modo(i: int) -> Rect2:
	return Rect2(48 + i * 239, 124, 228, 500)


## As quatro cartas da Build, os três números em cima e as seis cartas das escolhas
func _r_parte(i: int) -> Rect2:
	return Rect2(48 + i * 299, 124, 286, 500)


func _r_build(i: int) -> Rect2:
	return Rect2(946 + i * 98, 32, 88, 58)


func _r_seis(i: int) -> Rect2:
	return Rect2(48 + i * 199, 124, 188, 480)


func _r_heroi(i: int) -> Rect2:
	return Rect2(160 + i * 326, 106, 308, 480)


## Embaixo de cada herói: abre o treino dele
func _r_treinar(i: int) -> Rect2:
	return Rect2(160 + i * 326, 600, 308, 66)


## Os dois dons de cada linha do treino
func _r_dom(i: int, k: int) -> Rect2:
	return Rect2(_x_online() + k * 292, 212 + i * 158, 280, 104)


func _r_aba(i: int) -> Rect2:
	return Rect2(_x_online() + 172 + i * 101, 34, 96, 54)


func _r_missao(i: int) -> Rect2:
	return Rect2(210, 126 + i * 170, 860, 154)


func _r_recebe(i: int) -> Rect2:
	var r := _r_missao(i)
	return Rect2(r.end.x - 214, r.get_center().y - 38, 194, 76)


func _r_final(i: int) -> Rect2:
	if estado == "pausa":
		return [Rect2(532, 360, 506, 78), Rect2(532, 454, 246, 64), Rect2(792, 454, 246, 64)][i]
	# Depois de vencer um duelo são quatro botões: o próximo, repetir mais difícil, Forja e Menu
	if _pode_repetir():
		return Rect2(_lado_fim() + [0, 0, 292, 292][i], [556, 642, 642, 556][i], 280, [74, 56, 56, 74][i])
	return Rect2(_lado_fim() + [0, 296, 442][i], 572, [280, 130, 130][i], 84)


func _pode_repetir() -> bool:
	return estado == "fim" and duelo.vencedor == 0 and duelo.modo == "duelo" and not online


## No fim, os textos ficam do lado vazio da pintura: o herói vence à esquerda, o rival à direita.
func _lado_fim() -> float:
	return 1280.0 + lado - 64.0 - 572.0 if duelo.vencedor == 0 else coluna()


func _veu(a: float) -> void:
	hud.draw_rect(Rect2(-800, -600, 2900, 2000), Color(0.03, 0.03, 0.05, a))


## Troca o duelo do menu; a pintura do mapa entra por cima da outra.
func _escolhe(n: int) -> void:
	numero = clampi(n, 1, progresso.liberado)
	_pinta(_retrato(numero))


## Cada rival tem a sua pintura.
static func _retrato(n: int) -> String:
	return "r%d" % ((n - 1) % D.NOMES_RIVAIS.size() + 1)


func _pinta(nome: String) -> void:
	if nome == pintura:
		return
	pintura_antes = pintura if pintura != "" else nome
	pintura = nome
	pintura_t = 0.0
	# Só as duas que estão na tela ficam na memória
	for k in _pecas.keys():
		if k.begins_with("tela_") and k != "tela_%s.jpg" % pintura and k != "tela_%s.jpg" % pintura_antes:
			_pecas.erase(k)


## A pintura cobre a tela inteira, seja qual for o formato do aparelho, e se aproxima devagar.
## "leitura" é o lado onde ficam os textos: -1 esquerda, 1 direita, 0 nenhum.
## Em tela comprida o corte é embaixo: em cima ficam as cabeças.
func _desenha_fundo() -> void:
	var leitura := 0
	if estado == "menu" or (estado == "fim" and duelo.vencedor != 0):
		leitura = -1
	elif estado in ["fim", "online", "treino"]:
		leitura = 1
	var tela := get_viewport_rect().size
	for par in [[pintura_antes, 1.0], [pintura, smoothstep(0.0, 1.0, pintura_t)]]:
		if par[1] <= 0.0 or (par[0] == pintura_antes and pintura_t >= 1.0 and pintura != pintura_antes):
			continue
		var tx: Texture2D = _peca("tela_%s.jpg" % par[0])
		# A que entra vem um pouco de perto e assenta
		var chega := 0.05 * (1.0 - pintura_t) * (1.0 - pintura_t) if par[0] == pintura else 0.0
		var e := maxf(tela.x / tx.get_width(), tela.y / tx.get_height()) * (1.05 + 0.03 * sin(t * 0.12) + chega)
		var tam := tx.get_size() * e
		fundo.draw_texture_rect(tx, Rect2(-position + (tela - tam) * Vector2(0.5 - leitura * 0.4, 0.06), tam), false, Color(1, 1, 1, par[1]))


## Escurece por cima da pintura, para os textos lerem.
func _desenha_pintura(escuro: float, leitura := 0) -> void:
	var tela := get_viewport_rect().size
	hud.draw_rect(Rect2(-position, tela), Color(0.02, 0.015, 0.02, escuro))
	var ini := -position
	var fim := tela - position
	var cor := Color(0.025, 0.018, 0.03)
	if leitura != 0:
		var x0 := ini.x if leitura < 0 else fim.x
		var x1 := x0 - leitura * tela.x * 0.30
		var x2 := x0 - leitura * tela.x * 0.68
		for par in [[x0, x1, 0.86, 0.70], [x1, x2, 0.70, 0.0]]:
			hud.draw_polygon(PackedVector2Array([Vector2(par[0], ini.y), Vector2(par[1], ini.y), Vector2(par[1], fim.y), Vector2(par[0], fim.y)]),
				PackedColorArray([Color(cor, par[2]), Color(cor, par[3]), Color(cor, par[3]), Color(cor, par[2])]))
	hud.draw_polygon(PackedVector2Array([Vector2(ini.x, fim.y - 200), Vector2(fim.x, fim.y - 200), fim, Vector2(ini.x, fim.y)]),
		PackedColorArray([Color(cor, 0), Color(cor, 0), Color(cor, 0.7), Color(cor, 0.7)]))


## 0 a 1: a peça de número "i" chega um pouco depois da anterior e passa do ponto antes de assentar.
func _surge(i: int) -> float:
	var k := clampf((t - entrou - i * 0.045) / 0.38, 0.0, 1.0) - 1.0
	return 1.0 + 2.4 * k * k * k + 1.4 * k * k


## Peça que o dedo acabou de tocar afunda e volta.
func _aperta(r: Rect2) -> Rect2:
	if toque_t > 0.0 and r.has_point(toque_p):
		return r.grow(-minf(r.size.x, r.size.y) * 0.05 * toque_t)
	var chave := r.position.round()
	if r.has_point(rato):
		if _sobre[0] != chave:
			_solta = _sobre
			_sobre = [chave, 0.0]
		return r.grow(minf(minf(r.size.x, r.size.y) * 0.035, 5.0) * ease(_sobre[1], 0.4))
	if _solta[1] > 0.0 and _solta[0] == chave:
		return r.grow(minf(minf(r.size.x, r.size.y) * 0.035, 5.0) * _solta[1])
	return r


# ---------- cartas ilustradas ----------

var _luva: GradientTexture2D
## Recortes prontos: refazer cada um a cada quadro pesa no celular
var _recortes := {}

## Imagem recortada em cantos redondos. "parte" é o pedaço da imagem, em pixels dela.
func _quadro(r: Rect2, canto: float, tx: Texture2D, parte: Rect2, cor := Color.WHITE) -> void:
	var chave := [r.size, canto, parte, tx.get_size()]
	if _recortes.has(chave):
		hud.draw_mesh(_recortes[chave], tx, Transform2D(0.0, r.position), cor)
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tam := tx.get_size()
	for q in 4:
		var c: Vector2 = [r.position + Vector2(canto, canto), Vector2(r.end.x - canto, r.position.y + canto), r.end - Vector2(canto, canto), Vector2(r.position.x + canto, r.end.y - canto)][q]
		for k in 6:
			var a := PI + (q + k / 5.0) * PI / 2.0
			var p := c + Vector2(cos(a), sin(a)) * canto
			pts.append(p)
			uvs.append((parte.position + (p - r.position) / r.size * parte.size) / tam)
	if _recortes.size() < 300 and toque_t <= 0.0 and not (_sobre[1] < 1.0 or _solta[1] > 0.0):
		var v := PackedVector2Array()
		var leque := PackedInt32Array()
		for i in pts.size():
			v.append(pts[i] - r.position)
			if i > 1:
				leque.append_array([0, i - 1, i])
		var partes := []
		partes.resize(Mesh.ARRAY_MAX)
		partes[Mesh.ARRAY_VERTEX] = v
		partes[Mesh.ARRAY_TEX_UV] = uvs
		partes[Mesh.ARRAY_INDEX] = leque
		_recortes[chave] = ArrayMesh.new()
		_recortes[chave].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	hud.draw_colored_polygon(pts, cor, uvs, tx)


## O maior pedaço da imagem com o formato do quadro, em volta do ponto "foco" (0 a 1).
static func _corta(tx: Texture2D, formato: Vector2, foco := Vector2(0.5, 0.42), perto := 1.0) -> Rect2:
	var tam := tx.get_size()
	var e := minf(tam.x / formato.x, tam.y / formato.y) / perto
	var p := formato * e
	return Rect2((tam * foco - p / 2.0).clamp(Vector2.ZERO, tam - p), p)


## Carta: ilustração inteira, sombra embaixo para os textos, moldura fina e luz quando está acesa.
func _carta(r: Rect2, canto: int, arte: String, acesa: bool, brilho := A.FOGO, foco := Vector2(0.5, 0.42), perto := 1.0) -> void:
	var tx := _peca(arte)
	_vidro(r.grow(1), canto + 1, Color(0, 0, 0, 0), 1.0, Color(0.02, 0.015, 0.03, 1.0), Color(brilho, 0.26) if acesa else Color(0, 0, 0, 0.55), 12 if acesa else 9)
	_quadro(r, canto, tx, _corta(tx, r.size, foco, perto), Color.WHITE if acesa else Color(0.46, 0.45, 0.52))
	if _luva == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
		g.colors = PackedColorArray([Color(0.03, 0.02, 0.04, 0.10), Color(0.03, 0.02, 0.04, 0.0), Color(0.03, 0.02, 0.04, 0.80), Color(0.03, 0.02, 0.04, 0.96)])
		_luva = GradientTexture2D.new()
		_luva.gradient = g
		_luva.fill_to = Vector2(0, 1)
		_luva.width = 8
		_luva.height = 128
	_quadro(r, canto, _luva, Rect2(Vector2.ZERO, _luva.get_size()))
	# Moldura dupla: fio escuro por dentro, fio claro por fora
	_vidro(r.grow(-3), maxi(canto - 3, 2), Color(0, 0, 0, 0.45), 1.0, Color(0, 0, 0, 0))
	_vidro(r, canto, Color(brilho.lightened(0.25), 0.95) if acesa else Color(1, 1, 1, 0.20), 1.0, Color(0, 0, 0, 0))


## Rosto do rival "n", da folha rostos.jpg.
func _rosto(r: Rect2, canto: float, n: int, cor := Color.WHITE) -> void:
	var tx := _peca("rostos.jpg")
	var w := tx.get_width() / 10.0
	var h := float(tx.get_height())
	var formato := r.size
	var e := minf(w / formato.x, h / formato.y)
	var p := formato * e
	_quadro(r, canto, tx, Rect2(Vector2(((n - 1) % 10) * w + (w - p.x) / 2.0, (h - p.y) * 0.35), p), cor)


func _cadeado(p: Vector2, e: float, cor: Color) -> void:
	hud.draw_arc(p - Vector2(0, 5 * e), 6.5 * e, PI, TAU, 16, cor, 3.2 * e, true)
	hud.draw_rect(Rect2(p + Vector2(-10, -5) * e, Vector2(20, 16) * e), cor)
	hud.draw_circle(p + Vector2(0, 2) * e, 2.4 * e, Color(0.05, 0.04, 0.07))


## Brasas subindo na frente de tudo.
func _desenha_brasas() -> void:
	var tela := get_viewport_rect().size
	for i in 34:
		var sorte := fmod(i * 0.618034, 1.0)
		var vida := fmod(t * (0.07 + 0.06 * sorte) + sorte * 7.3, 1.0)
		var p := Vector2(fmod(i * 0.381966 + 0.05 * sin(t * 0.7 + i), 1.0) * tela.x + 40.0 * sin(vida * 5.0 + i), tela.y * (1.05 - vida * 1.1)) - position - olhar * (6.0 + 26.0 * sorte)
		var a := sin(vida * PI) * (0.55 + 0.45 * sin(t * 6.0 + i * 2.0))
		A.brilho(hud, p, 5.0 + 9.0 * sorte, Color(1.0, 0.42, 0.10, 0.75 * a))
		hud.draw_circle(p, 1.2 + 1.3 * sorte, Color(1.0, 0.82, 0.5, a))


## Peças e pinturas do menu ficam na memória depois de abertas: o desenho não segura a imagem sozinho.
var _pecas := {}

func _peca(nome: String) -> Texture2D:
	if not _pecas.has(nome):
		_pecas[nome] = load("res://arte/menu/" + nome)
	return _pecas[nome]


## As cartas da partida são lidas antes, uma de cada vez: abrir o menu de torres não pode travar a luta.
var _fila_cartas: Array = []
var _fila_t := 1.5

func _enche_fila() -> void:
	_fila_cartas.clear()
	var tipos: Array = D.ORDEM_TORRES.filter(func(x): return not progresso.tem_build() or x in progresso.build().torres)
	for x in tipos + D.ORDEM_TORRES.filter(func(x): return not x in tipos):
		_fila_cartas.append("carta_%s.jpg" % x)
	for x in CARTA_ENVIO:
		_fila_cartas.append("carta_%s.jpg" % x)
	for h in ["golpe", "muralha", "rajada", "nevasca", "meteoro", "espinhos"]:
		_fila_cartas.append("poder_%s.jpg" % h)
	_fila_cartas.append("carta_cofre.jpg")
	for x in tipos:
		for i in 2:
			_fila_cartas.append("caminho_%s_%d.jpg" % [x, i])
	for r in D.RELIQUIAS:
		_fila_cartas.append("reliquia_%s.jpg" % r.id)
	_fila_cartas = _fila_cartas.filter(func(n): return not _pecas.has(n) and ResourceLoader.exists("res://arte/menu/" + n))


func _adianta_cartas(dt: float) -> void:
	_fila_t -= dt
	if _fila_t > 0.0 or _fila_cartas.is_empty():
		return
	_fila_t = 0.1 if _no_menu() else 0.3
	_peca(_fila_cartas.pop_front())


## No menu, que é leve, dá para saber se a tela anda a 60 ou a 30 (economia de bateria).
var _tela := [0, 0]

func _mede_tela(dt: float) -> void:
	_tela[0] += 1
	if dt > 0.028 and dt < 0.040:
		_tela[1] += 1
	if _tela[0] >= 90:
		Partida3D.tela_30 = _tela[1] > 70
		_tela = [0, 0]


func _arte(nome: String, r: Rect2, cor := Color.WHITE) -> void:
	hud.draw_texture_rect(_peca(nome + ".png"), r, false, cor)


## Texto com contorno escuro, para ler em cima da pintura.
func _titulo(p: Vector2, s: String, tam: int, cor: Color, fonte: Font) -> void:
	hud.draw_string_outline(fonte, p - Vector2(500, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 1000, tam, 12, Color(0.03, 0.015, 0.02, 0.9))
	_meio(p, s, tam, cor, fonte)


## Galeria dos rivais: os vencidos levam uma chama; os que ainda não chegaram, um cadeado.
func _desenha_galeria() -> void:
	for i in 5:
		var n := _primeiro() + i
		var r := _r_rosto(i)
		r.position.y += 26.0 * (1.0 - _surge(i + 3))
		r.position.x += clampf(_primeiro() - gal_x, -1.0, 1.0) * 96.0
		var este := n == numero
		var preso := n > progresso.liberado
		if este:
			r = r.grow(5)
		r = _aperta(r)
		_vidro(r.grow(1), 13, Color(0, 0, 0, 0), 1.0, Color(0.02, 0.015, 0.03), Color(1, 0.42, 0.10, 0.40) if este else Color(0, 0, 0, 0.55), 15 if este else 8)
		_rosto(r, 12, n, Color.WHITE if este else (Color(0.34, 0.34, 0.42) if preso else Color(0.62, 0.60, 0.64)))
		_vidro(r, 12, A.FOGO_CLARO if este else Color(1, 1, 1, 0.12 if preso else 0.28), 1.0, Color(0, 0, 0, 0))
		if preso:
			_cadeado(r.get_center(), 1.0, Color(PAPEL, 0.75))
		else:
			_contornado(r.position + Vector2(9, 24), str(n), 19, PAPEL if este else PAPEL.darkened(0.2))
			if n < progresso.liberado:
				A.chama(hud, Vector2(r.end.x - 15, r.end.y - 6), 13, t + n)


func _desenha_menu() -> void:
	_desenha_pintura(0.0, -1)
	_desenha_brasas()
	var r := D.rival_do_duelo(numero)
	# Texto do rival entra de lado quando ele muda
	var x := coluna() - 30.0 * (1.0 - pintura_t) * (1.0 - pintura_t)
	var some := clampf(pintura_t * 1.6, 0.0, 1.0)
	var tam := 78
	while tam > 48 and f_titulo.get_string_size(r.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 540.0:
		tam -= 2
	_esquerda(Vector2(x, 288), "Duelo %s" % str(numero), 26, Color(A.FOGO, some), f_forte)
	hud.draw_circle(Vector2(x + 14 + f_forte.get_string_size("Duelo " + str(numero), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x, 280), 3, Color(PAPEL, 0.6 * some))
	_esquerda(Vector2(x + 28 + f_forte.get_string_size("Duelo " + str(numero), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x, 288), D.TODOS[r.mapa].nome, 26, Color(PAPEL.darkened(0.12), some), f_forte)
	if progresso.vezes(numero) > 0:
		var xv := x + 28 + f_forte.get_string_size("Duelo " + str(numero), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + f_forte.get_string_size(D.TODOS[r.mapa].nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		hud.draw_circle(Vector2(xv + 14, 280), 3, Color(PAPEL, 0.6 * some))
		_esquerda(Vector2(xv + 28, 288), "%dª vez, mais difícil" % (progresso.vezes(numero) + 1), 26, Color(A.FOGO_CLARO, some), f_forte)
	_esquerda(Vector2(x - 2, 352), r.nome, tam, Color(PAPEL, some), f_titulo)
	var gp: Dictionary = D.poder(r.poder)
	_esquerda(Vector2(x, 387), gp.nome + ":", 23, Color(A.FOGO_CLARO, some), f_forte)
	_esquerda(Vector2(x + 8 + f_forte.get_string_size(gp.nome + ":", HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x, 387), gp.dica, 23, Color(PAPEL.darkened(0.1), some), f_forte)
	# Fio que separa o rival da galeria
	hud.draw_polygon(PackedVector2Array([Vector2(coluna(), 402), Vector2(coluna() + 472, 402), Vector2(coluna() + 472, 404), Vector2(coluna(), 404)]),
		PackedColorArray([Color(A.FOGO, 0.9), Color(A.FOGO, 0), Color(A.FOGO, 0), Color(A.FOGO, 0.9)]))
	_desenha_galeria()
	_aceso(_chega(R_LUTAR, 4), "Lutar", 58, f_titulo)
	_quadrado(_chega(R_MODOS, 6), "ic_modos", "Modos", true)
	_desenha_chip_heroi()
	if Rede.tem():
		_quadrado(_chega(R_ONLINE, 7), "ic_online", "Online", true)
	_quadrado(_chega(R_FORJA, 9), "ic_forja", "Forja", true)
	if D.FORJA.any(func(f): return progresso.pode_forjar(f.id)):
		_sinal(_chega(R_FORJA, 9))
	_quadrado(_chega(R_MISSOES, 8), "ic_missoes", "Missões", true)
	if progresso.tem_missao_pronta():
		_sinal(_chega(R_MISSOES, 8))
	_redondo(R_OPCOES, "ic_opcoes", "Opções")
	if R_SAIR.size.x > 0.0:
		_redondo(R_SAIR, "ic_sair", "Sair do jogo")
	if convite != "":
		var ra := _aperta(R_APP)
		if atualiza and atualiza.fase == "tem":
			A.brilho(hud, ra.get_center(), 170, Color(1.0, 0.5, 0.15, 0.55 + 0.25 * sin(t * 3.0)))
		_vidro(ra, 27, Color(A.FOGO_CLARO, 0.55))
		_arte("ic_baixa", Rect2(ra.position + Vector2(6, 4), Vector2(46, 46)))
		_texto(ra.position + Vector2(58, 36), convite, _cabe(convite, f_forte, 27, 132), PAPEL, f_forte)
		if atualiza and atualiza.fase == "baixando":
			hud.draw_rect(Rect2(ra.position.x + 58, ra.end.y - 11, 126, 4), Color(1, 1, 1, 0.18))
			hud.draw_rect(Rect2(ra.position.x + 58, ra.end.y - 11, 126 * atualiza.parte(), 4), A.FOGO_CLARO)
	if _tem_conta():
		if progresso.com_login():
			_redondo(R_CONTA, "ic_conta", "Sua conta")
			var cc := R_CONTA.end - Vector2(10, 10)
			hud.draw_circle(cc, 7, Color(0.05, 0.04, 0.07), true, -1, true)
			hud.draw_circle(cc, 5, Color(0.45, 0.95, 0.45), true, -1, true)
		else:
			var rc := _aperta(R_CONTA)
			_vidro(rc, 27)
			_arte("ic_conta", Rect2(rc.position + Vector2(6, 4), Vector2(46, 46)))
			_texto(rc.position + Vector2(58, 36), "Conta", 27, PAPEL, f_forte)
	_bolso()
	if aviso_t > 0.0:
		var larg := f_forte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 44
		# Com um convite na linha de cima, o aviso desce para não tapar o botão
		var ya := topo + (84.0 if convite != "" else 20.0)
		_vidro(Rect2(640 - larg / 2, ya, larg, 48), 24, Color(A.FOGO_CLARO, 0.8), minf(aviso_t * 2.0, 1.0), Color(0.05, 0.04, 0.08, 0.95))
		_meio(Vector2(640, ya + 33), aviso, 26, Color(PAPEL, minf(aviso_t * 2.0, 1.0)), f_forte)


## Retrato de quem luta por você; o toque abre a escolha.
func _desenha_chip_heroi() -> void:
	var r := _aperta(_chega(R_HEROI, 10))
	var h: Dictionary = D.HEROIS[progresso.heroi]
	_vidro(r, 20, Color(1, 1, 1, 0.20), 1.0, Color(0.055, 0.05, 0.085, 0.78))
	var foto := Rect2(r.position + Vector2(8, 8), Vector2(84, 84))
	var tx := _peca(ARTE_HEROI[progresso.heroi])
	_quadro(foto, 15, tx, _corta(tx, foto.size, FOCO_HEROI[progresso.heroi], 1.5))
	_vidro(foto, 15, Color(COR_HEROI[progresso.heroi], 0.9), 1.0, Color(0, 0, 0, 0))
	_texto(r.position + Vector2(106, 46), h.nome, 28, PAPEL, f_forte)
	_texto(r.position + Vector2(106, 74), "Build %s" % str(progresso.qual_build + 1) if progresso.tem_build() else "Nível %d" % progresso.treino_de(progresso.heroi)[0], 23, A.FOGO_CLARO, f_forte)
	if progresso.falta_dom(progresso.heroi) or progresso.build_nova():
		_sinal(R_HEROI)


const ARTE_HEROI := {"guardiao": "carta_guardiao.jpg", "arqueira": "heroi_arqueira.jpg", "mago": "heroi_mago.jpg"}
const FOCO_HEROI := {"guardiao": Vector2(0.5, 0.36), "arqueira": Vector2(0.52, 0.36), "mago": Vector2(0.52, 0.25)}
const COR_HEROI := {"guardiao": Color(1.0, 0.55, 0.2), "arqueira": Color(0.55, 1.0, 0.4), "mago": Color(0.4, 0.8, 1.0)}

## Cinco cartas grandes: cada uma já começa o seu modo.
const MODOS := ["duelo", "guerra", "semfim", "torre", "desafio"]
const NOME_MODO := {"duelo": "Duelo", "guerra": "Guerra", "semfim": "Sem Fim", "torre": "Torre dos Reis"}
## Modo já escolhido, esperando a pessoa acertar herói e build ("" = veio pela carta do herói, só para mexer)
var preparo := ""

func _prepara(modo: String) -> void:
	preparo = modo
	estado = "build" if progresso.tem_build() else "herois"
	progresso.viu_build()
	_pinta("herois")


## O botão Lutar da preparação. Antes de ter build a tela é a dos heróis, e ele fica no alto.
func _r_partir() -> Rect2:
	return Rect2(440, 634, 400, 78) if estado == "build" else Rect2(916, 22, 316, 74)


func _parte_para_a_luta(p: Vector2) -> bool:
	if preparo == "" or not (estado == "build" or (estado == "herois" and not progresso.tem_build())) or not _r_partir().has_point(p):
		return false
	som.toca("onda", 0.0)
	_pelo_portao(comeca.bind(numero, preparo))
	return true

func _desenha_modos() -> void:
	_desenha_pintura(0.52)
	_desenha_brasas()
	_volta_topo()
	_bolso()
	_titulo(Vector2(640, 88), "Modos de jogo", 72, A.FOGO_CLARO, f_titulo)
	var r_nome: String = D.rival_do_duelo(numero).nome
	var hoje := _hoje()
	var feito_hoje := progresso.desafio_de(hoje)
	for i in MODOS.size():
		var m: Array = [
			["modo_duelo.jpg", "Duelo", "Defenda o seu campo e ataque o do rival", "Contra " + r_nome, A.FOGO],
			["modo_guerra.jpg", "Guerra", "Os dois castelos na mesma tela, tropa contra tropa", "Contra " + r_nome, Color(1.0, 0.32, 0.22)],
			["modo_semfim.jpg", "Sem Fim", "Ondas que não acabam. Até onde você aguenta?", "Recorde: onda %d" % progresso.recorde if progresso.recorde > 0 else "Sem recorde ainda", Color(0.35, 0.95, 0.75)],
			["modo_torre.jpg", "Torre dos Reis", "Dez reis em sequência, e a chama não volta", "Todos derrubados!" if progresso.torre >= 10 else ("Melhor: %d de 10" % progresso.torre if progresso.torre > 0 else "Ninguém caiu ainda"), Color(1.0, 0.25, 0.3)],
			["modo_desafio.jpg", "Desafio do Dia", D.desafio_do_dia(hoje).regra.nome + ". Herói do dia, igual para todos", "Hoje: onda %d" % feito_hoje if feito_hoje > 0 else "Ainda não jogou hoje", Color(1.0, 0.8, 0.3)]][i]
		var r := _r_modo(i)
		r.position.y += 60.0 * (1.0 - _surge(i * 2))
		r = _aperta(r)
		_carta(r, 20, m[0], true, m[4])
		var x := r.get_center().x
		_titulo(Vector2(x, r.end.y - 142), m[1], _cabe(m[1], f_titulo, 54, 212), PAPEL, f_titulo)
		hud.draw_multiline_string(f_forte, Vector2(x - 104, r.end.y - 110), m[2], HORIZONTAL_ALIGNMENT_CENTER, 208, 23, 3, PAPEL.darkened(0.06))
		_meio(Vector2(x, r.end.y - 20), m[3], _cabe(m[3], f_forte, 23, 208), m[4].lightened(0.35), f_forte)
	_meio(Vector2(640, 668), "Toque num modo para escolher herói e build", 26, PAPEL.darkened(0.12), f_forte)


func _desenha_herois() -> void:
	_desenha_pintura(0.46)
	_desenha_brasas()
	_volta_topo()
	_titulo(Vector2(640, 84), "Escolha seu herói", 72, A.FOGO_CLARO, f_titulo)
	for i in 3:
		var id: String = D.ORDEM_HEROIS[i]
		var h: Dictionary = D.HEROIS[id]
		var meu: bool = progresso.heroi == id
		var tem := progresso.tem_heroi(id)
		var r := _r_heroi(i)
		r.position.y += 60.0 * (1.0 - _surge(i * 2))
		if meu:
			A.brilho(hud, r.get_center(), 330, Color(COR_HEROI[id], 0.26 + 0.05 * sin(t * 2.4)))
		r = _aperta(r)
		_carta(r, 20, ARTE_HEROI[id], meu, COR_HEROI[id], FOCO_HEROI[id])
		var x := r.get_center().x
		_titulo(Vector2(x, r.end.y - 168), h.nome, 56, PAPEL if tem else APAGADO, f_titulo)
		for k in 3:
			_meio(Vector2(x, r.end.y - 132 + k * 29), h.dicas[k], _cabe(h.dicas[k], f_forte, 24, 288), PAPEL.darkened(0.08) if tem else APAGADO, f_forte)
		var s := "Lutando por você" if meu else ("Toque para escolher" if tem else "Vença o Duelo %s" % str(h.duelo - 1))
		_meio(Vector2(x, r.end.y - 22), s, 25, COR_HEROI[id].lightened(0.3) if meu else (A.FOGO_CLARO if tem else VERMELHO.lightened(0.25)), f_forte)
		if not tem:
			_cadeado(Vector2(x, r.position.y + 150), 3.0, Color(PAPEL, 0.8))
			continue
		var b := _aperta(_r_treinar(i))
		_vidro(b, 18, Color(COR_HEROI[id], 0.75), 1.0, Color(0.055, 0.05, 0.085, 0.86))
		var tr := progresso.treino_de(id)
		_texto(b.position + Vector2(20, 32), "Nível %d" % tr[0], 27, PAPEL, f_forte)
		_texto(b.position + Vector2(b.size.x - 20 - f_forte.get_string_size("Treino", HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x, 32), "Treino", 25, COR_HEROI[id].lightened(0.3), f_forte)
		_barra(Rect2(b.position + Vector2(20, 44), Vector2(b.size.x - 40, 10)), 1.0 if tr[0] >= D.TREINO_MAX else tr[1] / float(D.treino_custo(tr[0])), COR_HEROI[id])
		if progresso.falta_dom(id):
			_sinal(_r_treinar(i))
	if preparo != "" and not progresso.tem_build():
		_aceso(_r_partir(), "Lutar", 46, f_titulo)
		_meio(Vector2(640, 702), "A build completa abre depois do Duelo %s" % str(D.BUILD_DUELO), 23, PAPEL.darkened(0.15), f_forte)
		return
	_meio(Vector2(640, 702), "Nos duelos online quem luta é sempre o Guardião", 23, PAPEL.darkened(0.15), f_forte)


const COR_SELO := {"caca": Color(1.0, 0.78, 0.3), "brasa": Color(1.0, 0.45, 0.15), "gelo": Color(0.5, 0.85, 1.0), "trovao": Color(0.72, 0.5, 1.0), "praga": Color(0.5, 1.0, 0.3), "sangue": Color(1.0, 0.25, 0.3)}
const COR_TORRE := {"arqueiros": Color(1.0, 0.7, 0.3), "braseiro": Color(1.0, 0.45, 0.15), "sino": Color(0.7, 0.45, 1.0), "balista": Color(1.0, 0.8, 0.5), "obelisco": Color(0.45, 0.8, 1.0), "caldeirao": Color(0.5, 1.0, 0.3)}


## O que falta para ganhar uma arma ou um selo.
func _como_abre(item: Dictionary) -> String:
	var a: Dictionary = item.get("abre", {})
	if a.has("duelo"):
		return "Vença o Duelo %s" % str(a.duelo)
	return "Torre: %d reis" % a.get("torre", 0)


## A Build em uso: herói, torres, arma e selo. Cada carta abre a sua escolha.
func _desenha_build() -> void:
	_desenha_pintura(0.52)
	_desenha_brasas()
	_volta_topo()
	_titulo(Vector2(640, 88), NOME_MODO.get(preparo, "Sua build"), 72, A.FOGO_CLARO, f_titulo)
	for i in 3:
		var sou: bool = progresso.qual_build == i
		var rb := _aperta(_r_build(i))
		_vidro(rb, 16, Color(A.FOGO_CLARO, 0.95) if sou else Color(1, 1, 1, 0.22), 1.0, Color(0.36, 0.13, 0.05, 0.92) if sou else Color(0.055, 0.05, 0.085, 0.80))
		_meio(rb.get_center() + Vector2(0, 11), str(i + 1), 32, PAPEL if sou else PAPEL.darkened(0.25), f_forte)
	var b := progresso.build()
	var h: Dictionary = D.HEROIS[b.heroi]
	var ar: Dictionary = D.ARMAS[b.heroi][b.arma]
	var se: Dictionary = D.SELOS[b.selo]
	var partes := [
		[ARTE_HEROI[b.heroi], COR_HEROI[b.heroi], "Herói", h.nome, "Nível %d. %s" % [progresso.treino_de(b.heroi)[0], h.titulo]],
		["", A.FOGO, "Torres", "", ""],
		["arma_%s.jpg" % ar.id, COR_HEROI[b.heroi], "Arma", ar.nome, ar.dica],
		["selo_%s.jpg" % b.selo, COR_SELO[b.selo], "Selo", se.nome.trim_prefix("Selo ").trim_prefix("da ").trim_prefix("do ").trim_prefix("de "), se.dica]]
	for i in 4:
		var q: Array = partes[i]
		var r := _r_parte(i)
		r.position.y += 60.0 * (1.0 - _surge(i * 2))
		r = _aperta(r)
		var x := r.get_center().x
		if i == 1:
			_vidro(r, 20, Color(A.FOGO.lightened(0.25), 0.95), 1.0, Color(0.03, 0.025, 0.045, 0.92), Color(A.FOGO, 0.26), 12)
			for k in b.torres.size():
				var tipo: String = b.torres[k]
				var rt := Rect2(r.position + Vector2(12 + (k % 2) * 134, 52 + (k >> 1) * 196), Vector2(128, 188))
				_carta(rt, 12, "carta_%s.jpg" % tipo, true, COR_TORRE[tipo])
				_meio_contornado(Vector2(rt.get_center().x, rt.end.y - 14), D.TORRES[tipo].nome, _cabe(D.TORRES[tipo].nome, f_forte, 23, 118), PAPEL)
		else:
			_carta(r, 20, q[0], true, q[1], FOCO_HEROI[b.heroi] if i == 0 else Vector2(0.5, 0.42))
			_titulo(Vector2(x, r.end.y - 122), q[3], _cabe(q[3], f_titulo, 56, 262), PAPEL, f_titulo)
			hud.draw_multiline_string(f_forte, Vector2(x - 128, r.end.y - 88), q[4], HORIZONTAL_ALIGNMENT_CENTER, 256, 24, 2, PAPEL.darkened(0.06))
		_meio_contornado(Vector2(x, r.position.y + 36), q[2], 27, q[1].lightened(0.45))
		_meio(Vector2(x, r.end.y - 16), "Toque para trocar", 23, A.FOGO_CLARO, f_forte)
	if progresso.falta_dom(b.heroi):
		_sinal(_r_parte(0))
	if preparo != "":
		_aceso(_r_partir(), "Lutar", 50, f_titulo)
		return
	_meio(Vector2(640, 668), "Vale em todos os modos, menos no Online e no Desafio do Dia", 25, PAPEL.darkened(0.12), f_forte)


func _desenha_armas() -> void:
	_desenha_pintura(0.52)
	_desenha_brasas()
	_volta_topo()
	var quem := progresso.heroi
	_titulo(Vector2(640, 84), "Arma: " + D.HEROIS[quem].nome, 72, A.FOGO_CLARO, f_titulo)
	for i in 3:
		var a: Dictionary = D.ARMAS[quem][i]
		var meu: bool = progresso.build().arma == i
		var tem := progresso.tem_item(a)
		var r := _r_heroi(i)
		r.position += Vector2(0, 20.0 + 60.0 * (1.0 - _surge(i * 2)))
		r = _aperta(r)
		_carta(r, 20, "arma_%s.jpg" % a.id, meu, COR_HEROI[quem])
		var x := r.get_center().x
		_titulo(Vector2(x, r.end.y - 134), a.nome, _cabe(a.nome, f_titulo, 56, 284), PAPEL if tem else APAGADO, f_titulo)
		_meio(Vector2(x, r.end.y - 98), a.dica, _cabe(a.dica, f_forte, 25, 288), Color("a8e08a") if tem else APAGADO, f_forte)
		_meio(Vector2(x, r.end.y - 68), a.mas, _cabe(a.mas, f_forte, 25, 288), (PAPEL.darkened(0.15) if i == 0 else VERMELHO.lightened(0.3)) if tem else APAGADO, f_forte)
		_meio(Vector2(x, r.end.y - 22), "Em uso" if meu else ("Toque para usar" if tem else _como_abre(a)), 25, COR_HEROI[quem].lightened(0.3) if meu else (A.FOGO_CLARO if tem else VERMELHO.lightened(0.25)), f_forte)
		if not tem:
			_cadeado(Vector2(x, r.position.y + 150), 3.0, Color(PAPEL, 0.8))


func _desenha_seis(torres: bool) -> void:
	_desenha_pintura(0.52)
	_desenha_brasas()
	_volta_topo()
	var b := progresso.build()
	_titulo(Vector2(640, 88), "Escolha quatro torres" if torres else "Escolha um selo", 72, A.FOGO_CLARO, f_titulo)
	for i in 6:
		var id: String = D.ORDEM_TORRES[i] if torres else D.ORDEM_SELOS[i]
		var d: Dictionary = D.TORRES[id] if torres else D.SELOS[id]
		var meu: bool = b.torres.has(id) if torres else b.selo == id
		var tem: bool = torres or progresso.tem_item(d)
		var cor: Color = COR_TORRE[id] if torres else COR_SELO[id]
		var r := _r_seis(i)
		r.position.y += 60.0 * (1.0 - _surge(i))
		r = _aperta(r)
		_carta(r, 16, ("carta_%s.jpg" if torres else "selo_%s.jpg") % id, meu, cor)
		var x := r.get_center().x
		var nome: String = d.nome if torres else d.nome.trim_prefix("Selo ")
		_titulo(Vector2(x, r.end.y - 152), nome, _cabe(nome, f_titulo, 46, 172), PAPEL if meu or tem else APAGADO, f_titulo)
		hud.draw_multiline_string(f_forte, Vector2(x - 86, r.end.y - 122), d.dica, HORIZONTAL_ALIGNMENT_CENTER, 172, 23, 3, PAPEL.darkened(0.06) if tem else APAGADO)
		var s := ("Vai com você" if meu else "Fica de fora") if torres else ("Em uso" if meu else ("Toque para usar" if tem else _como_abre(d)))
		_meio(Vector2(x, r.end.y - 20), s, _cabe(s, f_forte, 23, 172), cor.lightened(0.35) if meu else (PAPEL.darkened(0.3) if torres else (A.FOGO_CLARO if tem else VERMELHO.lightened(0.25))), f_forte)
		if not tem:
			_cadeado(Vector2(x, r.position.y + 130), 2.4, Color(PAPEL, 0.8))
	if torres:
		var n: int = b.torres.size()
		var voa: bool = b.torres.any(func(q): return D.TORRES[q].ar)
		var fala := "%d de 4. Tire uma para pôr outra" % n if n == 4 else "Falta escolher %d" % (4 - n)
		if n == 4 and not voa:
			fala = "Cuidado: nenhuma destas acerta voador!"
		_meio(Vector2(640, 660), fala, 27, VERMELHO.lightened(0.3) if n < 4 or not voa else PAPEL.darkened(0.08), f_forte)


func _barra(r: Rect2, parte: float, cor: Color) -> void:
	_vidro(r, int(r.size.y / 2.0), LINHA, 1.0, Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), 0)
	if parte > 0.0:
		_vidro(Rect2(r.position, Vector2(maxf(r.size.x * minf(parte, 1.0), r.size.y), r.size.y)), int(r.size.y / 2.0), Color(0, 0, 0, 0), 1.0, cor, Color(0, 0, 0, 0), 0)


## O treino de um herói: nível, experiência e os três dons, cada um com duas escolhas.
func _desenha_treino() -> void:
	_desenha_pintura(0.0, 1)
	_desenha_brasas()
	_volta_topo()
	var x := _x_online()
	var cor: Color = COR_HEROI[aluno]
	var tr := progresso.treino_de(aluno)
	_esquerda(Vector2(x - 2, 84), D.HEROIS[aluno].nome, 78, A.FOGO_CLARO, f_titulo)
	_esquerda(Vector2(x, 126), "Nível %d" % tr[0], 32, PAPEL, f_forte)
	var falta := "Nível máximo" if tr[0] >= D.TREINO_MAX else "%d de %d para o próximo" % [tr[1], D.treino_custo(tr[0])]
	_esquerda(Vector2(x + 572 - f_forte.get_string_size(falta, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, 126), falta, 24, PAPEL.darkened(0.12), f_forte)
	_barra(Rect2(x, 140, 572, 14), 1.0 if tr[0] >= D.TREINO_MAX else tr[1] / float(D.treino_custo(tr[0])), cor)
	for i in 3:
		var tem: bool = tr[0] >= D.TREINO_DONS[i]
		var qual: int = progresso.treino[aluno].dons[i]
		var titulo_ := "Nível %d" % D.TREINO_DONS[i]
		_esquerda(Vector2(x, _r_dom(i, 0).position.y - 10), titulo_, 24, cor.lightened(0.25) if tem else APAGADO, f_forte)
		var recado := "escolha um" if tem and qual < 0 else ("" if tem else "ainda não aprendeu")
		_esquerda(Vector2(x + 12 + f_forte.get_string_size(titulo_, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, _r_dom(i, 0).position.y - 10), recado, 24, A.FOGO_CLARO if tem else APAGADO, f_forte)
		for k in 2:
			var d: Dictionary = D.DONS[aluno][i][k]
			var r := _r_dom(i, k)
			r.position.x += 40.0 * (1.0 - _surge(i * 2 + k))
			r = _aperta(r)
			var meu := qual == k
			var chama_ := tem and qual < 0
			_vidro(r, 18, Color(cor.lightened(0.2), 0.95) if meu else (Color(A.FOGO_CLARO, 0.45 + 0.35 * sin(t * 4.0)) if chama_ else LINHA), 1.0,
				Color(cor.r * 0.24, cor.g * 0.24, cor.b * 0.24, 0.92) if meu else Color(0.045, 0.04, 0.07, 0.86 if tem else 0.70), Color(cor, 0.35) if meu else Color(0, 0, 0, 0.5), 14)
			_texto(r.position + Vector2(20, 45), d.nome, 32, PAPEL if tem else APAGADO, f_forte)
			_texto(r.position + Vector2(20, 78), d.dica, _cabe(d.dica, f_forte, 24, r.size.x - 36), PAPEL.darkened(0.12) if tem else APAGADO, f_forte)
			if not tem:
				_cadeado(Vector2(r.end.x - 26, r.position.y + 32), 0.9, Color(PAPEL, 0.5))
	_esquerda(Vector2(x, 676), "Cada nível dá 4% de vida e dano. Vale fora do Online.", 24, PAPEL.darkened(0.12), f_forte)
	_esquerda(Vector2(x, 704), "Pode trocar os dons quando quiser.", 24, PAPEL.darkened(0.12), f_forte)


## Brasa no canto do botão: tem coisa esperando ali.
func _sinal(r: Rect2) -> void:
	var p := Vector2(r.end.x - 8, r.position.y + 6)
	A.brilho(hud, p, 26, Color(1, 0.5, 0.15, 0.9))
	hud.draw_circle(p, 9, A.FOGO, true, -1, true)


## Três missões do dia: a arte, o que falta e o prêmio.
func _desenha_missoes() -> void:
	_desenha_pintura(0.30)
	_desenha_brasas()
	_volta_topo()
	_bolso()
	_titulo(Vector2(640, 84), "Missões do dia", 68, A.FOGO_CLARO, f_titulo)
	var lista := progresso.missoes()
	for i in lista.size():
		var m: Dictionary = lista[i]
		var r := _r_missao(i)
		r.position.y += 46.0 * (1.0 - _surge(i * 2))
		var n: int = mini(int(progresso.feito.get(m.id, 0)), m.meta)
		var paga := progresso.pagas.has(m.id)
		var pronta := progresso.missao_pronta(m)
		_vidro(r, 18, Color(A.FOGO_CLARO, 0.85) if pronta else LINHA, 1.0, Color(0.045, 0.04, 0.07, 0.88), Color(1, 0.42, 0.1, 0.3) if pronta else Color(0, 0, 0, 0.5), 14)
		var foto := Rect2(r.position + Vector2(10, 10), Vector2(134, 134))
		var tx := _peca("carta_%s.jpg" % m.arte)
		_quadro(foto, 12, tx, _corta(tx, foto.size), Color.WHITE if not paga else Color(0.45, 0.45, 0.5))
		_vidro(foto, 12, Color(1, 1, 1, 0.22), 1.0, Color(0, 0, 0, 0))
		var x := r.position.x + 168.0
		_esquerda(Vector2(x, r.position.y + 58), m.texto, _cabe(m.texto, f_forte, 34, 452), PAPEL if not paga else APAGADO, f_forte)
		var barra := Rect2(x, r.position.y + 88, 360, 14)
		_vidro(barra, 7, LINHA, 1.0, Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), 0)
		if n > 0:
			_vidro(Rect2(barra.position, Vector2(maxf(barra.size.x * n / float(m.meta), 14.0), 14)), 7, Color(0, 0, 0, 0), 1.0, A.FOGO if not paga else Color(0.5, 0.36, 0.26))
		_esquerda(Vector2(barra.end.x + 14, barra.end.y + 4), "%d/%d" % [n, m.meta], 25, PAPEL if not paga else APAGADO, f_forte)
		var b := _r_recebe(i)
		b.position.y += r.position.y - _r_missao(i).position.y
		b = _aperta(b)
		if paga:
			_meio(b.get_center() + Vector2(0, 9), "Recebido", 27, APAGADO, f_forte)
		else:
			if pronta:
				_chapa(b)
				_meio(b.get_center() - Vector2(0, 13), "Receber", 25, Color("fff3d8"), f_forte)
			else:
				_meio(b.get_center() - Vector2(0, 17), "Prêmio", 24, PAPEL.darkened(0.15), f_forte)
			_cinzas(b.get_center() + Vector2(0, 25), m.cinzas, 27)
	var h := Time.get_time_dict_from_system()
	var falta: int = 1440 - h.hour * 60 - h.minute
	_meio(Vector2(640, 672), "Missões novas em " + ("%d h" % ceili(falta / 60.0) if falta > 60 else "%d min" % falta), 26, PAPEL.darkened(0.15), f_forte)


## Texto que começa em "p", com sombra macia em vez de contorno.
func _esquerda(p: Vector2, s: String, tam: int, cor: Color, fonte: Font) -> void:
	hud.draw_string(fonte, p + Vector2(0, 3), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.7 * cor.a))
	hud.draw_string(fonte, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


## A chapa em brasa (lutar.png): as pontas guardam a proporção, só o meio estica.
func _chapa(r: Rect2, cor := Color.WHITE) -> void:
	var img := _peca("lutar.png")
	var q := r.grow(r.size.y * 0.05)
	var corte := img.get_height() * 0.4
	var ponta := q.size.y * 0.4
	for par in [[0.0, ponta, 0.0, corte], [ponta, q.size.x - ponta * 2.0, corte, img.get_width() - corte * 2.0], [q.size.x - ponta, ponta, img.get_width() - corte, corte]]:
		hud.draw_texture_rect_region(img, Rect2(q.position + Vector2(par[0], 0), Vector2(par[1], q.size.y)), Rect2(par[2], 0, par[3], img.get_height()), cor)


## O botão do próximo passo, em brasa: as pontas guardam a proporção, só o meio estica.
func _aceso(r: Rect2, s: String, tam: int, fonte: Font) -> void:
	r = _aperta(r)
	var pulsa := 0.5 + 0.5 * sin(t * 3.0)
	A.brilho(hud, r.get_center() + Vector2(0, 8), r.size.x * 0.66, Color(1, 0.38, 0.08, 0.30 + 0.16 * pulsa))
	_chapa(r, Color.WHITE.lerp(Color(1.12, 1.08, 1.02), pulsa))
	# Um brilho atravessa a chapa de tempos em tempos
	var faixa := fmod(t * 0.42, 1.0) * 2.6
	if faixa < 1.0:
		var h := r.size.y * 0.78
		var bx := r.position.x + h * 0.5 + (r.size.x - h * 1.6 - 92.0) * faixa
		var by := r.position.y + r.size.y * 0.11
		var f := 0.20 * sin(faixa * PI)
		for lado_ in [0.0, 1.0]:
			var w := 46.0
			hud.draw_polygon(PackedVector2Array([Vector2(bx + w * lado_ + h * 0.6, by), Vector2(bx + w * (lado_ + 1.0) + h * 0.6, by), Vector2(bx + w * (lado_ + 1.0), by + h), Vector2(bx + w * lado_, by + h)]),
				PackedColorArray([Color(1, 0.95, 0.8, f * lado_), Color(1, 0.95, 0.8, f * (1.0 - lado_)), Color(1, 0.95, 0.8, f * (1.0 - lado_)), Color(1, 0.95, 0.8, f * lado_)]))
	var p := r.get_center() + Vector2(0, tam * 0.31)
	_meio(p + Vector2(0, 3), s, tam, Color(0.30, 0.05, 0.0, 0.9), fonte)
	_meio(p, s, tam, Color("fff3d8"), fonte)


## Botão quadrado com desenho e nome dentro.
func _quadrado(r: Rect2, desenho: String, nome: String, ligado: bool) -> void:
	r = _aperta(r)
	_vidro(r, 18, Color(1, 1, 1, 0.20), 1.0, Color(0.055, 0.05, 0.085, 0.72))
	# O desenho passa da borda de cima: fica maior sem o botão crescer
	var p := r.get_center() - Vector2(0, 19)
	_arte(desenho, Rect2(p - Vector2(40, 40), Vector2(80, 80)), Color.WHITE if ligado else Color(0.42, 0.42, 0.46))
	if not ligado:
		hud.draw_line(p + Vector2(-24, 24), p + Vector2(24, -24), Color(0.03, 0.01, 0.01), 10, true)
		hud.draw_line(p + Vector2(-24, 24), p + Vector2(24, -24), VERMELHO, 5, true)
	_meio(Vector2(p.x, r.end.y - 11), nome, 23, PAPEL, f_forte)


## Botão redondo só com o desenho; no PC o nome aparece quando o cursor passa em cima.
func _redondo(r: Rect2, desenho: String, nome: String) -> void:
	var q := _aperta(r)
	_vidro(q, 27, Color(1, 1, 1, 0.22), 1.0, Color(0.055, 0.05, 0.085, 0.78))
	_arte(desenho, q.grow(-4.0))
	_dica_do_rato(r, nome)


func _dica_do_rato(r: Rect2, s: String) -> void:
	if no_celular or not r.has_point(rato):
		return
	var l := f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 28
	var q := Rect2(clampf(r.get_center().x - l / 2.0, esquerda + 8, 1272 + lado - l), r.end.y + 8, l, 36)
	_vidro(q, 12, Color(A.FOGO_CLARO, 0.5), 1.0, Color(0.05, 0.04, 0.08, 0.95))
	_meio(q.get_center() + Vector2(0, 7), s, 22, PAPEL, f_forte)


# ---------- números ao passar o mouse (só no PC) ----------

const FICHA_BOM := Color("8fe07a")
const FICHA_RUIM := Color("ff8a6b")
var por_dedo := false
## De quem é a ficha e há quanto tempo o mouse está nele: passar correndo por cima não abre nada
var ficha_de := ""
var ficha_desde := 0.0


## [chave, retângulo que não pode ser tapado, função que faz a ficha, só a carta (se o retângulo for o menu inteiro)], ou [] se não há nada embaixo do mouse.
func _embaixo_do_rato() -> Array:
	match estado:
		"escolha":
			for i in duelo.oferta[0].size():
				if _r_reliquia(i).has_point(rato):
					return ["escolha%d" % i, _r_reliquia(i), Ficha.reliquia.bind(duelo.campos[0], duelo.oferta[0][i])]
		"jogo":
			if not mirando:
				return _embaixo_na_luta()
		"forja":
			for i in range(pagina_forja * D.FORJA_PAGINA, (pagina_forja + 1) * D.FORJA_PAGINA):
				if _r_forja(i).has_point(rato):
					return ["forja%d" % i, _r_forja(i), Ficha.forja.bind(D.FORJA[i].id, progresso.nivel(D.FORJA[i].id))]
		"herois":
			for i in 3:
				if _r_heroi(i).has_point(rato):
					return ["heroi%d" % i, _r_heroi(i), func(): return Ficha.heroi(_campo_de_prova(D.ORDEM_HEROIS[i], progresso.build().arma if D.ORDEM_HEROIS[i] == progresso.heroi else 0))]
		"b_arma":
			for i in 3:
				if _r_heroi(i).has_point(rato):
					return ["arma%d" % i, _r_heroi(i), func(): return Ficha.heroi(_campo_de_prova(progresso.heroi, i))]
		"b_torres", "b_selo":
			for i in 6:
				if _r_seis(i).has_point(rato):
					return ["seis%d" % i, _r_seis(i), (func(): return Ficha.torre_toda(_campo_de_prova(progresso.heroi, 0), D.ORDEM_TORRES[i])) if estado == "b_torres" else Ficha.selo.bind(D.ORDEM_SELOS[i])]
	return []


## Um campo com tudo o que a pessoa já tem, só para fazer a conta nos menus.
func _campo_de_prova(heroi: String, arma: int) -> Campo:
	var c := Campo.new(0)
	c.poe_forja(progresso.forja)
	c.poe_heroi(heroi)
	c.poe_treino(progresso.treino_de(heroi)[0], progresso.treino[heroi].dons)
	if progresso.tem_build():
		c.poe_build([], arma, progresso.build().selo)
	return c


func _embaixo_na_luta() -> Array:
	var meu := duelo.campos[0]
	var c := duelo.campos[vendo]
	if menu_lugar >= 0:
		var tr = meu.torres[menu_lugar]
		var n := _quantas(tr)
		for i in n:
			var r := _r_opcao(i, n)
			if not r.has_point(rato):
				continue
			# A ficha fica ao lado do menu inteiro, para não tapar as outras cartas
			if tr == null:
				return ["opcao%d" % i, _r_menu(n), Ficha.nova.bind(meu, _torres_da_vez()[i]), r]
			if i == n - 1 or tr.nivel == 2:
				return ["agora", _r_menu(n), Ficha.torre.bind(meu, tr), r]
			return ["melhora%d" % i, _r_menu(n), Ficha.melhoria.bind(meu, tr, i if tr.nivel == 1 else -1), r]
		return []
	for i in 4:
		if _r_envio(i).has_point(rato):
			if duelo.sozinho:
				return ["prece%d" % i, _r_envio(i), Ficha.prece.bind(meu, meu.preces[i])]
			return ["envio%d" % i, _r_envio(i), Ficha.envio.bind(meu, duelo.campos[1], D.CARTAS[duelo.mapa][i], duelo.modo == "guerra")]
	for i in 2:
		var p: Vector2 = [R_GOLPE, R_MURALHA][i]
		if rato.distance_to(p) <= raio_poder[i]:
			return ["magia%d" % i, Rect2(p, Vector2.ZERO).grow(raio_poder[i]), Ficha.magia.bind(meu, i)]
	for i in c.reliquias.size():
		if _r_tem(i).has_point(rato):
			return ["tem%d" % i, _r_tem(i), Ficha.reliquia.bind(c, c.reliquias[i])]
	# Botões e faixas de cima não deixam ver o que está atrás deles
	if rato.y < 58.0 + topo or R_RIVAL.has_point(rato):
		return []
	var guerra: bool = duelo.modo == "guerra"
	var campos: Array = duelo.campos if guerra else [c]
	# No campo tudo anda: a ficha se guia pelo mouse, para não tremer
	var em_volta := Rect2(rato, Vector2.ZERO).grow(46.0)
	var achado: Array = []
	var perto := 1.0
	for q in campos:
		for e in q.inimigos:
			if e.sumido and e.tipo != "fantasma" and q != meu:
				continue
			var alto: float = Partida3D.B.CORPOS[e.tipo].alto
			var k: float = rato.distance_to(_p_px(e.pos + cena.desvio.get(e.id, Vector2.ZERO), alto * 0.45)) / (62.0 if D.CHEFES.has(e.tipo) else 30.0)
			if k < perto:
				perto = k
				achado = ["monstro%d" % e.id, em_volta, Ficha.monstro.bind(q, e, q == meu, guerra)]
		if q.heroi.volta <= 0.0:
			var k := rato.distance_to(_p_px(q.heroi.pos, 0.95)) / 36.0
			if k < perto:
				perto = k
				achado = ["heroi%d" % duelo.campos.find(q), em_volta, Ficha.heroi.bind(q)]
	if not achado.is_empty():
		return achado
	for q in campos:
		for i in q.torres.size():
			if q.torres[i] == null:
				continue
			var pe := _p_px(q.lugares[i])
			var r := Rect2(pe.x - 40, pe.y - 92, 80, 112)
			if r.has_point(rato):
				return ["torre%d_%d" % [duelo.campos.find(q), i], r, Ficha.torre.bind(q, q.torres[i])]
		var porta := _p_px(q.forte)
		var rc := Rect2(porta.x - 62, porta.y - 110, 124, 140)
		if rc.has_point(rato):
			return ["castelo%d" % duelo.campos.find(q), rc, Ficha.castelo.bind(q)]
	return []


func _desenha_ficha() -> void:
	if no_celular or por_dedo or em_pe or rato.x < -9000.0 or not duelo and not _no_menu():
		return
	var quem := _embaixo_do_rato()
	var chave: String = "" if quem.is_empty() else estado + quem[0]
	if chave != ficha_de:
		ficha_de = chave
		ficha_desde = t
	var forca := clampf((t - ficha_desde - 0.18) * 8.0, 0.0, 1.0)
	if chave == "" or forca <= 0.0:
		return
	_pinta_ficha(quem[2].call(), [quem[1]] if quem.size() < 4 else [quem[1], quem[3]], forca)


## Ao lado do alvo, onde couber. O que está embaixo na tela abre para cima e o que está no alto abre para baixo,
## para não tapar os vizinhos. "alvos": o preferido e, se não couber em volta dele, o menor.
func _lugar_da_ficha(alvos: Array, tam: Vector2) -> Vector2:
	var area := Rect2(esquerda + 8, topo + 4, 1264 + lado - esquerda, baixo - topo - 8)
	# Na luta, o painel de cima fica à mostra sempre que dá
	var teto := minf(topo + 82.0 if estado == "jogo" else area.position.y, area.end.y - tam.y)
	for alvo in alvos:
		var m: Vector2 = alvo.get_center()
		var y := clampf(m.y - tam.y / 2.0, teto, maxf(area.end.y - tam.y, teto))
		var x := clampf(m.x - tam.x / 2.0, area.position.x, area.end.x - tam.x)
		var lados := [Vector2(alvo.end.x + 10, y), Vector2(alvo.position.x - 10 - tam.x, y)]
		var cima := Vector2(x, alvo.position.y - 8 - tam.y)
		var chao := Vector2(x, alvo.end.y + 10)
		for p in [cima] + lados if m.y > baixo - 130.0 else ([chao] + lados if m.y < topo + 110.0 else lados + [cima, chao]):
			if area.encloses(Rect2(p, tam)):
				return p
	# Não coube em lado nenhum: encosta na borda mais longe do alvo
	var longe: bool = alvos[-1].get_center().x > area.get_center().x
	return Vector2(area.position.x if longe else area.end.x - tam.x, clampf(alvos[-1].get_center().y - tam.y / 2.0, area.position.y, maxf(area.end.y - tam.y, area.position.y)))


func _pinta_ficha(f: Dictionary, alvos: Array, forca: float) -> void:
	var larg := func(s: String, tam: int) -> float: return f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var w := maxf(larg.call(f.nome, 28), larg.call(f.sub, 20))
	# Linha com lista no valor é tabela: cada coluna tem a largura do maior número dela
	var colunas := [0.0, 0.0, 0.0, 0.0]
	for l in f.linhas:
		if l[1] is Array:
			for k in l[1].size():
				colunas[k] = maxf(colunas[k], larg.call(l[1][k], 21) + 24.0)
	var soma: float = colunas.reduce(func(a, b): return a + b)
	for l in f.linhas:
		if l[1] is Array:
			w = maxf(w, larg.call(l[0], 21) + 12.0 + soma)
			continue
		var v: String = l[1] + ("" if l.size() < 3 or l[2] == "" else l[2] + "  >  ")
		w = maxf(w, larg.call(l[0], 21) + 34.0 + larg.call(v, 22))
	for e in f.efeitos:
		w = maxf(w, minf(larg.call(e[0], 20) + 18.0, 400.0))
	w += 36.0
	# Efeito comprido quebra em mais linhas
	var altos := []
	var h: float = 74.0 + 26.0 * f.linhas.size()
	for e in f.efeitos:
		altos.append(f_forte.get_multiline_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, w - 54.0, 20).y)
		h += altos[-1] + 2.0
	if not f.efeitos.is_empty():
		h += 16.0
	var r := Rect2(_lugar_da_ficha(alvos, Vector2(w, h)), Vector2(w, h))
	_vidro(r, 14, Color(A.FOGO_CLARO, 0.55), forca, Color(0.045, 0.036, 0.07, 0.96), Color(0, 0, 0, 0.45 * forca), 10)
	var x := r.position.x + 18.0
	var fim := r.end.x - 18.0
	var y := r.position.y + 32.0
	_texto(Vector2(x, y), f.nome, 28, Color(A.FOGO_CLARO, forca), f_forte)
	_texto(Vector2(x, y + 22), f.sub, 20, Color(PAPEL.darkened(0.25), forca), f_forte)
	y += 50.0
	for l in f.linhas:
		_texto(Vector2(x, y), l[0], 21, Color(PAPEL.darkened(0.18), forca), f_forte)
		if l[1] is Array:
			var cx := fim
			for k in range(l[1].size() - 1, -1, -1):
				_texto(Vector2(cx - larg.call(l[1][k], 21), y), l[1][k], 21, Color(A.FOGO_CLARO if l[0] == "" else (PAPEL if l[1][k] != "-" else PAPEL.darkened(0.5)), forca), f_forte)
				cx -= colunas[k]
			y += 26.0
			continue
		var muda: bool = l.size() > 2
		var lv: float = larg.call(l[1], 22)
		_texto(Vector2(fim - lv, y), l[1], 22, Color(FICHA_BOM if muda else PAPEL, forca), f_forte)
		if muda and l[2] != "":
			var antes: String = l[2] + "  >  "
			_texto(Vector2(fim - lv - larg.call(antes, 22), y), antes, 22, Color(PAPEL.darkened(0.25), forca), f_forte)
		y += 26.0
	if f.efeitos.is_empty():
		return
	hud.draw_rect(Rect2(x, y - 14, fim - x, 1), Color(1, 1, 1, 0.16 * forca))
	y += 10.0
	for i in f.efeitos.size():
		var e: Array = f.efeitos[i]
		var cor: Color = FICHA_BOM if e[1] > 0 else (FICHA_RUIM if e[1] < 0 else PAPEL.darkened(0.15))
		hud.draw_rect(Rect2(x, y - 11, 7, 7), Color(cor, forca))
		hud.draw_multiline_string(f_forte, Vector2(x + 18, y), e[0], HORIZONTAL_ALIGNMENT_LEFT, w - 54.0, 20, -1, Color(cor, forca))
		y += altos[i] + 2.0


## Suas cinzas, no canto de cima.
func _larg_cinzas() -> float:
	return 84.0 + 15.0 * str(progresso.cinzas).length()


func _fim_cinzas() -> float:
	return 1264 + lado if estado != "menu" else (R_CONTA if _tem_conta() else R_OPCOES).position.x - 8


func _bolso() -> void:
	var larg := _larg_cinzas()
	var r := Rect2(_fim_cinzas() - larg, topo + 16, larg, 54)
	_vidro(r, 27)
	_cinzas(r.get_center() + Vector2(0, 10), roundi(cinzas_v), 29)


func _cinzas(p: Vector2, n: int, tam := 28, antes := "") -> void:
	var s := antes + str(n)
	var w := f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var l := tam * 1.5
	var x := p.x - (w + l + 6) / 2.0
	_arte("cinzas", Rect2(x, p.y - tam * 0.36 - l / 2.0, l, l))
	hud.draw_string_outline(f_forte, Vector2(x + l + 6, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0.03, 0.015, 0.02, 0.8))
	_texto(Vector2(x + l + 6, p.y), s, tam, PAPEL, f_forte)


## O maior tamanho de letra, até "tam", em que o texto cabe em "larg".
func _cabe(s: String, fonte: Font, tam: int, larg: float) -> int:
	while tam > 14 and fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
		tam -= 1
	return tam


func _x_online() -> float:
	return 1280.0 + lado - 64.0 - 572.0

var R_BUSCA: Rect2:
	get: return Rect2(_x_online(), 588, 572, 90)
var R_NOME: Rect2:
	get: return Rect2(_x_online() + 572 - 174, 141, 158, 56)


func _volta_topo() -> void:
	var volta := _aperta(R_VOLTAR)
	_vidro(volta, 27)
	var seta := volta.position + Vector2(26, 27)
	hud.draw_polyline(PackedVector2Array([seta + Vector2(9, -10), seta, seta + Vector2(9, 10)]), PAPEL, 4, true)
	_texto(volta.position + Vector2(50, 35), "Voltar", 25, PAPEL, f_forte)


const ABAS := ["duelos", "guerra", "semfim", "desafio"]
## As abas em que o ranking é pela onda
const DE_ONDA := ["semfim", "desafio"]

func _desenha_online() -> void:
	_desenha_pintura(0.0, 1)
	_desenha_brasas()
	_volta_topo()
	var x := _x_online()
	_esquerda(Vector2(x - 2, 82), "Online", 70, A.FOGO_CLARO, f_titulo)
	var escuro := Color(0.045, 0.04, 0.07, 0.80)
	if rol.fase != "convite":
		for i in ABAS.size():
			var sou: bool = aba == ABAS[i]
			_vidro(_r_aba(i), 18, Color(A.FOGO_CLARO, 0.85) if sou else LINHA, 1.0, Color(0.30, 0.12, 0.05, 0.88) if sou else escuro)
			_meio(_r_aba(i).get_center() + Vector2(0, 9), ["Duelos", "Guerra", "Sem Fim", "Desafio"][i], 23, PAPEL if sou else PAPEL.darkened(0.2), f_forte)
	if rol.fase == "convite":
		_vidro(Rect2(x, 116, 572, 256), 20, LINHA, 1.0, escuro)
		var y := 164.0
		for s in ["Enfrente partidas que outras pessoas jogaram.", "As suas também viram rival para os outros.", "", "Você recebe um apelido sorteado.", "Ficam guardados só ele, seus pontos", "e suas partidas. Sem e-mail e sem senha."]:
			_texto(Vector2(x + 28, y), s, 26, PAPEL if y < 220 else PAPEL.darkened(0.15), f_forte)
			y += 42.0 if s != "" else 14.0
		_aceso(R_BUSCA, "Entrar", 50, f_titulo)
		return
	var eu: Dictionary = rol.eu
	if not eu.is_empty():
		_vidro(Rect2(x, 116, 572, 106), 20, LINHA, 1.0, escuro)
		_rosto(Rect2(x + 9, 125, 72, 88), 13, clampi(int(eu.get("rosto", 1)), 1, 10))
		var nome := str(eu.get("nome", ""))
		_texto(Vector2(x + 96, 160), nome, _cabe(nome, f_forte, 30, 290), PAPEL, f_forte)
		var posto := int(eu.get("lugar", 0))
		var feito_ := "%d pontos" % int(eu.get("pontos", 0)) if not aba in DE_ONDA else ("Onda %d" % int(eu.get("onda", 0)) if int(eu.get("onda", 0)) > 0 else "Ainda não jogou")
		_texto(Vector2(x + 96, 196), feito_ + ("  -  %dº lugar" % posto if posto > 0 else ""), 25, A.FOGO_CLARO, f_forte)
		if rol.fase == "pronto":
			_botao(R_NOME, "Outro nome")
	_vidro(Rect2(x, 234, 572, 340), 20, LINHA, 1.0, escuro)
	if rol.melhores.is_empty() and rol.fase == "pronto":
		_meio(Vector2(x + 286, 392), "Ninguém pontuou ainda." if not aba in DE_ONDA else ("Ninguém jogou hoje ainda." if aba == "desafio" else "Ninguém jogou ainda."), 29, PAPEL, f_forte)
		_meio(Vector2(x + 286, 428), "O primeiro lugar está livre!", 26, A.FOGO_CLARO, f_forte)
	var regra_y := 0.0
	if aba == "desafio":
		# A regra de hoje ocupa a primeira linha
		var hoje: Dictionary = D.desafio_do_dia(_hoje()).regra
		_meio(Vector2(x + 286, 269), "Hoje: " + hoje.nome, 27, A.FOGO_CLARO, f_forte)
		regra_y = 41.0
	for i in mini(rol.melhores.size(), 8 if regra_y == 0.0 else 7):
		var m: Dictionary = rol.melhores[i]
		var r := Rect2(x + 8, 241 + regra_y + i * 41, 556, 39)
		var sou: bool = int(m.get("eu", 0)) == 1
		if sou:
			_vidro(r, 11, Color(A.FOGO, 0.6), 1.0, Color(0.36, 0.14, 0.05, 0.75))
		var cor := A.FOGO_CLARO if i < 3 else PAPEL
		_meio(Vector2(x + 34, r.position.y + 28), str(i + 1), 25, cor, f_forte)
		_rosto(Rect2(x + 60, r.position.y + 2, 35, 35), 17.4, clampi(int(m.get("rosto", 1)), 1, 10))
		var dele := str(m.get("nome", "")).left(40)
		_texto(Vector2(x + 108, r.position.y + 28), dele, _cabe(dele, f_forte, 24, 330), PAPEL, f_forte)
		var pts := str(int(m.get("pontos", 0))) if not aba in DE_ONDA else "onda %d" % int(m.get("onda", 0))
		_texto(Vector2(r.end.x - 14 - f_forte.get_string_size(pts, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x, r.position.y + 28), pts, 25, cor, f_forte)
	if rol.fase == "pronto":
		_aceso(R_BUSCA, {"duelos": "Procurar rival", "guerra": "Ir para a guerra", "semfim": "Jogar Sem Fim", "desafio": "Jogar o desafio"}[aba], 50, f_titulo)
		return
	_vidro(R_BUSCA, 24, LINHA, 1.0, Color(0.045, 0.04, 0.07, 0.92))
	if rol.fase == "espera":
		_meio(R_BUSCA.get_center() + Vector2(0, 11), rol.texto, 31, PAPEL, f_forte)
		hud.draw_arc(R_BUSCA.position + Vector2(48, 45), 16, t * 5.0, t * 5.0 + 4.2, 28, A.FOGO, 5, true)
	else:
		_meio(R_BUSCA.get_center() - Vector2(0, 5), rol.texto, 26, VERMELHO.lightened(0.25), f_forte)
		_meio(R_BUSCA.get_center() + Vector2(0, 27), "Toque para tentar de novo", 24, PAPEL, f_forte)


func _desenha_forja() -> void:
	_desenha_pintura(0.42)
	_desenha_brasas()
	if conta_t > 0.0:
		var d: Dictionary = D.FORJA[conta_i]
		var feito := progresso.nivel(d.id) >= D.FORJA_MAX
		_meio_contornado(Vector2(640, 44), ("%s lendário" if feito else "%s no nível 10") % d.nome, 30, LAVA)
		_meio(Vector2(640, 78), D.LENDAS[d.id].conta, 24, PAPEL, f_forte)
	else:
		_titulo(Vector2(640, 74), "Forja", 72, A.FOGO_CLARO, f_titulo)
	_volta_topo()
	_bolso()
	for i in 2:
		var ra := _aperta(_r_pagina(i))
		var aqui := pagina_forja == i
		_vidro(ra, 18, Color(A.FOGO_CLARO, 0.85) if aqui else LINHA, 1.0, Color(0.30, 0.12, 0.05, 0.88) if aqui else Color(0.04, 0.03, 0.06, 0.82))
		_meio(ra.get_center() + Vector2(0, 9), ["Torres e castelo", "Arsenal"][i], 26, PAPEL if aqui else PAPEL.darkened(0.2), f_forte)
		if not aqui and range(i * D.FORJA_PAGINA, (i + 1) * D.FORJA_PAGINA).any(func(k): return progresso.pode_forjar(D.FORJA[k].id)):
			_sinal(ra)
	for i in range(pagina_forja * D.FORJA_PAGINA, (pagina_forja + 1) * D.FORJA_PAGINA):
		var f: Dictionary = D.FORJA[i]
		var r := _r_forja(i)
		var n := progresso.nivel(f.id)
		var pode := progresso.pode_forjar(f.id)
		var cheia := n >= D.FORJA_MAX
		r.position.y += 46.0 * (1.0 - _surge(i % D.FORJA_PAGINA))
		r = _aperta(r)
		if cheia:
			A.brilho(hud, r.get_center(), r.size.x * (0.95 + 0.04 * sin(t * 1.7 + i)), Color(1.0, 0.24, 0.04, 0.75))
		_carta(r, 16, "carta_%s.jpg" % {"heroi": "guardiao"}.get(f.id, f.id), pode or cheia, A.FOGO if pode else A.FOGO_CLARO, Vector2(0.5, 0.45))
		# Nível no canto de cima
		var selo := Rect2(r.position + Vector2(10, 10), Vector2(44, 34))
		_vidro(selo, 10, LINHA, 1.0, Color(0.04, 0.03, 0.06, 0.82))
		_meio(selo.get_center() + Vector2(0, 8), str(n), 23, A.FOGO_CLARO if n > 0 else PAPEL, f_forte)
		var x := r.position.x + 16
		_contornado(Vector2(x, r.end.y - 80), f.nome, 27, LAVA if cheia else PAPEL)
		_texto(Vector2(x, r.end.y - 57), f.dica, 23, PAPEL.darkened(0.08), f_forte)
		_texto(Vector2(x, r.end.y - 32), D.LENDAS[f.id].dica if cheia else "10: " + D.LENDAS[f.id].dica, 21, LAVA if cheia else Color(LAVA, 0.62), f_forte)
		if cheia:
			if dourou_i == i and dourou_t > 0.0:
				hud.draw_rect(r.grow(-4), Color(1.0, 0.35, 0.08, 0.6 * dourou_t))
		for k in D.FORJA_MAX:
			hud.draw_rect(Rect2(x + k * 20.1, r.end.y - 20, 17, 6), (LAVA if cheia else A.FOGO) if k < n else (Color(LAVA, 0.45) if k == D.FORJA_MAX - 1 else Color(1, 1, 1, 0.20)))
		if cheia:
			var placa := Rect2(r.end.x - 120, r.position.y + 10, 110, 44)
			_chapa(placa)
			_meio_contornado(placa.get_center() + Vector2(0, 8), "Lendário", 23, PAPEL)
		else:
			var preco := Rect2(r.end.x - 108, r.position.y + 10, 98, 46)
			if pode:
				_chapa(preco)
			else:
				_vidro(preco, 12, LINHA, 1.0, Color(0.03, 0.03, 0.05, 0.75))
			_cinzas(preco.get_center() + Vector2(0, 9), D.forja_custo(n), 26)


## Anel que se abre onde o dedo tocou.
func _desenha_toque() -> void:
	_desenha_ficha()
	_desenha_fagulhas()
	if toque_t > 0.0:
		hud.draw_arc(toque_p, 14.0 + 26.0 * (1.0 - toque_t), 0, TAU, 28, Color(1.0, 0.85, 0.6, 0.7 * toque_t), 3)


func _botao(r: Rect2, s: String, principal := false) -> void:
	if principal:
		_aceso(r, s, 29, f_forte)
		return
	r = _aperta(r)
	_vidro(r, 14, Color(1, 1, 1, 0.22), 1.0, Color(0.055, 0.05, 0.085, 0.82))
	_meio(r.get_center() + Vector2(0, 10), s, 27, PAPEL, f_forte)


func _desenha_pausa() -> void:
	_veu(0.62)
	var k := 18.0 * (1.0 - _surge(0))
	var caixa := Rect2(214, 176 + k, 852, 368)
	_vidro(caixa, 26, Color(1, 1, 1, 0.18), 1.0, Color(0.045, 0.04, 0.07, 0.94), Color(0, 0, 0, 0.6), 30)
	# O rival ocupa a ponta esquerda do painel e some no escuro
	var foto := Rect2(caixa.position + Vector2(3, 3), Vector2(290, caixa.size.y - 6))
	if duelo.sozinho:
		var tx := _peca("modo_%s.jpg" % duelo.modo)
		_quadro(foto, 23, tx, _corta(tx, foto.size))
	else:
		_rosto(foto, 23, _cara())
	var c := Color(0.045, 0.04, 0.07)
	hud.draw_polygon(PackedVector2Array([Vector2(foto.position.x + 90, foto.position.y), Vector2(foto.end.x + 1, foto.position.y), Vector2(foto.end.x + 1, foto.end.y), Vector2(foto.position.x + 90, foto.end.y)]),
		PackedColorArray([Color(c, 0), c, c, Color(c, 0)]))
	var x := caixa.position.x + 318
	_esquerda(Vector2(x, 228 + k), ("Guerra online contra" if duelo.modo == "guerra" else "Duelo online contra") if online else {"duelo": "Duelo %s contra" % str(numero), "guerra": "Guerra contra", "semfim": "Modo de jogo", "torre": "Modo de jogo", "desafio": "Desafio do Dia"}[duelo.modo], 25, A.FOGO, f_forte)
	var titulo_: String = rival.get("nome", {"torre": "Torre dos Reis", "desafio": duelo.regra.nome if duelo.modo == "desafio" else ""}.get(duelo.modo, "Sem Fim"))
	_esquerda(Vector2(x, 282 + k), titulo_, _cabe(titulo_, f_titulo, 56, 500), PAPEL, f_titulo)
	_esquerda(Vector2(x, 324 + k), ("Sua chama %d     Onda %d     Recorde %d" % [duelo.campos[0].chama, duelo.onda, progresso.desafio_de(duelo.dia) if duelo.modo == "desafio" else progresso.recorde] if duelo.modo != "torre" else "Sua chama %d     Reis derrubados %d de 10" % [duelo.campos[0].chama, duelo.passados]) if duelo.sozinho else "Sua chama %d     Do rival %d     Onda %d" % [duelo.campos[0].chama, duelo.campos[1].chama, duelo.onda], 25, PAPEL.darkened(0.15), f_forte)
	_botao(_r_final(0), "Continuar", true)
	_botao(_r_final(1), "Opções")
	_botao(_r_final(2), "Encerrar" if duelo.sozinho else "Desistir")


func _desenha_fim() -> void:
	var v := duelo.vencedor
	_desenha_pintura(0.0, 1 if v == 0 else -1)
	_desenha_brasas()
	var x := _lado_fim()
	var semfim: bool = duelo.sozinho
	var torre: bool = duelo.modo == "torre"
	var melhor: int = progresso.desafio_de(duelo.dia) if duelo.modo == "desafio" else progresso.recorde
	_esquerda(Vector2(x, 150), {"semfim": "Sem Fim: ", "torre": "Torre dos Reis: ", "desafio": "Desafio do Dia: "}[duelo.modo] + (duelo.regra.nome if duelo.modo == "desafio" else D.TODOS[duelo.mapa].nome) if semfim else "%s: %s" % [("Guerra online" if duelo.modo == "guerra" else "Online") if online else ("Guerra" if duelo.modo == "guerra" else "Duelo " + str(numero) + (", %dª vez" % (vez + 1) if vez > 0 else "")), rival.get("nome", "")], 27, A.FOGO, f_forte)
	var conta := smoothstep(0.35, 1.4, t - entrou)
	_esquerda(Vector2(x - 4 + (60.0 if v == 0 or semfim else -60.0) * (1.0 - _surge(0)), 268), ("Vitória" if v == 0 else ("%d %s" % [duelo.passados, "rei" if duelo.passados == 1 else "reis"] if torre else "Onda %d" % duelo.onda)) if semfim else ["Vitória", "Derrota", "Empate"][v], 144, A.FOGO_CLARO if v == 0 or ganho.get("recorde", false) else PAPEL, f_titulo)
	var a := duelo.campos[0]
	var b := duelo.campos[1]
	_vidro(Rect2(x, 306, 572, 98), 18, LINHA, 1.0, Color(0.055, 0.05, 0.085, 0.62))
	var i := 0
	var itens := [(["Melhor", "%d de 10" % progresso.torre] if torre else ["Recorde", str(melhor)]) if semfim else ["Sua chama", str(int(a.chama * conta))], ["Chefes", str(int(a.chefes * conta))] if semfim else ["Do rival", str(int(b.chama * conta))], ["Mortos", str(int(a.mortes * conta))], ["Onda", str(int(duelo.onda * conta))],
			["Tempo", "%d:%02d" % [int(duelo.tempo / 60.0), int(duelo.tempo) % 60]]]
	if semfim:
		itens.remove_at(3)  # a onda já é o título
	for par in itens:
		var m := x + (74.0 + i * 141.0 if semfim else 60.0 + i * 113.0)
		_meio(Vector2(m, 354), par[1], 37, PAPEL, f_forte)
		_meio(Vector2(m, 385), par[0], 23, PAPEL.darkened(0.15), f_forte)
		i += 1
	_arte("cinzas", Rect2(x, 424, 66, 66))
	_esquerda(Vector2(x + 78, 470), "+%d" % int(ganho.get("cinzas", 0) * conta), 42, PAPEL, f_forte)
	# Uma a três chamas, conforme quanto da sua sobrou
	if v == 0:
		for k in 3:
			var vale: bool = a.chama >= [1, 10, 17][k]
			var pc := Vector2(x + 330 + k * 88, 484)
			var cresce := clampf((t - entrou - 0.7 - k * 0.22) / 0.25, 0.0, 1.0) if vale else 0.0
			hud.draw_arc(pc - Vector2(0, 24), 34, 0, TAU, 40, Color(1, 1, 1, 0.16), 2, true)
			if cresce > 0.0:
				A.brilho(hud, pc - Vector2(0, 26), 60 * cresce, Color(1, 0.45, 0.12, 0.6))
				_arte("chama", Rect2(pc - Vector2(32, 56) * cresce - Vector2(0, 24 * (1.0 - cresce)), Vector2(64, 64) * cresce))
	if ganho.get("novo", false):
		_esquerda(Vector2(x, 534), "Novo rival: " + D.rival_do_duelo(numero + 1).nome, 29, A.FOGO_CLARO, f_forte)
	if semfim and v != 0 and ganho.get("recorde", false):
		_esquerda(Vector2(x + 250, 470), "Novo recorde!", 42, A.FOGO_CLARO, f_forte)
	if torre:
		var fala_: String = "Os dez reis caíram diante do seu castelo!" if v == 0 else "Quem derrubou você: " + D.INIMIGOS[duelo.chefe_de(0)].nome
		_esquerda(Vector2(x, 534), fala_, _cabe(fala_, f_forte, 29, 572), A.FOGO_CLARO, f_forte)
	elif online or semfim:
		_esquerda(Vector2(x, 534), pontos_fim, _cabe(pontos_fim, f_forte, 29, 572), A.FOGO_CLARO, f_forte)
	if not (ganho.get("novo", false) or online or semfim) and licao.get("xp", 0) > 0:
		_esquerda(Vector2(x, 534), "%s: +%d de treino" % [D.HEROIS[a.heroi_tipo].nome, licao.xp], 27, PAPEL.darkened(0.1), f_forte)
	if licao.get("subiu", 0) > 0:
		var fala := "%s chegou ao nível %d%s" % [D.HEROIS[a.heroi_tipo].nome, licao.subiu, ": escolha um dom!" if licao.dom else "!"]
		var w := f_forte.get_string_size(fala, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 44.0
		var y0 := topo + (76.0 if missoes_fim > 0 else 24.0)
		_vidro(Rect2(x, y0, w, 46), 23, Color(COR_HEROI[a.heroi_tipo], 0.85), 1.0, Color(0.05, 0.05, 0.09, 0.9))
		_texto(Vector2(x + 22, y0 + 31), fala, 24, PAPEL, f_forte)
	if missoes_fim > 0:
		var frase := "Missão cumprida! O prêmio está em Missões" if missoes_fim == 1 else "%d missões cumpridas! Os prêmios estão em Missões" % missoes_fim
		var larg := f_forte.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 44.0
		_vidro(Rect2(x, topo + 24, larg, 46), 23, Color(A.FOGO_CLARO, 0.8), 1.0, Color(0.24, 0.09, 0.04, 0.88))
		_texto(Vector2(x + 22, topo + 55), frase, 24, PAPEL, f_forte)
	_botao(_r_final(0), "Voltar ao online" if online else ("Próximo duelo" if v == 0 and _depois() != numero else ("Tentar de novo" if v == 1 else "Lutar de novo")), true)
	if _pode_repetir():
		_botao(_r_final(3), "Repetir mais difícil")
	_botao(_r_final(1), "Forja")
	_botao(_r_final(2), "Menu")


## O duelo que vem depois desta partida; o mesmo número quando é para repetir.
func _depois() -> int:
	if duelo.vencedor != 0 or duelo.modo != "duelo" or online:
		return numero
	return numero + 1


func _desenha_girar() -> void:
	hud.draw_rect(Rect2(-800, -2000, 2900, 4800), Color("0d0c12"))
	A.brilho(hud, Vector2(640, 200), 420, Color(1, 0.45, 0.12, 0.35))
	A.chama(hud, Vector2(640, 40), 110, t)
	# Um celular que deita e volta
	var giro := -PI / 2.0 * clampf(sin(t * 2.0) + 0.5, 0.0, 1.0)
	hud.draw_set_transform(Vector2(640, 330), giro)
	hud.draw_rect(Rect2(-75, -140, 150, 280), PAPEL, false, 14)
	hud.draw_line(Vector2(-22, 112), Vector2(22, 112), PAPEL, 9)
	hud.draw_set_transform(Vector2.ZERO)
	_meio(Vector2(640, 640), "Deite o celular", 130, PAPEL, f_titulo)
	_meio(Vector2(640, 730), "Se a tela não girar, desligue o", 58, APAGADO)
	_meio(Vector2(640, 800), "bloqueio de rotação do aparelho.", 58, APAGADO)


# ---------- toque ----------

func _unhandled_input(ev: InputEvent) -> void:
	if atualiza and atualiza.fase == "abrindo":
		return
	if not no_celular and ev is InputEventMouse:
		var antes := rato
		rato = ev.position - position
		# Tela de toque que o navegador chama de computador: o dedo não fica "em cima" de nada
		por_dedo = ev.device == InputEvent.DEVICE_ID_EMULATION
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			_poe_cursor(ev.pressed)
			if ev.pressed:
				_solta_fagulha(rato, 12, 110.0)
		elif _no_menu() and antes.distance_to(rato) > 3.0:
			_solta_fagulha(rato, 1, 22.0)
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
		toca(ev.position - position)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and puxa >= 0:
		_solta_volume()
	elif ev is InputEventMouseMotion and puxa >= 0:
		_puxa_volume(ev.position - position)
	elif ev is InputEventKey and ev.pressed and not ev.echo and not no_celular and _numero_de(ev.keycode) > 0:
		_atalho(_numero_de(ev.keycode))
	elif ev is InputEventKey and ev.pressed and not ev.echo and OS.has_feature("app_pc") and (ev.keycode == KEY_F11 or (ev.keycode == KEY_ENTER and ev.alt_pressed)):
		_tela_cheia(DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif ev.is_action_pressed("ui_cancel"):
		_volta()


## ---------- atalhos do teclado (só no PC) ----------

## 1 a 9, na fileira de cima ou no teclado numérico; 0 se for outra tecla.
static func _numero_de(tecla: int) -> int:
	if tecla >= KEY_1 and tecla <= KEY_9:
		return tecla - KEY_0
	if tecla >= KEY_KP_1 and tecla <= KEY_KP_9:
		return tecla - KEY_KP_0
	return 0


## Cada número aperta o botão que mostra esse número. Vender não tem tecla: um número errado custaria uma torre.
func _atalho(n: int) -> void:
	if em_pe or _portao_t >= 0.0 and not _portao_abrindo:
		return
	if estado == "escolha":
		if n <= duelo.oferta[0].size():
			toca(_r_reliquia(n - 1).get_center())
	elif estado != "jogo":
		return
	elif menu_lugar >= 0:
		var tr = duelo.campos[0].torres[menu_lugar]
		var quantas: int = _torres_da_vez().size() if tr == null else _quantas(tr)
		if n <= (quantas if tr == null else quantas - 1):
			toca(_r_opcao(n - 1, quantas).get_center())
	elif n <= 4:
		toca(_r_envio(n - 1).get_center())
	elif n == 5:
		toca(R_GOLPE)
	elif n == 6:
		# A segunda vez solta a magia onde está o cursor
		if mirando and rato.y > 60 + topo:
			duelo.manda(0, {"o": "muralha", "p": cena.chao_em(rato + position)})
			mirando = false
		else:
			toca(R_MURALHA)
	elif n == 7:
		toca(R_VELOCIDADE.get_center())
	elif n == 8 and not duelo.sozinho:
		toca(R_RIVAL.get_center())


## O número da tecla, no canto do botão.
func _tecla(p: Vector2, n: int) -> void:
	if no_celular:
		return
	var r := Rect2(p - Vector2(13, 13), Vector2(26, 26))
	_vidro(r, 7, Color(1.0, 0.86, 0.6, 0.75), 1.0, Color(0.05, 0.04, 0.07, 0.94), Color(0, 0, 0, 0), 0)
	_meio(r.get_center() + Vector2(0, 7), str(n), 20, A.FOGO_CLARO, f_forte)


func _tela_cheia(sim: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if sim else DisplayServer.WINDOW_MODE_MAXIMIZED)


## ---------- app de PC ----------
var sair_t := -9.0
var discord: Discord
var _desde := [&"", 0]

## O que aparece no perfil do Discord. O nome do adversário online não vai.
func _conta_ao_discord() -> void:
	var luta := estado in ["jogo", "pausa", "escolha"] or na_pausa()
	var cima := "No menu"
	var em_baixo := "Já chegou ao duelo %d" % progresso.liberado
	if luta:
		if duelo.sozinho:
			cima = NOME_MODO.get(duelo.modo, "Desafio do Dia")
			em_baixo = "%d reis vencidos" % duelo.passados if duelo.modo == "torre" else "Onda %d" % duelo.onda
		else:
			cima = "Duelo online" if online else "%s: %s" % ["Guerra" if duelo.modo == "guerra" else "Duelo %d" % numero, rival.get("nome", "")]
			em_baixo = "Onda %d de %d" % [duelo.onda, duelo.total]
	var chave := StringName(cima)
	if _desde[0] != chave:
		_desde = [chave, int(Time.get_unix_time_from_system())]
	discord.ligado = progresso.no_discord
	discord.mostra(cima, em_baixo, _desde[1])

const SITE := "https://oveelhafps-bit.github.io/Dark-Fort-Duel/"
const INSTALADOR := "https://github.com/oveelhafps-bit/Dark-Fort-Duel/releases/latest/download/DarkFortDuel-Instalar.exe"

## Atualização por dentro do jogo, só no app de PC (jogo/atualiza.gd)
var atualiza: Atualiza
var _fase_antes := ""


func _segue_atualizacao() -> void:
	var f := atualiza.fase
	convite = {"": "", "tem": "Atualizar", "instalador": "Atualizar", "baixando": "Baixando %d%%" % int(atualiza.parte() * 100.0), "conferindo": "Conferindo"}.get(f, "Abrindo")
	if f == "tem" and _fase_antes == "" and estado == "menu":
		_avisa("Chegou versão nova! Clique em Atualizar", 5.0)
	_fase_antes = f
	if atualiza.erro != "" and estado == "menu":
		_avisa(atualiza.erro, 5.0)
		AudioServer.set_bus_mute(0, not som.ligado)
		atualiza.erro = ""
	# Baixou durante uma luta? Espera a pessoa voltar ao menu para trocar
	elif f == "pronto" and estado == "menu":
		AudioServer.set_bus_mute(0, true)  # as duas abertas ao mesmo tempo tocariam em dobro
		atualiza.abre()


func _toca_atualizar() -> void:
	match atualiza.fase:
		"tem": atualiza.baixa()
		"instalador": OS.shell_open(INSTALADOR)


func _volta() -> void:
	if mirando or menu_lugar >= 0:
		mirando = false
		menu_lugar = -1
	elif estado == "jogo":
		estado = "pausa"
	elif estado == "pausa":
		estado = "jogo"
	elif estado == "opcoes":
		progresso.guarda()
		puxa = -1
		estado = opcoes_de
		if estado == "menu":
			_escolhe(numero)
	elif estado == "herois" and progresso.tem_build():
		estado = "build"
	elif preparo != "" and estado in ["herois", "build"]:
		preparo = ""
		estado = "modos"
		_pinta("guerra")
	elif estado in ["forja", "online", "missoes", "modos", "herois", "build"]:
		_escolhe(numero)
		estado = "menu"
	elif estado == "treino":
		estado = "herois"
		_pinta("herois")
	elif estado in ["b_torres", "b_arma", "b_selo"]:
		if estado == "b_torres":
			progresso.fecha_torres()
		estado = "build"


## "p" já vem na medida do jogo (1280 x 720).
func toca(p: Vector2) -> void:
	if em_pe or (_portao_t >= 0.0 and not _portao_abrindo):
		return
	toque_p = p
	toque_t = 1.0
	match estado:
		"menu":
			if R_LUTAR.has_point(p):
				som.toca("onda", 0.0)
				_pelo_portao(comeca.bind(numero))
			elif R_MODOS.has_point(p):
				estado = "modos"
				_pinta("guerra")
				som.toca("toque")
			elif R_HEROI.has_point(p):
				_prepara("")
				som.toca("toque")
			elif R_ONLINE.has_point(p):
				som.toca("toque")
				_abre_online()
			elif R_MISSOES.has_point(p):
				estado = "missoes"
				_pinta("missoes")
				som.toca("toque")
			elif R_FORJA.has_point(p):
				estado = "forja"
				_pinta("forja")
				som.toca("toque")
			elif R_APP.has_point(p):
				som.toca("toque")
				if convite == "Virar app":
					conta.ensina_app()
				elif atualiza:
					_toca_atualizar()
				else:
					OS.shell_open(INSTALADOR)
			elif R_CONTA.has_point(p):
				som.toca("toque")
				conta.abre()
			elif R_OPCOES.has_point(p):
				_abre_opcoes("menu")
			elif R_SAIR.has_point(p):
				if t - sair_t < 3.0:
					get_tree().quit()
				sair_t = t
				_avisa("Clique de novo para sair do jogo", 3.0)
			for i in 5:
				var n := _primeiro() + i
				if _r_rosto(i).has_point(p) and n != numero:
					som.toca("toque" if n <= progresso.liberado else "nao")
					_escolhe(n if n <= progresso.liberado else numero)
					break
		"modos":
			if R_VOLTAR.has_point(p):
				som.toca("toque")
				_volta()
			for i in MODOS.size():
				if _r_modo(i).has_point(p):
					if MODOS[i] == "desafio":  # nele o herói é o do dia, igual para todos
						som.toca("onda", 0.0)
						_pelo_portao(comeca.bind(numero, MODOS[i]))
					else:
						som.toca("toque")
						_prepara(MODOS[i])
					break
		"herois":
			if _parte_para_a_luta(p):
				return
			if R_VOLTAR.has_point(p):
				som.toca("toque")
				_volta()
				return
			for i in 3:
				if _r_treinar(i).has_point(p) and progresso.tem_heroi(D.ORDEM_HEROIS[i]):
					aluno = D.ORDEM_HEROIS[i]
					estado = "treino"
					_pinta(PINTURA_HEROI[aluno])
					som.toca("toque")
					break
				if _r_heroi(i).has_point(p):
					som.toca("forja" if progresso.escolhe_heroi(D.ORDEM_HEROIS[i]) else "nao")
		"build":
			if _parte_para_a_luta(p):
				return
			if R_VOLTAR.has_point(p):
				som.toca("toque")
				_volta()
				return
			for i in 3:
				if _r_build(i).has_point(p):
					som.toca("forja")
					progresso.troca_build(i)
			for i in 4:
				if _r_parte(i).has_point(p):
					som.toca("toque")
					estado = ["herois", "b_torres", "b_arma", "b_selo"][i]
					break
		"b_torres", "b_selo", "b_arma":
			if R_VOLTAR.has_point(p):
				som.toca("toque")
				_volta()
				return
			if estado == "b_arma":
				for i in 3:
					if Rect2(_r_heroi(i).position + Vector2(0, 20), _r_heroi(i).size).has_point(p):
						som.toca("forja" if progresso.escolhe_arma(i) else "nao")
				return
			for i in 6:
				if _r_seis(i).has_point(p):
					var foi := progresso.troca_torre(D.ORDEM_TORRES[i]) if estado == "b_torres" else progresso.escolhe_selo(D.ORDEM_SELOS[i])
					som.toca("forja" if foi else "nao")
		"treino":
			if R_VOLTAR.has_point(p):
				som.toca("toque")
				_volta()
				return
			for i in 3:
				for k in 2:
					if _r_dom(i, k).has_point(p):
						som.toca("forja" if progresso.escolhe_dom(aluno, i, k) else "nao")
		"missoes":
			if R_VOLTAR.has_point(p):
				som.toca("toque")
				_volta()
			var lista := progresso.missoes()
			for i in lista.size():
				if _r_recebe(i).has_point(p) and not progresso.pagas.has(lista[i].id):
					som.toca("forja" if progresso.recebe(lista[i]) else "nao")
		"forja":
			if R_VOLTAR.has_point(p):
				_escolhe(numero)
				estado = "menu"
				som.toca("toque")
			for i in 2:
				if _r_pagina(i).has_point(p) and pagina_forja != i:
					pagina_forja = i
					som.toca("toque")
			for i in range(pagina_forja * D.FORJA_PAGINA, (pagina_forja + 1) * D.FORJA_PAGINA):
				if _r_forja(i).has_point(p):
					var ja := progresso.nivel(D.FORJA[i].id) >= D.FORJA_MAX
					var fez := progresso.forjar(D.FORJA[i].id)
					som.toca("forja" if fez else "toque" if ja else "nao")
					conta_t = 0.0
					if not fez or progresso.nivel(D.FORJA[i].id) >= D.FORJA_MAX:
						# Cheia, ou sem cinzas: conta o que o nível 10 faz
						conta_i = i
						conta_t = 5.0
						if fez:
							dourou_i = i
							dourou_t = 1.0
							som.toca("sino", 0.0)
		"online":
			if R_VOLTAR.has_point(p):
				som.toca("toque")
				_volta()
			elif rol.fase in ["pronto", "erro"] and range(ABAS.size()).any(func(i): return _r_aba(i).has_point(p)):
				aba = ABAS[range(ABAS.size()).filter(func(i): return _r_aba(i).has_point(p))[0]]
				rol.melhores = []
				som.toca("toque")
				_mostra_aba()
			elif rol.fase == "pronto" and R_NOME.has_point(p):
				som.toca("toque")
				_troca_nome()
			elif R_BUSCA.has_point(p) and rol.fase != "espera":
				som.toca("toque")
				match rol.fase:
					"convite": _entra()
					"pronto":
						if aba in DE_ONDA:
							_pelo_portao(comeca.bind(numero, aba))
						else:
							_procura_rival()
					_: _abre_online()
		"opcoes":
			_toca_opcoes(p)
		"pausa":
			if _r_final(0).has_point(p):
				estado = "jogo"
			elif _r_final(1).has_point(p):
				_abre_opcoes("pausa")
			elif _r_final(2).has_point(p):
				if duelo.sozinho and duelo.onda > 0:
					# Parar no meio vale o que já foi feito
					duelo.vencedor = 1
					_acaba()
					return
				if online:
					# Desistir conta como derrota
					_manda_resultado(1)
				_vai_menu("online" if online else "menu")
		"fim":
			if _r_final(0).has_point(p) and online:
				_vai_menu("online")
			elif _r_final(0).has_point(p):
				_escolhe(_depois())
				_pelo_portao(comeca.bind(numero, duelo.modo))
			elif _pode_repetir() and _r_final(3).has_point(p):
				_pelo_portao(comeca.bind(numero))
			elif _r_final(1).has_point(p):
				_vai_menu("forja")
			elif _r_final(2).has_point(p):
				_vai_menu("menu")
		"escolha":
			# Quem está tocando depressa na partida não escolhe sem querer
			if t - entrou < 0.45:
				return
			for i in duelo.oferta[0].size():
				if _r_reliquia(i).has_point(p):
					var d := D.reliquia(duelo.oferta[0][i])
					duelo.manda(0, {"o": "reliquia", "qual": i})
					estado = "jogo"
					som.toca("forja", 0.0)
					_avisa("%s: %s" % [d.nome, d.dica], 3.5)
					clarao_cor = COR_RELIQUIA[d.id]
					clarao_t = 1.0
					break
		"jogo":
			_toca_jogo(p)


func _vai_menu(qual: String) -> void:
	estado = qual
	_escolhe(progresso.liberado)
	if qual == "forja":
		_pinta("forja")
	elif qual == "online":
		_abre_online()
	if qual != "online":
		online = false
	som.toca("toque")
	_prepara_demo()


# ---------- opções ----------

## De onde a pessoa veio: "menu" ou "pausa"
var opcoes_de := "menu"
## O volume que o dedo está puxando (-1 = nenhum)
var puxa := -1
## "Recomeçar do zero" pede um segundo toque dentro deste tempo
var apaga_t := -9.0
const VOLUMES := [["musica", "Música"], ["efeitos", "Efeitos"], ["voz", "Narrador"]]
const GRAFICOS := [["auto", "Automática"], ["bonita", "Bonita"], ["leve", "Leve"]]
const DICA_GRAFICO := {"auto": "O jogo se ajusta para não travar", "bonita": "Tudo ligado, gasta mais bateria", "leve": "Mais lisa e gasta menos bateria"}


func na_pausa() -> bool:
	return estado == "opcoes" and opcoes_de == "pausa"


func _abre_opcoes(de: String) -> void:
	opcoes_de = de
	apaga_t = -9.0
	estado = "opcoes"
	som.toca("toque")
	if de == "menu":
		_pinta("forja")


func _r_volume(i: int) -> Rect2:
	return Rect2(118, 236 + i * 112, 484, 36)


func _r_grafico(i: int) -> Rect2:
	return Rect2(678 + i * 163, 210, 156, 66)


## Linha de liga e desliga das opções.
func _chave(r: Rect2, k: float, nome: String, sim: bool) -> void:
	r = _aperta(Rect2(r.position + Vector2(0, k), r.size))
	_vidro(r, 16, Color(1, 1, 1, 0.22), 1.0, Color(0.055, 0.05, 0.085, 0.80))
	_texto(Vector2(r.position.x + 22, r.get_center().y + 10), nome, 28, PAPEL, f_forte)
	var chave := Rect2(r.end.x - 92, r.get_center().y - 19, 70, 38)
	_vidro(chave, 19, Color(1, 1, 1, 0.25), 1.0, A.FOGO if sim else Color(0.16, 0.15, 0.19), Color(0, 0, 0, 0), 0)
	hud.draw_circle(Vector2(chave.end.x - 19 if sim else chave.position.x + 19, chave.get_center().y), 14, Color("ffe9c4"), true, -1, true)


func _r_treme() -> Rect2:
	return Rect2(678, 334, 482, 62) if no_app else Rect2(678, 346, 482, 70)


func _r_discord() -> Rect2:
	return Rect2(678, 406, 482, 62) if no_app else Rect2()


func _r_apaga() -> Rect2:
	return Rect2(678, 490, 482, 62) if no_app else Rect2(678, 470, 482, 70)


func _toca_opcoes(p: Vector2) -> void:
	if R_VOLTAR.has_point(p):
		som.toca("toque")
		_volta()
		return
	for i in 3:
		if _r_volume(i).grow_individual(14, 26, 14, 26).has_point(p):
			puxa = i
			_puxa_volume(p)
			return
		if _r_grafico(i).has_point(p) and progresso.grafico != GRAFICOS[i][0]:
			progresso.grafico = GRAFICOS[i][0]
			progresso.guarda()
			som.toca("toque")
			if progresso.grafico == "auto" and cena.leveza != cena.minimo:
				cena.alivia(cena.minimo)
			_jeito_do_aparelho()
	if _r_treme().has_point(p):
		progresso.treme = not progresso.treme
		progresso.guarda()
		som.toca("toque")
	elif _r_discord().has_point(p):
		progresso.no_discord = not progresso.no_discord
		progresso.guarda()
		som.toca("toque")
	elif _r_apaga().has_point(p) and opcoes_de == "menu":
		if t - apaga_t < 4.0:
			_recomeca()
		else:
			apaga_t = t
			som.toca("nao")


func _puxa_volume(p: Vector2) -> void:
	var r := _r_volume(puxa)
	# De 5 em 5, e perto do começo vira zero
	progresso.sons[VOLUMES[puxa][0]] = snappedf(clampf((p.x - r.position.x) / r.size.x, 0.0, 1.0), 0.05)
	som.ajusta(progresso.sons)


## Soltou o dedo: uma amostra de como ficou.
func _solta_volume() -> void:
	var qual: String = VOLUMES[puxa][0]
	puxa = -1
	progresso.guarda()
	if qual == "voz":
		som.fala("comeca", 0.0, true)
	elif qual == "efeitos":
		som.toca("golpe")


## Veio outro progresso da conta: o jogo recomeça do arquivo.
func _abre_progresso() -> void:
	progresso = Progresso.new()
	estado = "menu"
	_escolhe(progresso.liberado)


## Apaga a evolução. A conta do Online e as opções ficam.
func _recomeca() -> void:
	var antes := progresso
	DirAccess.remove_absolute(Progresso.arquivo)
	progresso = Progresso.new()
	progresso.conta = antes.conta
	if progresso.com_login():
		progresso.conta.sujo = true
	progresso.sons = antes.sons
	progresso.grafico = antes.grafico
	progresso.treme = antes.treme
	progresso.no_discord = antes.no_discord
	progresso.guarda()
	apaga_t = -9.0
	som.toca("derrota", 0.0)
	_escolhe(1)
	estado = "menu"


func _engrenagem(c: Vector2, r: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a), sin(a)) * r * (1.0 if i % 4 < 2 else 0.74))
	hud.draw_colored_polygon(pts, cor)
	hud.draw_circle(c, r * 0.34, Color(0.09, 0.07, 0.10), true, -1, true)


func _desenha_opcoes() -> void:
	if opcoes_de == "menu":
		_desenha_pintura(0.55)
		_desenha_brasas()
	else:
		_veu(0.78)
	_volta_topo()
	_titulo(Vector2(640, 88), "Opções", 72, A.FOGO_CLARO, f_titulo)
	var k := 30.0 * (1.0 - _surge(0))
	for x in [90.0, 650.0]:
		_vidro(Rect2(x, 124 + k, 540, 446), 22, Color(1, 1, 1, 0.18), 1.0, Color(0.045, 0.04, 0.07, 0.90), Color(0, 0, 0, 0.5), 18)
	_esquerda(Vector2(118, 178 + k), "Sons", 40, PAPEL, f_titulo)
	for i in 3:
		var r := _r_volume(i)
		r.position.y += k
		var v: float = progresso.sons[VOLUMES[i][0]]
		_esquerda(r.position + Vector2(0, -10), VOLUMES[i][1], 28, PAPEL, f_forte)
		var s := "%d%%" % roundi(v * 100.0) if v > 0.0 else "Desligado"
		_esquerda(Vector2(r.end.x - f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x, r.position.y - 10), s, 26, A.FOGO_CLARO if v > 0.0 else APAGADO, f_forte)
		var trilho := Rect2(r.position.x, r.get_center().y - 7, r.size.x, 14)
		_barra(trilho, v, A.FOGO)
		var bola := Vector2(trilho.position.x + 16 + (trilho.size.x - 32) * v, r.get_center().y)
		if puxa == i:
			A.brilho(hud, bola, 52, Color(1, 0.5, 0.15, 0.7))
		hud.draw_circle(bola + Vector2(0, 2), 18, Color(0, 0, 0, 0.5), true, -1, true)
		hud.draw_circle(bola, 17, Color("ffe9c4") if v > 0.0 else Color(0.55, 0.52, 0.55), true, -1, true)
		hud.draw_circle(bola, 9, A.FOGO if v > 0.0 else Color(0.35, 0.33, 0.36), true, -1, true)
	_esquerda(Vector2(678, 178 + k), "Imagem", 40, PAPEL, f_titulo)
	for i in 3:
		var r := _aperta(Rect2(_r_grafico(i).position + Vector2(0, k), _r_grafico(i).size))
		var sou: bool = progresso.grafico == GRAFICOS[i][0]
		_vidro(r, 16, Color(A.FOGO_CLARO, 0.95) if sou else Color(1, 1, 1, 0.22), 1.0, Color(0.36, 0.13, 0.05, 0.92) if sou else Color(0.055, 0.05, 0.085, 0.80))
		_meio(r.get_center() + Vector2(0, 10), GRAFICOS[i][1], 27, PAPEL if sou else PAPEL.darkened(0.25), f_forte)
	_meio(Vector2(919, 310 + k), DICA_GRAFICO[progresso.grafico], 25, PAPEL.darkened(0.15), f_forte)
	_chave(_r_treme(), k, "Tela treme nos golpes", progresso.treme)
	if no_app:
		_chave(_r_discord(), k, "Mostrar no Discord", progresso.no_discord)
	if opcoes_de == "menu":
		var pede := t - apaga_t < 4.0
		var ra := _aperta(Rect2(_r_apaga().position + Vector2(0, k), _r_apaga().size))
		_vidro(ra, 16, Color(VERMELHO, 0.95 if pede else 0.45), 1.0, Color(0.40, 0.05, 0.04, 0.95) if pede else Color(0.055, 0.05, 0.085, 0.80))
		_meio(ra.get_center() + Vector2(0, 10), "Toque de novo: apaga tudo" if pede else "Recomeçar do zero", 28, PAPEL if pede else VERMELHO.lightened(0.3), f_forte)
	_meio(Vector2(640, 622), "Músicas criadas com ACE-Step 1.5. Narrador: Kokoro.", 23, PAPEL.darkened(0.25), f_forte)
	if no_app:
		_meio(Vector2(640, 690), "F11: tela cheia.  Na luta, 7: velocidade e 8: ver o rival", 23, A.FOGO_CLARO, f_forte)
	_meio(Vector2(640, 652), "Letras Grenze Gotisch e Alegreya Sans. Feito com Godot.", 23, PAPEL.darkened(0.25), f_forte)


func _toca_jogo(p: Vector2) -> void:
	var c := duelo.campos[0]
	if menu_lugar >= 0 and _toca_menu_torre(p, c):
		return
	if R_PAUSA.grow(4).has_point(p):
		estado = "pausa"
		return
	if R_VELOCIDADE.has_point(p):
		velocidade = 3 - velocidade
		return
	if R_RIVAL.has_point(p):
		if duelo.sozinho:
			_avisa("%s: %s" % [duelo.regra.nome, duelo.regra.dica] if duelo.modo == "desafio" else "Próximo chefe: " + D.INIMIGOS[_proximo_chefe()].nome, 3.0)
			return
		som.toca("toque")
		if duelo.modo == "guerra":
			_avisa("O castelo roxo é o do rival: apague a chama dele", 3.0)
			return
		_ve(1 - vendo, 20.0)
		return
	var tem: Array = duelo.campos[vendo].reliquias
	for i in tem.size():
		if _r_tem(i).grow(4).has_point(p):
			var d := D.reliquia(tem[i])
			_avisa("%s: %s" % [d.nome, d.dica], 3.5)
			som.toca("toque")
			return
	var no_poder: bool = p.distance_to(R_GOLPE) <= raio_poder[0] + 8 or p.distance_to(R_MURALHA) <= raio_poder[1] + 8
	var na_carta := range(4).any(func(i): return _r_envio(i).has_point(p))
	if vendo == 1 and not na_carta and p.y > 60 + topo:
		# Tocar no campo só volta; os poderes voltam e já valem
		_ve(0)
		if not no_poder:
			som.toca("toque")
			return
	if p.distance_to(R_GOLPE) <= raio_poder[0] + 8:
		mirando = false
		duelo.manda(0, {"o": "golpe"})
		return
	if p.distance_to(R_MURALHA) <= raio_poder[1] + 8:
		mirando = not mirando and c.heroi.muralha <= 0.0 and c.heroi.volta <= 0.0
		menu_lugar = -1
		return
	for i in 4:
		if _r_envio(i).has_point(p) and duelo.sozinho:
			var d: Dictionary = D.PRECES[c.preces[i]]
			if duelo.manda(0, {"o": "prece", "qual": c.preces[i]}):
				_avisa("%s: %s" % [d.nome, d.dica.to_lower()])
				return
			som.toca("nao")
			if duelo.onda == 0:
				_avisa("As preces liberam quando a onda 1 começar")
			elif c.envio_espera > 0.0:
				_avisa("Espere %d s para rezar de novo" % ceili(c.envio_espera))
			else:
				_avisa("%s. Faltam %d almas" % [d.dica, d.custo - c.almas])
			return
		if _r_envio(i).has_point(p):
			var qual: int = D.CARTAS[duelo.mapa][i]
			if duelo.manda(0, {"o": "enviar", "qual": qual}):
				_avisa("%s em marcha!" % D.ENVIOS[qual].nome if duelo.modo == "guerra" else "%s no campo do rival!" % D.ENVIOS[qual].nome)
				_ve(1, 9.0)
				som.toca("onda", 0.2)
			elif duelo.onda == 0:
				_avisa("O ataque libera quando a onda 1 começar")
				som.toca("nao")
			elif c.envio_espera > 0.0:
				_avisa("Espere %d s para atacar de novo" % ceili(c.envio_espera))
				som.toca("nao")
			elif c.almas < D.ENVIOS[qual].custo:
				_avisa("Faltam %d almas: mate mais monstros" % (D.ENVIOS[qual].custo - c.almas))
				som.toca("nao")
			return
	if p.y < 60 + topo:
		return
	if mirando:
		duelo.manda(0, {"o": "muralha", "p": cena.chao_em(p + position)})
		mirando = false
		return
	for i in c.lugares.size():
		var l := _p_lugar(i)
		var alto := 84.0 if c.torres[i] != null else 26.0
		if Rect2(l.x - 36, l.y - alto, 72, alto + 26).has_point(p):
			menu_lugar = -1 if menu_lugar == i else i
			som.toca("toque")
			return
	if menu_lugar >= 0:
		menu_lugar = -1
		return
	if not duelo.manda(0, {"o": "mover", "p": cena.chao_em(p + position)}) and c.feitico.has("teia"):
		_avisa("%s não sai: está na teia!" % _nosso())
		som.toca("nao")


func _toca_menu_torre(p: Vector2, c: Campo) -> bool:
	if c.torres[menu_lugar] == null:
		var quais := _torres_da_vez()
		for i in quais.size():
			if _r_opcao(i, quais.size()).has_point(p):
				if duelo.manda(0, {"o": "construir", "lugar": menu_lugar, "tipo": quais[i]}):
					menu_lugar = -1
				else:
					_avisa("Falta ouro")
					som.toca("nao")
				return true
		return _r_menu(quais.size()).has_point(p)
	var tr = c.torres[menu_lugar]
	var quantas := _quantas(tr)
	for i in quantas - 1:
		if not _r_opcao(i, quantas).has_point(p):
			continue
		var ordem := {"o": "melhorar", "lugar": menu_lugar}
		if tr.nivel == 1:
			ordem.caminho = i
		if duelo.manda(0, ordem):
			if tr.nivel == 2:
				_avisa("%s: %s" % [D.CAMINHOS[tr.tipo][i].nome, D.CAMINHOS[tr.tipo][i].dica.to_lower()])
			menu_lugar = -1
		elif tr.nivel < 2:
			_avisa("Falta ouro")
			som.toca("nao")
		return true
	if _r_opcao(quantas - 1, quantas).has_point(p):
		duelo.manda(0, {"o": "vender", "lugar": menu_lugar})
		menu_lugar = -1
		return true
	return _r_menu(quantas).has_point(p)
