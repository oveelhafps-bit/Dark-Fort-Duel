extends RefCounted
## Os números que aparecem ao passar o mouse. Só lê as regras, nunca muda nada.
## Cada função devolve {"nome", "sub", "linhas": [[rótulo, valor]], "efeitos": [[texto, 1 bom / -1 ruim / 0]], "n": {números crus, para os testes}}.
## O dano das torres e do herói é o de antes da armadura; no monstro, "Sofre" já conta a armadura e os efeitos.

const D = preload("res://regras/dados.gd")
const Campo = preload("res://regras/campo.gd")


static func num(v: float) -> String:
	if absf(v) >= 100.0 or absf(v - roundf(v)) < 0.05:
		return str(roundi(v))
	return ("%.1f" % v).replace(".", ",")


## Porcentagem: de 10 para cima sem vírgula, que é mais fácil de ler
static func pc(v: float) -> String:
	return (str(roundi(v * 100.0)) if absf(v) >= 0.0995 else num(v * 100.0)) + "%"


## "+15%" ou "-20%" a partir do multiplicador
static func mais(m: float) -> String:
	return ("+" if m >= 1.0 else "-") + pc(absf(m - 1.0))


static func seg(v: float) -> String:
	return num(maxf(v, 0.0)) + " s"


static func _nova(nome: String, sub := "") -> Dictionary:
	return {"nome": nome, "sub": sub, "linhas": [], "efeitos": [], "n": {}}


# ---------- torres ----------

static func faz_torre(tipo: String, nivel: int, caminho := -1):
	var t := Campo.Torre.new()
	t.tipo = tipo
	t.nivel = nivel
	t.caminho = caminho
	return t


## O dano de um tiro, com forja, selo e regra do dia
static func dano_de(c: Campo, t) -> float:
	var dano: float = D.num(t, "dano") * c.forca(t.tipo) * c._caca(t.tipo, "dano")
	if t.tipo == "caldeirao":
		dano *= 1.0 + D.ACIDO_DANO * D.TORRES.caldeirao.acido[t.nivel]  # o ácido cai antes do golpe e já ajuda nele
	return dano


