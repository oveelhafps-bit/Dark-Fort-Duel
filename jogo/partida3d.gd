extends "res://jogo/cena3d.gd"
## Põe a partida em cima do cenário: a cada quadro lê o campo das regras e desenha
## torres, monstros, herói e efeitos. Cada tipo de peça é um desenho só, com muitas cópias.


const B = preload("res://jogo/boneco3d.gd")
const VOO := 1.25
## Só o desenho das torres cresce; alcance e lugar são os das regras
const TORRE := 1.24

## Só na Guerra: o campo do rival, que divide o mesmo chão (null nos outros modos), e o ataque do herói dele
var outro = null
var espada2 := 0.0
var m_gente: ShaderMaterial
## Os sombreadores ficam na memória de uma luta para a outra. Sem isto cada luta nova compilava todos de novo,
## o que atrasa a entrada e derrubava o driver da NVIDIA no Windows.
const _SOMBREADORES := [preload("res://jogo/boneco3d.gdshader"), preload("res://jogo/contorno3d.gdshader"), preload("res://jogo/chao3d.gdshader"),
	preload("res://jogo/chama3d.gdshader"), preload("res://jogo/ceu.gdshader"), preload("res://jogo/brilho3d.gdshader"),
	preload("res://jogo/fumaca3d.gdshader"), preload("res://jogo/sombra3d.gdshader")]

var m_torre: ShaderMaterial
var m_peca: ShaderMaterial
var copias := {}
var conta := {}
var torres_no: Array = []
var pecas_no: Array = []
var torre_qual: Array = []
var giro_torre: Array = []
var rumo := {}
var mortos: Array[Dictionary] = []
var luz_heroi: OmniLight3D
var ferida := 0.0
## Cor do anel de quem foi enviado: roxo é ataque contra você, verde é tropa sua
var cor_enviado := Color(0.65, 0.3, 1.0)
var vida_antes := {}
var clarao := {}
## Quanto cada fantasma já virou névoa, e as torres que estão no gelo da Rainha
var nevoa := {}
## A cor de cada caminho da última melhoria: carta, pedra da torre, anel no chão e tiro
const COR_CAMINHO := {
	"arqueiros": [Color(1.0, 0.45, 0.15), Color(1.0, 0.86, 0.35)],
	"braseiro": [Color(1.0, 0.28, 0.08), Color(1.0, 0.62, 0.15)],
	"sino": [Color(0.72, 0.25, 1.0), Color(0.55, 0.88, 1.0)],
	"balista": [Color(0.75, 0.90, 1.0), Color(1.0, 0.20, 0.15)],
	"obelisco": [Color(0.30, 0.60, 1.0), Color(0.95, 0.97, 1.0)],
	"caldeirao": [Color(0.40, 1.0, 0.20), Color(1.0, 0.80, 0.20)],
}
var m_caminho := {}
## Desafio "Gigantes": quanto a tropa cresce
var tamanho := 1.0
## Quanto cada monstro anda fora do meio da estrada, na medida das regras (só no desenho)
var desvio := {}
var gelada := {}
var feitico := {}
var nasce: Array = []
var leveza := 0
var _quadros := 0
var _lentos := 0
var _deitado: Basis


func _ready() -> void:
	super()
	_deitado = Basis(Vector3.RIGHT, -PI / 2.0)
	m_gente = B.material()
	m_gente.set_shader_parameter("gente", 1.0)
	m_gente.set_shader_parameter("claro", [0.55, 1.25, 1.0, 0.55, 1.2, 0.75, 0.75, 0.95][mapa])
	m_gente.set_shader_parameter("forca_contorno", [1.6, 3.4, 2.6, 1.6, 3.2, 2.0, 2.0, 2.6][mapa])  # mapa escuro: mais luz na beirada
	m_gente.next_pass = B.contorno()
	m_torre = B.torre_material()
	m_torre.set_shader_parameter("claro", 0.95)
	m_torre.set_shader_parameter("forca_contorno", 1.6)
	_veste(m_torre, 0.9)
	m_torre.next_pass = m_gente.next_pass
	m_gente.set_shader_parameter("contorno", clima.contorno)
	m_peca = m_torre.duplicate()
	m_peca.set_shader_parameter("neve", 0.0)
	for tipo in B.PECAS:
		for p in B.PECAS[tipo]:
			var n: String = tipo + "_" + p
			var dobro := 2 if p in ["coxa", "canela", "pata", "patat"] else 1
			_copias(n, B.malha(n), m_gente, (4 if tipo in ["rei", "heroi", "arqueira", "mago", "dragao"] else 90) * dobro, true)
	if chefe != "":
		traz_chefe(chefe)
	_copias("chama", malha_chama(), m_chama, 220, false)
	_copias("coroa", B.malha("coroa_0", "_l"), m_gente, 24, true)
	_copias("estaca", B.malha("estaca_0", "_l"), m_gente, 48, true)
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	for par in [["mancha", 0, 520], ["anel", 1, 90], ["rastro", 2, 760], ["estrela", 3, 40]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://jogo/brilho3d.gdshader")
		m.set_shader_parameter("forma", par[1])
		m.render_priority = 1  # a luz fica por cima da fumaça
		m_brilho.append(m)
		_copias(par[0], q, m, par[2], false)
	var mf := ShaderMaterial.new()
	mf.shader = load("res://jogo/fumaca3d.gdshader")
	mf.set_shader_parameter("ruido", m_chama.get_shader_parameter("ruido"))
	mf.set_shader_parameter("gente", 0.0)  # também leva dado próprio em cada cópia
	_copias("fumo", q, mf, 90, false)
	var ml := StandardMaterial3D.new()
	ml.vertex_color_use_as_albedo = true
	ml.roughness = 0.9
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.24
	cm.radial_segments = 12
	cm.rings = 0
	_copias("moeda", cm, ml, 90, false)
	_copias("lasca", _malha_lasca(), ml, 160, false)
	var ms := ShaderMaterial.new()
	ms.shader = load("res://jogo/sombra3d.gdshader")
	ms.render_priority = -1
	_copias("sombra", q, ms, 230, false)
	for i in M.lugares.size():
		var no := MeshInstance3D.new()
		no.position = lugar3(M.lugares[i])
		no.material_override = m_torre
		no.visible = false
		no.layers = 9
		add_child(no)
		var pe := MeshInstance3D.new()
		pe.material_override = m_peca
		pe.visible = false
		pe.layers = 9
		add_child(pe)
		torres_no.append(no)
		pecas_no.append(pe)
		torre_qual.append("")
		giro_torre.append(0.0)
		nasce.append(1.0)
	# Luz só para bonecos e torres: sem ela, de costas para o sol, somem na estrada
	var frente := DirectionalLight3D.new()
	frente.rotation_degrees = Vector3(-50, 25, 0)
	frente.light_color = clima.frente
	# Mapa escuro pede mais luz nos bonecos
	frente.light_energy = [1.05, 1.75, 1.5, 1.1, 1.75, 1.3, 1.35, 1.5][mapa]
	frente.light_specular = 0.3
	frente.light_cull_mask = 8
	frente.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(frente)
	luz_heroi = OmniLight3D.new()
	luz_heroi.light_color = Color(1.0, 0.5, 0.18)
	luz_heroi.omni_range = 3.2
	luz_heroi.light_energy = 1.3
	add_child(luz_heroi)
	# O lago é parado: basta tirar a foto do reflexo de vez em quando
	espelho.render_target_update_mode = SubViewport.UPDATE_ONCE


## O rival deste duelo: só o corpo dele é carregado, antes de a luta começar.
var chefe := ""

func traz_chefe(tipo: String) -> void:
	chefe = tipo
	if not B.RIVAIS.has(tipo) or copias.has(tipo + "_corpo"):
		return
	for p in B.pecas(tipo):
		_copias(tipo + "_" + p, B.malha(tipo + "_" + p, "_l" if leveza >= 2 else ""), m_gente, 8 if p in ["coxa", "canela"] else 4, true)


func _copias(nome: String, malha: Mesh, mat: Material, maximo: int, sombra: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = mat is ShaderMaterial and mat.get_shader_parameter("gente") != null
	mm.mesh = malha
	mm.instance_count = maximo
	mm.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = mat
	i.custom_aabb = AABB(Vector3(-20, -1, -15), Vector3(44, 8, 30))
	if not sombra:
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.layers = 4
	else:
		i.layers = 9
	add_child(i)
	copias[nome] = mm
	conta[nome] = 0


## Cor do que está no corpo de quem se desenha agora (veneno, fogo, gelo), e quanto
var estado := Color(0, 0, 0, 0)

func _poe(nome: String, x: Transform3D, cor := Color.WHITE, dado := estado) -> void:
	if not copias.has(nome):
		traz_chefe(nome.get_slice("_", 0))
	var mm: MultiMesh = copias[nome]
	var i: int = conta[nome]
	if i >= mm.instance_count:
		return
	mm.set_instance_transform(i, x)
	mm.set_instance_color(i, cor)
	if mm.use_custom_data:
		mm.set_instance_custom_data(i, dado)
	conta[nome] = i + 1


func _chama3(p: Vector3, s: float) -> void:
	var f := t * 9.0 + p.x * 3.0 + p.z * 5.0
	_poe("chama", Transform3D(Basis(Vector3.UP, sin(f * 0.2)).scaled(Vector3(s, s * (1.0 + 0.2 * sin(f)), s)), p))


func _mancha(p: Vector3, r: float, cor: Color) -> void:
	# Um pouco para a frente, senão o chão corta o clarão ao meio
	_poe("mancha", Transform3D(camera.basis.scaled(Vector3.ONE * r * 2.0), p + camera.basis.z * r * 0.85), cor)


## Clarão deitado no chão em volta do fogo.
func _poca(p: Vector3, r: float, cor: Color) -> void:
	_poe("mancha", Transform3D(_deitado.scaled(Vector3.ONE * r * 2.0), Vector3(p.x, 0.04, p.z)), cor)


func _sombra(p: Vector3, r: float, forca: float) -> void:
	_poe("sombra", Transform3D(_deitado.scaled(Vector3.ONE * r * 2.0), Vector3(p.x, 0.025, p.z)), Color(0, 0, 0, forca))


func _anel(p: Vector3, r: float, cor: Color) -> void:
	_poe("anel", Transform3D(_deitado.scaled(Vector3.ONE * r * 2.0), p + Vector3(0, 0.05, 0)), cor)


## 11. Desfoque de movimento: tudo que é rápido deixa um rastro de "a" (cauda) até "b" (ponta).
func _rastro(a: Vector3, b: Vector3, larg: float, cor: Color) -> void:
	var d := a - b
	if d.length() < 0.01:
		return
	var lado := d.cross(camera.basis.z).normalized()
	_poe("rastro", Transform3D(Basis(lado * larg, d, camera.basis.z), (a + b) / 2.0), cor)


## Risco cheio de ponta a ponta: o rastro some na cauda, então vai um de cada lado.
func _risco(a: Vector3, b: Vector3, larg: float, cor: Color) -> void:
	_rastro(a, b, larg, cor)
	_rastro(b, a, larg, cor)


# ---------- faíscas, brasas, almas ----------

## Tudo que voa por um instante: {p, v, t, dura, cor, r, g (gravidade), risca (vira traço)}
var cacos: Array[Dictionary] = []
## O que fica no chão e some devagar: queimado, poça de ácido, geada
var marcas: Array[Dictionary] = []
var m_brilho: Array[ShaderMaterial] = []

func _solta(p: Vector3, n: int, cor: Color, forca := 2.0, sobe := 2.4, g := 9.0, r := 0.10, dura := 0.6, risca := true) -> void:
	# Aparelho mais fraco solta menos, mas nunca deixa de soltar
	n = maxi(2, int(n * [1.0, 1.0, 0.7, 0.5][leveza]))
	for i in n:
		if cacos.size() >= [260, 220, 150, 100][leveza]:
			return
		var a := randf() * TAU
		var f := forca * randf_range(0.35, 1.0)
		cacos.append({"p": p + Vector3(cos(a), 0.0, sin(a)) * 0.08, "v": Vector3(cos(a) * f, sobe * randf_range(0.5, 1.15), sin(a) * f), "t": 0.0,
			"dura": dura * randf_range(0.65, 1.2), "cor": cor, "r": r * randf_range(0.7, 1.3), "g": g, "risca": risca})


# ---------- fumaça e lascas ----------

## Fumaça, poeira e bola de fogo: {p, v, t, dura, cor, r (tamanho no começo), cresce, calor, s (semente)}
var fumos: Array[Dictionary] = []
## Pedaços sólidos: {p, v, t, dura, cor, r, eixo, gira}
var lascas: Array[Dictionary] = []
const POEIRA := [Color(0.62, 0.58, 0.60), Color(0.34, 0.38, 0.32), Color(0.40, 0.33, 0.32), Color(0.58, 0.44, 0.28), Color(0.36, 0.38, 0.42), Color(0.42, 0.42, 0.40), Color(0.46, 0.38, 0.32), Color(0.40, 0.40, 0.46)]
const PEDRA := Color(0.55, 0.53, 0.58)
const LENHA := Color(0.46, 0.29, 0.16)
const OSSO := Color(0.92, 0.85, 0.66)
const CRISTAL := Color(0.62, 0.92, 1.0)
const CINZA := Color(0.20, 0.17, 0.18)

func _malha_lasca() -> ArrayMesh:
	# Pedrinha torta de oito lados
	var topo := [Vector3(0, 0.62, 0.05), Vector3(0.10, -0.5, 0)]
	var meio := [Vector3(0.5, 0.05, 0.1), Vector3(-0.05, 0.12, 0.42), Vector3(-0.46, -0.05, 0.02), Vector3(0.08, 0.0, -0.40)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a: Vector3 = meio[i]
		var b: Vector3 = meio[(i + 1) % 4]
		for v in [topo[0], a, b, topo[1], b, a]:
			st.set_smooth_group(-1)
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## "abre" é para onde os tufos correm rente ao chão; "sobe", a pressa para cima.
func _fumaca(p: Vector3, n: int, cor: Color, r := 0.35, dura := 0.9, abre := 0.9, sobe := 0.5, calor := 0.0, cresce := 1.9) -> void:
	n = maxi(1, int(n * [1.0, 0.85, 0.6, 0.4][leveza]))
	var gira := randf() * TAU
	for i in n:
		if fumos.size() >= [84, 64, 40, 24][leveza]:
			return
		var a := gira + TAU * i / n + randf_range(-0.3, 0.3)
		var f := abre * randf_range(0.7, 1.15)
		fumos.append({"p": p + Vector3(cos(a), 0, sin(a)) * r * 0.5, "v": Vector3(cos(a) * f, sobe * randf_range(0.6, 1.3), sin(a) * f), "t": 0.0, "dura": dura * randf_range(0.75, 1.2),
			"cor": cor, "r": r * randf_range(0.8, 1.2), "cresce": cresce, "calor": calor, "s": randf()})


## A poeira da estrada de cada mapa
func _poeira(p: Vector3, n: int, r := 0.3, dura := 0.8, abre := 1.0) -> void:
	_fumaca(Vector3(p.x, 0.16, p.z), n, Color(POEIRA[mapa], 0.62), r, dura, abre, 0.28)


func _voa_lasca(p: Vector3, n: int, cor: Color, forca := 2.2, sobe := 3.4, r := 0.10, dura := 1.3) -> void:
	n = maxi(1, int(n * [1.0, 0.9, 0.6, 0.4][leveza]))
	for i in n:
		if lascas.size() >= [76, 60, 36, 20][leveza]:
			return
		var a := randf() * TAU
		var f := forca * randf_range(0.35, 1.0)
		lascas.append({"p": p + Vector3(cos(a), 0, sin(a)) * 0.12, "v": Vector3(cos(a) * f, sobe * randf_range(0.6, 1.2), sin(a) * f), "t": 0.0, "dura": dura * randf_range(0.8, 1.2),
			"cor": cor * randf_range(0.75, 1.15), "r": r * randf_range(0.6, 1.4), "eixo": Vector3(cos(a), 0.3, sin(a)).normalized(), "gira": randf() * TAU})


func _estrela(p: Vector3, r: float, cor: Color) -> void:
	cacos.append({"p": p, "v": Vector3.ZERO, "t": 0.0, "dura": 0.16, "cor": cor, "r": r, "g": 0.0, "risca": false, "estrela": randf_range(-0.5, 0.5)})


func _desenha_fumo(dt: float) -> void:
	for x in fumos:
		x.t += dt
		x.v *= exp(-dt * 2.6)
		x.v.y += dt * 0.5
		x.p += x.v * dt
		var k: float = x.t / x.dura
		var r: float = x.r * (1.0 + x.cresce * sqrt(minf(k, 1.0)))
		var base := camera.basis * Basis(Vector3.BACK, (x.s - 0.5) * 1.1)
		_poe("fumo", Transform3D(base.scaled(Vector3.ONE * r * 2.0), x.p + camera.basis.z * r * 0.4), x.cor, Color(minf(k, 1.0), x.calor * maxf(1.0 - k * 2.4, 0.0), x.s))
	fumos = fumos.filter(func(x): return x.t < x.dura)
	for x in lascas:
		x.t += dt
		x.v.y -= 11.0 * dt
		x.p += x.v * dt
		if x.p.y < x.r * 0.4 and x.v.y < 0.0:
			x.p.y = x.r * 0.4
			x.v = Vector3(x.v.x * 0.45, -x.v.y * 0.34 if x.v.y < -1.0 else 0.0, x.v.z * 0.45)
		x.gira += x.v.length() * dt * 5.0
		var some := 1.0 - smoothstep(0.75, 1.0, x.t / x.dura)
		_poe("lasca", Transform3D(Basis(x.eixo, x.gira).scaled(Vector3.ONE * x.r * 2.0 * some), x.p), x.cor)
	lascas = lascas.filter(func(x): return x.t < x.dura)
	# Uma cópia invisível de cada, sempre: a placa prepara o desenho ao abrir, e não no primeiro golpe
	var longe := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, 0.01, 0))
	_poe("fumo", longe, Color(0, 0, 0, 0))
	_poe("lasca", longe)
	_poe("moeda", longe)
	_poe("estrela", longe, Color(0, 0, 0, 0))


## Poeira e brasas que o fogo leva: sobem devagar e balançam.
func _sobe(p: Vector3, n: int, cor: Color, raio := 0.5, r := 0.12, dura := 1.1) -> void:
	for i in n:
		_solta(p + Vector3(randf_range(-raio, raio), randf_range(0.0, 0.3), randf_range(-raio, raio)), 1, cor, 0.25, 1.3, -0.6, r, dura, false)


func _marca(p: Vector2, r: float, dura: float, cor: Color, luz := false) -> void:
	if marcas.size() >= 40:
		marcas.pop_front()
	marcas.append({"p": lugar3(p), "r": r, "t": 0.0, "dura": dura, "cor": cor, "luz": luz})


func _desenha_cacos(dt: float) -> void:
	for m in marcas:
		m.t += dt
		var some := 1.0 - smoothstep(0.5, 1.0, m.t / m.dura)
		if m.luz:
			_poca(m.p, m.r, Color(m.cor, m.cor.a * some))
		else:
			_sombra(m.p, m.r, m.cor.a * some)
	marcas = marcas.filter(func(m): return m.t < m.dura)
	for x in cacos:
		x.t += dt
		x.v.y -= x.g * dt
		x.p += x.v * dt
		if x.g > 0.0 and x.p.y < 0.06 and x.v.y < 0.0:
			x.p.y = 0.06
			x.v = Vector3(x.v.x * 0.55, -x.v.y * 0.35, x.v.z * 0.55)
		var a := 1.0 - smoothstep(0.45, 1.0, x.t / x.dura)
		var cor := Color(x.cor, x.cor.a * a)
		if x.has("estrela"):
			_poe("estrela", Transform3D((camera.basis * Basis(Vector3.BACK, x.estrela)).scaled(Vector3.ONE * x.r * 2.0 * (0.6 + 0.6 * sqrt(x.t / x.dura))), x.p + camera.basis.z * 0.4), cor)
		elif x.risca:
			_rastro(x.p - x.v * 0.075, x.p, x.r, cor)
		else:
			x.p.x += sin(t * 5.0 + x.p.y * 4.0) * 0.25 * dt
			_mancha(x.p, x.r, cor)
	cacos = cacos.filter(func(x): return x.t < x.dura)


## A hora em que o tiro acerta: uma vez só por tiro.
func _acertou(ef: Dictionary, p: Vector3) -> bool:
	if ef.has("bateu"):
		return false
	ef.bateu = true
	return p.is_finite()


# ---------- qualidade ----------

var _folgados := 0

## Partida nova: se a passada sobrou folga, tenta os efeitos de volta. Só aqui, no começo: religar o brilho
## no meio da luta trava a tela enquanto a placa se prepara.
func nova_chance() -> void:
	if _folgados >= 6 and not subiu and aperto > 0 and (fixo or leveza <= maxi(minimo, piso)):
		subiu = true
		aperto -= 1
		_resolucao()
	elif not fixo and _folgados >= 6 and leveza > maxi(minimo, piso):
		subiu = true
		alivia(leveza - 1)
	_folgados = 0
	_quadros = 0
	_lentos = 0
	_gasto = 0.0

## Aparelho que não dá conta (menos de 52 quadros por segundo) perde enfeite aos poucos.
## Com a economia de bateria a tela inteira anda a 30: aí o limite é outro, senão perderia efeito à toa.
func _process(dt: float) -> void:
	super(dt)
	if dt > 0.25 or not visible or (fixo and minimo == 0):
		return
	_quadros += 1
	# O celular alterna quadro de 16 e de 33 ms: vale o tempo somado, com o engasgo solto pesando pouco
	_gasto += minf(dt, 0.05)
	if dt > (0.036 if tela_30 else 0.0225):
		_lentos += 1
	if _quadros >= 75:
		if _gasto > _quadros * (0.036 if tela_30 else 0.0192):
			if minimo > 0 and aperto < APERTOS.size() - 1:
				# Primeiro só menos pontos no campo: quase não se nota, e os efeitos ficam.
				# Vale até para quem escolheu a imagem nas Opções: bonita não pode ser travada
				aperto += 1
				_resolucao()
			elif leveza < 3 and not fixo:
				alivia(leveza + 1)
			_folgados = 0
			# Já tinha tentado voltar e não deu: fica neste nível até fechar o jogo
			if subiu:
				piso = leveza
		else:
			_folgados = _folgados + 1 if _lentos <= 2 else 0
		_quadros = 0
		_lentos = 0
		_gasto = 0.0


var minimo := 0
## A pessoa escolheu a qualidade nas Opções: o jogo não mexe mais nela sozinho
var fixo := false
## Valem até fechar o jogo, de uma partida para a outra
static var subiu := false
static var piso := 0
static var tela_30 := false
## No celular: quanto o campo já perdeu de definição por falta de fôlego
const APERTOS := [1.0, 0.86, 0.74]
static var aperto := 0
var _gasto := 0.0

func alivia(n: int) -> void:
	leveza = n
	var cel := minimo > 0
	for m in m_brilho:
		m.set_shader_parameter("halo", 0.0 if n < 2 else 1.0)
	get_viewport().msaa_3d = [Viewport.MSAA_2X if cel else Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED][n]
	_resolucao()
	ambiente.glow_enabled = n < 2
	particulas[0].visible = n < 3
	for f in fachos:
		f.visible = n < 2
	# Desligar a sombra refaz todos os materiais (0,8 s parado): em vez disso, nada mais projeta sombra
	sol.shadow_caster_mask = 0xFFFFFFFF if n < 3 else 0
	m_gente.next_pass = B.contorno() if n < 2 else null
	m_torre.next_pass = m_gente.next_pass
	m_peca.next_pass = m_gente.next_pass
	m_forte.next_pass = m_gente.next_pass
	m_solto.next_pass = m_gente.next_pass if n < 1 else null
	cenario_leve(n >= 1 or cel, n < 1)
	m_caminho.clear()
	_refaz_torres()
	# Celular: torres e personagens com menos triângulos, que na tela pequena não se nota
	for tipo in B.PECAS:
		for p in B.PECAS[tipo]:
			copias[tipo + "_" + p].mesh = B.malha(tipo + "_" + p, "_l" if n >= 1 or cel else "")
	if B.RIVAIS.has(chefe):
		for p in B.pecas(chefe):
			copias[chefe + "_" + p].mesh = B.malha(chefe + "_" + p, "_l" if n >= 2 else "")
	print("qualidade: nível ", n)


## Tela de celular tem pontos demais: o campo é desenhado com menos linhas; letras e botões continuam nítidos.
func _resolucao() -> void:
	var s: float = [1.0, 0.85, 0.65, 0.5][leveza]
	if minimo > 0:
		s = minf(s, maxf([900.0, 820.0, 640.0, 540.0][leveza] * APERTOS[aperto], 480.0) / maxf(get_window().size.y, 1.0))
	if not is_equal_approx(get_viewport().scaling_3d_scale, s):
		get_viewport().scaling_3d_scale = s


# ---------- conversa com a tela ----------

func tela(p: Vector2, y := 0.0) -> Vector2:
	return camera.unproject_position(lugar3(p, y))


## Ponto das regras embaixo do dedo.
func chao_em(na_tela: Vector2) -> Vector2:
	var o := camera.project_ray_origin(na_tela)
	var d := camera.project_ray_normal(na_tela)
	var q := o - d * (o.y / d.y)
	return Vector2(q.x * 50.0 + 500.0, q.z * 50.0 + 360.0)


## Em tela mais alta que 16:9 (tablet), abre a câmera para o desenho casar com o painel.
func ajusta(altura: float) -> void:
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(CAMPO_VISAO / 2.0)) * maxf(altura / 720.0, 1.0)))
	camera_espelho.fov = camera.fov
	_resolucao()
	var v := get_viewport().get_visible_rect().size
	espelho.size = Vector2i(int(360.0 * v.x / v.y), 360)
	espelho.render_target_update_mode = SubViewport.UPDATE_ONCE


