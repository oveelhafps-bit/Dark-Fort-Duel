extends "res://testes/poses.gd"
## Fotografa de perto os heróis novos (parados e no meio do ataque) e as peças da cripta e do porto.
## Rodar: godot --path . --position 6000,6000 -s res://testes/novos.gd -- C:/pasta


func _roda() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0]
	await process_frame
	var v := SubViewport.new()
	v.size = Vector2i(1900, 760)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color("2a2733")
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.55, 0.58, 0.8)
	amb.ambient_light_energy = 0.6
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = amb
	v.add_child(we)
	for l in [[Vector3(-38, -35, 0), Color(1.0, 0.86, 0.7), 1.6], [Vector3(-15, 140, 0), Color(1.0, 0.55, 0.3), 1.2]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		v.add_child(d)
	var cam := Camera3D.new()
	cam.fov = 24
	cam.position = Vector3(0, 1.7, 8.0)
	v.add_child(cam)
	cam.look_at(Vector3(0, 0.66, 0))
	var mat := B.material()
	var x := -3.5
	var nos := []
	for q in [["heroi", 0.4, 0.0, -1.0], ["arqueira", 0.4, 0.0, -1.0], ["arqueira", -0.9, 0.0, 0.3], ["arqueira", 2.7, 0.8, -1.0], ["mago", 0.4, 0.0, -1.0], ["mago", -0.7, 0.0, 0.5], ["mago", 2.7, 0.8, -1.0]]:
		var g := B.monta(q[0], mat, 0.8, q[2], q[3])
		g.position.x = x
		g.rotation.y = q[1]
		v.add_child(g)
		nos.append(g)
		x += 1.17
	await _foto(v, pasta.path_join("novos_herois.png"))
	for g in nos:
		g.queue_free()
	x = -4.2
	cam.position = Vector3(0, 4.0, 11.0)
	cam.look_at(Vector3(0, 0.7, 0))
	for n in ["coluna_0", "coluna_1", "tumba_0", "poste_0", "barril_0", "barco_0"]:
		var i := MeshInstance3D.new()
		i.mesh = B.malha(n)
		i.material_override = mat
		i.position.x = x
		i.rotation.y = 0.5
		v.add_child(i)
		x += 1.65
	await _foto(v, pasta.path_join("novos_pecas.png"))
	print("NOVOS prontos")
	quit()
