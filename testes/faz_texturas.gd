extends SceneTree
## Grava as texturas do cenário 3D em arte/cena (ruído, normais e a máscara do chão).
## Rodar: godot --headless --path . -s res://testes/faz_texturas.gd

const D = preload("res://regras/dados.gd")
const C = preload("res://jogo/cena3d.gd")

const PASTA := "res://arte/cena/"
const W := 880
const H := 520


func _ruido(tipo: int, freq: float, oitavas: int, semente: int) -> Image:
	var n := FastNoiseLite.new()
	n.noise_type = tipo
	n.frequency = freq
	n.seed = semente
	n.fractal_octaves = oitavas
	if tipo == FastNoiseLite.TYPE_CELLULAR:
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	return n.get_seamless_image(512, 512)


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var neve := _ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.012, 6, 3)
	var pedra := _ruido(FastNoiseLite.TYPE_CELLULAR, 0.035, 1, 9)
	var grao := _ruido(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.05, 4, 5)
	# R = relevo macio, G = pedras, B = grão fino
	var junto := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			junto.set_pixel(x, y, Color(neve.get_pixel(x, y).r, pedra.get_pixel(x, y).r, grao.get_pixel(x, y).r))
	junto.save_png(PASTA + "ruido.png")
	for par in [["neve_n", neve, 7.0]]:
		var im: Image = par[1].duplicate()
		im.convert(Image.FORMAT_RGBA8)
		im.bump_map_to_normal_map(par[2])
		im.convert(Image.FORMAT_RGB8)
		im.save_png(PASTA + par[0] + ".png")

	# Só os mapas pedidos, ou todos
	var so := Array(OS.get_cmdline_user_args()).map(func(x): return int(x))
	for q in D.TODOS.size():
		if so.is_empty() or so.has(q):
			_chao(q)
	print("TEXTURAS prontas")
	quit()


func _chao(qual: int) -> void:
	var m: Dictionary = D.TODOS[qual]
	# Máscara do chão: R = distância até o meio da estrada, G = sombra de contato, B = gelo
	var ao := PackedFloat32Array()
	ao.resize(W * H)
	ao.fill(1.0)
	var blobs: Array = []
	for a in C.arvores(qual):
		blobs.append([a.p, 0.95 * a.s, 0.62])
	for l in m.lugares:
		blobs.append([C.lugar3(l), 1.15, 0.6])
	blobs.append([C.lugar3(m.forte), 2.5, 0.75])
	if m.has("forte2"):
		blobs.append([C.lugar3(m.forte2), 2.5, 0.75])
	for f in C.Climas.CLIMAS[qual].get("fixos", []):
		blobs.append([f[1], 1.0 * f[2], 0.6])
	for b in blobs:
		var cx: float = (b[0].x - C.CHAO.position.x) / C.CHAO.size.x * W
		var cy: float = (b[0].z - C.CHAO.position.y) / C.CHAO.size.y * H
		var r: float = b[1] / C.CHAO.size.x * W
		for y in range(maxi(0, int(cy - r)), mini(H, int(cy + r) + 1)):
			for x in range(maxi(0, int(cx - r)), mini(W, int(cx + r) + 1)):
				var d := Vector2(x - cx, y - cy).length() / r
				if d < 1.0:
					ao[y * W + x] *= 1.0 - b[2] * pow(1.0 - d, 1.3)
	var ruas: Array = []
	for cam in D.Mapas.estradas(m):
		var pts: Array = []
		for p in cam:
			var q: Vector3 = C.lugar3(p)
			pts.append(Vector2(q.x, q.z))
		if not m.has("forte2"):
			pts[0].x = -30.0
		ruas.append(C.curvas(pts, 0.75))
	var pontes: bool = C.Climas.CLIMAS[qual].get("pontes", false)
	var mas := Image.create(W, H, false, Image.FORMAT_RGB8)
	for y in H:
		for x in W:
			var p := Vector2(x + 0.5, y + 0.5) / Vector2(W, H) * C.CHAO.size + C.CHAO.position
			var menor := 9.0
			for pts in ruas:
				for i in range(1, pts.size()):
					menor = minf(menor, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])))
			var gelo := 0.0
			for l in C.Climas.CLIMAS[qual].lagos:
				var e: Vector2 = (p * 50.0 + Vector2(500, 360) - l[0]) / l[1]
				var ang := e.angle()
				var borda := 1.0 + 0.10 * sin(ang * 3.0 + 1.0) + 0.06 * sin(ang * 7.0)
				gelo = maxf(gelo, clampf((borda - e.length()) * 1.6 + 0.5, 0.0, 1.0))
			if pontes:
				# A estrada passa por cima do rio
				gelo *= smoothstep(0.66, 0.80, menor)
			mas.set_pixel(x, y, Color(clampf(menor / 2.0, 0, 1), ao[y * W + x], gelo))
	mas.save_png(PASTA + "chao_%d.png" % qual)
