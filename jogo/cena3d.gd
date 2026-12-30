extends Node3D
## O campo de batalha em 3D. Só desenha: as regras continuam em res://regras, em pixels.
## 50 pixels das regras = 1 metro aqui. "camada" (0 a 12) liga as técnicas uma a uma.

const D = preload("res://regras/dados.gd")

const Climas = preload("res://jogo/climas.gd")
const B3 = preload("res://jogo/boneco3d.gd")

## Peças do castelo e onde ficam, contando do meio dele
const PARTES_FORTE := [["forte_0", Vector3(0, 0, -0.75)], ["forte_1", Vector3(-1.12, 0, 0.55)], ["forte_1", Vector3(1.12, 0, 0.55)], ["forte_2", Vector3.ZERO]]

const CHAO := Rect2(-20, -15, 44, 26)
const INCLINA := 52.0
const CAMPO_VISAO := 22.2
const LONGE := 31.5

## Qual campo de batalha. Escolha antes de pôr na árvore.
var mapa := 0
## Cenário em grupos: [nó, nome da peça, já é a leve, tem sombra]
var plantados := []
## Castelo e círculos: [nó, nome da malha]
var esculpidos := []
var M: Dictionary
var clima: Dictionary
var camada := 12
var camera: Camera3D
var sol: DirectionalLight3D
var fogo: OmniLight3D
## O castelo do rival, só no campo da Guerra: a luz e a chama dele
var fogo2: OmniLight3D
var chama2: MeshInstance3D
var ambiente: Environment
var m_chao: ShaderMaterial
var m_forte: ShaderMaterial
var m_mata: ShaderMaterial
var m_solto: ShaderMaterial
var m_chama: ShaderMaterial
var ceu: Sky
var espelho: SubViewport
var camera_espelho: Camera3D
var fachos: Array[MeshInstance3D] = []
var particulas: Array[CPUParticles3D] = []
var chamas: Array[MeshInstance3D] = []
var t := 0.0


static func lugar3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3((p.x - 500.0) / 50.0, y, (p.y - 360.0) / 50.0)


## A estrada desenhada com as quinas arredondadas (os monstros seguem o caminho das regras).
static func curvas(pts: Array, raio: float) -> Array:
	var sai: Array = [pts[0]]
	for i in range(1, pts.size() - 1):
		var p: Vector2 = pts[i]
		var a: Vector2 = p + (pts[i - 1] - p).limit_length(minf(raio, p.distance_to(pts[i - 1]) * 0.45))
		var b: Vector2 = p + (pts[i + 1] - p).limit_length(minf(raio, p.distance_to(pts[i + 1]) * 0.45))
		for k in 7:
			var q := k / 6.0
			sai.append(a.lerp(p, q).lerp(p.lerp(b, q), q))
	sai.append(pts[-1])
	return sai


## Pedras fincadas nas duas beiras da estrada, com falhas, longe dos lugares de torre.
static func beira(qual: int) -> Array:
	var m: Dictionary = D.TODOS[qual]
	var ruas: Array = D.Mapas.estradas(m).map(func(c): return curvas(c, 37.5))
	var r := RandomNumberGenerator.new()
	r.seed = 700 + qual
	var feitos: Array = []
	for pts in ruas:
		_beira_de(qual, m, pts, ruas, r, feitos)
	return feitos


static func _beira_de(qual: int, m: Dictionary, pts: Array, ruas: Array, r: RandomNumberGenerator, feitos: Array) -> void:
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var passo := 0.0
		while passo < a.distance_to(b):
			var ao_lado := (b - a).normalized().orthogonal()
			for l in [-1.0, 1.0]:
				var px: Vector2 = a.move_toward(b, passo + r.randf_range(-6, 6)) + ao_lado * l * r.randf_range(31, 37)
				var tam := r.randf_range(0.30, 0.62)
				var ruim: bool = r.randf() < 0.42 or D.ate_o_forte(m, px) < 80 or Climas.no_lago(qual, px) < 1.1
				for j in range(1, pts.size()):
					ruim = ruim or Geometry2D.get_closest_point_to_segment(px, pts[j - 1], pts[j]).distance_to(px) < 29
				for lugar in m.lugares:
					ruim = ruim or lugar.distance_to(px) < 46
				if not ruim:
					feitos.append(["pedra_%d_l" % (r.randi() % 3), Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(tam, tam * 0.8, tam)), lugar3(px, -0.03))])
			passo += r.randf_range(17, 30)


