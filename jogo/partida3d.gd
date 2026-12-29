extends "res://jogo/cena3d.gd"
## Põe a partida em cima do cenário: a cada quadro lê o campo das regras e desenha
## torres, monstros, herói e efeitos. Cada tipo de peça é um desenho só, com muitas cópias.

const M = preload("res://jogo/malhas3d.gd")

const CORPOS := {
	"esqueleto": {"quadril": 0.42, "abre": 0.08, "perna": "esqueleto", "ombro": Vector3(0.21, 0.82, 0.02), "esc": 1.25, "alto": 1.5},
	"cavaleiro": {"quadril": 0.43, "abre": 0.10, "perna": "cavaleiro", "ombro": Vector3(0.29, 0.84, 0.03), "esc": 1.35, "alto": 1.75},
	"coveiro": {"quadril": 0.0, "abre": 0.0, "perna": "", "ombro": Vector3(0.20, 0.72, 0.08), "esc": 1.3, "alto": 1.75},
	"rei": {"quadril": 0.0, "abre": 0.0, "perna": "", "ombro": Vector3(0.36, 0.90, 0.05), "esc": 1.95, "alto": 3.2},
	"cao": {"quadril": 0.33, "abre": 0.0, "perna": "cao", "ombro": Vector3.ZERO, "esc": 1.35, "alto": 1.15},
	"corvo": {"quadril": 0.0, "abre": 0.0, "perna": "", "ombro": Vector3.ZERO, "esc": 1.35, "alto": 1.85},
	"heroi": {"quadril": 0.43, "abre": 0.10, "perna": "heroi", "ombro": Vector3(0.27, 0.84, 0.03), "esc": 1.4, "alto": 1.85},
}
const VOO := 1.25

var m_boneco: StandardMaterial3D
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
var vida_antes := {}
var clarao := {}
var nasce: Array = []
var leveza := 0
var _quadros := 0
var _soma := 0.0
var _deitado: Basis


