// Confere o servidor inteiro sem internet. Rodar: node servidor/teste.js
import servidor from "./servidor.js";
import { banco } from "./local.js";

let agora = 1e12, certos = 0, erros = 0;
const env = { DB: banco(), AGORA: () => agora };
const confere = (nome, ok) => { if (ok) certos++; else { erros++; console.log("ERRO: " + nome); } };
const pede = async (onde, d, cru) => {
	const r = await servidor.fetch(new Request("http://x" + onde, { method: "POST", body: cru ?? JSON.stringify(d ?? {}) }), env);
	return { codigo: r.status, ...(await r.json()) };
};
const ordens = JSON.stringify([[10, 0, 4, 0], [300, 0, 2, 1], [900, 0, 5, 2], [1000, 3, 500, 300], [1200, 6, 0]]);
const fecha = (j, bilhete, mais = {}) => pede("/resultado", { ...j, bilhete, versao: 1, vencedor: 0, fim: 8000, ordens, forja: { heroi: 2 }, ...mais });
const novo = async () => { const r = await pede("/entra"); return { id: r.id, chave: r.chave }; };

const a = await novo(), b = await novo(), c = await novo();
const p = await pede("/painel", a);
confere("entra com 1000 pontos e fora do ranking", p.eu.pontos === 1000 && p.eu.lugar === 0 && p.melhores.length === 0 && /^\S+ .+ \d+$/.test(p.eu.nome));
confere("a chave não fica guardada", !JSON.stringify(env.DB.sql.prepare("SELECT * FROM jogadores").all()).includes(a.chave));
confere("chave errada", (await pede("/painel", { id: a.id, chave: "x" })).codigo === 401);
confere("chave de outro", (await pede("/painel", { id: a.id, chave: b.chave })).codigo === 401);
const n1 = await pede("/nome", a), n2 = await pede("/nome", a), n3 = await pede("/nome", a);
confere("troca o nome", new Set([n1.eu.nome, n2.eu.nome, n3.eu.nome]).size > 1);

let r = await pede("/rival", { ...a, versao: 1 });
confere("sem ninguém: vai o computador", r.rival === null && r.bilhete && r.mapa >= 0 && r.mapa < 4);
confere("rápido demais", (await fecha(a, r.bilhete)).codigo === 400);
agora += 200e3;
confere("bilhete errado", (await fecha(a, "nada")).codigo === 409);
confere("bilhete de outro", (await fecha(b, r.bilhete)).codigo === 409);
let f = await fecha(a, r.bilhete);
confere("computador não vale ponto", f.codigo === 200 && f.muda === 0 && f.eu.pontos === 1000 && f.eu.lugar === 0);
confere("bilhete só vale uma vez", (await fecha(a, r.bilhete)).codigo === 409);

r = await pede("/rival", { ...a, versao: 1 });
confere("nunca contra si mesmo", r.rival === null);
r = await pede("/rival", { ...b, versao: 2 });
confere("versão nova não vê gravação antiga", r.rival === null);
r = await pede("/rival", { ...b, versao: 1 });
confere("recebe a gravação do outro", r.rival?.ordens === ordens && r.rival.fim === 8000 && r.rival.forja.heroi === 2 && r.rival.pontos === 1000);
confere("não entrega id nem chave do rival", !JSON.stringify(r).includes(a.id));
agora += 200e3;
const dois = await Promise.all([fecha(b, r.bilhete), fecha(b, r.bilhete)]);
confere("dois envios juntos contam um", dois.filter((x) => x.codigo === 200).length === 1);
f = dois.find((x) => x.codigo === 200);
confere("vitória soma 16", f.muda === 16 && f.eu.pontos === 1016 && f.eu.lugar === 1 && f.eu.vitorias === 1);
r = await pede("/rival", { ...c, versao: 1 });
f = await fecha(c, r.bilhete, { vencedor: 1, fim: 100 });
confere("derrota tira, e desistir já no começo não grava", f.muda < 0 && env.DB.sql.prepare("SELECT COUNT(*) n FROM partidas WHERE jogador = ?").get(c.id).n === 0);
const pc = await pede("/painel", c);
confere("ranking em ordem e marca quem sou", pc.melhores.length === 2 && pc.melhores[0].pontos === 1016 && pc.melhores[1].eu === 1 && pc.eu.lugar === 2);

env.DB.sql.exec("UPDATE jogadores SET pontos = 1000, jogos = 1");
for (const j of [a, b, c]) {
	const q = await pede("/painel", j);
	confere("empate: o lugar bate com a lista", q.melhores[q.eu.lugar - 1]?.eu === 1);
}

