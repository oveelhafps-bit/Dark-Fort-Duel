// Servidor do online do Dark Fort Duel (Cloudflare Workers + D1).
// Duelo gravado: cada um luta contra a partida que outra pessoa já jogou.
// Rodar no PC: node servidor/local.js   Testar: node servidor/teste.js

const GENTE = ["Lobo", "Corvo", "Urso", "Javali", "Falcão", "Cão", "Carrasco", "Ferreiro", "Monge", "Arqueiro", "Lanceiro",
	"Sentinela", "Vigia", "Andarilho", "Coveiro", "Sineiro", "Barão", "Conde", "Escudeiro", "Cavaleiro", "Bruxo", "Caçador", "Guardião", "Duque"];
const LUGAR = ["das Cinzas", "do Brejo", "de Ferro", "do Norte", "sem Rosto", "da Noite", "das Brasas", "do Gelo", "da Torre",
	"do Bosque", "da Neve", "do Trovão", "das Sombras", "do Sino", "da Chama", "de Pedra"];
const FORJA = ["arqueiros", "braseiro", "sino", "balista", "obelisco", "caldeirao", "heroi", "forte", "cofre",
	"alcance", "engrenagem", "grimorio", "folego", "saque", "ceifador", "estandarte", "matareis", "espinheiro"];

const MAPAS = 4;
// Guerra online: as partidas dela usam versões de 1000 para cima e um mapa só
const MAPA_GUERRA = 6;
const daGuerra = (versao) => versao >= 1000;
const HEROIS = 3;
const ROSTOS = 10;
const GUARDA = 5;            // partidas guardadas por jogador
const MAIS_TEXTO = 16000;    // letras das ordens
const MENOR_DUELO = 25;      // segundos: nem no 2x uma vitória sai antes disso
const BILHETE_VALE = 3600;   // segundos

const SEMFIM_VALE = 4 * 3600;
// Relógio das ondas do jogo (10 s até a primeira, 24 s entre elas), no 2x e com folga de 8 s
const menorSemFim = (onda) => (10 + (onda - 1) * 24) / 2 - 8;

const CABECA = {
	"content-type": "application/json; charset=utf-8",
	"cache-control": "no-store",
	"access-control-allow-origin": "*",
	"access-control-allow-methods": "GET, POST, OPTIONS",
	"access-control-allow-headers": "content-type",
	"access-control-max-age": "86400",
};

class Recusa extends Error {
	constructor(codigo, texto) { super(texto); this.codigo = codigo; }
}

const responde = (dado, codigo = 200) => new Response(JSON.stringify(dado), { status: codigo, headers: CABECA });
const sorte = (n) => crypto.getRandomValues(new Uint32Array(1))[0] % n;
const novoNome = () => `${GENTE[sorte(GENTE.length)]} ${LUGAR[sorte(LUGAR.length)]} ${2 + sorte(98)}`;
const inteiro = (v, de, ate) => {
	if (!Number.isInteger(v) || v < de || v > ate) throw new Recusa(400, "pedido inválido");
	return v;
};

async function resumo(texto) {
	const b = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(texto));
	return [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
}

async function corpo(pedido) {
	const texto = await pedido.text();
	if (texto.length > MAIS_TEXTO * 2) throw new Recusa(413, "grande demais");
	try {
		const d = JSON.parse(texto);
		if (d && typeof d === "object" && !Array.isArray(d)) return d;
	} catch { /* cai na recusa */ }
	throw new Recusa(400, "pedido inválido");
}

async function quem(db, d) {
	if (typeof d.id !== "string" || typeof d.chave !== "string" || d.id.length > 64 || d.chave.length > 128) throw new Recusa(401, "não reconhecido");
	const j = await db.prepare("SELECT * FROM jogadores WHERE id = ?").bind(d.id).first();
	const chave = await resumo(d.chave);
	if (!j || (j.chave !== chave && !await db.prepare("SELECT 1 AS tem FROM sessoes WHERE chave = ? AND jogador = ?").bind(chave, j.id).first())) throw new Recusa(401, "não reconhecido");
	return j;
}

