extends Node2D
## A tela: menu, partida e fim. As regras ficam em res://regras; aqui só se desenha e se toca.

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Campo = preload("res://regras/campo.gd")
const A = preload("res://jogo/desenho.gd")
const Partida3D = preload("res://jogo/partida3d.gd")

const Som = preload("res://jogo/som.gd")
const Progresso = preload("res://jogo/progresso.gd")

const PAPEL := Color("e9dfc8")
const APAGADO := Color("a39d92")
const PAINEL := Color(0.075, 0.08, 0.105, 0.94)
const BORDA := Color("4d4439")
const VERMELHO := Color("e0563f")
const FERRO_ESCURO := Color("3a3f4a")

const RAIO_PODER := 45.0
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
var rival := {}
var ganho := {}
var estado := "menu"  # menu, forja, jogo, pausa, fim
var progresso: Progresso
var som: Som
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
var f_titulo: Font
var f_texto: Font
var f_forte: Font


func _ready() -> void:
	f_titulo = _fonte("GrenzeGotisch")
	f_texto = _fonte("AlegreyaSans-Bold")
	f_forte = _fonte("AlegreyaSans-ExtraBold")
	progresso = Progresso.new()
	numero = progresso.liberado
	som = Som.new()
	add_child(som)
	som.liga(progresso.som)
	cena = Partida3D.new()
	cena.mapa = D.mapa_do_duelo(numero)
	mundo = Node2D.new()
	hud = Node2D.new()
	for n in [cena, mundo, hud]:
		add_child(n)
	logo = TextureRect.new()
	logo.texture = load("res://arte/menu/logo.png")
	logo.material = ShaderMaterial.new()
	logo.material.shader = load("res://jogo/logo.gdshader")
	logo.material.set_shader_parameter("ruido", load("res://arte/cena/ruido.png"))
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.size = Vector2(560, 327)
	add_child(logo)
	_pinta(_retrato(numero))
	pintura_t = 1.0
	pintura_antes = pintura
	mundo.draw.connect(_desenha_mundo)
	hud.draw.connect(_desenha_hud)
	get_viewport().size_changed.connect(_ajusta)
	_ajusta()
	_prepara_demo()


func _fonte(parte: String) -> Font:
	for a in ResourceLoader.list_directory("res://fontes"):
		if a.begins_with(parte) and a.ends_with(".ttf"):
			# Algarismos todos da mesma altura
			var v := FontVariation.new()
			v.base_font = load("res://fontes/" + a)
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
	var folga := minf(position.x, 44.0)
	lado = position.x - folga
	esquerda = -position.x + folga
	topo = -position.y
	baixo = 720.0 + position.y
	logo.position = Vector2(coluna() - 34, -58)
	R_PAUSA = Rect2(1222 + lado, 8 + topo, 48, 48)
	R_VELOCIDADE = Rect2(1168 + lado, 8 + topo, 48, 48)
	R_RIVAL = Rect2(952 + lado, 8 + topo, 208, 48)
	R_GOLPE = Vector2(1118 + lado, baixo - 68)
	R_MURALHA = Vector2(1222 + lado, baixo - 68)


## No menu a partida fica parada: quem aparece é a pintura do mapa escolhido.
func _prepara_demo() -> void:
	duelo = Duelo.new(cena.mapa)
	_limpa()


func comeca(n: int) -> void:
	_escolhe(n)
	rival = D.rival_do_duelo(numero)
	duelo = Duelo.new(rival.mapa)
	duelo.campos[0].poe_forja(progresso.forja)
	duelo.poe_rival(1, rival, randi())
	estado = "jogo"
	_limpa()
	dadas.clear()
	_avisa(("" if numero == 1 else D.MAPAS[rival.mapa].nome + ": ") + "toque num círculo de pedra e construa uma torre", 5.0)
	aviso = aviso[0].to_upper() + aviso.substr(1)


## Cada mapa tem a sua cena; só refaz quando o mapa muda.
func _troca_cena(mapa: int) -> void:
	if cena.mapa == mapa:
		return
	var nova := Partida3D.new()
	nova.mapa = mapa
	var leveza: int = cena.leveza
	var onde := cena.get_index()
	cena.free()
	cena = nova
	add_child(cena)
	move_child(cena, onde)
	if leveza > 0:
		cena.alivia(leveza)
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
	aviso = ""
	aviso_t = 0.0


