extends Node3D
## O campo de batalha em 3D. Só desenha: as regras continuam em res://regras, em pixels.
## 50 pixels das regras = 1 metro aqui. "camada" (0 a 12) liga as técnicas uma a uma.

const D = preload("res://regras/dados.gd")

const CHAO := Rect2(-20, -15, 44, 26)
const LAGO := Vector2(-6.4, 5.2)
const LAGO_RAIO := Vector2(3.3, 1.55)
const INCLINA := 52.0
const CAMPO_VISAO := 26.0
const LONGE := 31.5

var camada := 12
var camera: Camera3D
var sol: DirectionalLight3D
var fogo: OmniLight3D
var ambiente: Environment
var m_chao: ShaderMaterial
var m_pedra: StandardMaterial3D
var m_mata: StandardMaterial3D
var m_chama: StandardMaterial3D
var ceu: Sky
var espelho: SubViewport
var camera_espelho: Camera3D
var fachos: Array[MeshInstance3D] = []
var particulas: Array[CPUParticles3D] = []
var chamas: Array[MeshInstance3D] = []
var t := 0.0


static func lugar3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3((p.x - 500.0) / 50.0, y, (p.y - 360.0) / 50.0)


static func arvores() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	# Na margem de trás do lago, para o gelo ter o que refletir
	var feitas: Array = [{"p": Vector3(-9.0, 0, 3.25), "s": 0.95, "g": 1.0}, {"p": Vector3(-7.5, 0, 3.4), "s": 0.75, "g": 2.0},
		{"p": Vector3(-5.6, 0, 3.55), "s": 0.85, "g": 4.0}]
	var tenta := 0
	while feitas.size() < 130 and tenta < 6000:
		tenta += 1
		var p := Vector3(r.randf_range(-19, 23), 0, r.randf_range(-14.5, 10.5))
		var px := Vector2(p.x, p.z) * 50.0 + Vector2(500, 360)
		var dentro := px.x > -60 and px.x < 1010 and px.y > 60 and px.y < 720
		if dentro and feitas.size() > 104:
			continue
		if px.distance_to(D.FORTE) < 175 or ((Vector2(p.x, p.z) - LAGO) / LAGO_RAIO).length() < 1.3:
			continue
		var livre := true
		for l in D.LUGARES:
			# Na frente (mais embaixo) a copa taparia a torre
			if absf(px.x - l.x) < 85 and px.y > l.y - 60 and px.y < l.y + 175:
				livre = false
		for i in range(1, D.CAMINHO.size()):
			var a: Vector2 = D.CAMINHO[i - 1]
			if i == 1:
				a.x = -900
			for k in [0.0, 60.0, 120.0]:
				if Geometry2D.get_closest_point_to_segment(px - Vector2(0, k), a, D.CAMINHO[i]).distance_to(px - Vector2(0, k)) < 62:
					livre = false
		for f in feitas:
			if f.p.distance_to(p) < (0.95 if not dentro else 1.7):
				livre = false
		if livre:
			feitas.append({"p": p, "s": r.randf_range(0.8, 1.35) * (1.0 if not dentro else 0.72), "g": r.randf() * TAU})
	return feitas


# ---------- peças ----------

## Bloco com as quinas chanfradas: é a quina que pega luz e tira a cara de papel.
static func bloco(st: SurfaceTool, x: Transform3D, tam: Vector3, cor: Color, chanfro := 0.03) -> void:
	var h := tam / 2.0
	var b := minf(chanfro, minf(h.x, minf(h.y, h.z)) * 0.6)
	var ponto := func(eixo: int, s: Vector3) -> Vector3:
		var v := Vector3(s.x * (h.x - b), s.y * (h.y - b), s.z * (h.z - b))
		v[eixo] = s[eixo] * h[eixo]
		return v
	var face := func(pts: Array, claro: float) -> void:
		var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0])
		var meio := Vector3.ZERO
		for q in pts:
			meio += q
		if n.dot(meio) > 0.0:
			pts.reverse()
			n = -n
		var normal := (x.basis * -n).normalized()
		var ordem := [0, 1, 2] if pts.size() == 3 else [0, 1, 2, 0, 2, 3]
		for i in ordem:
			st.set_normal(normal)
			st.set_color(Color(cor.r * claro, cor.g * claro, cor.b * claro))
			st.add_vertex(x * pts[i])
	for e in 3:
		var u := (e + 1) % 3
		var w := (e + 2) % 3
		for s in [-1.0, 1.0]:
			var q: Array = []
			for par in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var v := Vector3.ZERO
				v[e] = s
				v[u] = par[0]
				v[w] = par[1]
				q.append(ponto.call(e, v))
			face.call(q, 1.0)
			for s2 in [-1.0, 1.0]:
				var a := Vector3.ZERO
				a[e] = s
				a[u] = s2
				a[w] = -1.0
				var c := a
				c[w] = 1.0
				face.call([ponto.call(e, a), ponto.call(e, c), ponto.call(u, c), ponto.call(u, a)], 1.18)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				face.call([ponto.call(0, s), ponto.call(1, s), ponto.call(2, s)], 1.25)