async function lugar(db, j) {
	if (!j.jogos) return 0;
	const r = await db.prepare("SELECT COUNT(*) AS n FROM (SELECT 1 FROM jogadores WHERE jogos > 0 AND (pontos > ? OR (pontos = ? AND id < ?)) LIMIT 999)").bind(j.pontos, j.pontos, j.id).first();
	return r.n + 1;
}

const ficha = async (db, j) => ({ nome: j.nome, rosto: j.rosto, pontos: j.pontos, jogos: j.jogos, vitorias: j.vitorias, lugar: await lugar(db, j) });

async function entra(db, agora) {
	const id = crypto.randomUUID();
	const chave = crypto.randomUUID() + crypto.randomUUID();
	const nome = novoNome();
	const rosto = 1 + sorte(ROSTOS);
	await db.prepare("INSERT INTO jogadores (id, chave, nome, rosto, visto) VALUES (?, ?, ?, ?, ?)").bind(id, await resumo(chave), nome, rosto, agora).run();
	return { id, chave, eu: { nome, rosto, pontos: 1000, jogos: 0, vitorias: 0, lugar: 0 } };
}

async function trocaNome(db, d) {
	const j = await quem(db, d);
	j.nome = novoNome();
	j.rosto = 1 + sorte(ROSTOS);
	await db.prepare("UPDATE jogadores SET nome = ?, rosto = ? WHERE id = ?").bind(j.nome, j.rosto, j.id).run();
	return { eu: await ficha(db, j) };
}

async function painel(db, d) {
	const j = await quem(db, d);
	const r = await db.prepare("SELECT nome, rosto, pontos, vitorias, id = ? AS eu FROM jogadores WHERE jogos > 0 ORDER BY pontos DESC, id LIMIT 8").bind(j.id).all();
	return { eu: await ficha(db, j), melhores: r.results };
}

/// Sorteia uma gravação entre as de pontos mais próximos, nunca do próprio jogador.
async function rival(db, d, agora) {
	const j = await quem(db, d);
	const versao = inteiro(d.versao, 1, 1e6);
	const pega = (sinal, ordem) => db.prepare(
		`SELECT id, jogador FROM partidas WHERE versao = ? AND pontos ${sinal} ? ORDER BY pontos ${ordem} LIMIT 15`).bind(versao, j.pontos).all();
	const [acima, abaixo] = await Promise.all([pega(">=", "ASC"), pega("<", "DESC")]);
	const outras = [...acima.results, ...abaixo.results].filter((p) => p.jogador !== j.id);
	const bilhete = crypto.randomUUID();
	let mapa = daGuerra(versao) ? MAPA_GUERRA : sorte(MAPAS), contra = 0, saida = null;
	if (outras.length) {
		const p = await db.prepare("SELECT p.mapa, p.fim, p.forja, p.ordens, p.pontos, q.nome, q.rosto FROM partidas p JOIN jogadores q ON q.id = p.jogador WHERE p.id = ?")
			.bind(outras[sorte(outras.length)].id).first();
		if (p) {
			mapa = p.mapa;
			contra = p.pontos;
			saida = { nome: p.nome, rosto: p.rosto, pontos: p.pontos, fim: p.fim, forja: JSON.parse(p.forja), ordens: p.ordens };
		}
	}
	await db.prepare("INSERT OR REPLACE INTO bilhetes (jogador, id, mapa, contra, criado) VALUES (?, ?, ?, ?, ?)").bind(j.id, bilhete, mapa, contra, agora).run();
	return { bilhete, mapa, rival: saida };
}

function confereOrdens(texto) {
	if (typeof texto !== "string" || texto.length > MAIS_TEXTO) throw new Recusa(400, "pedido inválido");
	let l;
	try { l = JSON.parse(texto); } catch { throw new Recusa(400, "pedido inválido"); }
	let antes = 0;
	const certo = Array.isArray(l) && l.length <= 1500 && l.every((k) => {
		const ok = Array.isArray(k) && k.length >= 2 && k.length <= 4 && k.every(Number.isInteger) && k[0] >= antes && k[1] >= 0 && k[1] <= 6;
		if (ok) antes = k[0];
		return ok;
	});
	if (!certo) throw new Recusa(400, "pedido inválido");
	return { texto: JSON.stringify(l), obras: l.filter((k) => k[1] === 0).length };
}

