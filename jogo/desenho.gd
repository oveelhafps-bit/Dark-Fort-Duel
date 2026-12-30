extends RefCounted
## Desenhos provisórios, feitos por código. Quando a arte pintada chegar,
## é só trocar o corpo destas funções. "c" é sempre o nó que está desenhando.

const D = preload("res://regras/dados.gd")

const OSSO := Color("d9d2bd")
const FERRO := Color("6c7380")
const FERRO_ESCURO := Color("3a3f4a")
const MADEIRA := Color("6b4a30")
const PEDRA := Color("565b66")
const PEDRA_ESCURA := Color("383c46")
const FOGO := Color("ff9a3c")
const FOGO_CLARO := Color("ffd987")
const ALMA := Color("7fe6d0")
const SOMBRA := Color(0, 0, 0, 0.35)

static var _luz: GradientTexture2D


static func luz() -> GradientTexture2D:
	if _luz == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_luz = GradientTexture2D.new()
		_luz.gradient = g
		_luz.fill = GradientTexture2D.FILL_RADIAL
		_luz.fill_from = Vector2(0.5, 0.5)
		_luz.fill_to = Vector2(1.0, 0.5)
		_luz.width = 128
		_luz.height = 128
	return _luz


static var _placas := {}

## Placa de canto redondo com borda de 2 e sombra. É uma textura esticada pelo meio: um StyleBoxFlat manda a forma
## inteira de novo para a placa de vídeo a cada quadro, e com 40 deles o Safari do iPhone engasga.
static func placa(c: CanvasItem, r: Rect2, canto: int, cor: Color, borda: Color, sombra := Color(0, 0, 0, 0), larga := 0) -> void:
	canto = clampi(canto, 0, int(minf(r.size.x, r.size.y) / 2.0))
	if cor.a <= 0.0 or sombra.a <= 0.0:
		larga = 0
	var k := canto * 1000 + larga
	if not _placas.has(k):
		_placas[k] = _faz_placa(canto, larga)
	var tx: RID = _placas[k].get_rid()
	var item := c.get_canvas_item()
	# Dois pontos da textura para cada um do desenho: por isso tudo em dobro, em meia escala
	RenderingServer.canvas_item_add_set_transform(item, Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO))
	var lado := (canto * 2 + 6) * 2.0
	var m := Vector2.ONE * (canto + 1) * 2.0
	if larga > 0:
		var ms := m + Vector2.ONE * larga * 2.0
		var fora := Rect2(r.position + Vector2(0, larga * 0.35), r.size).grow(larga + 1)
		RenderingServer.canvas_item_add_nine_patch(item, Rect2(fora.position * 2.0, fora.size * 2.0), Rect2(lado * 2.0, 0, lado + larga * 4.0, lado + larga * 4.0), tx, ms, ms, RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, sombra)
	var g := r.grow(1)
	g = Rect2(g.position * 2.0, g.size * 2.0)
	for q in [[cor, 0.0], [borda, lado]]:
		if q[0].a > 0.0:
			RenderingServer.canvas_item_add_nine_patch(item, g, Rect2(q[1], 0, lado, lado), tx, m, m, RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, q[0])
	RenderingServer.canvas_item_add_set_transform(item, Transform2D.IDENTITY)


## Três desenhos lado a lado: o miolo, a borda e a sombra. Só um quarto é calculado; o resto é espelho.
static func _faz_placa(canto: int, larga: int) -> ImageTexture:
	var lado := (canto * 2 + 6) * 2
	var alto := lado + larga * 4
	var tudo := lado * 2 + alto
	var b := PackedByteArray()
	b.resize(tudo * alto * 2)
	for q in 3:
		var n := alto if q == 2 else lado
		var sai := 1.0 + (larga if q == 2 else 0)
		for j in n / 2:
			for i in n / 2:
				var p := Vector2(canto + sai - (i + 0.5) / 2.0, canto + sai - (j + 0.5) / 2.0)
				var d := (p.length() if p.x > 0.0 and p.y > 0.0 else maxf(p.x, p.y)) - canto
				var a := clampf(0.5 - (d + 2.0) * 2.0, 0.0, 1.0)
				if q == 1:
					a = clampf(0.5 - d * 2.0, 0.0, 1.0) - a
				elif q == 2:
					a = clampf(1.0 - d / maxf(larga, 0.5), 0.0, 1.0)
				var v := roundi(a * 255.0)
				for y in [j, n - 1 - j]:
					for x in [i, n - 1 - i]:
						b[((y * tudo) + lado * q + x) * 2 + 1] = v
	for i in range(0, b.size(), 2):
		b[i] = 255
	return ImageTexture.create_from_image(Image.create_from_data(tudo, alto, false, Image.FORMAT_LA8, b))


