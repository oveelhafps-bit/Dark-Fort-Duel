extends SceneTree
## Fotografa as torres nos três níveis. Rodar: godot --path . --position 6000,6000 -s res://testes/torres.gd -- C:/pasta

const B = preload("res://jogo/boneco3d.gd")


func _init() -> void:
	_roda()


func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	await process_frame
	var v := SubViewport.new()
	v.size = Vector2i(1800, 1040)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color("3a3644")
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.6, 0.6, 0.82)
	amb.ambient_light_energy = 0.6
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.glow_enabled = true
	amb.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.environment = amb
	v.add_child(we)
	for l in [[Vector3(-38, -35, 0), Color(1.0, 0.88, 0.74), 1.5, true], [Vector3(-15, 140, 0), Color(1.0, 0.55, 0.3), 1.0, false]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = l[3]
		v.add_child(d)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	var mt := B.torre_material()
	var mp := B.material()
	for par in [["torres_a", ["arqueiros", "braseiro"]], ["torres_b", ["sino", "balista"]], ["torres_c", ["obelisco", "caldeirao"]]]:
		var g := Node3D.new()
		v.add_child(g)
		for t in 2:
			for n in 3:
				var no := B.monta_torre(par[1][t], n, mt, mp)
				no.position.x = (t * 3 + n) * 1.75 - 4.375
				no.rotation.y = 0.25
				g.add_child(no)
		cam.size = 6.4
		cam.position = Vector3(0, 5.5, 8)
		cam.look_at(Vector3(0, 1.15, 0))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(a[0].path_join(par[0] + ".png"))
		g.free()
	print("TORRES prontas")
	quit()