/// Fecha o duelo: gasta o bilhete, acerta os pontos (Elo) e guarda a partida para os outros enfrentarem.
async function resultado(db, d, agora) {
	const j = await quem(db, d);
	const versao = inteiro(d.versao, 1, 1e6);
	const vencedor = inteiro(d.vencedor, 0, 2);
	const fim = inteiro(d.fim, 0, 20000);
	const { texto, obras } = confereOrdens(d.ordens);
	const forja = {};
	for (const f of FORJA) forja[f] = inteiro(d.forja?.[f] ?? 0, 0, 10);
	if (daGuerra(versao)) forja.quem = inteiro(d.forja?.quem ?? 0, 0, HEROIS - 1);
	const b = await db.prepare("SELECT * FROM bilhetes WHERE jogador = ? AND id = ?").bind(j.id, String(d.bilhete)).first();
	if (!b || agora - b.criado > BILHETE_VALE) throw new Recusa(409, "duelo já fechado");
	if (daGuerra(versao) !== (b.mapa === MAPA_GUERRA)) throw new Recusa(400, "pedido inválido");
	if (vencedor === 0 && agora - b.criado < MENOR_DUELO) throw new Recusa(400, "rápido demais");
	// Quem apaga o bilhete é quem leva: dois envios ao mesmo tempo não contam duas vezes
	const gasto = await db.prepare("DELETE FROM bilhetes WHERE jogador = ? AND id = ?").bind(j.id, b.id).run();
	if (!gasto.meta.changes) throw new Recusa(409, "duelo já fechado");
	let muda = 0;
	if (b.contra > 0) {
		const espera = 1 / (1 + 10 ** ((b.contra - j.pontos) / 400));
		muda = Math.round(32 * ([1, 0, 0.5][vencedor] - espera));
		if (vencedor === 0) muda = Math.max(muda, 1);
		muda = Math.max(muda, -j.pontos);
	}
	// Contra o computador não vale ponto nem ranking
	const vale = b.contra > 0 ? 1 : 0;
	j.pontos += muda;
	j.jogos += vale;
	j.vitorias += vale && vencedor === 0 ? 1 : 0;
	const passos = [db.prepare("UPDATE jogadores SET pontos = ?, jogos = ?, vitorias = ?, visto = ? WHERE id = ?").bind(j.pontos, j.jogos, j.vitorias, agora, j.id)];
	// Desistência logo no começo não vira rival de ninguém
	if (obras >= 3 && fim > 30 * 90) {
		passos.push(db.prepare("INSERT INTO partidas (jogador, versao, mapa, pontos, fim, forja, ordens) VALUES (?, ?, ?, ?, ?, ?, ?)")
			.bind(j.id, versao, b.mapa, j.pontos, fim, JSON.stringify(forja), texto));
		// Cinco de cada modo: jogar Guerra não apaga os duelos, nem o contrário
		const modo = daGuerra(versao) ? ">=" : "<";
		passos.push(db.prepare(`DELETE FROM partidas WHERE jogador = ? AND versao ${modo} 1000 AND id NOT IN (SELECT id FROM partidas WHERE jogador = ? AND versao ${modo} 1000 ORDER BY id DESC LIMIT ?)`).bind(j.id, j.id, GUARDA));
	}
	await db.batch(passos);
	return { muda, eu: await ficha(db, j) };
}

/// Sem Fim: abre a partida. O relógio do servidor diz depois se a onda era possível.
async function abreSemFim(db, d, agora) {
	const j = await quem(db, d);
	const bilhete = crypto.randomUUID();
	await db.prepare("INSERT INTO semfim (jogador, bilhete, abriu) VALUES (?, ?, ?) ON CONFLICT (jogador) DO UPDATE SET bilhete = excluded.bilhete, abriu = excluded.abriu")
		.bind(j.id, bilhete, agora).run();
	return { bilhete };
}

async function lugarSemFim(db, s) {
	if (!s || !s.onda) return 0;
	const r = await db.prepare("SELECT COUNT(*) AS n FROM (SELECT 1 FROM semfim WHERE onda > 0 AND (onda > ? OR (onda = ? AND (mortes > ? OR (mortes = ? AND jogador < ?)))) LIMIT 999)")
		.bind(s.onda, s.onda, s.mortes, s.mortes, s.jogador).first();
	return r.n + 1;
}

