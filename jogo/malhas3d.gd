extends RefCounted
## Modela por código cada peça do jogo. As peças olham para +Z e têm o eixo no lugar da junta.
## testes/faz_malhas.gd grava tudo em arte/cena/malhas; o jogo só carrega o arquivo pronto.

const Cena = preload("res://jogo/cena3d.gd")
const PASTA := "res://arte/cena/malhas/"

const OSSO := Color("cfc3a4")
const FERRO := Color("5d6470")
const FERRO_CLARO := Color("9aa3b2")
const FERRUGEM := Color("6a4632")
const MADEIRA := Color("5b4030")
const PEDRA := Color("6d6a6b")
const NEVE := Color(0.9, 0.93, 0.98)
const OURO := Color("d9a441")
const SANGUE := Color("8c2018")
const PRETO := Color("131016")
const BRASA := Color(1.0, 0.35, 0.12)

const NOMES := [
	"forte", "bases", "pinheiro",
	"arqueiros_0", "arqueiros_1", "arqueiros_2",
	"braseiro_0", "braseiro_1", "braseiro_2",
	"sino_0", "sino_1", "sino_2", "sino_peca",
	"balista_0", "balista_1", "balista_2", "balista_peca",
]

static var _prontas := {}


static func pega(nome: String) -> Mesh:
	if not _prontas.has(nome):
		var arq := PASTA + nome + ".res"
		_prontas[nome] = load(arq) if ResourceLoader.exists(arq) else faz(nome)
	return _prontas[nome]


static func _b(st: SurfaceTool, p: Vector3, tam: Vector3, cor: Color, giro := Vector3.ZERO, chanfro := 0.025) -> void:
	Cena.bloco(st, Transform3D(Basis.from_euler(giro), p), tam, cor, chanfro)


## Peça de torno: perfil de pontos (raio, altura) girado em volta do eixo.
static func _torno(st: SurfaceTool, base: Vector3, perfil: Array, cor: Color, n := 12, fecha := false) -> void:
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		for k in range(1, perfil.size()):
			var p0: Vector2 = perfil[k - 1]
			var p1: Vector2 = perfil[k]
			var q := [Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x), Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x),
				Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x), Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)]
			var inc := Vector2(p1.y - p0.y, p0.x - p1.x).normalized()
			for j in [0, 2, 1, 0, 3, 2]:
				var a := a0 if j == 0 or j == 3 else a1
				st.set_normal(Vector3(cos(a) * inc.x, inc.y, sin(a) * inc.x).normalized())
				st.set_color(cor.lightened(0.08 * (i % 2)))
				st.add_vertex(base + q[j])
	if fecha:
		var u: Vector2 = perfil[-1]
		for i in n:
			for q in [Vector3(0, u.y, 0), Vector3(cos(TAU * i / n) * u.x, u.y, sin(TAU * i / n) * u.x), Vector3(cos(TAU * (i + 1) / n) * u.x, u.y, sin(TAU * (i + 1) / n) * u.x)]:
				st.set_normal(Vector3.UP)
				st.set_color(cor)
				st.add_vertex(base + q)