static func arvores(qual: int) -> Array:
	var m: Dictionary = D.TODOS[qual]
	var r := RandomNumberGenerator.new()
	r.seed = 21 + qual * 100
	var fora: Array = []
	for f in Climas.CLIMAS[qual].get("fixos", []):
		fora.append(f[1])
	# Na margem de trás do lago, para o gelo ter o que refletir
	var feitas: Array = []
	if Climas.CLIMAS[qual].margem:
		feitas = [{"p": Vector3(-9.0, 0, 3.25), "s": 0.95, "g": 1.0}, {"p": Vector3(-7.5, 0, 3.4), "s": 0.75, "g": 2.0},
			{"p": Vector3(-5.6, 0, 3.55), "s": 0.85, "g": 4.0}]
	var tenta := 0
	while feitas.size() < 130 and tenta < 6000:
		tenta += 1
		var p := Vector3(r.randf_range(-19, 23), 0, r.randf_range(-14.5, 10.5))
		var px := Vector2(p.x, p.z) * 50.0 + Vector2(500, 360)
		var dentro := px.x > -60 and px.x < 1010 and px.y > 60 and px.y < 720
		if dentro and feitas.size() > 104:
			continue
		if D.ate_o_forte(m, px) < 175 or Climas.no_lago(qual, px) < 1.3:
			continue
		var livre := true
		for f in fora:
			livre = livre and f.distance_to(p) > 2.0
		for l in m.lugares:
			# Na frente (mais embaixo) a copa taparia a torre
			if absf(px.x - l.x) < 85 and px.y > l.y - 60 and px.y < l.y + 175:
				livre = false
		for k in [0.0, 60.0, 120.0]:
			livre = livre and D.Mapas.ate_a_estrada(m, px - Vector2(0, k), true) >= 62
		for f in feitas:
			if f.p.distance_to(p) < (0.95 if not dentro else 1.7):
				livre = false
		if livre:
			feitas.append({"p": p, "s": r.randf_range(0.8, 1.35) * (1.0 if not dentro else 0.72), "g": r.randf() * TAU})
	return feitas


# ---------- peças ----------

## Quadro da labareda, com a base na origem (jogo/chama3d.gdshader faz o resto).
static func malha_chama() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(1.15, 1.75)
	q.center_offset = Vector3(0, 0.70, 0)
	return q


static func material_chama() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://jogo/chama3d.gdshader")
	m.set_shader_parameter("ruido", load("res://arte/cena/ruido.png"))
	m.render_priority = 1
	return m


func poe_chama(p: Vector3, s: float) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	c.mesh = malha_chama()
	c.material_override = m_chama
	c.position = p
	c.scale = Vector3.ONE * s
	c.set_meta("s", s)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.custom_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 3, 2))
	add_child(c)
	chamas.append(c)
	return c


# ---------- montagem ----------

func _ready() -> void:
	M = D.TODOS[mapa]
	clima = Climas.CLIMAS[mapa]
	_materiais()
	_luz()
	_cenario()
	_efeitos()
	aplica(camada)