async function fechaSemFim(db, d, agora) {
	const j = await quem(db, d);
	const onda = inteiro(d.onda, 0, 500);
	const mortes = inteiro(d.mortes, 0, 100000);
	const s = await db.prepare("SELECT * FROM semfim WHERE jogador = ?").bind(j.id).first();
	if (!s || !s.bilhete || s.bilhete !== d.bilhete || agora - s.abriu > SEMFIM_VALE) throw new Recusa(409, "partida já fechada");
	if (onda > 0 && agora - s.abriu < menorSemFim(onda)) throw new Recusa(400, "rápido demais");
	const gasto = await db.prepare("UPDATE semfim SET bilhete = NULL WHERE jogador = ? AND bilhete = ?").bind(j.id, s.bilhete).run();
	if (!gasto.meta.changes) throw new Recusa(409, "partida já fechada");
	const novo = onda > s.onda || (onda === s.onda && mortes > s.mortes);
	if (novo) {
		s.onda = onda;
		s.mortes = mortes;
		await db.prepare("UPDATE semfim SET onda = ?, mortes = ? WHERE jogador = ?").bind(onda, mortes, j.id).run();
	}
	return { novo, onda: s.onda, lugar: await lugarSemFim(db, s) };
}

async function painelSemFim(db, d) {
	const j = await quem(db, d);
	const [s, r] = await Promise.all([
		db.prepare("SELECT * FROM semfim WHERE jogador = ?").bind(j.id).first(),
		db.prepare("SELECT q.nome, q.rosto, s.onda, s.jogador = ? AS eu FROM semfim s JOIN jogadores q ON q.id = s.jogador WHERE s.onda > 0 ORDER BY s.onda DESC, s.mortes DESC, s.jogador LIMIT 8").bind(j.id).all(),
	]);
	return { eu: { nome: j.nome, rosto: j.rosto, onda: s?.onda ?? 0, lugar: await lugarSemFim(db, s) }, melhores: r.results };
}

// O dia vira à meia-noite de Brasília: conta igual à do jogo (D.dia_de)
const diaDe = (agora) => Math.floor((agora - 3 * 3600) / 86400);

/// Desafio do Dia: abre a partida. Celular com a data errada jogaria outra regra, então não entra.
async function abreDesafio(db, d, agora) {
	const j = await quem(db, d);
	const dia = diaDe(agora);
	if (inteiro(d.dia, 0, 1e6) !== dia) throw new Recusa(409, "o dia já virou");
	const bilhete = crypto.randomUUID();
	await db.prepare(`INSERT INTO desafio (jogador, dia, bilhete, abriu) VALUES (?1, ?2, ?3, ?4) ON CONFLICT (jogador) DO UPDATE SET
		onda = CASE WHEN dia = ?2 THEN onda ELSE 0 END, mortes = CASE WHEN dia = ?2 THEN mortes ELSE 0 END, dia = ?2, bilhete = ?3, abriu = ?4`)
		.bind(j.id, dia, bilhete, agora).run();
	return { bilhete };
}

async function lugarDesafio(db, s) {
	if (!s || !s.onda) return 0;
	const r = await db.prepare("SELECT COUNT(*) AS n FROM (SELECT 1 FROM desafio WHERE dia = ? AND onda > 0 AND (onda > ? OR (onda = ? AND (mortes > ? OR (mortes = ? AND jogador < ?)))) LIMIT 999)")
		.bind(s.dia, s.onda, s.onda, s.mortes, s.mortes, s.jogador).first();
	return r.n + 1;
}

