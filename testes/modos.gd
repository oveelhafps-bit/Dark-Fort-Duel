extends SceneTree
## Mede os modos novos e os heróis com jogadores simulados.
## Rodar: godot --headless --path . -s res://testes/modos.gd -- modo(duelo|guerra|semfim) heroi perfil partidas duelo forja [semente]

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Guerra = preload("res://regras/guerra.gd")
const SemFim = preload("res://regras/semfim.gd")
const Pessoa = preload("res://testes/pessoa.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[4])
	var forja := {}
	for i in int(a[5]):
		var id: String = D.FORJA[i % D.FORJA.size()].id
		forja[id] = forja.get(id, 0) + 1
	var de := int(a[6]) if a.size() > 6 else 0
	var v := 0
	var tempos := 0.0
	var ondas := []
	var sobra := 0.0
	var gente := 0
	for s in range(de, de + int(a[3])):
		var d
		match a[0]:
			"guerra": d = Guerra.new()
			"semfim": d = SemFim.new(s % 6, s)
			_: d = Duelo.new(D.mapa_do_duelo(n))
		d.campos[0].poe_forja(forja)
		d.campos[0].poe_heroi(a[1])
		d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE[a[2]], s * 31 + 5)
		if a[0] != "semfim":
			d.poe_rival(1, D.rival_do_duelo(n), s * 17 + 3)
		d.liga_reliquias(true, a[0] != "semfim" and n >= D.RELIQUIA_RIVAL, s)
		while d.vencedor == -1 and d.tempo < 3000.0:
			d.anda()
			gente = maxi(gente, d.campos[0].inimigos.size() + d.campos[1].inimigos.size())
			for c in d.campos:
				c.eventos.clear()
		v += int(d.vencedor == 0)
		tempos += d.tempo
		ondas.append(d.onda)
		sobra += d.campos[0].chama - d.campos[1].chama
	ondas.sort()
	var k := float(ondas.size())
	print("M %s %s %s duelo %d: venceu %d%% | %d s | onda meio %d (de %d a %d) | sobra %.1f | gente %d" % [a[0], a[1], a[2], n, 100 * v / k, tempos / k, ondas[int(k / 2)], ondas[0], ondas[-1], sobra / k, gente])
	quit()
