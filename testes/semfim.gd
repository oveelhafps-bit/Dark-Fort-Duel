extends SceneTree
## Mede o Sem Fim onda por onda: quanto da vida que entrou foi tirada e quanta chama a onda custou.
## Rodar: godot --headless --path . -s res://testes/semfim.gd -- quem mapa pessoas [forja] [semfim|torre|desafio]  (no desafio, "mapa" é o dia)

const D = preload("res://regras/dados.gd")
const SemFim = preload("res://regras/semfim.gd")
const Torre = preload("res://regras/torre.gd")
const Desafio = preload("res://regras/desafio.gd")
const Pessoa = preload("res://testes/pessoa.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var mapa := int(a[1])
	for s in int(a[2]):
		var qual: String = a[4] if a.size() > 4 else "semfim"
		var d = Desafio.new(mapa) if qual == "desafio" else (Torre.new(mapa, s) if qual == "torre" else SemFim.new(mapa, s * 31 + mapa))
		var c = d.campos[0]
		var forja := {}
		for i in int(a[3]) if a.size() > 3 else 0:
			var id: String = D.FORJA[i % D.FORJA.size()].id
			forja[id] = forja.get(id, 0) + 1
		if qual != "desafio":
			c.poe_forja(forja)
			c.poe_heroi(D.ORDEM_HEROIS[s % 3])
			c.poe_treino(6 if a.size() > 3 and int(a[3]) > 10 else 1, [s % 2, s % 2, s % 2])
		d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE[a[0]], s * 77 + mapa)
		d.liga_reliquias(true, 999, s)
		var chama := {}
		while d.vencedor == -1 and d.onda < 60:
			d.anda()
			c.eventos.clear()
			chama[d.onda] = c.chama
		var t := ""
		for n in range(14 if qual == "semfim" else 1, d.onda + 1):
			t += " %d:%d" % [n, chama.get(n, 0)]
		print("L %s mapa %d onda %d tempo %d torres %s |%s" % [a[0], mapa, d.onda, d.tempo, c.torres.map(func(x): return "-" if x == null else "%s%d" % [x.tipo.left(3), x.nivel]), t])
	quit()