## O próximo quadro confere todas as torres de novo. "?" nunca é igual a torre nenhuma, nem a lugar vazio:
## com "" a torre da partida passada ficava na tela, porque o lugar já parecia vazio.
func _refaz_torres() -> void:
	torre_qual.fill("?")


func limpa() -> void:
	_refaz_torres()
	mortos.clear()
	rumo.clear()
	vida_antes.clear()
	clarao.clear()
	nevoa.clear()
	desvio.clear()
	gelada.clear()
	cacos.clear()
	marcas.clear()
	coluna.clear()
	fumos.clear()
	lascas.clear()
	pisadas.clear()
	ferida = 0.0


## A torre do lugar "i" do mapa. Na Guerra os do rival vêm depois dos seus.
func _tr(c, i: int):
	var n: int = c.torres.size()
	if i < n:
		return c.torres[i]
	return outro.torres[i - n] if outro != null else null


## "lado" 1 é o campo do rival, só quando os dois estão na tela.
func ouve(ev: Dictionary, lado := 0) -> void:
	var castelo: Vector2 = M.forte2 if lado == 1 and M.has("forte2") else M.forte
	match ev.e:
		"tiro":
			var d: Vector2 = ev.p - ev.de
			giro_torre[ev.lugar] = atan2(d.x, d.y)
			if ev.get("dourado", false):
				_solta(lugar3(ev.p, 0.5), 16, Color(1.0, 0.95, 0.86, 1.8), 3.0, 3.6, 9.0, 0.10, 0.7)
				_estrela(lugar3(ev.p, 0.7), 1.1, Color(1.0, 0.95, 0.86, 1.7))
				_solta(lugar3(ev.de, _boca(ev.tipo, 1)), 8, Color(1.0, 0.95, 0.86, 1.6), 1.6, 2.2, 7.0, 0.08, 0.5)
			# Clarão na boca da torre
			var boca := lugar3(ev.de, _boca(ev.tipo, 1))
			var cb: Color = COR_TIRO[ev.tipo] if ev.caminho < 0 else COR_CAMINHO[ev.tipo][ev.caminho]
			if ev.tipo in ["balista", "braseiro", "caldeirao", "obelisco"]:
				_solta(boca, 5, Color(cb, 1.6), 1.1, 1.8, 5.0, 0.07, 0.4)
			elif ev.tipo == "sino":
				_sobe(lugar3(ev.de, 1.4), 5, Color(cb, 1.2), 0.5, 0.13, 0.9)
		"morreu":
			mortos.append({"tipo": ev.tipo, "p": ev.p, "t": 0.0, "g": rumo.get(ev.get("id", -1), 0.0), "id": ev.get("id", 0)})
			_estilhaca(ev)
		"ergueu":
			for m in mortos:
				if m.p.distance_to(ev.p) < 4.0:
					m.t = 99.0
		"construiu":
			for i in M.lugares.size():
				if M.lugares[i] == ev.p:
					nasce[i] = 0.0
			_solta(lugar3(ev.p, 0.3), 16, Color(1.0, 0.78, 0.35, 1.7), 2.2, 3.4, 8.0, 0.09, 0.8)
			_sobe(lugar3(ev.p, 0.5), 8, Color(1.0, 0.7, 0.3, 1.2), 0.7, 0.13, 1.2)
			_poeira(lugar3(ev.p), 9, 0.42, 1.0, 1.9)
			_voa_lasca(lugar3(ev.p, 0.3), 7, PEDRA, 2.0, 3.2, 0.09)
		"espada":
			_solta(lugar3(ev.p, 0.7), 7, Color(1.0, 0.82, 0.5, 2.0), 2.6, 2.0, 9.0, 0.07, 0.35)
			_estrela(lugar3(ev.p, 0.8), 0.55, Color(1.0, 0.85, 0.55, 1.7))
		"golpe":
			_solta(lugar3(ev.p, 0.4), 26, Color(1.0, 0.5, 0.14, 1.9), 4.2, 3.6, 8.0, 0.11, 0.9)
			_marca(ev.p, 1.9, 3.5, Color(0, 0, 0, 0.6))
			_poeira(lugar3(ev.p), 14, 0.42, 1.0, 3.6)
			_fumaca(lugar3(ev.p, 0.4), 7, Color(CINZA, 0.6), 0.36, 0.9, 1.7, 0.9, 1.0)
			_voa_lasca(lugar3(ev.p, 0.1), 12, PEDRA, 3.2, 4.6, 0.12)
			_marca(ev.p, 2.0, 1.6, Color(1.0, 0.35, 0.08, 0.8), true)
		"estourou":
			_solta(lugar3(ev.p, 0.6), 18, Color(1.0, 0.6, 0.15, 1.8), 3.4, 3.4, 9.0, 0.12, 0.8)
			_marca(ev.p, 1.5, 5.0, Color(0, 0, 0, 0.6))
			_fumaca(lugar3(ev.p, 0.6), 8, Color(0.36, 0.42, 0.14, 0.75), 0.45, 1.2, 1.6, 0.8, 0.8)
			_voa_lasca(lugar3(ev.p, 0.7), 9, Color(0.50, 0.26, 0.18), 2.6, 4.0, 0.11)
			_marca(ev.p, 1.6, 1.8, Color(0.75, 0.9, 0.2, 0.6), true)
		"ossos":
			var onde := lugar3(ev.p, VOO if ev.ar else 0.5)
			_solta(onde, 9, Color(1.0, 0.72, 0.4, 1.8), 3.2, 2.4, 8.0, 0.10, 0.55)
			_solta(onde, 5, Color(0.95, 0.9, 0.78, 1.5), 2.6, 3.2, 9.0, 0.09, 0.7)
			_voa_lasca(onde, 5, OSSO, 2.2, 3.2, 0.08, 0.9)
			if not ev.ar:
				_marca(ev.p, 1.1, 0.8, Color(1.0, 0.45, 0.12, 0.8), true)
		"reliquia":
			_solta(lugar3(ev.p, 1.6), 34, Color(1.0, 0.75, 0.35, 1.9), 3.4, 4.6, 7.0, 0.12, 1.3)
			_sobe(lugar3(ev.p, 0.3), 18, Color(1.0, 0.7, 0.3, 1.3), 1.4, 0.18, 1.9)
			_marca(ev.p, 3.0, 2.4, Color(1.0, 0.6, 0.2, 0.9), true)
		"chefe":
			var cor: Color = COR_RIVAL[ev.tipo]
			_solta(lugar3(ev.p, 0.2), 30, Color(cor, 1.8), 3.8, 4.2, 7.0, 0.13, 1.2)
			_sobe(lugar3(ev.p), 16, Color(cor.lightened(0.3), 1.3), 1.3, 0.2, 1.8)
			_marca(ev.p, 3.2, 3.0, Color(cor, 0.9), true)
			_poeira(lugar3(ev.p), 14, 0.6, 1.4, 3.0)
			_voa_lasca(lugar3(ev.p, 0.1), 10, PEDRA, 2.6, 4.4, 0.13)
		"poder":
			if ev.has("lugar"):
				gelada[ev.lugar] = true
			if ev.has("de"):
				_bate_no_chao(ev)
		"rajada":
			for q in ev.pontos:
				_marca(q, 0.7, 1.2, Color(0.55, 1.0, 0.4, 0.8), true)
			_solta(lugar3(ev.p, 1.4), 16, Color(0.7, 1.0, 0.45, 1.8), 2.0, 4.0, 7.0, 0.09, 0.7)
		"nevasca":
			_solta(lugar3(ev.p, 0.5), 40, Color(0.65, 0.92, 1.0, 2.0), 5.4, 2.6, 6.0, 0.11, 1.0)
			_sobe(lugar3(ev.p), 18, Color(0.8, 0.95, 1.0, 1.2), 2.2, 0.17, 1.7)
			_marca(ev.p, ev.raio / 50.0 * 1.1, 2.6, Color(0.45, 0.8, 1.0, 0.9), true)
			_fumaca(lugar3(ev.p, 0.25), 10, Color(0.80, 0.92, 1.0, 0.36), 0.5, 1.1, 3.6, 0.35)
			_voa_lasca(lugar3(ev.p, 0.4), 13, CRISTAL, 3.8, 3.8, 0.11, 1.5)
		"meteoro_caiu":
			var r: float = D.HEROIS.mago.meteoro.raio / 50.0
			_solta(lugar3(ev.p, 0.4), 42, Color(1.0, 0.5, 0.14, 2.0), 5.4, 5.0, 9.0, 0.14, 1.1)
			_sobe(lugar3(ev.p), 14, Color(1.0, 0.45, 0.12, 1.3), 1.2, 0.2, 1.6)
			_marca(ev.p, r * 1.3, 6.0, Color(0, 0, 0, 0.7))
			_fumaca(lugar3(ev.p, 0.5), 11, Color(CINZA, 0.85), 0.70, 1.5, 2.2, 1.5, 1.0)
			_poeira(lugar3(ev.p), 12, 0.5, 1.3, 4.2)
			_voa_lasca(lugar3(ev.p, 0.2), 18, Color(0.24, 0.19, 0.19), 4.0, 5.6, 0.14, 1.6)
			_marca(ev.p, r * 1.5, 2.6, Color(1.0, 0.34, 0.06, 1.0), true)
		"espinhos":
			_solta(lugar3(ev.p, 0.2), 10, Color(0.6, 0.45, 0.3, 1.2), 2.6, 3.0, 9.0, 0.12, 0.7)
			_poeira(lugar3(ev.p), 10, 0.36, 0.9, 2.4)
			_voa_lasca(lugar3(ev.p, 0.1), 10, LENHA, 2.4, 3.6, 0.09)
		"prece":
			var cor: Color = COR_PRECE[ev.id]
			_solta(lugar3(ev.p, 1.8), 36, Color(cor, 2.0), 3.2, 5.0, 8.0, 0.13, 1.3)
			_sobe(lugar3(ev.p, 0.3), 16, Color(cor, 1.3), 1.4, 0.19, 1.9)
			_marca(ev.p, 3.0, 2.4, Color(cor, 0.9), true)
			for q in ev.get("pontos", []):
				_solta(lugar3(q, 0.4), 10, Color(0.75, 0.92, 1.0, 2.0), 3.0, 3.0, 9.0, 0.08, 0.6)
				_marca(q, 0.9, 2.5, Color(0, 0, 0, 0.55))
		"chegou":
			if lado == 1:
				_solta(lugar3(castelo, 0.6), 24, Color(0.35, 1.0, 0.85, 1.8), 3.2, 3.8, 8.0, 0.12, 0.9)
				return
			ferida = 1.0
			_fumaca(lugar3(castelo, 0.6), 6, Color(CINZA, 0.7), 0.42, 1.2, 1.3, 1.0, 0.7)
			_voa_lasca(lugar3(castelo, 0.9), 9, PEDRA, 2.6, 3.8, 0.11)
			_solta(lugar3(castelo, 0.6), 20, Color(1.0, 0.25, 0.08, 1.8), 3.2, 3.8, 8.0, 0.12, 0.9)