static func brilho(c: CanvasItem, p: Vector2, r: float, cor: Color) -> void:
	c.draw_texture_rect(luz(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, cor)


static func oval(c: CanvasItem, p: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(p + Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_colored_polygon(pts, cor)


static func poli(c: CanvasItem, p: Vector2, pts: Array, cor: Color) -> void:
	var v := PackedVector2Array()
	for q in pts:
		v.append(p + q)
	c.draw_colored_polygon(v, cor)


static func chama(c: CanvasItem, p: Vector2, s: float, t: float) -> void:
	var w := sin(t * 9.0 + p.x) * 0.12
	var h := 1.0 + sin(t * 13.0 + p.y) * 0.1
	for k in [[1.0, Color("d9481c")], [0.68, FOGO], [0.38, FOGO_CLARO]]:
		var e: float = k[0] * s
		poli(c, p, [Vector2(-0.5 * e, 0), Vector2(-0.42 * e, -0.55 * e), Vector2(w * e, -1.5 * e * h),
			Vector2(0.42 * e, -0.55 * e), Vector2(0.5 * e, 0), Vector2(0.25 * e, 0.22 * e), Vector2(-0.25 * e, 0.22 * e)], k[1])


# ---------- chão ----------

static func chao(c: CanvasItem) -> void:
	c.draw_rect(Rect2(-800, -200, 2900, 1200), Color("171a1f"))
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 150:
		var p := Vector2(r.randf_range(-500, 1500), r.randf_range(40, 740))
		oval(c, p, r.randf_range(40, 130), r.randf_range(20, 60), Color(0.15, 0.19, 0.16, 0.22) if i % 2 == 0 else Color(0.06, 0.07, 0.09, 0.25))
	for i in 520:
		var p := Vector2(r.randf_range(-400, 1400), r.randf_range(64, 730))
		var v := Color(0.24, 0.30, 0.22, 0.7).darkened(r.randf() * 0.4)
		for k in 3:
			c.draw_line(p + Vector2(k * 3 - 3, 0), p + Vector2(k * 5 - 5, -r.randf_range(5, 11)), v, 1.5)
	var pts := PackedVector2Array(D.MAPAS[0].caminho)
	pts[0].x = -800
	_estrada(c, pts, 62, Color("0e1013"))
	_estrada(c, pts, 54, Color("3a332c"))
	_estrada(c, pts, 44, Color("474036"))
	for i in 420:
		var s := r.randi_range(0, pts.size() - 2)
		var a := pts[s].lerp(pts[s + 1], r.randf())
		a += Vector2(r.randf_range(-20, 20), r.randf_range(-20, 20))
		oval(c, a, r.randf_range(3, 8), r.randf_range(2, 5), Color("5a5144").darkened(r.randf() * 0.45))
	# Túmulos e árvores secas longe da estrada
	var postos := 0
	while postos < 34:
		var p := Vector2(r.randf_range(-350, 1330), r.randf_range(110, 700))
		if not _livre(p):
			continue
		postos += 1
		if postos % 3 == 0:
			_arvore(c, p, r)
		else:
			_tumulo(c, p, r)


static func _estrada(c: CanvasItem, pts: PackedVector2Array, w: float, cor: Color) -> void:
	c.draw_polyline(pts, cor, w)
	for p in pts:
		c.draw_circle(p, w / 2.0, cor)


static func _livre(p: Vector2) -> bool:
	if p.distance_to(D.MAPAS[0].forte) < 120:
		return false
	for l in D.MAPAS[0].lugares:
		if p.distance_to(l) < 75:
			return false
	for i in range(1, D.MAPAS[0].caminho.size()):
		if Geometry2D.get_closest_point_to_segment(p, D.MAPAS[0].caminho[i - 1], D.MAPAS[0].caminho[i]).distance_to(p) < 62:
			return false
	return true


static func _tumulo(c: CanvasItem, p: Vector2, r: RandomNumberGenerator) -> void:
	oval(c, p + Vector2(3, 2), 14, 5, SOMBRA)
	var cor := PEDRA.darkened(r.randf_range(0.1, 0.4))
	if r.randf() < 0.4:
		c.draw_line(p, p + Vector2(0, -26), cor, 5)
		c.draw_line(p + Vector2(-8, -18), p + Vector2(8, -18), cor, 5)
	else:
		c.draw_rect(Rect2(p + Vector2(-8, -14), Vector2(16, 14)), cor)
		c.draw_circle(p + Vector2(0, -14), 8, cor)


static func _arvore(c: CanvasItem, p: Vector2, r: RandomNumberGenerator) -> void:
	oval(c, p + Vector2(6, 2), 20, 6, SOMBRA)
	var cor := Color("2a2320")
	var topo := p + Vector2(r.randf_range(-6, 6), -48)
	c.draw_line(p, topo, cor, 6)
	for k in 5:
		var b := p.lerp(topo, 0.45 + k * 0.13)
		var lado := -1.0 if k % 2 == 0 else 1.0
		var g := b + Vector2(lado * r.randf_range(12, 24), -r.randf_range(10, 22))
		c.draw_line(b, g, cor, 3)
		c.draw_line(g, g + Vector2(lado * 5, -9), cor, 1.5)


static func lugar(c: CanvasItem, p: Vector2, marcado: bool, t: float) -> void:
	oval(c, p + Vector2(0, 5), 33, 20, Color("0f1114"))
	oval(c, p, 31, 18, PEDRA_ESCURA)
	oval(c, p + Vector2(0, -2), 25, 13, Color("2a2d35"))
	var a := 0.55 + 0.25 * sin(t * 3.0)
	var cor := FOGO if marcado else Color(0.85, 0.8, 0.68, a)
	c.draw_line(p + Vector2(-8, -2), p + Vector2(8, -2), cor, 3)
	c.draw_line(p + Vector2(0, -8), p + Vector2(0, 4), cor, 3)


static func forte(c: CanvasItem, vida: float, t: float) -> void:
	var p: Vector2 = D.MAPAS[0].forte
	oval(c, p + Vector2(0, 46), 74, 22, SOMBRA)
	for x in [-52, 52]:
		c.draw_rect(Rect2(p + Vector2(x - 17, -58), Vector2(34, 104)), PEDRA_ESCURA)
		c.draw_rect(Rect2(p + Vector2(x - 17, -58), Vector2(12, 104)), PEDRA)
		for k in 3:
			c.draw_rect(Rect2(p + Vector2(x - 19 + k * 14, -69), Vector2(10, 13)), PEDRA)
	c.draw_rect(Rect2(p + Vector2(-37, -26), Vector2(74, 72)), PEDRA.darkened(0.2))
	for k in 5:
		c.draw_rect(Rect2(p + Vector2(-37 + k * 16, -36), Vector2(10, 12)), PEDRA.darkened(0.1))
	c.draw_rect(Rect2(p + Vector2(-16, 6), Vector2(32, 40)), Color("120f0e"))
	c.draw_circle(p + Vector2(0, 6), 16, Color("120f0e"))
	# A chama que não pode apagar
	poli(c, p + Vector2(0, -36), [Vector2(-20, -8), Vector2(20, -8), Vector2(12, 6), Vector2(-12, 6)], FERRO_ESCURO)
	if vida > 0.0:
		brilho(c, p + Vector2(0, -58), 60 + 70 * vida, Color(1, 0.55, 0.2, 0.34))
		chama(c, p + Vector2(0, -46), 15 + 19 * vida, t)


# ---------- torres ----------

static func torre(c: CanvasItem, p: Vector2, tipo: String, nivel: int, t: float, apagada: bool, recuo := 0.0, s := 1.0) -> void:
	c.draw_set_transform(p, 0.0, Vector2(s, s))
	var o := Vector2.ZERO
	oval(c, Vector2(0, 5), 33, 19, SOMBRA)
	oval(c, o, 28, 15, PEDRA_ESCURA)
	match tipo:
		"arqueiros":
			poli(c, o, [Vector2(-19, 0), Vector2(-14, -48), Vector2(14, -48), Vector2(19, 0)], MADEIRA)
			poli(c, o, [Vector2(-19, 0), Vector2(-14, -48), Vector2(-5, -48), Vector2(-7, 2)], MADEIRA.lightened(0.15))
			c.draw_rect(Rect2(-21, -58, 42, 12), MADEIRA.darkened(0.25))
			poli(c, o, [Vector2(-25, -70), Vector2(0, -96), Vector2(25, -70)], Color("5a2a2a"))
			c.draw_line(Vector2(-17, -58), Vector2(-17, -70), MADEIRA, 3)
			c.draw_line(Vector2(17, -58), Vector2(17, -70), MADEIRA, 3)
			c.draw_circle(Vector2(0, -64), 5, OSSO.darkened(0.2))
			c.draw_arc(Vector2(8 - recuo * 4, -62), 8, -1.2, 1.2, 8, OSSO, 2)
		"braseiro":
			poli(c, o, [Vector2(-17, 0), Vector2(-9, -34), Vector2(9, -34), Vector2(17, 0)], PEDRA)
			poli(c, o, [Vector2(-17, 0), Vector2(-9, -34), Vector2(-2, -34), Vector2(-5, 2)], PEDRA.lightened(0.12))
			poli(c, o, [Vector2(-26, -50), Vector2(26, -50), Vector2(15, -32), Vector2(-15, -32)], FERRO_ESCURO)
			if not apagada:
				brilho(c, Vector2(0, -60), 60, Color(1, 0.5, 0.15, 0.4))
				chama(c, Vector2(0, -50), 24 + nivel * 4 + recuo * 12, t)
		"sino":
			for x in [-20, 20]:
				c.draw_line(Vector2(x, 0), Vector2(x * 0.7, -66), MADEIRA.darkened(0.2), 6)
			c.draw_line(Vector2(-24, -66), Vector2(24, -66), MADEIRA, 7)
			var g := sin(t * 10.0) * recuo * 7.0
			poli(c, Vector2(g, -62), [Vector2(-6, 0), Vector2(6, 0), Vector2(11, 26), Vector2(17, 36), Vector2(-17, 36), Vector2(-11, 26)], Color("8a7440"))
			poli(c, Vector2(g, -62), [Vector2(-6, 0), Vector2(-1, 0), Vector2(-5, 34), Vector2(-15, 34), Vector2(-10, 26)], Color("b89d5c"))
			c.draw_circle(Vector2(g * 1.6, -24), 4, FERRO_ESCURO)
			if not apagada:
				brilho(c, Vector2(0, -44), 44, Color(0.5, 0.35, 0.9, 0.28))
		"balista":
			poli(c, o, [Vector2(-22, 0), Vector2(-17, -30), Vector2(17, -30), Vector2(22, 0)], PEDRA)
			poli(c, o, [Vector2(-22, 0), Vector2(-17, -30), Vector2(-7, -30), Vector2(-9, 2)], PEDRA.lightened(0.12))
			c.draw_line(Vector2(0, -28), Vector2(0, -72 + recuo * 10), MADEIRA, 7)
			c.draw_line(Vector2(0, -58), Vector2(-28, -44 + recuo * 6), FERRO, 5)
			c.draw_line(Vector2(0, -58), Vector2(28, -44 + recuo * 6), FERRO, 5)
			c.draw_line(Vector2(-28, -44), Vector2(0, -34), OSSO, 1.5)
			c.draw_line(Vector2(28, -44), Vector2(0, -34), OSSO, 1.5)
			if recuo < 0.3:
				poli(c, Vector2(0, -84), [Vector2(-6, 10), Vector2(0, -4), Vector2(6, 10)], OSSO)
	for k in nivel:
		poli(c, Vector2(-7 + k * 14 if nivel == 2 else 0, 11), [Vector2(-5, 0), Vector2(0, -6), Vector2(5, 0), Vector2(0, 6)], FOGO_CLARO)
	if apagada:
		brilho(c, Vector2(0, -35), 50, Color(0.05, 0.02, 0.1, 0.9))
		c.draw_arc(Vector2(0, -40), 22, t * 4.0, t * 4.0 + 4.0, 16, Color("a070ff"), 3)
	c.draw_set_transform(Vector2.ZERO)


# ---------- bichos ----------

static func inimigo(c: CanvasItem, p: Vector2, e, t: float, lado: float) -> void:
	var f: float = t * 9.0 + e.id * 1.7
	var pulo := 0.0 if e.preso else absf(sin(f)) * 3.0
	oval(c, p + Vector2(0, 3), 12 if e.tipo != "rei" else 28, 5 if e.tipo != "rei" else 11, SOMBRA)
	c.draw_set_transform(p + Vector2(0, -pulo), 0.0, Vector2(lado, 1))
	var perna := sin(f) * 5.0
	match e.tipo:
		"esqueleto":
			var cor := OSSO if not e.erguido else Color("9fd6a8")
			c.draw_line(Vector2(-2, -12), Vector2(-3 + perna, 2), cor, 3)
			c.draw_line(Vector2(2, -12), Vector2(3 - perna, 2), cor, 3)
			c.draw_line(Vector2(0, -24), Vector2(0, -11), cor, 4)
			for k in 3:
				c.draw_line(Vector2(-6, -22 + k * 4), Vector2(6, -22 + k * 4), cor, 2)
			c.draw_circle(Vector2(0, -31), 7, cor)
			c.draw_circle(Vector2(3, -31), 2, Color("1a1512"))
			c.draw_circle(Vector2(-2, -31), 1.7, Color("1a1512"))
			c.draw_line(Vector2(7, -18), Vector2(17, -32), FERRO, 3)
		"cao":
			var pelo := Color("4a3b3b")
			poli(c, Vector2.ZERO, [Vector2(-17, -16), Vector2(8, -19), Vector2(12, -10), Vector2(-14, -8)], pelo)
			for x in [-13, -8, 6, 10]:
				c.draw_line(Vector2(x, -10), Vector2(x + perna * (1 if x % 2 == 0 else -1), 2), pelo.darkened(0.2), 3)
			poli(c, Vector2(12, -20), [Vector2(-5, -5), Vector2(5, -4), Vector2(15, 3), Vector2(4, 7), Vector2(-5, 6)], pelo.lightened(0.1))
			c.draw_line(Vector2(-17, -15), Vector2(-26, -22), pelo, 3)
			c.draw_circle(Vector2(16, -20), 2, Color("ff4a3a"))
		"cavaleiro":
			c.draw_line(Vector2(-4, -14), Vector2(-5 + perna, 2), FERRO_ESCURO, 6)
			c.draw_line(Vector2(4, -14), Vector2(5 - perna, 2), FERRO_ESCURO, 6)
			poli(c, Vector2.ZERO, [Vector2(-12, -33), Vector2(12, -33), Vector2(9, -11), Vector2(-9, -11)], FERRO)
			poli(c, Vector2.ZERO, [Vector2(-12, -33), Vector2(-3, -33), Vector2(-3, -11), Vector2(-9, -11)], FERRO.lightened(0.15))
			c.draw_circle(Vector2(0, -40), 9, FERRO)
			c.draw_line(Vector2(-2, -40), Vector2(8, -40), Color("ff5a3a"), 2.5)
			c.draw_line(Vector2(13, -22), Vector2(23, -48), OSSO.darkened(0.2), 4)
			poli(c, Vector2(-11, -24), [Vector2(-8, -9), Vector2(6, -9), Vector2(5, 5), Vector2(-1, 13), Vector2(-7, 5)], Color("4b1f22"))
		"corvo":
			var asa := sin(t * 14.0 + e.id) * 13.0
			var y := -34.0
			poli(c, Vector2(0, y), [Vector2(-3, 0), Vector2(-26, -asa - 4), Vector2(-14, 5)], Color("5d5480"))
			poli(c, Vector2(0, y), [Vector2(3, 0), Vector2(22, -asa - 6), Vector2(12, 5)], Color("7668a3"))
			brilho(c, Vector2(0, y), 34, Color(0.6, 0.5, 1, 0.28))
			oval(c, Vector2(0, y + 2), 12, 6, Color("40395c"))
			c.draw_circle(Vector2(11, y - 1), 5, Color("40395c"))
			poli(c, Vector2(15, y), [Vector2(0, -3), Vector2(8, 1), Vector2(0, 2)], Color("c9a14a"))
			c.draw_circle(Vector2(12, y - 2), 1.6, Color("ff5a3a"))
		"coveiro":
			poli(c, Vector2.ZERO, [Vector2(-7, -36), Vector2(7, -36), Vector2(14, 2), Vector2(-14, 2)], Color("2f3a33"))
			c.draw_circle(Vector2(0, -37), 9, Color("253029"))
			c.draw_circle(Vector2(3, -36), 5, Color("0c100e"))
			c.draw_circle(Vector2(4, -37), 1.8, ALMA)
			c.draw_line(Vector2(14, 2), Vector2(14, -46), MADEIRA, 3)
			poli(c, Vector2(14, -46), [Vector2(-6, 0), Vector2(6, 0), Vector2(5, -14), Vector2(-5, -14)], FERRO)
			brilho(c, Vector2(14, -52), 20, Color(0.4, 0.9, 0.7, 0.4))
		"rei":
			brilho(c, Vector2(0, -45), 95, Color(0.45, 0.2, 0.8, 0.45))
			poli(c, Vector2.ZERO, [Vector2(-22, -76), Vector2(22, -76), Vector2(34, 4), Vector2(12, -2), Vector2(0, 6), Vector2(-14, -2), Vector2(-34, 4)], Color("2a1b38"))
			poli(c, Vector2.ZERO, [Vector2(-15, -74), Vector2(15, -74), Vector2(10, -24), Vector2(-10, -24)], FERRO_ESCURO)
			c.draw_circle(Vector2(0, -88), 16, Color("0a0710"))
			c.draw_arc(Vector2(0, -88), 16, 0, TAU, 24, Color("8a63d6"), 2)
			poli(c, Vector2(0, -98), [Vector2(-17, 0), Vector2(-20, -20), Vector2(-9, -10), Vector2(0, -26), Vector2(9, -10), Vector2(20, -20), Vector2(17, 0)], Color("c9a14a"))
			c.draw_line(Vector2(30, -12), Vector2(44, -108), FERRO, 7)
			c.draw_line(Vector2(24, -38), Vector2(42, -34), Color("c9a14a"), 5)
	c.draw_set_transform(Vector2.ZERO)
	var topo: float = {"esqueleto": 46, "cao": 36, "cavaleiro": 58, "corvo": 56, "coveiro": 58, "rei": 134}[e.tipo]
	if e.queima_tempo > 0.0:
		chama(c, p + Vector2(-4, -8), 9, t + e.id)
	if e.lento_tempo > 0.0:
		c.draw_arc(p + Vector2(0, 2), 15, 0, TAU, 16, Color(0.65, 0.5, 1, 0.8), 2)
	if e.vida < e.vida_max:
		barra(c, p + Vector2(0, -topo), 60.0 if e.tipo == "rei" else 26.0, e.vida / e.vida_max, Color("d9503c") if not e.enviado else Color("b06cff"))
	elif e.enviado:
		poli(c, p + Vector2(0, -topo), [Vector2(-5, -5), Vector2(5, -5), Vector2(0, 3)], Color("b06cff"))


static func barra(c: CanvasItem, p: Vector2, w: float, parte: float, cor: Color) -> void:
	# Pontas redondas, fundo escuro e um fio de luz em cima
	var a := p - Vector2(w / 2.0, 0)
	var cheio := maxf(w * clampf(parte, 0, 1), 1.0)
	var fundo := Color(0.02, 0.01, 0.03, 0.85)
	placa(c, Rect2(a - Vector2(5, 4), Vector2(w + 10, 8)), 4, fundo, fundo)
	c.draw_line(a, a + Vector2(cheio, 0), cor.darkened(0.25), 5.0)
	c.draw_line(a - Vector2(0, 1), a + Vector2(cheio, -1), cor.lightened(0.18), 2.0)


static func heroi(c: CanvasItem, p: Vector2, andando: bool, golpe: float, lado: float, t: float, parte: float) -> void:
	oval(c, p + Vector2(0, 3), 15, 6, SOMBRA)
	c.draw_arc(p + Vector2(0, 2), 20, 0, TAU, 24, Color(1, 0.7, 0.3, 0.55), 2)
	brilho(c, p + Vector2(0, -24), 62, Color(1, 0.55, 0.2, 0.3))
	var pulo := absf(sin(t * 11.0)) * 3.0 if andando else 0.0
	c.draw_set_transform(p + Vector2(0, -pulo), 0.0, Vector2(lado, 1))
	var perna := sin(t * 11.0) * 6.0 if andando else 0.0
	poli(c, Vector2.ZERO, [Vector2(-6, -38), Vector2(3, -38), Vector2(-9, 0), Vector2(-22 - perna * 0.4, -3)], Color("8c2a1e"))
	c.draw_line(Vector2(-4, -15), Vector2(-5 + perna, 2), FERRO_ESCURO, 6)
	c.draw_line(Vector2(4, -15), Vector2(5 - perna, 2), FERRO_ESCURO, 6)
	poli(c, Vector2.ZERO, [Vector2(-11, -37), Vector2(11, -37), Vector2(8, -12), Vector2(-8, -12)], Color("9aa2ae"))
	poli(c, Vector2.ZERO, [Vector2(0, -37), Vector2(11, -37), Vector2(8, -12), Vector2(0, -12)], Color("c3c9d2"))
	c.draw_circle(Vector2(0, -45), 9, Color("aab1bc"))
	c.draw_line(Vector2(0, -45), Vector2(9, -45), Color("1a1512"), 3)
	poli(c, Vector2(-2, -53), [Vector2(-3, 2), Vector2(6, 0), Vector2(-14, -9)], FOGO)
	var ang := -1.0 + golpe * 2.2
	var mao := Vector2(11, -24)
	var ponta := mao + Vector2(cos(ang), sin(ang)) * 32.0
	c.draw_line(mao, ponta, FOGO, 7)
	c.draw_line(mao, ponta, FOGO_CLARO, 3)
	c.draw_set_transform(Vector2.ZERO)
	barra(c, p + Vector2(0, -68), 36, parte, Color("66d17a"))


# ---------- símbolos do painel ----------

static func moeda(c: CanvasItem, p: Vector2, s := 1.0) -> void:
	c.draw_circle(p, 11 * s, Color("8a6420"))
	c.draw_circle(p, 9 * s, Color("e3b44c"))
	c.draw_circle(p, 5 * s, Color("c4913a"))


static func alma(c: CanvasItem, p: Vector2, t: float, s := 1.0) -> void:
	brilho(c, p, 18 * s, Color(0.4, 0.9, 0.8, 0.5))
	var w := sin(t * 5.0) * 2.0
	poli(c, p, [Vector2(-7, 2) * s, Vector2(-5, -6) * s, Vector2(w, -13) * s, Vector2(5, -6) * s, Vector2(7, 2) * s, Vector2(3, 8) * s, Vector2(-3, 8) * s], ALMA)
	c.draw_circle(p + Vector2(-2.5, 0) * s, 1.6 * s, Color("0c2a26"))
	c.draw_circle(p + Vector2(2.5, 0) * s, 1.6 * s, Color("0c2a26"))