/// Quem abriu antes da meia-noite e acabou depois conta no dia em que abriu.
async function fechaDesafio(db, d, agora) {
	const j = await quem(db, d);
	const onda = inteiro(d.onda, 0, 500);
	const mortes = inteiro(d.mortes, 0, 100000);
	const s = await db.prepare("SELECT * FROM desafio WHERE jogador = ?").bind(j.id).first();
	if (!s || !s.bilhete || s.bilhete !== d.bilhete || agora - s.abriu > SEMFIM_VALE) throw new Recusa(409, "partida já fechada");
	if (onda > 0 && agora - s.abriu < menorSemFim(onda)) throw new Recusa(400, "rápido demais");
	const gasto = await db.prepare("UPDATE desafio SET bilhete = NULL WHERE jogador = ? AND bilhete = ?").bind(j.id, s.bilhete).run();
	if (!gasto.meta.changes) throw new Recusa(409, "partida já fechada");
	const novo = onda > s.onda || (onda === s.onda && mortes > s.mortes);
	if (novo) {
		s.onda = onda;
		s.mortes = mortes;
		await db.prepare("UPDATE desafio SET onda = ?, mortes = ? WHERE jogador = ?").bind(onda, mortes, j.id).run();
	}
	return { novo, onda: s.onda, lugar: await lugarDesafio(db, s) };
}

async function painelDesafio(db, d, agora) {
	const j = await quem(db, d);
	const dia = diaDe(agora);
	const [s, r] = await Promise.all([
		db.prepare("SELECT * FROM desafio WHERE jogador = ? AND dia = ?").bind(j.id, dia).first(),
		db.prepare("SELECT q.nome, q.rosto, s.onda, s.jogador = ? AS eu FROM desafio s JOIN jogadores q ON q.id = s.jogador WHERE s.dia = ? AND s.onda > 0 ORDER BY s.onda DESC, s.mortes DESC, s.jogador LIMIT 8").bind(j.id, dia).all(),
	]);
	return { eu: { nome: j.nome, rosto: j.rosto, onda: s?.onda ?? 0, lugar: await lugarDesafio(db, s) }, melhores: r.results };
}

// ---------- conta com login e senha ----------

const ERROS_DA_SENHA = 8;
const TRAVA = 600;             // segundos parado depois de errar demais
const CONTAS_POR_HORA = 300;
const APARELHOS = 8;
const MAIS_PROGRESSO = 12000;
const novaChave = () => crypto.randomUUID() + crypto.randomUUID();

function loginDe(d) {
	const login = typeof d.login === "string" ? d.login.trim().toLowerCase() : "";
	if (!/^[a-z0-9._-]{3,20}$/.test(login)) throw new Recusa(400, "login inválido");
	return login;
}

// A "prova" é a senha já embaralhada pelo aparelho (PBKDF2, 32 bytes)
function provaDe(v) {
	if (typeof v !== "string" || !/^[0-9a-f]{64}$/.test(v)) throw new Recusa(400, "senha inválida");
	return v;
}

function progressoDe(d) {
	const p = d.progresso;
	const texto = p && typeof p === "object" && !Array.isArray(p) ? JSON.stringify(p) : "";
	if (!texto || texto.length > MAIS_PROGRESSO) throw new Recusa(400, "progresso inválido");
	return texto;
}

const contaDe = (db, id) => db.prepare("SELECT * FROM contas WHERE jogador = ?").bind(id).first();
const guardaSenha = async (prova) => { const sal = crypto.randomUUID(); return [sal, await resumo(sal + prova)]; };

/// Conta a tentativa antes de conferir: muitos pedidos ao mesmo tempo não passam da conta.
async function confereSenha(db, c, prova, agora) {
	const vez = await db.prepare("UPDATE contas SET erros = CASE WHEN trava > 0 THEN 1 ELSE erros + 1 END, trava = CASE WHEN (CASE WHEN trava > 0 THEN 1 ELSE erros + 1 END) >= ?1 THEN ?2 ELSE 0 END WHERE login = ?3 AND trava <= ?4")
		.bind(ERROS_DA_SENHA, agora + TRAVA, c.login, agora).run();
	if (!vez.meta.changes) throw new Recusa(429, "muitas tentativas");
	if (c.senha !== await resumo(c.sal + prova)) throw new Recusa(403, "login ou senha errados");
	await db.prepare("UPDATE contas SET erros = 0, trava = 0, visto = ? WHERE login = ?").bind(agora, c.login).run();
}