func _materiais() -> void:
	m_chao = ShaderMaterial.new()
	m_chao.shader = load("res://jogo/chao3d.gdshader")
	for n in ["ruido", "neve_n"]:
		m_chao.set_shader_parameter(n, load("res://arte/cena/%s.png" % n))
	m_chao.set_shader_parameter("mascara", load("res://arte/cena/chao_%d.png" % mapa))
	for par in [["pintura_chao", clima.pinta[0]], ["pintura_terra", clima.pinta[1]], ["pintura_agua", clima.pinta[2]]]:
		m_chao.set_shader_parameter(par[0], load("res://arte/cena/pinta_%s.jpg" % par[1]))
	for n in ["tom_chao", "tom_terra", "tom_agua", "manto"]:
		m_chao.set_shader_parameter(n, Climas.v3(clima[n]))
	m_chao.set_shader_parameter("manto_forca", clima.manto.a)
	m_chao.set_shader_parameter("liquido", clima.liquido)
	for n in ["agua_a", "agua_b", "faisca", "atravessa"]:
		m_chao.set_shader_parameter(n, Climas.v3(clima[n]))
	m_chao.set_shader_parameter("molhado_forca", clima.molhado)
	m_forte = B3.torre_material()
	m_forte.set_shader_parameter("claro", 0.55)
	m_forte.set_shader_parameter("forca_contorno", 1.4)
	_veste(m_forte, 0.9)
	m_forte.next_pass = B3.contorno()
	m_mata = B3.torre_material()
	m_mata.set_shader_parameter("claro", 0.75)
	_veste(m_mata, 0.5)
	m_mata.set_shader_parameter("copa", Vector4(clima.copa.r, clima.copa.g, clima.copa.b, clima.copa.a))
	m_mata.set_shader_parameter("tinta_geral", Climas.v3(clima.tinta))
	m_mata.set_shader_parameter("vento", clima.get("vento", 0.011))
	m_solto = m_forte.duplicate()
	m_solto.set_shader_parameter("tinta_geral", Climas.v3(clima.tinta))
	for m in [m_mata, m_solto, m_forte]:
		m.set_shader_parameter("troca_neve", 0.0 if clima.cai == "neve" else 1.0)
	m_chama = material_chama()


## Neve, limo, cinza ou folhas assentadas por cima, e a cor da luz de contorno do clima.
func _veste(m: ShaderMaterial, neve: float) -> void:
	m.set_shader_parameter("neve", neve * clima.neve)
	m.set_shader_parameter("cor_neve", Climas.v3(clima.cor_neve))
	m.set_shader_parameter("contorno", clima.contorno)


func _luz() -> void:
	camera = Camera3D.new()
	camera.fov = CAMPO_VISAO
	camera.far = 90
	var ang := deg_to_rad(INCLINA)
	# O campo enche a tela; desce a mira só o bastante para o lugar mais baixo ficar acima das cartas
	var fundo := 0.0
	for l in M.lugares:
		fundo = maxf(fundo, (l.y - 360.0) / 50.0)
	# Com dois castelos, a câmera fica no meio dos dois
	var alvo := Vector3(0.0 if M.has("forte2") else 1.15, 0, maxf(0.35, fundo - 4.7))
	camera.position = alvo + Vector3(0, sin(ang), cos(ang)) * LONGE
	camera.rotation = Vector3(-ang, 0, 0)
	add_child(camera)
	camera.make_current()
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = clima.sol_giro
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 60
	sol.shadow_blur = 1.8
	sol.shadow_bias = 0.05
	add_child(sol)
	fogo = OmniLight3D.new()
	fogo.light_color = Color(1.0, 0.45, 0.14)
	fogo.omni_range = 9.0
	fogo.light_specular = 0.25
	fogo.position = lugar3(M.forte, 3.0) + Vector3(0, 0, 1.4)
	add_child(fogo)
	if M.has("forte2"):
		fogo2 = fogo.duplicate()
		fogo2.light_color = Color(0.75, 0.25, 1.0)
		fogo2.position = lugar3(M.forte2, 3.0) + Vector3(0, 0, 1.4)
		add_child(fogo2)
	ceu = Sky.new()
	var s := ShaderMaterial.new()
	s.shader = load("res://jogo/ceu.gdshader")
	s.set_shader_parameter("ruido", load("res://arte/cena/ruido.png"))
	for par in [["alto", "ceu_alto"], ["meio", "ceu_meio"], ["baixo", "ceu_baixo"], ["cor_nuvem", "nuvem"], ["cor_sol", "ceu_sol"]]:
		s.set_shader_parameter(par[0], Climas.v3(clima[par[1]]))
	ceu.sky_material = s
	ceu.radiance_size = Sky.RADIANCE_SIZE_128
	ambiente = Environment.new()
	var we := WorldEnvironment.new()
	we.environment = ambiente
	add_child(we)


