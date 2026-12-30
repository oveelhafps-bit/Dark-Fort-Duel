extends RefCounted
## De que peças cada personagem é feito, onde ficam as juntas e como ele se mexe.
## Devolve uma lista [peça, posição]; quem chama decide se desenha em cópias ou em nós soltos.

const PASTA := "res://arte/cena/bonecos/"

## esc = tamanho na partida; alto = altura da barra de vida
const CORPOS := {
	"esqueleto": {"esc": 1.45, "alto": 1.95, "pescoco": Vector3(0, 0.90, 0), "ombro": Vector3(0.205, 0.84, 0.01), "quadril": Vector3(0.075, 0.44, 0), "joelho": 0.20, "passo": 0.62},
	"cavaleiro": {"esc": 1.55, "alto": 2.2, "pescoco": Vector3(0, 0.90, 0.01), "ombro": Vector3(0.245, 0.83, 0.02), "quadril": Vector3(0.095, 0.44, 0), "joelho": 0.20, "passo": 0.5},
	"coveiro": {"esc": 1.5, "alto": 2.05, "pescoco": Vector3(0, 0.85, 0.03), "ombro": Vector3(0.19, 0.76, 0.06), "passo": 0.0},
	"rei": {"esc": 2.1, "alto": 3.7, "pescoco": Vector3(0, 0.98, 0.03), "ombro": Vector3(0.30, 0.88, 0.03), "passo": 0.0},
	"cao": {"esc": 1.5, "alto": 1.45, "passo": 0.75},
	"corvo": {"esc": 1.5, "alto": 2.0, "passo": 0.0},
	"inchado": {"esc": 1.6, "alto": 2.25, "pescoco": Vector3(0, 0.92, 0.09), "ombro": Vector3(0.30, 0.84, 0.02), "quadril": Vector3(0.14, 0.34, 0), "joelho": 0.15, "passo": 0.42},
	"fantasma": {"esc": 1.5, "alto": 2.2, "pescoco": Vector3(0, 0.84, 0.02), "ombro": Vector3(0.18, 0.76, 0.04), "passo": 0.0},
	"bruxa": {"esc": 1.5, "alto": 2.35, "pescoco": Vector3(0, 0.86, 0.02), "ombro": Vector3(0.16, 0.74, 0.04), "passo": 0.0},
	"dragao": {"esc": 1.9, "alto": 3.1, "passo": 0.0},
	"escudeiro": {"esc": 2.40, "alto": 3.54, "pescoco": Vector3(0, 0.93, 0.03), "ombro": Vector3(0.25, 0.85, 0.03), "quadril": Vector3(0.085, 0.44, 0), "joelho": 0.20, "passo": 0.5},
	"monge": {"esc": 2.46, "alto": 3.66, "pescoco": Vector3(0, 0.92, 0.03), "ombro": Vector3(0.235, 0.82, 0.05), "passo": 0.0},
	"barao": {"esc": 2.52, "alto": 4.14, "pescoco": Vector3(0, 0.95, 0.02), "ombro": Vector3(0.28, 0.85, 0.03), "quadril": Vector3(0.10, 0.44, 0), "joelho": 0.20, "passo": 0.45},
	"irmas": {"esc": 2.40, "alto": 3.47, "pescoco": Vector3(0, 0.91, 0.01), "ombro": Vector3(0.165, 0.80, 0.04), "passo": 0.0},
	"carrasco": {"esc": 2.64, "alto": 3.96, "pescoco": Vector3(0, 0.93, 0.03), "ombro": Vector3(0.28, 0.84, 0.04), "passo": 0.0},
	"rainha": {"esc": 2.52, "alto": 4.08, "pescoco": Vector3(0, 0.92, 0.02), "ombro": Vector3(0.20, 0.82, 0.03), "passo": 0.0},
	"bispo": {"esc": 2.46, "alto": 4.32, "pescoco": Vector3(0, 0.95, 0.02), "ombro": Vector3(0.255, 0.84, 0.04), "passo": 0.0},
	"senhor": {"esc": 2.52, "alto": 3.60, "pescoco": Vector3(0, 0.96, 0.03), "ombro": Vector3(0.265, 0.84, 0.03), "quadril": Vector3(0.10, 0.44, 0), "joelho": 0.20, "passo": 0.5},
	"viuva": {"esc": 2.40, "alto": 3.60, "pescoco": Vector3(0, 0.92, 0.02), "ombro": Vector3(0.20, 0.82, 0.03), "passo": 0.0},
	"afogado": {"esc": 2.70, "alto": 4.38, "pescoco": Vector3(0, 0.93, 0.03), "ombro": Vector3(0.265, 0.85, 0.03), "passo": 0.0},
	"arqueira": {"esc": 1.6, "alto": 2.2, "pescoco": Vector3(0, 0.89, 0.01), "ombro": Vector3(0.165, 0.82, 0.02), "quadril": Vector3(0.07, 0.44, 0), "joelho": 0.20, "passo": 0.65},
	"mago": {"esc": 1.6, "alto": 2.4, "pescoco": Vector3(0, 0.90, 0.01), "ombro": Vector3(0.18, 0.80, 0.03), "passo": 0.0},
	"heroi": {"esc": 1.6, "alto": 2.2, "pescoco": Vector3(0, 0.90, 0.01), "ombro": Vector3(0.235, 0.83, 0.02), "quadril": Vector3(0.09, 0.44, 0), "joelho": 0.20, "passo": 0.6},
}
const PECAS := {
	"esqueleto": ["corpo", "cabeca", "braco", "bracoe", "coxa", "canela", "cabeca2", "cabeca3", "braco2", "bracoe2"],
	"cavaleiro": ["corpo", "cabeca", "cabeca2", "braco", "bracoe", "coxa", "canela"],
	"coveiro": ["corpo", "cabeca", "braco", "bracoe"],
	"rei": ["corpo", "cabeca", "braco", "bracoe"],
	"cao": ["corpo", "pata", "patat"],
	"corvo": ["corpo", "asa", "asae"],
	"inchado": ["corpo", "cabeca", "braco", "bracoe", "coxa", "canela"],
	"fantasma": ["corpo", "cabeca", "braco", "bracoe"],
	"bruxa": ["corpo", "cabeca", "braco", "bracoe"],
	"dragao": ["corpo", "asa", "asae"],
	"arqueira": ["braco2", "bracoe2", "braco3", "bracoe3", "corpo", "cabeca", "braco", "bracoe", "coxa", "canela"],
	"mago": ["braco2", "bracoe2", "corpo", "cabeca", "braco", "bracoe"],
	"heroi": ["braco2", "bracoe2", "corpo", "cabeca", "braco", "bracoe", "coxa", "canela"],
}

