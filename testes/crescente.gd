extends SceneTree
## Mostra o peso de cada onda (vida que entra no campo, contando armadura e velocidade) para ver se a dificuldade só sobe.
## Rodar: godot --headless --path . -s res://testes/crescente.gd

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const SemFim = preload("res://regras/semfim.gd")
const Torre = preload("res://regras/torre.gd")


func _init() -> void:
	for n in range(1, 11):
		var r := D.rival_do_duelo(n)
		var d := Duelo.new(r.mapa)
		d.poe_rival(1, r, 1)
		_mostra("duelo %2d" % n, d, 10)
	for m in D.JOGAVEIS:
		_mostra("semfim %d" % m, SemFim.new(m, 1), 40)
	_mostra("torre", Torre.new(0, 1), 20)
	quit()


func _mostra(nome: String, d, ate: int) -> void:
	var t := ""
	var antes := 0.0
	var desce := 0
	var maior := 0.0
	for n in range(1, ate + 1):
		var p: float = d.peso_da_onda(n)
		t += " %.0f%s" % [p, "v" if p <= antes else ""]
		maior = maxf(maior, p / d._peso_cru(n))
		desce += int(p <= antes)
		antes = p
	print("%s: desce %d vezes, vida até %.2f vezes |%s" % [nome, desce, maior, t])
