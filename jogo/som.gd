extends Node
## Toca os sons e a música. O mesmo som não repete colado, para a briga não virar chiado.

const VOZES := 10
const VOLUME := {"flecha": -13.0, "espada": -11.0, "morte": -12.0, "fogo": -11.0, "sino": -12.0, "balista": -8.0,
	"toque": -10.0, "nao": -8.0, "constroi": -6.0, "golpe": -2.0, "muralha": -5.0, "onda": -8.0, "rei": -2.0,
	"raio": -13.0, "acido": -13.0, "estouro": -7.0, "dragao": -3.0, "feitico": -4.0, "cura": -14.0}
const ESPERA := {"flecha": 0.09, "espada": 0.12, "morte": 0.10, "fogo": 0.16, "sino": 0.5, "balista": 0.12, "raio": 0.18, "acido": 0.2, "estouro": 0.15, "cura": 0.8, "perdeu_chama": 0.3}

var ligado := true
var _sons := {}
var _vozes: Array[AudioStreamPlayer] = []
var _vez := 0
var _ultimo := {}
var _musica: AudioStreamPlayer
var _t := 0.0


func _ready() -> void:
	for a in ResourceLoader.list_directory("res://som"):
		if a.ends_with(".wav"):
			_sons[a.get_basename()] = load("res://som/" + a)
	for i in VOZES:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_vozes.append(v)
	_musica = AudioStreamPlayer.new()
	_musica.stream = _sons.get("musica")
	_musica.volume_db = -14.0
	add_child(_musica)


func _process(dt: float) -> void:
	_t += dt


func liga(sim: bool) -> void:
	ligado = sim
	AudioServer.set_bus_mute(0, not sim)
	if sim and _musica.is_inside_tree() and not _musica.playing:
		_musica.play()


## Música baixa no menu e mais presente na partida.
func clima(em_jogo: bool) -> void:
	var alvo := -11.0 if em_jogo else -15.0
	_musica.volume_db = move_toward(_musica.volume_db, alvo, 0.1)


func toca(nome: String, muda_tom := 0.06) -> void:
	if not ligado or not _sons.has(nome) or _t - _ultimo.get(nome, -9.0) < ESPERA.get(nome, 0.04):
		return
	_ultimo[nome] = _t
	var v := _vozes[_vez]
	_vez = (_vez + 1) % VOZES
	v.stream = _sons[nome]
	v.volume_db = VOLUME.get(nome, -5.0)
	v.pitch_scale = randf_range(1.0 - muda_tom, 1.0 + muda_tom)
	v.play()
