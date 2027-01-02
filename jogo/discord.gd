extends Node
## Mostra no perfil do Discord o que a pessoa está jogando ("Duelo 5: Carrasco, onda 3 de 10"). Só no app de PC.
## Fala com o Discord aberto neste computador por um cano do Windows; nada passa pela internet nem pelo nosso servidor.

## Número público do jogo em discord.com/developers/applications (não é senha). Vazio = desligado.
const APP_ID := "1589015779028893797"
const SITE := "https://oveelhafps-bit.github.io/Dark-Fort-Duel/"
const ESPERA := 5.0   # o Discord não gosta de mudança a toda hora

var id := APP_ID
var nomes: Array = range(10).map(func(i): return "discord-ipc-%d" % i)
var ligado := true
var pronto := false
var _cano: FileAccess
var _quer := []        # [linha de cima, linha de baixo, começou em]
var _mandou := []
var _tenta := 0.0
var _falta := 0.0
var _olha := 0.0
var _ouve := false


static func tem() -> bool:
	return OS.has_feature("app_pc") and OS.get_name() == "Windows"


## "desde" é a hora (em segundos) em que isso começou: o Discord mostra há quanto tempo.
func mostra(cima: String, baixo: String, desde: int) -> void:
	_quer = [cima.left(120), baixo.left(120), desde]


func _process(dt: float) -> void:
	if id == "":
		return
	_tenta -= dt
	_falta -= dt
	if _cano == null:
		if ligado and _tenta <= 0.0:
			_tenta = 20.0
			_liga()
		return
	# Ler de um Discord que fechou daria erro a cada vez; por isso só lê logo depois de mandar algo,
	# e de 15 em 15 segundos manda um "oi": se não for entregue, o Discord fechou
	_olha -= dt
	if _olha <= 0.0:
		_olha = 15.0
		if _ouve:
			_ouve = false
			_le()
		else:
			_manda(3, {})
	if _cano == null or not pronto or _falta > 0.0:
		return
	var agora := _quer if ligado else []
	if agora != _mandou:
		_mandou = agora.duplicate()
		_falta = ESPERA
		_manda(1, {"cmd": "SET_ACTIVITY", "args": {"pid": OS.get_process_id(), "activity": _ficha(agora)}, "nonce": str(Time.get_ticks_usec())})


func _ficha(q: Array) -> Variant:
	if q.is_empty():
		return null
	var f := {"details": q[0], "timestamps": {"start": q[2]}, "assets": {"large_image": SITE + "index.icon.png", "large_text": "Dark Fort Duel"},
		"buttons": [{"label": "Jogar", "url": SITE}]}
	if q[1].length() >= 2:
		f.state = q[1]
	return f


## Só abre um cano que já existe: abrir um que não existe faria o Godot criar um, fingindo ser o Discord.
func _liga() -> void:
	var tem_agora := DirAccess.get_files_at("//?/pipe/")
	for n in nomes:
		if tem_agora.has(n):
			_cano = FileAccess.open("pipe://..\\" + n, FileAccess.READ_WRITE)
			if _cano != null:
				pronto = false
				_mandou = []
				_manda(0, {"v": 1, "client_id": id})
				return


func _le() -> void:
	while _cano != null:
		if _cano.get_length() < 8:
			return
		var tipo := _cano.get_32()
		var n := _cano.get_32()
		if n > 65536:
			_larga()
			return
		var d = JSON.parse_string(_cano.get_buffer(n).get_string_from_utf8()) if n > 0 else null
		if tipo == 2:
			_larga()
		elif tipo == 3:
			_manda(4, d)
		elif d is Dictionary and d.get("evt") == "READY":
			pronto = true


func _manda(tipo: int, d: Variant) -> void:
	var b := JSON.stringify(d).to_utf8_buffer()
	var tudo := PackedByteArray()
	tudo.resize(8)
	tudo.encode_u32(0, tipo)
	tudo.encode_u32(4, b.size())
	tudo.append_array(b)
	if _cano.store_buffer(tudo):
		_ouve = true
		_olha = 0.5
	else:
		_larga()


func _larga() -> void:
	_cano = null
	pronto = false
	_tenta = 20.0
