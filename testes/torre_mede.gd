extends SceneTree
## Quantos reis da Torre caem conforme a evolução (com e sem os reis crescerem junto). Rodar: godot --headless --path . -s res://testes/torre_mede.gd -- forja semente [antigo]

const D = preload("res://regras/dados.gd")
const Torre = preload("res://regras/torre.gd")
const Pessoa = preload("res://testes/pessoa.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for s in range(int(a[1]) * 5, int(a[1]) * 5 + 5):
		var d := Torre.new(D.JOGAVEIS[s % D.JOGAVEIS.size()], s * 31)
		var forja := {}
		for i in int(a[0]):
			var id: String = D.FORJA[i % D.FORJA.size()].id
			forja[id] = forja.get(id, 0) + 1
		var nivel := clampi(1 + int(int(a[0]) / 4.0), 1, 10)
		var c = d.campos[0]
		c.poe_forja(forja)
		c.poe_heroi(D.ORDEM_HEROIS[s % 3])
		c.poe_treino(nivel, [s % 2, s % 2, s % 2])
		c.poe_build(D.BUILDS[s % 3], 0, "caca")
		if a.size() < 3:
			d.evoluiu = D.evolucao(forja, nivel, true)
		d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE.medio, s * 77)
		d.liga_reliquias(true, false, s)
		while d.vencedor == -1:
			d.anda()
			c.eventos.clear()
		print("L %s %d %d" % [a[0] + ("_antigo" if a.size() > 2 else ""), d.passados, int(d.vencedor == 0)])
	quit()
