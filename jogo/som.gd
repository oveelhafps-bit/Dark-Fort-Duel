extends Node
## Toca os sons e a música. O mesmo som não repete colado, para a briga não virar chiado.

const VOZES := 10
const VOLUME := {"flecha": -13.0, "espada": -11.0, "morte": -12.0, "fogo": -11.0, "sino": -12.0, "balista": -8.0,
	"toque": -10.0, "nao": -8.0, "constroi": -6.0, "golpe": -2.0, "muralha": -5.0, "onda": -8.0, "rei": -2.0,
	"raio": -13.0, "acido": -13.0, "estouro": -7.0, "dragao": -3.0, "feitico": -4.0, "cura": -14.0}
const ESPERA := {"flecha": 0.09, "espada": 0.12, "morte": 0.10, "fogo": 0.16, "sino": 0.5, "balista": 0.12, "raio": 0.18, "acido": 0.2, "estouro": 0.15, "cura": 0.8, "perdeu_chama": 0.3}

var ligado := true
var volumes := {"musica": 1.0, "efeitos": 1.0, "voz": 1.0}
var _sons := {}
var _vozes: Array[AudioStreamPlayer] = []
var _vez := 0
var _ultimo := {}
## A que está tocando agora; a outra fica parada
var _musica: AudioStreamPlayer
var _musicas := {}
var _voz: AudioStreamPlayer
## Fala marcada para daqui a pouco: [nome, segundos que faltam]
var _vem := []
const MUSICA := {"musica_menu": -3.0, "musica_batalha": -7.0}
const MUDO := -50.0
var _t := 0.0


func _ready() -> void:
	for a in ResourceLoader.list_directory("res://som"):
		if a.ends_with(".wav"):
			_sons[a.get_basename()] = load("res://som/" + a)
	for i in VOZES:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_vozes.append(v)
	for n in ["musica_menu", "musica_batalha"]:
		var m := AudioStreamPlayer.new()
		m.stream = _sons[n]
		m.volume_db = MUDO
		add_child(m)
		_musicas[n] = m
	_musica = _musicas.musica_menu
	_voz = AudioStreamPlayer.new()
	add_child(_voz)
	# No navegador cada som é preparado na primeira vez que toca: faz isso já, para não travar a luta
	if OS.has_feature("web"):
		for n in _sons:
			AudioServer.register_stream_as_sample(_sons[n])


func _process(dt: float) -> void:
	_t += dt
	if not _vem.is_empty():
		_vem[1] -= dt
		if _vem[1] <= 0.0:
			_voz.stream = _sons[_vem[0]]
			_voz.volume_db = linear_to_db(volumes.voz)
			_voz.play()
			_vem = []
	for n in _musicas:
		var m: AudioStreamPlayer = _musicas[n]
		# Uma música some enquanto a outra entra; as duas abaixam para o narrador falar
		var alvo: float = MUDO if m != _musica or volumes.musica <= 0.0 else MUSICA[n] + linear_to_db(volumes.musica) - (7.0 if _voz.playing else 0.0)
		m.volume_db = move_toward(m.volume_db, alvo, dt * (32.0 if m == _musica else 22.0))
		if m != _musica and m.playing and m.volume_db <= MUDO:
			m.stop()


## O narrador. "espera" deixa o estrondo passar antes; fala nova só corta a velha se for mais importante.
func fala(nome: String, espera := 0.0, manda := false) -> void:
	if volumes.voz <= 0.0 or not _sons.has("voz_" + nome) or ((_voz.playing or not _vem.is_empty()) and not manda):
		return
	_voz.stop()
	_vem = ["voz_" + nome, espera]


func cala() -> void:
	_vem = []
	_voz.stop()


## "quais" são os volumes das Opções. Com tudo no zero o som do aparelho fica livre.
func ajusta(quais: Dictionary) -> void:
	volumes = quais
	ligado = quais.values().any(func(v): return v > 0.0)
	AudioServer.set_bus_mute(0, not ligado)
	if volumes.voz <= 0.0:
		cala()
	if ligado and _musica.is_inside_tree() and not _musica.playing:
		_musica.play()


## Uma música para o menu e outra para a luta.
func clima(em_jogo: bool) -> void:
	var qual: AudioStreamPlayer = _musicas["musica_batalha" if em_jogo else "musica_menu"]
	if qual == _musica:
		return
	_musica = qual
	if ligado and not qual.playing:
		qual.volume_db = -30.0
		qual.play()


func toca(nome: String, muda_tom := 0.06) -> void:
	if volumes.efeitos <= 0.0 or not _sons.has(nome) or _t - _ultimo.get(nome, -9.0) < ESPERA.get(nome, 0.04):
		return
	_ultimo[nome] = _t
	var v := _vozes[_vez]
	_vez = (_vez + 1) % VOZES
	v.stream = _sons[nome]
	v.volume_db = VOLUME.get(nome, -5.0) + linear_to_db(volumes.efeitos)
	v.pitch_scale = randf_range(1.0 - muda_tom, 1.0 + muda_tom)
	v.play()
