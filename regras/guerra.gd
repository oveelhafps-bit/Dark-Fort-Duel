extends "res://regras/duelo.gd"
## Modo Guerra: os dois castelos no mesmo campo e uma estrada só entre eles.
## Os "inimigos" do campo 0 são a tropa do rival, vindo; os do campo 1 são a sua, indo.
## Quem anda no chão para e briga quando encontra tropa do outro lado.

func _init(qual_mapa := D.MAPA_GUERRA) -> void:
	super(qual_mapa)
	modo = "guerra"
	total = D.GUERRA.ondas
	limite = D.GUERRA.tempo
	# Os dois campos aparecem juntos na tela: ninguém pode ter o mesmo número
	campos[1]._proximo_id = 50001
	for c in campos:
		c.almas = D.GUERRA.almas
		c.dureza = D.GUERRA.dureza


func anda() -> void:
	if vencedor == -1:
		_encontra()
		# Almas e ouro pingam o tempo todo, inteiros
		if onda > 0:
			for c in campos:
				var a: float = D.GUERRA.almas_seg * c.ouro_mult
				c.almas += int(tempo * a) - int((tempo - D.PASSO) * a)
				var o: float = D.GUERRA.ouro_seg * c.ouro_mult
				c.ouro += int(tempo * o) - int((tempo - D.PASSO) * o)
	super()


## A tropa do rival entra nas marchas, mas o chefe só vem na metade e no fim, seja qual for o rival.
func poe_rival(lado: int, quem: Variant, semente: int) -> void:
	super(lado, quem, semente)
	var tem_chefe := func(o: Array) -> bool: return o.any(func(g): return D.CHEFES.has(g[0]))
	for i in total:
		if tem_chefe.call(ondas[i]) or tem_chefe.call(D.ONDAS[mapa][i]):
			ondas[i] = D.ONDAS[mapa][i]


func _briga(e) -> bool:
	return not e.ar and not e.morto and e.tipo != "fantasma"


## Cada um bate no inimigo mais perto. Os golpes saem todos juntos: ninguém leva vantagem por ser o primeiro da lista.
func _encontra() -> void:
	for c in campos:
		for e in c.inimigos:
			e.briga = false
	var golpes := []
	for lado in 2:
		var deles: Array = campos[1 - lado].inimigos.filter(_briga)
		for e in campos[lado].inimigos:
			if not _briga(e):
				continue
			var alvo = null
			var perto: float = D.GUERRA.perto
			if D.CHEFES.has(e.tipo):
				perto *= 1.4
			for x in deles:
				# O chefe é grande: alcança e é alcançado de mais longe
				var q: float = e.pos.distance_to(x.pos) / (1.4 if D.CHEFES.has(x.tipo) else 1.0)
				if q < perto:
					perto = q
					alvo = x
			if alvo != null:
				e.briga = true
				if e.parado <= 0.0:
					golpes.append([1 - lado, alvo, D.INIMIGOS[e.tipo].golpe * D.GUERRA.briga * pow(D.VIDA_POR_ONDA, maxi(onda - 1, 0)) * D.PASSO])
	for g in golpes:
		campos[g[0]].ferir(g[1], g[2], false)


## O seu campeão é sempre o Rei Sem Rosto; o do rival é ele em pessoa.
func chefe_de(lado: int) -> String:
	return "rei" if lado == 1 else super(lado)