func _cenario() -> void:
	var chao := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = CHAO.size
	chao.mesh = pl
	chao.position = Vector3(CHAO.get_center().x, 0, CHAO.get_center().y)
	chao.material_override = m_chao
	chao.layers = 2
	add_child(chao)
	# Floresta
	# De longe basta a malha leve; perto da estrada vai a completa. Uma em cada dez é árvore seca
	var grupos := {}
	var lista := arvores(mapa)
	for i in lista.size():
		var a: Dictionary = lista[i]
		var px := Vector2(a.p.x, a.p.z) * 50.0 + Vector2(500, 360)
		var perto: bool = px.x > -60 and px.x < 1010 and px.y > 60 and px.y < 720
		var nome: String = "seca" if i % 10 == 7 and clima.get("seca", true) else clima.arvores[i % clima.arvores.size()]
		_junta(grupos, nome + ("" if perto else "_l"), Transform3D(Basis(Vector3.UP, a.g).scaled(Vector3.ONE * a.s), a.p))
	_planta(grupos, m_mata, 1)
	grupos = {}
	for q in clima.get("fixos", []):
		_junta(grupos, q[0], Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[2]), q[1]))
	for q in soltos(mapa):
		_junta(grupos, q[0], q[1])
	_planta(grupos, m_solto, 9)
	grupos = {}
	for q in beira(mapa):
		_junta(grupos, q[0], q[1])
	_planta(grupos, m_solto, 1, false)
	grupos = {}
	for q in mato(mapa):
		_junta(grupos, q[0], q[1])
	_planta(grupos, m_mata, 9, false)
	var f := lugar3(M.forte)
	for q in PARTES_FORTE:
		_esculpido(q[0], f + q[1], 0.0)
	if M.has("forte2"):
		# O do rival é de pedra arroxeada: dá para saber de quem é sem ler nada
		var m2: ShaderMaterial = m_forte.duplicate()
		m2.set_shader_parameter("roxo", 1.0)
		m2.set_shader_parameter("contorno", Color(0.75, 0.35, 1.0))
		for q in PARTES_FORTE:
			_esculpido(q[0], lugar3(M.forte2) + q[1], 0.0).material_override = m2
	for i in M.lugares.size():
		_esculpido("circulo", lugar3(M.lugares[i]), i * 2.1)
	poe_chama(f + Vector3(0, 2.72, -0.75), 1.35)
	poe_chama(f + Vector3(-0.62, 0.95, 0.95), 0.3)
	poe_chama(f + Vector3(0.62, 0.95, 0.95), 0.3)
	if M.has("forte2"):
		var f2 := lugar3(M.forte2)
		chama2 = poe_chama(f2 + Vector3(0, 2.72, -0.75), 1.35)
		var mc: ShaderMaterial = m_chama.duplicate()
		mc.set_shader_parameter("roxo", 1.0)
		for c in [chama2, poe_chama(f2 + Vector3(-0.62, 0.95, 0.95), 0.3), poe_chama(f2 + Vector3(0.62, 0.95, 0.95), 0.3)]:
			c.material_override = mc
	for q in clima.get("tochas", []):
		poe_chama(q[0], q[1])
	# Espelho do lago: a mesma câmera, de cabeça para baixo e embaixo do chão
	espelho = SubViewport.new()
	espelho.size = Vector2i(640, 360)
	espelho.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(espelho)
	camera_espelho = Camera3D.new()
	camera_espelho.fov = camera.fov
	camera_espelho.far = camera.far
	camera_espelho.cull_mask = 1
	camera_espelho.position = camera.position * Vector3(1, -1, 1)
	camera_espelho.rotation = -camera.rotation
	espelho.add_child(camera_espelho)
	camera_espelho.make_current()
	m_chao.set_shader_parameter("espelho", espelho.get_texture())


