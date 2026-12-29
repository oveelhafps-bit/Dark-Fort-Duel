extends SceneTree
## Computador contra computador, para medir o equilíbrio.
## Rodar: godot --headless --path . -s res://testes/simula.gd -- 60 [mapa]

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 60
	var mapa := int(args[1]) if args.size() > 1 else 0
	for par in [["normal", "normal"], ["facil", "normal"], ["dificil", "normal"], ["dificil", "dificil"]]:
		var vit := [0, 0, 0]
		var tempo := 0.0
		var ondas := 0.0
		var chama := 0.0
		var envios := 0
		var apagou := 0
		var torres := {}
		for s in n:
			var d := Duelo.new(mapa)
			d.poe_rival(0, par[0], 1000 + s * 2)
			d.poe_rival(1, par[1], 1001 + s * 2)
			while d.vencedor == -1:
				d.anda()
			vit[d.vencedor] += 1
			tempo += d.tempo
			ondas += d.onda
			chama += maxi(d.campos[0].chama, d.campos[1].chama)
			apagou += 1 if mini(d.campos[0].chama, d.campos[1].chama) == 0 else 0
			for o in d.ordens:
				if o.ordem.o == "enviar":
					envios += 1
				elif o.ordem.o == "construir":
					torres[o.ordem.tipo] = torres.get(o.ordem.tipo, 0) + 1
		print("mapa %d, %s x %s: vitórias %d x %d (empates %d) | %.0f s, onda %.1f, chama de quem vence %.1f, acabou apagando %d de %d, envios %.1f | %s" % [
			mapa, par[0], par[1], vit[0], vit[1], vit[2], tempo / n, ondas / n, chama / n, apagou, n, float(envios) / n, torres])
	quit()
