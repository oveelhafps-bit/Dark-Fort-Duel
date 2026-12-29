extends SceneTree
## Monta as plantas (pinheiros, árvores de outono, capim, junco, cogumelos) e as colunas de basalto.
## Os pinheiros vão galho por galho (escultura maciça perde a leveza das folhas) e grava com os
## mesmos dados por ponto das esculturas: cor + sombra, metal/luz, balanço e quina/ruído/sujeira.
## Rodar: godot --headless --path . -s res://testes/faz_plantas.gd

const PASTA := "res://arte/cena/bonecos/"
var v: PackedVector3Array
var n: PackedVector3Array
var c: PackedColorArray
var uv: PackedVector2Array
var cus: PackedByteArray


func _init() -> void:
	for tipo in 3:
		for leve in [false, true]:
			_pinheiro(tipo, leve)
			_bordo(tipo, leve)
			if tipo < 2:
				_espigao(tipo, leve)
	_miudos()
	quit()


func _ponto(p: Vector3, nor: Vector3, cor: Color, sombra: float, luz := 0.0) -> void:
	v.append(p)
	n.append(nor.normalized())
	c.append(Color(cor.r, cor.g, cor.b, sombra))
	uv.append(Vector2(0, luz))
	var r := clampi(int((0.5 + 0.22 * sin(p.x * 9.0 + p.y * 7.0 + p.z * 5.0)) * 255.0), 0, 255)
	cus.append_array([128, r, 100, 0])


## Triângulo com a frente para o lado das normais.
func _tri(a: Array, b: Array, d: Array) -> void:
	var g: Vector3 = (b[0] - a[0]).cross(d[0] - a[0])
	var lista := [a, b, d] if g.dot(a[1] + b[1] + d[1]) < 0.0 else [a, d, b]
	for q in lista:
		_ponto(q[0], q[1], q[2], q[3], q[4] if q.size() > 4 else 0.0)


## Galho: folha comprida dobrada em telhado, que sai do tronco e verga na ponta.
func _galho(raiz: Vector3, d: Vector3, comp: float, larg: float, queda: float, verde: Color, neve: float, passos: int) -> void:
	var lado := Vector3(-d.z, 0, d.x)
	var linha: Array = []
	for i in passos + 1:
		var f := float(i) / passos
		var meio := raiz + d * comp * f + Vector3.UP * (0.05 * sin(f * PI) - queda * f * f)
		var w: float = larg * [0.35, 1.0, 0.0][i] if passos == 2 else larg * [0.35, 1.0, 0.72, 0.0][i]
		var cor := verde.darkened(0.42).lerp(verde.lightened(0.10), f)
		var s := lerpf(0.45, 1.0, f)
		var sobe := (Vector3.UP + d * 0.6 * f)
		linha.append([[meio, sobe, cor, s],
			[meio - lado * w - Vector3.UP * w * 0.42, sobe - lado * 0.8, cor.darkened(0.12), s],
			[meio + lado * w - Vector3.UP * w * 0.42, sobe + lado * 0.8, cor.darkened(0.12), s]])
	for i in passos:
		var a: Array = linha[i]
		var b: Array = linha[i + 1]
		for k in [1, 2]:
			_tri(a[0], a[k], b[k] if i < passos - 1 else b[0])
			if i < passos - 1:
				_tri(a[0], b[k], b[0])
	if neve <= 0.0:
		return
	# Neve pousada: um losango claro por cima da dobra
	var gelo := Color("e9eefa")
	var ini := raiz + d * comp * 0.30 + Vector3.UP * (0.05 * sin(0.3 * PI) - queda * 0.09 + 0.022)
	var mei := raiz + d * comp * 0.62 + Vector3.UP * (0.05 * sin(0.62 * PI) - queda * 0.384 + 0.034)
	var fim := raiz + d * comp * lerpf(0.78, 0.97, neve) + Vector3.UP * (-queda * 0.85 + 0.02)
	var z := larg * 0.62 * neve
	for k in [-1.0, 1.0]:
		var borda := [mei + lado * k * z - Vector3.UP * z * 0.34, Vector3.UP + lado * k * 0.5, gelo.darkened(0.10), 1.0, 0.06]
		_tri([ini, Vector3.UP, gelo, 1.0, 0.06], borda, [mei, Vector3.UP, gelo, 1.0, 0.06])
		_tri([mei, Vector3.UP, gelo, 1.0, 0.06], borda, [fim, Vector3.UP, gelo, 1.0, 0.06])


