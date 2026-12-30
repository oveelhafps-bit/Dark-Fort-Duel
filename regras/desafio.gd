extends "res://regras/semfim.gd"
## Desafio do Dia: um Sem Fim igual para todo mundo, com uma regra maluca que muda à meia-noite.

var dia := 0
var regra := {}


func _init(qual_dia := 0) -> void:
	var d := D.desafio_do_dia(qual_dia)
	super(d.mapa, qual_dia)
	modo = "desafio"
	dia = qual_dia
	regra = d.regra
	cada = regra.get("cada", cada)
	campos[0].poe_heroi(d.heroi)
	campos[0].poe_regra(regra)


## A regra do dia muda a dificuldade de propósito: a conta do peso não a desfaz.
func _tropa_que_pesa(n: int) -> Array:
	return D.onda_semfim(mapa, n, cada)


func tropa_da_onda(n: int) -> Array:
	var saida := D.onda_semfim(mapa, n, cada)
	var vezes: float = regra.get("quantos", 1.0)
	for g in saida:
		if not D.CHEFES.has(g[0]):
			g[1] = maxi(int(ceil(g[1] * vezes)), 1)
			g[2] /= vezes
	if regra.has("corvos"):
		saida.append(["corvo", int(regra.corvos + n / 2.0), 1.0, 2.0])
	return saida
