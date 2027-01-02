extends SceneTree
## Quantos vencem a mesma fase na 1ª, 2ª, 3ª... vez, com a evolução esperada para ela. Rodar: --headless -s res://testes/repete_mede.gd -- medio semente pessoas
const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Pessoa = preload("res://testes/pessoa.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for n: int in [3, 8]:
		for vez in [0, 1, 2, 4, 7]:
			for s in int(a[2]):
				var semente := int(a[1]) * 7919 + n * 101 + s
				var d := Duelo.new(D.mapa_do_duelo(n))
				var forja := {}
				for i in 2 * n + vez * 2:  # as cinzas de cada vitória viram forja
					var id: String = D.FORJA[i % D.FORJA.size()].id
					forja[id] = forja.get(id, 0) + 1
				var nivel := clampi(1 + int(n * 0.6), 1, 10)
				var c = d.campos[0]
				c.poe_forja(forja)
				c.poe_heroi(D.ORDEM_HEROIS[s % 3 if n > 4 else 0])
				c.poe_treino(nivel, [s % 2, s % 2, s % 2])
				c.poe_build(D.BUILDS[s % 3], 0, "caca")
				d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE[a[0]], semente * 2)
				d.poe_rival(1, D.rival_do_duelo(n, D.evolucao(forja, nivel, true), vez), semente * 2 + 1)
				d.crescente = true
				d.liga_reliquias(true, n >= D.RELIQUIA_RIVAL, semente)
				while d.vencedor == -1:
					d.anda()
					c.eventos.clear()
				print("L %s %d %d %d" % [a[0], n, vez, int(d.vencedor == 0)])
	quit()