func _ready() -> void:
	super()
	_deitado = Basis(Vector3.RIGHT, -PI / 2.0)
	m_boneco = StandardMaterial3D.new()
	m_boneco.vertex_color_use_as_albedo = true
	m_boneco.vertex_color_is_srgb = true
	m_boneco.roughness = 0.55
	m_boneco.metallic_specular = 0.6
	for n in ["esqueleto_corpo", "esqueleto_perna", "esqueleto_braco", "cavaleiro_corpo", "cavaleiro_perna", "cavaleiro_braco",
			"coveiro_corpo", "coveiro_braco", "rei_corpo", "rei_braco", "cao_corpo", "cao_perna", "corvo_corpo", "corvo_asa",
			"heroi_corpo", "heroi_perna", "heroi_braco"]:
		_copias(n, M.pega(n), m_boneco, 8 if n.begins_with("rei") or n.begins_with("heroi") else 160, true)
	_copias("chama", malha_chama(), m_chama, 220, false)
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	for par in [["mancha", 0, 160], ["anel", 1, 40], ["rastro", 2, 90]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://jogo/brilho3d.gdshader")
		m.set_shader_parameter("forma", par[1])
		_copias(par[0], q, m, par[2], false)
	for i in D.LUGARES.size():
		var no := MeshInstance3D.new()
		no.position = lugar3(D.LUGARES[i])
		no.material_override = m_pedra
		no.visible = false
		no.layers = 9
		add_child(no)
		var pe := MeshInstance3D.new()
		pe.material_override = m_boneco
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
	frente.light_color = Color(0.86, 0.90, 1.0)
	frente.light_energy = 0.75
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


func _copias(nome: String, malha: Mesh, mat: Material, maximo: int, sombra: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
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


func _poe(nome: String, x: Transform3D, cor := Color.WHITE) -> void:
	var mm: MultiMesh = copias[nome]
	var i: int = conta[nome]
	if i >= mm.instance_count:
		return
	mm.set_instance_transform(i, x)
	mm.set_instance_color(i, cor)
	conta[nome] = i + 1


func _chama3(p: Vector3, s: float) -> void:
	var f := t * 9.0 + p.x * 3.0 + p.z * 5.0
	_poe("chama", Transform3D(Basis(Vector3.UP, sin(f * 0.2)).scaled(Vector3(s, s * (1.0 + 0.2 * sin(f)), s)), p))


func _mancha(p: Vector3, r: float, cor: Color) -> void:
	# Um pouco para a frente, senão o chão corta o clarão ao meio
	_poe("mancha", Transform3D(camera.basis.scaled(Vector3.ONE * r * 2.0), p + camera.basis.z * r * 0.85), cor)


func _anel(p: Vector3, r: float, cor: Color) -> void:
	_poe("anel", Transform3D(_deitado.scaled(Vector3.ONE * r * 2.0), p + Vector3(0, 0.05, 0)), cor)


## 11. Desfoque de movimento: tudo que é rápido deixa um rastro de "a" (cauda) até "b" (ponta).
func _rastro(a: Vector3, b: Vector3, larg: float, cor: Color) -> void:
	var d := a - b
	if d.length() < 0.01:
		return
	var lado := d.cross(camera.basis.z).normalized()
	_poe("rastro", Transform3D(Basis(lado * larg, d, camera.basis.z), (a + b) / 2.0), cor)


# ---------- qualidade ----------

## Aparelho que não dá conta (menos de 28 quadros por segundo) perde enfeite aos poucos.
func _process(dt: float) -> void:
	super(dt)
	if dt > 0.25 or not visible:
		return
	_quadros += 1
	_soma += dt
	if _quadros >= 75:
		if _soma / _quadros > 0.036 and leveza < 3:
			alivia(leveza + 1)
		_quadros = 0
		_soma = 0.0


func alivia(n: int) -> void:
	leveza = n
	get_viewport().scaling_3d_scale = [1.0, 0.8, 0.65, 0.5][n]
	ambiente.glow_enabled = n < 1
	particulas[0].visible = n < 2
	for f in fachos:
		f.visible = n < 2
	sol.shadow_enabled = n < 3
	print("qualidade: nível ", n)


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
	var v := get_viewport().get_visible_rect().size
	espelho.size = Vector2i(int(360.0 * v.x / v.y), 360)
	espelho.render_target_update_mode = SubViewport.UPDATE_ONCE


func limpa() -> void:
	mortos.clear()
	rumo.clear()
	vida_antes.clear()
	clarao.clear()
	ferida = 0.0


func ouve(ev: Dictionary) -> void:
	match ev.e:
		"tiro":
			var d: Vector2 = ev.p - ev.de
			giro_torre[ev.lugar] = atan2(d.x, d.y)
		"morreu":
			mortos.append({"tipo": ev.tipo, "p": ev.p, "t": 0.0, "g": rumo.get(ev.get("id", -1), 0.0)})
		"ergueu":
			for m in mortos:
				if m.p.distance_to(ev.p) < 4.0:
					m.t = 99.0
		"construiu":
			for i in D.LUGARES.size():
				if D.LUGARES[i] == ev.p:
					nasce[i] = 0.0
		"chegou":
			ferida = 1.0


## Ponta da arma ou topo da torre, de onde sai o tiro.
func _boca(tipo: String, nivel: int) -> float:
	return {"arqueiros": 1.75 + nivel * 0.18, "braseiro": 1.4 + nivel * 0.15, "sino": 0.9, "balista": 1.3 + nivel * 0.2}[tipo]


## "passo" é a fração do passo das regras já andada, para o movimento ficar liso.
func desenha(c, efeitos: Array, passo: float, recuos: Dictionary, marcado: int, alcance: float, alvo_heroi: bool, espada: float, tremor: float, dt: float) -> void:
	for k in conta:
		conta[k] = 0
	ferida = maxf(ferida - dt * 1.6, 0.0)
	camera.h_offset = randf_range(-1, 1) * tremor * 0.012
	camera.v_offset = randf_range(-1, 1) * tremor * 0.012
	var vida := float(c.chama) / D.CHAMA
	chamas[0].set_meta("s", 0.35 + 0.95 * vida if vida > 0.0 else 0.001)
	fogo.light_color = Color(1.0, 0.45, 0.14).lerp(Color(1.0, 0.08, 0.05), ferida)
	fogo.light_energy = (0.5 + 1.7 * vida) * (1.0 + 0.15 * sin(t * 11.0) + 0.1 * sin(t * 17.3)) + ferida * 3.0
	_torres(c, recuos, marcado, dt)
	if marcado >= 0 and alcance > 0.0:
		_anel(lugar3(D.LUGARES[marcado]), alcance / 50.0, Color(1.0, 0.72, 0.35, 0.8))
	for e in c.inimigos:
		_inimigo(e, passo, dt)
	for m in mortos:
		m.t += dt
		_morto(m)
	mortos = mortos.filter(func(m): return m.t < D.CORPO_DURA)
	_heroi3(c.heroi, passo, alvo_heroi, espada, dt)
	for m in c.muralhas:
		var p := lugar3(m.p)
		var f: float = minf(m.t, 1.0)
		for k in 9:
			var a := TAU * k / 9.0
			_chama3(p + Vector3(cos(a) * 0.68, 0, sin(a) * 0.68), 0.62 * f)
		_chama3(p, 0.5 * f)
		_mancha(p + Vector3(0, 0.4, 0), 1.7, Color(1.0, 0.38, 0.1, 0.55 * f))
	for ef in efeitos:
		_efeito3(ef, c)
	for k in copias:
		copias[k].visible_instance_count = conta[k]


func _torres(c, recuos: Dictionary, marcado: int, dt: float) -> void:
	for i in D.LUGARES.size():
		var tr = c.torres[i]
		var p := lugar3(D.LUGARES[i])
		var qual := "" if tr == null else "%s_%d" % [tr.tipo, tr.nivel]
		var pe: MeshInstance3D = pecas_no[i]
		if qual != torre_qual[i]:
			torre_qual[i] = qual
			torres_no[i].visible = tr != null
			if tr != null:
				torres_no[i].mesh = M.pega(qual)
			pe.visible = tr != null and (tr.tipo == "sino" or tr.tipo == "balista")
			if pe.visible:
				pe.mesh = M.pega(tr.tipo + "_peca")
		if tr == null:
			var f := 0.55 + 0.25 * sin(t * 3.0)
			_anel(p, 0.40, Color(1.0, 0.75, 0.4, 1.4 if marcado == i else f * 0.55))
			_mancha(p + Vector3(0, 0.1, 0), 0.32, Color(1.0, 0.75, 0.4, 0.9 if marcado == i else f * 0.4))
			continue
		# A torre sobe do chão, passa um pouco do ponto e assenta
		nasce[i] = minf(nasce[i] + dt * 2.6, 1.0)
		var n: float = nasce[i] - 1.0
		var sobe := 1.0 + 2.7 * n * n * n + 1.7 * n * n
		torres_no[i].scale = Vector3(lerpf(0.8, 1.0, sobe), maxf(sobe, 0.05), lerpf(0.8, 1.0, sobe))
		pe.scale = torres_no[i].scale
		var recuo: float = recuos.get(i, 0.0)
		var apagada: bool = tr.apagada > 0.0
		match tr.tipo:
			"braseiro":
				if not apagada:
					var y: float = 1.15 + tr.nivel * 0.15
					_chama3(p + Vector3(0, y, 0), 0.62 + tr.nivel * 0.12 + recuo * 0.3)
					_mancha(p + Vector3(0, y + 0.3, 0), 1.0, Color(1.0, 0.42, 0.12, 0.5))
			"sino":
				pe.position = p + Vector3(0, (1.66 + tr.nivel * 0.12) * sobe, 0)
				pe.rotation = Vector3(sin(t * 10.0) * recuo * 0.55, 0, 0)
			"balista":
				pe.position = p + Vector3(0, (0.92 + tr.nivel * 0.2) * sobe, 0)
				pe.rotation.y = lerp_angle(pe.rotation.y, giro_torre[i], 1.0 - exp(-dt * 14.0))
				pe.position -= Vector3(sin(pe.rotation.y), 0, cos(pe.rotation.y)) * recuo * 0.14
		if apagada:
			_mancha(p + Vector3(0, 1.0, 0.3), 1.0, Color(0.45, 0.2, 1.0, 0.8))
			_anel(p, 0.75 + 0.08 * sin(t * 8.0), Color(0.6, 0.3, 1.0, 1.3))


func _vira(id: int, de: Vector2, para: Vector2, dt: float) -> float:
	var g: float = rumo.get(id, PI / 2.0)
	if para.distance_squared_to(de) > 0.0004:
		var d := para - de
		g = lerp_angle(g, atan2(d.x, d.y), 1.0 - exp(-dt * 10.0))
	rumo[id] = g
	return g


func _corpo(tipo: String, x: Transform3D, fase: float, ataque: float, cor: Color, andando: bool) -> void:
	var d: Dictionary = CORPOS[tipo]
	var ginga := sin(fase) if andando else 0.0
	var corpo := x * Transform3D(Basis(Vector3.BACK, ginga * 0.05), Vector3(0, absf(cos(fase)) * 0.04 if andando else 0.0, 0))
	_poe(tipo + "_corpo", corpo, cor)
	if tipo == "corvo":
		return
	if tipo == "cao":
		_poe("cao_perna", x * Transform3D(Basis(Vector3.RIGHT, ginga * 0.7), Vector3(0, 0.33, 0.20)), cor)
		_poe("cao_perna", x * Transform3D(Basis(Vector3.RIGHT, -ginga * 0.7), Vector3(0, 0.33, -0.20)), cor)
		return
	if d.perna != "":
		for lado in [-1.0, 1.0]:
			_poe(d.perna + "_perna", x * Transform3D(Basis(Vector3.RIGHT, ginga * lado * 0.6), Vector3(d.abre * lado, d.quadril, 0)), cor)
	_poe(tipo + "_braco", corpo * Transform3D(Basis(Vector3.RIGHT, -ginga * 0.22 + ataque), d.ombro), cor)


func _inimigo(e, passo: float, dt: float) -> void:
	var px: Vector2 = e.antes.lerp(e.pos, passo)
	var d: Dictionary = CORPOS[e.tipo]
	var g := _vira(e.id, e.antes, e.pos, dt)
	var esc: float = d.esc
	var p := lugar3(px)
	var fase: float = e.prog * (0.16 if e.tipo != "cao" else 0.12) + e.id
	var cor := Color.WHITE
	if e.erguido:
		cor = Color(0.6, 1.0, 0.75)
	if e.lento_tempo > 0.0:
		cor = cor.lerp(Color(0.72, 0.6, 1.25), 0.55)
	if e.queima_tempo > 0.0:
		cor = cor.lerp(Color(1.5, 0.75, 0.45), 0.5)
	# Clarão branco em quem apanha
	if e.vida < vida_antes.get(e.id, e.vida) - e.vida_max * 0.03:
		clarao[e.id] = 1.0
	vida_antes[e.id] = e.vida
	var cl: float = clarao.get(e.id, 0.0)
	if cl > 0.0:
		clarao[e.id] = cl - dt * 6.0
		cor = cor.lerp(Color(3.2, 2.8, 2.4), clampf(cl, 0.0, 1.0) * 0.8)
	# Quem anda junto não pisa no mesmo lugar
	p += Vector3(sin(e.id * 2.4), 0, cos(e.id * 1.7)) * (0.15 if e.tipo != "rei" else 0.0)
	if e.ar:
		p.y = VOO + sin(t * 3.0 + e.id) * 0.1
		var x := Transform3D(Basis(Vector3.UP, g).scaled(Vector3.ONE * esc), p)
		_poe("corvo_corpo", x, cor)
		var asa := sin(t * 13.0 + e.id) * 0.75
		_poe("corvo_asa", x * Transform3D(Basis(Vector3.BACK, asa), Vector3(0.07, 0.04, 0)), cor)
		_poe("corvo_asa", x * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, asa) * Basis().scaled(Vector3(1, 1, 1)), Vector3(-0.07, 0.04, 0)), cor)
	else:
		var golpe := (0.5 + 0.9 * sin(t * 8.0 + e.id)) if e.preso else 0.0
		_corpo(e.tipo, Transform3D(Basis(Vector3.UP, g).scaled(Vector3.ONE * esc), p), fase, golpe, cor, not e.preso)
		if e.tipo == "rei":
			_mancha(p + Vector3(0, 1.4, 0.2), 2.0, Color(0.4, 0.15, 0.9, 0.55))
		elif e.tipo == "coveiro":
			_mancha(p + Vector3(0, 1.3, 0), 0.5, Color(0.25, 0.9, 0.6, 0.45))
	if e.queima_tempo > 0.0:
		_chama3(p + Vector3(0, 0.35 * esc, 0.1), 0.42)
	if e.enviado:
		_anel(Vector3(p.x, 0, p.z), 0.36 * esc, Color(0.65, 0.3, 1.0, 1.0))