func _pinheiro(tipo: int, leve: bool) -> void:
	_limpa()
	var r := RandomNumberGenerator.new()
	r.seed = 40 + tipo
	var alto: float = [2.55, 2.2, 2.85][tipo]
	var largo: float = [0.80, 0.92, 0.66][tipo]
	var andares: int = [10, 8, 11][tipo] - (2 if leve else 0)
	var tronco := Color("5a4030")
	for i in 6:
		var a0 := TAU * i / 6.0
		var a1 := TAU * (i + 1) / 6.0
		var p := func(a: float, y: float, raio: float) -> Array:
			var d := Vector3(cos(a), 0, sin(a))
			return [d * raio + Vector3(0, y, 0), d, tronco, 0.8]
		_tri(p.call(a0, 0.0, 0.13), p.call(a1, 0.0, 0.13), p.call(a1, 0.75, 0.07))
		_tri(p.call(a0, 0.0, 0.13), p.call(a1, 0.75, 0.07), p.call(a0, 0.75, 0.07))
	for k in andares:
		var f := float(k) / (andares - 1)
		var y := lerpf(0.55, alto - 0.30, f)
		var raio := lerpf(largo, 0.17, pow(f, 0.9)) * (1.0 if k % 2 == 0 else 0.88)
		var qtd := int(lerpf(23, 8, f)) - (6 if leve and f < 0.6 else 0)
		for i in qtd:
			var a := TAU * (i + r.randf_range(-0.22, 0.22)) / qtd + k * 0.73
			var verde := Color("2f9478").lerp(Color("43a06c"), r.randf()).darkened(r.randf() * 0.18)
			var comp := raio * r.randf_range(0.86, 1.12)
			_galho(Vector3(0, y + 0.10, 0), Vector3(cos(a), 0, sin(a)), comp, PI * raio / qtd * (1.25 if not leve else 1.45) * r.randf_range(0.85, 1.1),
				lerpf(0.30, 0.16, f) * r.randf_range(0.8, 1.25), verde, r.randf_range(0.55, 1.0) if r.randf() < 0.62 else 0.0, 2 if leve else 3)
	# Ponteira com um punhado de neve
	for i in 5:
		var d := Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0))
		var e := Vector3(cos(TAU * (i + 1) / 5.0), 0, sin(TAU * (i + 1) / 5.0))
		_tri([d * 0.06 + Vector3(0, alto - 0.25, 0), d, Color("3a9a72"), 0.9], [e * 0.06 + Vector3(0, alto - 0.25, 0), e, Color("3a9a72"), 0.9], [Vector3(0, alto, 0), d + e, Color("e9eefa"), 1.0, 0.06])
	_grava("pinheiro_%d%s" % [tipo, "_l" if leve else ""])


func _limpa() -> void:
	v = []
	n = []
	c = []
	uv = []
	cus = []


func _grava(nome: String) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	var uv2 := PackedVector2Array()
	uv2.resize(v.size())
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = cus
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	print(nome, " ", v.size() / 3, " triângulos")
	if ResourceSaver.save(m, PASTA + nome + ".res", ResourceSaver.FLAG_COMPRESS) != OK:
		print("ERRO ao gravar ", nome)


## Tubo que afina de "a" até "b" (tronco e galhos).
func _tubo(a: Vector3, b: Vector3, ra: float, rb: float, cor: Color, lados := 5) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := d.cross(x)
	for i in lados:
		var q: Array = []
		for k in 2:
			var ang := TAU * (i + k) / lados
			var u := x * cos(ang) + z * sin(ang)
			q.append([[a + u * ra, u, cor.darkened(0.15), 0.7], [b + u * rb, u, cor, 0.85]])
		_tri(q[0][0], q[1][0], q[1][1])
		_tri(q[0][0], q[1][1], q[0][1])


