extends SubViewport
## Palco do menu e do fim: o Guardião de um lado e o campeão do rival do outro, grandes e vivos.
## Fundo transparente: a tela desenha isto entre o véu e os botões.

const B = preload("res://jogo/boneco3d.gd")
const CAMPEOES := ["esqueleto", "coveiro", "cavaleiro", "rei"]
const TAM := {"heroi": 1.62, "esqueleto": 1.62, "cavaleiro": 1.55, "coveiro": 1.6, "rei": 1.3}

var camera: Camera3D
var mat: ShaderMaterial
var lados := []
var t := 0.0


func _ready() -> void:
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var amb := Environment.new()
	amb.background_mode = Environment.BG_CLEAR_COLOR
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.55, 0.55, 0.78)
	amb.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = amb
	add_child(we)
	camera = Camera3D.new()
	camera.fov = 24
	camera.position = Vector3(0, 1.55, 8.4)
	add_child(camera)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-30, 12, 0)
	sol.light_color = Color(1.0, 0.9, 0.8)
	sol.light_energy = 1.45
	add_child(sol)
	mat = B.material()
	mat.set_shader_parameter("forca_contorno", 1.5)
	mat.set_shader_parameter("claro", 0.22)
	for i in 2:
		# Luz de trás com a cor do lado: fogo no Guardião, roxo no rival
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.45, 0.15) if i == 0 else Color(0.62, 0.3, 1.0)
		l.omni_range = 6.0
		l.light_energy = 5.0
		add_child(l)
		var g := Node3D.new()
		add_child(g)
		lados.append({"no": g, "tipo": "", "luz": l, "entra": 0.0, "golpe": -1.0, "espera": 1.5 + i * 2.2})


func poe(lado: int, tipo: String) -> void:
	var l: Dictionary = lados[lado]
	if l.tipo == tipo:
		return
	l.tipo = tipo
	l.entra = 0.0
	for f in l.no.get_children():
		f.free()
	if tipo == "":
		return
	for p in B.pose(tipo, Transform3D(), 0.0, 0.0, -1.0, 0.0):
		var i := MeshInstance3D.new()
		i.mesh = B.malha(tipo + "_" + p[0], "_m")
		i.material_override = mat
		l.no.add_child(i)


## Desenha só quando alguém está vendo.
func mostra(tela: Vector2, dt: float) -> void:
	t += dt
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var alvo := Vector2i(tela)
	if size != alvo:
		size = alvo
	var meia := tan(deg_to_rad(12.0)) * camera.position.z * tela.x / tela.y
	for k in 2:
		var l: Dictionary = lados[k]
		if l.tipo == "":
			continue
		var s := -1.0 if k == 0 else 1.0
		l.entra = minf(l.entra + dt * 2.2, 1.0)
		var chega := 1.0 - pow(1.0 - l.entra, 3.0)
		l.no.position = Vector3(s * (meia - 0.84 + (1.0 - chega) * 2.2), 0.05, 0)
		l.no.rotation.y = (0.95 if k == 0 else -0.35) + sin(t * 0.7 + k) * 0.05
		l.no.scale = Vector3.ONE * TAM[l.tipo]
		l.luz.position = l.no.position + Vector3(s * 0.6, 2.3, -1.6)
		# De tempos em tempos mostra o golpe
		l.espera -= dt
		if l.espera < 0.0:
			l.golpe += dt * 1.1 if l.golpe >= 0.0 else 1.0
			if l.golpe > 1.0:
				l.golpe = -1.0
				l.espera = 4.5
		var pecas := B.pose(l.tipo, Transform3D(), 0.0, 0.0, l.golpe, t)
		for i in pecas.size():
			l.no.get_child(i).transform = pecas[i][1]