func _morto(m: Dictionary) -> void:
	var esc: float = CORPOS[m.tipo].esc
	var cai := minf(m.t / 0.45, 1.0)
	var afunda := maxf(m.t - (D.CORPO_DURA - 1.2 if m.tipo != "corvo" and m.tipo != "rei" else 1.0), 0.0)
	if afunda > 1.2:
		m.t = 99.0
		return
	var p := lugar3(m.p, (VOO * (1.0 - cai * cai) if m.tipo == "corvo" else 0.0) + 0.10 * cai - afunda * 0.45)
	var x := Transform3D((Basis(Vector3.UP, m.g) * Basis(Vector3.RIGHT, -1.5 * cai * cai)).scaled(Vector3.ONE * esc), p)
	var cor := Color(0.62, 0.62, 0.68)
	if m.tipo == "corvo":
		_poe("corvo_corpo", x, cor)
	else:
		_corpo(m.tipo, x, 0.0, 0.8 * cai, cor, false)
	if m.t < 0.6:
		var q: float = m.t / 0.6
		for i in 7:
			var a: float = i * 0.9 + m.p.x
			var d := Vector3(cos(a), 1.1 - q * 1.3, sin(a)) * (0.35 + 0.8 * sqrt(q))
			_rastro(p + Vector3(0, 0.4, 0) + d * 0.7, p + Vector3(0, 0.4, 0) + d, 0.12 * (1.0 - q), Color(1.0, 0.93, 0.8, 1.4 * (1.0 - q)))
		_mancha(p + Vector3(0, 0.4 + m.t * 1.4, 0), 0.5, Color(0.3, 1.0, 0.8, 0.9 * (1.0 - m.t / 0.6)))


