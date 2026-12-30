extends "res://regras/rival.gd"
## Jogador simulado para medir a dificuldade. Diferente do rival do jogo, erra (ou acerta) como gente:
##  novato: constrói em qualquer lugar, quase não mexe o Guardião, esquece os poderes e quase não ataca
##  medio:  escolhe lugar razoável, usa os poderes com atraso, ataca quando lembra
##  bom:    lê a próxima onda, melhora as torres certas e junta almas para atacar na pior hora do rival

const GENTE := {
	"novato": {"pensa": 5.0, "ouro": 1.0, "envia": 0.15, "erra": 0.8, "poder": 0.25, "esperto": false},
	"medio": {"pensa": 2.6, "ouro": 1.0, "envia": 0.5, "erra": 0.35, "poder": 0.7, "esperto": false},
	"bom": {"pensa": 1.1, "ouro": 1.0, "envia": 1.0, "erra": 0.0, "poder": 1.0, "esperto": true},
}


func _novo_plano(duelo, c) -> Dictionary:
	if perfil.esperto:
		return _permitido(c, _plano_bom(duelo, c))
	var p := _permitido(c, super(duelo, c))
	if p.get("o", "") == "construir" and rng.randf() < perfil.erra:
		var livres: Array = preferidos.filter(func(l): return c.torres[l] == null)
		p.lugar = livres[rng.randi_range(0, livres.size() - 1)]
		# Quem lê a dica "acerta voador" ainda compra arqueiros; o resto é no gosto
		if c.ouro < D.OURO and rng.randf() < 0.5:
			p.tipo = D.ORDEM_TORRES[rng.randi_range(0, D.ORDEM_TORRES.size() - 1)]
			p = _permitido(c, p)
	return p


## Desafio do Dia e Build: torre que não pode vira a que menos tem, das que pode (voador primeiro).
func _permitido(c, p: Dictionary) -> Dictionary:
	if p.get("o", "") == "construir" and not c.pode_torre(p.tipo):
		var pode: Array = D.ORDEM_TORRES.filter(func(x): return c.pode_torre(x))
		if D.TORRES[p.tipo].ar and pode.any(func(x): return D.TORRES[x].ar):
			pode = pode.filter(func(x): return D.TORRES[x].ar)
		pode.sort_custom(func(a, b): return _conta(c, [a]) < _conta(c, [b]) if _conta(c, [a]) != _conta(c, [b]) else D.ORDEM_TORRES.find(a) < D.ORDEM_TORRES.find(b))
		p.tipo = pode[0]
	return p


## Quem joga bem pega a que mais ajuda; os outros, a que acham bonita.
func _reliquia(duelo) -> void:
	if not perfil.esperto:
		super(duelo)
		return
	var qual := 0
	for id in ["tambor", "ossos", "olho", "geada", "moeda", "flecha", "reis", "almas", "furia", "vela", "sede", "renasce"]:
		if duelo.oferta[lado].has(id):
			qual = duelo.oferta[lado].find(id)
			break
	duelo.manda(lado, {"o": "reliquia", "qual": qual})


func _luta(duelo, c) -> void:
	if rng.randf() < perfil.poder:
		super(duelo, c)


func _ataca(duelo, c) -> void:
	if duelo.sozinho:
		# Vela se a chama está baixa, Ira no aperto, senão ouro
		if rng.randf() < perfil.poder:
			var qual := 2 if c.chama <= 12 else (3 if c.inimigos.size() >= 10 else (1 if c.inimigos.size() >= 6 else 0))
			duelo.manda(lado, {"o": "prece", "qual": c.preces[qual]})
		return
	if not perfil.esperto:
		super(duelo, c)
		return
	if envio < 0:
		# Junta para os caros, que o rival mata com mais dificuldade
		# Na Guerra a tropa briga no caminho: vale mais mandar muita gente barata do que juntar
		envio = rng.randi_range(0, 2) if duelo.modo == "guerra" else (2 if duelo.onda < 5 else 3 - rng.randi_range(0, 1))
	if duelo.manda(lado, {"o": "enviar", "qual": D.CARTAS[duelo.mapa][envio]}):
		envio = -1
