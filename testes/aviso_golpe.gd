extends "res://testes/fotos_modos.gd"
## O golpe do rival avisado bem na hora em que uma onda começa: o aviso do golpe tem de ficar. Rodar: -s res://testes/aviso_golpe.gd -- C:/pasta x
func _x() -> void:
	cena.comeca(9)
	while cena.duelo.onda < 7 or cena.duelo.falta_onda() > 0.3:
		cena.duelo.anda()
		cena.duelo.campos[0].chama = 20
		cena.duelo.campos[1].chama = 20
		cena.duelo.campos[0].eventos.clear()
	cena.duelo.vencedor = -1
	cena.duelo.oferta[0].clear()  # senão a escolha de relíquia para a luta
	cena.duelo.campos[1].poder_espera = 0.0
	confere("golpe sai", cena.duelo.manda(1, {"o": "poder"}))
	var antes: int = cena.duelo.onda
	for i in 10:
		cena._process(0.1)
	confere("a onda começou", cena.duelo.onda == antes + 1)
	confere("o aviso do golpe ficou: " + cena.aviso, cena.aviso == D.poder(cena.rival.poder).aviso)
	fecha()
