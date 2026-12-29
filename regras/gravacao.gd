extends RefCounted
## Um rival que repete a partida gravada de outra pessoa, pelas mesmas ordens.
## A luta não sai igual à original (os ataques que chegam são outros), então:
##  - Guardião e poderes valem na hora em que foram usados;
##  - torres e ataques esperam, na ordem, até o ouro ou as almas darem;
##  - se a gravação acaba antes da luta, o computador assume.

const D = preload("res://regras/dados.gd")
const Rival = preload("res://regras/rival.gd")

const TIPOS := ["construir", "melhorar", "vender", "mover", "golpe", "muralha", "enviar"]
const MAIS_ORDENS := 1500
const TOLERA := 150

var duelo_ref: WeakRef
var lado: int
var obras: Array = []
var ataques: Array = []
var gestos: Array = []
var fim := 0
var computador = null


## "lista" é o que le() devolve; "ate" é o passo em que a partida gravada acabou.
func _init(duelo, qual_lado: int, lista: Array, ate: int) -> void:
	duelo_ref = weakref(duelo)
	lado = qual_lado
	fim = ate
	for o in lista:
		if o.ordem.o in ["construir", "melhorar", "vender"]:
			obras.append(o)
		elif o.ordem.o == "enviar":
			ataques.append(o)
		else:
			gestos.append(o)


func anda(dt: float) -> void:
	var duelo = duelo_ref.get_ref()
	if computador != null:
		computador.anda(dt)
		return
	if duelo.passo > fim + TOLERA:
		computador = Rival.new(duelo, lado, {"pensa": 2.0, "ouro": 1.0, "envia": 0.6, "mira": 0.4}, 7)
		return
	var c = duelo.campos[lado]
	while not gestos.is_empty() and gestos[0].passo <= duelo.passo:
		duelo.manda(lado, gestos.pop_front().ordem)
	while not obras.is_empty() and obras[0].passo <= duelo.passo:
		if duelo.manda(lado, obras[0].ordem) or not _so_falta_ouro(c, obras[0].ordem):
			obras.pop_front()
		else:
			break
	while not ataques.is_empty() and ataques[0].passo <= duelo.passo and duelo.manda(lado, ataques[0].ordem):
		ataques.pop_front()


func _so_falta_ouro(c, o: Dictionary) -> bool:
	if o.o == "construir":
		return c.torres[o.lugar] == null
	if o.o == "melhorar":
		return c.torres[o.lugar] != null and c.torres[o.lugar].nivel < 2
	return false


# ---------- guardar e ler ----------

## As ordens de um lado como texto curto: [[passo, tipo, a, b], ...]
static func escreve(ordens: Array, qual_lado: int) -> String:
	var l := []
	for x in ordens:
		if x.lado != qual_lado:
			continue
		var o: Dictionary = x.ordem
		var k := [x.passo, TIPOS.find(o.o)]
		match o.o:
			"construir": k.append_array([o.lugar, D.ORDEM_TORRES.find(o.tipo)])
			"melhorar": k.append_array([o.lugar, o.get("caminho", 0)])
			"vender": k.append(o.lugar)
			"mover", "muralha": k.append_array([roundi(o.p.x), roundi(o.p.y)])
			"enviar": k.append(o.qual)
		l.append(k)
	return JSON.stringify(l)


## Vem da internet: tudo é conferido, e qualquer coisa estranha devolve uma lista vazia.
## Na Guerra quem gravou estava à esquerda: aqui ele vira o da direita, e o que tocou no chão vai espelhado.
static func le(texto: String, mapa: int, guerra := false) -> Array:
	var j := JSON.new()
	if texto.length() > 40000 or j.parse(texto) != OK:
		return []
	var bruto = j.data
	if not bruto is Array or bruto.size() > MAIS_ORDENS or mapa < 0 or (mapa != D.MAPA_GUERRA if guerra else mapa >= D.MAPAS.size()):
		return []
	var lugares: int = D.campo(mapa, 1).lugares.size()
	var saida := []
	var antes := 0
	for k in bruto:
		if not k is Array or k.size() < 2 or k.size() > 4 or not k.all(func(v): return v is float and is_finite(v)):
			return []
		var passo := int(k[0])
		var tipo := int(k[1])
		if passo < antes or tipo < 0 or tipo >= TIPOS.size() or k.size() != [4, 4, 3, 4, 2, 4, 3][tipo]:
			return []
		antes = passo
		var o := {"o": TIPOS[tipo]}
		match o.o:
			"construir":
				if int(k[3]) < 0 or int(k[3]) >= D.ORDEM_TORRES.size():
					return []
				o.tipo = D.ORDEM_TORRES[int(k[3])]
			"melhorar":
				o.caminho = int(k[3])
				if o.caminho < 0 or o.caminho > 1:
					return []
			"mover", "muralha":
				o.p = Vector2(clampf(k[2], 0, 1280), clampf(k[3], 0, 720))
				if guerra:
					o.p.x = 1000.0 - o.p.x
			"enviar":
				o.qual = int(k[2])
				if not D.CARTAS[mapa].has(o.qual):
					return []
		if o.o in ["construir", "melhorar", "vender"]:
			o.lugar = int(k[2])
			if o.lugar < 0 or o.lugar >= lugares:
				return []
		saida.append({"passo": passo, "ordem": o})
	return saida


## Os níveis da forja de outra pessoa, só com nomes e valores que existem.
static func le_forja(v: Variant) -> Dictionary:
	var f := {}
	if v is Dictionary:
		for i in D.FORJA:
			var n = v.get(i.id, 0)
			if n is float or n is int:
				f[i.id] = clampi(int(n), 0, D.FORJA_MAX)
	return f
