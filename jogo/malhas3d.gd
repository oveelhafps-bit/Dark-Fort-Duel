extends RefCounted
## Modela por código cada peça do jogo. As peças olham para +Z e têm o eixo no lugar da junta.
## testes/faz_malhas.gd grava tudo em arte/cena/malhas; o jogo só carrega o arquivo pronto.

const Cena = preload("res://jogo/cena3d.gd")
const PASTA := "res://arte/cena/malhas/"


const NOMES := [
	"forte", "bases", "pinheiro",
]

static var _prontas := {}


static func pega(nome: String) -> Mesh:
	if not _prontas.has(nome):
		var arq := PASTA + nome + ".res"
		_prontas[nome] = load(arq) if ResourceLoader.exists(arq) else faz(nome)
	return _prontas[nome]


static func faz(nome: String) -> ArrayMesh:
	if nome == "pinheiro":
		return Cena._pinheiro()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match nome:
		"forte": Cena.faz_forte(st)
		"bases": Cena.faz_bases(st)
	return st.commit()
