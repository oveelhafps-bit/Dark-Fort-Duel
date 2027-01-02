extends RefCounted
## O que fica guardado no aparelho entre uma partida e outra.

const D = preload("res://regras/dados.gd")
const Missoes = preload("res://regras/missoes.gd")

## Os testes trocam este nome para não mexer no jogo de ninguém.
static var arquivo := "user://progresso.json"

var liberado := 1
var cinzas := 0
var forja := {}
var vitorias := 0
## Quantas vezes cada duelo já foi vencido, a partir da segunda: {"3": 2}
var repete := {}
## Opções: volumes de 0 a 1, qualidade da imagem (auto, bonita, leve) e se a tela treme
var sons := {"musica": 1.0, "efeitos": 1.0, "voz": 1.0}
var grafico := "auto"
var treme := true
var no_discord := true   # só no app de PC
## Quem luta por você, e a onda mais longe do modo Sem Fim
var heroi := "guardiao"
var recorde := 0
## Torre dos Reis: quantos reis caíram na melhor subida. Desafio do Dia: o dia e a melhor onda dele
var torre := 0
var desafio := {"dia": 0, "onda": 0}
## Treino de cada herói: {"xp": n, "dons": [-1, -1, -1]}
var treino := {}
## As três Builds, a que está em uso e quantas armas e selos a pessoa já viu na tela
var builds: Array = []
var qual_build := 0
var vistos_build := 0
## Conta do online: {"id", "chave"}. Vazia até a pessoa entrar. Com login e senha ganha também
## "login", "versao" (a do servidor) e "sujo" (há progresso daqui que ainda não subiu).
var conta := {}
## Missões do dia: a data, quanto já foi feito de cada uma e as que já pagaram
var dia := ""
var feito := {}
var pagas: Array = []
## Monstros que já foram apresentados
var vistos: Array = []


func _init() -> void:
	for id in D.ORDEM_HEROIS:
		treino[id] = {"xp": 0, "dons": [-1, -1, -1]}
	for tt in D.BUILDS:
		builds.append({"heroi": "guardiao", "torres": tt.duplicate(), "arma": 0, "selo": "caca"})
	if not FileAccess.file_exists(arquivo):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(arquivo))
	if not d is Dictionary:
		push_warning("Progresso ilegível: começando do zero")
		return
	liberado = maxi(int(d.get("liberado", 1)), 1)
	cinzas = maxi(int(d.get("cinzas", 0)), 0)
	vitorias = maxi(int(d.get("vitorias", 0)), 0)
	if d.get("repete") is Dictionary:
		for k in d.repete:
			if str(k).is_valid_int() and (d.repete[k] is float or d.repete[k] is int) and d.repete[k] > 1:
				repete[str(k)] = int(d.repete[k])
	var s = d.get("sons", {})
	for k in sons:
		# Quem tinha desligado o som antes de existir Opções continua sem som
		sons[k] = clampf(float(s.get(k, 1.0 if bool(d.get("som", true)) else 0.0)) if s is Dictionary else 1.0, 0.0, 1.0)
	grafico = str(d.get("grafico", "auto")) if str(d.get("grafico", "auto")) in ["auto", "bonita", "leve"] else "auto"
	treme = bool(d.get("treme", true))
	no_discord = bool(d.get("no_discord", true))
	recorde = maxi(int(d.get("recorde", 0)), 0)
	torre = clampi(int(d.get("torre", 0)), 0, D.RIVAIS_EM_CAMPO.size())
	var de = d.get("desafio", {})
	if de is Dictionary:
		desafio = {"dia": int(de.get("dia", 0)), "onda": maxi(int(de.get("onda", 0)), 0)}
	if d.get("heroi") is String and D.HEROIS.has(d.heroi) and tem_heroi(d.heroi):
		heroi = d.heroi
	var tr = d.get("treino", {})
	if tr is Dictionary:
		for id in D.ORDEM_HEROIS:
			var x = tr.get(id)
			if x is Dictionary:
				treino[id].xp = maxi(int(x.get("xp", 0)), 0)
				if x.get("dons") is Array and x.dons.size() == 3:
					treino[id].dons = x.dons.map(func(v): return int(v) if (v is float or v is int) and int(v) in [0, 1] else -1)
	_le_builds(d)
	var c = d.get("conta", {})
	if c is Dictionary and c.get("id") is String and c.get("chave") is String:
		conta = {"id": c.id, "chave": c.chave}
		if c.get("login") is String:
			conta.login = c.login
			conta.versao = maxi(int(c.get("versao", 0)), 0)
			conta.sujo = bool(c.get("sujo", true))
	if d.get("vistos") is Array:
		vistos = d.vistos
	var m = d.get("missoes", {})
	if m is Dictionary and m.get("dia") is String:
		dia = m.dia
		if m.get("feito") is Dictionary:
			for k in m.feito:
				feito[k] = maxi(int(m.feito[k]), 0)
		if m.get("pagas") is Array:
			pagas = m.pagas
	var f = d.get("forja", {})
	if f is Dictionary:
		for i in D.FORJA:
			forja[i.id] = clampi(int(f.get(i.id, 0)), 0, D.FORJA_MAX)
	_da_conta = JSON.stringify(para_conta())