## Rivais que entram em pessoa: só carregam no duelo deles. As pernas de três são emprestadas
const RIVAIS := ["escudeiro", "monge", "barao", "irmas", "carrasco", "rainha", "bispo", "senhor", "viuva", "afogado"]
const CAJADO := ["monge", "rainha", "bispo", "senhor", "afogado"]
## "golpe" a partir daqui é o golpe especial do chefe (some 0 a 1,25)
const GOLPE_CHEFE := 10.0
const PERNAS := {"escudeiro": "esqueleto", "barao": "cavaleiro", "senhor": "cavaleiro"}


static func pecas(tipo: String) -> Array:
	if not RIVAIS.has(tipo):
		return PECAS[tipo]
	return ["corpo", "cabeca", "braco", "bracoe"] + (["coxa", "canela"] if PERNAS.has(tipo) else [])


## Peças que mudam de um monstro para o outro: nem todos são iguais
const VARIA := {
	"esqueleto": [{}, {"cabeca": "cabeca2", "braco": "braco2"}, {"cabeca": "cabeca3", "bracoe": "bracoe2"}, {"cabeca": "cabeca3", "braco": "braco2"}],
	"cavaleiro": [{}, {"cabeca": "cabeca2"}],
	# Nos heróis o número é o da arma da Build
	"heroi": [{}, {"braco": "braco2"}, {"bracoe": "bracoe2"}],
	"arqueira": [{}, {"braco": "braco2", "bracoe": "bracoe2"}, {"braco": "braco3", "bracoe": "bracoe3"}],
	"mago": [{}, {"bracoe": "bracoe2"}, {"braco": "braco2"}],
}