## Torre redonda feita de fiadas de pedra, cada pedra um pouco diferente.
static func torre_pedra(st: SurfaceTool, base: Vector3, raio: float, altura: float, r: RandomNumberGenerator, topo := 1.0, cor := Color("6d6a6b")) -> void:
	var fiada := 0.2
	var n := int(altura / fiada)
	var quantas := maxi(8, int(raio * TAU / 0.34))
	for k in n:
		var rr := raio * lerpf(1.0, topo, float(k) / n)
		for i in quantas:
			var a := TAU * (i + (0.5 if k % 2 == 1 else 0.0)) / quantas
			var c := cor.lightened(r.randf() * 0.16).darkened(r.randf() * 0.22)
			c = c.darkened(0.4 * (1.0 - clampf((k + 1) / 4.0, 0, 1)))
			var x := Transform3D(Basis(Vector3.UP, -a), base + Vector3(cos(a) * rr, (k + 0.5) * fiada, sin(a) * rr))
			bloco(st, x, Vector3(0.24 + r.randf() * 0.05, fiada * 0.97, TAU * rr / quantas * 0.97), c, 0.028)
	bloco(st, Transform3D(Basis(), base + Vector3(0, altura / 2, 0)), Vector3(raio * 1.35 * topo, altura, raio * 1.35 * topo), cor.darkened(0.6), 0.01)
	for i in quantas:
		if i % 2 == 0:
			var a := TAU * i / quantas
			var rr := raio * topo * 1.12
			bloco(st, Transform3D(Basis(Vector3.UP, -a), base + Vector3(cos(a) * rr, altura + 0.14, sin(a) * rr)), Vector3(0.24, 0.32, 0.28), cor.lightened(0.05))
			# Neve acumulada em cima
			bloco(st, Transform3D(Basis(Vector3.UP, -a), base + Vector3(cos(a) * rr, altura + 0.325, sin(a) * rr)), Vector3(0.25, 0.07, 0.29), Color(0.9, 0.93, 0.98), 0.03)


static func _muro(st: SurfaceTool, a: Vector3, b: Vector3, alto: float, r: RandomNumberGenerator, porta := 0.0) -> void:
	var dir := (b - a).normalized()
	var compr := a.distance_to(b)
	var giro := Basis(Vector3.UP, atan2(-dir.z, dir.x))
	var n := int(alto / 0.2)
	for k in n:
		var x := -0.17 if k % 2 == 1 else 0.0
		while x < compr:
			var larg := 0.34
			var y := (k + 0.5) * 0.2
			var meio := absf(x + larg / 2 - compr / 2)
			if porta <= 0.0 or meio > porta or y > porta * 1.7 + sqrt(maxf(porta * porta - meio * meio, 0.0)):
				var c := Color("6d6a6b").lightened(r.randf() * 0.16).darkened(r.randf() * 0.22).darkened(0.4 * (1.0 - clampf((k + 1) / 4.0, 0, 1)))
				bloco(st, Transform3D(giro, a + dir * (x + larg / 2) + Vector3(0, y, 0)), Vector3(larg * 0.97, 0.194, 0.42 + r.randf() * 0.05), c, 0.028)
			x += larg
	var i := 0
	var m := 0.15
	while m < compr:
		if i % 2 == 0:
			bloco(st, Transform3D(giro, a + dir * m + Vector3(0, alto + 0.13, 0.1)), Vector3(0.28, 0.3, 0.2), Color("757172"))
			bloco(st, Transform3D(giro, a + dir * m + Vector3(0, alto + 0.3, 0.1)), Vector3(0.29, 0.07, 0.21), Color(0.9, 0.93, 0.98))
		m += 0.27
		i += 1


