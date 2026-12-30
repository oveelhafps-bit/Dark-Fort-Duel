extends SceneTree
## Joga partidas inteiras com gente simulada e anota os quadros que demoraram: quando, quanto e o que acontecia.
## Rodar: godot --path . --disable-vsync --resolution 932x430 -s res://testes/engasgo.gd -- [duelo] [nível de qualidade]

const D = preload("res://regras/dados.gd")
const Progresso = preload("res://jogo/progresso.gd")
const Pessoa = preload("res://testes/pessoa.gd")
const Rede = preload("res://jogo/rede.gd")


func _init() -> void:
	_roda()


func _roda() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	Progresso.arquivo = "user://teste_engasgo_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	var cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.progresso.liberado = 11
	cena.reliquias = false
	cena.set_process(false)
	seed(7)
	cena._escolhe(int(a[0]))
	cena.comeca(int(a[0]))
	cena.cena.set_process(false)
	if a.size() > 1:
		cena.cena.alivia(int(a[1]))
	var d = cena.duelo
	d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE.medio, 9)
	var logica := []
	var total := []
	var piores := []
	var antes := Time.get_ticks_usec()
	var mais := 0
	while cena.estado == "jogo" and total.size() < 20000:
		var t0 := Time.get_ticks_usec()
		cena._process(1.0 / 60.0)
		cena.cena._process(1.0 / 60.0)
		var t1 := Time.get_ticks_usec()
		await process_frame
		var t2 := Time.get_ticks_usec()
		var gente: int = d.campos[0].inimigos.size()
		mais = maxi(mais, gente)
		logica.append((t1 - t0) / 1000.0)
		total.append((t2 - t0) / 1000.0)
		piores.append([(t2 - t0) / 1000.0, (t1 - t0) / 1000.0, "%.1f" % d.tempo, d.onda, gente, cena.efeitos.map(func(e): return e.tipo + "%.2f" % e.t)])
	var ordem := total.duplicate()
	ordem.sort()
	var lo := logica.duplicate()
	lo.sort()
	var n := ordem.size()
	print("ENGASGO duelo %s: %d quadros, até %d monstros | quadro: meio %.2f, 99%% %.2f, pior %.2f ms | só código: meio %.2f, 99%% %.2f, pior %.2f" % [a[0], n, mais, ordem[n / 2], ordem[int(n * 0.99)], ordem[-1], lo[n / 2], lo[int(n * 0.99)], lo[-1]])
	piores.sort_custom(func(x, y): return x[0] > y[0])
	for i in 12:
		print("  %.1f ms (código %.1f) aos %s s, onda %d, %d monstros %s" % [piores[i][0], piores[i][1], piores[i][2], piores[i][3], piores[i][4], str(piores[i][5]).left(150)])
	DirAccess.remove_absolute(Progresso.arquivo)
	quit()
