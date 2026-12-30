extends "res://testes/poses.gd"
## Os oito monstros de perto, em duas fileiras. Com "golpe" no fim, no meio do ataque.
## Rodar: godot --path . --position 6000,6000 -s res://testes/monstros.gd -- C:/pasta nome [golpe]

func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	await process_frame
	var v := SubViewport.new()
	v.size = Vector2i(1700, 1250)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color("3a3644")
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.6, 0.62, 0.8)
	amb.ambient_light_energy = 0.7
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = amb
	v.add_child(we)
	for l in [[Vector3(-38, -35, 0), Color(1.0, 0.86, 0.7), 1.7], [Vector3(-15, 140, 0), Color(1.0, 0.55, 0.3), 1.2]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		v.add_child(d)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.55
	cam.position = Vector3(0, 3.4, 8.0)
	v.add_child(cam)
	cam.look_at(Vector3(0, 0.72 - 0.85, 0))
	var mat := B.material()
	var i := 0
	for tipo in ["esqueleto", "cavaleiro", "coveiro", "cao", "corvo", "inchado", "fantasma", "bruxa"]:
		var g := B.monta(tipo, mat, 0.8, 0.0 if tipo != "cao" else 0.5, 0.3 if a.size() > 2 else -1.0)
		g.position = Vector3(-1.75 + 1.17 * (i % 4), (0.0 if i < 4 else -1.78) + (0.5 if tipo == "corvo" else 0.0), 0)
		g.rotation.y = 0.45 if tipo != "cao" else 0.9
		v.add_child(g)
		i += 1
	await _foto(v, a[0].path_join(a[1] + ".png"))
	print("MONSTROS prontos")
	quit()
