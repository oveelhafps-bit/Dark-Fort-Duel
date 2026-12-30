extends SceneTree
## Compara Builds no Sem Fim: a onda em que cada uma cai. Quanto mais longe, mais forte.
## Rodar tudo: bash testes/roda_builds.sh [arma|selo|torres]

const D = preload("res://regras/dados.gd")
const SemFim = preload("res://regras/semfim.gd")
const Pessoa = preload("res://testes/pessoa.gd")
const COMUNS := ["arqueiros", "braseiro", "sino", "balista"]


## [nome, herói (-1: reveza), torres, arma, selo]
static func lista(parte: String) -> Array:
	var r := []
	match parte:
		"arma":
			for h in 3:
				for k in 3:
					r.append(["%s_%s" % [D.ORDEM_HEROIS[h].left(4), D.ARMAS[D.ORDEM_HEROIS[h]][k].id], h, COMUNS, k, ""])
		"selo":
			r.append(["sem_build", -1, [], 0, ""])
			r.append(["sem_selo", -1, COMUNS, 0, ""])
			for s in D.ORDEM_SELOS:
				var tt := COMUNS.duplicate()
				for q in D.SELOS[s].torres:
					if not tt.has(q):
						tt[2 if s == "praga" else 1] = q
				r.append(["%s_%s" % [s, "_".join(tt.map(func(x): return x.left(2)))], -1, tt, 0, s])
				r.append(["semselo_%s" % "_".join(tt.map(func(x): return x.left(2))), -1, tt, 0, ""])
		"torres":
			for m in 64:
				var tt := []
				for i in 6:
					if m & (1 << i):
						tt.append(D.ORDEM_TORRES[i])
				if tt.size() == 4:
					r.append(["_".join(tt.map(func(x): return x.left(3))), -1, tt, 0, "caca"])
	return r


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var todas := lista(a[0])
	for i in todas.size():
		var b: Array = todas[i]
		var s := int(a[1])
		var mapa: int = D.JOGAVEIS[s % D.JOGAVEIS.size()]
		var d := SemFim.new(mapa, s * 31)
		var c = d.campos[0]
		var forja := {}
		for f in 25:
			var id: String = D.FORJA[f % D.FORJA.size()].id
			forja[id] = forja.get(id, 0) + 1
		c.poe_forja(forja)
		c.poe_heroi(D.ORDEM_HEROIS[s % 3 if b[1] < 0 else b[1]])
		c.poe_treino(6, [s % 2, s % 2, s % 2])
		c.poe_build(b[2], b[3], b[4])
		d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE[a[2]], s * 77)
		d.liga_reliquias(true, false, s)
		while d.vencedor == -1 and d.onda < 60:
			d.anda()
			c.eventos.clear()
		print("L %s %s %d" % [b[0], a[2], d.onda])
	quit()