## Pinheiro: tronco e camadas de galhos caídos, com neve nas pontas.
static func _pinheiro() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	bloco(st, Transform3D(Basis(), Vector3(0, 0.35, 0)), Vector3(0.13, 0.8, 0.13), Color(0.13, 0.09, 0.07), 0.04)
	var andares := 12
	for k in andares:
		var f := float(k) / (andares - 1)
		var y := lerpf(0.42, 2.35, f)
		var raio := lerpf(0.72, 0.10, pow(f, 0.85))
		var n := int(lerpf(24, 8, f))
		for i in n:
			var a := TAU * (i + r.randf() * 0.6) / n + k * 0.7
			var d := Vector3(cos(a), 0, sin(a))
			var lado := Vector3(-d.z, 0, d.x)
			var rr := raio * r.randf_range(0.78, 1.12)
			var larg := lerpf(0.105, 0.045, f) * r.randf_range(0.8, 1.2)
			var raiz := Vector3(0, y + 0.24, 0)
			var meio := d * rr * 0.55 + Vector3(0, y + 0.10, 0)
			var ponta := d * rr + Vector3(0, y - 0.13 - r.randf() * 0.07, 0)
			var verde := Color(0.10, 0.23, 0.17).lightened(r.randf() * 0.07)
			var gelo := Color(0.80, 0.86, 0.93)
			var n1 := (d * 0.55 + Vector3.UP).normalized()
			for tri in [[raiz, meio - lado * larg, meio + lado * larg], [meio - lado * larg, ponta, meio + lado * larg]]:
				for q in tri:
					var c := verde
					if q == ponta:
						c = verde.lerp(gelo, 0.3)
					elif q == raiz:
						c = verde.darkened(0.55)
					else:
						c = verde.lerp(gelo, maxf(r.randf_range(-0.7, 0.75), 0.0))
					st.set_normal((n1 + (q - Vector3(0, y, 0)).normalized() * 0.5).normalized())
					st.set_color(c)
					st.add_vertex(q)
	return st.commit()


static func malha_chama() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in 3:
		var a := PI * c / 3.0
		var u := Vector3(cos(a), 0, sin(a))
		for f in [[1.0, Color(1.0, 0.22, 0.04)], [0.62, Color(1.0, 0.55, 0.12)], [0.34, Color(1.0, 0.9, 0.6)]]:
			var e: float = f[0]
			var pts := [Vector3.ZERO, u * -0.3 * e + Vector3(0, 0.25 * e, 0), Vector3(0, 1.15 * e, 0), u * 0.3 * e + Vector3(0, 0.25 * e, 0)]
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_color(f[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[i])
	return st.commit()


func poe_chama(p: Vector3, s: float) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	c.mesh = malha_chama()
	c.material_override = m_chama
	c.position = p
	c.scale = Vector3.ONE * s
	c.set_meta("s", s)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	chamas.append(c)
	return c


# ---------- montagem ----------

func _ready() -> void:
	_materiais()
	_luz()
	_cenario()
	_efeitos()
	aplica(camada)


func _materiais() -> void:
	m_chao = ShaderMaterial.new()
	m_chao.shader = load("res://jogo/chao3d.gdshader")
	for n in ["ruido", "neve_n", "pedra_n", "grao_n"]:
		m_chao.set_shader_parameter(n, load("res://arte/cena/%s.png" % n))
	m_chao.set_shader_parameter("mascara", load("res://arte/cena/chao.png"))
	m_pedra = StandardMaterial3D.new()
	m_pedra.vertex_color_use_as_albedo = true
	m_pedra.vertex_color_is_srgb = true
	m_pedra.uv1_triplanar = true
	m_pedra.uv1_world_triplanar = true
	m_pedra.uv1_scale = Vector3.ONE * 0.9
	m_pedra.normal_texture = load("res://arte/cena/grao_n.png")
	m_pedra.roughness_texture = load("res://arte/cena/ruido.png")
	m_pedra.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m_mata = StandardMaterial3D.new()
	m_mata.vertex_color_use_as_albedo = true
	m_mata.vertex_color_is_srgb = true
	m_mata.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_mata.roughness = 0.9
	m_chama = StandardMaterial3D.new()
	m_chama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_chama.vertex_color_use_as_albedo = true
	m_chama.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_chama.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m_chama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_chama.albedo_color = Color(1.0, 1.0, 1.0, 0.75)


func _luz() -> void:
	camera = Camera3D.new()
	camera.fov = CAMPO_VISAO
	camera.far = 90
	var ang := deg_to_rad(INCLINA)
	# Mira o meio do campo, deslocado porque o painel cobre a direita da tela
	var alvo := Vector3(3.35, 0, 0.1)
	camera.position = alvo + Vector3(0, sin(ang), cos(ang)) * LONGE
	camera.rotation = Vector3(-ang, 0, 0)
	add_child(camera)
	camera.make_current()
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-27, -118, 0)
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 60
	sol.shadow_blur = 1.8
	sol.shadow_bias = 0.05
	add_child(sol)
	fogo = OmniLight3D.new()
	fogo.light_color = Color(1.0, 0.45, 0.14)
	fogo.omni_range = 9.0
	fogo.light_specular = 0.25
	fogo.position = lugar3(D.FORTE, 3.0) + Vector3(0, 0, 1.4)
	add_child(fogo)
	ceu = Sky.new()
	var s := ShaderMaterial.new()
	s.shader = load("res://jogo/ceu.gdshader")
	s.set_shader_parameter("ruido", load("res://arte/cena/ruido.png"))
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
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = load("res://jogo/malhas3d.gd").pega("pinheiro")
	var lista := arvores()
	mm.instance_count = lista.size()
	for i in lista.size():
		var a: Dictionary = lista[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a.g).scaled(Vector3.ONE * a.s), a.p))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m_mata
	add_child(mi)
	var f := lugar3(D.FORTE)
	for n in ["forte", "bases"]:
		var i := MeshInstance3D.new()
		i.mesh = load("res://jogo/malhas3d.gd").pega(n)
		i.material_override = m_pedra
		add_child(i)
	poe_chama(f + Vector3(0, 2.62, -0.75), 1.25)
	poe_chama(f + Vector3(-0.62, 0.95, 0.95), 0.3)
	poe_chama(f + Vector3(0.62, 0.95, 0.95), 0.3)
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