func _esculpido(nome: String, p: Vector3, giro: float) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = B3.malha(nome)
	i.material_override = m_forte
	i.position = p
	i.rotation.y = giro
	i.layers = 9
	add_child(i)
	esculpidos.append([i, nome])
	return i


static func _junta(grupos: Dictionary, nome: String, x: Transform3D) -> void:
	if not grupos.has(nome):
		grupos[nome] = []
	grupos[nome].append(x)


## Um desenho por tipo de peça, com todas as cópias juntas.
func _planta(grupos: Dictionary, mat: Material, camadas: int, sombra := true) -> void:
	for nome in grupos:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = B3.malha(nome)
		mm.instance_count = grupos[nome].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, grupos[nome][i])
		var no := MultiMeshInstance3D.new()
		no.multimesh = mm
		no.material_override = mat
		no.layers = camadas
		if not sombra:
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)
		plantados.append([no, nome, nome.ends_with("_l"), sombra])


## Celular: castelo, árvores e pedras usam a malha leve, e a mata não faz sombra (só na imagem Bonita).
func cenario_leve(sim: bool, mata_sombra := false) -> void:
	for x in esculpidos:
		x[0].mesh = B3.malha(x[1] + ("_l" if sim else ""))
	for x in plantados:
		if x[2]:
			if x[3]:
				x[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if sim and not mata_sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		elif ResourceLoader.exists(B3.PASTA + x[1] + "_l.res"):
			x[0].multimesh.mesh = B3.malha(x[1] + ("_l" if sim else ""))


## Lápides, cruzes e pedras: nome da peça e lugar. O sorteio é sempre o mesmo.
static func soltos(qual: int) -> Array:
	var m: Dictionary = D.TODOS[qual]
	var feitos: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 12 + qual * 100
	# Gasta sorteios antigos, para tudo ficar onde sempre esteve
	for i in m.lugares.size() * 14 * 3:
		r.randf()
	while feitos.size() < 46:
		var px := Vector2(r.randf_range(-200, 1000), r.randf_range(70, 760))
		var perto := D.Mapas.ate_a_estrada(m, px)
		var ruim := perto < 40 or D.ate_o_forte(m, px) < 130 or Climas.no_lago(qual, px) < 1.15
		for l in m.lugares:
			ruim = ruim or l.distance_to(px) < 50
		if ruim:
			continue
		var n := feitos.size() + 1
		var giro := Basis(Vector3.UP, r.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, r.randf_range(-0.18, 0.12))
		r.randf()
		var nome := "pedra_%d" % (n % 3)
		var tam := 1.15
		var troca: Array = Climas.CLIMAS[qual].get("soltos", [])
		if n % 3 == 0:
			nome = "lapide_%d" % (n / 3 % 3)
			tam = 1.25
		elif n % 7 == 0:
			nome = "cruz_%d" % (n / 7 % 2)
			tam = 1.25
		else:
			tam = 0.0
			for k in 1 + r.randi() % 3:
				var e := r.randf_range(0.1, 0.3)
				for j in 6:
					r.randf()
				tam = maxf(tam, e)
			tam = 0.55 + tam * 2.2
			giro = Basis(Vector3.UP, n * 1.7)
		if n % 4 == 1 and not troca.is_empty():
			# Peças próprias do lugar: sarcófagos na cripta, barris e estacas no porto
			var s: Array = troca[n / 4 % troca.size()]
			if perto < 58.0 or D.ate_o_forte(m, px) < 160 or m.lugares.any(func(l): return l.distance_to(px) < 66):
				nome = "pedra_0"
				tam = 0.8
			else:
				nome = s[0]
				tam = s[1]
		feitos.append([nome, Transform3D(giro.scaled(Vector3.ONE * tam), lugar3(px))])
	return feitos


## Capim, junco (só na beira da água), cogumelos e pedras miúdas do clima.
static func mato(qual: int) -> Array:
	var m: Dictionary = D.TODOS[qual]
	var r := RandomNumberGenerator.new()
	r.seed = 300 + qual
	var feitos: Array = []
	for tipo in Climas.CLIMAS[qual].mato:
		var falta: int = tipo[1]
		var tenta := 0
		while falta > 0 and tenta < 4000:
			tenta += 1
			var px := Vector2(r.randf_range(-150, 1010), r.randf_range(70, 760))
			var agua := Climas.no_lago(qual, px)
			if agua < 1.0 if tipo[0] != "junco" else (agua < 0.92 or agua > 1.12):
				continue
			var ruim: bool = D.ate_o_forte(m, px) < 110 or D.Mapas.ate_a_estrada(m, px) < 42
			for l in m.lugares:
				ruim = ruim or l.distance_to(px) < 48
			if ruim:
				continue
			falta -= 1
			feitos.append([tipo[0], Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * tipo[2] * r.randf_range(0.8, 1.35)), lugar3(px))])
	return feitos


