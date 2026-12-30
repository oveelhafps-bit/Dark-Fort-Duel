extends SceneTree
## Procura a dureza de cada rei: a vitória de primeira de gente mediana para várias durezas.
## Rodar: bash testes/roda_dureza.sh [pessoas por processo] [durezas]

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Pessoa = preload("res://testes/pessoa.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[0])
	for vezes in a[2].split(","):
		for s in range(int(a[3]) * int(a[1]), int(a[3]) * (int(a[1]) + 1)):
			var semente := n * 1013 + s
			var d := Duelo.new(D.mapa_do_duelo(n))
			var forja := {}
			for i in (2 * (n - 1) if n < 11 else 22 + int((n - 10) * 2.5)):
				var id: String = D.FORJA[i % D.FORJA.size()].id
				forja[id] = forja.get(id, 0) + 1
			var nivel := mini(1 + int(n * 0.55), 10)
			var c = d.campos[0]
			c.poe_forja(forja)
			c.poe_heroi(D.ORDEM_HEROIS[s % 3 if n > 4 else 0])
			c.poe_treino(nivel, [s % 2, s % 2, s % 2])
			if n > D.BUILD_DUELO:
				c.poe_build(D.BUILDS[int(s / 3.0) % 3], 1 if n > 5 and s % 2 else 0, "caca")
			d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE.medio, semente * 2)
			var r := D.rival_do_duelo(n, D.evolucao(forja, nivel, n > D.BUILD_DUELO))
			r.dureza *= float(vezes) / D.dureza_rei(n)
			d.poe_rival(1, r, semente * 2 + 1)
			d.crescente = true
			d.liga_reliquias(true, n >= D.RELIQUIA_RIVAL, semente)
			while d.vencedor == -1:
				d.anda()
				c.eventos.clear()
				d.campos[1].eventos.clear()
			print("L %d %s %d %d" % [n, vezes, int(d.vencedor == 0), int(d.tempo)])
	quit()