## A luz de cada prece do Sem Fim
const COR_PRECE := {"ouro": Color(1.0, 0.8, 0.25), "furia": Color(1.0, 0.3, 0.12), "vela": Color(1.0, 0.62, 0.25), "gelo": Color(0.5, 0.85, 1.0), "raio": Color(0.6, 0.85, 1.0)}
## A cor da sua tropa e a da tropa do rival, quando as duas dividem o campo
const COR_MINHA := Color(0.25, 1.0, 0.85)
const COR_DELE := Color(1.0, 0.22, 0.16)
## A cor de cada tiro de torre sem caminho escolhido
const COR_TIRO := {"arqueiros": Color(1.0, 0.92, 0.75), "braseiro": Color(1.0, 0.5, 0.15), "sino": Color(0.62, 0.42, 1.0),
	"balista": Color(1.0, 0.8, 0.5), "obelisco": Color(0.45, 0.8, 1.0), "caldeirao": Color(0.4, 1.0, 0.18)}
## O que espirra de cada monstro quando cai
const COR_CACO := {"esqueleto": Color(0.95, 0.88, 0.7), "cao": Color(1.0, 0.45, 0.2), "cavaleiro": Color(1.0, 0.75, 0.4), "corvo": Color(0.55, 0.35, 1.0),
	"coveiro": Color(0.3, 1.0, 0.6), "inchado": Color(0.75, 0.9, 0.25), "fantasma": Color(0.5, 0.85, 1.0), "bruxa": Color(0.8, 0.35, 1.0)}

const LASCA_DE := {"cavaleiro": Color(0.42, 0.44, 0.52), "corvo": Color(0.16, 0.13, 0.22), "coveiro": Color(0.18, 0.28, 0.22), "cao": Color(0.36, 0.20, 0.16), "inchado": Color(0.50, 0.26, 0.18), "bruxa": Color(0.30, 0.18, 0.36)}

func _estilhaca(ev: Dictionary) -> void:
	var alto := VOO if ev.tipo in ["corvo", "dragao"] else 0.6
	var p := lugar3(ev.p, alto)
	if COR_RIVAL.has(ev.tipo) or D.CHEFES.has(ev.tipo):
		var cor: Color = COR_RIVAL.get(ev.tipo, Color(0.6, 0.3, 1.0))
		if cor.get_luminance() > 0.6:
			cor = Color(cor.r * 0.45, cor.g * 0.6, cor.b * 0.8)
		_solta(p, 46, Color(cor, 2.0), 5.0, 5.4, 8.0, 0.14, 1.6)
		_solta(p, 16, Color(1.0, 0.95, 0.85, 2.0), 3.4, 4.0, 8.0, 0.09, 1.1)
		_sobe(lugar3(ev.p), 26, Color(cor.lightened(0.35), 1.4), 1.5, 0.22, 2.4)
		_marca(ev.p, 2.6, 6.0, Color(0, 0, 0, 0.7))
		_fumaca(lugar3(ev.p, 0.6), 12, Color(cor.r * 0.35 + 0.1, cor.g * 0.35 + 0.1, cor.b * 0.35 + 0.1, 0.8), 0.7, 1.9, 2.0, 1.3)
		_poeira(lugar3(ev.p), 12, 0.6, 1.5, 3.6)
		_voa_lasca(p, 16, PEDRA, 3.6, 5.2, 0.13, 2.0)
		_marca(ev.p, 3.4, 3.0, Color(cor, 0.9), true)
		return
	_solta(p, 6, Color(COR_CACO.get(ev.tipo, Color.WHITE), 1.6), 2.3, 2.6, 9.0, 0.085, 0.65)
	if ev.tipo != "fantasma":
		if alto < 1.0:
			_poeira(p, 4, 0.30, 0.8, 1.1)
		_voa_lasca(p, 4, LASCA_DE.get(ev.tipo, OSSO), 1.9, 3.0, 0.075, 1.1)
	# A alma escapa e sobe
	cacos.append({"p": p, "v": Vector3(0, 0.7, 0), "t": 0.0, "dura": 1.1, "cor": Color(0.35, 1.0, 0.85, 1.5), "r": 0.24, "g": -2.4, "risca": false})
	for k in 3:
		cacos.append({"p": p - Vector3(0, 0.16 * (k + 1), 0), "v": Vector3(0, 0.6, 0), "t": 0.0, "dura": 1.0 - k * 0.12, "cor": Color(0.3, 0.95, 0.85, 0.9 - k * 0.2), "r": 0.17 - k * 0.03, "g": -2.3, "risca": false})


## O chefe acerta o chão e o poder chega: cada um com a sua matéria.
func _bate_no_chao(ev: Dictionary) -> void:
	var cor: Color = COR_RIVAL.get(chefe, Color.WHITE)
	var pe := lugar3(ev.de, 0.15)
	_solta(pe, 22, Color(cor, 1.9), 4.4, 3.0, 9.0, 0.12, 0.9)
	_marca(ev.de, 2.6, 2.2, Color(cor, 0.9), true)
	_marca(ev.de, 1.7, 4.0, Color(0, 0, 0, 0.55))
	_poeira(pe, 12, 0.5, 1.2, 3.8)
	_voa_lasca(pe, 9, PEDRA, 3.0, 4.6, 0.12)
	var la := lugar3(ev.p, 0.6)
	match ev.id:
		"gelo":
			la = lugar3(ev.p, 1.3)
			_solta(la, 24, Color(0.75, 0.95, 1.0, 2.0), 2.6, 3.4, 8.0, 0.11, 1.0)
			_sobe(la, 12, Color(0.8, 0.95, 1.0, 1.2), 0.8, 0.16, 1.6)
			_marca(ev.p, 1.9, 7.0, Color(0.5, 0.85, 1.0, 0.8), true)
			_fumaca(la, 7, Color(0.80, 0.92, 1.0, 0.6), 0.5, 1.4, 1.5, 0.4)
			_voa_lasca(la, 10, CRISTAL, 2.4, 3.8, 0.11, 1.5)
		"machado":
			_solta(la, 26, Color(1.0, 0.35, 0.2, 2.0), 3.6, 3.4, 9.0, 0.11, 0.9)
			_marca(ev.p, 1.4, 4.0, Color(0, 0, 0, 0.6))
		"teia":
			_solta(la, 18, Color(0.95, 0.95, 1.0, 1.6), 2.4, 2.0, 5.0, 0.07, 0.9)
		"imposto":
			# Moedas pulam do forte e outras caem em volta dele
			_solta(lugar3(M.forte, 1.6), 20, Color(1.0, 0.8, 0.25, 2.1), 2.4, 4.6, 9.0, 0.13, 1.2)
			_solta(lugar3(ev.de, 2.0), 16, Color(1.0, 0.8, 0.25, 2.0), 1.6, 2.4, 8.0, 0.12, 1.2)
		"execucao":
			for q in ev.onde:
				_solta(lugar3(q, 1.2), 18, Color(1.0, 0.3, 0.15, 1.9), 2.6, 3.0, 9.0, 0.11, 0.9)
				_marca(q, 1.8, 5.0, Color(0, 0, 0, 0.7))
		"milagre":
			_sobe(pe, 26, Color(1.0, 0.9, 0.55, 1.6), 1.2, 0.2, 2.2)
		"inverno":
			_solta(pe, 30, Color(0.75, 0.93, 1.0, 1.9), 6.0, 3.0, 5.0, 0.12, 1.5)
			_marca(ev.de, 5.0, 6.0, Color(0.5, 0.85, 1.0, 0.7), true)
		"guarda", "caes", "poco", "uivo":
			for k in 4:
				_solta(pe + Vector3(cos(k * 1.6), 0, sin(k * 1.6)) * 1.1, 8, Color(cor, 1.7), 1.2, 3.8, 9.0, 0.11, 0.9)
		"mare":
			for k in 10:
				var a := k * TAU / 10.0
				_solta(pe + Vector3(cos(a), 0, sin(a)) * 1.6, 4, Color(0.4, 0.95, 1.0, 1.7), 1.6, 4.2, 9.0, 0.12, 1.0)
		"choro", "ferro", "cego":
			_sobe(pe, 22, Color(cor.lightened(0.25), 1.4), 1.8, 0.2, 1.9)


## Ponta da arma ou topo da torre, de onde sai o tiro.
func _boca(tipo: String, nivel: int) -> float:
	return TORRE * {"arqueiros": 1.75 + nivel * 0.18, "braseiro": 1.4 + nivel * 0.15, "sino": 0.9, "balista": 1.3 + nivel * 0.2, "obelisco": 1.95 + nivel * 0.17, "caldeirao": 1.2 + nivel * 0.12}[tipo]


