extends SceneTree
## O módulo do Discord contra um Discord de mentira (testes/discord_falso.js). Rodar: bash testes/roda_discord.sh
const Discord = preload("res://jogo/discord.gd")
var certas := 0
var erradas := 0

func confere(o: String, ok: bool) -> void:
	if ok: certas += 1
	else:
		erradas += 1
		print("FALHA: ", o)

func espera(s: float) -> void:
	await create_timer(s).timeout

func _initialize() -> void:
	var d := Discord.new()
	root.add_child(d)
	d.nomes = ["dfd-nao-existe"]
	d.id = "123"
	await espera(0.5)
	confere("sem Discord aberto não liga", d._cano == null)
	confere("e não cria um cano falso", not DirAccess.get_files_at("//?/pipe/").has("dfd-nao-existe"))
	d.nomes = ["dfd-nao-existe", "dfd-teste"]
	d._tenta = 0.0
	d.mostra("Duelo 5: Carrasco", "Onda 3 de 10", 1000)
	await espera(1.0)
	confere("ligou", d.pronto)
	d.mostra("Duelo 5: Carrasco", "Onda 4 de 10", 1000)
	await espera(1.0)
	confere("espera antes de mudar de novo", d._mandou[1] == "Onda 3 de 10")
	await espera(4.5)
	confere("mudou a onda", d._mandou[1] == "Onda 4 de 10")
	confere("respondeu e segue ligado", d.pronto)
	d.ligado = false
	await espera(5.5)
	confere("desligar limpa o perfil", d._mandou == [])
	await espera(3.0)
	d._olha = 0.0
	await espera(0.3)
	confere("Discord fechado: larga sem travar", d._cano == null)
	print("DISCORD: %d certas, %d erros" % [certas, erradas])
	quit()
