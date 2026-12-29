extends SceneTree
## Monta os pinheiros galho por galho (escultura maciça perde a leveza das folhas) e grava com os
## mesmos dados por ponto das esculturas: cor + sombra, metal/luz, balanço e quina/ruído/sujeira.
## Rodar: godot --headless --path . -s res://testes/faz_pinheiros.gd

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
	v = []
	n = []
	c = []
	uv = []
	cus = []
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
	var nome := "pinheiro_%d%s" % [tipo, "_l" if leve else ""]
	print(nome, " ", v.size() / 3, " triângulos")
	if ResourceSaver.save(m, PASTA + nome + ".res", ResourceSaver.FLAG_COMPRESS) != OK:
		print("ERRO ao gravar ", nome)
