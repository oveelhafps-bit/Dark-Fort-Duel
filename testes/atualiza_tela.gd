extends "res://testes/fotos_modos.gd"
## O botão de atualizar no menu, em cada fase, sem baixar nada. Rodar: --resolution 1920x1080 -s res://testes/atualiza_tela.gd -- C:/pasta x
class Falso extends "res://jogo/atualiza.gd":
	var quanto := 0.43
	func _ready() -> void: pass
	func _process(_dt: float) -> void: pass
	func parte() -> float: return quanto if fase == "baixando" else 1.0
	func abre() -> void: fase = "abrindo"

func _x() -> void:
	cena.no_app = true
	cena.progresso.cinzas = 340
	cena.progresso.conta = {"id": "x", "chave": "x", "login": "teste", "versao": 1, "sujo": false}
	var a := Falso.new()
	cena.add_child(a)
	cena.atualiza = a
	for f in ["tem", "baixando"]:
		a.fase = f
		for i in 30:
			await process_frame
		confere(f + " mostra o botão: " + cena.convite, cena.R_APP.size.x > 0.0 and cena.convite == {"tem": "Atualizar", "baixando": "Baixando 43%"}[f])
		await foto("atu_" + f)
	# No meio da luta ele espera; de volta ao menu, troca
	cena.comeca(1)
	a.fase = "pronto"
	for i in 10:
		await process_frame
	confere("na luta não troca", a.fase == "pronto")
	cena.estado = "menu"
	for i in 10:
		await process_frame
	confere("no menu troca", a.fase == "abrindo")
	await foto("atu_abrindo")
	await toca(cena.R_LUTAR.get_center())
	confere("trocando, o clique não faz nada", cena.estado == "menu")
	fecha()
