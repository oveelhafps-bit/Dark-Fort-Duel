extends SceneTree
## Transforma as esculturas (testes/barro/*.bin, de esculpe.js) em malhas do jogo, em duas versões:
## "_p" para perto (ícones e poses) e a normal, enxuta, para a partida.
## Rodar: godot --headless --path . -s res://testes/faz_bonecos.gd  (-- pedra faz só os que começam assim)

const PASTA := "res://arte/cena/bonecos/"
## Triângulos por peça na partida; a versão "_l" (celular) tem metade disso
const ALVO := {"esqueleto_corpo": 1300, "esqueleto_cabeca": 700, "esqueleto_braco": 380, "esqueleto_bracoe": 420, "esqueleto_coxa": 110, "esqueleto_canela": 160,
	"cavaleiro_corpo": 1900, "cavaleiro_cabeca": 1200, "cavaleiro_braco": 450, "cavaleiro_bracoe": 450, "cavaleiro_coxa": 150, "cavaleiro_canela": 200,
	"coveiro_corpo": 2000, "coveiro_cabeca": 1700, "coveiro_braco": 500, "coveiro_bracoe": 600,
	"cao_corpo": 2300, "cao_pata": 220, "cao_patat": 260, "corvo_corpo": 1500, "corvo_asa": 500, "esqueleto_cabeca2": 700, "esqueleto_cabeca3": 750, "esqueleto_braco2": 420, "esqueleto_bracoe2": 380, "cavaleiro_cabeca2": 750,
	"inchado_corpo": 2800, "inchado_cabeca": 700, "inchado_braco": 650, "inchado_bracoe": 450, "inchado_coxa": 110, "inchado_canela": 200,
	"fantasma_corpo": 1300, "fantasma_cabeca": 1700, "fantasma_braco": 420, "fantasma_bracoe": 420, "bruxa_corpo": 1500, "bruxa_cabeca": 1700, "bruxa_braco": 600, "bruxa_bracoe": 450,
	"estaca_0": 420, "coroa_0": 700, "dragao_corpo": 5000, "dragao_asa": 1800,
	"arqueira_corpo": 4200, "arqueira_cabeca": 2600, "arqueira_braco": 900, "arqueira_bracoe": 1300, "arqueira_coxa": 200, "arqueira_canela": 260,
	"mago_corpo": 4200, "heroi_cabeca": 3000, "mago_cabeca": 2200, "mago_braco": 1300, "mago_bracoe": 900,
	"heroi_braco2": 1500, "heroi_bracoe2": 1500, "arqueira_braco2": 700, "arqueira_bracoe2": 1500, "arqueira_braco3": 900, "arqueira_bracoe3": 900, "mago_braco2": 1500, "mago_bracoe2": 1300,
	"coluna_0": 1700, "coluna_1": 1500, "tumba_0": 1300, "poste_0": 900, "barril_0": 900, "barco_0": 3000, "ponte_0": 3400}

const RIVAIS := ["escudeiro", "monge", "barao", "irmas", "carrasco", "rainha", "bispo", "senhor", "viuva", "afogado"]
## Só um deles por partida: podem ser mais caprichados que a tropa
const RIVAL := {"corpo": 9000, "cabeca": 4600, "braco": 2600, "bracoe": 2400, "coxa": 500, "canela": 700}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var total := 0
	for arq in DirAccess.get_files_at("res://testes/barro"):
		var so := OS.get_cmdline_user_args()
		if not arq.ends_with(".bin") or (so.size() > 0 and not Array(so).any(func(x): return arq.begins_with(x))):
			continue
		var nome := arq.get_basename()
		var tudo := _le("res://testes/barro/" + arq)
		var v: PackedVector3Array = tudo[0]
		var n: PackedVector3Array = tudo[1]
		var c: PackedColorArray = tudo[2]
		var uv: PackedVector2Array = tudo[3]
		var uv2: PackedVector2Array = tudo[4]
		var cus: PackedByteArray = tudo[5]
		var idx: PackedInt32Array = tudo[6]
		var nv := v.size()
		var ni := idx.size()
		var cheia := _monta(v, n, c, uv, uv2, cus, idx)
		_grava(cheia, nome + "_p")
		var torre: bool = nome.get_slice("_", 0) in ["arqueiros", "braseiro", "sino", "balista", "obelisco", "caldeirao", "forte", "circulo", "seca", "lapide", "cruz", "pedra"]
		var alvo: int = ({"forte_0": 13000, "forte_1": 15000, "forte_2": 14000, "circulo": 2600, "seca": 2400}.get(nome, 2600 if "_peca" in nome else 1500 if nome.get_slice("_", 0) in ["lapide", "cruz", "pedra"] else 9000)) if torre else (RIVAL[nome.get_slice("_", 1)] if nome.get_slice("_", 0) in RIVAIS else ALVO.get(nome, mini(ni / 3 / 5, 5200)))
		var magra := _enxuga(v, n, c, uv, uv2, cus, idx, alvo)
		total += magra.surface_get_array_index_len(0) / 3
		print("%-20s %6d -> %5d" % [nome, ni / 3, magra.surface_get_array_index_len(0) / 3])
		_grava(magra, nome)
		var leve := _celular(nome, LEVE.get(nome.get_slice("_", 0), 900 if "_peca" in nome else 3600) if torre else maxi(alvo / 2, 90))
		_grava(_monta.callv(leve), nome + "_l")
		if nome in ["corvo_asa", "dragao_asa"]:
			# A outra asa é um espelho de verdade (escala negativa viraria a malha do avesso)
			for i in nv:
				v[i].x = -v[i].x
				n[i].x = -n[i].x
			for i in range(0, ni, 3):
				var g := idx[i]
				idx[i] = idx[i + 1]
				idx[i + 1] = g
			_grava(_monta(v, n, c, uv, uv2, cus, idx), nome + "e_p")
			_grava(_enxuga(v, n, c, uv, uv2, cus, idx, alvo), nome + "e")
			for i in leve[0].size():
				leve[0][i].x = -leve[0][i].x
				leve[1][i].x = -leve[1][i].x
			for i in range(0, leve[6].size(), 3):
				var g: int = leve[6][i]
				leve[6][i] = leve[6][i + 1]
				leve[6][i + 1] = g
			_grava(_monta.callv(leve), nome + "e_l")
	print("BONECOS: %d triângulos na partida (um de cada)" % total)
	quit()


