// Confere o servidor de verdade e apaga o que criou. Rodar: node servidor/no_ar.js https://endereco
const base = process.argv[2];
let certos = 0, erros = 0;
const tempos = [];
const confere = (n, ok, extra) => { if (ok) certos++; else { erros++; console.log("ERRO: " + n, extra ?? ""); } };
const pede = async (onde, d) => {
	const t = performance.now();
	const r = await fetch(base + onde, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(d ?? {}) });
	const s = { codigo: r.status, ...(await r.json()) };
	tempos.push(performance.now() - t);
	return s;
};
const ordens = JSON.stringify([[10, 0, 4, 0], [300, 0, 2, 1], [900, 0, 5, 2], [1000, 3, 500, 300], [1200, 6, 0]]);
const gente = [];
const VERSAO = 999999;   // gravações de teste nunca aparecem para quem joga
try {
	for (let i = 0; i < 2; i++) { const r = await pede("/entra"); confere("entra", r.codigo === 200 && r.chave, r); gente.push({ id: r.id, chave: r.chave }); }
	const [a, b] = gente;
	confere("chave errada", (await pede("/painel", { ...a, chave: "x" })).codigo === 401);
	const joga = async (j, vencedor) => {
		const r = await pede("/rival", { ...j, versao: VERSAO });
		const manda = () => pede("/resultado", { ...j, bilhete: r.bilhete, versao: VERSAO, vencedor, fim: 8000, ordens, forja: { heroi: 1 } });
		if (vencedor === 0) confere("rápido demais", (await manda()).codigo === 400);
		await new Promise((ok) => setTimeout(ok, 27000));
		const f = await Promise.all([manda(), manda()]);
		confere("um resultado só", f.filter((x) => x.codigo === 200).length === 1, f);
		return [r, f.find((x) => x.codigo === 200)];
	};
	const [r1] = await joga(a, 0);
	confere("primeiro: computador", r1.rival === null, r1);
	const [r2, f2] = await joga(b, 0);
	confere("segundo: gravação do primeiro", r2.rival?.ordens === ordens, r2);
	confere("pontos", f2?.muda === 16 && f2.eu.pontos === 1016, f2);
	const sf = await pede("/semfim/abre", a);
	confere("Sem Fim rápido demais", (await pede("/semfim/fecha", { ...a, bilhete: sf.bilhete, onda: 90, mortes: 5 })).codigo === 400);
	const sg = await pede("/semfim/fecha", { ...a, bilhete: sf.bilhete, onda: 1, mortes: 5 });
	confere("Sem Fim guarda", sg.novo === true && sg.lugar >= 1, sg);
	confere("ranking Sem Fim", (await pede("/semfim/painel", a)).eu.onda === 1);
	const hoje = Math.floor((Date.now() / 1000 - 3 * 3600) / 86400);
	confere("desafio com data errada", (await pede("/desafio/abre", { ...b, dia: hoje + 2 })).codigo === 409);
	const da = await pede("/desafio/abre", { ...b, dia: hoje });
	const df = await pede("/desafio/fecha", { ...b, bilhete: da.bilhete, onda: 1, mortes: 4 });
	confere("desafio guarda", df.novo === true && df.lugar >= 1, df);
	confere("ranking do dia", (await pede("/desafio/painel", b)).eu.onda === 1);
	const login = "teste." + Math.random().toString(36).slice(2, 10), prova = "ab".repeat(32);
	const ct = await pede("/conta/cria", { ...a, login, prova, progresso: { liberado: 3 } });
	confere("cria conta", ct.codigo === 200 && ct.id === a.id, ct);
	if (ct.codigo === 200) a.prova = prova;
	const ce = await pede("/conta/entra", { login, prova });
	confere("entra na conta", ce.id === a.id && ce.progresso?.liberado === 3, ce);
	confere("senha errada", (await pede("/conta/entra", { login, prova: "cd".repeat(32) })).codigo === 403);
	confere("guarda na conta", (await pede("/conta/guarda", { id: ce.id, chave: ce.chave, versao: 1, progresso: { liberado: 4 } })).versao === 2);
	const p = await pede("/painel", b);
	confere("ranking", p.melhores.some((x) => x.eu === 1) && p.eu.lugar >= 1, p);
} finally {
	for (const j of gente) confere("apaga", (await pede("/apaga", j)).apagado === true);
}
tempos.sort((x, y) => x - y);
console.log(`NO AR: ${certos} certos, ${erros} erros | resposta típica ${Math.round(tempos[tempos.length >> 1])} ms, pior ${Math.round(tempos.at(-1))} ms`);
process.exit(erros ? 1 : 0);