## "passo" é a fração do passo das regras já andada, para o movimento ficar liso.
func desenha(c, efeitos: Array, passo: float, recuos: Dictionary, marcado: int, alcance: float, alvo_heroi: bool, espada: float, tremor: float, dt: float) -> void:
	for k in conta:
		conta[k] = 0
	feitico = c.feitico
	ferida = maxf(ferida - dt * 1.6, 0.0)
	camera.h_offset = randf_range(-1, 1) * tremor * 0.012
	camera.v_offset = randf_range(-1, 1) * tremor * 0.012
	var vida := float(c.chama) / D.CHAMA
	chamas[0].set_meta("s", 0.35 + 0.95 * vida if vida > 0.0 else 0.001)
	fogo.light_color = Color(1.0, 0.45, 0.14).lerp(Color(1.0, 0.08, 0.05), ferida)
	fogo.light_energy = (0.5 + 1.7 * vida) * (1.0 + 0.15 * sin(t * 11.0) + 0.1 * sin(t * 17.3)) + ferida * 3.0
	# O forte pesa no chão, e a chama dele clareia em volta
	for q in [Vector3(0, 0, -0.7), Vector3(-1.12, 0, 0.6), Vector3(1.12, 0, 0.6), Vector3(0, 0, 0.7)]:
		_sombra(lugar3(M.forte) + q, 1.35, 0.55)
	if outro != null:
		var v2 := float(outro.chama) / D.CHAMA
		chama2.set_meta("s", 0.35 + 0.95 * v2 if v2 > 0.0 else 0.001)
		fogo2.light_energy = (0.5 + 1.7 * v2) * (1.0 + 0.15 * sin(t * 10.0 + 2.0))
		for q in [Vector3(0, 0, -0.7), Vector3(-1.12, 0, 0.6), Vector3(1.12, 0, 0.6), Vector3(0, 0, 0.7)]:
			_sombra(lugar3(M.forte2) + q, 1.35, 0.55)
	# Castelo ferido solta fumaça: quanto menos chama, mais escura
	if vida <= 0.5 and vida > 0.0 and randf() < dt * (5.0 - 6.0 * vida):
		_fumaca(lugar3(M.forte, 1.5) + Vector3([-1.1, 0.0, 1.1][randi() % 3], 0.5, 0.5), 1, Color(CINZA, 0.55), 0.34, 2.2, 0.15, 1.3, 0.25, 2.4)
	_torres(c, recuos, marcado, dt)
	if marcado >= 0 and alcance > 0.0:
		_anel(lugar3(M.lugares[marcado]), alcance / 50.0, Color(1.0, 0.72, 0.35, 0.8))
	for e in c.inimigos:
		_inimigo(e, passo, dt)
	if outro != null:
		for e in outro.inimigos:
			_inimigo(e, passo, dt, 1)
	estado = Color(0, 0, 0, 0)
	for m in mortos:
		m.t += dt
		_morto(m)
	mortos = mortos.filter(func(m): return m.t < D.CORPO_DURA)
	_heroi3(c.heroi, passo, alvo_heroi, espada, dt, c.heroi_tipo, 0, c.arma)
	if outro != null:
		_heroi3(outro.heroi, passo, false, espada2, dt, outro.heroi_tipo, 1)
	for m in c.muralhas + (outro.muralhas if outro != null else []):
		var p := lugar3(m.p)
		if m.has("lento"):
			_espinhos(p, m)
			continue
		var f: float = minf(m.t, 1.0)
		for k in 9:
			var a := TAU * k / 9.0
			_chama3(p + Vector3(cos(a) * 0.68, 0, sin(a) * 0.68), 0.62 * f)
		_chama3(p, 0.5 * f)
		_mancha(p + Vector3(0, 0.4, 0), 1.5, Color(1.0, 0.38, 0.1, 0.28 * f))
		_poca(p, 2.3, Color(1.0, 0.36, 0.08, 0.6 * f))
	_cerca(c)
	_brasas(c)
	if outro != null:
		_cerca(outro)
		_brasas(outro)
	for ef in efeitos:
		_efeito3(ef, c)
	_desenha_cacos(dt)
	_desenha_fumo(dt)
	for k in copias:
		copias[k].visible_instance_count = conta[k]


## A mesma pedra, puxada para a cor do caminho.
func _pedra_do_caminho(tipo: String, qual: int) -> Array:
	var k := tipo + str(qual)
	if not m_caminho.has(k):
		var cc: Color = COR_CAMINHO[tipo][qual]
		var par := [m_torre.duplicate(), m_peca.duplicate()]
		for m in par:
			m.set_shader_parameter("tinta_geral", Vector3(0.62, 0.62, 0.62) + Vector3(cc.r, cc.g, cc.b) * 0.62)
			m.set_shader_parameter("contorno", cc)
			m.set_shader_parameter("forca_contorno", 2.4)
			m.next_pass = m_torre.next_pass
			m.set_shader_parameter("dourado", 1.0 if tipo == "caldeirao" and qual == 1 else 0.0)
		m_caminho[k] = par
	return m_caminho[k]


## Torre com o item no nível 10: as mesmas cores, com acabamento melhor, e a coroa girando em cima.
func _caprichada(tipo: String, qual: int) -> Array:
	var k := "lenda_" + tipo + str(qual)
	if not m_caminho.has(k):
		var de: Array = _pedra_do_caminho(tipo, qual) if qual >= 0 else [m_torre, m_peca]
		var par := [de[0].duplicate(), de[1].duplicate()]
		for m in par:
			m.set_shader_parameter("lenda", 1.0)
			# Neve só um pouco: o trabalho da torre tem que aparecer
			m.set_shader_parameter("neve", float(m.get_shader_parameter("neve") if m.get_shader_parameter("neve") != null else 0.0) * 0.35)
			m.next_pass = m_torre.next_pass
		m_caminho[k] = par
	return m_caminho[k]


## Chão em chamas do Braseiro de Brasas.
func _brasas(c) -> void:
	for l in c.brasas:
		var b: Dictionary = c.brasas[l]
		var p := lugar3(b.p)
		var r: float = b.raio / 50.0
		var f: float = minf(b.t * 1.5, 1.0)
		_poca(p, r * 1.5, Color(1.0, 0.36, 0.06, 0.95 * f))
		for k in 8:
			var a: float = TAU * k / 8.0 + l
			var longe := r * (0.45 + 0.45 * absf(sin(k * 2.7 + l)))
			_chama3(p + Vector3(cos(a) * longe, 0, sin(a) * longe), (0.28 + 0.12 * sin(t * 6.0 + k)) * f)


## Estacas da Arqueira: saltam do chão, ficam e afundam quando o tempo acaba.
## O Espinheiro da Forja: estacas dos dois lados do fim da estrada. Ardem quando tem monstro entre elas.
func _cerca(c) -> void:
	var n: int = c.forja.get("espinheiro", 0)
	if n <= 0:
		return
	var fere: bool = c.inimigos.any(func(e): return not e.morto and e.pos.distance_to(c.forte) <= D.ESPINHEIRO_RAIO)
	for rota in c.estradas.size():
		var fim: float = c.tamanho(rota)
		for k in 4:
			var aqui: Vector2 = c.ponto(fim - 62.0 - k * 27.0, rota)
			var vai: Vector2 = (c.ponto(fim - 52.0 - k * 27.0, rota) - aqui).normalized()
			for s in [-1.0, 1.0]:
				var b := lugar3(aqui + vai.orthogonal() * s * 36.0)
				var dentro := lugar3(aqui) - b
				var alto := 1.35 + 0.05 * n
				_poe("estaca", Transform3D(Basis(Vector3.UP, atan2(-dentro.z, dentro.x)).scaled(Vector3.ONE * alto), b), Color.WHITE, Color(0, 0, 0, 0))
				if fere:
					_mancha(b + Vector3(0, 0.9, 0) + dentro * 0.5, 0.5, Color(1.0, 0.35, 0.10, 0.75 + 0.2 * sin(t * 12.0 + k * 2.0 + s)))


func _espinhos(p: Vector3, m: Dictionary) -> void:
	var sai := minf((D.HEROIS.arqueira.espinhos.dura - m.t) * 6.0, 1.0) * minf(m.t * 2.0, 1.0)
	var r: float = m.raio / 50.0
	_sombra(p, r * 1.15, 0.6 * sai)
	_anel(p, r, Color(0.5, 1.0, 0.35, 0.8 * sai))
	_poca(p, r * 1.3, Color(0.3, 0.9, 0.2, 0.45 * sai))
	for k in 24:
		var a := k * 2.4
		var longe := r * 0.95 * sqrt((k + 0.5) / 24.0)
		var b := p + Vector3(cos(a) * longe, 0, sin(a) * longe)
		var alto := (0.75 + 0.5 * absf(sin(k * 3.1))) * sai
		var ponta := b + Vector3(cos(a) * 0.20, alto, sin(a) * 0.20)
		_risco(b, ponta, 0.26, Color(0.35, 0.75, 0.2, 1.6))
		_rastro(b, ponta, 0.13, Color(0.9, 1.0, 0.6, 2.3))


func _torres(c, recuos: Dictionary, marcado: int, dt: float) -> void:
	for i in M.lugares.size():
		var tr = _tr(c, i)
		if tr == null and i >= c.torres.size():
			# Lugar livre do rival: só um círculo apagado
			if torre_qual[i] != "":
				torre_qual[i] = ""
				torres_no[i].visible = false
				pecas_no[i].visible = false
			_anel(lugar3(M.lugares[i]), 0.34, Color(0.75, 0.35, 1.0, 0.22))
			continue
		var p := lugar3(M.lugares[i])
		var qual := "" if tr == null else "%s_%d" % [tr.tipo, tr.nivel]
		var pe: MeshInstance3D = pecas_no[i]
		var rica: bool = tr != null and (c if i < c.torres.size() else outro).lenda(tr.tipo)
		var chave := qual if tr == null else "%s/%d/%s" % [qual, tr.caminho, rica]
		if chave != torre_qual[i]:
			torre_qual[i] = chave
			torres_no[i].visible = tr != null
			torres_no[i].material_override = m_torre
			pe.material_override = m_peca
			if tr != null and tr.caminho >= 0:
				coluna[i] = 1.0 if nasce[i] < 1.0 or t > 0.5 else 0.0
				var par := _pedra_do_caminho(tr.tipo, tr.caminho)
				torres_no[i].material_override = par[0]
				pe.material_override = par[1]
			if rica:
				var par := _caprichada(tr.tipo, tr.caminho)
				torres_no[i].material_override = par[0]
				pe.material_override = par[1]
			if tr != null:
				torres_no[i].mesh = B.malha(qual, "_l" if leveza >= 1 or minimo > 0 else "")
			pe.visible = tr != null and not tr.tipo in ["braseiro", "caldeirao"]
			if pe.visible:
				pe.mesh = B.malha("%s_peca_%d" % [tr.tipo, tr.nivel], "_l" if leveza >= 1 or minimo > 0 else "")
				pe.rotation = Vector3(0, giro_torre[i], 0) if tr.tipo != "sino" else Vector3.ZERO
		if tr == null:
			var f := 0.55 + 0.25 * sin(t * 3.0)
			_anel(p, 0.40, Color(1.0, 0.75, 0.4, 1.4 if marcado == i else f * 0.55))
			_mancha(p + Vector3(0, 0.1, 0), 0.32, Color(1.0, 0.75, 0.4, 0.9 if marcado == i else f * 0.4))
			continue
		# A torre sobe do chão, passa um pouco do ponto e assenta
		nasce[i] = minf(nasce[i] + dt * 2.6, 1.0)
		_sombra(p, 1.15, 0.75 * nasce[i])
		var n: float = nasce[i] - 1.0
		var sobe := 1.0 + 2.7 * n * n * n + 1.7 * n * n
		torres_no[i].scale = Vector3(lerpf(0.8, 1.0, sobe), maxf(sobe, 0.05), lerpf(0.8, 1.0, sobe)) * TORRE
		pe.scale = torres_no[i].scale
		var recuo: float = recuos.get(i, 0.0)
		var apagada: bool = tr.apagada > 0.0
		pe.position = p + Vector3(0, B.encaixe(tr.tipo, tr.nivel) * sobe * TORRE, 0)
		if outro != null and i >= c.torres.size():
			_anel(p + Vector3(0, 0.02, 0), 0.92, Color(0.75, 0.30, 1.0, 1.0))
		if rica and not apagada:
			_poe("coroa", Transform3D(Basis(Vector3.UP, t * 0.8 + i).scaled(Vector3.ONE * 1.15 * nasce[i]), p + Vector3(0, _boca(tr.tipo, tr.nivel) + {"sino": 2.1, "braseiro": 1.5, "obelisco": 1.35}.get(tr.tipo, 0.95) + 0.06 * sin(t * 2.0 + i), 0)), Color.WHITE, Color(0, 0, 0, 0))
		if c.furia > 0.0 and i < c.torres.size() and not apagada:
			# Prece da Fúria: a torre inteira em brasa
			var fu: float = minf(c.furia, 1.0)
			_anel(p + Vector3(0, 0.03, 0), 0.95 + 0.08 * sin(t * 12.0 + i), Color(1.0, 0.3, 0.1, 1.6 * fu))
			_mancha(p + Vector3(0, 0.9, 0), 1.2, Color(1.0, 0.28, 0.08, 0.45 * fu))
			for k in 3:
				var a := t * 4.0 + TAU * k / 3.0
				_chama3(p + Vector3(cos(a) * 0.8, 0.05, sin(a) * 0.8), 0.34 * fu)
		if tr.caminho >= 0 and not apagada:
			# Marca do caminho: anel na base e faíscas em volta. Três no primeiro, uma maior no segundo
			var cc: Color = COR_CAMINHO[tr.tipo][tr.caminho]
			_anel(p + Vector3(0, 0.03, 0), 1.02, Color(cc, 0.95 + 0.25 * sin(t * 2.5 + i)))
			_poca(p, 1.5, Color(cc, 0.22))
			if leveza < 3:
				_final(tr, i, p, recuo, dt)
			_coluna(i, p, cc, dt)
		match tr.tipo:
			"braseiro":
				if not apagada:
					var y: float = (1.17 + tr.nivel * 0.15) * TORRE
					_chama3(p + Vector3(0, y, 0), 0.74 + tr.nivel * 0.16 + recuo * 0.3)
					var viva := 1.0 + 0.10 * sin(t * 11.0 + i * 2.0) + 0.07 * sin(t * 17.3 + i)
					_mancha(p + Vector3(0, y + 0.3, 0), 1.0, Color(1.0, 0.42, 0.12, 0.34 * viva))
					_poca(p + Vector3(0, 0, 0.35), 1.9 + tr.nivel * 0.25, Color(1.0, 0.36, 0.08, 0.40 * viva))
					if tr.nivel == 2:
						for lado in [-1.0, 1.0]:
							_chama3(p + Vector3(lado * 0.52, 0.72 * sobe, 0.32) * TORRE, 0.3)
			"sino":
				# Balança de leve ao vento e forte quando toca; as runas pulsam junto
				pe.rotation = Vector3(sin(t * 10.0) * recuo * 0.55 + sin(t * 1.3 + i) * 0.04, 0, 0)
				if not apagada:
					_mancha(p + Vector3(0, 1.55 + tr.nivel * 0.15, 0), 0.6 + 0.12 * tr.nivel, Color(0.62, 0.36, 1.0, 0.16 + 0.06 * sin(t * 2.2 + i) + recuo * 0.5))
			"obelisco":
				# O cristal flutua e gira; quando solta o raio, dá um tranco e acende
				pe.position.y += (0.05 * sin(t * 1.8 + i) + recuo * 0.08) * TORRE
				pe.rotation = Vector3(0, t * 0.9 + i, 0)
				if not apagada:
					var y: float = pe.position.y
					_mancha(Vector3(p.x, y, p.z), 0.75 + 0.1 * tr.nivel + recuo * 0.5, Color(0.25, 0.7, 1.0, 0.30 + 0.06 * sin(t * 5.0 + i) + recuo * 0.8))
					_poca(p + Vector3(0, 0, 0.3), 1.5, Color(0.15, 0.5, 1.0, 0.16 + recuo * 0.35))
			"caldeirao":
				if not apagada:
					var y: float = (1.12 + tr.nivel * 0.12) * TORRE * sobe
					var caldo := Color(1.0, 0.72, 0.15) if tr.caminho == 1 else Color(0.35, 1.0, 0.2)
					_mancha(p + Vector3(0, y, 0), 0.85, Color(caldo, 0.26 + 0.05 * sin(t * 3.1 + i) + recuo * 0.5))
					# Bolhas de vapor subindo
					for k in 4:
						var v := fmod(t * 0.55 + k * 0.25 + i * 0.13, 1.0)
						_mancha(p + Vector3(sin(k * 2.4 + i) * 0.22, y + v * 0.9, cos(k * 1.9) * 0.15), 0.12 + 0.2 * v, Color(caldo, 0.34 * sin(v * PI)))
					_poca(p + Vector3(0, 0, 0.35), 1.5, Color(caldo, 0.20))
			"arqueiros":
				# Vira para o alvo, inclina para trás ao soltar a flecha e respira
				pe.rotation.y = lerp_angle(pe.rotation.y, giro_torre[i] + sin(t * 0.6 + i) * 0.06, 1.0 - exp(-dt * 12.0))
				pe.rotation.x = -recuo * 0.16 + sin(t * 2.0 + i) * 0.015
			"balista":
				pe.rotation.y = lerp_angle(pe.rotation.y, giro_torre[i], 1.0 - exp(-dt * 14.0))
				pe.position -= Vector3(sin(pe.rotation.y), 0, cos(pe.rotation.y)) * recuo * 0.14
		if not apagada:
			gelada.erase(i)
		elif gelada.has(i):
			_mancha(p + Vector3(0, 0.9, 0.3), 1.35, Color(0.55, 0.85, 1.0, 0.85))
			_anel(p, 0.85, Color(0.7, 0.92, 1.0, 1.6))
			# Estacas de gelo em volta
			for k in 7:
				var a: float = TAU * k / 7.0 + i
				var b := p + Vector3(cos(a), 0, sin(a)) * 0.78
				_rastro(b, b + Vector3(cos(a) * 0.12, 0.55 + 0.3 * absf(sin(k * 2.3)), sin(a) * 0.12), 0.20, Color(0.75, 0.95, 1.0, 1.7))
		else:
			_mancha(p + Vector3(0, 1.0, 0.3), 1.0, Color(0.45, 0.2, 1.0, 0.8))
			_anel(p, 0.75 + 0.08 * sin(t * 8.0), Color(0.6, 0.3, 1.0, 1.3))


