extends "res://testes/fotos_modos.gd"
## Quem gasta mais triângulos num quadro cheio, em cada mapa e nível de qualidade.
## Rodar: godot --path . --resolution 932x430 -s res://testes/triangulos.gd -- C:/pasta x nivel mapa,mapa [lista]

func tri(m: Mesh) -> int:
	var n := 0
	if m == null:
		return 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		n += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
	return n


func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	await process_frame
	Progresso.arquivo = "user://teste_tri_%d.json" % OS.get_process_id()
	Rede.endereco = ""
	cena = load("res://jogo/principal.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	cena.som.set_process(false)
	cena.progresso.liberado = 11
	for mapa in a[3].split(","):
		seed(5)
		await prepara("semfim", "guardiao", 8, int(mapa))
		joga(260.0, func() -> bool: return cena.duelo.campos[0].inimigos.size() >= 20)
		cena.cena.alivia(int(a[2]))
		cena._mostra(0.016)
		var soma := {}
		var total := 0
		var sombra := 0
		for i in cena.cena.find_children("*", "GeometryInstance3D", true, false):
			if not i.is_visible_in_tree() or not (i is MeshInstance3D or i is MultiMeshInstance3D):
				continue
			var mesh: Mesh = i.multimesh.mesh if i is MultiMeshInstance3D else i.mesh
			var q := 1
			if i is MultiMeshInstance3D:
				q = i.multimesh.visible_instance_count if i.multimesh.visible_instance_count >= 0 else i.multimesh.instance_count
			var um := tri(mesh)
			var mat: Material = i.material_override
			var vezes := 2 if mat != null and mat.next_pass != null else 1
			var nome := String(cena.cena.copias.find_key(i.multimesh)) if i is MultiMeshInstance3D and cena.cena.copias.find_key(i.multimesh) != null else (mesh.resource_path.get_file() if mesh != null and mesh.resource_path != "" else str(i.name))
			var tr := um * q * vezes
			total += tr
			if i.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				sombra += um * q
			if not soma.has(nome):
				soma[nome] = [0, um, 0, vezes]
			soma[nome][0] += tr
			soma[nome][2] += q
		print("TRI mapa %s nivel %s: %d no campo, %d na sombra, %d monstros" % [mapa, a[2], total, sombra, cena.duelo.campos[0].inimigos.size()])
		if a.size() > 4:
			var ks := soma.keys()
			ks.sort_custom(func(x, y): return soma[x][0] > soma[y][0])
			for k in ks.slice(0, 26):
				print("TRI   %s: %d (malha %d x %d copias x %d)" % [k, soma[k][0], soma[k][1], soma[k][2], soma[k][3]])
	DirAccess.remove_absolute(Progresso.arquivo)
	quit()
