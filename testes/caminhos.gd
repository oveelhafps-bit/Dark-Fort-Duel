extends SceneTree
## Os dois caminhos de cada torre têm força parecida? Quatro torres iguais do nível 3 em cada mapa,
## com apoio, contra as dez ondas (e ataques). Mostra chama que sobrou e ouro ganho.
## Rodar: godot --headless --path . -s res://testes/caminhos.gd -- [mapa]

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Rival = preload("res://regras/rival.gd")


func _init() -> void:
	var q := int(OS.get_cmdline_user_args()[0])
	for tipo in D.ORDEM_TORRES:
		var s := "mapa %d %-10s" % [q, tipo]
		for cam in [0, 1]:
			var d := Duelo.new(q)
			var c = d.campos[0]
			d.campos[1].chama = 9999
			c.chama = 1000
			c.heroi.volta = 9999.0
			c.ouro = 99999
			var ordem: Array = Rival._melhores_lugares(D.MAPAS[q], c)
			for i in 6:
				# Lugares alternados: apoio (arqueiros e balista do nível 2) e as torres em teste
				var t: String = tipo if i in [0, 2, 3] else ["arqueiros", "", "", "", "balista", "arqueiros"][i]
				if i == 1:
					t = "arqueiros"
				c.construir(ordem[i], t)
				c.melhorar(ordem[i])
				if i in [0, 2, 3]:
					c.melhorar(ordem[i], cam)
			c.ouro = 0
			var onda := 0
			while d.vencedor == -1 and d.passo < 9000:
				d.anda()
				if d.onda != onda:
					onda = d.onda
					for x in 2:
						c.por_na_fila(["cao", "cavaleiro", "corvo"][(onda + x) % 3], 4, 0.6, 6.0 + x * 5, true)
			s += "  | %-10s perdeu %3d  ouro %4d" % [D.CAMINHOS[tipo][cam].nome, 1000 - c.chama, c.ouro]
		print(s)
	quit()
