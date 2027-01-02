extends Node
## Atualização por dentro do app de PC, sem instalador.
## O site diz a versão mais nova (versao_pc.json). Só o pacote do jogo (.pck) é baixado, conferido e posto com uma cópia do
## programa numa pasta ao lado ("novo"). A versão nova abre por cima, avisa que apareceu, e só aí a antiga fecha.
## Depois a nova troca o pacote da pasta principal, para o atalho de sempre abrir nela.

const SITE := "https://oveelhafps-bit.github.io/Dark-Fort-Duel/"
const PROGRAMA := "DarkFortDuel.exe"
const PACOTE := "DarkFortDuel.pck"
const SINAL := "aberto.txt"
const DE_QUANTO := 900.0
const PASTAS := ["novo", "novo2"]

## "" nada novo; "tem"; "baixando"; "conferindo"; "pronto"; "abrindo"; "instalador" (mudou o motor: só o instalador serve)
var fase := ""
var erro := ""
var info := {}
var _h: HTTPRequest
var _falta := 0.0
var _espera := 0.0


static func aqui() -> String:
	return OS.get_executable_path().get_base_dir()


## A pasta do atalho, mesmo quando esta versão está rodando da pasta "novo".
static func principal() -> String:
	var a := aqui()
	return a.get_base_dir() if a.get_file() in PASTAS else a


## Onde montar a próxima: nunca a pasta de onde se está rodando.
static func proxima() -> String:
	return principal().path_join("novo2" if aqui().get_file() == "novo" else "novo")


static func minha() -> int:
	return int(str(ProjectSettings.get_setting("application/config/version", "0")))


static func motor() -> String:
	var v := Engine.get_version_info()
	return "%d.%d" % [v.major, v.minor] + (".%d" % v.patch if v.patch > 0 else "")


## O aviso do site serve? Devolve {} se faltar algo, se o nome for estranho ou se não for mais novo que "daqui".
static func le(texto: String, daqui: int) -> Dictionary:
	var j := JSON.new()
	if j.parse(texto) != OK or not j.data is Dictionary:
		return {}
	var d: Dictionary = j.data
	for k in ["versao", "tamanho"]:
		if not (d.get(k) is float or d.get(k) is int):
			return {}
	if not (d.get("pacote") is String and d.get("soma") is String and d.get("motor") is String):
		return {}
	if int(d.versao) <= daqui or daqui <= 0 or d.pacote != "DarkFortDuel-%d.pck" % int(d.versao):
		return {}
	if d.soma.length() != 64 or not d.soma.is_valid_hex_number() or d.tamanho < 1000 or d.tamanho > 1e9:
		return {}
	return {"versao": int(d.versao), "tamanho": int(d.tamanho), "pacote": d.pacote, "soma": d.soma.to_lower(), "motor": d.motor}


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--atualizado"):
		_assume()
	else:
		_limpa()


func _process(dt: float) -> void:
	_falta -= dt
	if _falta <= 0.0 and fase in ["", "tem"]:
		_falta = DE_QUANTO
		_procura()
	if fase == "abrindo":
		_espera += dt
		if FileAccess.file_exists(principal().path_join(SINAL)):
			get_tree().quit()
		elif _espera > 40.0:
			fase = "tem"
			erro = "A versão nova não abriu. Tente de novo."


func _procura() -> void:
	var h := HTTPRequest.new()
	h.timeout = 10.0
	h.body_size_limit = 5000
	add_child(h)
	if h.request(SITE + "versao_pc.json?v=%d" % int(Time.get_unix_time_from_system())) == OK:
		var r: Array = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 and fase in ["", "tem"]:
			var d := le(r[3].get_string_from_utf8(), minha())
			if not d.is_empty():
				info = d
				fase = "tem" if d.motor == motor() else "instalador"
	h.queue_free()


## De 0 a 1
func parte() -> float:
	if fase == "baixando" and _h:
		return clampf(_h.get_downloaded_bytes() / float(info.tamanho), 0.0, 1.0)
	return 0.0 if fase in ["", "tem", "instalador"] else 1.0