## Árvore de folha larga: cachos de folhas soltas em volta dos galhos, nas cores do outono.
func _bordo(tipo: int, leve: bool) -> void:
	_limpa()
	var r := RandomNumberGenerator.new()
	r.seed = 70 + tipo
	var casca := Color("4f3a2c")
	var alto: float = [1.05, 0.9, 1.25][tipo]
	var paleta: Array = [[Color("e0701c"), Color("f2a52e")], [Color("c93a1c"), Color("ea6a22")], [Color("e2a21f"), Color("f6cf4a")]][tipo]
	_tubo(Vector3.ZERO, Vector3(0.04, alto, 0), 0.13, 0.08, casca, 6)
	var cachos := [[Vector3(0, alto + 0.75, 0), 0.62]]
	var voltas: int = [5, 6, 5][tipo]
	for i in voltas:
		var a: float = TAU * i / voltas + r.randf_range(-0.2, 0.2)
		var m := Vector3(cos(a) * 0.55, alto + r.randf_range(0.15, 0.5), sin(a) * 0.55)
		cachos.append([m, r.randf_range(0.42, 0.56)])
		_tubo(Vector3(0.03, alto * 0.8, 0), m, 0.055, 0.02, casca, 4)
	var centro := Vector3(0, alto + 0.35, 0)
	for k in cachos:
		var qtd := int((70 if leve else 130) * k[1] / 0.5)
		for i in qtd:
			# Folhas espalhadas por igual na casca do cacho
			var y := 1.0 - 2.0 * (i + 0.5) / qtd
			var ang := i * 2.39996
			var d := Vector3(cos(ang) * sqrt(1.0 - y * y), y, sin(ang) * sqrt(1.0 - y * y))
			if d.y < -0.75:
				continue
			var onde: Vector3 = k[0] + d * k[1] * r.randf_range(0.82, 1.08) * Vector3(1, 0.82, 1)
			var fora := (onde - centro).length()
			if fora < 0.38:
				continue
			var nor := (d + (onde - centro).normalized() * 0.6 + Vector3.UP * 0.25).normalized()
			var lado := nor.cross(Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1))).normalized()
			var comp := nor.cross(lado) + nor * r.randf_range(-0.25, 0.45)
			var s := r.randf_range(0.10, 0.155) * (1.45 if leve else 1.0)
			var cor: Color = paleta[0].lerp(paleta[1], clampf(r.randf() * 0.7 + 0.3 * d.y, 0, 1)).darkened(r.randf() * 0.18)
			var sombra := clampf(0.55 + 0.45 * (onde.y - alto) / 1.1 + 0.15 * d.y, 0.35, 1.0)
			var pa := [onde - comp * s, nor, cor.darkened(0.15), sombra]
			var pb := [onde + lado * s * 0.72, nor + lado * 0.4, cor, sombra]
			var pc := [onde + comp * s * 1.15, nor, cor.lightened(0.08), sombra]
			var pd := [onde - lado * s * 0.72, nor - lado * 0.4, cor, sombra]
			_tri(pa, pb, pc)
			_tri(pa, pc, pd)
	_grava("bordo_%d%s" % [tipo, "_l" if leve else ""])


## Colunas de basalto quebradas, com brasa no pé.
func _espigao(tipo: int, leve: bool) -> void:
	_limpa()
	var r := RandomNumberGenerator.new()
	r.seed = 90 + tipo
	for i in [7, 5][tipo] - (2 if leve else 0):
		var a: float = i * 2.4
		var d: Vector3 = Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else r.randf_range(0.26, 0.46))
		var alto: float = [1.9, 1.35][tipo] * (1.0 if i == 0 else r.randf_range(0.3, 0.78))
		var raio := r.randf_range(0.17, 0.25)
		var torto := d * 0.45 + Vector3(r.randf_range(-0.1, 0.1), 0, r.randf_range(-0.1, 0.1))
		var corte := Vector3(r.randf_range(-0.5, 0.5), 0, r.randf_range(-0.5, 0.5))
		var cor := Color("5d5258").darkened(r.randf() * 0.25)
		var topo: Array = []
		for k in 7:
			var u := Vector3(cos(TAU * k / 6.0 + a), 0, sin(TAU * k / 6.0 + a))
			var cima := d + torto + u * raio * 0.72 + Vector3(0, alto + corte.dot(u) * 0.4, 0)
			topo.append([d + u * raio, d + torto * 0.16 + u * raio * 0.97 + Vector3(0, alto * 0.16, 0), cima, u])
		for k in 6:
			var p0: Array = topo[k]
			var p1: Array = topo[k + 1]
			var nor: Vector3 = p0[3] + p1[3]
			var face := cor.lightened(0.10 * (k % 3))
			var brasa := Color("ff5a14")
			_tri([p0[0], nor, brasa, 1.0, 0.75], [p1[0], nor, brasa, 1.0, 0.75], [p1[1], nor, face, 0.8])
			_tri([p0[0], nor, brasa, 1.0, 0.75], [p1[1], nor, face, 0.8], [p0[1], nor, face, 0.8])
			_tri([p0[1], nor, face, 0.8], [p1[1], nor, face, 0.8], [p1[2], nor, face.lightened(0.12), 1.0])
			_tri([p0[1], nor, face, 0.8], [p1[2], nor, face.lightened(0.12), 1.0], [p0[2], nor, face.lightened(0.12), 1.0])
			_tri([p0[2], Vector3.UP, cor.lightened(0.28), 1.0], [p1[2], Vector3.UP, cor.lightened(0.28), 1.0], [d + torto + Vector3(0, alto, 0), Vector3.UP, cor.lightened(0.28), 1.0])
	_grava("espigao_%d%s" % [tipo, "_l" if leve else ""])


