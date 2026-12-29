extends RefCounted
## O rival controlado pelo computador. Joga pelas mesmas ordens do jogador
## e só enxerga o próprio campo.

const D = preload("res://regras/dados.gd")

var duelo_ref: WeakRef
var lado: int
var perfil: Dictionary
var rng := RandomNumberGenerator.new()
var relogio := 1.0
var plano := {}
var envio := -1
var preferidos: Array


func _init(duelo, qual_lado: int, quem: Dictionary, semente: int) -> void:
	duelo_ref = weakref(duelo)
	lado = qual_lado
	perfil = quem
	rng.seed = semente
	var m: Dictionary = D.MAPAS[duelo.mapa]
	preferidos = m.get("preferidos", [])
	if preferidos.is_empty():
		preferidos = _melhores_lugares(m, duelo.campos[lado])


## Do lugar que alcança mais estrada para o que alcança menos.
static func _melhores_lugares(m: Dictionary, c) -> Array:
	var alcanca := []
	for l in m.lugares:
		var n := 0
		for k in int(c.total / 10.0):
			if c.ponto(k * 10.0).distance_to(l) <= 160.0:
				n += 1
		alcanca.append(n)
	var ordem := range(alcanca.size())
	ordem.sort_custom(func(a, b): return a < b if alcanca[a] == alcanca[b] else alcanca[a] > alcanca[b])
	return ordem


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
	var livres: Array = preferidos.filter(func(l): return c.torres[l] == null)
	var melhoraveis: Array = preferidos.filter(func(l): return c.torres[l] != null and c.torres[l].nivel < 2)
	var feitas: int = c.lugares.size() - livres.size()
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
	if c.heroi.vida < c.heroi_max() * 0.3:
		duelo.manda(lado, {"o": "mover", "p": c.forte + Vector2(-60, 0)})
	elif lider.prog > c.total * 0.55 and c.heroi.segurando == 0:
		duelo.manda(lado, {"o": "mover", "p": c.ponto(lider.prog + 60.0)})
	elif c.heroi.segurando == 0:
		duelo.manda(lado, {"o": "mover", "p": c.heroi_inicio})


func _ataca(duelo, c) -> void:
	if envio < 0:
		if rng.randf() > perfil.envia * 0.5:
			return
		envio = rng.randi_range(0, D.ENVIOS.size() - 1)
	if duelo.manda(lado, {"o": "enviar", "qual": envio}):
		envio = -1