func _heroi3(h, passo: float, mostra_alvo: bool, espada: float, dt: float) -> void:
	luz_heroi.visible = h.volta <= 0.0
	if h.volta > 0.0:
		return
	var p := lugar3(h.antes.lerp(h.pos, passo))
	var anda: bool = h.pos.distance_to(h.destino) > 1.0
	var g := _vira(-1, h.antes, h.pos, dt)
	var x := Transform3D(Basis(Vector3.UP, g).scaled(Vector3.ONE * CORPOS.heroi.esc), p)
	# "espada" vai de 1 a 0 durante o corte
	var corte := sin((1.0 - espada) * PI) * 1.9 - 0.4 * espada if espada > 0.0 else 0.0
	_corpo("heroi", x, t * 11.0, corte, Color.WHITE, anda)
	var braco: Transform3D = x * Transform3D(Basis(Vector3.RIGHT, corte), CORPOS.heroi.ombro)
	for k in 4:
		_chama3(braco * Vector3(0, 0.0 + k * 0.16, 0.28 + k * 0.035), 0.20 - k * 0.02)
	if espada > 0.0:
		for k in 5:
			var a := corte - k * 0.16
			var antes: Transform3D = x * Transform3D(Basis(Vector3.RIGHT, a), CORPOS.heroi.ombro)
			var atras: Transform3D = x * Transform3D(Basis(Vector3.RIGHT, a - 0.2), CORPOS.heroi.ombro)
			_rastro(atras * Vector3(0, 0.45, 0.4), antes * Vector3(0, 0.45, 0.4), 0.55, Color(1.0, 0.55, 0.18, espada * (1.0 - k * 0.18)))
	luz_heroi.position = p + Vector3(0, 1.1, 0.4)
	_anel(p, 0.42, Color(1.0, 0.62, 0.25, 0.9))
	if anda and mostra_alvo:
		_anel(lugar3(h.destino), 0.26 + 0.05 * sin(t * 8.0), Color(1.0, 0.7, 0.3, 1.2))