## Triângulos da versão de celular do que é de pedra; torre leva 3600, peça 900 e personagem metade da normal
const LEVE := {"pedra": 170, "circulo": 1000, "lapide": 500, "cruz": 500, "forte": 6500, "seca": 700}

## Versão de celular ("_l"): quem escolhe os triângulos é o testes/emagrece.js, que respeita as cores.
func _celular(nome: String, alvo: int) -> Array:
	var diz := []
	if OS.execute("node", [ProjectSettings.globalize_path("res://testes/emagrece.js"), "%s=%d" % [nome, alvo]], diz, true) != 0:
		print("ERRO no emagrece ", nome, diz)
	return _le("res://testes/barro/leve/" + nome + ".bin")


## Uma escultura do disco: pontos, direções, cor, uv, uv2, extras e triângulos.
func _le(arq: String) -> Array:
	var b := FileAccess.get_file_as_bytes(arq)
	var nv := b.decode_u32(0)
	var ni := b.decode_u32(4)
	var f := b.slice(8, 8 + nv * 52).to_float32_array()
	var e := b.slice(8 + nv * 52, 8 + nv * 68).to_float32_array()
	var idx := b.slice(8 + nv * 68, 8 + nv * 68 + ni * 4).to_int32_array()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cus := PackedByteArray()
	for i in nv:
		var k := i * 13
		v.append(Vector3(f[k], f[k + 1], f[k + 2]))
		n.append(Vector3(f[k + 3], f[k + 4], f[k + 5]))
		c.append(Color(f[k + 6], f[k + 7], f[k + 8], f[k + 12]))
		uv.append(Vector2(f[k + 9], f[k + 10]))
		uv2.append(Vector2(f[k + 11], 0))
		for x in [e[i * 4] * 0.5 + 0.5, e[i * 4 + 1], e[i * 4 + 2], e[i * 4 + 3]]:
			cus.append(clampi(int(x * 255.0), 0, 255))
	return [v, n, c, uv, uv2, cus, idx]


func _grava(m: ArrayMesh, nome: String) -> void:
	if ResourceSaver.save(m, PASTA + nome + ".res", ResourceSaver.FLAG_COMPRESS) != OK:
		print("ERRO ao gravar ", nome)


func _monta(v, n, c, uv, uv2, cus, idx) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = cus
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


## Junta triângulos onde a forma é lisa e joga fora os pontos que sobram.
func _enxuga(v, n, c, uv, uv2, cus, idx, alvo: int) -> ArrayMesh:
	var im := ImporterMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 0.0, [])
	var melhor: PackedInt32Array = idx
	for l in im.get_surface_lod_count(0):
		var q := im.get_surface_lod_indices(0, l)
		if absi(q.size() / 3 - alvo) < absi(melhor.size() / 3 - alvo):
			melhor = q
	var novo := {}
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var c2 := PackedColorArray()
	var a2 := PackedVector2Array()
	var b2 := PackedVector2Array()
	var d2 := PackedByteArray()
	var i2 := PackedInt32Array()
	for i in melhor:
		if not novo.has(i):
			novo[i] = v2.size()
			v2.append(v[i])
			n2.append(n[i])
			c2.append(c[i])
			a2.append(uv[i])
			b2.append(uv2[i])
			d2.append_array(cus.slice(i * 4, i * 4 + 4))
		i2.append(novo[i])
	return _monta(v2, n2, c2, a2, b2, d2, i2)
