extends RefCounted
## O que fica guardado no aparelho entre uma partida e outra.

const D = preload("res://regras/dados.gd")
const Missoes = preload("res://regras/missoes.gd")

## Os testes trocam este nome para não mexer no jogo de ninguém.
static var arquivo := "user://progresso.json"

var liberado := 1
var cinzas := 0
var forja := {}
var vitorias := 0
var som := true
## Quem luta por você, e a onda mais longe do modo Sem Fim
var heroi := "guardiao"
var recorde := 0
## Conta do online: {"id", "chave"}. Vazia até a pessoa entrar.
var conta := {}
## Missões do dia: a data, quanto já foi feito de cada uma e as que já pagaram
var dia := ""
var feito := {}
var pagas: Array = []
## Monstros que já foram apresentados
var vistos: Array = []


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
	recorde = maxi(int(d.get("recorde", 0)), 0)
	if d.get("heroi") is String and D.HEROIS.has(d.heroi) and tem_heroi(d.heroi):
		heroi = d.heroi
	var c = d.get("conta", {})
	if c is Dictionary and c.get("id") is String and c.get("chave") is String:
		conta = {"id": c.id, "chave": c.chave}
	if d.get("vistos") is Array:
		vistos = d.vistos
	var m = d.get("missoes", {})
	if m is Dictionary and m.get("dia") is String:
		dia = m.dia
		if m.get("feito") is Dictionary:
			for k in m.feito:
				feito[k] = maxi(int(m.feito[k]), 0)
		if m.get("pagas") is Array:
			pagas = m.pagas
	var f = d.get("forja", {})
	if f is Dictionary:
		for i in D.FORJA:
			forja[i.id] = clampi(int(f.get(i.id, 0)), 0, D.FORJA_MAX)


func guarda() -> void:
	var a := FileAccess.open(arquivo, FileAccess.WRITE)
	if a == null:
		push_warning("Não deu para guardar o progresso")
		return
	a.store_string(JSON.stringify({"versao": 1, "liberado": liberado, "cinzas": cinzas, "forja": forja, "vitorias": vitorias, "som": som, "conta": conta, "vistos": vistos, "heroi": heroi, "recorde": recorde,
		"missoes": {"dia": dia, "feito": feito, "pagas": pagas}}))
	a.close()


func tem_heroi(id: String) -> bool:
	return liberado >= D.HEROIS[id].duelo


func escolhe_heroi(id: String) -> bool:
	if not tem_heroi(id):
		return false
	heroi = id
	guarda()
	return true


## Fim do Sem Fim: paga pelas ondas e guarda o recorde. "novo" diz se foi recorde.
func fecha_semfim(onda: int) -> Dictionary:
	var ganho := D.premio_semfim(onda)
	cinzas += ganho
	var novo := onda > recorde
	recorde = maxi(recorde, onda)
	guarda()
	return {"cinzas": ganho, "novo": false, "recorde": novo}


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


## As três de hoje. Dia novo zera a contagem; relógio atrasado não traz missão de volta.
func missoes(hoje := Time.get_date_string_from_system()) -> Array:
	if hoje > dia:
		dia = hoje
		feito = {}
		pagas = []
	return Missoes.do_dia(dia)


func missao_pronta(m: Dictionary) -> bool:
	return int(feito.get(m.id, 0)) >= m.meta and not pagas.has(m.id)


func tem_missao_pronta() -> bool:
	return missoes().any(missao_pronta)


## Soma a partida que acabou. Devolve quantas missões ela completou.
func conta_missoes(duelo) -> int:
	var hoje := missoes()
	var s := Missoes.soma(duelo)
	var novas := 0
	for m in hoje:
		var antes := missao_pronta(m)
		feito[m.id] = mini(int(feito.get(m.id, 0)) + int(s.get(m.id, 0)), m.meta)
		novas += int(missao_pronta(m) and not antes)
	guarda()
	return novas


func recebe(m: Dictionary) -> bool:
	if not missoes().has(m) or not missao_pronta(m):
		return false
	pagas.append(m.id)
	cinzas += m.cinzas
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


## Duelo online e Guerra: pagam cinzas como um duelo (o último liberado, ou "n"), mas não liberam rival novo.
func premia(vencedor: int, onda: int, n := 0) -> Dictionary:
	var ganho := D.premio(n if n > 0 else liberado, vencedor, onda)
	cinzas += ganho
	guarda()
	return {"cinzas": ganho, "novo": false}