func _efeito3(ef: Dictionary, c) -> void:
	var k: float = ef.t / ef.dura
	var p := lugar3(ef.p)
	match ef.tipo:
		"arqueiros", "balista":
			var tr = c.torres[ef.lugar]
			var de := lugar3(ef.de, _boca(ef.tipo, tr.nivel if tr != null else 0))
			var ate := p + Vector3(0, 0.55, 0)
			if ef.tipo == "arqueiros":
				var b := de.lerp(ate, k)
				_rastro(b + (de - ate).normalized() * minf(0.9, de.distance_to(b)), b, 0.09, Color(1.0, 0.92, 0.75, 1.6))
			else:
				_rastro(de.lerp(ate, minf(k * 1.4, 0.98)), ate, 0.26 * (1.0 - k) + 0.05, Color(1.0, 0.85, 0.6, 2.2 * (1.0 - k)))
				_mancha(ate, 0.7 * (1.0 - k) + 0.2, Color(1.0, 0.75, 0.4, 1.3 * (1.0 - k)))
		"braseiro":
			var tr = c.torres[ef.lugar]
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
				_mancha(p + Vector3(0, 0.25, 0), 1.0 + 0.7 * q, Color(1.0, 0.42, 0.1, 1.1 * (1.0 - q)))
				_anel(p, 1.24 * sqrt(q), Color(1.0, 0.55, 0.2, 1.1 * (1.0 - q)))
				for i in 6:
					var a: float = TAU * i / 6.0 + ef.p.x
					_chama3(p + Vector3(cos(a), 0, sin(a)) * 0.8 * sqrt(q), 0.45 * (1.0 - q))
		"sino":
			var tr = c.torres[ef.lugar]
			var r: float = D.TORRES.sino.alcance[tr.nivel if tr != null else 0] / 50.0
			_anel(lugar3(ef.de), r * k, Color(0.62, 0.42, 1.0, 1.3 * (1.0 - k)))
			_anel(lugar3(ef.de), r * k * 0.8, Color(0.62, 0.42, 1.0, 0.6 * (1.0 - k)))
		"corte":
			_mancha(p + Vector3(0, 0.6, 0.2), 0.5, Color(1.0, 0.7, 0.35, 1.2 * (1.0 - k)))
		"golpe":
			var r: float = D.GOLPE.raio / 50.0
			_mancha(p + Vector3(0, 0.5, 0), r * 1.3, Color(1.0, 0.42, 0.1, 1.5 * (1.0 - k)))
			_anel(p, r * sqrt(k), Color(1.0, 0.6, 0.25, 1.8 * (1.0 - k)))
			for i in 16:
				var a := TAU * i / 16.0
				_chama3(p + Vector3(cos(a), 0, sin(a)) * r * sqrt(k), 0.8 * (1.0 - k) + 0.05)
		"poeira":
			for i in 8:
				var a := TAU * i / 8.0
				_mancha(p + Vector3(cos(a) * 1.0 * sqrt(k), 0.2 + 0.4 * k, sin(a) * 1.0 * sqrt(k)), 0.4, Color(0.75, 0.68, 0.66, 0.55 * (1.0 - k)))
		"ergue":
			_mancha(p + Vector3(0, 0.5, 0), 1.1, Color(0.3, 1.0, 0.55, 1.2 * (1.0 - k)))
			_anel(p, 0.8 * k, Color(0.3, 1.0, 0.55, 1.2 * (1.0 - k)))
		"grito":
			_anel(p, D.REI_RAIO / 50.0 * k, Color(0.6, 0.25, 1.0, 2.0 * (1.0 - k)))
			_mancha(p + Vector3(0, 1.8, 0), 2.6, Color(0.5, 0.2, 1.0, 1.0 * (1.0 - k)))
