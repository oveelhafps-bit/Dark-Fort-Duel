extends SceneTree
## Fotografa cada peça em 3D para os botões do painel (arte/cena/icones).
## Rodar: godot --path . --position 6000,6000 -s res://testes/faz_icones3d.gd

const M = preload("res://jogo/malhas3d.gd")
const P = preload("res://jogo/partida3d.gd")
const PASTA := "res://arte/cena/icones/"


func _init() -> void:
	_roda()


func _roda() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(PASTA)
	var v := SubViewport.new()
	v.size = Vector2i(256, 256)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	for l in [[Vector3(-35, -40, 0), Color(1.0, 0.90, 0.78), 2.4], [Vector3(-10, 130, 0), Color(1.0, 0.55, 0.3), 2.6], [Vector3(-20, 40, 0), Color(0.7, 0.8, 1.0), 1.4]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		v.add_child(d)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.6
	var chama := StandardMaterial3D.new()
	chama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chama.vertex_color_use_as_albedo = true
	chama.cull_mode = BaseMaterial3D.CULL_DISABLED
	for nome in ["cao", "corvo", "cavaleiro", "coveiro", "arqueiros", "braseiro", "sino", "balista", "heroi", "forte"]:
		var g := Node3D.new()
		v.add_child(g)
		var poe := func(malha: Mesh, x: Transform3D, m: Material) -> void:
			var i := MeshInstance3D.new()
			i.mesh = malha
			i.transform = x
			i.material_override = m
			g.add_child(i)
		if P.CORPOS.has(nome):
			var d: Dictionary = P.CORPOS[nome]
			poe.call(M.pega(nome + "_corpo"), Transform3D(), mat)
			if nome == "corvo":
				poe.call(M.pega("corvo_asa"), Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0.07, 0.04, 0)), mat)
				poe.call(M.pega("corvo_asa"), Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.5), Vector3(-0.07, 0.04, 0)), mat)
			elif nome == "cao":
				poe.call(M.pega("cao_perna"), Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, 0.33, 0.2)), mat)
				poe.call(M.pega("cao_perna"), Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(0, 0.33, -0.2)), mat)
			else:
				if d.perna != "":
					for l in [-1.0, 1.0]:
						poe.call(M.pega(d.perna + "_perna"), Transform3D(Basis(Vector3.RIGHT, l * 0.25), Vector3(d.abre * l, d.quadril, 0)), mat)
				poe.call(M.pega(nome + "_braco"), Transform3D(Basis(), d.ombro), mat)
		elif nome == "forte":
			poe.call(M.pega("forte"), Transform3D(Basis(), -P.lugar3(P.D.FORTE)), mat)
			poe.call(P.malha_chama(), Transform3D(Basis().scaled(Vector3.ONE * 1.25), Vector3(0, 2.62, -0.75)), chama)
		else:
			poe.call(M.pega(nome + "_0"), Transform3D(), mat)
			if nome == "sino":
				poe.call(M.pega("sino_peca"), Transform3D(Basis(), Vector3(0, 1.66, 0)), mat)
			elif nome == "balista":
				poe.call(M.pega("balista_peca"), Transform3D(Basis(), Vector3(0, 0.92, 0)), mat)
			elif nome == "braseiro":
				poe.call(P.malha_chama(), Transform3D(Basis().scaled(Vector3.ONE * 0.75), Vector3(0, 1.15, 0)), chama)
		g.rotation.y = 0.75
		var caixa := AABB()
		var primeiro := true
		for i in g.get_children():
			var b: AABB = Transform3D(g.basis, Vector3.ZERO) * i.transform * i.get_aabb()
			caixa = b if primeiro else caixa.merge(b)
			primeiro = false
		cam.size = maxf(caixa.size.y * 1.12, caixa.size.x * 1.08)
		cam.position = caixa.get_center() + Vector3(0, 2.4, 6)
		cam.look_at(caixa.get_center())
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(PASTA + nome + ".png")
		g.free()
	print("ICONES prontos")
	quit()