## Lâmina fina que verga: capim e junco.
func _lamina(p: Vector3, d: Vector3, alto: float, larg: float, cor: Color) -> void:
	var lado := Vector3(-d.z, 0, d.x) * larg
	var meio := p + Vector3(0, alto * 0.6, 0) + d * alto * 0.12
	var cor2 := cor.darkened(0.45)
	var nor := Vector3.UP + d * 0.5
	_tri([p - lado, nor, cor2, 0.6], [p + lado, nor, cor2, 0.6], [meio + lado * 0.7, nor, cor, 1.0])
	_tri([p - lado, nor, cor2, 0.6], [meio + lado * 0.7, nor, cor, 1.0], [meio - lado * 0.7, nor, cor, 1.0])
	_tri([meio - lado * 0.7, nor, cor, 1.0], [meio + lado * 0.7, nor, cor, 1.0], [p + Vector3(0, alto, 0) + d * alto * 0.42, nor, cor.lightened(0.15), 1.0])


func _miudos() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	_limpa()
	for i in 13:
		var a: float = i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		_lamina(d * r.randf_range(0.02, 0.13), d, r.randf_range(0.16, 0.32), 0.022, Color("7d8a34").lerp(Color("b39a3e"), r.randf()))
	_grava("capim")
	_limpa()
	for i in 11:
		var a: float = i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var p := d * r.randf_range(0.03, 0.2)
		var alto := r.randf_range(0.45, 0.8)
		_lamina(p, d, alto, 0.026, Color("5c7a35").lerp(Color("8b8a40"), r.randf()))
		if i % 3 == 0:
			_tubo(p, p + Vector3(0, alto * 1.05, 0), 0.012, 0.012, Color("7a6a3a"), 3)
			_tubo(p + Vector3(0, alto * 0.95, 0), p + Vector3(0, alto * 1.25, 0), 0.036, 0.03, Color("5e3a20"), 5)
	_grava("junco")
	_limpa()
	for i in 5:
		var a: float = i * 2.4
		var p: Vector3 = Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else r.randf_range(0.13, 0.22))
		var alto: float = r.randf_range(0.12, 0.2) if i > 0 else 0.3
		var raio := alto * 0.62
		_tubo(p, p + Vector3(0, alto, 0), 0.03, 0.022, Color("cfc7a8"), 5)
		for k in 8:
			var u := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0))
			var w := Vector3(cos(TAU * (k + 1) / 8.0), 0, sin(TAU * (k + 1) / 8.0))
			var h := p + Vector3(0, alto, 0)
			var cor := Color("1f8a70")
			var f := Color("155f5c")
			var cu := [h + u * raio * 0.66 + Vector3(0, raio * 0.45, 0), u + Vector3.UP, cor, 1.0, 0.16]
			var cw := [h + w * raio * 0.66 + Vector3(0, raio * 0.45, 0), w + Vector3.UP, cor, 1.0, 0.16]
			_tri([h + u * raio, u, f, 1.0, 0.13], [h + w * raio, w, f, 1.0, 0.13], cw)
			_tri([h + u * raio, u, f, 1.0, 0.13], cw, cu)
			_tri(cu, cw, [h + Vector3(0, raio * 0.72, 0), Vector3.UP, cor.lightened(0.2), 1.0, 0.2])
	_grava("cogumelo")
