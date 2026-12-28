extends RefCounted
## O rival controlado pelo computador. Joga pelas mesmas ordens do jogador
## e só enxerga o próprio campo.

const D = preload("res://regras/dados.gd")

const PREFERIDOS := [4, 2, 5, 1, 6, 7, 3, 0, 8]

var duelo_ref: WeakRef
var lado: int
var perfil: Dictionary
var rng := RandomNumberGenerator.new()
var relogio := 1.0
var plano := {}
var envio := -1


func _init(duelo, qual_lado: int, nivel: String, semente: int) -> void:
	duelo_ref = weakref(duelo)
	lado = qual_lado
	perfil = D.RIVAIS[nivel]
	rng.seed = semente


func anda(dt: float) -> void:
	relogio -= dt
	if relogio > 0.0:
		return
	relogio = perfil.pensa * rng.randf_range(0.7, 1.3)
	var duelo = duelo_ref.get_ref()
	var c = duelo.campos[lado]
	_constroi(duelo, c)
	_luta(duelo, c)
	_ataca(duelo, c)


func _conta(c, tipos: Array) -> int:
	var n := 0
	for t in c.torres:
		if t != null and tipos.has(t.tipo):
			n += 1
	return n


func _novo_plano(duelo, c) -> Dictionary:
	var livres: Array = PREFERIDOS.filter(func(l): return c.torres[l] == null)
	var melhoraveis: Array = PREFERIDOS.filter(func(l): return c.torres[l] != null and c.torres[l].nivel < 2)
	var feitas: int = D.LUGARES.size() - livres.size()
	if livres.is_empty() or (feitas >= 4 and not melhoraveis.is_empty() and rng.randf() < 0.6):
		if melhoraveis.is_empty():
			return {}
		return {"o": "melhorar", "lugar": melhoraveis[rng.randi_range(0, mini(2, melhoraveis.size() - 1))]}
	var tipo := "arqueiros"
	if feitas == 0:
		tipo = "arqueiros"
	elif feitas == 1:
		tipo = "braseiro"
	elif duelo.onda >= 3 and _conta(c, ["arqueiros", "balista"]) < 2:
		tipo = "balista" if rng.randf() < 0.5 else "arqueiros"
	elif _conta(c, ["sino"]) == 0:
		tipo = "sino"
	else:
		tipo = ["arqueiros", "braseiro", "balista", "balista"][rng.randi_range(0, 3)]
	return {"o": "construir", "lugar": livres[0], "tipo": tipo}


func _constroi(duelo, c) -> void:
	if plano.is_empty():
		plano = _novo_plano(duelo, c)
	if not plano.is_empty() and duelo.manda(lado, plano):
		plano = {}


func _luta(duelo, c) -> void:
	if c.heroi.volta > 0.0:
		return
	var lider = null
	var perto := 0
	for e in c.inimigos:
		if e.ar:
			continue
		if lider == null or e.prog > lider.prog:
			lider = e
		if e.pos.distance_to(c.heroi.pos) <= D.GOLPE.raio:
			perto += 1
	if perto >= 3 or (perto > 0 and c.chama <= 8):
		duelo.manda(lado, {"o": "golpe"})
	if lider == null:
		return
	if c.inimigos.size() >= 5 and lider.prog > c.total * 0.3:
		duelo.manda(lado, {"o": "muralha", "p": c.ponto(lider.prog + 20.0)})
	# Machucado, recua para se curar; senão, espera o líder um pouco à frente.
	if c.heroi.vida < D.HEROI.vida * 0.3:
		duelo.manda(lado, {"o": "mover", "p": D.FORTE + Vector2(-60, 0)})
	elif lider.prog > c.total * 0.55 and c.heroi.segurando == 0:
		duelo.manda(lado, {"o": "mover", "p": c.ponto(lider.prog + 60.0)})
	elif c.heroi.segurando == 0:
		duelo.manda(lado, {"o": "mover", "p": D.HEROI_INICIO})


func _ataca(duelo, c) -> void:
	if envio < 0:
		if rng.randf() > perfil.envia * 0.5:
			return
		envio = rng.randi_range(0, D.ENVIOS.size() - 1)
	if duelo.manda(lado, {"o": "enviar", "qual": envio}):
		envio = -1
