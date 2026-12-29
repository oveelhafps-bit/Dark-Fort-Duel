extends RefCounted
## Três missões por dia, iguais para todo mundo: uma de cada grupo, sorteadas pela data.

const GRUPOS := [
	# O que se faz em qualquer partida
	[
		{"id": "construir", "texto": "Construa 12 torres", "meta": 12, "cinzas": 40, "arte": "balista"},
		{"id": "melhorar", "texto": "Melhore torres 10 vezes", "meta": 10, "cinzas": 45, "arte": "arqueiros"},
		{"id": "obelisco", "texto": "Construa 3 Obeliscos", "meta": 3, "cinzas": 45, "arte": "obelisco"},
		{"id": "caldeirao", "texto": "Construa 3 Caldeirões", "meta": 3, "cinzas": 45, "arte": "caldeirao"},
		{"id": "golpe", "texto": "Use o 1º poder do herói 10 vezes", "meta": 10, "cinzas": 40, "arte": "guardiao"},
		{"id": "muralha", "texto": "Use o 2º poder do herói 6 vezes", "meta": 6, "cinzas": 40, "arte": "braseiro"},
	],
	# Luta
	[
		{"id": "matar", "texto": "Derrube 150 monstros", "meta": 150, "cinzas": 60, "arte": "caidos"},
		{"id": "atacar", "texto": "Mande 8 ataques ao rival", "meta": 8, "cinzas": 60, "arte": "matilha"},
		{"id": "chefe", "texto": "Derrube um chefe", "meta": 1, "cinzas": 70, "arte": "coveiros"},
		{"id": "jogar", "texto": "Lute 3 duelos até o fim", "meta": 3, "cinzas": 60, "arte": "inchados"},
	],
	# Vitória
	[
		{"id": "vencer", "texto": "Vença 2 duelos", "meta": 2, "cinzas": 90, "arte": "cofre"},
		{"id": "intacto", "texto": "Vença com 15 de chama ou mais", "meta": 1, "cinzas": 80, "arte": "forte"},
		{"id": "sem_sino", "texto": "Vença sem construir o Sino", "meta": 1, "cinzas": 80, "arte": "sino"},
	],
]


## "dia" no formato 2026-12-29. A mesma data dá sempre as mesmas três.
static func do_dia(dia: String) -> Array:
	var p := dia.split("-")
	var n := 0
	if p.size() == 3:
		n = int(Time.get_unix_time_from_datetime_string(dia) / 86400)
	var saida := []
	for g in GRUPOS.size():
		# Passos diferentes por grupo: a combinação demora a se repetir
		saida.append(GRUPOS[g][posmod(n * [5, 3, 2][g] + g, GRUPOS[g].size())])
	return saida


## O que uma partida terminada soma em cada missão. O jogador é sempre o lado 0.
static func soma(duelo) -> Dictionary:
	var s := {"construir": 0, "melhorar": 0, "obelisco": 0, "caldeirao": 0, "golpe": 0, "muralha": 0, "atacar": 0}
	var sinos := 0
	for x in duelo.ordens:
		if x.lado != 0:
			continue
		var o: Dictionary = x.ordem
		if s.has(o.o):
			s[o.o] += 1
		if o.o == "enviar":
			s.atacar += 1
		if o.o == "construir":
			if s.has(o.tipo):
				s[o.tipo] += 1
			sinos += int(o.tipo == "sino")
	var c = duelo.campos[0]
	var venceu: bool = duelo.vencedor == 0
	s.merge({"matar": c.mortes, "chefe": c.chefes, "jogar": 1, "vencer": int(venceu), "intacto": int(venceu and c.chama >= 15), "sem_sino": int(venceu and sinos == 0)})
	return s