## Troca o campo na tela. Só muda o que se vê: os dois continuam lutando.
func _ve(lado: int, tempo := 0.0) -> void:
	vendo_t = tempo
	if vendo == lado:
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
	if not (OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")):
		return
	if o_que == NOTIFICATION_APPLICATION_PAUSED or o_que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		AudioServer.set_bus_mute(0, true)
		if estado == "jogo":
			estado = "pausa"
	elif (o_que == NOTIFICATION_APPLICATION_RESUMED or o_que == NOTIFICATION_APPLICATION_FOCUS_IN) and progresso:
		AudioServer.set_bus_mute(0, not progresso.som)


func _process(dt: float) -> void:
	t += dt
	espada_t = maxf(espada_t - dt * 4.0, 0.0)
	aviso_t = maxf(aviso_t - dt, 0.0)
	tremor = maxf(tremor - dt * 14.0, 0.0)
	ferida = maxf(ferida - dt * 1.5, 0.0)
	alarme = maxf(alarme - dt, 0.0)
	toque_t = maxf(toque_t - dt * 4.0, 0.0)
	for k in contas:
		contas[k].pulo = maxf(contas[k].pulo - dt * 5.0, 0.0)
	for x in numeros:
		x.t += dt
	numeros = numeros.filter(func(x): return x.t < 0.9)
	som.clima(estado == "jogo")
	for k in recuos.keys():
		recuos[k] = maxf(recuos[k] - dt * 3.5, 0.0)
	for e in efeitos:
		e.t += dt
	efeitos = efeitos.filter(func(e): return e.t < e.dura)
	get_viewport().disable_3d = _no_menu()
	logo.visible = estado == "menu" and not em_pe
	pintura_t = minf(pintura_t + dt * 2.2, 1.0)
	if estado == "jogo":
		acumulado += minf(dt, 0.1) * velocidade
		while acumulado >= D.PASSO:
			acumulado -= D.PASSO
			duelo.anda()
			for lado in 2:
				_ouve(duelo.campos[lado], lado)
		if duelo.vencedor != -1:
			_ve(0)
			estado = "fim"
			_pinta("heroi" if duelo.vencedor == 0 else _retrato(numero))
			ganho = progresso.fecha(numero, duelo.vencedor, duelo.onda)
			som.toca("vitoria" if duelo.vencedor == 0 else "derrota", 0.0)
			menu_lugar = -1
			mirando = false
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


func _no_menu() -> bool:
	return estado == "menu" or estado == "forja"


## Nos dois primeiros duelos, uma dica de cada vez, na hora em que ela serve.
func _ensina() -> void:
	if numero > 2 or aviso_t > 0.0 or vendo == 1:
		return
	var c := duelo.campos[0]
	var dicas := [
		["almas", duelo.onda > 0 and c.almas >= D.ENVIOS[0].custo, "Você tem almas: toque em Matilha e veja o ataque ao rival"],
		["golpe", c.heroi.segurando >= 2 and c.heroi.golpe <= 0.0, "Guardião cercado: toque em Golpe"],
		["andar", duelo.onda >= 2, "Toque no chão para levar o Guardião até a briga"],
		["melhora", duelo.onda >= 3 and c.ouro >= 110, "Toque numa torre para melhorar"],
		["voa", duelo.onda == 4, "Corvos vêm aí: só Arqueiros e Balista acertam voador"],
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
		alcance = D.TORRES[c.torres[menu_lugar].tipo].alcance[c.torres[menu_lugar].nivel]
	cena.desenha(c, efeitos, clampf(acumulado / D.PASSO, 0.0, 1.0) if estado != "fim" else 1.0, recuos,
		menu_lugar, alcance, not _no_menu() and vendo == 0, espada_t, tremor, dt if estado != "pausa" else 0.0)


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
			continue
		cena.ouve(ev)
		if estado == "jogo":
			_soa(ev)
		match ev.e:
			"tiro":
				recuos[ev.lugar] = 1.0
				_efeito(ev.tipo, ev.p, 0.5 if ev.tipo != "arqueiros" else 0.16, {"de": ev.de, "lugar": ev.lugar})
			"morreu":
				if ev.ouro > 0:
					var junto := false
					for x in numeros:
						if x.t < 0.45 and x.p.distance_to(ev.p) < 85.0:
							x.n += ev.ouro
							x.t = minf(x.t, 0.12)
							junto = true
							break
					if not junto:
						numeros.append({"p": ev.p, "t": 0.0, "n": ev.ouro})
			"espada":
				espada_t = 1.0
				heroi_lado = 1.0 if ev.p.x >= ev.de.x else -1.0
				_efeito("corte", ev.p, 0.2)
			"golpe":
				_efeito("golpe", ev.p, 0.6)
				tremor = 6.0
			"construiu":
				_efeito("poeira", ev.p, 0.6)
			"ergueu":
				_efeito("ergue", ev.p, 0.8)
			"rei":
				_efeito("grito", ev.p, 1.0)
				tremor = 7.0
			"chegou":
				tremor = 5.0
				if lado == 0:
					ferida = 1.0
	c.eventos.clear()


## O que precisa ser dito mesmo com a tela no outro campo. Devolve se o evento acaba aqui.
func _noticia(ev: Dictionary, lado: int) -> bool:
	if lado == 1:
		if ev.e == "chegou" and ev.enviado:
			_avisa("Suas tropas tiraram %d da chama do rival!" % ev.dano, 2.5)
			som.toca("golpe")
			contas["rival"] = {"v": duelo.campos[1].chama, "pulo": 1.0}
		# A chegada das suas tropas já foi anunciada no toque do botão
		return ev.e in ["invasao", "onda"]
	match ev.e:
		"chegou":
			# Olhando o rival: avisa em vermelho, mas quem decide voltar é o jogador
			if vendo == 1:
				ferida = 1.0
				alarme = 2.5
				som.toca("perdeu_chama")
		"rei":
			_avisa("O Rei apagou suas torres!")
		"heroi_caiu":
			_avisa("O Guardião caiu! Volta em %d segundos" % int(D.HEROI.volta))
		"invasao":
			_avisa("O rival mandou: " + D.ENVIOS[ev.qual].nome)
		"onda":
			_avisa("Onda %d" % duelo.onda if duelo.onda < D.ONDAS.size() else "Última onda: o Rei Sem Rosto!", 2.5)
	return false


func _soa(ev: Dictionary) -> void:
	match ev.e:
		"tiro":
			som.toca({"arqueiros": "flecha", "braseiro": "fogo", "sino": "sino", "balista": "balista"}[ev.tipo])
		"chegou":
			som.toca("perdeu_chama")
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
	var meio: float = clampf(acumulado / D.PASSO, 0.0, 1.0)
	for e in c.inimigos:
		if e.vida < e.vida_max:
			var p := _p_px(e.antes.lerp(e.pos, meio), Partida3D.B.CORPOS[e.tipo].alto)
			A.barra(mundo, p, 64.0 if e.tipo == "rei" else 30.0, e.vida / e.vida_max, (cena.cor_enviado if vendo == 1 else Color("b06cff")) if e.enviado else Color("e2523c"))
	var h := c.heroi
	if h.volta <= 0.0:
		A.barra(mundo, _p_px(h.antes.lerp(h.pos, meio), 2.15), 42, h.vida / c.heroi_max(), Color("66d17a"))
	for x in numeros:
		var p := _p_px(x.p, 1.4 + x.t * 1.1)
		var a := clampf((0.9 - x.t) * 3.0, 0.0, 1.0)
		mundo.draw_string_outline(f_forte, p - Vector2(40, 0), "+%d" % x.n, HORIZONTAL_ALIGNMENT_CENTER, 80, 26, 7, Color(0.12, 0.06, 0.02, a))
		mundo.draw_string(f_forte, p - Vector2(40, 0), "+%d" % x.n, HORIZONTAL_ALIGNMENT_CENTER, 80, 26, Color(1.0, 0.82, 0.35, a))
	# Clarão vermelho nas bordas quando a chama perde vida
	if ferida > 0.0:
		var v := Rect2(-position, get_viewport_rect().size)
		var forte := Color(0.8, 0.08, 0.02, 0.6 * ferida)
		var nada := Color(0.8, 0.08, 0.02, 0.0)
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
		_desenha_toque()
		return
	if estado == "forja":
		_desenha_forja()
		_desenha_toque()
		return
	var c := duelo.campos[0]
	_desenha_sombras()
	# Recursos
	var x := esquerda + 12.0
	for par in [["chama", c.chama, PAPEL if c.chama > 6 else VERMELHO], ["ouro", c.ouro, PAPEL], ["almas", c.almas, PAPEL]]:
		var larg := 56.0 + 14.0 * str(par[1]).length()
		_vidro(Rect2(x, 11 + topo, larg, 40), 20)
		_arte(par[0], Rect2(x + 3, 11 + topo, 40, 40))
		_conta(par[0], Vector2(x + 45, 40 + topo), par[1], par[2])
		x += larg + 8.0
	# Onda: a barrinha embaixo mostra quanto falta para a próxima
	var falta := duelo.falta_onda()
	var r_onda := Rect2(565, 8 + topo, 150, 36)
	_vidro(r_onda, 18)
	_meio(Vector2(640, 33 + topo), "Onda %d/%d" % [duelo.onda, D.ONDAS.size()] if duelo.onda > 0 else "Prepare-se", 23, PAPEL, f_forte)
	if duelo.onda < D.ONDAS.size():
		var nomes := []
		for g in D.ONDAS[duelo.onda]:
			nomes.append("%s x%d" % [D.INIMIGOS[g[0]].nome, g[1]] if g[1] > 1 else D.INIMIGOS[g[0]].nome)
		_meio_contornado(Vector2(640, 63 + topo), "%d s: %s" % [ceili(falta), ", ".join(nomes)], 18, A.FOGO_CLARO if falta < 5.0 else PAPEL)
	_vidro(R_VELOCIDADE, 24)
	_meio(R_VELOCIDADE.get_center() + Vector2(0, 8), "%dx" % velocidade, 22, PAPEL if velocidade == 1 else A.FOGO_CLARO, f_forte)
	_vidro(R_PAUSA, 24)
	for q in [-7, 2]:
		hud.draw_rect(Rect2(R_PAUSA.get_center() + Vector2(q, -8), Vector2(5, 16)), PAPEL)
	if vendo == 1:
		_desenha_visita()
	_desenha_rival()
	_desenha_envios(c)
	_desenha_poderes(c)
	if mirando:
		_meio_contornado(Vector2(640, 108 + topo), "Toque na estrada para erguer a muralha", 24, A.FOGO_CLARO)
	elif aviso_t > 0.0:
		var desce := 46.0 if vendo == 1 else 0.0
		var cor := PAPEL
		cor.a = minf(aviso_t * 2.0, 1.0)
		var larg := f_forte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36
		_vidro(Rect2(640 - larg / 2, 80 + desce + topo, larg, 38), 19, LINHA, cor.a)
		_meio(Vector2(640, 106 + desce + topo), aviso, 22, cor, f_forte)
	if menu_lugar >= 0:
		_desenha_menu_torre(c)
	if estado == "pausa":
		_desenha_pausa()
	elif estado == "fim":
		_desenha_fim()
	_desenha_toque()


## Moldura e faixa enquanto a tela mostra o campo do rival.
func _desenha_visita() -> void:
	var tela := get_viewport_rect().size
	var cor := A.ALMA if alarme <= 0.0 else VERMELHO
	hud.draw_rect(Rect2(-position + Vector2(2, 2), tela - Vector2(4, 4)), cor, false, 4)
	var s := "Campo do rival: toque para voltar" if alarme <= 0.0 else "Sua chama está apanhando! Toque para voltar"
	var larg := f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36
	_vidro(Rect2(640 - larg / 2, 80 + topo, larg, 38), 19, cor)
	_meio(Vector2(640, 106 + topo), s, 22, cor.lightened(0.35), f_forte)


## Só um escurecido nas bordas: o campo aparece por trás de tudo.
func _desenha_sombras() -> void:
	var tela := get_viewport_rect().size - position
	var f := Color(0.02, 0.015, 0.03, 0.5)
	var e := Color(f, 0)
	hud.draw_polygon(PackedVector2Array([Vector2(-position.x, topo), Vector2(tela.x, topo), Vector2(tela.x, topo + 80), Vector2(-position.x, topo + 80)]), PackedColorArray([f, f, e, e]))
	hud.draw_polygon(PackedVector2Array([Vector2(-position.x, tela.y - 120), Vector2(tela.x, tela.y - 120), tela, Vector2(-position.x, tela.y)]), PackedColorArray([e, e, f, f]))


## Fundo de tudo no painel da partida: vidro escuro liso, canto redondo e um fio de borda.
const LINHA := Color(1, 1, 1, 0.14)
var _vidros := {}

func _vidro(r: Rect2, canto: int, borda := LINHA, forca := 1.0, cor := Color(0.055, 0.05, 0.085, 0.74)) -> void:
	var k := [canto, borda, cor]
	if not _vidros.has(k):
		var e := StyleBoxFlat.new()
		e.bg_color = cor
		e.border_color = borda
		e.set_border_width_all(2)
		e.set_corner_radius_all(canto)
		e.corner_detail = 12
		_vidros[k] = e
	if forca < 1.0:
		var e: StyleBoxFlat = _vidros[k].duplicate()
		e.bg_color.a *= forca
		e.border_color.a *= forca
		hud.draw_style_box(e, r)
		return
	hud.draw_style_box(_vidros[k], r)


func _meio_contornado(p: Vector2, s: String, tam: int, cor: Color) -> void:
	hud.draw_string_outline(f_forte, p - Vector2(500, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 1000, tam, 7, Color(0.03, 0.015, 0.03, 0.85))
	_meio(p, s, tam, cor, f_forte)


func _desenha_rival() -> void:
	var pulo: float = contas.rival.pulo if contas.has("rival") else 0.0
	var r := R_RIVAL
	_vidro(r, 24, Color(A.ALMA, 0.75) if vendo == 1 else LINHA)
	var nome: String = rival.get("nome", "")
	var tam := 20
	while tam > 14 and f_forte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 116.0:
		tam -= 1
	_texto(r.position + Vector2(18, 22), nome, tam, PAPEL, f_forte)
	_texto(r.position + Vector2(18, 40), "Ver o rival" if vendo == 0 else "Voltar", 17, A.ALMA, f_forte)
	_arte("chama", Rect2(r.position + Vector2(132, 5), Vector2(38, 38)))
	_texto(r.position + Vector2(168, 33 + 3.0 * pulo), str(duelo.campos[1].chama), 25 + int(10.0 * pulo), (PAPEL if duelo.campos[1].chama > 6 else A.FOGO).lerp(A.ALMA, pulo), f_forte)


var subida := [1.0, 1.0, 1.0, 1.0]

func _r_envio(i: int) -> Rect2:
	return Rect2(428 + i * 108, baixo - 104, 100, 96)


func _desenha_envios(c: Campo) -> void:
	for i in D.ENVIOS.size():
		var d: Dictionary = D.ENVIOS[i]
		var r := _r_envio(i)
		var pode: bool = c.almas >= d.custo and c.envio_espera <= 0.0 and duelo.onda > 0
		# A carta que ainda não dá para usar fica mais baixa; sobe quando as almas chegam
		subida[i] = lerpf(subida[i], 0.0 if pode else 1.0, 0.18)
		r.position.y += 26.0 * subida[i]
		if pode:
			A.brilho(hud, r.get_center(), 92, Color(0.25, 0.95, 0.8, 0.30 + 0.08 * sin(t * 4.0 + i)))
		_vidro(r, 14, A.ALMA if pode else LINHA, 1.0, Color(0.05, 0.16, 0.17, 0.88) if pode else Color(0.055, 0.05, 0.085, 0.80))
		# O retrato passa um pouco da borda de cima
		_icone(d.tipo, Vector2(r.get_center().x, r.position.y + 25), 90, pode)
		_contornado(r.position + Vector2(8, 20), "x%d" % d.quantos, 17, PAPEL if pode else APAGADO)
		if subida[i] < 0.4:
			_meio_contornado(Vector2(r.get_center().x, r.position.y + 88), d.nome, 18, PAPEL if pode else APAGADO)
		var s := str(d.custo)
		var x := r.get_center().x - (24 + f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) / 2.0
		_arte("almas", Rect2(x, r.position.y + 49, 22, 22))
		_contornado(Vector2(x + 24, r.position.y + 68), s, 20, A.ALMA if pode else PAPEL.darkened(0.25))
		var cheio: float = minf(c.almas / float(d.custo), 1.0) if c.envio_espera <= 0.0 else 1.0 - c.envio_espera / D.ENVIO_ESPERA
		if not pode and duelo.onda > 0 and cheio > 0.0:
			hud.draw_rect(Rect2(r.position.x + 12, r.position.y + 2, (r.size.x - 24) * cheio, 3), A.ALMA)


func _contornado(p: Vector2, s: String, tam: int, cor: Color) -> void:
	hud.draw_string_outline(f_forte, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 7, Color(0.03, 0.015, 0.02, 0.9))
	_texto(p, s, tam, cor, f_forte)


var _icones := {}

func _icone(nome: String, meio: Vector2, lado: float, pode: bool) -> void:
	if not _icones.has(nome):
		_icones[nome] = load("res://arte/cena/icones/%s.png" % nome)
	hud.draw_texture_rect(_icones[nome], Rect2(meio - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false, Color.WHITE if pode else Color(0.72, 0.72, 0.78))


func _desenha_poderes(c: Campo) -> void:
	var h := c.heroi
	for par in [[R_GOLPE, "Golpe", h.golpe, D.GOLPE.espera], [R_MURALHA, "Muralha", h.muralha, D.MURALHA.espera]]:
		var p: Vector2 = par[0]
		var pronto: bool = par[2] <= 0.0 and h.volta <= 0.0
		var ativo: bool = mirando and par[1] == "Muralha"
		if pronto:
			A.brilho(hud, p, 78 + (10 * sin(t * 9.0) if ativo else 3 * sin(t * 3.0)), Color(1.0, 0.42, 0.10, 0.75 if ativo else 0.38))
		var m := Vector2(RAIO_PODER, RAIO_PODER)
		_vidro(Rect2(p - m, m * 2.0), int(RAIO_PODER), (A.FOGO_CLARO if ativo else A.FOGO) if pronto else LINHA, 1.0, Color(0.24, 0.09, 0.04, 0.88) if pronto else Color(0.055, 0.05, 0.085, 0.80))
		var k := 0.84 if par[1] == "Golpe" else 0.74
		_arte("golpe" if par[1] == "Golpe" else "muralha", Rect2(p - m * k, m * k * 2.0), Color.WHITE if pronto else Color(0.32, 0.32, 0.36))
		if par[2] > 0.0:
			hud.draw_arc(p, RAIO_PODER - 2, -PI / 2, -PI / 2 + TAU * (1.0 - par[2] / par[3]), 48, A.FOGO, 4, true)
			_titulo(p + Vector2(0, 11), str(ceili(par[2])), 32, PAPEL, f_forte)
		_meio_contornado(p + Vector2(0, RAIO_PODER + 17), par[1], 18, PAPEL if pronto else APAGADO)
	if h.volta > 0.0:
		_meio_contornado((R_GOLPE + R_MURALHA) / 2.0 - Vector2(0, RAIO_PODER + 10), "Guardião volta em %d" % ceili(h.volta), 19, VERMELHO)


# ---------- construir e melhorar ----------

func _r_menu(quantos: int) -> Rect2:
	var p := _p_lugar(menu_lugar)
	var w := quantos * 158.0 + 8.0
	var y := p.y - 300.0 if p.y > 370.0 else p.y + 44.0
	return Rect2(clampf(p.x - w / 2.0, esquerda + 10, 1270 + lado - w), maxf(y, 66.0 + topo), w, 172)


func _r_opcao(i: int, quantos: int) -> Rect2:
	var r := _r_menu(quantos)
	return Rect2(r.position + Vector2(8 + i * 158, 8), Vector2(150, 156))


func _desenha_menu_torre(c: Campo) -> void:
	var tr = c.torres[menu_lugar]
	if tr == null:
		_vidro(_r_menu(4), 18, LINHA, 1.0, Color(0.055, 0.05, 0.085, 0.86))
		for i in 4:
			var tipo: String = D.ORDEM_TORRES[i]
			var d: Dictionary = D.TORRES[tipo]
			var r := _r_opcao(i, 4)
			var pode: bool = c.ouro >= d.custo[0]
			_vidro(r, 12, Color(A.FOGO_CLARO, 0.55) if pode else LINHA, 1.0, Color(0.20, 0.15, 0.10, 0.9) if pode else Color(0.03, 0.03, 0.05, 0.6))
			_icone(tipo, r.position + Vector2(75, 44), 84, pode)
			var x := r.position.x - 425
			_meio(Vector2(x + 500, r.position.y + 104), d.nome, 24, PAPEL if pode else APAGADO, f_forte)
			_meio(Vector2(x + 500, r.position.y + 124), d.dica, 20, APAGADO)
			_arte("ouro", Rect2(r.position + Vector2(39, 127), Vector2(26, 26)))
			_texto(r.position + Vector2(66, 148), str(d.custo[0]), 24, PAPEL if pode else VERMELHO, f_forte)
		return
	var d: Dictionary = D.TORRES[tr.tipo]
	_vidro(_r_menu(2), 18, LINHA, 1.0, Color(0.055, 0.05, 0.085, 0.86))
	var r1 := _r_opcao(0, 2)
	var m1 := r1.get_center().x
	if tr.nivel < 2:
		var custo: int = d.custo[tr.nivel + 1]
		var pode: bool = c.ouro >= custo
		_vidro(r1, 12, Color(A.FOGO_CLARO, 0.55) if pode else LINHA, 1.0, Color(0.20, 0.15, 0.10, 0.9) if pode else Color(0.03, 0.03, 0.05, 0.6))
		_meio(Vector2(m1, r1.position.y + 34), "Melhorar", 28, PAPEL if pode else APAGADO, f_forte)
		_meio(Vector2(m1, r1.position.y + 63), "nível %d" % (tr.nivel + 2), 22, APAGADO)
		_meio(Vector2(m1, r1.position.y + 92), "dano %d > %d" % [d.dano[tr.nivel], d.dano[tr.nivel + 1]], 22, A.FOGO_CLARO)
		_arte("ouro", Rect2(r1.position + Vector2(33, 111), Vector2(34, 34)))
		_texto(r1.position + Vector2(68, 138), str(custo), 30, PAPEL if pode else VERMELHO, f_forte)
	else:
		_vidro(r1, 12)
		_meio(Vector2(m1, r1.position.y + 72), "Nível", 28, APAGADO, f_forte)
		_meio(Vector2(m1, r1.position.y + 102), "máximo", 28, APAGADO, f_forte)
	var r2 := _r_opcao(1, 2)
	_vidro(r2, 12)
	_meio(Vector2(r2.get_center().x, r2.position.y + 34), "Vender", 28, PAPEL, f_forte)
	_arte("ouro", Rect2(r2.position + Vector2(27, 111), Vector2(34, 34)))
	_texto(r2.position + Vector2(62, 138), "+%d" % int(tr.gasto * D.VENDA), 30, PAPEL, f_forte)


# ---------- menu, pausa e fim ----------

## Onde começa a coluna do menu, à esquerda; o rival da pintura fica à direita.
func coluna() -> float:
	return esquerda + 64.0 if position.x > 0.0 else 72.0


var R_ANTES: Rect2:
	get: return Rect2(coluna() - 8, 480, 60, 60)
var R_DEPOIS: Rect2:
	get: return Rect2(coluna() + 312, 480, 60, 60)
var R_LUTAR: Rect2:
	get: return Rect2(coluna(), 574, 364, 100)
var R_FORJA: Rect2:
	get: return Rect2(coluna() + 388, 574, 100, 100)
var R_SOM: Rect2:
	get: return Rect2(coluna() + 504, 574, 100, 100)


func _r_forja(i: int) -> Rect2:
	if i == 7:
		return Rect2(esquerda + 16, topo + 16, 150, 54)
	# Quatro em cima, três embaixo no meio
	return Rect2(110 + i * 270 if i < 4 else 245 + (i - 4) * 270, 126 if i < 4 else 424, 250, 262)


func _r_final(i: int) -> Rect2:
	if estado == "pausa":
		return Rect2(263 + i * 256, 428, 242, 76)
	return Rect2(_lado_fim() + [0, 296, 442][i], 572, [280, 130, 130][i], 84)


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
## "leitura" escurece o lado onde ficam os textos: -1 esquerda, 1 direita, 0 nenhum.
func _desenha_pintura(escuro: float, leitura := 0) -> void:
	var tela := get_viewport_rect().size
	for par in [[pintura_antes, 1.0], [pintura, pintura_t]]:
		if par[1] <= 0.0 or (par[0] == pintura_antes and pintura_t >= 1.0 and pintura != pintura_antes):
			continue
		var tx: Texture2D = _peca("tela_%s.jpg" % par[0])
		var e := maxf(tela.x / tx.get_width(), tela.y / tx.get_height()) * (1.05 + 0.03 * sin(t * 0.12))
		var tam := tx.get_size() * e
		hud.draw_texture_rect(tx, Rect2(-position + (tela - tam) * Vector2(0.5 - leitura * 0.4, 0.35), tam), false, Color(1, 1, 1, par[1]))
	hud.draw_rect(Rect2(-position, tela), Color(0.02, 0.015, 0.02, escuro))
	var ini := -position
	var fim := tela - position
	var cor := Color(0.025, 0.018, 0.03)
	if leitura != 0:
		var x0 := ini.x if leitura < 0 else fim.x
		var x1 := x0 - leitura * tela.x * 0.30
		var x2 := x0 - leitura * tela.x * 0.68
		for par in [[x0, x1, 0.80, 0.66], [x1, x2, 0.66, 0.0]]:
			hud.draw_polygon(PackedVector2Array([Vector2(par[0], ini.y), Vector2(par[1], ini.y), Vector2(par[1], fim.y), Vector2(par[0], fim.y)]),
				PackedColorArray([Color(cor, par[2]), Color(cor, par[3]), Color(cor, par[3]), Color(cor, par[2])]))
	hud.draw_polygon(PackedVector2Array([Vector2(ini.x, fim.y - 200), Vector2(fim.x, fim.y - 200), fim, Vector2(ini.x, fim.y)]),
		PackedColorArray([Color(cor, 0), Color(cor, 0), Color(cor, 0.7), Color(cor, 0.7)]))


## Brasas subindo na frente de tudo.
func _desenha_brasas() -> void:
	var tela := get_viewport_rect().size
	for i in 34:
		var sorte := fmod(i * 0.618034, 1.0)
		var vida := fmod(t * (0.07 + 0.06 * sorte) + sorte * 7.3, 1.0)
		var p := Vector2(fmod(i * 0.381966 + 0.05 * sin(t * 0.7 + i), 1.0) * tela.x + 40.0 * sin(vida * 5.0 + i), tela.y * (1.05 - vida * 1.1)) - position
		var a := sin(vida * PI) * (0.55 + 0.45 * sin(t * 6.0 + i * 2.0))
		A.brilho(hud, p, 5.0 + 9.0 * sorte, Color(1.0, 0.42, 0.10, 0.75 * a))
		hud.draw_circle(p, 1.2 + 1.3 * sorte, Color(1.0, 0.82, 0.5, a))


static func _romano(n: int) -> String:
	var s := ""
	for par in [[100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= par[0]:
			s += par[1]
			n -= par[0]
	return s


## Peças e pinturas do menu ficam na memória depois de abertas: o desenho não segura a imagem sozinho.
var _pecas := {}

func _peca(nome: String) -> Texture2D:
	if not _pecas.has(nome):
		_pecas[nome] = load("res://arte/menu/" + nome)
	return _pecas[nome]


func _arte(nome: String, r: Rect2, cor := Color.WHITE) -> void:
	hud.draw_texture_rect(_peca(nome + ".png"), r, false, cor)


## Texto com contorno escuro, para ler em cima da pintura.
func _titulo(p: Vector2, s: String, tam: int, cor: Color, fonte: Font) -> void:
	hud.draw_string_outline(fonte, p - Vector2(500, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 1000, tam, 12, Color(0.03, 0.015, 0.02, 0.9))
	_meio(p, s, tam, cor, fonte)


## Trilha dos duelos: um ponto para cada um, com o de agora aceso, e setas dos lados.
func _desenha_trilha() -> void:
	for par in [[R_ANTES, -1.0, numero > 1], [R_DEPOIS, 1.0, numero < progresso.liberado]]:
		var m: Vector2 = par[0].get_center()
		var cor := PAPEL if par[2] else Color(PAPEL, 0.22)
		hud.draw_polyline(PackedVector2Array([m + Vector2(-6 * par[1], -13), m + Vector2(7 * par[1], 0), m + Vector2(-6 * par[1], 13)]), cor, 5, true)
	var meio := Vector2(coluna() + 182, 510)
	# Sete de cada vez, com o de agora no meio quando dá
	var primeiro := maxi(numero - 3, 1)
	for i in 7:
		var n := primeiro + i
		var p := meio + Vector2((i - 3) * 38.0, 0)
		if n == numero:
			A.brilho(hud, p, 34, Color(1, 0.45, 0.12, 0.8))
			hud.draw_circle(p, 9, A.FOGO_CLARO, true, -1, true)
		elif n < progresso.liberado:
			A.chama(hud, p + Vector2(0, 9), 13, t + n)
		else:
			hud.draw_circle(p, 6, Color(PAPEL, 0.75 if n == progresso.liberado else 0.25), true, -1, true)


func _desenha_menu() -> void:
	_desenha_pintura(0.0, -1)
	_desenha_brasas()
	var x := coluna()
	var r := D.rival_do_duelo(numero)
	_esquerda(Vector2(x, 322), "Duelo %s" % _romano(numero), 27, A.FOGO, f_forte)
	var tam := 84
	while tam > 48 and f_titulo.get_string_size(r.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 560.0:
		tam -= 2
	_esquerda(Vector2(x - 2, 400), r.nome, tam, PAPEL, f_titulo)
	_esquerda(Vector2(x, 446), D.MAPAS[r.mapa].nome, 28, PAPEL.darkened(0.16), f_forte)
	_desenha_trilha()
	_aceso(R_LUTAR, "Lutar", 58, f_titulo)
	_quadrado(R_FORJA, "bigorna", "Forja", true)
	if D.FORJA.any(func(f): return progresso.pode_forjar(f.id)):
		var p := Vector2(R_FORJA.end.x - 8, R_FORJA.position.y + 6)
		A.brilho(hud, p, 26, Color(1, 0.5, 0.15, 0.9))
		hud.draw_circle(p, 9, A.FOGO, true, -1, true)
	_quadrado(R_SOM, "corneta", "Som" if progresso.som else "Mudo", progresso.som)
	_bolso()


## Texto que começa em "p", com sombra macia em vez de contorno.
func _esquerda(p: Vector2, s: String, tam: int, cor: Color, fonte: Font) -> void:
	hud.draw_string(fonte, p + Vector2(0, 3), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.7))
	hud.draw_string(fonte, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


## O botão do próximo passo, em brasa: as pontas guardam a proporção, só o meio estica.
func _aceso(r: Rect2, s: String, tam: int, fonte: Font) -> void:
	var pulsa := 0.5 + 0.5 * sin(t * 3.0)
	A.brilho(hud, r.get_center() + Vector2(0, 8), r.size.x * 0.66, Color(1, 0.38, 0.08, 0.30 + 0.16 * pulsa))
	var img := _peca("lutar.png")
	var q := r.grow(r.size.y * 0.05)
	var cor := Color.WHITE.lerp(Color(1.12, 1.08, 1.02), pulsa)
	var corte := img.get_height() * 0.4
	var ponta := q.size.y * 0.4
	for par in [[0.0, ponta, 0.0, corte], [ponta, q.size.x - ponta * 2.0, corte, img.get_width() - corte * 2.0], [q.size.x - ponta, ponta, img.get_width() - corte, corte]]:
		hud.draw_texture_rect_region(img, Rect2(q.position + Vector2(par[0], 0), Vector2(par[1], q.size.y)), Rect2(par[2], 0, par[3], img.get_height()), cor)
	var p := r.get_center() + Vector2(0, tam * 0.31)
	_meio(p + Vector2(0, 3), s, tam, Color(0.30, 0.05, 0.0, 0.9), fonte)
	_meio(p, s, tam, Color("fff3d8"), fonte)


## Botão quadrado com desenho e nome dentro.
func _quadrado(r: Rect2, desenho: String, nome: String, ligado: bool) -> void:
	_vidro(r, 20, Color(1, 1, 1, 0.20), 1.0, Color(0.055, 0.05, 0.085, 0.72))
	var p := r.get_center() - Vector2(0, 12)
	_arte(desenho, Rect2(p - Vector2(32, 32), Vector2(64, 64)), Color.WHITE if ligado else Color(0.42, 0.42, 0.46))
	if not ligado:
		hud.draw_line(p + Vector2(-24, 24), p + Vector2(24, -24), Color(0.03, 0.01, 0.01), 10, true)
		hud.draw_line(p + Vector2(-24, 24), p + Vector2(24, -24), VERMELHO, 5, true)
	_meio(Vector2(p.x, r.end.y - 11), nome, 21, PAPEL, f_forte)


## Suas cinzas, no canto de cima.
func _bolso() -> void:
	var larg := 84.0 + 15.0 * str(progresso.cinzas).length()
	var r := Rect2(1264 + lado - larg, topo + 16, larg, 54)
	_vidro(r, 27)
	_cinzas(r.get_center() + Vector2(0, 10), progresso.cinzas, 29)


func _cinzas(p: Vector2, n: int, tam := 28, antes := "") -> void:
	var s := antes + str(n)
	var w := f_forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var l := tam * 1.5
	var x := p.x - (w + l + 6) / 2.0
	_arte("cinzas", Rect2(x, p.y - tam * 0.36 - l / 2.0, l, l))
	hud.draw_string_outline(f_forte, Vector2(x + l + 6, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0.03, 0.015, 0.02, 0.8))
	_texto(Vector2(x + l + 6, p.y), s, tam, PAPEL, f_forte)


func _desenha_forja() -> void:
	_desenha_pintura(0.42)
	_desenha_brasas()
	_titulo(Vector2(640, 74), "Forja", 72, A.FOGO_CLARO, f_titulo)
	var volta := _r_forja(7)
	_vidro(volta, 27)
	var seta := volta.position + Vector2(26, 27)
	hud.draw_polyline(PackedVector2Array([seta + Vector2(9, -10), seta, seta + Vector2(9, 10)]), PAPEL, 4, true)
	_texto(volta.position + Vector2(50, 35), "Voltar", 25, PAPEL, f_forte)
	_bolso()
	for i in D.FORJA.size():
		var f: Dictionary = D.FORJA[i]
		var r := _r_forja(i)
		var n := progresso.nivel(f.id)
		var pode := progresso.pode_forjar(f.id)
		var cheia := n >= D.FORJA_MAX
		var m := r.get_center().x
		if pode:
			A.brilho(hud, r.get_center(), 200, Color(1, 0.42, 0.1, 0.34))
		_vidro(r, 18, A.FOGO if pode else (Color(A.FOGO_CLARO, 0.6) if cheia else LINHA), 1.0, Color(0.17, 0.085, 0.055, 0.90) if pode else Color(0.055, 0.05, 0.085, 0.82))
		# O desenho passa um pouco da borda de cima, como nas cartas da partida
		var p := Vector2(m, r.position.y + 58)
		A.brilho(hud, p + Vector2(0, 8), 84, Color(1, 0.55, 0.2, 0.26 if pode else 0.12))
		if f.id == "cofre":
			_arte("ouro", Rect2(p - Vector2(56, 60), Vector2(112, 112)))
		else:
			_icone(f.id, p, 148, true)
		_meio_contornado(Vector2(m, r.position.y + 150), f.nome, 28, PAPEL)
		_meio(Vector2(m, r.position.y + 176), f.dica, 22, PAPEL.darkened(0.18))
		for k in D.FORJA_MAX:
			hud.draw_rect(Rect2(r.position + Vector2(25 + k * 20.2, 189), Vector2(17, 7)), A.FOGO if k < n else Color(1, 1, 1, 0.14))
		if cheia:
			_meio(Vector2(m, r.position.y + 238), "No máximo", 25, A.FOGO_CLARO, f_forte)
		else:
			var preco := Rect2(m - 66, r.position.y + 206, 132, 46)
			_vidro(preco, 23, Color(A.FOGO_CLARO, 0.7) if pode else LINHA, 1.0, Color(0.55, 0.20, 0.06, 0.95) if pode else Color(0.03, 0.03, 0.05, 0.6))
			_cinzas(preco.get_center() + Vector2(0, 9), D.forja_custo(n), 27)


## Anel que se abre onde o dedo tocou.
func _desenha_toque() -> void:
	if toque_t > 0.0:
		hud.draw_arc(toque_p, 14.0 + 26.0 * (1.0 - toque_t), 0, TAU, 28, Color(1.0, 0.85, 0.6, 0.7 * toque_t), 3)


func _botao(r: Rect2, s: String, principal := false) -> void:
	if principal:
		_aceso(r, s, 29, f_forte)
		return
	_vidro(r, 14, Color(1, 1, 1, 0.22), 1.0, Color(0.055, 0.05, 0.085, 0.82))
	_meio(r.get_center() + Vector2(0, 10), s, 27, PAPEL, f_forte)


func _desenha_pausa() -> void:
	_veu(0.5)
	_vidro(Rect2(230, 214, 820, 326), 24, Color(1, 1, 1, 0.2), 1.0, Color(0.055, 0.05, 0.085, 0.90))
	_meio(Vector2(640, 350), "Pausa", 104, A.FOGO_CLARO, f_titulo)
	_botao(_r_final(0), "Continuar", true)
	_botao(_r_final(1), "Som: sim" if progresso.som else "Som: não")
	_botao(_r_final(2), "Desistir")


func _desenha_fim() -> void:
	var v := duelo.vencedor
	_desenha_pintura(0.0, 1 if v == 0 else -1)
	_desenha_brasas()
	var x := _lado_fim()
	_esquerda(Vector2(x, 150), "Duelo %s: %s" % [_romano(numero), rival.get("nome", "")], 27, A.FOGO, f_forte)
	_esquerda(Vector2(x - 4, 268), ["Vitória", "Derrota", "Empate"][v], 144, A.FOGO_CLARO if v == 0 else PAPEL, f_titulo)
	var a := duelo.campos[0]
	var b := duelo.campos[1]
	_vidro(Rect2(x, 306, 572, 98), 18, LINHA, 1.0, Color(0.055, 0.05, 0.085, 0.62))
	var i := 0
	for par in [["Sua chama", str(a.chama)], ["Do rival", str(b.chama)], ["Mortos", str(a.mortes)], ["Onda", str(duelo.onda)],
			["Tempo", "%d:%02d" % [int(duelo.tempo / 60.0), int(duelo.tempo) % 60]]]:
		var m := x + 60.0 + i * 113.0
		_meio(Vector2(m, 354), par[1], 37, PAPEL, f_forte)
		_meio(Vector2(m, 385), par[0], 20, PAPEL.darkened(0.2))
		i += 1
	_arte("cinzas", Rect2(x, 424, 66, 66))
	_esquerda(Vector2(x + 78, 470), "+%d" % ganho.get("cinzas", 0), 42, PAPEL, f_forte)
	if ganho.get("novo", false):
		_esquerda(Vector2(x, 534), "Novo rival: " + D.rival_do_duelo(numero + 1).nome, 29, A.FOGO_CLARO, f_forte)
	_botao(_r_final(0), "Próximo duelo" if v == 0 else "Tentar de novo", true)
	_botao(_r_final(1), "Forja")
	_botao(_r_final(2), "Menu")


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
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
		toca(ev.position - position)
	elif ev.is_action_pressed("ui_cancel"):
		_volta()


func _volta() -> void:
	if mirando or menu_lugar >= 0:
		mirando = false
		menu_lugar = -1
	elif estado == "jogo":
		estado = "pausa"
	elif estado == "pausa":
		estado = "jogo"
	elif estado == "forja":
		_escolhe(numero)
		estado = "menu"


## "p" já vem na medida do jogo (1280 x 720).
func toca(p: Vector2) -> void:
	if em_pe:
		return
	toque_p = p
	toque_t = 1.0
	match estado:
		"menu":
			if R_LUTAR.has_point(p):
				som.toca("onda", 0.0)
				comeca(numero)
			elif R_ANTES.has_point(p) and numero > 1:
				_escolhe(numero - 1)
				som.toca("toque")
			elif R_DEPOIS.has_point(p) and numero < progresso.liberado:
				_escolhe(numero + 1)
				som.toca("toque")
			elif R_FORJA.has_point(p):
				estado = "forja"
				_pinta("forja")
				som.toca("toque")
			elif R_SOM.has_point(p):
				_troca_som()
		"forja":
			if _r_forja(7).has_point(p):
				_escolhe(numero)
				estado = "menu"
				som.toca("toque")
			for i in D.FORJA.size():
				if _r_forja(i).has_point(p):
					som.toca("forja" if progresso.forjar(D.FORJA[i].id) else "nao")
		"pausa":
			if _r_final(0).has_point(p):
				estado = "jogo"
			elif _r_final(1).has_point(p):
				_troca_som()
			elif _r_final(2).has_point(p):
				_vai_menu("menu")
		"fim":
			if _r_final(0).has_point(p):
				comeca(numero + 1 if duelo.vencedor == 0 else numero)
			elif _r_final(1).has_point(p):
				_vai_menu("forja")
			elif _r_final(2).has_point(p):
				_vai_menu("menu")
		"jogo":
			_toca_jogo(p)


func _vai_menu(qual: String) -> void:
	estado = qual
	_escolhe(progresso.liberado)
	if qual == "forja":
		_pinta("forja")
	som.toca("toque")
	_prepara_demo()


func _troca_som() -> void:
	progresso.som = not progresso.som
	progresso.guarda()
	som.liga(progresso.som)
	som.toca("toque")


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
		_ve(1 - vendo, 20.0)
		som.toca("toque")
		return
	var no_poder := minf(p.distance_to(R_GOLPE), p.distance_to(R_MURALHA)) <= RAIO_PODER + 8
	var na_carta := range(D.ENVIOS.size()).any(func(i): return _r_envio(i).has_point(p))
	if vendo == 1 and not na_carta and p.y > 60 + topo:
		# Tocar no campo só volta; os poderes voltam e já valem
		_ve(0)
		if not no_poder:
			som.toca("toque")
			return
	if p.distance_to(R_GOLPE) <= RAIO_PODER + 8:
		mirando = false
		duelo.manda(0, {"o": "golpe"})
		return
	if p.distance_to(R_MURALHA) <= RAIO_PODER + 8:
		mirando = not mirando and c.heroi.muralha <= 0.0 and c.heroi.volta <= 0.0
		menu_lugar = -1
		return
	for i in D.ENVIOS.size():
		if _r_envio(i).has_point(p):
			if duelo.manda(0, {"o": "enviar", "qual": i}):
				_avisa("%s no campo do rival!" % D.ENVIOS[i].nome)
				_ve(1, 9.0)
				som.toca("onda", 0.2)
			elif duelo.onda == 0:
				_avisa("O ataque libera quando a onda 1 começar")
				som.toca("nao")
			elif c.envio_espera > 0.0:
				_avisa("Espere %d s para atacar de novo" % ceili(c.envio_espera))
				som.toca("nao")
			elif c.almas < D.ENVIOS[i].custo:
				_avisa("Faltam %d almas: mate mais monstros" % (D.ENVIOS[i].custo - c.almas))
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
	duelo.manda(0, {"o": "mover", "p": cena.chao_em(p + position)})


func _toca_menu_torre(p: Vector2, c: Campo) -> bool:
	if c.torres[menu_lugar] == null:
		for i in 4:
			if _r_opcao(i, 4).has_point(p):
				if duelo.manda(0, {"o": "construir", "lugar": menu_lugar, "tipo": D.ORDEM_TORRES[i]}):
					menu_lugar = -1
				else:
					_avisa("Falta ouro")
					som.toca("nao")
				return true
		return _r_menu(4).has_point(p)
	if _r_opcao(0, 2).has_point(p):
		if duelo.manda(0, {"o": "melhorar", "lugar": menu_lugar}):
			menu_lugar = -1
		elif c.torres[menu_lugar].nivel < 2:
			_avisa("Falta ouro")
			som.toca("nao")
		return true
	if _r_opcao(1, 2).has_point(p):
		duelo.manda(0, {"o": "vender", "lugar": menu_lugar})
		menu_lugar = -1
		return true
	return _r_menu(2).has_point(p)
