extends Node2D
## A tela: menu, partida e fim. As regras ficam em res://regras; aqui só se desenha e se toca.

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Campo = preload("res://regras/campo.gd")
const A = preload("res://jogo/desenho.gd")

const PAPEL := Color("e9dfc8")
const APAGADO := Color("8f8a80")
const PAINEL := Color(0.075, 0.08, 0.105, 0.94)
const BORDA := Color("4d4439")
const VERMELHO := Color("e0563f")
const FERRO_ESCURO := Color("3a3f4a")

const MINI := Rect2(1018, 70, 250, 165)
const R_GOLPE := Vector2(1078, 632)
const R_MURALHA := Vector2(1206, 632)
const RAIO_PODER := 50.0
const R_PAUSA := Rect2(944, 8, 56, 48)
const R_VELOCIDADE := Rect2(880, 8, 56, 48)

var duelo: Duelo
var nivel := "normal"
var estado := "menu"  # menu, jogo, pausa, fim
var acumulado := 0.0
var velocidade := 1
var t := 0.0
var menu_lugar := -1
var mirando := false
var recuos := {}
var efeitos: Array[Dictionary] = []
var tremor := 0.0
var aviso := ""
var aviso_t := 0.0
var espada_t := 0.0
var heroi_lado := 1.0
var em_pe := false

var fundo: Sprite2D
var mundo: Node2D
var hud: Node2D
var f_titulo: Font
var f_texto: Font
var f_forte: Font


func _ready() -> void:
	f_titulo = _fonte("GrenzeGotisch")
	f_texto = _fonte("AlegreyaSans-Bold")
	f_forte = _fonte("AlegreyaSans-ExtraBold")
	fundo = _pinta_fundo()
	mundo = Node2D.new()
	hud = Node2D.new()
	for n in [fundo, mundo, hud]:
		add_child(n)
	mundo.draw.connect(_desenha_mundo)
	hud.draw.connect(_desenha_hud)
	get_viewport().size_changed.connect(_ajusta)
	_ajusta()
	_prepara_demo()


## O chão tem milhares de traços: é desenhado uma vez só e vira imagem.
func _pinta_fundo() -> Sprite2D:
	var nitidez := 1.4
	var v := SubViewport.new()
	v.size = Vector2i(Vector2(2900, 1200) * nitidez)
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Node2D.new()
	n.scale = Vector2(nitidez, nitidez)
	n.position = Vector2(800, 200) * nitidez
	n.draw.connect(func(): A.chao(n))
	v.add_child(n)
	add_child(v)
	var s := Sprite2D.new()
	s.texture = v.get_texture()
	s.centered = false
	s.position = Vector2(-800, -200)
	s.scale = Vector2.ONE / nitidez
	return s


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
	if em_pe and estado == "jogo":
		estado = "pausa"
	position = Vector2(maxf(v.x - 1280.0, 0) / 2.0, maxf(v.y - 720.0, 0) / 2.0).round()


## Atrás do menu, o computador joga sozinho.
func _prepara_demo() -> void:
	duelo = Duelo.new()
	duelo.poe_rival(0, "normal", randi())
	duelo.poe_rival(1, "normal", randi())
	_limpa()


func comeca(qual: String) -> void:
	nivel = qual
	duelo = Duelo.new()
	duelo.poe_rival(1, nivel, randi())
	estado = "jogo"
	_limpa()
	_avisa("Toque num + e construa sua primeira torre", 5.0)


func _limpa() -> void:
	acumulado = 0.0
	velocidade = 1
	menu_lugar = -1
	mirando = false
	recuos.clear()
	efeitos.clear()
	aviso = ""
	aviso_t = 0.0


func _avisa(texto: String, tempo := 2.2) -> void:
	aviso = texto
	aviso_t = tempo