static func faz(nome: String) -> ArrayMesh:
	if nome == "pinheiro":
		return Cena._pinheiro()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = hash(nome)
	var nivel := int(nome.right(1)) if nome.right(1).is_valid_int() else 0
	match nome.trim_suffix("_%d" % nivel):
		"forte": Cena.faz_forte(st)
		"bases": Cena.faz_bases(st)
		"arqueiros":
			var h := 1.25 + nivel * 0.18
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					_b(st, Vector3(x * 0.32, h / 2, z * 0.32), Vector3(0.1, h + 0.05, 0.1), MADEIRA, Vector3(-z * 0.08, 0, x * 0.08), 0.02)
			for k in 2:
				var y := 0.35 + k * 0.5
				for lado in 4:
					var g := Basis(Vector3.UP, lado * PI / 2)
					Cena.bloco(st, Transform3D(g * Basis(Vector3.BACK, 0.65 if k == 0 else -0.65), g * Vector3(0, y, 0.34)), Vector3(0.75, 0.06, 0.05), MADEIRA.darkened(0.2), 0.015)
			for k in 5:
				_b(st, Vector3(-0.36 + k * 0.18, h, 0), Vector3(0.17, 0.07, 0.92), MADEIRA.lightened(r.randf() * 0.12), Vector3.ZERO, 0.015)
			for lado in 4:
				var g := Basis(Vector3.UP, lado * PI / 2)
				for k in 5:
					Cena.bloco(st, Transform3D(g, g * Vector3(-0.36 + k * 0.18, h + 0.16, 0.44)), Vector3(0.16, 0.28 + r.randf() * 0.05, 0.05), MADEIRA.lightened(0.05 + r.randf() * 0.12), 0.015)
				Cena.bloco(st, Transform3D(g, g * Vector3(0.40, h + 0.42, 0.40)), Vector3(0.07, 0.8, 0.07), MADEIRA, 0.015)
			# Arqueiro: capuz e arco
			_b(st, Vector3(0, h + 0.33, 0), Vector3(0.26, 0.5, 0.2), Color("31402f"), Vector3.ZERO, 0.06)
			_torno(st, Vector3(0, h + 0.55, 0), [Vector2(0.12, 0), Vector2(0.13, 0.1), Vector2(0.0, 0.28)], Color("3d5238"), 8)
			_torno(st, Vector3(0, h + 0.78, 0), [Vector2(0.72, 0.0), Vector2(0.38, 0.26), Vector2(0.0, 0.62)], Color("5e2a22"), 8)
			_torno(st, Vector3(0, h + 0.98, 0), [Vector2(0.50, 0.0), Vector2(0.26, 0.20), Vector2(0.0, 0.47)], NEVE, 8)
			_bandeiras(st, nivel, h + 0.75, 0.42)
		"braseiro":
			Cena.torre_pedra(st, Vector3.ZERO, 0.40, 0.8 + nivel * 0.15, r, 0.80)
			var y := 0.95 + nivel * 0.15
			_torno(st, Vector3(0, y, 0), [Vector2(0.14, 0.0), Vector2(0.42, 0.20), Vector2(0.46, 0.34), Vector2(0.38, 0.32), Vector2(0.30, 0.24)], FERRO.darkened(0.35), 12)
			_torno(st, Vector3(0, y + 0.2, 0), [Vector2(0.36, 0.0), Vector2(0.0, 0.10)], Color(1.0, 0.36, 0.08), 12)
			for k in 6:
				var a := TAU * k / 6.0
				_b(st, Vector3(cos(a) * 0.47, y + 0.36, sin(a) * 0.47), Vector3(0.05, 0.2, 0.05), FERRO.darkened(0.2) if nivel < 2 else OURO, Vector3(0, -a, 0), 0.015)
			_bandeiras(st, nivel, y - 0.1, 0.42)
		"sino":
			Cena.torre_pedra(st, Vector3.ZERO, 0.44, 0.4, r, 0.95)
			var h := 1.5 + nivel * 0.12
			for x in [-0.36, 0.36]:
				_b(st, Vector3(x, 0.4 + h / 2 - 0.15, 0), Vector3(0.11, h, 0.13), MADEIRA, Vector3(0, 0, x * 0.18), 0.025)
				_b(st, Vector3(x * 0.8, h + 0.0, 0), Vector3(0.07, 0.42, 0.07), MADEIRA.darkened(0.2), Vector3(0, 0, x * 2.2), 0.02)
			_b(st, Vector3(0, h + 0.22, 0), Vector3(0.95, 0.12, 0.16), MADEIRA.lightened(0.08), Vector3.ZERO, 0.025)
			for lado in [-1.0, 1.0]:
				_b(st, Vector3(0, h + 0.40, lado * 0.16), Vector3(1.05, 0.05, 0.42), Color("3a2f4a"), Vector3(lado * 0.65, 0, 0), 0.015)
				_b(st, Vector3(0, h + 0.44, lado * 0.15), Vector3(0.98, 0.05, 0.36), NEVE, Vector3(lado * 0.65, 0, 0), 0.02)
			_bandeiras(st, nivel, h + 0.1, 0.5)
		"sino_peca":
			_torno(st, Vector3(0, -0.60, 0), [Vector2(0.30, 0.0), Vector2(0.25, 0.10), Vector2(0.18, 0.30), Vector2(0.15, 0.46), Vector2(0.05, 0.55)], Color("b08a3e"), 14)
			_torno(st, Vector3(0, -0.60, 0), [Vector2(0.31, 0.03), Vector2(0.31, 0.08)], Color("7a5c25"), 14)
			_b(st, Vector3(0, -0.60, 0), Vector3(0.09, 0.12, 0.09), FERRO.darkened(0.4), Vector3.ZERO, 0.03)
			_b(st, Vector3(0, -0.02, 0), Vector3(0.06, 0.14, 0.06), FERRO.darkened(0.3))
		"balista":
			Cena.torre_pedra(st, Vector3.ZERO, 0.46, 0.8 + nivel * 0.2, r, 0.92)
			_b(st, Vector3(0, 0.88 + nivel * 0.2, 0), Vector3(0.62, 0.08, 0.62), MADEIRA, Vector3.ZERO, 0.02)
			_bandeiras(st, nivel, 0.72 + nivel * 0.2, 0.46)
		"balista_peca":
			_b(st, Vector3(0, 0.12, 0), Vector3(0.12, 0.24, 0.12), FERRO.darkened(0.3))
			_b(st, Vector3(0, 0.28, 0.02), Vector3(0.15, 0.12, 1.05), MADEIRA.lightened(0.05), Vector3.ZERO, 0.03)
			for x in [-1.0, 1.0]:
				_b(st, Vector3(x * 0.24, 0.30, 0.40), Vector3(0.44, 0.08, 0.09), FERRO, Vector3(0, x * 0.30, 0), 0.025)
				_b(st, Vector3(x * 0.52, 0.30, 0.28), Vector3(0.22, 0.06, 0.07), FERRO_CLARO, Vector3(0, x * 0.65, 0), 0.02)
				_b(st, Vector3(x * 0.30, 0.31, -0.02), Vector3(0.68, 0.015, 0.015), OSSO, Vector3(0, -x * 0.42, 0), 0.004)
			_b(st, Vector3(0, 0.37, 0.22), Vector3(0.045, 0.045, 0.9), Color("3b2c25"), Vector3.ZERO, 0.01)
			_b(st, Vector3(0, 0.37, 0.72), Vector3(0.10, 0.05, 0.16), FERRO_CLARO, Vector3(0, PI / 4, 0), 0.015)
	return st.commit()


## Cada nível ganha uma flâmula de cada lado, para se ver de longe.
static func _bandeiras(st: SurfaceTool, nivel: int, y: float, lado: float) -> void:
	for k in nivel:
		var x := lado * (-1.0 if k == 0 else 1.0)
		_b(st, Vector3(x, y + 0.1, lado), Vector3(0.03, 0.9, 0.03), OURO.darkened(0.2), Vector3.ZERO, 0.008)
		_b(st, Vector3(x + 0.13, y + 0.40, lado), Vector3(0.24, 0.2, 0.02), Color("c23a1e"), Vector3.ZERO, 0.006)
		_b(st, Vector3(x + 0.13, y + 0.40, lado + 0.012), Vector3(0.08, 0.08, 0.02), OURO, Vector3(0, 0, PI / 4), 0.006)