static func torre(c: Campo, t) -> Dictionary:
	var d: Dictionary = D.TORRES[t.tipo]
	var sub := "Nível %d" % (t.nivel + 1)
	if t.nivel == 2 and t.caminho >= 0:
		sub += ", " + D.CAMINHOS[t.tipo][t.caminho].nome
	var f := _nova(d.nome, sub)
	var forca: float = c.forca(t.tipo)
	var dano := dano_de(c, t)
	var espera: float = D.num(t, "espera") * c.rel("tambor", "espera") / (1.0 + c.fj("engrenagem")) * (D.PRECES[1].vale if c.furia > 0.0 else 1.0)
	if c.feitico.has("inverno"):
		espera /= D.poder("inverno").vale
	var alcance: float = c.alcance_de(t) * (D.poder("cego").vale if c.feitico.has("cego") else 1.0)
	var brasa: float = c.sel("brasa", "fogo")
	f.n = {"dano": dano, "espera": espera, "alcance": alcance}
	var l: Array = f.linhas
	l.append(["Dano", num(dano)])
	l.append(["Ataques por segundo", num(1.0 / espera)])
	l.append(["Dano por segundo", num(dano / espera)])
	l.append(["Alcance", num(alcance)])
	match t.tipo:
		"arqueiros":
			var alvos := int(D.num(t, "alvos", 1))
			if alvos > 1:
				l.append(["Alvos por vez", str(alvos)])
			if D.num(t, "voador", 1.0) > 1.0:
				l.append(["Dano em voador", num(dano * D.num(t, "voador", 1.0))])
			if c.reliquias.has("flecha"):
				var r := D.reliquia("flecha")
				l.append(["Fogo por segundo", "%s por %s" % [num(r.queima[t.nivel] * forca * brasa), seg(r.tempo)]])
		"braseiro":
			f.n.fogo = d.queima[t.nivel] * forca * brasa
			l.append(["Área do fogo", num(D.num(t, "raio"))])
			l.append(["Fogo por segundo", "%s por %s" % [num(f.n.fogo), seg(d.queima_tempo)]])
			if D.num(t, "chao") > 0.0:
				l.append(["Chão em chamas", "%s/s por %s" % [num(D.num(t, "chao") * forca * brasa), seg(D.num(t, "chao_tempo"))]])
		"sino":
			f.n.lento = D.num(t, "lento")
			l.append(["Deixa lento", "-%s por %s" % [pc(f.n.lento), seg(d.lento_tempo * forca)]])
			if D.num(t, "para") > 0.0:
				l.append(["Paralisa", seg(D.num(t, "para"))])
		"balista":
			if D.num(t, "chefe", 1.0) > 1.0:
				l.append(["Dano em chefe", num(dano * D.num(t, "chefe", 1.0))])
			l.append(["Armadura", "ignora"])
			if D.num(t, "linha") > 0.0:
				l.append(["Acerta", "todos na linha"])
		"obelisco":
			var saltos := int(D.num(t, "saltos") + c.sel("trovao", "saltos", 0))
			l.append(["Monstros por raio", str(saltos)])
			if saltos > 1:
				l.append(["A cada salto", mais(D.num(t, "perde")) + " de dano"])
		"caldeirao":
			var acido: float = d.acido[t.nivel]
			l.append(["Área do ácido", num(d.raio)])
			l.append(["Tira armadura", "-%s por %s" % [pc(acido), seg(D.num(t, "acido_tempo") * forca)]])
			l.append(["Alvo sofre", "%s de dano" % mais(1.0 + D.ACIDO_DANO * acido)])
			if D.num(t, "veneno") > 0.0:
				l.append(["Veneno por segundo", num(D.num(t, "veneno") * forca)])
			if D.num(t, "cobica") > 0.0:
				l.append(["Ouro por morte", "+" + pc(D.num(t, "cobica"))])
	l.append(["Acerta voador", "sim" if d.ar else "não"])

	var e: Array = f.efeitos
	if t.apagada > 0.0:
		e.append(["Apagada: volta em " + seg(t.apagada), -1])
	if c.furia > 0.0:
		e.append(["Fúria: %s de ritmo, %s" % [mais(1.0 / D.PRECES[1].vale), seg(c.furia)], 1])
	if c.feitico.has("cego"):
		e.append(["Escuridão: %s de alcance, %s" % [mais(D.poder("cego").vale), seg(c.feitico.cego)], -1])
	if c.feitico.has("inverno"):
		e.append(["Inverno: %s de ritmo, %s" % [mais(D.poder("inverno").vale), seg(c.feitico.inverno)], -1])
	var n: int = c.forja.get(t.tipo, 0)
	if n > 0:
		e.append(["Forja %d: %s de dano" % [n, mais(1.0 + D.FORJA_PASSO * n)], 1])
	if c.fj("alcance") > 0.0:
		e.append(["Olho de Águia: %s de alcance" % mais(1.0 + c.fj("alcance")), 1])
	if c.fj("engrenagem") > 0.0:
		e.append(["Engrenagens: %s de ritmo" % mais(1.0 + c.fj("engrenagem")), 1])
	if c.reliquias.has("tambor"):
		e.append(["Tambor de Guerra: %s de ritmo" % mais(1.0 / D.reliquia("tambor").espera), 1])
	if c.reliquias.has("olho"):
		e.append(["Olho do Corvo: %s de alcance" % mais(D.reliquia("olho").alcance), 1])
	if c.selo != "" and D.SELOS[c.selo].torres.has(t.tipo):
		e.append(["%s: %s" % [D.SELOS[c.selo].nome, _selo_curto(c.selo)], 1])
	if c.regra.has("torre"):
		e.append(["Regra do dia: %s de dano" % mais(c.regra.torre), 1 if c.regra.torre > 1.0 else -1])
	if c.lenda(t.tipo):
		e.append(["Lendária: " + D.LENDAS[t.tipo].conta.to_lower(), 1])
	return f


