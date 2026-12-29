extends SceneTree
## Quanto vale cada relíquia: duas pessoas médias iguais, e só uma ganha a relíquia na onda 2.
## Rodar: godot --headless --path . -s res://testes/forca_reliquias.gd -- id quantas_partidas   (id "nada" dá a base)

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Pessoa = preload("res://testes/pessoa.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var venceu := 0
	var chama := 0
	for s in int(a[1]):
		var d := Duelo.new(s % D.MAPAS.size())
		for lado in 2:
			d.rivais[lado] = Pessoa.new(d, lado, Pessoa.GENTE.medio, 900 + s * 2 + lado)
		while d.vencedor == -1:
			if d.onda == 2 and a[0] != "nada" and d.campos[0].reliquias.is_empty():
				d.campos[0].pega_reliquia(a[0])
			d.anda()
		venceu += int(d.vencedor == 0)
		chama += d.campos[0].chama - d.campos[1].chama
	print("%-8s vence %d%% | chama %+.1f" % [a[0], 100 * venceu / int(a[1]), chama / float(a[1])])
	quit()
