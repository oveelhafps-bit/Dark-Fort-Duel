extends Node
## Conversa com o servidor do online (pasta servidor/). Sem endereço, o online nem aparece no menu.

## Endereço do servidor de verdade. Vazio, o online some do jogo.
const SERVIDOR := "https://dark-fort-duel.oveelhafps.workers.dev"
const ESPERA := 12.0

## Os testes apontam para o servidor local; também dá para usar: godot --path . -- --servidor=http://127.0.0.1:8787
static var endereco := SERVIDOR


func _init() -> void:
	if OS.is_debug_build():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--servidor="):
				endereco = a.trim_prefix("--servidor=")


static func tem() -> bool:
	return endereco != ""


## Devolve a resposta com "codigo": 200 deu certo, 0 sem conexão, o resto é recusa do servidor.
func pede(onde: String, dado: Dictionary) -> Dictionary:
	var h := HTTPRequest.new()
	h.timeout = ESPERA
	h.body_size_limit = 200000
	add_child(h)
	var saida := {"codigo": 0}
	if h.request(endereco + onde, ["content-type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(dado)) == OK:
		var r: Array = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS:
			var j := JSON.new()
			if j.parse(r[3].get_string_from_utf8()) == OK and j.data is Dictionary:
				saida = j.data
				saida.codigo = r[1]
	h.queue_free()
	return saida