static func _selo_curto(id: String) -> String:
	var s: Dictionary = D.SELOS[id]
	match id:
		"caca": return "%s de dano, %s de alcance" % [mais(s.dano), mais(s.alcance)]
		"brasa": return "fogo queima x%s" % num(s.fogo)
		"gelo": return "%s de dano em lento ou parado" % mais(s.dano)
		"trovao": return "+%d saltos" % s.saltos
		"praga": return "morto espalha veneno de %s/s" % num(s.veneno)
	return "%s de vida e dano do herói" % mais(s.heroi)


## Na hora de construir: os números e o que só vale agora. Os ganhos de sempre já estão na conta e aparecem na torre pronta.
static func nova(c: Campo, tipo: String) -> Dictionary:
	var f := torre(c, faz_torre(tipo, 0))
	f.efeitos = f.efeitos.filter(func(e): return e[1] < 0 or e[0].begins_with("Fúria") or e[0].begins_with("Lendária"))
	return f


## Como fica depois: o valor de agora e o novo na mesma linha, só no que muda.
static func melhoria(c: Campo, t, caminho := -1) -> Dictionary:
	var agora := torre(c, t)
	var f := torre(c, faz_torre(t.tipo, t.nivel + 1, caminho))
	var antes := {}
	for l in agora.linhas:
		antes[l[0]] = l[1]
	for l in f.linhas:
		if antes.has(l[0]):
			if antes[l[0]] != l[1]:
				l.append(antes[l[0]])
		else:
			l.append("")  # novidade deste caminho
	f.efeitos = []
	return f


## As quatro formas da torre lado a lado: nível 1, nível 2 e os dois caminhos.
static func torre_toda(c: Campo, tipo: String) -> Dictionary:
	var cam: Array = D.CAMINHOS[tipo]
	var f := _nova(D.TORRES[tipo].nome, "Com tudo o que você já tem")
	f.linhas.append(["", ["Nível 1", "Nível 2", cam[0].nome, cam[1].nome]])
	var formas := [torre(c, faz_torre(tipo, 0)), torre(c, faz_torre(tipo, 1)), torre(c, faz_torre(tipo, 2, 0)), torre(c, faz_torre(tipo, 2, 1))]
	var rotulos := []
	for x in formas:
		for l in x.linhas:
			if not rotulos.has(l[0]):
				rotulos.append(l[0])
	for r in rotulos:
		var v := []
		for x in formas:
			var achou: Array = x.linhas.filter(func(l): return l[0] == r)
			v.append(achou[0][1] if not achou.is_empty() else "-")
		f.linhas.append([r, v[0] if v.count(v[0]) == 4 else v])
	f.efeitos = formas[0].efeitos
	return f


# ---------- herói ----------

static func heroi(c: Campo) -> Dictionary:
	var q: Dictionary = D.HEROIS[c.heroi_tipo]
	var a: Dictionary = D.ARMAS[c.heroi_tipo][c.arma]
	var f := _nova(q.nome, "Nível %d, %s" % [c.treino, a.nome] if c.arma > 0 else "Nível %d" % c.treino)
	var dano: float = c.H.dano * pow(1.08, c.onda) * c.bravura() * c.rel("sede", "dano")
	var area: float = a.get("area", q.area) * c.dom("area")
	# O herói só ataca em passo inteiro do jogo: a espera arredonda para cima
	var ritmo := 0.0
	var falta: float = c.H.espera
	while falta > 0.0:
		falta -= D.PASSO
		ritmo += D.PASSO
	f.n = {"dano": dano, "espera": ritmo}
	var l: Array = f.linhas
	l.append(["Vida", num(c.heroi_max()) if c.heroi.vida >= c.heroi_max() else "%s de %s" % [num(maxf(c.heroi.vida, 0.0)), num(c.heroi_max())]])
	l.append(["Dano", num(dano)])
	l.append(["Ataques por segundo", num(1.0 / ritmo)])
	l.append(["Dano por segundo", num(dano / ritmo)])
	l.append(["Alcance", num(c.H.alcance)])
	if area > 0.0:
		l.append(["Área do golpe", num(area)])
	if a.get("fura", q.fura):
		l.append(["Armadura", "ignora"])
	l.append(["Segura", "%d monstros" % c.H.segura if c.H.segura > 1 else "1 monstro"])
	l.append(["Cura fora da briga", num(c.H.cura) + "/s"])
	l.append(["Velocidade", num(c.H.vel)])
	l.append(["Acerta voador", "sim" if q.ar else "não"])
	var e: Array = f.efeitos
	if c.heroi.volta > 0.0:
		e.append(["Caído: volta em " + seg(c.heroi.volta), -1])
	if c.feitico.has("teia"):
		e.append(["Teia: não anda por " + seg(c.feitico.teia), -1])
	if c.heroi.segurando > 0:
		e.append(["Segurando monstros: não se cura", -1])
	if c.onda > 0:
		e.append(["Onda %d: %s de dano" % [c.onda, mais(pow(1.08, c.onda))], 1])
	if c.treino > 1:
		e.append(["Nível %d: %s de vida e dano" % [c.treino, mais(1.0 + D.TREINO_PASSO * (c.treino - 1))], 1])
	var n: int = c.forja.get("heroi", 0)
	if n > 0:
		e.append(["Forja %d: %s de vida e dano" % [n, mais(1.0 + D.FORJA_PASSO * n)], 1])
	if c.selo == "sangue":
		e.append(["%s: %s" % [D.SELOS.sangue.nome, _selo_curto("sangue")], 1])
	if c.reliquias.has("sede"):
		e.append(["Lâmina Sedenta: %s de dano, cura %s por golpe" % [mais(D.reliquia("sede").dano), num(D.reliquia("sede").cura)], 1])
	if a.has("gela"):
		e.append(["%s: deixa -%s lento" % [a.nome, pc(a.gela)], 1])
	if c.regra.has("heroi"):
		e.append(["Regra do dia: dano x%s" % num(c.regra.heroi), 1])
	return f