## Quanto falta da coluna de luz de cada torre que acabou de chegar ao último nível (1 a 0)
var coluna := {}

func _coluna(i: int, p: Vector3, cor: Color, dt: float) -> void:
	var q: float = coluna.get(i, 0.0)
	if q <= 0.0:
		return
	if q >= 1.0:
		_solta(p + Vector3(0, 1.0, 0), 26, Color(cor, 2.0), 3.4, 4.6, 7.0, 0.11, 1.0)
		_estrela(p + Vector3(0, 1.5, 0), 1.8, Color(cor.lightened(0.3), 2.0))
		_poeira(p, 9, 0.45, 1.1, 3.0)
	coluna[i] = q - dt * 0.9
	var abre := 1.0 - q
	_risco(p, p + Vector3(0, 6.5, 0), 1.7 * q, Color(cor, 0.8 * q))
	_risco(p, p + Vector3(0, 6.5, 0), 0.5 * q, Color(cor.lightened(0.6), 1.8 * q))
	for k in 2:
		_anel(p + Vector3(0, 0.05 + k * 1.4 * abre, 0), (1.0 + 1.6 * abre) * (1.0 - 0.3 * k), Color(cor, 2.0 * q))


## A marca de cada caminho do último nível: dá para saber de longe qual torre é.
func _final(tr, i: int, p: Vector3, recuo: float, dt: float) -> void:
	var cor: Color = COR_CAMINHO[tr.tipo][tr.caminho]
	var topo := _boca(tr.tipo, 2)
	match "%s%d" % [tr.tipo, tr.caminho]:
		"arqueiros0":
			# Chuva: flechas em chamas esperam em volta, de ponta para cima
			for k in 5:
				var a := t * 0.9 + i + TAU * k / 5.0
				var b := p + Vector3(cos(a) * 0.98, topo * 0.72 + 0.10 * sin(t * 2.4 + k * 1.7), sin(a) * 0.98)
				_rastro(b - Vector3(0, 0.42, 0), b, 0.09, Color(1.0, 0.70, 0.35, 1.7))
				_chama3(b - Vector3(0, 0.06, 0), 0.20 + 0.10 * recuo)
		"arqueiros1":
			# Águia: uma ave de luz dá voltas por cima da torre
			var a := t * 1.5 + i
			var c := p + Vector3(cos(a) * 0.85, topo + 0.95 + 0.12 * sin(t * 2.0), sin(a) * 0.85)
			var frente := Vector3(-sin(a), 0, cos(a))
			var lado := Vector3(cos(a), 0, sin(a))
			var bate := sin(t * 7.0) * 0.26
			_rastro(c - frente * 0.62, c + frente * 0.40, 0.24, Color(cor, 1.9))
			for s in [-1.0, 1.0]:
				var meio: Vector3 = c + lado * s * 0.42 + Vector3(0, 0.12 + bate * 0.5, 0)
				_rastro(meio + lado * s * 0.62 - frente * 0.34 + Vector3(0, bate - 0.06, 0), meio, 0.24, Color(cor, 1.7))
				_rastro(meio, c, 0.26, Color(cor, 1.7))
			_mancha(c, 0.42, Color(cor, 0.55))
		"braseiro0":
			# Inferno: a chama vira um redemoinho alto
			for k in 5:
				var v := k / 5.0
				var a := t * 5.0 + k * 1.5
				_chama3(p + Vector3(cos(a) * 0.20 * (1.0 + v), topo + 0.15 + v * 1.35, sin(a) * 0.20 * (1.0 + v)), 0.62 - 0.30 * v + recuo * 0.15)
			if randf() < dt * 3.0:
				_fumaca(p + Vector3(0, topo + 1.7, 0), 1, Color(CINZA, 0.45), 0.26, 1.3, 0.1, 1.5, 0.35, 1.6)
		"braseiro1":
			# Brasas: roda de fogo no chão e carvões que pulam
			for k in 8:
				var a := TAU * k / 8.0 + t * 0.5
				_chama3(p + Vector3(cos(a), 0.02, sin(a)) * Vector3(1.05, 1.0, 1.05), 0.24 + 0.07 * sin(t * 6.0 + k * 2.0))
			if randf() < dt * 3.5:
				_voa_lasca(p + Vector3(0, topo + 0.1, 0), 1, Color(3.0, 0.9, 0.2), 1.3, 2.4, 0.055, 1.0)
		"sino0":
			# Fúnebre: três almas sobem em espiral
			for k in 3:
				var v := fmod(t * 0.32 + k / 3.0 + i * 0.17, 1.0)
				var a := v * 7.0 + k * 2.1
				var b := p + Vector3(cos(a) * 0.9, 0.3 + v * (topo + 1.0), sin(a) * 0.9)
				var a0 := a - 0.75
				var b0 := p + Vector3(cos(a0) * 0.9, 0.3 + (v - 0.107) * (topo + 1.0), sin(a0) * 0.9)
				var luz := sin(v * PI)
				_rastro(b0, b, 0.24, Color(cor, 1.5 * luz))
				_mancha(b, 0.26, Color(cor.lightened(0.45), 1.6 * luz))
		"sino1":
			# Silêncio: coroa de cristais de gelo parada no ar
			for k in 7:
				var a := t * 0.45 + TAU * k / 7.0
				var b := p + Vector3(cos(a) * 0.95, topo * 0.88 + 0.06 * sin(t * 1.6 + k), sin(a) * 0.95)
				_poe("lasca", Transform3D((Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.25)).scaled(Vector3(0.15, 0.42 + 0.12 * recuo, 0.15)), b), CRISTAL * 1.25)
				_mancha(b, 0.20, Color(cor, 0.75))
			_anel(p + Vector3(0, topo * 0.88, 0), 0.95, Color(cor, 0.65 + recuo))
		"balista0":
			# Lança: a energia corre pelo trilho e se junta na ponta
			var d := Vector3(sin(giro_torre[i]), 0, cos(giro_torre[i]))
			var b := p + Vector3(0, topo, 0)
			_risco(b - d * 0.5, b + d * 1.0, 0.16 + 0.10 * recuo, Color(cor, 1.5))
			for k in 3:
				var v := fmod(t * 1.3 + k / 3.0, 1.0)
				_mancha(b + d * (-0.5 + 1.5 * v), 0.13 + 0.10 * v, Color(cor.lightened(0.3), 1.6 * v))
			_mancha(b + d * 1.0, 0.34 + 0.05 * sin(t * 9.0), Color(cor, 1.3))
		"balista1":
			# Matadora: mira vermelha no chão, na direção de quem ela caça
			var d := Vector3(sin(giro_torre[i]), 0, cos(giro_torre[i]))
			var b := p + Vector3(0, topo, 0)
			var fim := p + d * 2.5 + Vector3(0, 0.05, 0)
			_risco(b + d * 0.6, fim, 0.06, Color(cor, 1.5 + 0.4 * sin(t * 6.0)))
			_anel(fim, 0.26 + 0.05 * sin(t * 4.0), Color(cor, 1.8))
			_anel(fim, 0.11, Color(cor, 1.8))
			_mancha(b + d * 0.7, 0.36 + 0.5 * recuo, Color(cor, 1.2))
		"obelisco0":
			# Tempestade: nuvem própria, com raios que descem para o cristal
			var nuvem := p + Vector3(0, topo + 1.25, 0)
			for k in 5:
				var a := k * 1.256 + t * 0.35
				var b := nuvem + Vector3(cos(a) * 0.48, 0.07 * sin(t * 1.3 + k * 2.0), sin(a) * 0.30)
				_poe("fumo", Transform3D((camera.basis * Basis(Vector3.BACK, sin(t * 0.3 + k))).scaled(Vector3.ONE * (0.98 + 0.10 * sin(k * 2.3))), b), Color(0.24, 0.30, 0.46, 0.68), Color(0.18, 0.0, fmod(k * 0.237 + i * 0.11, 1.0)))
			if fmod(t * 1.7 + i * 0.37, 1.0) < 0.24 or recuo > 0.3:
				var ant := nuvem
				var vez := int(t * 16.0)
				for s in range(1, 5):
					var pt := nuvem.lerp(p + Vector3(0, topo, 0), s / 4.0) + (Vector3(sin(s * 9.1 + vez * 3.7), 0, cos(s * 5.3 + vez * 2.9)) * 0.16 if s < 4 else Vector3.ZERO)
					_risco(ant, pt, 0.10, Color(0.75, 0.90, 1.0, 2.2))
					ant = pt
				_mancha(nuvem, 0.95, Color(0.4, 0.65, 1.0, 0.6))
		"obelisco1":
			# Fulminante: feixe até o céu e dois aros cruzados girando
			var b := p + Vector3(0, topo, 0)
			_risco(b, b + Vector3(0, 5.0, 0), 0.26 + 0.6 * recuo, Color(0.55, 0.75, 1.0, 0.55 + 0.12 * sin(t * 8.0) + recuo))
			_risco(b, b + Vector3(0, 5.0, 0), 0.07, Color(1.0, 1.0, 1.0, 1.2))
			for k in 10:
				var a := TAU * k / 10.0 + t * 2.0
				for s in [-1.0, 1.0]:
					_mancha(b + Vector3(cos(a) * 0.72, sin(a) * 0.36 * s, sin(a) * 0.62), 0.12, Color(cor, 1.3))
		"caldeirao0":
			# Praga: o caldo transborda, escorre e vira névoa no chão
			for k in 6:
				var a := TAU * k / 6.0 + i
				var v := fmod(t * 0.6 + k * 0.37, 1.0)
				var b := p + Vector3(cos(a) * 0.66, topo * (1.0 - v * v), sin(a) * 0.66)
				_rastro(b + Vector3(0, 0.30, 0), b, 0.13, Color(cor, 1.6))
			if randf() < dt * 3.0:
				var a := randf() * TAU
				_fumaca(p + Vector3(cos(a), 0.2, sin(a)) * Vector3(0.9, 1, 0.9), 1, Color(0.24, 0.55, 0.12, 0.42), 0.30, 1.8, 0.4, 0.12)
		"caldeirao1":
			# Ouro Podre: moedas girando em volta
			for k in 7:
				var a := t * 1.1 + TAU * k / 7.0
				var b := p + Vector3(cos(a) * 0.92, topo * 0.95 + 0.20 * sin(t * 1.8 + k * 1.9), sin(a) * 0.92)
				_poe("moeda", Transform3D((Basis(Vector3.UP, t * 4.0 + k) * Basis(Vector3.RIGHT, PI / 2.0)).scaled(Vector3.ONE * 0.145), b), Color(1.25, 0.88, 0.26))
				if fmod(t * 0.8 + k * 0.31, 1.0) < 0.12:
					_mancha(b, 0.30, Color(1.0, 0.9, 0.5, 1.8))


func _vira(id: int, de: Vector2, para: Vector2, dt: float) -> float:
	var g: float = rumo.get(id, PI / 2.0)
	if para.distance_squared_to(de) > 0.0004:
		var d := para - de
		g = lerp_angle(g, atan2(d.x, d.y), 1.0 - exp(-dt * 10.0))
	rumo[id] = g
	return g


## golpe: -1 sem atacar, senão 0 a 1 ao longo do ataque. Devolve onde ficou o braço da arma.
func _corpo(tipo: String, x: Transform3D, fase: float, golpe: float, cor: Color, anda: float, id := 0, antes := "") -> Transform3D:
	var braco := x
	for p in B.pose(tipo, x, fase, anda, golpe, t):
		_poe(antes + tipo + "_" + B.qual(tipo, p[0], id), p[1], cor)
		if p[0] == "braco":
			braco = p[1]
	return braco