/// Cria a conta em cima do jogador deste aparelho; se ele nunca entrou no online, nasce um agora.
async function criaConta(db, d, agora) {
	const login = loginDe(d), prova = provaDe(d.prova), progresso = progressoDe(d);
	const n = await db.prepare("SELECT COUNT(*) AS n FROM contas WHERE criada > ?").bind(agora - 3600).first();
	if (n.n >= CONTAS_POR_HORA) throw new Recusa(429, "muitas contas agora");
	if (await db.prepare("SELECT 1 AS tem FROM contas WHERE login = ?").bind(login).first()) throw new Recusa(409, "login já existe");
	let id = d.id, chave = d.chave;
	if (id) {
		await quem(db, d);
		if (await contaDe(db, id)) throw new Recusa(409, "este jogador já tem conta");
	} else ({ id, chave } = await entra(db, agora));
	const [sal, senha] = await guardaSenha(prova);
	const r = await db.prepare("INSERT OR IGNORE INTO contas (login, jogador, sal, senha, progresso, criada, visto) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?6)").bind(login, id, sal, senha, progresso, agora).run();
	if (!r.meta.changes) {
		if (!d.id) await db.prepare("DELETE FROM jogadores WHERE id = ?").bind(id).run();
		throw new Recusa(409, "login já existe");
	}
	return { id, chave, login, versao: 1 };
}

async function entraConta(db, d, agora) {
	const login = loginDe(d), prova = provaDe(d.prova);
	const c = await db.prepare("SELECT * FROM contas WHERE login = ?").bind(login).first();
	if (!c) throw new Recusa(403, "login ou senha errados");
	await confereSenha(db, c, prova, agora);
	const chave = novaChave();
	await db.batch([
		db.prepare("INSERT INTO sessoes (chave, jogador, criada) VALUES (?, ?, ?)").bind(await resumo(chave), c.jogador, agora),
		db.prepare("DELETE FROM sessoes WHERE jogador = ? AND chave NOT IN (SELECT chave FROM sessoes WHERE jogador = ? ORDER BY criada DESC, rowid DESC LIMIT ?)").bind(c.jogador, c.jogador, APARELHOS),
	]);
	return { id: c.jogador, chave, login, versao: c.versao, dono: c.dono === 1, progresso: JSON.parse(c.progresso) };
}

/// Guarda o progresso. Se outro aparelho guardou antes, devolve o de lá e quem decide é o jogo.
async function guardaConta(db, d, agora) {
	const j = await quem(db, d), progresso = progressoDe(d), versao = inteiro(d.versao, 0, 1e9);
	const r = await db.prepare("UPDATE contas SET progresso = ?, versao = versao + 1, visto = ? WHERE jogador = ? AND versao = ?").bind(progresso, agora, j.id, versao).run();
	if (r.meta.changes) return { versao: versao + 1 };
	const c = await contaDe(db, j.id);
	if (!c) throw new Recusa(404, "sem conta");
	return { versao: c.versao, progresso: JSON.parse(c.progresso) };
}

async function puxaConta(db, d, agora) {
	const j = await quem(db, d), c = await contaDe(db, j.id);
	if (!c) throw new Recusa(404, "sem conta");
	if (agora - c.visto > 900) await db.prepare("UPDATE contas SET visto = ? WHERE jogador = ?").bind(agora, j.id).run();
	const r = { versao: c.versao, dono: c.dono === 1 };
	if (c.versao !== d.versao) r.progresso = JSON.parse(c.progresso);
	return r;
}

/// Quantos jogadores o jogo tem. Só a conta do dono vê.
async function numeros(db, d, agora) {
	const j = await quem(db, d), c = await contaDe(db, j.id);
	if (!c || c.dono !== 1) throw new Recusa(403, "só o dono");
	const hoje = diaDe(agora) * 86400 + 3 * 3600;
	return await db.prepare("SELECT (SELECT COUNT(*) FROM contas) AS contas, (SELECT COUNT(*) FROM contas WHERE criada >= ?1) AS novas, (SELECT COUNT(*) FROM contas WHERE visto >= ?1) AS hoje, (SELECT COUNT(*) FROM contas WHERE visto >= ?2) AS semana, (SELECT COUNT(*) FROM jogadores) AS online")
		.bind(hoje, agora - 7 * 86400).first();
}

