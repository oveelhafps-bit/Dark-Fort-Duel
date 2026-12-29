extends SceneTree
## Uma pessoa simulada sobe a escada de duelos, gastando as cinzas na forja.
## Mostra quantas partidas cada duelo custou.
## Rodar: godot --headless --path . -s res://testes/carreira.gd -- semente perfil quantos_duelos

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var semente := int(a[0])
	var perfil: Dictionary = D.RIVAIS[a[1]].duplicate()
	perfil.ouro = 1.0
	var ate := int(a[2])
	var forja := {}
	var cinzas := 0
	var tentativas := []
	var total := 0
	for n in range(1, ate + 1):
		var vezes := 0
		while vezes < 15:
			vezes += 1
			total += 1
			var d := Duelo.new(D.mapa_do_duelo(n))
			d.poe_rival(0, perfil, semente * 10007 + total * 2)
			d.campos[0].poe_forja(forja)
			d.poe_rival(1, D.rival_do_duelo(n), semente * 10007 + total * 2 + 1)
			while d.vencedor == -1:
				d.anda()
			cinzas += D.premio(n, d.vencedor, d.onda)
			while true:
				var menor := ""
				for f in D.FORJA:
					if forja.get(f.id, 0) < D.FORJA_MAX and (menor == "" or forja.get(f.id, 0) < forja.get(menor, 0)):
						menor = f.id
				if menor == "" or cinzas < D.forja_custo(forja.get(menor, 0)):
					break
				cinzas -= D.forja_custo(forja.get(menor, 0))
				forja[menor] = forja.get(menor, 0) + 1
			if d.vencedor == 0:
				break
		tentativas.append(vezes)
	var soma := 0
	for f in forja:
		soma += forja[f]
	print("CARREIRA %s: partidas por duelo %s | total %d | níveis da forja %d" % [a[1], tentativas, total, soma])
	quit()
