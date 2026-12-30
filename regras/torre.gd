extends "res://regras/semfim.gd"
## Torre dos Reis: os dez reis em sequência. A chama não volta, e cada rei que sai do campo deixa uma relíquia.
## Ondas ímpares são a escolta; as pares trazem o rei do andar.

## Quantos reis já saíram do campo, e quando entra a próxima onda (-1: esperando o rei cair)
var passados := 0
var proxima := D.PRIMEIRA_ONDA
## Quanto quem joga evoluiu (D.evolucao): a tropa cresce junto
var evoluiu := 0.0


func _init(qual_mapa := 0, semente := 0) -> void:
	super(qual_mapa, semente)
	modo = "torre"
	campos[0].preces = [0, 1, 4, 3]
	total = D.RIVAIS_EM_CAMPO.size() * 2


func andar() -> int:
	return clampi(ceili(onda / 2.0), 1, D.RIVAIS_EM_CAMPO.size())


func tropa_da_onda(n: int) -> Array:
	var k := int((n - 1) / 2.0)
	var tropa: Dictionary = D.TROPAS[k]
	if n % 2 == 0:
		return tropa[9]
	return tropa.get(5, tropa.get(2, []))


func chefe_de(_lado: int) -> String:
	return D.RIVAIS_EM_CAMPO[andar() - 1]


func proximo_chefe() -> String:
	return D.RIVAIS_EM_CAMPO[mini(passados, D.RIVAIS_EM_CAMPO.size() - 1)]


func dureza_da_onda(n: int) -> float:
	return D.dureza_torre(clampi(ceili(n / 2.0), 1, 10)) * (1.0 + evoluiu * D.EVOLUI.torre)


## Cada escolta pesa mais que a escolta anterior, e cada rei mais que o rei anterior.
func peso_da_onda(n: int) -> float:
	while _pesos.size() < n:
		var k := _pesos.size() + 1
		_pesos.append(maxf(_peso_cru(k), _pesos[-2] * D.CRESCE if k > 2 else 0.0))
	return _pesos[n - 1]


## O rei do andar ainda está no campo (ou para entrar)?
func esperando() -> bool:
	return proxima < 0.0


func falta_onda() -> float:
	return INF if esperando() else (0.0 if onda >= total else proxima - tempo)


func anda() -> void:
	var antes := onda
	var n := onda + int(onda < total and falta_onda() <= D.PASSO)
	campos[0].dureza = dureza_da_onda(n) * aperto_da_onda(n)
	_passo()
	if onda != antes:
		proxima = tempo + D.TORRE.escolta if onda % 2 == 1 else -1.0
	elif esperando() and not _rei_no_campo():
		passados += 1
		campos[0].ouro += int(D.TORRE.ouro)
		campos[0].eventos.append({"e": "andar", "n": passados, "p": campos[0].forte})
		if vencedor == -1 and passados < D.RIVAIS_EM_CAMPO.size():
			proxima = tempo + D.TORRE.folga
			_oferece()
		else:
			proxima = tempo


func _rei_no_campo() -> bool:
	var c := campos[0]
	return c.inimigos.any(func(e): return D.RIVAIS_EM_CAMPO.has(e.tipo)) or c.fila.any(func(f): return D.RIVAIS_EM_CAMPO.has(f.tipo))


func _tem_reliquia(_n: int) -> bool:
	return false


## Nada aqui devolve a chama.
func _sem_reliquias() -> Array:
	return ["vela"]


func _confere_fim() -> void:
	super()
	if vencedor == -1 and passados >= D.RIVAIS_EM_CAMPO.size() and campos[0].fila.is_empty() and campos[0].inimigos.is_empty():
		vencedor = 0