func _efeitos() -> void:
	# Fachos de luz: do sol entre as árvores e da chama do forte
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 9:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(15, r.randf_range(0.8, 2.0))
		q.mesh = qm
		q.position = Vector3(r.randf_range(-11, 4), 1.6, r.randf_range(-7, 5))
		q.rotation = Vector3(camera.rotation.x, 0, deg_to_rad(-20))
		q.material_override = _aditivo(tx, Color(clima.facho, r.randf_range(0.05, 0.11)))
		add_child(q)
		fachos.append(q)
	var halo := MeshInstance3D.new()
	var hm := QuadMesh.new()
	hm.size = Vector2(6.5, 6.5)
	halo.mesh = hm
	halo.position = lugar3(M.forte, 3.0) + Vector3(0, 0, -0.3)
	halo.rotation = camera.rotation
	halo.material_override = _aditivo(tx, Color(1.0, 0.42, 0.12, 0.22))
	add_child(halo)
	fachos.append(halo)
	# Neve caindo, brasas subindo
	match clima.cai:
		"neve":
			particulas.append(_particula(tx, 260, 7.0, Vector3(1, 6, -1), Vector3(13, 0.5, 8), Vector3(0.7, -1.0, 0.2), 0.9, 0.05, Color(1, 0.97, 0.94, 0.85), 0.0))
		"vagalume":
			var g2 := _particula(tx, 70, 6.0, Vector3(1, 0.9, 0), Vector3(12, 0.6, 7), Vector3(0.4, 0.3, 0.2), 0.35, 0.13, Color(0.65, 1.0, 0.35, 1.0), 0.0)
			g2.spread = 180
			g2.color_ramp = _pisca()
			particulas.append(g2)
		"cinza":
			particulas.append(_particula(tx, 150, 8.0, Vector3(1, 6, -1), Vector3(13, 0.5, 8), Vector3(-0.6, -1.0, 0.2), 0.75, 0.05, Color(0.62, 0.56, 0.54, 0.6), 0.0))
			particulas.append(_particula(tx, 110, 5.0, Vector3(1, 0.2, 0), Vector3(12, 0.2, 7), Vector3(-0.5, 1, 0), 0.8, 0.055, Color(1, 0.42, 0.10, 1), 0.15))
		"folha":
			for cor in ["d8601a", "e8a828", "b8341a"]:
				var f2 := _particula(null, 30, 8.0, Vector3(-1, 5.5, -1), Vector3(13, 1.0, 8), Vector3(0.9, -0.75, 0.2), 0.95, 0.14, Color(cor), 0.0)
				f2.angle_max = 360
				f2.angular_velocity_min = -160
				f2.angular_velocity_max = 160
				particulas.append(f2)
	particulas.append(_particula(tx, 46, 2.6, lugar3(M.forte, 3.0) + Vector3(0, 0, -0.7), Vector3(0.25, 0.1, 0.25), Vector3(0.35, 1, 0), 1.3, 0.06, Color(1, 0.55, 0.18, 1), 1.0))