## "qual" 0 é o poder da hora, 1 o que se mira no chão.
static func magia(c: Campo, qual: int) -> Dictionary:
	var q: Dictionary = D.HEROIS[c.heroi_tipo]
	var nome: String = q.um if qual == 0 else q.dois
	var f := _nova(nome, "Magia: " + q.nome)
	var forte: float = pow(1.08, c.onda) * c.bravura()
	var brasa: float = c.sel("brasa", "fogo")
	var l: Array = f.linhas
	match nome:
		"Golpe":
			f.n.dano = D.GOLPE.dano * forte
			l.append_array([["Dano em todos", num(f.n.dano)], ["Área", num(D.GOLPE.raio * c.dom("um_raio"))]])
		"Muralha":
			f.n.dano = D.MURALHA.dano * c.dom("dois_dano") * forte * brasa
			l.append_array([["Dano por segundo", num(f.n.dano)], ["Deixa lento", "-" + pc(D.MURALHA.lento)], ["Duração", seg(D.MURALHA.dura * c.dom("dois_dura"))], ["Área", num(D.MURALHA.raio)]])
		"Rajada":
			f.n.dano = q.rajada.dano * forte
			var quantas := int(q.rajada.flechas * c.dom("um_quantos"))
			l.append_array([["Flechas", str(quantas)], ["Dano por flecha", num(f.n.dano)], ["Dano total", num(f.n.dano * quantas)], ["Alcance", num(q.rajada.raio)]])
		"Espinhos":
			f.n.dano = q.espinhos.dano * c.dom("dois_dano") * forte
			l.append_array([["Dano por segundo", num(f.n.dano)], ["Deixa lento", "-" + pc(q.espinhos.lento)], ["Duração", seg(q.espinhos.dura)], ["Área", num(q.espinhos.raio * c.dom("dois_raio"))]])
		"Nevasca":
			f.n.dano = q.nevasca.dano * forte
			var para: float = q.nevasca.para * c.dom("um_para")
			l.append_array([["Dano em todos", num(f.n.dano)], ["Congela", seg(para)], ["Congela chefe", seg(para * 0.4)], ["Área", num(q.nevasca.raio * c.dom("um_raio"))]])
		"Meteoro":
			f.n.dano = q.meteoro.dano * c.dom("dois_dano") * forte
			l.append_array([["Dano em todos", num(f.n.dano)], ["Fogo por segundo", num(q.meteoro.queima * c.bravura() * brasa) + " por 3 s"], ["Área", num(q.meteoro.raio)]])
	l.append(["Armadura", "ignora"])
	l.append(["Acerta voador", "sim" if nome in ["Rajada", "Nevasca"] else "não"])
	var falta: float = c.heroi.golpe if qual == 0 else c.heroi.muralha
	l.append(["Recarga", seg(c.golpe_espera() if qual == 0 else c.muralha_espera())])
	if falta > 0.0:
		f.efeitos.append(["Volta em " + seg(falta), -1])
	if c.heroi.volta > 0.0:
		f.efeitos.append(["Herói caído: sem magia", -1])
	if c.reliquias.has("furia"):
		f.efeitos.append(["Punho da Fúria: recarga %s" % mais(D.reliquia("furia").espera), 1])
	if c.fj("grimorio") > 0.0:
		f.efeitos.append(["Grimório: recarga %s" % mais(1.0 - c.fj("grimorio")), 1])
	if c.lenda("grimorio"):
		f.efeitos.append(["Lendário: a cada 3 magias, uma volta na hora", 1])
	return f