func baixa() -> void:
	if fase != "tem":
		return
	erro = ""
	var pasta := proxima()
	if DirAccess.make_dir_recursive_absolute(pasta) != OK:
		fase = "instalador"
		return
	var destino := pasta.path_join(PACOTE)
	fase = "conferindo"
	# Já tinha baixado antes e não chegou a abrir?
	if not await _confere(destino):
		fase = "baixando"
		_h = HTTPRequest.new()
		_h.use_threads = true
		_h.accept_gzip = false  # senão a porcentagem não bate
		_h.download_file = destino
		_h.body_size_limit = info.tamanho + 1000
		add_child(_h)
		var certo := false
		if _h.request(SITE + info.pacote) == OK:
			var r: Array = await _h.request_completed
			certo = r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200
		_h.queue_free()
		_h = null
		fase = "conferindo"
		if not certo or not await _confere(destino):
			DirAccess.remove_absolute(destino)
			erro = "Não deu para baixar. Tente de novo daqui a pouco."
			fase = "tem"
			_falta = 5.0  # o site pode ter acabado de trocar de versão
			return
	var programa := pasta.path_join(PROGRAMA)
	if await _em_segundo_plano(func(): return DirAccess.copy_absolute(OS.get_executable_path(), programa)) != OK:
		erro = "Não deu para preparar a versão nova. Tem espaço no disco?"
		fase = "tem"
		return
	fase = "pronto"


## Abre a nova por cima. A antiga só fecha quando a nova já está na tela.
func abre() -> void:
	if fase != "pronto":
		return
	erro = ""
	DirAccess.remove_absolute(principal().path_join(SINAL))
	var args := ["--", "--atualizado"]
	if DisplayServer.window_get_mode() not in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]:
		var p := DisplayServer.window_get_position()
		var s := DisplayServer.window_get_size()
		args.append("--janela=%d,%d,%d,%d" % [p.x, p.y, s.x, s.y])
	_espera = 0.0
	if OS.create_process(proxima().path_join(PROGRAMA), args) <= 0:
		erro = "A versão nova não abriu. Tente de novo."
		fase = "tem"
		return
	fase = "abrindo"


func _em_segundo_plano(f: Callable) -> Variant:
	var fio := Thread.new()
	fio.start(f)
	while fio.is_alive():
		await get_tree().process_frame
	return fio.wait_to_finish()


func _confere(arquivo: String) -> bool:
	if not FileAccess.file_exists(arquivo):
		return false
	var soma = await _em_segundo_plano(func(): return FileAccess.get_sha256(arquivo))
	return soma == info.soma


## Esta é a versão nova, recém-aberta pela antiga.
func _assume() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--janela="):
			var n := a.trim_prefix("--janela=").split_floats(",")
			if n.size() == 4:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_size(Vector2i(int(n[2]), int(n[3])))
				DisplayServer.window_set_position(Vector2i(int(n[0]), int(n[1])))
	if aqui() == principal():
		return
	# Só avisa depois de o menu estar desenhado
	for i in 12:
		await get_tree().process_frame
	var f := FileAccess.open(principal().path_join(SINAL), FileAccess.WRITE)
	if f:
		f.store_string(str(minha()))
		f.close()
	for vez in 5:
		await get_tree().create_timer(3.0).timeout
		if await _em_segundo_plano(_troca):
			return


## Copia para o lado e só então troca: se o PC desligar no meio, a versão de antes continua inteira.
static func _troca() -> bool:
	var certo := principal().path_join(PACOTE)
	var meio := certo + ".novo"
	if DirAccess.copy_absolute(aqui().path_join(PACOTE), meio) != OK:
		return false
	if FileAccess.get_sha256(meio) != FileAccess.get_sha256(aqui().path_join(PACOTE)):
		DirAccess.remove_absolute(meio)
		return false
	return DirAccess.rename_absolute(meio, certo) == OK


## Aberta pelo atalho: tira as sobras da última atualização. Só arquivos que este programa cria.
func _limpa() -> void:
	if aqui() != principal():
		return
	for p in PASTAS:
		var pasta := principal().path_join(p)
		if DirAccess.dir_exists_absolute(pasta):
			DirAccess.remove_absolute(pasta.path_join(PROGRAMA))
			DirAccess.remove_absolute(pasta.path_join(PACOTE))
			DirAccess.remove_absolute(pasta)
	for a in [SINAL, PACOTE + ".novo"]:
		if FileAccess.file_exists(principal().path_join(a)):
			DirAccess.remove_absolute(principal().path_join(a))