func _notification(o_que: int) -> void:
	if (o_que == NOTIFICATION_APPLICATION_PAUSED or o_que == NOTIFICATION_APPLICATION_FOCUS_OUT) and estado == "jogo" \
			and (OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")):
		estado = "pausa"


func _process(dt: float) -> void:
	t += dt
	espada_t = maxf(espada_t - dt * 4.0, 0.0)
	aviso_t = maxf(aviso_t - dt, 0.0)
	tremor = maxf(tremor - dt * 14.0, 0.0)
	for k in recuos.keys():
		recuos[k] = maxf(recuos[k] - dt * 3.5, 0.0)
	for e in efeitos:
		e.t += dt
	efeitos = efeitos.filter(func(e): return e.t < e.dura)
	if estado == "jogo" or estado == "menu":
		acumulado += minf(dt, 0.1) * velocidade
		while acumulado >= D.PASSO:
			acumulado -= D.PASSO
			duelo.anda()
			_ouve(duelo.campos[0])
			duelo.campos[1].eventos.clear()
		if duelo.vencedor != -1:
			if estado == "menu":
				_prepara_demo()
			else:
				estado = "fim"
				menu_lugar = -1
				mirando = false
	mundo.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * tremor
	mundo.queue_redraw()
	hud.queue_redraw()


func _efeito(tipo: String, p: Vector2, dura: float, mais := {}) -> void:
	var e := {"tipo": tipo, "p": p, "t": 0.0, "dura": dura}
	e.merge(mais)
	efeitos.append(e)


func _ouve(c: Campo) -> void:
	for ev in c.eventos:
		match ev.e:
			"tiro":
				recuos[ev.lugar] = 1.0
				var altura: float = {"arqueiros": 62.0, "braseiro": 56.0, "sino": 0.0, "balista": 70.0}[ev.tipo]
				_efeito(ev.tipo, ev.p, 0.5 if ev.tipo != "arqueiros" else 0.16, {"de": ev.de + Vector2(0, -altura), "lugar": ev.lugar})
			"morreu":
				_efeito("morte", ev.p, 0.7, {"semente": randf() * 9.0})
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
				if estado == "jogo":
					_avisa("O Rei apagou suas torres!")
			"chegou":
				_efeito("chama_ferida", D.FORTE, 0.6)
				tremor = 5.0
			"heroi_caiu":
				if estado == "jogo":
					_avisa("O Guardião caiu! Volta em %d segundos" % int(D.HEROI.volta))
			"invasao":
				if estado == "jogo":
					_avisa("O rival mandou: " + D.ENVIOS[ev.qual].nome)
			"onda":
				if estado == "jogo":
					_avisa("Onda %d" % c.onda if c.onda < D.ONDAS.size() else "Última onda: o Rei Sem Rosto!", 2.5)
	c.eventos.clear()


# ---------- mundo ----------

func _desenha_mundo() -> void:
	var c := duelo.campos[0]
	var meio: float = clampf(acumulado / D.PASSO, 0.0, 1.0) if estado != "fim" else 1.0
	A.brilho(mundo, D.FORTE + Vector2(0, -20), 330, Color(1, 0.5, 0.2, 0.13 * (0.4 + 0.6 * c.chama / D.CHAMA)))
	for corpo in c.corpos:
		mundo.draw_line(corpo.p + Vector2(-9, 2), corpo.p + Vector2(8, -2), Color(0.85, 0.82, 0.74, 0.45), 3)
		mundo.draw_circle(corpo.p + Vector2(12, -2), 4, Color(0.85, 0.82, 0.74, 0.45))
	for m in c.muralhas:
		for k in 7:
			var a := TAU * k / 7.0
			A.chama(mundo, m.p + Vector2(cos(a) * 32, sin(a) * 18), 17.0 * minf(m.t, 1.0) + 3.0, t + k)
		A.brilho(mundo, m.p, 90, Color(1, 0.45, 0.1, 0.4))
	if menu_lugar >= 0:
		var tr = c.torres[menu_lugar]
		if tr != null:
			_circulo(D.LUGARES[menu_lugar], D.TORRES[tr.tipo].alcance[tr.nivel])
	# Quem está mais embaixo na tela é desenhado por último
	var lista: Array = [[D.FORTE.y + 45, "forte", null]]
	for i in D.LUGARES.size():
		lista.append([D.LUGARES[i].y, "lugar", i])
	for e in c.inimigos:
		lista.append([e.pos.y + (300 if e.ar else 0), "inimigo", e])
	if c.heroi.volta <= 0.0:
		lista.append([c.heroi.pos.y + 0.5, "heroi", null])
	lista.sort_custom(func(x, y): return x[0] < y[0])
	for it in lista:
		match it[1]:
			"forte":
				A.forte(mundo, float(c.chama) / D.CHAMA, t)
			"lugar":
				var tr = c.torres[it[2]]
				if tr == null:
					A.lugar(mundo, D.LUGARES[it[2]], menu_lugar == it[2], t)
				else:
					A.torre(mundo, D.LUGARES[it[2]], tr.tipo, tr.nivel, t, tr.apagada > 0.0, recuos.get(it[2], 0.0))
			"inimigo":
				var e = it[2]
				var lado := -1.0 if e.pos.x < e.antes.x - 0.01 else 1.0
				A.inimigo(mundo, e.antes.lerp(e.pos, meio), e, t, lado)
			"heroi":
				var h := c.heroi
				var anda := h.pos.distance_to(h.destino) > 1.0
				if anda:
					heroi_lado = 1.0 if h.destino.x >= h.pos.x else -1.0
					if estado != "menu":
						mundo.draw_arc(h.destino, 12, 0, TAU, 20, Color(1, 0.7, 0.3, 0.7), 2)
				A.heroi(mundo, h.antes.lerp(h.pos, meio), anda, espada_t, heroi_lado, t, h.vida / D.HEROI.vida)
	for ef in efeitos:
		_desenha_efeito(ef)


func _circulo(p: Vector2, r: float) -> void:
	mundo.draw_circle(p, r, Color(1, 0.75, 0.4, 0.07))
	mundo.draw_arc(p, r, 0, TAU, 64, Color(1, 0.75, 0.4, 0.55), 2)


func _desenha_efeito(ef: Dictionary) -> void:
	var k: float = ef.t / ef.dura
	var p: Vector2 = ef.p
	match ef.tipo:
		"arqueiros":
			var a: Vector2 = ef.de.lerp(p + Vector2(0, -18), k)
			mundo.draw_line(a, a + (p - ef.de).normalized() * 16.0, A.OSSO, 2.5)
		"balista":
			mundo.draw_line(ef.de, p + Vector2(0, -18), Color(1, 0.95, 0.8, (1 - k) * 0.8), 5.0 * (1 - k) + 1.0)
			A.brilho(mundo, p + Vector2(0, -18), 34, Color(1, 0.9, 0.7, 0.7 * (1 - k)))
		"braseiro":
			if k < 0.3:
				var b: Vector2 = ef.de.lerp(p, k / 0.3) + Vector2(0, -40.0 * sin(PI * k / 0.3))
				A.brilho(mundo, b, 26, Color(1, 0.6, 0.2, 0.9))
				mundo.draw_circle(b, 7, A.FOGO_CLARO)
			else:
				var q := (k - 0.3) / 0.7
				A.brilho(mundo, p, 62.0 + 12.0 * q, Color(1, 0.45, 0.1, 0.5 * (1 - q)))
				mundo.draw_arc(p, 62.0 * sqrt(q), 0, TAU, 32, Color(1, 0.7, 0.3, 0.7 * (1 - q)), 2.5)
		"sino":
			var tr = duelo.campos[0].torres[ef.lugar]
			var r: float = D.TORRES.sino.alcance[tr.nivel if tr != null else 0]
			mundo.draw_arc(ef.de, r * k, 0, TAU, 48, Color(0.7, 0.55, 1, (1 - k) * 0.8), 5)
		"morte":
			for i in 6:
				var a: float = ef.semente + TAU * i / 6.0
				mundo.draw_circle(p + Vector2(cos(a) * 26 * k, sin(a) * 14 * k - 14 - 20 * k), 5 * (1 - k), Color(0.7, 0.68, 0.62, 1 - k))
			A.brilho(mundo, p + Vector2(0, -20 - 40 * k), 18, Color(0.4, 0.95, 0.8, 0.8 * (1 - k)))
		"corte":
			mundo.draw_arc(p + Vector2(0, -16), 18, -2.0 + k * 2, k * 3.0, 12, Color(1, 0.85, 0.5, 1 - k), 4)
		"golpe":
			A.brilho(mundo, p, D.GOLPE.raio * 1.2, Color(1, 0.5, 0.15, 0.9 * (1 - k)))
			for i in 12:
				var a := TAU * i / 12.0
				A.chama(mundo, p + Vector2(cos(a), sin(a) * 0.7) * D.GOLPE.raio * sqrt(k), 22.0 * (1 - k) + 2.0, t + i)
		"poeira":
			for i in 8:
				var a := TAU * i / 8.0
				mundo.draw_circle(p + Vector2(cos(a) * 45 * k, sin(a) * 22 * k), 9 * (1 - k) + 1, Color(0.6, 0.55, 0.48, 0.6 * (1 - k)))
		"ergue":
			A.brilho(mundo, p + Vector2(0, -20), 50, Color(0.4, 1, 0.6, 0.8 * (1 - k)))
		"grito":
			mundo.draw_arc(p + Vector2(0, -40), D.REI_RAIO * k, 0, TAU, 56, Color(0.65, 0.35, 1, 1 - k), 9)
		"chama_ferida":
			A.brilho(mundo, p, 170, Color(1, 0.15, 0.1, 0.6 * (1 - k)))


# ---------- painel ----------

func _texto(p: Vector2, s: String, tam: int, cor := PAPEL, fonte: Font = null, largura := -1.0, lado := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	hud.draw_string(fonte if fonte else f_texto, p, s, lado, largura, tam, cor)


func _meio(p: Vector2, s: String, tam: int, cor := PAPEL, fonte: Font = null) -> void:
	_texto(p - Vector2(500, 0), s, tam, cor, fonte, 1000, HORIZONTAL_ALIGNMENT_CENTER)


func _caixa(r: Rect2, cor := PAINEL, borda := BORDA) -> void:
	hud.draw_rect(r, cor)
	hud.draw_rect(r, borda, false, 2)


func _desenha_hud() -> void:
	if em_pe:
		_desenha_girar()
		return
	if estado == "menu":
		_desenha_menu()
		return
	var c := duelo.campos[0]
	hud.draw_rect(Rect2(-800, -200, 2900, 264), PAINEL)
	hud.draw_line(Vector2(-800, 64), Vector2(2100, 64), BORDA, 2)
	hud.draw_rect(Rect2(1008, 66, 1100, 900), PAINEL)
	hud.draw_line(Vector2(1008, 64), Vector2(1008, 960), BORDA, 2)
	# Recursos
	A.chama(hud, Vector2(36, 44), 17, t)
	_texto(Vector2(58, 43), str(c.chama), 32, PAPEL if c.chama > 6 else VERMELHO, f_forte)
	A.moeda(hud, Vector2(142, 33))
	_texto(Vector2(162, 43), str(c.ouro), 32, PAPEL, f_forte)
	A.alma(hud, Vector2(262, 35), t)
	_texto(Vector2(282, 43), str(c.almas), 32, PAPEL, f_forte)
	# Onda
	var falta := duelo.falta_onda()
	_meio(Vector2(600, 32), "Onda %d de %d" % [duelo.onda, D.ONDAS.size()] if duelo.onda > 0 else "Prepare-se", 26, PAPEL, f_forte)
	if duelo.onda < D.ONDAS.size():
		var nomes := []
		for g in D.ONDAS[duelo.onda]:
			nomes.append("%s x%d" % [D.INIMIGOS[g[0]].nome, g[1]] if g[1] > 1 else D.INIMIGOS[g[0]].nome)
		_meio(Vector2(600, 54), "Em %d s: %s" % [ceili(falta), ", ".join(nomes)], 20, A.FOGO if falta < 5.0 else APAGADO)
	else:
		_meio(Vector2(600, 54), "Segure até o fim", 20, APAGADO)
	_caixa(R_VELOCIDADE)
	_meio(R_VELOCIDADE.get_center() + Vector2(0, 8), "%dx" % velocidade, 24, PAPEL if velocidade == 1 else A.FOGO, f_forte)
	_caixa(R_PAUSA)
	for x in [-9, 3]:
		hud.draw_rect(Rect2(R_PAUSA.get_center() + Vector2(x, -10), Vector2(6, 20)), PAPEL)
	_desenha_rival()
	_desenha_envios(c)
	_desenha_poderes(c)
	if mirando:
		_meio(Vector2(500, 110), "Toque na estrada para erguer a muralha", 26, A.FOGO_CLARO, f_forte)
	elif aviso_t > 0.0:
		var cor := PAPEL
		cor.a = minf(aviso_t * 2.0, 1.0)
		var larg := f_forte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 40
		hud.draw_rect(Rect2(500 - larg / 2, 78, larg, 42), Color(0.03, 0.03, 0.05, 0.75 * cor.a))
		_meio(Vector2(500, 108), aviso, 26, cor, f_forte)
	if menu_lugar >= 0:
		_desenha_menu_torre(c)
	if estado == "pausa":
		_desenha_pausa()
	elif estado == "fim":
		_desenha_fim()


func _desenha_rival() -> void:
	var c := duelo.campos[1]
	_texto(Vector2(1020, 42), D.RIVAIS[nivel].nome, 24, PAPEL, f_forte)
	A.chama(hud, Vector2(1212, 42), 15, t + 3.0)
	_texto(Vector2(1230, 43), str(c.chama), 28, PAPEL if c.chama > 6 else A.FOGO, f_forte)
	hud.draw_rect(MINI, Color("14171b"))
	var e := 0.25
	var o := MINI.position - Vector2(0, 60) * e
	var pts := PackedVector2Array()
	for p in D.CAMINHO:
		pts.append(o + Vector2(maxf(p.x, 0), p.y) * e)
	hud.draw_polyline(pts, Color("4a4238"), 11)
	A.chama(hud, o + D.FORTE * e, 13, t)
	for i in D.LUGARES.size():
		var tr = c.torres[i]
		if tr != null:
			var cor: Color = {"arqueiros": Color("c08a55"), "braseiro": A.FOGO, "sino": Color("a88bff"), "balista": Color("c3c9d2")}[tr.tipo]
			var m: Vector2 = o + D.LUGARES[i] * e
			hud.draw_rect(Rect2(m - Vector2(5, 5), Vector2(10, 10)), cor if tr.apagada <= 0.0 else FERRO_ESCURO)
			for k in tr.nivel:
				hud.draw_circle(m + Vector2(-3 + k * 6, 8), 2, A.FOGO_CLARO)
	for i in c.inimigos:
		if i.pos.x > 0:
			hud.draw_circle(o + i.pos * e, 6.0 if i.tipo == "rei" else 3.0, Color("b06cff") if i.enviado else VERMELHO)
	if c.heroi.volta <= 0.0:
		hud.draw_circle(o + c.heroi.pos * e, 4, Color("66d17a"))
	hud.draw_rect(MINI, BORDA, false, 2)


func _r_envio(i: int) -> Rect2:
	return Rect2(1018 + (i % 2) * 127, 278 + int(i / 2.0) * 118, 123, 112)


func _desenha_envios(c: Campo) -> void:
	_texto(Vector2(1020, 266), "Atacar o rival", 22, PAPEL, f_forte)
	for i in D.ENVIOS.size():
		var d: Dictionary = D.ENVIOS[i]
		var r := _r_envio(i)
		var pode: bool = c.almas >= d.custo and c.envio_espera <= 0.0 and duelo.onda > 0
		_caixa(r, Color("1d3130") if pode else PAINEL, A.ALMA if pode else BORDA)
		var m := r.get_center()
		_modelo(d.tipo, m + Vector2(-14, 14))
		_texto(m + Vector2(18, 0), "x%d" % d.quantos, 20, PAPEL if pode else APAGADO, f_forte)
		_texto(r.position + Vector2(6, 104), d.nome, 20, PAPEL if pode else APAGADO)
		A.alma(hud, r.position + Vector2(88, 98), t, 0.6)
		_texto(r.position + Vector2(97, 104), str(d.custo), 21, PAPEL if pode else APAGADO, f_forte)
		if c.envio_espera > 0.0:
			hud.draw_rect(Rect2(r.position, Vector2(r.size.x * c.envio_espera / D.ENVIO_ESPERA, 4)), A.ALMA)


var _modelos := {}

func _modelo(tipo: String, p: Vector2) -> void:
	if not _modelos.has(tipo):
		var e := Campo.Inimigo.new()
		e.tipo = tipo
		e.preso = true
		_modelos[tipo] = e
	A.inimigo(hud, p, _modelos[tipo], t if tipo == "corvo" else 0.0, 1.0)


func _desenha_poderes(c: Campo) -> void:
	var h := c.heroi
	for par in [[R_GOLPE, "Golpe", h.golpe, D.GOLPE.espera], [R_MURALHA, "Muralha", h.muralha, D.MURALHA.espera]]:
		var p: Vector2 = par[0]
		var pronto: bool = par[2] <= 0.0 and h.volta <= 0.0
		var ativo: bool = mirando and par[1] == "Muralha"
		hud.draw_circle(p, RAIO_PODER, Color("4a2413") if pronto else Color("1a1b21"))
		hud.draw_arc(p, RAIO_PODER, 0, TAU, 40, A.FOGO_CLARO if ativo else (A.FOGO if pronto else BORDA), 5 if ativo else 3)
		if par[1] == "Golpe":
			hud.draw_line(p + Vector2(-16, 20), p + Vector2(18, -22), A.FOGO if pronto else APAGADO, 8)
			hud.draw_line(p + Vector2(-17, 4), p + Vector2(0, 21), A.OSSO if pronto else APAGADO, 5)
		elif pronto:
			for x in [-20, 0, 20]:
				A.chama(hud, p + Vector2(x, 16), 17, t + x)
		else:
			for x in [-20, 0, 20]:
				A.poli(hud, p + Vector2(x, 16), [Vector2(-8, 0), Vector2(0, -26), Vector2(8, 0)], APAGADO)
		if par[2] > 0.0:
			hud.draw_arc(p, RAIO_PODER - 5, -PI / 2, -PI / 2 + TAU * (1.0 - par[2] / par[3]), 40, A.FOGO, 5)
			hud.draw_circle(p, 24, Color(0, 0, 0, 0.7))
			_meio(p + Vector2(0, 10), str(ceili(par[2])), 28, PAPEL, f_forte)
		_meio(p + Vector2(0, 74), par[1], 23, PAPEL if pronto else APAGADO)
	if h.volta > 0.0:
		_meio(Vector2(1142, 560), "Guardião volta em %d" % ceili(h.volta), 20, VERMELHO, f_forte)
	else:
		_meio(Vector2(1142, 560), "Guardião", 20, APAGADO, f_forte)


# ---------- construir e melhorar ----------

func _r_menu(quantos: int) -> Rect2:
	var p: Vector2 = D.LUGARES[menu_lugar]
	var w := quantos * 158.0 + 8.0
	var y := maxf(p.y - 285.0, 72.0) if p.y > 330.0 else p.y + 40.0
	return Rect2(clampf(p.x - w / 2.0, 8, 1000 - w), y, w, 172)


func _r_opcao(i: int, quantos: int) -> Rect2:
	var r := _r_menu(quantos)
	return Rect2(r.position + Vector2(8 + i * 158, 8), Vector2(150, 156))


func _desenha_menu_torre(c: Campo) -> void:
	var tr = c.torres[menu_lugar]
	if tr == null:
		_caixa(_r_menu(4), Color(0.05, 0.05, 0.07, 0.95), A.FOGO)
		for i in 4:
			var tipo: String = D.ORDEM_TORRES[i]
			var d: Dictionary = D.TORRES[tipo]
			var r := _r_opcao(i, 4)
			var pode: bool = c.ouro >= d.custo[0]
			_caixa(r, Color("2b2620") if pode else PAINEL)
			A.torre(hud, r.position + Vector2(75, 74), tipo, 0, t, false, 0.0, 0.7)
			var x := r.position.x - 425
			_meio(Vector2(x + 500, r.position.y + 104), d.nome, 24, PAPEL if pode else APAGADO, f_forte)
			_meio(Vector2(x + 500, r.position.y + 123), d.dica, 17, APAGADO)
			A.moeda(hud, r.position + Vector2(52, 140), 0.75)
			_texto(r.position + Vector2(66, 148), str(d.custo[0]), 24, PAPEL if pode else VERMELHO, f_forte)
		return
	var d: Dictionary = D.TORRES[tr.tipo]
	_caixa(_r_menu(2), Color(0.05, 0.05, 0.07, 0.95), A.FOGO)
	var r1 := _r_opcao(0, 2)
	var m1 := r1.get_center().x
	if tr.nivel < 2:
		var custo: int = d.custo[tr.nivel + 1]
		var pode: bool = c.ouro >= custo
		_caixa(r1, Color("2b2620") if pode else PAINEL)
		_meio(Vector2(m1, r1.position.y + 34), "Melhorar", 28, PAPEL if pode else APAGADO, f_forte)
		_meio(Vector2(m1, r1.position.y + 63), "nível %d" % (tr.nivel + 2), 22, APAGADO)
		_meio(Vector2(m1, r1.position.y + 92), "dano %d > %d" % [d.dano[tr.nivel], d.dano[tr.nivel + 1]], 22, A.FOGO_CLARO)
		A.moeda(hud, r1.position + Vector2(50, 128), 1.0)
		_texto(r1.position + Vector2(68, 138), str(custo), 30, PAPEL if pode else VERMELHO, f_forte)
	else:
		_caixa(r1)
		_meio(Vector2(m1, r1.position.y + 72), "Nível", 28, APAGADO, f_forte)
		_meio(Vector2(m1, r1.position.y + 102), "máximo", 28, APAGADO, f_forte)
	var r2 := _r_opcao(1, 2)
	_caixa(r2, Color("2b2620"))
	_meio(Vector2(r2.get_center().x, r2.position.y + 34), "Vender", 28, PAPEL, f_forte)
	A.moeda(hud, r2.position + Vector2(44, 128), 1.0)
	_texto(r2.position + Vector2(62, 138), "+%d" % int(tr.gasto * D.VENDA), 30, PAPEL, f_forte)


# ---------- menu, pausa e fim ----------

func _r_nivel(i: int) -> Rect2:
	return Rect2(270 + i * 255, 440, 230, 120)


func _r_fim(i: int) -> Rect2:
	return Rect2(400 + i * 250, 480, 230, 76)


func _veu(a: float) -> void:
	hud.draw_rect(Rect2(-800, -200, 2900, 1200), Color(0.03, 0.03, 0.05, a))


func _desenha_menu() -> void:
	_veu(0.66)
	A.brilho(hud, Vector2(640, 220), 380, Color(1, 0.45, 0.12, 0.3))
	A.chama(hud, Vector2(640, 172), 60, t)
	_meio(Vector2(640, 300), "Dark Fort Duel", 116, PAPEL, f_titulo)
	_meio(Vector2(640, 350), "Mantenha a sua chama acesa. Apague a do rival.", 26, PAPEL)
	_meio(Vector2(640, 418), "Escolha o rival", 24, APAGADO, f_forte)
	var dicas := {"facil": "Fácil", "normal": "Normal", "dificil": "Difícil"}
	var i := 0
	for k in dicas:
		var r := _r_nivel(i)
		_caixa(r, Color("2a1a14"), A.FOGO)
		_meio(r.get_center() + Vector2(0, -4), D.RIVAIS[k].nome, 30, PAPEL, f_forte)
		_meio(r.get_center() + Vector2(0, 30), dicas[k], 22, A.FOGO)
		i += 1
	_meio(Vector2(640, 640), "Toque no chão: o Guardião anda. Toque no +: constrói. Almas mandam monstros ao rival.", 25, APAGADO)


func _botao(r: Rect2, s: String) -> void:
	_caixa(r, Color("4a2413"), A.FOGO)
	_meio(r.get_center() + Vector2(0, 9), s, 28, PAPEL, f_forte)


func _desenha_pausa() -> void:
	_veu(0.7)
	_meio(Vector2(640, 330), "Pausa", 90, PAPEL, f_titulo)
	_botao(_r_fim(0), "Continuar")
	_botao(_r_fim(1), "Sair")


func _desenha_fim() -> void:
	_veu(0.74)
	var v := duelo.vencedor
	var titulo: String = ["Vitória", "Derrota", "Empate"][v]
	A.brilho(hud, Vector2(640, 220), 360, Color(1, 0.5, 0.15, 0.4) if v == 0 else Color(0.4, 0.25, 0.7, 0.35))
	_meio(Vector2(640, 260), titulo, 130, PAPEL, f_titulo)
	var a := duelo.campos[0]
	var b := duelo.campos[1]
	_meio(Vector2(640, 340), "Sua chama: %d        Chama do rival: %d" % [a.chama, b.chama], 30, PAPEL, f_forte)
	_meio(Vector2(640, 385), "Mortos: %d        Onda: %d        Tempo: %d:%02d" % [a.mortes, duelo.onda, int(duelo.tempo / 60.0), int(duelo.tempo) % 60], 24, APAGADO)
	_botao(_r_fim(0), "Jogar de novo")
	_botao(_r_fim(1), "Menu")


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


## "p" já vem na medida do jogo (1280 x 720).
func toca(p: Vector2) -> void:
	if em_pe:
		return
	match estado:
		"menu":
			for i in 3:
				if _r_nivel(i).has_point(p):
					comeca(["facil", "normal", "dificil"][i])
					return
		"pausa":
			if _r_fim(0).has_point(p):
				estado = "jogo"
			elif _r_fim(1).has_point(p):
				estado = "menu"
				_prepara_demo()
		"fim":
			if _r_fim(0).has_point(p):
				comeca(nivel)
			elif _r_fim(1).has_point(p):
				estado = "menu"
				_prepara_demo()
		"jogo":
			_toca_jogo(p)


func _toca_jogo(p: Vector2) -> void:
	var c := duelo.campos[0]
	if menu_lugar >= 0 and _toca_menu_torre(p, c):
		return
	if R_PAUSA.has_point(p):
		estado = "pausa"
		return
	if R_VELOCIDADE.has_point(p):
		velocidade = 3 - velocidade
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
				_avisa("%s a caminho do rival" % D.ENVIOS[i].nome)
			elif c.almas < D.ENVIOS[i].custo:
				_avisa("Faltam almas: mate mais monstros")
			return
	if p.x > 1008 or p.y < 64:
		return
	if mirando:
		duelo.manda(0, {"o": "muralha", "p": p})
		mirando = false
		return
	for i in D.LUGARES.size():
		var l: Vector2 = D.LUGARES[i]
		var alto := 80.0 if c.torres[i] != null else 26.0
		if Rect2(l.x - 36, l.y - alto, 72, alto + 26).has_point(p):
			menu_lugar = -1 if menu_lugar == i else i
			return
	if menu_lugar >= 0:
		menu_lugar = -1
		return
	duelo.manda(0, {"o": "mover", "p": p})


func _toca_menu_torre(p: Vector2, c: Campo) -> bool:
	if c.torres[menu_lugar] == null:
		for i in 4:
			if _r_opcao(i, 4).has_point(p):
				if duelo.manda(0, {"o": "construir", "lugar": menu_lugar, "tipo": D.ORDEM_TORRES[i]}):
					menu_lugar = -1
				else:
					_avisa("Falta ouro")
				return true
		return _r_menu(4).has_point(p)
	if _r_opcao(0, 2).has_point(p):
		if duelo.manda(0, {"o": "melhorar", "lugar": menu_lugar}):
			menu_lugar = -1
		elif c.torres[menu_lugar].nivel < 2:
			_avisa("Falta ouro")
		return true
	if _r_opcao(1, 2).has_point(p):
		duelo.manda(0, {"o": "vender", "lugar": menu_lugar})
		menu_lugar = -1
		return true
	return _r_menu(2).has_point(p)
