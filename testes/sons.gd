extends SceneTree
## Confere músicas e narrador: qual toca em cada tela e quando ele fala.
## Rodar: godot --path . -s res://testes/sons.gd

const D = preload("res://regras/dados.gd")
const Progresso = preload("res://jogo/progresso.gd")
const Rede = preload("res://jogo/rede.gd")
var erros := 0

func _init() -> void:
	_roda()

func confere(o_que: String, certo: bool) -> void:
	print("certo: " if certo else "ERRO: ", o_que)
	erros += 0 if certo else 1

func _roda() -> void:
	await process_frame
	Progresso.arquivo = "user://teste_sons_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	var c = load("res://jogo/principal.tscn").instantiate()
	root.add_child(c)
	var s = c.som
	for n in D.RIVAIS_EM_CAMPO + ["comeca", "perigo", "vitoria", "derrota"]:
		confere("tem a fala " + n, s._sons.has("voz_" + n))
	for n in s._musicas:
		confere(n + " repete", s._sons[n].loop_mode == AudioStreamWAV.LOOP_FORWARD and s._sons[n].loop_end > 800000)
	await create_timer(1.0).timeout
	confere("menu toca a do menu", s._musicas.musica_menu.playing and not s._musicas.musica_batalha.playing)
	confere("no menu o narrador fica quieto", not s._voz.playing and s._voz.stream == null and s._vem.is_empty())
	c.reliquias = false
	c.comeca(1)
	await create_timer(1.6).timeout
	confere("a luta começa com o narrador", s._voz.playing and s._voz.stream == s._sons.voz_comeca)
	confere("a música abaixa para ele falar", s._musica.volume_db < s.MUSICA.musica_batalha - 3.0)
	await create_timer(3.6).timeout
	confere("na luta só a de batalha", s._musicas.musica_batalha.playing and not s._musicas.musica_menu.playing)
	confere("e volta ao volume dela", is_equal_approx(s._musica.volume_db, s.MUSICA.musica_batalha))
	c.duelo.campos[0].eventos.append({"e": "chefe", "tipo": "escudeiro", "p": c.duelo.campos[0].ponto(60.0)})
	await create_timer(1.5).timeout
	confere("o rei é anunciado", s._voz.playing and s._voz.stream == s._sons.voz_escudeiro)
	c.duelo.campos[0].chama = 5
	s.cala()
	for i in 2:
		c.duelo.campos[0].eventos.append({"e": "chegou", "tipo": "esqueleto", "p": Vector2(800, 300), "dano": 1, "enviado": false})
		await create_timer(1.0).timeout
	confere("avisa a chama fraca", s._voz.stream == s._sons.voz_perigo)
	c.duelo.campos[0].chama = 0
	c.duelo.vencedor = 1
	await create_timer(2.6).timeout
	confere("fim: " + c.estado, c.estado == "fim" and s._voz.stream == s._sons.voz_derrota)
	confere("no fim volta a do menu", s._musica == s._musicas.musica_menu)
	s.ajusta({"musica": 0.0, "efeitos": 0.0, "voz": 0.0})
	s.cala()
	s.fala("vitoria", 0.0, true)
	confere("sem som ele não fala", s._vem.is_empty())
	DirAccess.remove_absolute(Progresso.arquivo)
	print("SONS: %d erros" % erros)
	quit()
