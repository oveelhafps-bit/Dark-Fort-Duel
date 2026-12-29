extends RefCounted
## O que fica guardado no aparelho entre uma partida e outra.

const D = preload("res://regras/dados.gd")

## Os testes trocam este nome para não mexer no jogo de ninguém.
static var arquivo := "user://progresso.json"

var liberado := 1
var cinzas := 0
var forja := {}
var vitorias := 0
var som := true
## Conta do online: {"id", "chave"}. Vazia até a pessoa entrar.
var conta := {}


func _init() -> void:
	if not FileAccess.file_exists(arquivo):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(arquivo))
	if not d is Dictionary:
		push_warning("Progresso ilegível: começando do zero")
		return
	liberado = maxi(int(d.get("liberado", 1)), 1)
	cinzas = maxi(int(d.get("cinzas", 0)), 0)
	vitorias = maxi(int(d.get("vitorias", 0)), 0)
	som = bool(d.get("som", true))
	var c = d.get("conta", {})
	if c is Dictionary and c.get("id") is String and c.get("chave") is String:
		conta = {"id": c.id, "chave": c.chave}
	var f = d.get("forja", {})
	if f is Dictionary:
		for i in D.FORJA:
			forja[i.id] = clampi(int(f.get(i.id, 0)), 0, D.FORJA_MAX)


func guarda() -> void:
	var a := FileAccess.open(arquivo, FileAccess.WRITE)
	if a == null:
		push_warning("Não deu para guardar o progresso")
		return
	a.store_string(JSON.stringify({"versao": 1, "liberado": liberado, "cinzas": cinzas, "forja": forja, "vitorias": vitorias, "som": som, "conta": conta}))
	a.close()


func nivel(id: String) -> int:
	return forja.get(id, 0)


func pode_forjar(id: String) -> bool:
	return nivel(id) < D.FORJA_MAX and cinzas >= D.forja_custo(nivel(id))


func forjar(id: String) -> bool:
	if not pode_forjar(id):
		return false
	cinzas -= D.forja_custo(nivel(id))
	forja[id] = nivel(id) + 1
	guarda()
	return true


## Fecha a partida: devolve as cinzas ganhas e se liberou um duelo novo.
func fecha(numero: int, vencedor: int, onda: int) -> Dictionary:
	var ganho := D.premio(numero, vencedor, onda)
	cinzas += ganho
	var novo := false
	if vencedor == 0:
		vitorias += 1
		if numero == liberado:
			liberado += 1
			novo = true
	guarda()
	return {"cinzas": ganho, "novo": novo}


## Duelo online: paga cinzas como o último duelo liberado, mas não libera rival novo.
func premia(vencedor: int, onda: int) -> Dictionary:
	var ganho := D.premio(liberado, vencedor, onda)
	cinzas += ganho
	guarda()
	return {"cinzas": ganho, "novo": false}