## Quem vem de antes das Builds começa com as três prontas e o herói que já usava.
func _le_builds(d: Dictionary) -> void:
	for b in builds:
		b.heroi = heroi
	vistos_build = maxi(int(d.get("vistos_build", 0)), 0)
	var l = d.get("builds")
	if not l is Array:
		return
	for i in mini(l.size(), builds.size()):
		if not l[i] is Dictionary:
			continue
		var b: Dictionary = builds[i]
		if l[i].get("heroi") is String and D.HEROIS.has(l[i].heroi) and tem_heroi(l[i].heroi):
			b.heroi = l[i].heroi
		if l[i].get("torres") is Array:
			var tt := D.ORDEM_TORRES.filter(func(x): return l[i].torres.has(x))
			if tt.size() == D.BUILD_TORRES:
				b.torres = tt
		var a := int(l[i].get("arma", 0))
		if a >= 0 and a < 3 and tem_item(D.ARMAS[b.heroi][a]):
			b.arma = a
		if l[i].get("selo") is String and D.SELOS.has(l[i].selo) and tem_item(D.SELOS[l[i].selo]):
			b.selo = l[i].selo
	qual_build = clampi(int(d.get("qual_build", 0)), 0, builds.size() - 1)
	heroi = build().heroi


## O que vai para a conta: tudo menos o que é deste aparelho.
func para_conta() -> Dictionary:
	return {"versao": 1, "liberado": liberado, "cinzas": cinzas, "forja": forja, "vitorias": vitorias, "repete": repete, "vistos": vistos, "heroi": heroi, "recorde": recorde, "torre": torre, "desafio": desafio, "treino": treino, "builds": builds, "qual_build": qual_build, "vistos_build": vistos_build,
		"missoes": {"dia": dia, "feito": feito, "pagas": pagas}}


func com_login() -> bool:
	return conta.has("login")


## Já jogou alguma coisa neste aparelho?
func tem_jogo() -> bool:
	return liberado > 1 or cinzas > 0 or recorde > 0 or avanco(para_conta()) > 0


## Quanto já andou, para escolher entre dois aparelhos que jogaram sem internet.
static func avanco(d: Dictionary) -> int:
	var soma := (maxi(int(d.get("liberado", 1)), 1) - 1) * 5000 + int(d.get("torre", 0)) * 1000 + int(d.get("recorde", 0)) * 50 + int(d.get("cinzas", 0))
	if d.get("treino") is Dictionary:
		for id in d.treino:
			if d.treino[id] is Dictionary:
				soma += int(d.treino[id].get("xp", 0))
	if d.get("forja") is Dictionary:
		for id in d.forja:
			for n in clampi(int(d.forja[id]), 0, D.FORJA_MAX):
				soma += D.forja_custo(n)
	return soma


## Grava no aparelho o progresso que veio da conta, com as opções daqui. Depois é só abrir outro Progresso.
func recebe_da_conta(d: Dictionary, nova_conta: Dictionary) -> void:
	d = d.duplicate(true)
	d.merge({"sons": sons, "grafico": grafico, "treme": treme, "no_discord": no_discord, "conta": nova_conta}, true)
	var a := FileAccess.open(arquivo, FileAccess.WRITE)
	if a != null:
		a.store_string(JSON.stringify(d))
		a.close()


var _da_conta := ""