static var _malhas := {}


## jeito: "" na partida, "_p" de perto, "_l" leve para celular fraco
static func malha(nome: String, jeito := "") -> Mesh:
	var dono := nome.get_slice("_", 0)
	if PERNAS.has(dono) and nome.get_slice("_", 1) in ["coxa", "canela"]:
		nome = PERNAS[dono] + "_" + nome.get_slice("_", 1)
	var n := nome + jeito
	if not _malhas.has(n):
		_malhas[n] = load(PASTA + n + ".res")
	return _malhas[n]


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://jogo/boneco3d.gdshader")
	m.set_shader_parameter("grao", load("res://arte/cena/ruido.png"))
	return m


## Nome da peça para o monstro de número "id".
static func qual(tipo: String, peca: String, id: int) -> String:
	if not VARIA.has(tipo):
		return peca
	var v: Array = VARIA[tipo]
	return v[posmod(id, v.size())].get(peca, peca)


static func contorno() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://jogo/contorno3d.gdshader")
	return m


static func _g(x := 0.0, y := 0.0, z := 0.0) -> Basis:
	return Basis.from_euler(Vector3(x, y, z))


## fase = ciclo do passo; anda = 0 parado, 1 andando; golpe = 0 a 1 ao longo do ataque (-1 sem ataque);
## t = relógio, para respirar.
static func pose(tipo: String, x: Transform3D, fase: float, anda: float, golpe: float, t: float) -> Array:
	var d: Dictionary = CORPOS[tipo]
	var r := []
	var s := sin(fase)
	var c := cos(fase)
	var respira := sin(t * 2.2 + x.origin.x * 3.0)
	if tipo == "corvo":
		var bate := sin(t * 13.0 + fase)
		var corpo := x * Transform3D(_g(0.12 + 0.05 * bate), Vector3(0, -0.05 * bate, 0))
		r.append(["corpo", corpo])
		r.append(["asa", corpo * Transform3D(_g(0, 0.1, 0.15 + bate * 0.7), Vector3(0.06, 0.03, 0.02))])
		r.append(["asae", corpo * Transform3D(_g(0, -0.1, -0.15 - bate * 0.7), Vector3(-0.06, 0.03, 0.02))])
		return r
	if tipo == "dragao":
		# Bate as asas devagar; o corpo sobe quando elas descem
		var bate := sin(t * 3.4 + fase)
		var corpo := x * Transform3D(_g(0.06 - 0.05 * cos(t * 3.4 + fase), 0, 0.06 * sin(t * 0.9)), Vector3(0, -0.10 * bate, 0))
		r.append(["corpo", corpo])
		r.append(["asa", corpo * Transform3D(_g(0, 0.05, 0.22 + bate * 0.55), Vector3(0.12, 0.13, 0.12))])
		r.append(["asae", corpo * Transform3D(_g(0, -0.05, -0.22 - bate * 0.55), Vector3(-0.12, 0.13, 0.12))])
		return r
	if tipo == "cao":
		# Galope: as patas de trás empurram quando as da frente esticam
		var pula := absf(sin(fase * 0.5)) * 0.10 * anda
		var bote := sin(maxf(golpe, 0.0) * PI)
		var corpo := x * Transform3D(_g(0.10 * s * anda - 0.35 * bote), Vector3(0, pula + 0.10 * bote, 0.12 * bote))
		r.append(["corpo", corpo])
		for l in [-1.0, 1.0]:
			var f: float = fase + l * 0.35
			r.append(["pata", corpo * Transform3D(_g(-sin(f) * d.passo * anda - 0.7 * bote), Vector3(0.085 * l, 0.36, 0.20))])
			r.append(["patat", corpo * Transform3D(_g(sin(f) * d.passo * anda), Vector3(0.08 * l, 0.36, -0.24))])
		return r
	var flutua: bool = not d.has("quadril")
	# Ataque: arma sobe para trás, desce com força e volta
	var arma := 0.0
	var torce := 0.0
	if golpe >= 0.0:
		var sobe := smoothstep(0.0, 0.35, golpe)
		var desce := smoothstep(0.35, 0.55, golpe)
		var volta := smoothstep(0.65, 1.0, golpe)
		arma = (-1.5 * sobe + 2.5 * desce) * (1.0 - volta)
		torce = (-0.35 * sobe + 0.75 * desce) * (1.0 - volta)
	if tipo == "arqueira" and golpe >= 0.0:
		# Puxa a corda e solta: o corpo quase não gira
		arma = 0.30 * smoothstep(0.0, 0.3, golpe) * (1.0 - smoothstep(0.3, 0.5, golpe))
		torce = -0.12 * sin(golpe * PI)
	elif tipo == "mago" and golpe >= 0.0:
		arma *= 0.55
	var quica := absf(c) * 0.045 * anda if not flutua else sin(t * 2.0 + fase) * 0.03
	var inclina := 0.0
	var ergue := Vector3.ZERO
	var outro := 0.0
	var balanco := 0.28
	if tipo == "mago":
		balanco = 0.07
		quica = absf(c) * 0.04 * anda
	elif tipo == "arqueira":
		balanco = 0.10
	if RIVAIS.has(tipo):
		if tipo == "irmas":
			# As Irmãs não pisam no chão: flutuam e balançam, uma no contratempo da outra
			quica = 0.13 + sin(t * 2.3 + x.origin.x * 2.0) * 0.06
			inclina = 0.06
		elif flutua:
			quica = absf(c) * 0.05 * anda
		var apoia := tipo in CAJADO
		if apoia:
			balanco = 0.07  # quem tem cajado anda com ele em pé
		if golpe >= GOLPE_CHEFE:
			# O golpe anunciado: ergue tudo devagar, treme, e bate no chão na hora em que o poder cai
			var q := golpe - GOLPE_CHEFE
			var sobe := smoothstep(0.0, 0.35, q)
			var desce := smoothstep(0.90, 1.0, q)
			var volta := smoothstep(1.06, 1.25, q)
			var fica := 1.0 - volta
			var treme := sin(t * 46.0) * 0.02 * sobe * (1.0 - desce)
			torce = 0.0
			arma = ((-0.45 if apoia else -1.45) * sobe + (0.70 if apoia else 2.35) * desce) * fica + treme
			ergue = Vector3(0, (0.24 * sobe - 0.36 * desce) * fica, 0.10 * desce * fica)
			outro = (-1.15 * sobe + 1.35 * desce) * fica - treme
			inclina += (-0.20 * sobe + 0.48 * desce) * fica
			quica += (0.10 * sobe - 0.10 * desce) * fica * (2.0 if tipo == "irmas" else 1.0)
	# Peso: o corpo passa por cima do pé que está no chão, amassa ao pisar e estica ao subir
	var parado := 1.0 - anda
	var pesa: float = {"cavaleiro": 1.35, "inchado": 1.6, "coveiro": 1.2, "bruxa": 0.7}.get(tipo, 1.0) if not RIVAIS.has(tipo) else 1.25
	var lado := (0.028 * s * anda + 0.012 * sin(t * 0.9 + x.origin.z) * parado) * pesa
	var estica := 1.0 + ((absf(c) - 0.55) * 0.035 * anda * pesa if not flutua else 0.0) + 0.008 * respira * parado
	var bote := 0.0
	if golpe >= 0.0 and golpe < GOLPE_CHEFE and not tipo in ["arqueira", "mago"]:
		# Encolhe para trás, investe na batida e volta
		bote = (-0.07 * smoothstep(0.0, 0.32, golpe) + 0.24 * smoothstep(0.35, 0.52, golpe)) * (1.0 - smoothstep(0.62, 1.0, golpe))
		inclina += bote * 1.3
		quica -= absf(bote) * 0.22
	elif tipo == "arqueira" and golpe >= 0.0:
		bote = -0.07 * smoothstep(0.28, 0.36, golpe) * (1.0 - smoothstep(0.4, 0.8, golpe))  # o coice do arco
	var tronco := x * Transform3D(_g(0.10 * anda + 0.02 * respira + inclina, 0.13 * s * anda - torce, 0.055 * s * anda * pesa) * Basis.from_scale(Vector3(2.0 - estica, estica, 2.0 - estica)), Vector3(lado, quica, bote))
	# O Inchado balança a barriga de um lado para o outro
	if tipo == "inchado":
		tronco = tronco * Transform3D(_g(0, 0, 0.07 * s * anda) * Basis.from_scale(Vector3(1.0 + 0.02 * respira, 1.0 - 0.015 * respira, 1.0 + 0.02 * respira)), Vector3.ZERO)
	r.append(["corpo", tronco])
	# Parado, olha em volta de vez em quando
	var olha := 0.38 * smoothstep(0.55, 0.9, absf(sin(t * 0.45 + x.origin.x))) * signf(sin(t * 0.45 + x.origin.x)) * parado if golpe < 0.0 else 0.0
	r.append(["cabeca", tronco * Transform3D(_g(-0.22 - 0.05 * anda + 0.03 * respira - inclina * 0.5 + 0.05 * absf(s) * anda, -0.11 * s * anda + torce * 0.6 + olha, 0.05 * c * anda - lado * 1.2 + (0.10 * sin(fase * 0.5) * anda if tipo == "esqueleto" else 0.0)) * Basis.from_scale(Vector3.ONE * 1.22), d.pescoco)])
	var o: Vector3 = d.ombro
	r.append(["braco", tronco * Transform3D(_g(-balanco * s * anda + 0.03 * respira + arma, 0, 0.10), o + ergue)])
	r.append(["bracoe", tronco * Transform3D(_g(0.22 * s * anda - 0.03 * respira - 0.25 * maxf(torce, 0.0) + outro, 0, -0.10), Vector3(-o.x, o.y, o.z))])
	if flutua:
		return r
	for l in [-1.0, 1.0]:
		var f: float = fase if l > 0.0 else fase + PI
		var coxa := x * Transform3D(_g(-sin(f) * d.passo * anda - 0.06 - (maxf(bote, 0.0) * 2.4 * -l) * parado, 0, 0.05 * l), Vector3(d.quadril.x * l + lado * 0.8, d.quadril.y + quica * 0.6, bote * 0.85))
		r.append(["coxa", coxa])
		# O joelho dobra quando a perna passa por baixo do corpo, indo para a frente
		r.append(["canela", coxa * Transform3D(_g(0.10 + maxf(cos(f), 0.0) * 1.05 * anda), Vector3(0, -d.joelho, 0.005))])
	return r


