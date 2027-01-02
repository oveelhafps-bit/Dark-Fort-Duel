extends "res://testes/poses.gd"
## Fotografa os dez rivais em pessoa, cinco por foto, de frente e de costas.
## Rodar: godot --path . --position 6000,6000 -s res://testes/rivais.gd -- C:/pasta [perto]   (perto = só o rosto e o peito)


func _roda() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0]
	await process_frame
	var v := SubViewport.new()
	v.size = Vector2i(1900, 950)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color("4a4552")
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.62, 0.65, 0.85)
	amb.ambient_light_energy = 0.7
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.glow_enabled = true
	amb.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.environment = amb
	v.add_child(we)
	for l in [[Vector3(-38, -35, 0), Color(1.0, 0.86, 0.7), 1.7, true], [Vector3(-15, 140, 0), Color(1.0, 0.6, 0.35), 1.2, false]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = l[3]
		v.add_child(d)
	var cam := Camera3D.new()
	cam.fov = 22
	v.add_child(cam)
	cam.position = Vector3(0, 1.6, 7.6)
	cam.look_at(Vector3(0, 0.66, 0))
	var mat := B.material()
	var perto: bool = "perto" in OS.get_cmdline_user_args()
	if perto:
		cam.position = Vector3(0, 1.25, 5.2)
		cam.look_at(Vector3(0, 1.02, 0))
		cam.fov = 12
	for volta in ([0] if perto else [0, 1]):
		for q in 2:
			var g := Node3D.new()
			v.add_child(g)
			for i in 5:
				var b := B.monta(B.RIVAIS[q * 5 + i], mat, 0.8, 0.3)
				b.position.x = (i - 2) * (0.42 if perto else 1.12)
				b.rotation.y = (0.15 if perto else 0.4) + volta * PI
				if perto:
					for k in range(1, b.get_child_count()):
						b.get_child(k).visible = k == 1
				b.get_child(0).visible = not perto
				g.add_child(b)
			await _foto(v, pasta.path_join(("perto_%d_%d.png" if perto else "rivais_%d_%d.png") % [volta, q]))
			g.queue_free()
			await process_frame
	print("RIVAIS prontos")
	quit()