/// Senha nova: os outros aparelhos saem da conta.
async function trocaSenha(db, d, agora) {
	const j = await quem(db, d), nova = provaDe(d.nova), prova = provaDe(d.prova), c = await contaDe(db, j.id);
	if (!c) throw new Recusa(404, "sem conta");
	await confereSenha(db, c, prova, agora);
	const chave = novaChave(), [sal, senha] = await guardaSenha(nova);
	await db.batch([
		db.prepare("UPDATE contas SET sal = ?, senha = ? WHERE login = ?").bind(sal, senha, c.login),
		db.prepare("DELETE FROM sessoes WHERE jogador = ?").bind(j.id),
		db.prepare("UPDATE jogadores SET chave = ? WHERE id = ?").bind(await resumo(chave), j.id),
	]);
	return { chave };
}

/// Sai só neste aparelho: a chave dele deixa de valer.
async function saiConta(db, d) {
	const j = await quem(db, d), chave = await resumo(d.chave);
	if (!await contaDe(db, j.id)) throw new Recusa(404, "sem conta");
	await db.batch([
		db.prepare("DELETE FROM sessoes WHERE chave = ?").bind(chave),
		db.prepare("UPDATE jogadores SET chave = ? WHERE id = ? AND chave = ?").bind(await resumo(novaChave()), j.id, chave),
	]);
	return { saiu: true };
}

/// Apaga tudo o que o servidor guarda deste jogador. Quem tem conta precisa da senha.
async function apaga(db, d, agora) {
	const j = await quem(db, d), c = await contaDe(db, j.id);
	if (c) await confereSenha(db, c, provaDe(d.prova), agora);
	await db.batch(["contas WHERE jogador", "sessoes WHERE jogador", "partidas WHERE jogador", "bilhetes WHERE jogador", "semfim WHERE jogador", "desafio WHERE jogador", "jogadores WHERE id"].map((x) => db.prepare(`DELETE FROM ${x} = ?`).bind(j.id)));
	return { apagado: true };
}

export default {
	async fetch(pedido, env) {
		if (pedido.method === "OPTIONS") return new Response(null, { status: 204, headers: CABECA });
		const agora = Math.floor((env.AGORA ? env.AGORA() : Date.now()) / 1000);
		try {
			const onde = new URL(pedido.url).pathname;
			if (pedido.method !== "POST") throw new Recusa(onde === "/" ? 200 : 404, "Dark Fort Duel");
			const d = await corpo(pedido);
			switch (onde) {
				case "/entra": return responde(await entra(env.DB, agora));
				case "/nome": return responde(await trocaNome(env.DB, d));
				case "/painel": return responde(await painel(env.DB, d));
				case "/rival": return responde(await rival(env.DB, d, agora));
				case "/resultado": return responde(await resultado(env.DB, d, agora));
				case "/semfim/abre": return responde(await abreSemFim(env.DB, d, agora));
				case "/semfim/fecha": return responde(await fechaSemFim(env.DB, d, agora));
				case "/semfim/painel": return responde(await painelSemFim(env.DB, d));
				case "/desafio/abre": return responde(await abreDesafio(env.DB, d, agora));
				case "/desafio/fecha": return responde(await fechaDesafio(env.DB, d, agora));
				case "/desafio/painel": return responde(await painelDesafio(env.DB, d, agora));
				case "/apaga": return responde(await apaga(env.DB, d, agora));
				case "/conta/cria": return responde(await criaConta(env.DB, d, agora));
				case "/conta/entra": return responde(await entraConta(env.DB, d, agora));
				case "/conta/guarda": return responde(await guardaConta(env.DB, d, agora));
				case "/conta/puxa": return responde(await puxaConta(env.DB, d, agora));
				case "/conta/numeros": return responde(await numeros(env.DB, d, agora));
				case "/conta/senha": return responde(await trocaSenha(env.DB, d, agora));
				case "/conta/sai": return responde(await saiConta(env.DB, d));
			}
			throw new Recusa(404, "não existe");
		} catch (e) {
			if (e instanceof Recusa) return responde({ erro: e.message }, e.codigo);
			console.error(e);
			return responde({ erro: "falha no servidor" }, 500);
		}
	},
};
