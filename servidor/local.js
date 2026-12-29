// O mesmo servidor, no PC: imita o banco da Cloudflare com o SQLite do Node. Só para testes.
import { createServer } from "node:http";
import { readFileSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import { pathToFileURL } from "node:url";
import servidor from "./servidor.js";

export function banco(arquivo = ":memory:") {
	const sql = new DatabaseSync(arquivo);
	sql.exec(readFileSync(new URL("./esquema.sql", import.meta.url), "utf8"));
	const prepara = (texto, valores = []) => ({
		bind: (...v) => prepara(texto, v),
		first: async () => sql.prepare(texto).get(...valores) ?? null,
		all: async () => ({ results: sql.prepare(texto).all(...valores) }),
		run: async () => ({ meta: { changes: Number(sql.prepare(texto).run(...valores).changes) } }),
	});
	return {
		sql,
		prepare: (texto) => prepara(texto),
		batch: async (lista) => {
			sql.exec("BEGIN");
			try { const r = []; for (const x of lista) r.push(await x.run()); sql.exec("COMMIT"); return r; }
			catch (e) { sql.exec("ROLLBACK"); throw e; }
		},
	};
}

export function abre(porta, env) {
	const s = createServer(async (q, r) => {
		const partes = [];
		for await (const p of q) partes.push(p);
		const resposta = await servidor.fetch(new Request("http://local" + q.url, { method: q.method, body: partes.length ? Buffer.concat(partes) : undefined }), env);
		r.writeHead(resposta.status, Object.fromEntries(resposta.headers));
		r.end(await resposta.text());
	});
	return new Promise((ok) => s.listen(porta, "127.0.0.1", () => ok(s)));
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
	const porta = Number(process.argv[2] ?? 8787);
	// Com "rapido", o relógio do servidor anda 60 vezes mais depressa (testes de tela)
	const inicio = Date.now();
	const env = { DB: banco() };
	if (process.argv[3] === "rapido") env.AGORA = () => inicio + (Date.now() - inicio) * 60;
	await abre(porta, env);
	console.log("servidor local na porta " + porta);
}