static func faz_forte(st: SurfaceTool) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 8
	var f := lugar3(D.FORTE)
	torre_pedra(st, f + Vector3(-1.12, 0, 0.55), 0.46, 2.2, r, 0.92)
	torre_pedra(st, f + Vector3(1.12, 0, 0.55), 0.46, 2.2, r, 0.92)
	torre_pedra(st, f + Vector3(0, 0, -0.75), 0.72, 2.6, r, 0.94)
	_muro(st, f + Vector3(-0.95, 0, 0.62), f + Vector3(0.95, 0, 0.62), 1.4, r, 0.36)


static func faz_bases(st: SurfaceTool) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	# Bases das torres
	for l in D.LUGARES:
		var c := lugar3(l)
		for i in 14:
			var a := TAU * i / 14.0
			bloco(st, Transform3D(Basis(Vector3.UP, -a), c + Vector3(cos(a) * 0.52, 0.07, sin(a) * 0.52)), Vector3(0.22, 0.2 + r.randf() * 0.05, 0.22),
				Color("6d6a6b").lightened(r.randf() * 0.2).darkened(r.randf() * 0.2))
	# Pedras soltas, lápides e cruzes
	var postas := 0
	while postas < 46:
		var px := Vector2(r.randf_range(-200, 1000), r.randf_range(70, 760))
		var perto := 999.0
		for i in range(1, D.CAMINHO.size()):
			perto = minf(perto, Geometry2D.get_closest_point_to_segment(px, D.CAMINHO[i - 1], D.CAMINHO[i]).distance_to(px))
		var ruim := perto < 40 or px.distance_to(D.FORTE) < 130 or ((Vector2(lugar3(px).x, lugar3(px).z) - LAGO) / LAGO_RAIO).length() < 1.15
		for l in D.LUGARES:
			ruim = ruim or l.distance_to(px) < 50
		if ruim:
			continue
		postas += 1
		var p := lugar3(px)
		var giro := Basis(Vector3.UP, r.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, r.randf_range(-0.18, 0.12))
		var cor := Color("77757a").darkened(r.randf() * 0.35)
		if postas % 3 == 0:
			bloco(st, Transform3D(giro, p + Vector3(0, 0.2, 0)), Vector3(0.26, 0.46, 0.09), cor, 0.05)
			bloco(st, Transform3D(giro, p + Vector3(0, 0.44, 0)), Vector3(0.2, 0.06, 0.1), Color(0.9, 0.93, 0.98), 0.03)
		elif postas % 7 == 0:
			bloco(st, Transform3D(giro, p + Vector3(0, 0.3, 0)), Vector3(0.08, 0.66, 0.08), Color("4a3a2e"))
			bloco(st, Transform3D(giro, p + Vector3(0, 0.42, 0)), Vector3(0.36, 0.08, 0.07), Color("4a3a2e"))
		else:
			for k in 1 + r.randi() % 3:
				var e := r.randf_range(0.1, 0.3)
				bloco(st, Transform3D(Basis(Vector3(r.randf(), r.randf(), r.randf()).normalized(), r.randf() * 3.0), p + Vector3(r.randf() * 0.4, e * 0.25, r.randf() * 0.3)), Vector3(e * 1.4, e, e), cor, e * 0.3)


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
		q.material_override = _aditivo(tx, Color(1.0, 0.62, 0.32, r.randf_range(0.05, 0.11)))
		add_child(q)
		fachos.append(q)
	var halo := MeshInstance3D.new()
	var hm := QuadMesh.new()
	hm.size = Vector2(6.5, 6.5)
	halo.mesh = hm
	halo.position = lugar3(D.FORTE, 3.0) + Vector3(0, 0, -0.3)
	halo.rotation = camera.rotation
	halo.material_override = _aditivo(tx, Color(1.0, 0.42, 0.12, 0.22))
	add_child(halo)
	fachos.append(halo)
	# Neve caindo, brasas subindo
	particulas.append(_particula(tx, 260, 7.0, Vector3(1, 6, -1), Vector3(13, 0.5, 8), Vector3(0.7, -1.0, 0.2), 0.9, 0.05, Color(1, 0.97, 0.94, 0.85), 0.0))
	particulas.append(_particula(tx, 46, 2.6, lugar3(D.FORTE, 3.0) + Vector3(0, 0, -0.7), Vector3(0.25, 0.1, 0.25), Vector3(0.35, 1, 0), 1.3, 0.06, Color(1, 0.55, 0.18, 1), 1.0))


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
	c.material_override = m
	add_child(c)
	return c