# ---------- monstros ----------

## Quanto do dano entra neste monstro agora. Mesma conta de ferir() no campo.
static func sofre(c: Campo, e, fura := false) -> float:
	var acido: float = e.acido if e.acido_tempo > 0.0 else 0.0
	var m: float = 1.0 if fura else 1.0 - D.INIMIGOS[e.tipo].armadura * (1.0 - acido)
	m *= 1.0 + D.ACIDO_DANO * acido
	if c.selo == "gelo" and (e.lento_tempo > 0.0 or e.parado > 0.0):
		m *= D.SELOS.gelo.dano
	if c.feitico.has("ferro"):
		m *= D.poder("ferro").vale
	if D.CHEFES.has(e.tipo):
		m *= c.rel("reis", "dano") * (1.0 + c.fj("matareis"))
		if c.lenda("matareis") and e.vida <= e.vida_max * 0.5:
			m *= D.LENDAS.matareis.dano
		if c.feitico.has("escudo"):
			m *= D.poder("escudo").vale
	return 0.0 if e.sumido else m


## Quanto ele anda por segundo agora. Mesma conta de _anda_inimigos() no campo.
static func anda(c: Campo, e) -> float:
	if e.parado > 0.0 or e.preso or e.briga:
		return 0.0
	var k := 1.0
	if e.lento_tempo > 0.0:
		k = 1.0 - e.lento * (0.5 if D.CHEFES.has(e.tipo) and not e.ar else 1.0)
	k *= c.rel("geada", "vel") * c.regra.get("vel", 1.0)
	if c.lenda("espinheiro") and not e.ar and e.pos.distance_to(c.forte) <= D.ESPINHEIRO_RAIO:
		k *= D.LENDAS.espinheiro.vel
	if c.feitico.has("mare"):
		k *= D.poder("mare").vale
	if not e.ar:
		for m in c.muralhas:
			if e.pos.distance_to(m.p) <= m.get("raio", D.MURALHA.raio):
				k = minf(k, 1.0 - m.get("lento", D.MURALHA.lento))
	return D.INIMIGOS[e.tipo].vel * k


const FAZ := {
	"coveiro": "Levanta um morto a cada 4 s", "fantasma": "Some por 1,8 s: nada acerta", "inchado": "Estoura e tira 80 de vida do herói perto",
	"bruxa": "Cura 16% da vida dos outros a cada 3 s", "rei": "Apaga as torres perto por 4 s, a cada 9 s", "dragao": "Apaga duas torres por 4,5 s, a cada 8 s",
}

static func _poder_de(tipo: String) -> String:
	if FAZ.has(tipo):
		return FAZ[tipo]
	var d: Dictionary = D.INIMIGOS[tipo]
	if not d.has("poder"):
		return ""
	var p := D.poder(d.poder)
	return "%s: %s, a cada %s" % [p.nome, p.dica, seg(d.cada)]


