extends RefCounted
## O rival controlado pelo computador. Joga pelas mesmas ordens do jogador
## e só enxerga o próprio campo (menos na hora de soltar o golpe dele).

const D = preload("res://regras/dados.gd")

var duelo_ref: WeakRef
var lado: int
var perfil: Dictionary
var rng := RandomNumberGenerator.new()
var relogio := 1.0
var plano := {}
var envio := -1
var preferidos: Array
## 0 a 1: quantas vezes ele pensa como quem joga bem
var mira := 0.0


func _init(duelo, qual_lado: int, quem: Dictionary, semente: int) -> void:
	duelo_ref = weakref(duelo)
	lado = qual_lado
	perfil = quem
	mira = quem.get("mira", 0.0)
	rng.seed = semente
	var m: Dictionary = D.campo(duelo.mapa, qual_lado)
	preferidos = m.get("preferidos", [])
	if preferidos.is_empty():
		preferidos = _melhores_lugares(m, duelo.campos[lado])


## Do lugar que alcança mais estrada para o que alcança menos.
static func _melhores_lugares(m: Dictionary, c) -> Array:
	var alcanca := []
	for l in m.lugares:
		var n := 0
		for q in c.estradas.size():
			for k in int(c.tamanho(q) / 10.0):
				if c.ponto(k * 10.0, q).distance_to(l) <= 160.0:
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
	if not duelo.oferta[lado].is_empty():
		_reliquia(duelo)
	_constroi(duelo, c)
	_luta(duelo, c)
	_ataca(duelo, c)
	_poder(duelo, c)


## Espera a hora em que o golpe dele dói.
func _poder(duelo, c) -> void:
	if c.poder == "" or c.poder_espera > 0.0:
		return
	var a = duelo.campos[1 - lado]
	var serve := true
	match c.poder:
		"cego", "ferro", "mare", "choro": serve = a.inimigos.size() >= 4
		"machado", "teia": serve = a.heroi.volta <= 0.0 and a.inimigos.size() >= 2
		"gelo": serve = a.inimigos.size() >= 2 and a.torres.any(func(t): return t != null)
		"imposto": serve = a.ouro >= 60
	if serve:
		duelo.manda(lado, {"o": "poder"})


func _reliquia(duelo) -> void:
	duelo.manda(lado, {"o": "reliquia", "qual": rng.randi_range(0, duelo.oferta[lado].size() - 1)})


func _conta(c, tipos: Array) -> int:
	var n := 0
	for t in c.torres:
		if t != null and tipos.has(t.tipo):
			n += 1
	return n


func _novo_plano(duelo, c) -> Dictionary:
	if mira > 0.0 and rng.randf() < mira:
		return _plano_bom(duelo, c)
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
	elif duelo.onda >= 3 and _conta(c, ["arqueiros", "balista", "obelisco"]) < 2:
		tipo = ["balista", "arqueiros", "obelisco"][rng.randi_range(0, 2)]
	elif _conta(c, ["sino"]) == 0:
		tipo = "sino"
	else:
		tipo = ["arqueiros", "braseiro", "balista", "balista", "obelisco", "caldeirao"][rng.randi_range(0, 5)]
	return {"o": "construir", "lugar": livres[0], "tipo": tipo}


## O plano de quem joga bem: um pouco de cada torre e o ouro na melhoria que mais rende.
func _plano_bom(duelo, c) -> Dictionary:
	var livres: Array = preferidos.filter(func(l): return c.torres[l] == null)
	var feitas: int = c.lugares.size() - livres.size()
	var tipo := ""
	if feitas < 6 and not livres.is_empty():
		# Um de cada, voadores antes da onda 5, e balistas para cavaleiros e o Rei
		tipo = ["arqueiros", "braseiro", "arqueiros", "balista", "obelisco" if D.INIMIGOS[duelo.chefe_de(lado)].ar else "sino", "caldeirao"][feitas]
	var melhor := {}
	var valor := 0.0
	for l in preferidos:
		var t = c.torres[l]
		if t == null or t.nivel >= 2:
			continue
		var d: Dictionary = D.TORRES[t.tipo]
		var v: float = (d.dano[t.nivel + 1] / d.espera[t.nivel + 1] - d.dano[t.nivel] / d.espera[t.nivel]) / d.custo[t.nivel + 1]
		v *= {"braseiro": 2.2, "obelisco": 1.8, "caldeirao": 2.5}.get(t.tipo, 1.0)
		if v > valor:
			valor = v
			melhor = {"o": "melhorar", "lugar": l}
	if tipo != "" and (feitas < 4 or melhor.is_empty() or rng.randf() < 0.5):
		return {"o": "construir", "lugar": livres[0], "tipo": tipo}
	if melhor.is_empty() and not livres.is_empty():
		return {"o": "construir", "lugar": livres[0], "tipo": "balista"}
	return melhor


## Quem joga bem escolhe pelo que vem aí e pelo que já tem; os outros, no gosto.
func _caminho(duelo, c, lugar: int) -> int:
	if rng.randf() >= mira:
		return rng.randi_range(0, 1)
	var voa: bool = D.INIMIGOS[duelo.chefe_de(lado)].ar
	match c.torres[lugar].tipo:
		"arqueiros": return 1 if voa and duelo.onda >= 7 else 0
		"balista": return 1 if duelo.onda >= 7 else 0
		"obelisco": return 1 if voa and duelo.onda >= 7 else 0
		"caldeirao": return 1 if duelo.onda <= 5 else 0
		"sino": return 1 if c.chama <= 12 else 0
	return 0


func _constroi(duelo, c) -> void:
	if plano.is_empty():
		plano = _novo_plano(duelo, c)
	if plano.get("o", "") == "melhorar" and not plano.has("caminho"):
		plano.caminho = _caminho(duelo, c, plano.lugar)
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
		duelo.manda(lado, {"o": "muralha", "p": c.ponto(lider.prog + 20.0, lider.rota)})
	# Machucado, recua para se curar; senão, espera o líder um pouco à frente.
	if c.heroi.vida < c.heroi_max() * 0.3:
		duelo.manda(lado, {"o": "mover", "p": c.forte + Vector2(-60, 0)})
	elif lider.prog > c.total * 0.55 and c.heroi.segurando == 0:
		duelo.manda(lado, {"o": "mover", "p": c.ponto(lider.prog + 60.0, lider.rota)})
	elif c.heroi.segurando == 0:
		duelo.manda(lado, {"o": "mover", "p": c.heroi_inicio})


func _ataca(duelo, c) -> void:
	if envio < 0:
		if rng.randf() > perfil.envia * 0.5:
			return
		envio = rng.randi_range(0, 3)
		# Quem joga bem junta almas para os ataques caros
		if mira > 0.0 and rng.randf() < mira:
			envio = 2 if duelo.onda < 5 else 3 - rng.randi_range(0, 1)
	if duelo.manda(lado, {"o": "enviar", "qual": D.CARTAS[duelo.mapa][envio]}):
		envio = -1
