extends SceneTree
## Grava as peças modeladas em arquivos prontos, para o celular não ter de montar nada.
## Rodar: godot --headless --path . -s res://testes/faz_malhas.gd

const M = preload("res://jogo/malhas3d.gd")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(M.PASTA)
	var total := 0
	for n in M.NOMES:
		var m: ArrayMesh = M.faz(n)
		total += m.surface_get_array_len(0) / 3
		var erro := ResourceSaver.save(m, M.PASTA + n + ".res", ResourceSaver.FLAG_COMPRESS)
		if erro != OK:
			print("ERRO ao gravar ", n, ": ", erro)
	print("MALHAS: %d peças, %d triângulos" % [M.NOMES.size(), total])
	quit()