func guarda() -> void:
	if com_login():
		# Só marca quando mudou algo que vai para a conta (mexer no volume não conta)
		var agora := JSON.stringify(para_conta())
		if _da_conta != "" and agora != _da_conta:
			conta.sujo = true
		_da_conta = agora
	var tudo := para_conta()
	tudo.merge({"sons": sons, "grafico": grafico, "treme": treme, "no_discord": no_discord, "conta": conta})
	var a := FileAccess.open(arquivo, FileAccess.WRITE)
	if a == null:
		push_warning("Não deu para guardar o progresso")
		return
	a.store_string(JSON.stringify(tudo))
	a.close()


func tem_heroi(id: String) -> bool:
	return liberado >= D.HEROIS[id].duelo


func escolhe_heroi(id: String) -> bool:
	if not tem_heroi(id):
		return false
	if build().heroi != id:
		build().heroi = id
		build().arma = 0
	heroi = id
	guarda()
	return true


func build() -> Dictionary:
	return builds[qual_build]


func tem_build() -> bool:
	return liberado > D.BUILD_DUELO


## Esta arma ou este selo já foi ganho?
func tem_item(item: Dictionary) -> bool:
	var a: Dictionary = item.get("abre", {})
	return liberado > a.get("duelo", 0) and torre >= a.get("torre", 0)


## Quantas armas e selos já foram ganhos (0 enquanto a Build não abriu).
func itens_build() -> int:
	if not tem_build():
		return 0
	var n := D.SELOS.values().filter(tem_item).size()
	for h in D.ARMAS:
		if tem_heroi(h):
			n += D.ARMAS[h].filter(tem_item).size()
	return n


## Há arma ou selo novo que a pessoa ainda não viu?
func build_nova() -> bool:
	return itens_build() > vistos_build


func viu_build() -> void:
	if build_nova():
		vistos_build = itens_build()
		guarda()


func troca_build(i: int) -> void:
	qual_build = i
	heroi = build().heroi
	guarda()


func escolhe_arma(i: int) -> bool:
	if not tem_item(D.ARMAS[heroi][i]):
		return false
	build().arma = i
	guarda()
	return true


func escolhe_selo(id: String) -> bool:
	if not tem_item(D.SELOS[id]):
		return false
	build().selo = id
	guarda()
	return true


## Põe ou tira uma torre. Com as quatro cheias não entra outra.
func troca_torre(tipo: String) -> bool:
	var tt: Array = build().torres
	if tt.has(tipo):
		tt.erase(tipo)
	elif tt.size() < D.BUILD_TORRES:
		tt.append(tipo)
	else:
		return false
	return true


## Ao sair da escolha: completa o que faltou e guarda na ordem do jogo.
func fecha_torres() -> void:
	var tt: Array = build().torres
	for x in D.ORDEM_TORRES:
		if tt.size() < D.BUILD_TORRES and not tt.has(x):
			tt.append(x)
	build().torres = D.ORDEM_TORRES.filter(func(x): return tt.has(x))
	guarda()


## [nível, quanto já tem para o próximo]
func treino_de(id: String) -> Array:
	return D.treino_nivel(treino[id].xp)


## Há dom aprendido e ainda não escolhido?
func falta_dom(id: String) -> bool:
	return range(3).any(func(i): return treino_de(id)[0] >= D.TREINO_DONS[i] and treino[id].dons[i] < 0)


func escolhe_dom(id: String, qual: int, lado: int) -> bool:
	if treino_de(id)[0] < D.TREINO_DONS[qual]:
		return false
	treino[id].dons[qual] = lado
	guarda()
	return true


## O herói que lutou aprende. Devolve {"xp", "subiu": nível novo ou 0, "dom": aprendeu um dom agora}.
func treina(id: String, xp: int) -> Dictionary:
	var antes: int = treino_de(id)[0]
	if antes >= D.TREINO_MAX:
		return {"xp": 0, "subiu": 0, "dom": false}
	treino[id].xp += xp
	var agora: int = treino_de(id)[0]
	guarda()
	return {"xp": xp, "subiu": agora if agora > antes else 0, "dom": D.TREINO_DONS.any(func(n): return n > antes and n <= agora)}


## Quanto o personagem em uso já evoluiu: os reis crescem junto (D.EVOLUI).
func evolucao() -> float:
	return D.evolucao(forja, treino_de(heroi)[0], tem_build())