func _inimigo(e, passo: float, dt: float, dono := 0) -> void:
	var px: Vector2 = e.antes.lerp(e.pos, passo)
	var d: Dictionary = B.CORPOS[e.tipo]
	var g := _vira(e.id, e.antes, e.pos, dt)
	var esc: float = d.esc * tamanho
	var p := lugar3(px)
	var fase: float = e.prog * (0.16 if e.tipo != "cao" else 0.12) + e.id
	var cor := Color.WHITE
	# O último da lista é o que aparece; a cor sobe dos pés, sem apagar o desenho do monstro
	var qual := Color(0, 0, 0, 0)
	if e.erguido:
		qual = Color(0.2, 1.0, 0.55, 0.6)
	if feitico.has("ferro"):
		qual = Color(1.0, 0.72, 0.2, 0.7)
	if e.lento_tempo > 0.0:
		qual = Color(0.52, 0.32, 1.0, 0.85)
	if e.queima_tempo > 0.0:
		qual = Color(1.0, 0.34, 0.06, 0.9)
	if e.acido_tempo > 0.0:
		qual = Color(1.0, 0.68, 0.10, 0.95) if e.cobica > 0.0 else Color(0.36, 1.0, 0.10, 0.95)
	if e.parado > 0.0:
		qual = Color(0.45, 0.85, 1.0, 1.0)
	# No chefe os efeitos só tingem de leve: a roupa dele é o que diz quem ele é
	if D.CHEFES.has(e.tipo):
		qual.a *= 0.45
	estado = qual
	# Clarão branco em quem apanha
	if e.vida < vida_antes.get(e.id, e.vida) - e.vida_max * 0.03:
		clarao[e.id] = 1.0
	if e.briga and randf() < dt * 1.8:
		_solta(p + Basis(Vector3.UP, g).z * 0.4 + Vector3(0, 0.6 * esc, 0), 5, Color(1.0, 0.85, 0.5, 1.9), 2.0, 1.8, 9.0, 0.06, 0.35)
	vida_antes[e.id] = e.vida
	var cl: float = clarao.get(e.id, 0.0)
	if cl > 0.0:
		clarao[e.id] = cl - dt * 6.0
		cor = cor.lerp(Color(3.2, 2.8, 2.4), clampf(cl, 0.0, 1.0) * 0.8)
	# Quem anda junto não pisa no mesmo lugar
	if not D.CHEFES.has(e.tipo):
		# Cada um na sua fila, da esquerda para a direita da estrada: o bando não vira um bolo
		var fila := fposmod(e.id * 0.618, 1.0) - 0.5
		var fora := Basis(Vector3.UP, g).x * fila * (1.5 if e.ar else 0.95) + Vector3(0, 0, sin(e.id * 1.7) * 0.10)
		p += fora
		desvio[e.id] = Vector2(fora.x, fora.z) * 50.0
	# Quem apanha é jogado para trás, no corpo inteiro
	var tranco := clampf(cl, 0.0, 1.0) * (0.15 if D.CHEFES.has(e.tipo) else 0.45)
	var gira := Basis(Vector3.UP, g)
	p -= gira.z * tranco * 0.22
	var pe := (gira * Basis(Vector3.RIGHT, -tranco)).scaled(Vector3.ONE * esc * (1.0 + 0.10 * sin(e.id * 5.3)) if not D.CHEFES.has(e.tipo) else Vector3.ONE * esc)
	var some := 0.0
	if e.tipo == "fantasma" or e.sumido or nevoa.has(e.id):
		some = move_toward(nevoa.get(e.id, 0.0), 1.0 if e.sumido else 0.0, dt * 4.0)
		nevoa[e.id] = some
	_sombra(p, (0.42 if e.ar else 0.50) * esc, (0.30 if e.ar else 0.48) * (1.0 - some))
	if e.ar:
		p.y = VOO + (0.55 if e.tipo == "dragao" else 0.0) + sin(t * 3.0 + e.id) * 0.1
		_corpo(e.tipo, Transform3D(pe, p), e.id, -1.0, cor, 1.0)
		if e.tipo == "dragao":
			_mancha(p, 2.3, Color(0.45, 0.15, 0.95, 0.42))
			_poca(Vector3(p.x, 0, p.z), 2.2, Color(0.45, 0.15, 0.95, 0.25))
	elif some > 0.0:
		# Desmancha em névoa: o corpo afina e sobram só o véu e um brilho andando
		if some < 1.0:
			_corpo(e.tipo, Transform3D(pe * Basis.from_scale(Vector3(1.0 - some * 0.7, 1.0 + some * 0.35, 1.0 - some * 0.7)), p), fase, -1.0, cor.lerp(Color(0.45, 0.8, 0.95), some), 1.0, e.id)
		for k in 3:
			_mancha(p + Vector3(sin(t * 2.0 + k * 2.1) * 0.22, 0.35 + k * 0.35, cos(t * 1.7 + k) * 0.12), 0.42, Color(0.35, 0.7, 0.95, 0.13 * some))
	else:
		var golpe := fmod(t * 1.25 + e.id * 0.37, 1.0) if e.preso or e.briga else -1.0
		if COR_RIVAL.has(e.tipo) and preparo(e) >= 0.0:
			golpe = B.GOLPE_CHEFE + preparo(e)  # ergue a arma enquanto anuncia o golpe
		_corpo(e.tipo, Transform3D(pe, p), fase, golpe, cor, 0.0 if e.preso or e.briga else 1.0, e.id)
		# Quem é pesado levanta poeira a cada passo
		if d.has("quadril") and e.tipo != "esqueleto" and not e.preso and not e.briga and dt > 0.0:
			var pisou := int(floorf(fase / PI))
			if pisadas.get(e.id, pisou) != pisou:
				_poeira(p, 3 if D.CHEFES.has(e.tipo) else 1, 0.34 if D.CHEFES.has(e.tipo) else 0.2, 0.7, 0.4)
			pisadas[e.id] = pisou
		if COR_RIVAL.has(e.tipo):
			_aura_do_rival(e, p, gira)
		elif e.tipo == "rei":
			_mancha(p + Vector3(0, 1.4, -0.4), 1.9, Color(0.4, 0.15, 0.9, 0.4))
		elif e.tipo == "coveiro":
			_mancha(p + Vector3(0, 1.3, 0), 0.5, Color(0.25, 0.9, 0.6, 0.45))
		elif e.tipo == "bruxa":
			_mancha(p + Vector3(0, 1.5, 0), 0.6, Color(0.7, 0.3, 1.0, 0.45))
		elif e.tipo == "inchado":
			_mancha(p + Vector3(0, 0.9, 0.2), 0.75, Color(1.0, 0.45, 0.1, 0.34 + 0.08 * sin(t * 6.0 + e.id)))
		elif e.tipo == "fantasma":
			_mancha(p + Vector3(0, 0.9, 0), 0.7, Color(0.3, 0.7, 0.95, 0.14))
	if e.acido_tempo > 0.0:
		_mancha(p + Vector3(0, (VOO if e.ar else 0.0) + 0.4 * esc, 0.1), 0.45, Color(1.0, 0.78, 0.2, 0.55) if e.cobica > 0.0 else Color(0.4, 1.0, 0.2, 0.45))
		if e.veneno > 0.0:
			for k in 3:
				var v := fmod(t * 0.9 + k * 0.33 + e.id * 0.21, 1.0)
				_mancha(p + Vector3(sin(k * 2.1 + e.id) * 0.25, 0.5 + v * 1.1, 0.1), 0.13, Color(0.5, 1.0, 0.25, 1.1 * (1.0 - v)))
	if e.parado > 0.0:
		# Preso no Silêncio: aro de gelo na altura do peito e no chão
		_anel(p, 0.62, Color(0.6, 0.9, 1.0, 1.7))
		_mancha(p + Vector3(0, 0.8, 0.1), 0.75, Color(0.55, 0.88, 1.0, 0.7))
	if feitico.has("mare") and not e.ar:
		var tras := -gira.z
		for k in 2:
			_rastro(Vector3(p.x, 0.25 + k * 0.4, p.z) + tras * 0.9, Vector3(p.x, 0.25 + k * 0.4, p.z) + tras * 0.2, 0.12, Color(0.3, 0.85, 1.0, 0.8))
	if e.queima_tempo > 0.0:
		_chama3(p + Vector3(0, 0.35 * esc, 0.1), 0.42)
	if outro != null:
		_anel(Vector3(p.x, 0, p.z), 0.40 * esc, Color(COR_MINHA if dono == 1 else COR_DELE, 1.3))
		_poca(p, 0.62 * esc, Color(COR_MINHA if dono == 1 else COR_DELE, 0.30))
	elif e.enviado:
		_anel(Vector3(p.x, 0, p.z), 0.36 * esc, cor_enviado)


## A cor de cada rival em campo: luz em volta, anel no chão e golpe
const COR_RIVAL := {
	"escudeiro": Color(1.0, 0.45, 0.15), "monge": Color(0.25, 1.0, 0.85), "barao": Color(1.0, 0.15, 0.10), "irmas": Color(0.75, 0.35, 1.0),
	"carrasco": Color(0.35, 0.60, 1.0), "rainha": Color(0.60, 0.90, 1.0), "bispo": Color(1.0, 0.65, 0.20), "senhor": Color(1.0, 0.35, 0.12),
	"viuva": Color(0.85, 0.88, 1.0), "afogado": Color(0.15, 0.95, 0.90),
}

var pisadas := {}

## De 0 a 1 enquanto o rival prepara o golpe dele; -1 fora disso.
static func preparo(e) -> float:
	var passou: float = D.INIMIGOS[e.tipo].cada * (D.REI.cada if e.furioso else 1.0) - e.relogio
	var q := passou / D.PODER_AVISO
	return q if q >= 0.0 and q <= 1.25 else -1.0


var passos := {}

func _aura_do_rival(e, p: Vector3, gira: Basis) -> void:
	var c: Color = COR_RIVAL[e.tipo]
	# Perto de soltar o golpe a luz cresce
	var q := preparo(e)
	var perto := q if q >= 0.0 and q <= 1.0 else 0.0
	_mancha(p + Vector3(0, 1.3, -1.2), 1.7 + perto * 0.5, Color(c, 0.10 + 0.16 * perto))
	_poca(p, 1.9, Color(c, 0.22 + 0.25 * perto))
	_anel(p + Vector3(0, 0.03, 0), 0.85 + 0.06 * sin(t * 3.0), Color(c, 1.1))
	if not e.preso and e.tipo != "irmas" and leveza < 3:
		var pisa := int(e.prog * (0.16 / PI))
		if pisa != passos.get(e.id, pisa):
			_solta(p + Vector3(0, 0.05, 0), 6, Color(c.lerp(Color(0.75, 0.66, 0.6), 0.6), 0.7), 1.5, 0.9, 5.0, 0.14, 0.5, false)
		passos[e.id] = pisa
	if e.furioso:
		# Enfurecido: arde da cintura para cima e o chão fica vermelho
		_poca(p, 2.3, Color(1.0, 0.16, 0.05, 0.42 + 0.12 * sin(t * 7.0)))
		for k in 5:
			var a := t * 1.3 + TAU * k / 5.0
			_chama3(p + Vector3(cos(a) * 0.75, 0.05, sin(a) * 0.75), 0.42)
	if feitico.has("escudo"):
		# O Escudo Negro: três placas de luz girando
		_anel(p + Vector3(0, 0.05, 0), 1.25, Color(0.55, 0.65, 1.0, 1.6))
		_mancha(p + Vector3(0, 1.0, 0), 2.0, Color(0.35, 0.45, 1.0, 0.40))
		for k in 3:
			var a := t * 2.4 + TAU * k / 3.0
			_mancha(p + Vector3(cos(a) * 1.05, 0.95, sin(a) * 1.05), 0.75, Color(0.7, 0.8, 1.0, 1.1))
	if perto > 0.0:
		# Anel que fecha sobre ele: quando encosta, o golpe sai
		_anel(p + Vector3(0, 0.04, 0), lerpf(2.6, 0.85, perto), Color(c, 0.5 + 1.6 * perto))
		for k in 8:
			var b := k * TAU / 8.0 + t * 2.0
			var longe := fmod(perto * 3.0 + k * 0.125, 1.0)
			_mancha(p + Vector3(cos(b), 0, sin(b)) * lerpf(2.2, 0.3, longe) + Vector3(0, 0.3 + longe * 1.8, 0), 0.16, Color(c.lightened(0.3), 1.5 * longe))
	for k in 5:
		# Poeira que sobe em volta: neve na Rainha, gotas no Afogado, brasas nos outros
		var v := fmod(t * 0.45 + k * 0.2 + e.id * 0.13, 1.0)
		var a := k * 1.9 + t * 0.8
		var alto := (1.0 - v if e.tipo == "rainha" else v) * 2.4
		_mancha(p + Vector3(cos(a) * 0.75, 0.15 + alto, sin(a) * 0.75), 0.13, Color(c.lightened(0.2), 1.3 * sin(v * PI)))
	if e.tipo in ["bispo", "irmas", "rainha", "afogado"]:
		_mancha(p + gira * Vector3(-0.45, 1.75, 0.75), 0.34 + 0.25 * perto, Color(c, 0.5 + 0.15 * sin(t * 9.0)))
	elif e.tipo == "monge":
		_mancha(p + gira * Vector3(-0.5, 1.35, 0.8), 0.42 + 0.3 * perto, Color(c, 0.6))


func _morto(m: Dictionary) -> void:
	var esc: float = B.CORPOS[m.tipo].esc
	if COR_RIVAL.has(m.tipo):
		# O rival primeiro cai de joelhos; só depois tomba e se desfaz
		if m.t < CAI_CHEFE:
			var q: float = m.t / CAI_CHEFE
			var g := Basis(Vector3.UP, m.g) * Basis(Vector3.RIGHT, 0.32 * smoothstep(0.0, 0.5, q)) * Basis(Vector3.BACK, sin(m.t * 38.0) * 0.03)
			var onde := lugar3(m.p) - Vector3(0, 0.55 * smoothstep(0.0, 0.4, q), 0)
			_corpo(m.tipo, Transform3D(g.scaled(Vector3.ONE * esc), onde), 0.0, -1.0, Color.WHITE.lerp(Color(2.6, 2.4, 2.2), absf(sin(m.t * 14.0)) * 0.5 + 0.4 * q), 0.0)
			return
		var resto := m.duplicate()
		resto.t = m.t - CAI_CHEFE
		resto.tipo = m.tipo
		_tomba(resto)
		if resto.t > 90.0:
			m.t = 99.0
		return
	_tomba(m)


const CAI_CHEFE := 0.8

func _tomba(m: Dictionary) -> void:
	var esc: float = B.CORPOS[m.tipo].esc
	var cai := minf(m.t / 0.45, 1.0)
	var afunda := maxf(m.t - (1.0 if m.tipo in ["corvo", "inchado"] or D.CHEFES.has(m.tipo) else D.CORPO_DURA - 1.2), 0.0)
	if afunda > 1.2:
		m.t = 99.0
		return
	if m.tipo == "fantasma":
		# Não deixa corpo: o véu sobe e se desfaz
		var q: float = m.t / 0.7
		if q >= 1.0:
			m.t = 99.0
			return
		var b := lugar3(m.p)
		_corpo("fantasma", Transform3D((Basis(Vector3.UP, m.g + q * 3.0) * Basis.from_scale(Vector3(1.0 - q, 1.0 + q, 1.0 - q))).scaled(Vector3.ONE * esc), b + Vector3(0, q * 0.9, 0)), 0.0, -1.0, Color(0.6, 0.95, 1.1), 0.0)
		_mancha(b + Vector3(0, 0.7 + q, 0), 0.9, Color(0.5, 0.85, 1.0, 0.8 * (1.0 - q)))
		return
	var voa: bool = m.tipo in ["corvo", "dragao"]
	var p := lugar3(m.p, (VOO * (1.0 - cai * cai) if voa else 0.0) + 0.10 * cai - afunda * 0.45)
	var x := Transform3D((Basis(Vector3.UP, m.g) * Basis(Vector3.RIGHT, -1.5 * cai * cai)).scaled(Vector3.ONE * esc), p)
	var cor := Color.WHITE.lerp(Color(0.5, 0.5, 0.58), minf(m.t / 1.2, 1.0))
	if voa:
		_corpo(m.tipo, x, 0.6, -1.0, cor, 0.5 * cai)
	else:
		_pedacos(m, x, esc, afunda, cor)
	if m.t < 0.6:
		var q: float = m.t / 0.6
		for i in 7:
			var a: float = i * 0.9 + m.p.x
			var d := Vector3(cos(a), 1.1 - q * 1.3, sin(a)) * (0.35 + 0.8 * sqrt(q))
			_rastro(p + Vector3(0, 0.4, 0) + d * 0.7, p + Vector3(0, 0.4, 0) + d, 0.12 * (1.0 - q), Color(1.0, 0.93, 0.8, 1.4 * (1.0 - q)))
		_mancha(p + Vector3(0, 0.4 + m.t * 1.4, 0), 0.5, Color(0.3, 1.0, 0.8, 0.9 * (1.0 - m.t / 0.6)))


## O corpo tomba e o resto se solta: cada peça voa, gira, bate no chão e fica.
func _pedacos(m: Dictionary, tomba: Transform3D, esc: float, afunda: float, cor: Color) -> void:
	var de_pe := Transform3D(Basis(Vector3.UP, m.g).scaled(Vector3.ONE * esc), lugar3(m.p))
	var i := 0
	for q in B.pose(m.tipo, de_pe, 0.6, 0.0, -1.0, 0.0):
		var nome: String = m.tipo + "_" + B.qual(m.tipo, q[0], m.id)
		if q[0] == "corpo":
			_poe(nome, tomba, cor)
			continue
		# Os pedaços somem logo; só o corpo fica, que é o que o Coveiro ergue
		var some := clampf((m.t - 1.3) / 0.5, 0.0, 1.0)
		if some >= 1.0:
			return
		i += 1
		var x: Transform3D = q[1]
		var a: float = i * 2.4 + m.id * 1.3
		var forca := 0.7 + 0.5 * absf(sin(a * 3.7))
		var sobe := (3.2 if q[0] == "cabeca" else 1.8) * forca
		var chao := 0.07 * esc
		var cai_em: float = (sobe + sqrt(sobe * sobe + 19.6 * maxf(x.origin.y - chao, 0.0))) / 9.8
		var tt := minf(m.t, cai_em)
		var p := x.origin + Vector3(cos(a), 0, sin(a)) * forca * 0.95 * tt
		p.y = x.origin.y + sobe * tt - 4.9 * tt * tt
		# Um quique curto depois de bater
		var q2: float = clampf((m.t - cai_em) / 0.22, 0.0, 1.0)
		p.y += sin(q2 * PI) * 0.09 - afunda * 0.45 - some * 0.25
		_poe(nome, Transform3D(Basis(Vector3(sin(a * 1.7), 0.4, cos(a * 1.1)).normalized(), tt * 7.5 * forca) * x.basis.scaled(Vector3.ONE * (1.0 - some * 0.6)), p), cor)


## A luz de cada herói: anel no chão, brilho e tiro
const COR_HEROI := {"heroi": Color(1.0, 0.55, 0.2), "arqueira": Color(0.55, 1.0, 0.4), "mago": Color(0.4, 0.8, 1.0)}