## Liga as técnicas até a de número "n", na ordem do estudo.
func aplica(n: int) -> void:
	camada = n
	m_chao.set_shader_parameter("camada", n)
	m_pedra.normal_enabled = n >= 2
	m_pedra.normal_scale = 0.9
	m_pedra.roughness = 1.0
	m_pedra.vertex_color_use_as_albedo = n >= 1
	m_pedra.albedo_color = Color.WHITE if n >= 1 else Color("8d8a8c")
	m_mata.vertex_color_use_as_albedo = n >= 1
	m_mata.albedo_color = Color.WHITE if n >= 1 else Color("2f6b45")
	# 5. Céu: antes dele, luz branca de meio-dia sem graça
	ambiente.sky = ceu if n >= 5 else null
	ambiente.background_mode = Environment.BG_SKY if n >= 5 else Environment.BG_COLOR
	ambiente.background_color = Color("b9d6ea")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if n >= 5 else Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("c4d2e0")
	ambiente.ambient_light_energy = 0.62 if n >= 5 else 0.65
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if n >= 5 else Environment.REFLECTION_SOURCE_DISABLED
	sol.light_color = Color(1.0, 0.70, 0.46) if n >= 5 else Color.WHITE
	sol.light_energy = 1.35 if n >= 5 else 0.75
	fogo.visible = n >= 5
	fogo.light_energy = 2.2
	# 6. Sombras
	sol.shadow_enabled = n >= 6
	# 7. Espelho
	espelho.render_target_update_mode = SubViewport.UPDATE_ALWAYS if n >= 7 else SubViewport.UPDATE_DISABLED
	# 8. A luz atravessa os galhos
	m_mata.backlight_enabled = n >= 8
	m_mata.backlight = Color(0.12, 0.10, 0.05)
	# 9. Partículas
	for p in particulas:
		p.emitting = n >= 9
		p.visible = n >= 9
	# 10. Luz com corpo
	for f in fachos:
		f.visible = n >= 10
	ambiente.fog_enabled = n >= 10
	ambiente.fog_light_color = Color(0.62, 0.45, 0.44)
	ambiente.fog_density = 0.0055
	ambiente.fog_sky_affect = 0.0
	# 12. Cor de filme
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC if n >= 12 else Environment.TONE_MAPPER_LINEAR
	ambiente.tonemap_exposure = 0.92 if n >= 12 else 1.0
	ambiente.tonemap_white = 2.6
	ambiente.glow_enabled = n >= 12
	ambiente.glow_intensity = 0.4
	ambiente.glow_bloom = 0.0
	ambiente.glow_hdr_threshold = 1.05
	ambiente.adjustment_enabled = n >= 12
	ambiente.adjustment_contrast = 1.14
	ambiente.adjustment_saturation = 1.12


func _process(dt: float) -> void:
	t += dt
	for c in chamas:
		var s: float = c.get_meta("s")
		var f := t * 9.0 + c.position.x
		c.scale = Vector3(s * (1.0 + 0.1 * sin(f * 1.3)), s * (1.0 + 0.16 * sin(f)), s)
		c.rotation.y = sin(t * 2.0 + c.position.x) * 0.5
	if camada >= 5:
		fogo.light_energy = 2.2 + 0.35 * sin(t * 11.0) + 0.2 * sin(t * 17.3)
