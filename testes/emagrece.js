// Versão de celular das esculturas: tira triângulo primeiro onde ninguém nota (superfície lisa e de uma cor só).
// Lê testes/barro/NOME.bin e grava testes/barro/leve/NOME.bin no mesmo formato; faz_bonecos.gd transforma em malha.
// Rodar: node testes/emagrece.js NOME=triangulos NOME=triangulos ...
const f = require('fs'), B = __dirname + '/barro/';
f.mkdirSync(B + 'leve', { recursive: true });
const NF = 13, NE = 4;

function emagrece(nome, alvo) {
  const b = f.readFileSync(B + nome + '.bin'), ab = b.buffer.slice(b.byteOffset, b.byteOffset + b.length);
  const [nv, ni] = new Uint32Array(ab, 0, 2);
  const F = new Float32Array(ab.slice(8, 8 + nv * 52)), E = new Float32Array(ab.slice(8 + nv * 52, 8 + nv * 68)), I = new Uint32Array(ab.slice(8 + nv * 68, 8 + nv * 68 + ni * 4));
  const nt = ni / 3, vivo = new Uint8Array(nt).fill(1), viz = Array.from({ length: nv }, () => []);
  const Q = new Float64Array(nv * 10), versao = new Uint32Array(nv), morto = new Uint8Array(nv);
  let caixa = 0;
  for (let k = 0; k < 3; k++) { let a = 1e9, z = -1e9; for (let i = 0; i < nv; i++) { const x = F[i * NF + k]; if (x < a) a = x; if (x > z) z = x; } caixa = Math.max(caixa, z - a); }
  const plano = (a, c, d) => {
    const ax = F[a * NF], ay = F[a * NF + 1], az = F[a * NF + 2], ux = F[c * NF] - ax, uy = F[c * NF + 1] - ay, uz = F[c * NF + 2] - az, vx = F[d * NF] - ax, vy = F[d * NF + 1] - ay, vz = F[d * NF + 2] - az;
    return [uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx];
  };
  for (let t = 0; t < nt; t++) {
    const v = [I[t * 3], I[t * 3 + 1], I[t * 3 + 2]]; let [x, y, z] = plano(...v); const l = Math.hypot(x, y, z);
    for (const i of v) viz[i].push(t);
    if (l < 1e-14) continue;
    x /= l; y /= l; z /= l; const d = -(x * F[v[0] * NF] + y * F[v[0] * NF + 1] + z * F[v[0] * NF + 2]), w = l / 2 / (caixa * caixa);
    const q = [x * x, x * y, x * z, x * d, y * y, y * z, y * d, z * z, z * d, d * d];
    for (const i of v) for (let k = 0; k < 10; k++) Q[i * 10 + k] += q[k] * w;
  }
  const erro = (a, c, x, y, z) => { const q = k => Q[a * 10 + k] + Q[c * 10 + k]; return q(0) * x * x + 2 * q(1) * x * y + 2 * q(2) * x * z + 2 * q(3) * x + q(4) * y * y + 2 * q(5) * y * z + 2 * q(6) * y + q(7) * z * z + 2 * q(8) * z + q(9); };
  // Fila por custo
  const hc = [], ha = [], hb = [], hv = [], hm = [];
  const troca = (i, j) => { for (const h of [hc, ha, hb, hv, hm]) { const x = h[i]; h[i] = h[j]; h[j] = x; } };
  const poe = (c, a, d, v, m) => { let i = hc.length; hc.push(c); ha.push(a); hb.push(d); hv.push(v); hm.push(m); while (i) { const p = (i - 1) >> 1; if (hc[p] <= hc[i]) break; troca(i, p); i = p; } };
  const tira = () => { const r = [hc[0], ha[0], hb[0], hv[0], hm[0]], n = hc.length - 1; troca(0, n); for (const h of [hc, ha, hb, hv, hm]) h.pop(); let i = 0; for (;;) { let m = i, l = 2 * i + 1; if (l < n && hc[l] < hc[m]) m = l; if (l + 1 < n && hc[l + 1] < hc[m]) m = l + 1; if (m == i) break; troca(i, m); i = m; } return r; };
  const aresta = (a, c) => {
    if (a > c) { const x = a; a = c; c = x; }
    const A = a * NF, C = c * NF, mx = (F[A] + F[C]) / 2, my = (F[A + 1] + F[C + 1]) / 2, mz = (F[A + 2] + F[C + 2]) / 2;
    const e = [erro(a, c, F[A], F[A + 1], F[A + 2]), erro(a, c, F[C], F[C + 1], F[C + 2]), erro(a, c, mx, my, mz)];
    let m = e[2] <= e[0] && e[2] <= e[1] ? 2 : e[0] <= e[1] ? 0 : 1;
    let cor = 0; for (let k = 6; k < 9; k++) cor += (F[A + k] - F[C + k]) ** 2; cor += (F[A + 10] - F[C + 10]) ** 2 * 1.5 + (F[A + 9] - F[C + 9]) ** 2 * 0.3;
    // Fronteira de cor não se mistura: fica com um dos lados
    if (m == 2 && cor > 0.01) m = e[0] <= e[1] ? 0 : 1;
    const l2 = ((F[A] - F[C]) ** 2 + (F[A + 1] - F[C + 1]) ** 2 + (F[A + 2] - F[C + 2]) ** 2) / (caixa * caixa);
    poe(Math.max(e[m], 0) / (caixa * caixa) + cor * l2 * l2 * 0.35 + l2 * l2 * 2e-4, a, c, versao[a] + versao[c], m);
  };
  for (let t = 0; t < nt; t++) for (let k = 0; k < 3; k++) { const a = I[t * 3 + k], c = I[t * 3 + (k + 1) % 3]; if (a < c) aresta(a, c); }
  let tem = nt;
  while (tem > alvo && hc.length) {
    const [, a, c, v, m] = tira();
    if (morto[a] || morto[c] || v != versao[a] + versao[c]) continue;
    const A = a * NF, C = c * NF, p = m == 0 ? [F[A], F[A + 1], F[A + 2]] : m == 1 ? [F[C], F[C + 1], F[C + 2]] : [(F[A] + F[C]) / 2, (F[A + 1] + F[C + 1]) / 2, (F[A + 2] + F[C + 2]) / 2];
    // Nada de virar um triângulo do avesso
    let ruim = false, junto = 0;
    for (const [i, o] of [[a, c], [c, a]]) for (const t of viz[i]) {
      if (!vivo[t]) continue;
      const s = [I[t * 3], I[t * 3 + 1], I[t * 3 + 2]];
      if (s.includes(o)) { junto++; continue; }
      const n0 = plano(...s), g = [F[i * NF], F[i * NF + 1], F[i * NF + 2]];
      F[i * NF] = p[0]; F[i * NF + 1] = p[1]; F[i * NF + 2] = p[2];
      const n1 = plano(...s);
      F[i * NF] = g[0]; F[i * NF + 1] = g[1]; F[i * NF + 2] = g[2];
      if (n0[0] * n1[0] + n0[1] * n1[1] + n0[2] * n1[2] <= 0.15 * Math.hypot(...n0) * Math.hypot(...n1)) { ruim = true; break; }
    }
    if (ruim || !junto) continue;
    if (m == 1) { for (let k = 0; k < NF; k++) F[A + k] = F[C + k]; for (let k = 0; k < NE; k++) E[a * NE + k] = E[c * NE + k]; }
    if (m == 2) { for (let k = 0; k < NF; k++) F[A + k] = (F[A + k] + F[C + k]) / 2; for (let k = 0; k < NE; k++) E[a * NE + k] = (E[a * NE + k] + E[c * NE + k]) / 2; const l = Math.hypot(F[A + 3], F[A + 4], F[A + 5]) || 1; for (let k = 3; k < 6; k++) F[A + k] /= l; }
    for (let k = 0; k < 10; k++) Q[a * 10 + k] += Q[c * 10 + k];
    morto[c] = 1; versao[a] += versao[c] + 1;
    for (const t of viz[c]) {
      if (!vivo[t]) continue;
      if (I[t * 3] == a || I[t * 3 + 1] == a || I[t * 3 + 2] == a) { vivo[t] = 0; tem--; continue; }
      for (let k = 0; k < 3; k++) if (I[t * 3 + k] == c) I[t * 3 + k] = a;
      viz[a].push(t);
    }
    viz[c] = []; viz[a] = viz[a].filter(t => vivo[t]);
    const ja = new Set();
    for (const t of viz[a]) for (let k = 0; k < 3; k++) { const o = I[t * 3 + k]; if (o != a) ja.add(o); }
    for (const o of ja) aresta(a, o);
  }
  const novo = new Map(), i2 = [];
  for (let t = 0; t < nt; t++) if (vivo[t]) for (let k = 0; k < 3; k++) { const i = I[t * 3 + k]; if (!novo.has(i)) novo.set(i, novo.size); i2.push(novo.get(i)); }
  const F2 = new Float32Array(novo.size * NF), E2 = new Float32Array(novo.size * NE);
  for (const [i, j] of novo) { F2.set(F.subarray(i * NF, i * NF + NF), j * NF); E2.set(E.subarray(i * NE, i * NE + NE), j * NE); }
  f.writeFileSync(B + 'leve/' + nome + '.bin', Buffer.concat([Buffer.from(new Uint32Array([novo.size, i2.length]).buffer), Buffer.from(F2.buffer), Buffer.from(E2.buffer), Buffer.from(new Uint32Array(i2).buffer)]));
  console.log(nome.padEnd(20), String(nt).padStart(7), '->', i2.length / 3);
}
for (const a of process.argv.slice(2)) { const [n, q] = a.split('='); emagrece(n, +q); }