## Monta um personagem com nós comuns (ícones e poses).
static func monta(tipo: String, mat: Material, fase := 0.8, anda := 0.6, golpe := -1.0) -> Node3D:
	var g := Node3D.new()
	for p in pose(tipo, Transform3D(), fase, anda, golpe, 0.4):
		var i := MeshInstance3D.new()
		i.mesh = malha(tipo + "_" + p[0], "_p")
		i.transform = p[1]
		i.material_override = mat
		g.add_child(i)
	return g


# ---------- torres ----------

## Altura em que a peça que se mexe (arqueiro, sino, balista) encaixa em cada nível.
static func encaixe(tipo: String, nivel: int) -> float:
	return {"arqueiros": 1.28 + nivel * 0.18, "sino": 1.66 + nivel * 0.12, "balista": 0.92 + nivel * 0.2, "obelisco": 1.92 + nivel * 0.17}.get(tipo, 0.0)


static func torre_material() -> ShaderMaterial:
	var m := material()
	m.set_shader_parameter("neve", 0.9)
	return m


static func monta_torre(tipo: String, nivel: int, mat: Material, mat_peca: Material) -> Node3D:
	var g := Node3D.new()
	for q in [["%s_%d" % [tipo, nivel], 0.0, mat], ["%s_peca_%d" % [tipo, nivel], encaixe(tipo, nivel), mat_peca]]:
		if q[1] == 0.0 and "_peca_" in q[0]:  # braseiro e caldeirão são uma peça só
			continue
		var i := MeshInstance3D.new()
		i.mesh = malha(q[0], "_p")
		i.position.y = q[1]
		i.material_override = q[2]
		g.add_child(i)
	return g
