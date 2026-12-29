extends SceneTree
## Sala de pose: fotografa os personagens de perto, e um deles com as técnicas ligadas uma a uma.
## Rodar: godot --path . --position 6000,6000 -s res://testes/poses.gd -- C:/pasta

const B = preload("res://jogo/boneco3d.gd")
const NOMES := ["1. Forma", "2. Cor", "3. Ruído", "4. Relevo", "5. Metal e rugosidade", "6. Sombra nas dobras", "7. Quinas gastas", "8. Luz de contorno", "9. Luz própria"]


func _init() -> void:
	_roda()


func _roda() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0]
	await process_frame
	var v := SubViewport.new()
	v.size = Vector2i(1920, 1080)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color("2a2733")
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.55, 0.58, 0.8)
	amb.ambient_light_energy = 0.5
	var s := Sky.new()
	s.sky_material = ProceduralSkyMaterial.new()
	amb.sky = s
	amb.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.glow_enabled = true
	amb.glow_intensity = 0.5
	var we := WorldEnvironment.new()
	we.environment = amb
	v.add_child(we)
	for l in [[Vector3(-38, -35, 0), Color(1.0, 0.86, 0.7), 1.5, true], [Vector3(-15, 140, 0), Color(1.0, 0.55, 0.3), 1.3, false]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = l[3]
		v.add_child(d)
	var chao := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 60)
	chao.mesh = pl
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("28242e")
	chao.material_override = mc
	v.add_child(chao)
	var cam := Camera3D.new()
	cam.fov = 24
	v.add_child(cam)
	var mat := B.material()
	var grupo := Node3D.new()
	v.add_child(grupo)
	var x := -3.6
	for tipo in ["cao", "esqueleto", "cavaleiro", "rei", "heroi", "coveiro", "corvo"]:
		var g := B.monta(tipo, mat)
		g.position = Vector3(x, 0.9 if tipo == "corvo" else 0.0, 0)
		g.rotation.y = 0.45
		g.scale = Vector3.ONE * (1.35 if tipo == "rei" else 1.0)
		grupo.add_child(g)
		x += 1.2
	cam.position = Vector3(0, 1.9, 10.8)
	cam.look_at(Vector3(0, 0.72, 0))
	await _foto(v, pasta.path_join("todos.png"))
	# De perto, dois a dois
	for par in [["perto_a", -2.4, -1.2], ["perto_b", 0.0, 1.2], ["perto_c", 2.4, 3.6], ["perto_d", -3.6, -3.6]]:
		var m: float = (par[1] + par[2]) / 2.0
		cam.position = Vector3(m, 1.35, 5.4)
		cam.look_at(Vector3(m, 0.75, 0))
		await _foto(v, pasta.path_join(par[0] + ".png"))
	# As técnicas, uma a uma, no cavaleiro
	grupo.visible = false
	v.size = Vector2i(640, 720)
	var g := B.monta("cavaleiro", mat)
	g.rotation.y = 0.5
	v.add_child(g)
	cam.position = Vector3(0, 1.3, 4.3)
	cam.look_at(Vector3(0, 0.68, 0))
	var fotos := []
	for k in range(1, 10):
		mat.set_shader_parameter("camada", k)
		await _foto(v, "")
		fotos.append(ImageTexture.create_from_image(v.get_texture().get_image()))
	var folha := SubViewport.new()
	folha.size = Vector2i(1920, 780)
	folha.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(folha)
	var n := Node2D.new()
	folha.add_child(n)
	var f: Font = load("res://fontes/AlegreyaSans-ExtraBold.ttf")
	n.draw.connect(func():
		for i in 9:
			var p := Vector2((i % 5) * 384, int(i / 5.0) * 390)
			n.draw_texture_rect_region(fotos[i], Rect2(p, Vector2(380, 386)), Rect2(0, 35, 640, 650))
			n.draw_string(f, p + Vector2(10, 32), NOMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 28))
	await _foto(folha, pasta.path_join("tecnicas.png"))
	print("POSES prontas")
	quit()


func _foto(v: SubViewport, arq: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	if arq != "":
		v.get_texture().get_image().save_png(arq)
