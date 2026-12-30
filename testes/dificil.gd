extends SceneTree
## Mede o Difícil: cada rei contra gente simulada, com forja e nível de herói de quem já venceu a escada até ali.
## Rodar: bash testes/roda_dificil.sh [forja a mais] [pessoas por processo]

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Pessoa = preload("res://testes/pessoa.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var quem: String = a[0]
	var parte := int(a[1])
	var mais := int(a[2])
	var normal := a.size() > 4
	for n in range(1, 11):
		if n % 2 != parte % 2:
			continue
		for s in int(a[3]):
			var semente := parte * 7919 + n * 101 + s
			var d := Duelo.new(D.mapa_do_duelo(n))
			var forja := {}
			for i in 2 * n + mais:
				var id: String = D.FORJA[i % D.FORJA.size()].id
				forja[id] = forja.get(id, 0) + 1
			var c = d.campos[0]
			c.poe_forja(forja)
			c.poe_heroi(D.ORDEM_HEROIS[s % 3 if n > 4 else 0])
			c.poe_treino(mini(2 + n / 2 + mais / 4, 10), [s % 2, s % 2, s % 2])
			d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE[quem], semente * 2)
			d.poe_rival(1, D.rival_do_duelo(n, not normal), semente * 2 + 1)
			d.crescente = true
			if OS.has_environment("DUREZA"):
				d.campos[0].dureza = float(OS.get_environment("DUREZA"))
			d.liga_reliquias(true, n >= D.RELIQUIA_RIVAL, semente)
			while d.vencedor == -1:
				d.anda()
			print("L %s %d %d %d %d" % [quem, n, int(d.vencedor == 0), c.chama, int(d.tempo)])
	quit()
