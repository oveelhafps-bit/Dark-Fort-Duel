extends SceneTree
## Os itens novos da Forja contra os antigos: mesma quantidade de níveis, mesmos reis. Rodar: bash testes/roda_forja.sh [pessoas por processo]
## Argumentos: perfil semente jeito(velha|nova|tudo|nome do item|mais_<item>) níveis pessoas rei,rei

const D = preload("res://regras/dados.gd")
const Duelo = preload("res://regras/duelo.gd")
const Pessoa = preload("res://testes/pessoa.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = D.FORJA.map(func(f): return f.id)
	if a[2] == "velha":
		ids = ids.slice(0, D.FORJA_PAGINA)
	elif a[2] == "nova":
		ids = ids.slice(D.FORJA_PAGINA)
	elif a[2] != "tudo":
		ids = [a[2].trim_prefix("mais_")]
	# "foca": enche um item até o 10 antes de passar ao próximo, para ter os poderes dourados cedo
	var foca: bool = a[2] == "foca"
	if foca:
		ids = ["arqueiros", "forte", "heroi", "braseiro", "engrenagem", "balista", "saque", "obelisco"]
	for texto in a[5].split(","):
		var n := int(texto)
		for s in int(a[4]):
			var semente := int(a[1]) * 7919 + n * 101 + s
			var forja := {}
			for i in mini(int(a[3]), ids.size() * D.FORJA_MAX):
				forja[ids[i % ids.size()]] = forja.get(ids[i % ids.size()], 0) + 1
			if foca:
				forja = {}
				for i in int(a[3]):
					forja[ids[int(i / 10.0)]] = i % 10 + 1
			if a[2].begins_with("mais_"):
				# 47 níveis nos itens velhos (o comum no rei 20) e mais estes
				for i in 47:
					forja[D.FORJA[i % D.FORJA_PAGINA].id] = forja.get(D.FORJA[i % D.FORJA_PAGINA].id, 0) + 1
			var nivel := mini(1 + int(n * 0.55), 10)
			var d := Duelo.new(D.mapa_do_duelo(n))
			var c = d.campos[0]
			c.poe_forja(forja)
			c.poe_heroi(D.ORDEM_HEROIS[s % 3])
			c.poe_treino(nivel, [s % 2, s % 2, s % 2])
			c.poe_build(D.BUILDS[int(s / 3.0) % 3], 1 if s % 2 else 0, "caca")
			d.rivais[0] = Pessoa.new(d, 0, Pessoa.GENTE[a[0]], semente * 2)
			d.poe_rival(1, D.rival_do_duelo(n, D.evolucao(forja, nivel, true)), semente * 2 + 1)
			d.crescente = true
			d.liga_reliquias(true, n >= D.RELIQUIA_RIVAL, semente)
			while d.vencedor == -1:
				d.anda()
				c.eventos.clear()
				d.campos[1].eventos.clear()
			print("L %s %s %d %d" % [a[2], a[3], n, int(d.vencedor == 0)])
	quit()