## O vaga-lume acende e apaga duas vezes na vida.
static func _pisca() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.45, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.1), Color.WHITE, Color(1, 1, 1, 0)])
	return g


func _aditivo(tx: Texture2D, cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = tx
	m.albedo_color = cor
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.disable_fog = true
	return m


func _particula(tx: Texture2D, n: int, vida: float, p: Vector3, area: Vector3, dir: Vector3, vel: float, tam: float, cor: Color, sobe: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = n
	c.lifetime = vida
	c.preprocess = vida
	c.position = p
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = area
	c.direction = dir
	c.spread = 14 if sobe == 0.0 else 28
	c.gravity = Vector3(0.1, sobe * 0.5, 0)
	c.initial_velocity_min = vel * 0.6
	c.initial_velocity_max = vel * 1.3
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	c.mesh = q
	var m := _aditivo(tx, cor)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	if tx == null:
		# Folha: um losango de cor cheia, girando
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		q.size = Vector2(tam, tam * 0.6)
	c.material_override = m
	add_child(c)
	return c


## Liga as técnicas até a de número "n", na ordem do estudo.
func aplica(n: int) -> void:
	camada = n
	m_chao.set_shader_parameter("camada", n)
	m_forte.set_shader_parameter("camada", n + 1)
	m_mata.set_shader_parameter("camada", n + 1)
	m_solto.set_shader_parameter("camada", n + 1)
	# 5. Céu: antes dele, luz branca de meio-dia sem graça
	ambiente.sky = ceu if n >= 5 else null
	ambiente.background_mode = Environment.BG_SKY if n >= 5 else Environment.BG_COLOR
	ambiente.background_color = Color("b9d6ea")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if n >= 5 else Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("c4d2e0")
	ambiente.ambient_light_energy = clima.ambiente if n >= 5 else 0.65
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if n >= 5 else Environment.REFLECTION_SOURCE_DISABLED
	sol.light_color = clima.sol if n >= 5 else Color.WHITE
	sol.light_energy = clima.sol_forca if n >= 5 else 0.75
	fogo.visible = n >= 5
	fogo.light_energy = 2.2
	# 6. Sombras
	sol.shadow_enabled = n >= 6
	# 7. Espelho
	espelho.render_target_update_mode = SubViewport.UPDATE_ALWAYS if n >= 7 else SubViewport.UPDATE_DISABLED
	# 9. Partículas
	for p in particulas:
		p.emitting = n >= 9
		p.visible = n >= 9
	# 10. Luz com corpo
	for f in fachos:
		f.visible = n >= 10
	ambiente.fog_enabled = n >= 10
	ambiente.fog_light_color = clima.nevoa
	ambiente.fog_density = clima.nevoa_forca
	ambiente.fog_sky_affect = 0.0
	# 12. Cor de filme
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC if n >= 12 else Environment.TONE_MAPPER_LINEAR
	ambiente.tonemap_exposure = clima.exposicao if n >= 12 else 1.0
	ambiente.tonemap_white = 2.6
	ambiente.glow_enabled = n >= 12
	ambiente.glow_intensity = 0.4
	ambiente.glow_bloom = 0.0
	ambiente.glow_hdr_threshold = 1.05
	ambiente.adjustment_enabled = n >= 12
	ambiente.adjustment_contrast = 1.14
	ambiente.adjustment_saturation = clima.saturacao


func _process(dt: float) -> void:
	t += dt
	for c in chamas:
		var s: float = c.get_meta("s")
		var f := t * 9.0 + c.position.x
		c.scale = Vector3(s * (1.0 + 0.1 * sin(f * 1.3)), s * (1.0 + 0.16 * sin(f)), s)
		c.rotation.y = sin(t * 2.0 + c.position.x) * 0.5
	if camada >= 5:
		fogo.light_energy = 2.2 + 0.35 * sin(t * 11.0) + 0.2 * sin(t * 17.3)