## "meu": ele anda no seu campo e paga a você quando morre.
static func monstro(c: Campo, e, meu := true, guerra := false) -> Dictionary:
	var d: Dictionary = D.INIMIGOS[e.tipo]
	var f := _nova(d.nome, "Chefe" if D.CHEFES.has(e.tipo) else (("Tropa do rival" if meu else "Sua tropa") if guerra else "Mandado pelo rival" if e.enviado and meu else "Monstro" if meu else "No campo do rival"))
	var sobra := sofre(c, e)
	f.n = {"sofre": sobra, "anda": anda(c, e)}
	var l: Array = f.linhas
	l.append(["Vida", "%s de %s" % [num(ceilf(e.vida)), num(ceilf(e.vida_max))]])
	var acido: float = e.acido if e.acido_tempo > 0.0 else 0.0
	l.append(["Armadura", pc(d.armadura * (1.0 - acido))])
	l.append(["Sofre", pc(sobra) + " do dano"])
	l.append(["Velocidade", num(f.n.anda) if f.n.anda > 0.0 else "parado"])
	if d.golpe > 0.0:
		l.append(["Dano no herói", num(d.golpe) + "/s"])
		if guerra and e.tipo != "fantasma":
			l.append(["Dano na tropa", num(d.golpe * D.GUERRA.briga * pow(D.VIDA_POR_ONDA, maxi(c.onda - 1, 0))) + "/s"])
	l.append(["Tira do castelo", "%d de chama" % int(d.chama)])
	if meu:
		f.n.ouro = _ouro(c, e)
		f.n.almas = 0 if e.enviado or e.erguido else d.almas * int(c.rel("almas", "almas"))
		l.append(["Ao morrer", "%s de ouro, %d almas" % [num(f.n.ouro), f.n.almas] if f.n.almas > 0 else num(f.n.ouro) + " de ouro"])
	var x: Array = f.efeitos
	# Aqui bom e ruim são para você: o que atrapalha o monstro é verde
	var b := 1 if meu else -1
	if e.sumido:
		x.append(["Sumido: nada acerta", -b])
	if e.preso:
		x.append(["Preso pelo herói", b])
	if e.parado > 0.0:
		x.append(["Parado: " + seg(e.parado), b])
	if e.lento_tempo > 0.0:
		x.append(["Lento: -%s, %s" % [pc(e.lento * (0.5 if D.CHEFES.has(e.tipo) and not e.ar else 1.0)), seg(e.lento_tempo)], b])
	if e.queima_tempo > 0.0:
		x.append(["Queimando: %s/s, %s" % [num(e.queima * c.sel("brasa", "fogo") * sobra), seg(e.queima_tempo)], b])
	if acido > 0.0:
		x.append(["Ácido: armadura -%s, sofre %s, %s" % [pc(acido), mais(1.0 + D.ACIDO_DANO * acido), seg(e.acido_tempo)], b])
		if e.veneno > 0.0:
			x.append(["Veneno: %s/s" % num(e.veneno * sofre(c, e, true)), b])
		if e.cobica > 0.0:
			x.append(["Ouro Podre: paga +" + pc(e.cobica), b])
	if c.feitico.has("ferro"):
		x.append(["Bênção de Ferro: sofre metade, " + seg(c.feitico.ferro), -b])
	if c.feitico.has("mare"):
		x.append(["Maré: %s de velocidade, %s" % [mais(D.poder("mare").vale), seg(c.feitico.mare)], -b])
	if D.CHEFES.has(e.tipo):
		if c.feitico.has("escudo"):
			x.append(["Escudo Negro: %s de dano, %s" % [mais(D.poder("escudo").vale), seg(c.feitico.escudo)], -b])
		if c.reliquias.has("reis"):
			x.append(["Fim dos Reis: sofre " + mais(D.reliquia("reis").dano), b])
		if c.fj("matareis") > 0.0:
			x.append(["Mata-Reis: sofre " + mais(1.0 + c.fj("matareis")), b])
	if c.reliquias.has("geada"):
		x.append(["Geada Eterna: %s de velocidade" % mais(D.reliquia("geada").vel), b])
	if _poder_de(e.tipo) != "":
		x.append([_poder_de(e.tipo), -b])
	return f


static func _ouro(c: Campo, e) -> float:
	if e.erguido or c.feitico.has("avareza"):
		return 0.0
	var g: float = D.INIMIGOS[e.tipo].ouro * c.ouro_mult * c.rel("moeda", "ouro") * (1.0 + c.fj("saque"))
	if e.acido_tempo > 0.0:
		g *= 1.0 + e.cobica
	return g * (0.5 if e.enviado else 1.0)