## O herói do rival na Guerra veste roxo, como o castelo dele: cópias próprias, com o pano trocado.
func _veste_rival(corpo: String) -> void:
	if copias.has("rival_" + corpo + "_" + B.PECAS[corpo][0]):
		return
	var m := m_gente.duplicate()
	m.set_shader_parameter("roxo", 1.0)
	m.next_pass = m_gente.next_pass
	for p in B.PECAS[corpo]:
		_copias("rival_" + corpo + "_" + p, B.malha(corpo + "_" + p), m, 8, true)


func _heroi3(h, passo: float, mostra_alvo: bool, espada: float, dt: float, quem := "guardiao", dono := 0, arma := 0) -> void:
	var corpo := "heroi" if quem == "guardiao" else quem
	var luz: Color = COR_HEROI[corpo] if dono == 0 else Color(0.75, 0.3, 1.0)
	if dono == 0:
		luz_heroi.visible = h.volta <= 0.0
		luz_heroi.light_color = luz
	if h.volta > 0.0:
		return
	var p := lugar3(h.antes.lerp(h.pos, passo))
	var anda: bool = h.pos.distance_to(h.destino) > 1.0
	if espada > 0.8 and corpo != "heroi" and mira_heroi != Vector2.ZERO and not anda:
		var m: Vector2 = mira_heroi - h.pos
		rumo[-1 - dono] = lerp_angle(rumo.get(-1 - dono, 0.0), atan2(m.x, m.y), 1.0 - exp(-dt * 30.0))
	var g := _vira(-1 - dono, h.antes, h.pos, dt)
	var x := Transform3D(Basis(Vector3.UP, g).scaled(Vector3.ONE * B.CORPOS[corpo].esc), p)
	# "espada" vai de 1 a 0 durante o corte
	var golpe := 1.0 - espada if espada > 0.0 else -1.0
	if dono == 1:
		_veste_rival(corpo)
	var braco := _corpo(corpo, x, t * 11.0, golpe, Color.WHITE, 1.0 if anda else 0.0, arma, "rival_" if dono == 1 else "")
	if corpo == "mago":
		_mancha(braco * Vector3(0, 0.58, 0.27), (0.62 if arma == 2 else 0.42) + 0.35 * espada, Color(0.35, 0.8, 1.0, 0.75 + espada) if arma < 2 else Color(0.7, 0.92, 1.0, 0.8 + espada))
		for k in 3:
			var a := t * 1.8 + TAU * k / 3.0
			_mancha(p + Vector3(cos(a) * 0.62, 0.5 + 0.25 * sin(t * 2.0 + k), sin(a) * 0.62), 0.12, Color(0.55, 0.9, 1.0, 1.3))
	elif corpo == "arqueira" and arma == 0:
		_mancha(braco * Vector3(-0.137, -0.098, 0.64), 0.24, Color(1.0, 0.55, 0.15, 0.9))
	for k in (3 if corpo == "heroi" else 0):
		# A espada arde na lâmina inteira; o machado, no alto
		var onde := Vector3(0, -0.02 + k * 0.2, 0.30 + k * 0.057) if arma != 1 else Vector3(0, 0.44 + 0.05 * (k % 2), 0.43 + (k - 1) * 0.17)
		_chama3(braco * onde, 0.17 - k * 0.02)
	if espada > 0.0 and corpo == "heroi":
		# Rastro: de onde a ponta da espada estava até onde ela está
		var ponta: Vector3 = braco * Vector3(0, 0.5, 0.45)
		for k in 5:
			var antes := golpe - k * 0.05
			if antes <= 0.0:
				break
			var b0: Transform3D = B.pose("heroi", x, t * 11.0, 1.0 if anda else 0.0, antes, t)[2][1]
			var atras: Vector3 = b0 * Vector3(0, 0.5, 0.45)
			_rastro(atras, ponta, 0.6, Color(1.0, 0.55, 0.18, espada * (1.1 - k * 0.2)))
			ponta = atras
	if anda and corpo != "mago" and randf() < dt * 5.0:
		_poeira(p, 1, 0.2, 0.6, 0.3)
	_sombra(p, 0.62, 0.65)
	_poca(p, 1.3, Color(luz, 0.22))
	_anel(p, 0.46, Color(luz.lightened(0.15), 0.9))
	if dono == 1:
		return
	luz_heroi.position = p + Vector3(0, 1.1, 0.4)
	if feitico.has("teia"):
		# Fios em volta do Guardião, presos no chão
		for k in 8:
			var a := TAU * k / 8.0
			var b := p + Vector3(cos(a), 0, sin(a)) * 1.05
			_rastro(b, p + Vector3(cos(a + 0.5) * 0.15, 1.15, sin(a + 0.5) * 0.15), 0.07, Color(0.95, 0.95, 1.0, 1.3))
			_rastro(b, p + Vector3(cos(a + TAU / 8.0), 0, sin(a + TAU / 8.0)) * 1.05, 0.06, Color(0.95, 0.95, 1.0, 1.0))
		_mancha(p + Vector3(0, 0.7, 0), 1.0, Color(0.8, 0.8, 1.0, 0.35))
	if anda and mostra_alvo:
		_anel(lugar3(h.destino), 0.26 + 0.05 * sin(t * 8.0), Color(luz.lightened(0.2), 1.2))


## Para onde o herói que atira de longe está mirando
var mira_heroi := Vector2.ZERO

