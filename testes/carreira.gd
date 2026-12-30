extends SceneTree
## Pessoas simuladas sobem a escada de duelos, gastando as cinzas na forja.
## Para cada duelo mostra: quantos ganham de primeira, quantas partidas ele custa em média,
## quantas pessoas travam (LIMITE derrotas seguidas) e a sobra de chama de quem vence.
## Rodar: godot --headless --path . -s res://testes/carreira.gd -- perfil quantos_duelos primeira_semente quantas_pessoas
## Todos os perfis de uma vez: bash testes/roda_carreira.sh

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")

const Pessoa = preload("res://testes/pessoa.gd")

const LIMITE := 12

## Para comparar: sem relíquias, ou o rival com elas a partir de outro duelo (quinto e sexto argumentos)
var a_seco := false
var rival_de := D.RELIQUIA_RIVAL
## ANTIGO=1 mede o rival que não cresce com quem joga
var antigo := OS.has_environment("ANTIGO")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var quem: String = a[0] if a.size() > 0 else "medio"
	var ate := int(a[1]) if a.size() > 1 else 10
	var de := int(a[2]) if a.size() > 2 else 0
	var pessoas := int(a[3]) if a.size() > 3 else 4
	if a.size() > 4:
		rival_de = int(a[4])
		a_seco = rival_de < 0
	for s in range(de, de + pessoas):
		_sobe(quem, ate, s)
	quit()


## Uma linha por duelo: L perfil duelo partidas venceu_de_primeira travou chama_que_sobrou niveis_da_forja segundos
func _sobe(quem: String, ate: int, semente: int) -> void:
	var forja := {}
	var cinzas := 0
	var treino := {"guardiao": 0, "arqueira": 0, "mago": 0}
	var teimoso := semente % 3
	var total := 0
	for n in range(1, ate + 1):
		var vezes := 0
		var niveis := 0
		for f in forja:
			niveis += forja[f]
		var d: Duelo
		while vezes < LIMITE:
			vezes += 1
			total += 1
			d = Duelo.new(D.mapa_do_duelo(n))
			d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE[quem], semente * 10007 + total * 2)
			# O herói preferido assim que abre; três jeitos de escolher torres
			var h: String = D.ORDEM_HEROIS[teimoso if n > 4 else 0]
			var nivel: int = D.treino_nivel(treino[h])[0]
			var c = d.campos[0]
			c.poe_forja(forja)
			c.poe_heroi(h)
			c.poe_treino(nivel, [semente % 2, semente % 2, semente % 2])
			if n > D.BUILD_DUELO:
				c.poe_build(D.BUILDS[int(semente / 3.0) % 3], 1 if n > 5 and semente % 2 else 0, "caca")
			d.poe_rival(1, D.rival_do_duelo(n, D.evolucao(forja, nivel, n > D.BUILD_DUELO) if not antigo else -1.0), semente * 10007 + total * 2 + 1)
			if not a_seco:
				d.liga_reliquias(true, n >= rival_de, semente * 10007 + total)
			d.crescente = true
			while d.vencedor == -1:
				d.anda()
			cinzas += D.premio(n, d.vencedor, d.onda)
			treino[h] += D.treino_premio(mini(d.onda, 40), d.vencedor == 0)
			# Gasta sempre no que está mais baixo
			while true:
				var menor := ""
				for f in D.FORJA:
					if forja.get(f.id, 0) < D.FORJA_MAX and (menor == "" or forja.get(f.id, 0) < forja.get(menor, 0)):
						menor = f.id
				if menor == "" or cinzas < D.forja_custo(forja.get(menor, 0)):
					break
				cinzas -= D.forja_custo(forja.get(menor, 0))
				forja[menor] = forja.get(menor, 0) + 1
			if d.vencedor == 0:
				break
		var venceu := d.vencedor == 0
		print("L %s %d %d %d %d %d %d %d" % [quem, n, vezes, int(venceu and vezes == 1), int(not venceu), d.campos[0].chama, niveis, int(d.tempo)])