# ---------- cartas de almas ----------

## "c" manda, "la" é o campo onde a tropa nasce.
static func envio(c: Campo, la: Campo, qual: int, guerra: bool) -> Dictionary:
	var v: Dictionary = D.ENVIOS[qual]
	var d: Dictionary = D.INIMIGOS[v.tipo]
	var quantos: int = v.quantos + (D.LENDAS.estandarte.mais if c.lenda("estandarte") else 0)
	var f := _nova(v.nome, "Ataque ao rival: %d almas" % v.custo)
	var vida: float = d.vida * pow(D.VIDA_POR_ONDA, maxi(la.onda - 1, 0)) * (1.0 + c.fj("estandarte")) * la.dureza * la.regra.get("vida", 1.0) * (la.aperto if guerra else 1.0)
	f.n = {"vida": vida, "quantos": quantos}
	var l: Array = f.linhas
	l.append(["Tropa", "%d x %s" % [quantos, d.nome]])
	l.append(["Vida de cada um", num(vida)])
	l.append(["Armadura", pc(d.armadura)])
	l.append(["Velocidade", num(d.vel)])
	if d.golpe > 0.0:
		l.append(["Dano no herói", num(d.golpe) + "/s"])
		if guerra and v.tipo != "fantasma":
			l.append(["Dano na tropa", num(d.golpe * D.GUERRA.briga * pow(D.VIDA_POR_ONDA, maxi(la.onda - 1, 0))) + "/s"])
	l.append(["Se todos chegarem", "-%d de chama" % (int(d.chama) * quantos)])
	if d.ar:
		f.efeitos.append(["Voa: só algumas torres acertam", 1])
	if _poder_de(v.tipo) != "":
		f.efeitos.append([_poder_de(v.tipo), 1])
	if c.fj("estandarte") > 0.0:
		f.efeitos.append(["Estandarte: %s de vida" % mais(1.0 + c.fj("estandarte")), 1])
	if c.lenda("estandarte"):
		f.efeitos.append(["Lendário: um monstro a mais", 1])
	return f


static func prece(c: Campo, qual: int) -> Dictionary:
	var p: Dictionary = D.PRECES[qual]
	var f := _nova(p.nome, "Prece: %d almas" % p.custo)
	var l: Array = f.linhas
	match p.id:
		"ouro": l.append(["Ouro", "+%d" % p.ouro])
		"furia": l.append_array([["Ritmo das torres", mais(1.0 / p.vale)], ["Duração", seg(p.dura)]])
		"vela": l.append(["Chama do castelo", "+%d" % p.chama])
		"gelo": l.append_array([["Congela todos", seg(p.para)], ["Congela chefe", seg(p.para * 0.4)]])
		"raio":
			f.n.dano = p.dano * pow(1.12, c.onda)
			l.append_array([["Dano em todos", num(f.n.dano)], ["Armadura", "ignora"]])
	if c.furia > 0.0 and p.id == "furia":
		f.efeitos.append(["Valendo: " + seg(c.furia), 1])
	return f


# ---------- relíquias, castelo e menus ----------

static func reliquia(c: Campo, id: String) -> Dictionary:
	var r := D.reliquia(id)
	var f := _nova(r.nome, "Relíquia")
	var l: Array = f.linhas
	match id:
		"flecha": l.append_array([["Fogo, nível 1 / 2 / 3", "%s / %s / %s por segundo" % [num(r.queima[0] * c.forca("arqueiros") * c.sel("brasa", "fogo")), num(r.queima[1] * c.forca("arqueiros") * c.sel("brasa", "fogo")), num(r.queima[2] * c.forca("arqueiros") * c.sel("brasa", "fogo"))]], ["Duração", seg(r.tempo)]])
		"renasce": l.append(["Herói volta em", seg(r.volta), seg(c.H.volta * (1.0 - c.fj("folego")))])
		"sede": l.append_array([["Dano do herói", mais(r.dano)], ["Cura por golpe", "+%s de vida" % num(r.cura)]])
		"furia": l.append(["Recarga das magias", mais(r.espera)])
		"moeda": l.append(["Ouro por morte", mais(r.ouro)])
		"almas": l.append(["Almas por morte", "x%d" % r.almas])
		"tambor": l.append(["Ritmo das torres", mais(1.0 / r.espera)])
		"olho": l.append(["Alcance das torres", mais(r.alcance)])
		"vela": l.append(["Chama do castelo", "+%d" % r.chama])
		"ossos": l.append_array([["Dano da explosão", num(r.dano * pow(1.12, c.onda))], ["Área", num(r.raio)]])
		"geada": l.append(["Velocidade deles", mais(r.vel)])
		"reis": l.append(["Dano em chefes", mais(r.dano)])
	return f