## Fim do Sem Fim: paga pelas ondas e guarda o recorde. "novo" diz se foi recorde.
func fecha_semfim(onda: int) -> Dictionary:
	var ganho := D.premio_semfim(onda)
	cinzas += ganho
	var novo := onda > recorde
	recorde = maxi(recorde, onda)
	guarda()
	return {"cinzas": ganho, "novo": false, "recorde": novo}


## Fim da Torre dos Reis: paga por rei derrubado e guarda a melhor subida.
func fecha_torre(reis: int, vencedor: int) -> Dictionary:
	var ganho := D.premio_torre(reis)
	cinzas += ganho
	vitorias += int(vencedor == 0)
	var novo := reis > torre
	torre = maxi(torre, reis)
	guarda()
	return {"cinzas": ganho, "novo": false, "recorde": novo}


## A melhor onda no desafio deste dia (0: ainda não jogou hoje).
func desafio_de(qual: int) -> int:
	return desafio.onda if desafio.dia == qual else 0


## Fim do Desafio do Dia: a primeira partida de cada dia paga um pouco mais.
func fecha_desafio(qual: int, onda: int) -> Dictionary:
	var antes := desafio_de(qual)
	var ganho := D.premio_semfim(onda) + (D.DESAFIO_PRIMEIRA if desafio.dia != qual and onda > 0 else 0)
	cinzas += ganho
	if onda > 0:
		desafio = {"dia": qual, "onda": maxi(antes, onda)}
	guarda()
	return {"cinzas": ganho, "novo": false, "recorde": onda > antes}


func nivel(id: String) -> int:
	return forja.get(id, 0)


func pode_forjar(id: String) -> bool:
	return nivel(id) < D.FORJA_MAX and cinzas >= D.forja_custo(nivel(id))


func forjar(id: String) -> bool:
	if not pode_forjar(id):
		return false
	cinzas -= D.forja_custo(nivel(id))
	forja[id] = nivel(id) + 1
	guarda()
	return true


## As três de hoje. Dia novo zera a contagem; relógio atrasado não traz missão de volta.
func missoes(hoje := Time.get_date_string_from_system()) -> Array:
	if hoje > dia:
		dia = hoje
		feito = {}
		pagas = []
	return Missoes.do_dia(dia)


func missao_pronta(m: Dictionary) -> bool:
	return int(feito.get(m.id, 0)) >= m.meta and not pagas.has(m.id)


func tem_missao_pronta() -> bool:
	return missoes().any(missao_pronta)


## Soma a partida que acabou. Devolve quantas missões ela completou.
func conta_missoes(duelo) -> int:
	var hoje := missoes()
	var s := Missoes.soma(duelo)
	var novas := 0
	for m in hoje:
		var antes := missao_pronta(m)
		feito[m.id] = mini(int(feito.get(m.id, 0)) + int(s.get(m.id, 0)), m.meta)
		novas += int(missao_pronta(m) and not antes)
	guarda()
	return novas


func recebe(m: Dictionary) -> bool:
	if not missoes().has(m) or not missao_pronta(m):
		return false
	pagas.append(m.id)
	cinzas += m.cinzas
	guarda()
	return true


## Fecha a partida: devolve as cinzas ganhas e se liberou um duelo novo.
## Quantas vezes este duelo já foi vencido. Quem vem de antes de existir repetição venceu uma vez cada um.
func vezes(numero: int) -> int:
	return repete.get(str(numero), 1 if numero < liberado else 0)


func fecha(numero: int, vencedor: int, onda: int) -> Dictionary:
	var vez := vezes(numero)
	var ganho := D.premio(numero, vencedor, onda, vez)
	cinzas += ganho
	var novo := false
	if vencedor == 0:
		vitorias += 1
		if vez > 0:
			repete[str(numero)] = vez + 1
		if numero == liberado:
			liberado += 1
			novo = true
	guarda()
	return {"cinzas": ganho, "novo": novo}


## Duelo online e Guerra: pagam cinzas como um duelo (o último liberado, ou "n"), mas não liberam rival novo.
func premia(vencedor: int, onda: int, n := 0) -> Dictionary:
	var ganho := D.premio(n if n > 0 else liberado, vencedor, onda)
	cinzas += ganho
	guarda()
	return {"cinzas": ganho, "novo": false}
