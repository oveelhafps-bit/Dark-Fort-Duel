extends "res://regras/duelo.gd"
## Modo Sem Fim: um castelo, ondas que não acabam e só uma pergunta: até onde você chega?

var _sorte_chefe := RandomNumberGenerator.new()
var _chefes_vem: Array[String] = []
## De quantas em quantas ondas vem um chefe
var cada: int = D.SEMFIM_CHEFE


func _init(qual_mapa := 0, semente := 0) -> void:
	super(qual_mapa)
	modo = "semfim"
	sozinho = true
	crescente = true
	total = 100000
	limite = INF
	_sorte_chefe.seed = semente


func tropa_da_onda(n: int) -> Array:
	return D.onda_semfim(mapa, n)


## O chefe da próxima onda de chefe: sorteado uma vez, nunca o mesmo duas vezes seguidas.
func chefe_de(_lado: int) -> String:
	var qual := maxi(int((onda + cada - 1) / float(cada)) - 1, 0)
	while _chefes_vem.size() <= qual:
		var livres := D.CHEFES.filter(func(x): return _chefes_vem.is_empty() or x != _chefes_vem[-1])
		_chefes_vem.append(livres[_sorte_chefe.randi_range(0, livres.size() - 1)])
	return _chefes_vem[qual]


## O chefe que a tela já pode ir carregando.
func proximo_chefe() -> String:
	var guarda := onda
	onda += 1
	var q := chefe_de(0)
	onda = guarda
	return q


func anda() -> void:
	# A onda que vai entrar já nasce com a dureza dela
	var n := onda + int(onda < total and falta_onda() <= D.PASSO)
	campos[0].dureza = aperto_da_onda(n)
	_passo()


func _passo() -> void:
	super.anda()


## Aqui o peso é uma curva fechada: a vida da tropa se ajusta para cima ou para baixo até bater nela.
func peso_da_onda(n: int) -> float:
	return D.peso_semfim(n)


func chefe_da_onda(n: int) -> String:
	var guarda := onda
	onda = n
	var q := chefe_de(0)
	onda = guarda
	return q


func _em_luta() -> Array:
	return [campos[0]]


func _tem_reliquia(n: int) -> bool:
	return D.SEMFIM_RELIQUIAS.has(n)


func _confere_fim() -> void:
	if campos[0].chama <= 0:
		vencedor = 1