func _efeito3(ef: Dictionary, c) -> void:
	var k: float = ef.t / ef.dura
	var p := lugar3(ef.p)
	match ef.tipo:
		"arqueiros", "balista":
			var tr = _tr(c, ef.lugar)
			var de := lugar3(ef.de, _boca(ef.tipo, tr.nivel if tr != null else 0))
			var ate := p + Vector3(0, 0.55, 0)
			var cam: int = ef.get("caminho", -1)
			if ef.tipo == "arqueiros":
				var cor := Color(1.0, 0.92, 0.75, 1.6) if cam < 0 else Color(COR_CAMINHO.arqueiros[cam], 2.0)
				for q in (ef.pontos if not ef.pontos.is_empty() else [ef.p]):
					ate = lugar3(q, 0.55)
					var b := de.lerp(ate, k)
					_rastro(b + (de - ate).normalized() * minf(0.9 if cam < 1 else 2.2, de.distance_to(b)), b, 0.09 if cam < 0 else 0.15, cor)
					if cam >= 0:
						_mancha(b, 0.22, cor)
					if k > 0.7 and not ef.has("bateu"):
						_solta(ate, 4, Color(cor, 1.7), 1.7, 1.5, 9.0, 0.06, 0.35)
						if cam >= 0:
							_estrela(ate, 0.5 if cam == 0 else 0.9, Color(cor, 1.7))
						if cam == 0:
							_fumaca(ate - Vector3(0, 0.2, 0), 2, Color(CINZA, 0.45), 0.20, 0.6, 0.5, 0.6, 0.9)
				if k > 0.7:
					ef.bateu = true
			elif cam == 0:
				# Lança: um risco reto até o fim do alcance
				ate = lugar3(ef.pontos[0], 0.55)
				ate.y = de.y * 0.75
				if _acertou(ef, ate):
					for s in 5:
						_solta(de.lerp(ate, 0.3 + s * 0.17), 4, Color(0.5, 0.8, 1.0, 1.9), 1.8, 1.8, 7.0, 0.07, 0.5)
						_poeira(de.lerp(ate, 0.3 + s * 0.17), 1, 0.3, 0.7, 0.6)
					_estrela(ate, 1.2, Color(0.7, 0.9, 1.0, 1.8))
				var some := 1.0 - k
				_risco(de, ate, 0.75 * some + 0.05, Color(0.25, 0.6, 1.0, 1.6 * some))
				_risco(de, ate, 0.20 * some + 0.03, Color(1.0, 1.0, 1.0, 2.4 * some))
				_mancha(ate, 0.8 * some + 0.1, Color(0.6, 0.85, 1.0, 1.4 * some))
			elif cam == 1:
				if _acertou(ef, ate):
					_solta(ate, 20, Color(1.0, 0.35, 0.2, 2.0), 3.6, 3.0, 9.0, 0.10, 0.7)
					_estrela(ate, 1.3, Color(1.0, 0.5, 0.35, 2.0))
					_poeira(p, 7, 0.36, 0.9, 2.2)
					_voa_lasca(ate, 7, LENHA, 2.8, 3.6, 0.09)
				_rastro(de.lerp(ate, minf(k * 1.4, 0.98)), ate, 0.44 * (1.0 - k) + 0.06, Color(1.0, 0.25, 0.15, 2.4 * (1.0 - k)))
				_mancha(ate, 1.3 * (1.0 - k) + 0.2, Color(1.0, 0.25, 0.12, 1.7 * (1.0 - k)))
				_anel(p, 1.1 * sqrt(k), Color(1.0, 0.3, 0.2, 1.6 * (1.0 - k)))
			else:
				if _acertou(ef, ate):
					_solta(ate, 7, Color(1.0, 0.8, 0.5, 1.9), 2.8, 2.4, 9.0, 0.08, 0.5)
					_estrela(ate, 0.85, Color(1.0, 0.85, 0.6, 1.8))
					_poeira(p, 4, 0.28, 0.7, 1.4)
					_voa_lasca(ate, 5, LENHA, 2.2, 3.0, 0.07, 0.9)
				_rastro(de.lerp(ate, minf(k * 1.4, 0.98)), ate, 0.26 * (1.0 - k) + 0.05, Color(1.0, 0.85, 0.6, 2.2 * (1.0 - k)))
				_anel(p, 0.6 * sqrt(k), Color(1.0, 0.8, 0.5, 1.1 * (1.0 - k)))
				_mancha(ate, 0.7 * (1.0 - k) + 0.2, Color(1.0, 0.75, 0.4, 1.3 * (1.0 - k)))
		"braseiro":
			var tr = _tr(c, ef.lugar)
			var de := lugar3(ef.de, _boca("braseiro", tr.nivel if tr != null else 0))
			if k < 0.35:
				var q := k / 0.35
				var b := de.lerp(p, q) + Vector3(0, sin(PI * q) * 1.1, 0)
				var q0 := maxf(q - 0.18, 0.0)
				_rastro(de.lerp(p, q0) + Vector3(0, sin(PI * q0) * 1.1, 0), b, 0.34, Color(1.0, 0.45, 0.12, 1.3))
				_chama3(b, 0.34)
				_mancha(b, 0.5, Color(1.0, 0.5, 0.15, 0.9))
			else:
				var q := (k - 0.35) / 0.65
				var g := 1.48 if ef.get("caminho", -1) == 0 else 1.0
				if _acertou(ef, p):
					_solta(p + Vector3(0, 0.25, 0), int(12 * g), Color(1.0, 0.55, 0.15, 1.9), 3.0 * g, 3.2, 8.0, 0.10, 0.8)
					_sobe(p, 5, Color(1.0, 0.45, 0.12, 1.2), 0.6 * g, 0.13, 1.1)
					_fumaca(p + Vector3(0, 0.35, 0), int(5 * g), Color(CINZA, 0.62), 0.34 * g, 0.95, 1.1 * g, 0.9, 1.0)
					_marca(ef.p, 0.95 * g, 2.6, Color(0, 0, 0, 0.5))
				_mancha(p + Vector3(0, 0.4, 0), 0.9 * g * (1.0 - q), Color(1.0, 0.9, 0.6, 1.5 * maxf(1.0 - q * 3.0, 0.0)))
				_mancha(p + Vector3(0, 0.25, 0), (1.0 + 0.7 * q) * g, Color(1.0, 0.42, 0.1, 1.1 * (1.0 - q)))
				_anel(p, 1.24 * g * sqrt(q), Color(1.0, 0.55, 0.2, 1.1 * (1.0 - q)))
				for i in (6 if g == 1.0 else 11):
					var a: float = TAU * i / (6.0 if g == 1.0 else 11.0) + ef.p.x
					_chama3(p + Vector3(cos(a), 0, sin(a)) * 0.8 * g * sqrt(q), 0.45 * g * (1.0 - q))
		"sino":
			var tr = _tr(c, ef.lugar)
			var r: float = D.TORRES.sino.alcance[tr.nivel if tr != null else 0] / 50.0
			var cam: int = ef.get("caminho", -1)
			var cor := Color(0.62, 0.42, 1.0) if cam < 0 else COR_CAMINHO.sino[cam] as Color
			if cam >= 0 and _acertou(ef, lugar3(ef.de)):
				if cam == 0:
					_fumaca(lugar3(ef.de, 0.3), 9, Color(0.30, 0.12, 0.42, 0.5), 0.40, 1.1, r * 1.5, 0.3)
				else:
					_voa_lasca(lugar3(ef.de, 0.8), 9, CRISTAL, r * 1.3, 3.0, 0.08, 1.0)
			for q in (2 if cam < 0 else 4):
				_anel(lugar3(ef.de), r * k * (1.0 - 0.2 * q), Color(cor, (1.3 - 0.3 * q) * (1.0 - k)))
			_poca(lugar3(ef.de), r * sqrt(k), Color(cor, 0.35 * (1.0 - k)))
			_mancha(lugar3(ef.de, 1.5), 0.9 * (1.0 - k) + 0.2, Color(cor, 0.9 * (1.0 - k)))
		"obelisco":
			var tr = _tr(c, ef.lugar)
			var de := lugar3(ef.de, _boca("obelisco", tr.nivel if tr != null else 0))
			var brilha := 1.0 - k
			if ef.get("caminho", -1) == 1:
				# Fulminante: a torre chama, e o raio desce do céu
				var bate := lugar3(ef.pontos[0], 0.1)
				var cai := bate + Vector3(0.6, 7.5, -1.0)
				var antes := cai
				for s in range(1, 9):
					var pt := cai.lerp(bate, s / 8.0) + (Vector3(sin(s * 9.1 + int(k * 4.0) * 7.3), 0, 0) * 0.42 if s < 8 else Vector3.ZERO)
					_risco(antes, pt, 0.95, Color(0.35, 0.6, 1.0, 1.0 * brilha))
					_risco(antes, pt, 0.30, Color(0.95, 0.98, 1.0, 2.8 * brilha))
					antes = pt
				if _acertou(ef, bate):
					_solta(bate + Vector3(0, 0.3, 0), 26, Color(0.7, 0.9, 1.0, 2.1), 4.0, 3.8, 9.0, 0.09, 0.8)
					_marca(ef.pontos[0], 1.1, 4.0, Color(0, 0, 0, 0.6))
					_estrela(bate + Vector3(0, 0.4, 0), 1.5, Color(0.75, 0.9, 1.0, 2.0))
					_poeira(bate, 7, 0.4, 1.0, 2.2)
					_voa_lasca(bate, 7, PEDRA, 2.8, 4.2, 0.1)
				_mancha(bate + Vector3(0, 0.4, 0), 1.7, Color(0.7, 0.85, 1.0, 1.8 * brilha))
				_anel(bate, 1.5 * sqrt(k), Color(0.7, 0.88, 1.0, 1.8 * brilha))
				_mancha(de, 0.9, Color(0.7, 0.88, 1.0, 1.6 * brilha))
				return
			for q in ef.pontos:
				var ate := lugar3(q, 0.75)
				# Raio quebrado: muda de forma algumas vezes enquanto dura
				var ant := de
				var vez := int(k * 5.0)
				for s in range(1, 7):
					var pt := de.lerp(ate, s / 6.0)
					if s < 6:
						pt += Vector3(sin(s * 12.9 + vez * 7.3 + q.x), sin(s * 7.1 + vez * 5.1 + q.y), cos(s * 9.7 + vez * 3.7)) * 0.20
					_risco(ant, pt, 0.34, Color(0.25, 0.6, 1.0, 1.1 * brilha))
					_risco(ant, pt, 0.10, Color(0.85, 0.97, 1.0, 2.4 * brilha))
					ant = pt
				_mancha(ate, 0.55, Color(0.4, 0.8, 1.0, 1.5 * brilha))
				if not ef.has("bateu"):
					_solta(ate, 6, Color(0.6, 0.9, 1.0, 2.0), 2.6, 2.2, 8.0, 0.06, 0.45)
				de = ate
			ef.bateu = true
		"caldeirao":
			var tr = _tr(c, ef.lugar)
			var de := lugar3(ef.de, _boca("caldeirao", tr.nivel if tr != null else 0))
			var podre: bool = ef.get("caminho", -1) == 1
			var cv := Color(1.0, 0.78, 0.18) if podre else Color(0.4, 1.0, 0.18)
			if k < 0.35:
				var q := k / 0.35
				var b := de.lerp(p, q) + Vector3(0, sin(PI * q) * 1.2, 0)
				var q0 := maxf(q - 0.16, 0.0)
				_rastro(de.lerp(p, q0) + Vector3(0, sin(PI * q0) * 1.2, 0), b, 0.30, Color(cv, 1.3))
				_mancha(b, 0.42, Color(cv, 1.4))
			else:
				var q := (k - 0.35) / 0.65
				if _acertou(ef, p):
					_solta(p + Vector3(0, 0.2, 0), 11, Color(cv, 1.7), 2.2, 3.0, 9.0, 0.11, 0.7)
					_marca(ef.p, D.TORRES.caldeirao.raio / 50.0 * 1.1, 2.4, Color(cv, 0.5), true)
					_fumaca(p + Vector3(0, 0.25, 0), 5, Color(0.62, 0.46, 0.12, 0.55) if podre else Color(0.22, 0.50, 0.12, 0.55), 0.34, 1.2, 1.0, 0.7)
					if podre:
						_voa_lasca(p + Vector3(0, 0.3, 0), 6, Color(1.5, 1.05, 0.3), 1.8, 3.6, 0.07, 1.0)
				_poca(p, D.TORRES.caldeirao.raio / 50.0 * 1.5 * sqrt(q), Color(cv, 1.0 * (1.0 - q)))
				_anel(p, D.TORRES.caldeirao.raio / 50.0 * sqrt(q), Color(cv, 1.0 * (1.0 - q)))
				for i in 7:
					var a: float = TAU * i / 7.0 + ef.p.y
					var sobe := Vector3(cos(a) * 0.8 * q, 0.2 + sin(PI * q) * 0.7, sin(a) * 0.8 * q)
					_mancha(p + sobe, 0.18, Color(cv, 1.3 * (1.0 - q)))
		"estouro":
			var r: float = D.ESTOURO_RAIO / 50.0
			_mancha(p + Vector3(0, 0.6, 0), r * 1.2, Color(1.0, 0.5, 0.12, 1.7 * (1.0 - k)))
			_anel(p, r * sqrt(k), Color(1.0, 0.65, 0.2, 1.8 * (1.0 - k)))
			for i in 12:
				var a := TAU * i / 12.0
				var b := p + Vector3(cos(a) * r * k, 0.5 + sin(PI * k) * 0.9, sin(a) * r * k)
				_rastro(p.lerp(b, 0.7) + Vector3(0, 0.15, 0), b, 0.16, Color(0.75, 0.9, 0.25, 1.4 * (1.0 - k)))
		"cura":
			var cor: Color = ef.get("cor", Color(0.8, 0.35, 1.0))
			_anel(p, D.BRUXA_RAIO / 50.0 * sqrt(k), Color(cor, 1.2 * (1.0 - k)))
			for i in 8:
				var a := TAU * i / 8.0
				_mancha(p + Vector3(cos(a) * 1.1, 0.2 + 1.5 * k, sin(a) * 1.1), 0.22, Color(cor, 1.2 * (1.0 - k)))
		"sopro":
			var de := p + Vector3(0, VOO + 0.7, 0)
			for q in ef.onde:
				var ate := lugar3(q, 1.0)
				for s in 9:
					var v := s / 8.0
					if v < k * 2.2:
						_mancha(de.lerp(ate, v) + Vector3(sin(s * 3.0 + t * 20.0), cos(s * 2.0 + t * 17.0), 0) * 0.08, 0.25 + 0.55 * v, Color(0.65, 0.25, 1.0, 1.0 * (1.0 - k)))
				_anel(lugar3(q), 1.2 * k, Color(0.65, 0.3, 1.0, 1.5 * (1.0 - k)))
		"machado":
			# Um machado de luz desce sobre o Guardião
			var q := minf(k / 0.4, 1.0)
			var alto := p + Vector3(0.9 - 0.9 * q, 3.2 - 2.6 * q * q, 0)
			_rastro(alto + Vector3(0.7, 1.4, 0), alto, 0.45, Color(1.0, 0.25, 0.15, 1.8 * (1.0 - k)))
			_mancha(alto, 0.7, Color(1.0, 0.35, 0.2, 1.4 * (1.0 - k)))
			if k > 0.4:
				_anel(p, 1.5 * (k - 0.4) / 0.6, Color(1.0, 0.35, 0.2, 1.8 * (1.0 - k)))
		"fio":
			# O poder sai do chefe e vai até quem ele atinge
			var a := lugar3(ef.de, 1.9)
			var b := lugar3(ef.p, ef.get("alto", 0.7))
			var chega := minf(k / 0.4, 1.0)
			var some := 1.0 - smoothstep(0.55, 1.0, k)
			var ant := a
			for s in range(1, 9):
				var u := chega * s / 8.0
				var pt := a.lerp(b, u) + Vector3(sin(u * 9.0 + t * 7.0) * 0.10, sin(u * PI) * 0.9, cos(u * 8.0 + t * 6.0) * 0.08)
				_risco(ant, pt, 0.42, Color(ef.cor, 0.75 * some))
				_risco(ant, pt, 0.12, Color(ef.cor.lightened(0.6), 1.8 * some))
				ant = pt
			_mancha(ant, 0.45 + 0.5 * smoothstep(0.35, 0.5, k), Color(ef.cor, 1.5 * some))
			if chega >= 1.0:
				_anel(lugar3(ef.p), 0.9 * (k - 0.4) / 0.6, Color(ef.cor, 1.6 * some))
		"queda":
			# O chefe se desfaz numa coluna de luz da cor dele
			# Cor clara (Rainha, Viúva) estoura em branco: leva menos luz
			var some := (1.0 - k) * (0.55 if ef.cor.get_luminance() > 0.6 else 1.0)
			var abre := sqrt(k)
			for s in 3:
				_anel(p, ef.raio * abre * (1.0 - s * 0.28), Color(ef.cor, 2.2 * some))
			_risco(p + Vector3(0, 0.1, 0), p + Vector3(0, 7.0, 0), 1.5 * some, Color(ef.cor, 0.9 * some))
			_risco(p + Vector3(0, 0.1, 0), p + Vector3(0, 7.0, 0), 0.5 * some, Color(ef.cor.lightened(0.7), 2.0 * some))
			_mancha(p + Vector3(0, 1.0, 0), 2.2, Color(ef.cor, 0.9 * some))
			for s in 14:
				var ang := s * 2.4
				var r: float = (0.6 + 0.5 * absf(sin(s * 5.1))) * ef.raio * abre
				var q := p + Vector3(cos(ang) * r, 0.3 + 2.6 * sin(k * PI) * (0.4 + 0.6 * absf(cos(s * 3.7))), sin(ang) * r)
				_rastro(q - Vector3(cos(ang), 0.4, sin(ang)) * 0.6 * some, q, 0.22 * some, Color(ef.cor.lightened(0.3), 1.8 * some))
		"praga":
			# Golpe do rival que pega o campo todo ou um ponto dele
			_anel(p, ef.raio * sqrt(k), Color(ef.cor, 1.8 * (1.0 - k)))
			_anel(p, ef.raio * 0.7 * sqrt(k), Color(ef.cor, 1.0 * (1.0 - k)))
			if not ef.has("so_anel"):
				_mancha(p + Vector3(0, 0.6, 0), ef.raio * 0.8, Color(ef.cor, 0.9 * (1.0 - k)))
		"flechada":
			var de := lugar3(ef.de, 1.25)
			var ate := lugar3(ef.p, VOO if ef.ar else 0.6)
			var b := de.lerp(ate, k)
			_rastro(b + (de - ate).normalized() * minf(1.5, de.distance_to(b)), b, 0.16, Color(1.0, 0.62, 0.2, 2.0))
			_mancha(b, 0.26, Color(1.0, 0.6, 0.2, 1.6))
			if k > 0.75 and _acertou(ef, ate):
				_solta(ate, 7, Color(1.0, 0.65, 0.25, 1.9), 2.2, 1.9, 9.0, 0.07, 0.4)
				_estrela(ate, 0.55, Color(1.0, 0.75, 0.4, 1.6))
		"magia":
			var de := lugar3(ef.de, 1.9)
			var ate := lugar3(ef.p, VOO if ef.ar else 0.6)
			if k < 0.5:
				var b := de.lerp(ate, k * 2.0)
				_rastro(b + (de - ate).normalized() * minf(1.1, de.distance_to(b)), b, 0.34, Color(0.3, 0.7, 1.0, 1.7))
				_mancha(b, 0.42, Color(0.6, 0.92, 1.0, 1.8))
			else:
				var q := (k - 0.5) * 2.0
				if _acertou(ef, ate):
					_solta(ate, 12, Color(0.55, 0.88, 1.0, 2.0), 2.8, 2.6, 8.0, 0.08, 0.55)
					_estrela(ate, 0.8, Color(0.6, 0.9, 1.0, 1.7))
					_voa_lasca(ate, 4, CRISTAL, 2.0, 2.8, 0.07, 0.8)
				_mancha(ate, 0.9 * (1.0 - q) + 0.1, Color(0.45, 0.85, 1.0, 1.6 * (1.0 - q)))
				_anel(Vector3(ate.x, ate.y - 0.5, ate.z), D.HEROIS.mago.area / 50.0 * sqrt(q), Color(0.5, 0.88, 1.0, 1.7 * (1.0 - q)))
		"rajada":
			# As flechas sobem em leque e descem em cima de cada alvo
			for i in ef.pontos.size():
				var u := clampf(k * 1.5 - i * 0.05, 0.0, 1.0)
				if u <= 0.0 or u >= 1.0:
					continue
				var fim := lugar3(ef.pontos[i], 0.4)
				var de := p + Vector3(0, 1.3, 0)
				var onde := func(v: float) -> Vector3: return de.lerp(fim, v) + Vector3(sin(i * 2.1) * 0.5, 2.6, 0) * sin(PI * v)
				var b: Vector3 = onde.call(u)
				_rastro(onde.call(maxf(u - 0.14, 0.0)), b, 0.20, Color(0.7, 1.0, 0.4, 2.0))
				_mancha(b, 0.24, Color(1.0, 0.75, 0.3, 1.7))
		"nevasca":
			var r: float = ef.raio / 50.0
			for s in 3:
				_anel(p, r * sqrt(k) * (1.0 - s * 0.22), Color(0.6, 0.92, 1.0, 2.0 * (1.0 - k)))
			_mancha(p + Vector3(0, 0.7, 0), r * 0.9, Color(0.4, 0.78, 1.0, 1.0 * (1.0 - k)))
			for i in 18:
				var a := TAU * i / 18.0 + k * 1.2
				var b := p + Vector3(cos(a), 0, sin(a)) * r * sqrt(k) * (0.75 + 0.25 * absf(sin(i * 2.3)))
				_rastro(b, b + Vector3(cos(a) * 0.25, 0.9 * (1.0 - k), sin(a) * 0.25), 0.26, Color(0.8, 0.96, 1.0, 2.0 * (1.0 - k)))
		"meteoro":
			var r: float = D.HEROIS.mago.meteoro.raio / 50.0
			var b := p + Vector3(3.4, 9.0, -2.0) * (1.0 - k * k)
			_anel(p, r, Color(1.0, 0.4, 0.12, 0.5 + 1.3 * k))
			_anel(p, r * (1.0 - k) + 0.1, Color(1.0, 0.65, 0.25, 1.4))
			_poca(p, r * 1.2, Color(1.0, 0.3, 0.06, 0.8 * k))
			_rastro(b + Vector3(3.4, 9.0, -2.0).normalized() * 2.8, b, 1.1, Color(1.0, 0.42, 0.1, 1.8))
			_mancha(b, 1.0, Color(1.0, 0.7, 0.3, 1.9))
			_chama3(b, 0.9)
		"meteoro_caiu":
			var r: float = D.HEROIS.mago.meteoro.raio / 50.0
			_mancha(p + Vector3(0, 0.6, 0), r * 1.4, Color(1.0, 0.6, 0.2, 2.0 * (1.0 - k)))
			for s in 2:
				_anel(p, r * (1.0 + s * 0.35) * sqrt(k), Color(1.0, 0.55, 0.2, 2.2 * (1.0 - k)))
			for i in 14:
				var a := TAU * i / 14.0
				_chama3(p + Vector3(cos(a), 0, sin(a)) * r * sqrt(k), 0.9 * (1.0 - k) + 0.05)
		"ira":
			for q in ef.pontos:
				var bate := lugar3(q, 0.1)
				var cai := bate + Vector3(0.8, 7.5, -1.0)
				var antes := cai
				for s in range(1, 7):
					var pt := cai.lerp(bate, s / 6.0) + (Vector3(sin(s * 9.1 + q.x + int(k * 4.0) * 7.3), 0, 0) * 0.45 if s < 6 else Vector3.ZERO)
					_risco(antes, pt, 0.60, Color(0.35, 0.6, 1.0, 0.9 * (1.0 - k)))
					_risco(antes, pt, 0.18, Color(0.95, 0.98, 1.0, 2.6 * (1.0 - k)))
					antes = pt
				_mancha(bate + Vector3(0, 0.4, 0), 1.0, Color(0.7, 0.88, 1.0, 1.5 * (1.0 - k)))
		"corte":
			_mancha(p + Vector3(0, 0.6, 0.2), 0.5, Color(1.0, 0.7, 0.35, 1.2 * (1.0 - k)))
		"golpe":
			var r: float = ef.raio / 50.0
			_mancha(p + Vector3(0, 0.5, 0), r * 1.3, Color(1.0, 0.42, 0.1, 1.5 * (1.0 - k)))
			_anel(p, r * sqrt(k), Color(1.0, 0.6, 0.25, 1.8 * (1.0 - k)))
			for i in 16:
				var a := TAU * i / 16.0
				_chama3(p + Vector3(cos(a), 0, sin(a)) * r * sqrt(k), 0.8 * (1.0 - k) + 0.05)
		"poeira":
			for i in 8:
				var a := TAU * i / 8.0
				_mancha(p + Vector3(cos(a) * 1.0 * sqrt(k), 0.2 + 0.4 * k, sin(a) * 1.0 * sqrt(k)), 0.4, Color(0.75, 0.68, 0.66, 0.55 * (1.0 - k)))
		"brilho_ouro":
			_mancha(p + Vector3(0, 0.5, 0), 1.0, Color(1.0, 0.95, 0.86, 1.4 * (1.0 - k)))
			_anel(p, 0.9 * k, Color(1.0, 0.95, 0.86, 1.8 * (1.0 - k)))
		"ergue":
			_mancha(p + Vector3(0, 0.5, 0), 1.1, Color(0.3, 1.0, 0.55, 1.2 * (1.0 - k)))
			_anel(p, 0.8 * k, Color(0.3, 1.0, 0.55, 1.2 * (1.0 - k)))
		"grito":
			_anel(p, D.REI_RAIO / 50.0 * k, Color(0.6, 0.25, 1.0, 2.0 * (1.0 - k)))
			_mancha(p + Vector3(0, 1.8, 0), 2.6, Color(0.5, 0.2, 1.0, 1.0 * (1.0 - k)))