static func castelo(c: Campo) -> Dictionary:
	var f := _nova("Castelo", "Cai quando a chama chega a zero")
	f.linhas.append(["Chama", str(c.chama)])
	if c.fj("espinheiro") > 0.0:
		f.linhas.append(["Espinhos no portão", num(c.fj("espinheiro") * pow(1.12, c.onda)) + "/s"])
	if c.lenda("espinheiro"):
		f.efeitos.append(["Espinhos: %s de velocidade" % mais(D.LENDAS.espinheiro.vel), 1])
	if c.lenda("forte"):
		f.efeitos.append(["Última chama: já usada" if c.reacendeu else "Última chama: volta uma vez com 3", -1 if c.reacendeu else 1])
	return f


## Quanto o item dá agora e no próximo nível.
static func forja(id: String, n: int) -> Dictionary:
	var item: Dictionary = D.FORJA.filter(func(x): return x.id == id)[0]
	var f := _nova(item.nome, "Nível %d de %d" % [n, D.FORJA_MAX])
	var par: Array = {
		"heroi": ["Vida e dano", 0.06, true], "forte": ["Chama do castelo", 1.0, false], "cofre": ["Ouro no início", 8.0, false],
		"alcance": ["Alcance das torres", 0.015, true], "engrenagem": ["Ritmo das torres", 0.02, true], "grimorio": ["Recarga das magias", -0.03, true],
		"folego": ["Tempo caído", -0.05, true], "saque": ["Ouro por morte", 0.03, true], "ceifador": ["Almas no início", 3.0, false],
		"estandarte": ["Vida da tropa", 0.06, true], "matareis": ["Dano em chefes", 0.04, true], "espinheiro": ["Espinhos por segundo", 2.5, false],
		"sino": ["Dano e tempo", 0.06, true], "caldeirao": ["Dano e tempo", 0.06, true],
	}.get(id, ["Dano", 0.06, true])
	var diz := func(k: int) -> String: return mais(1.0 + par[1] * k) if par[2] else "+" + num(par[1] * k)
	if n < D.FORJA_MAX:
		f.linhas.append([par[0], diz.call(n + 1), diz.call(n)])
	else:
		f.linhas.append([par[0], diz.call(n)])
	f.efeitos.append([("Lendário: " if n >= D.FORJA_MAX else "No nível 10: ") + D.LENDAS[id].conta.to_lower(), 1 if n >= D.FORJA_MAX else 0])
	return f


static func selo(id: String) -> Dictionary:
	var s: Dictionary = D.SELOS[id]
	var f := _nova(s.nome, "Selo")
	match id:
		"caca": f.linhas.append_array([["Dano", mais(s.dano)], ["Alcance", mais(s.alcance)]])
		"brasa": f.linhas.append(["Fogo por segundo", "x" + num(s.fogo)])
		"gelo": f.linhas.append(["Dano em lento ou parado", mais(s.dano)])
		"trovao": f.linhas.append(["Saltos do raio", "+%d" % s.saltos])
		"praga": f.linhas.append_array([["Veneno por segundo", num(s.veneno)], ["Duração", seg(s.tempo)], ["Área", num(s.raio)]])
		"sangue": f.linhas.append(["Vida e dano do herói", mais(s.heroi)])
	if not s.torres.is_empty():
		f.efeitos.append(["Vale para: " + ", ".join(s.torres.map(func(x): return D.TORRES[x].nome)), 0])
	return f