for (let i = 0; i < 8; i++) {
	r = await pede("/rival", { ...b, versao: 1 });
	agora += 200e3;
	await fecha(b, r.bilhete);
}
confere("guarda só as 5 últimas", env.DB.sql.prepare("SELECT COUNT(*) n FROM partidas WHERE jogador = ?").get(b.id).n === 5);

r = await pede("/rival", { ...a, versao: 1 });
agora += 200e3;
for (const [nome, mais] of [["ordens não são lista", { ordens: "{}" }], ["ordens com texto", { ordens: '[[1,0,"x",1]]' }], ["fora de ordem", { ordens: "[[9,4],[1,4]]" }],
	["ordens enormes", { ordens: "[" + "[1,4],".repeat(4000) + "[1,4]]" }], ["vencedor 7", { vencedor: 7 }], ["forja 99", { forja: { heroi: 99 } }], ["fim texto", { fim: "1" }], ["versão nula", { versao: null }]])
	confere("recusa " + nome, (await fecha(a, r.bilhete, mais)).codigo === 400);
confere("recusa não gasta o bilhete", (await fecha(a, r.bilhete)).codigo === 200);
confere("corpo que não é JSON", (await pede("/painel", null, "oi")).codigo === 400);
confere("corpo enorme", (await pede("/painel", null, "x".repeat(40000))).codigo === 413);
confere("caminho que não existe", (await pede("/nada", a)).codigo === 404);
confere("texto maldoso não quebra o banco", (await pede("/painel", { id: "' OR 1=1 --", chave: "x" })).codigo === 401);
r = await pede("/rival", { ...a, versao: 1 });
agora += 4000e3;
confere("bilhete vence em 1 hora", (await fecha(a, r.bilhete)).codigo === 409);
// Guerra online
const g = await novo(), h = await novo();
r = await pede("/rival", { ...g, versao: 1001 });
confere("Guerra: mapa próprio e computador", r.mapa === 6 && r.rival === null);
agora += 200e3;
confere("Guerra: resultado de duelo não serve", (await fecha(g, r.bilhete)).codigo === 400);
confere("Guerra: herói que não existe", (await fecha(g, r.bilhete, { versao: 1001, forja: { quem: 3 } })).codigo === 400);
confere("Guerra: guarda", (await fecha(g, r.bilhete, { versao: 1001, forja: { quem: 2, forte: 4 } })).codigo === 200);
r = await pede("/rival", { ...h, versao: 1001 });
confere("Guerra: recebe a gravação com o herói", r.mapa === 6 && r.rival?.forja.quem === 2 && r.rival.forja.forte === 4);
confere("Guerra: duelo não vê gravação de guerra", (await pede("/rival", { ...h, versao: 1 })).rival?.forja.quem === undefined);
r = await pede("/rival", { ...h, versao: 1 });
agora += 200e3;
confere("duelo com versão da Guerra não serve", (await fecha(h, r.bilhete, { versao: 1001 })).codigo === 400);
confere("duelo não guarda herói", (await fecha(h, r.bilhete, { forja: { quem: 2 } })).codigo === 200 && !env.DB.sql.prepare("SELECT forja FROM partidas WHERE jogador = ?").get(h.id).forja.includes("quem"));
for (let i = 0; i < 7; i++) {
	r = await pede("/rival", { ...h, versao: 1001 });
	agora += 200e3;
	await fecha(h, r.bilhete, { versao: 1001 });
}
const conta = (modo) => env.DB.sql.prepare(`SELECT COUNT(*) n FROM partidas WHERE jogador = ? AND versao ${modo} 1000`).get(h.id).n;
confere("cinco de cada modo", conta(">=") === 5 && conta("<") === 1);
await pede("/apaga", g);
await pede("/apaga", h);
// Sem Fim
let sf = await pede("/semfim/painel", a);
confere("Sem Fim começa vazio", sf.codigo === 200 && sf.eu.onda === 0 && sf.eu.lugar === 0 && sf.melhores.length === 0);
const corre = async (j, onda, mortes, seg) => { const q = await pede("/semfim/abre", j); agora += seg * 1000; return [q.bilhete, await pede("/semfim/fecha", { ...j, bilhete: q.bilhete, onda, mortes })]; };
confere("Sem Fim sem abrir", (await pede("/semfim/fecha", { ...a, bilhete: null, onda: 3, mortes: 9 })).codigo === 409);
confere("onda impossível no tempo", (await corre(a, 20, 300, 200))[1].codigo === 400);
let [bi, sr] = await corre(a, 12, 200, 140);
confere("no 2x a onda 12 vale", sr.codigo === 200 && sr.novo && sr.lugar === 1);
confere("o recibo só vale uma vez", (await pede("/semfim/fecha", { ...a, bilhete: bi, onda: 12, mortes: 200 })).codigo === 409);
sr = (await corre(a, 5, 50, 300))[1];
confere("pior não apaga o recorde", !sr.novo && sr.onda === 12);
await corre(b, 12, 250, 300);
await corre(c, 14, 100, 400);
sf = await pede("/semfim/painel", a);
confere("ordem por onda e depois mortos", sf.melhores.map((x) => x.onda).join() === "14,12,12" && sf.melhores[2].eu === 1 && sf.eu.lugar === 3);
confere("ranking não entrega id", !JSON.stringify(sf).includes(b.id));
for (const x of [{ onda: 501 }, { onda: "9" }, { mortes: -1 }]) confere("Sem Fim recusa " + JSON.stringify(x), (await pede("/semfim/fecha", { ...a, bilhete: "x", onda: 1, mortes: 1, ...x })).codigo === 400);
// Desafio do Dia
agora = 1.7e12 - (1.7e12 - 3 * 3600e3) % 86400e3 + 8 * 3600e3; // oito da manhã em Brasília
const hoje = () => Math.floor((agora / 1000 - 3 * 3600) / 86400);
const tenta = async (j, onda, mortes, seg) => { const q = await pede("/desafio/abre", { ...j, dia: hoje() }); agora += seg * 1000; return pede("/desafio/fecha", { ...j, bilhete: q.bilhete, onda, mortes }); };
confere("desafio com data errada", (await pede("/desafio/abre", { ...a, dia: hoje() + 1 })).codigo === 409 && (await pede("/desafio/abre", { ...a, dia: "x" })).codigo === 400);
confere("desafio impossível no tempo", (await tenta(a, 20, 300, 100)).codigo === 400);
let dr = await tenta(a, 9, 80, 200);
confere("desafio guarda", dr.novo && dr.lugar === 1 && dr.onda === 9);
confere("desafio: vale a melhor do dia", (await tenta(a, 4, 30, 200)).onda === 9);
await tenta(b, 11, 90, 300);
let dp = await pede("/desafio/painel", a);
confere("ranking do dia", dp.melhores.map((x) => x.onda).join() === "11,9" && dp.eu.lugar === 2 && !JSON.stringify(dp).includes(b.id));
// Atravessa a meia-noite com a partida aberta
agora += (86400 - (agora / 1000 - 3 * 3600) % 86400 - 60) * 1000;
dr = await tenta(b, 12, 95, 400);
confere("quem abriu antes da meia-noite fica no dia dele", dr.novo && dr.lugar === 1);
dp = await pede("/desafio/painel", b);
confere("no outro dia o ranking zera", dp.melhores.length === 0 && dp.eu.onda === 0 && dp.eu.lugar === 0);
dr = await tenta(b, 3, 20, 200);
confere("e a pessoa recomeça do zero", dr.novo && dr.onda === 3 && dr.lugar === 1);
const planoD = env.DB.sql.prepare("EXPLAIN QUERY PLAN SELECT 1 FROM desafio WHERE dia = 1 AND onda > 0 ORDER BY onda DESC, mortes DESC, jogador LIMIT 8").all().map((x) => x.detail).join();
confere("ranking do dia pelo índice: " + planoD, planoD.includes("do_dia") && !planoD.includes("SCAN"));
await pede("/apaga", b);
confere("apagar tira do desafio", (await pede("/desafio/painel", a)).melhores.length === 0);
confere("apagar tira do Sem Fim", (await pede("/semfim/painel", a)).melhores.length === 2);
confere("apagar leva tudo", (await pede("/painel", b)).codigo === 401 && env.DB.sql.prepare("SELECT COUNT(*) n FROM partidas WHERE jogador = ?").get(b.id).n === 0);
const opt = await servidor.fetch(new Request("http://x/painel", { method: "OPTIONS" }), env);
confere("navegador pode chamar", opt.status === 204 && opt.headers.get("access-control-allow-origin") === "*");
const plano = env.DB.sql.prepare("EXPLAIN QUERY PLAN SELECT id, jogador FROM partidas WHERE versao = 1 AND pontos >= 1000 ORDER BY pontos ASC LIMIT 15").all().map((x) => x.detail).join();
confere("procura pelo índice: " + plano, plano.includes("por_nivel") && !plano.includes("SCAN"));

console.log(`SERVIDOR: ${certos} certos, ${erros} erros`);
process.exit(erros ? 1 : 0);
