// Esculpe os personagens por código: junta volumes macios, tira a casca em triângulos
// e pinta cada ponto (cor com ruído, sombra nas dobras, desgaste nas quinas).
// Rodar: node testes/esculpe.js [personagem]   -> grava em testes/barro/*.bin (faz_malhas.gd transforma em .res)
const fs = require('fs'), path = require('path');
const SAIDA = path.join(__dirname, 'barro');
fs.mkdirSync(SAIDA, { recursive: true });
fs.writeFileSync(path.join(SAIDA, '.gdignore'), '');
const { abs, min, max, sin, cos, sqrt, hypot, atan2, PI, exp, floor, pow } = Math;
const clamp = (x, a, b) => x < a ? a : x > b ? b : x, mix = (a, b, t) => a + (b - a) * t;

// ---------- giro e volumes ----------
function giro(ax = 0, ay = 0, az = 0) {
  const [a, b, c, d, e, f] = [cos(ax), sin(ax), cos(ay), sin(ay), cos(az), sin(az)];
  // Y * X * Z
  return [c * e + d * b * f, -c * f + d * b * e, d * a, a * f, a * e, -b, -d * e + c * b * f, d * f + c * b * e, c * a];
}
const local = (c, m) => (x, y, z) => { x -= c[0]; y -= c[1]; z -= c[2]; return m ? [m[0] * x + m[3] * y + m[6] * z, m[1] * x + m[4] * y + m[7] * z, m[2] * x + m[5] * y + m[8] * z] : [x, y, z]; };
const el = (c, r, g) => { const L = local(c, g && giro(...g)); return (x, y, z) => { const p = L(x, y, z), a = hypot(p[0] / r[0], p[1] / r[1], p[2] / r[2]), b = hypot(p[0] / r[0] ** 2, p[1] / r[1] ** 2, p[2] / r[2] ** 2); return b < 1e-6 ? -min(...r) : a * (a - 1) / b; }; };
const cap = (a, b, r1, r2 = r1) => { const d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], q = d[0] ** 2 + d[1] ** 2 + d[2] ** 2; return (x, y, z) => { x -= a[0]; y -= a[1]; z -= a[2]; const t = clamp((x * d[0] + y * d[1] + z * d[2]) / q, 0, 1); return hypot(x - d[0] * t, y - d[1] * t, z - d[2] * t) - mix(r1, r2, t); }; };
const cx = (c, h, r = .01, g) => { const L = local(c, g && giro(...g)); return (x, y, z) => { const p = L(x, y, z), a = abs(p[0]) - h[0] + r, b = abs(p[1]) - h[1] + r, d = abs(p[2]) - h[2] + r; return hypot(max(a, 0), max(b, 0), max(d, 0)) + min(max(a, b, d), 0) - r; }; };
const cil = (c, r, h, arr = .01, g) => { const L = local(c, g && giro(...g)); return (x, y, z) => { const p = L(x, y, z), a = hypot(p[0], p[2]) - r + arr, b = abs(p[1]) - h + arr; return hypot(max(a, 0), max(b, 0)) + min(max(a, b), 0) - arr; }; };
const anel = (c, rx, rz, r, g, alt = 1) => { const L = local(c, g && giro(...g)); return (x, y, z) => { const p = L(x, y, z), k = hypot(p[0] / rx, p[2] / rz); return hypot((k - 1) * min(rx, rz), p[1] / alt) - r; }; };
// Saia, manto, elmo: raio que muda com a altura, com dobras
const torno = (c, perfil, { n = 0, amp = 0, zf = 1, oco = 0, rasgo = 0, g } = {}) => {
  const L = local(c, g && giro(...g)), y0 = perfil[0][1], y1 = perfil[perfil.length - 1][1];
  return (x, y, z) => {
    const p = L(x, y, z), a = atan2(p[2], p[0]), yy = clamp(p[1], y0, y1); let i = 1;
    while (i < perfil.length - 1 && yy > perfil[i][1]) i++;
    const t = clamp((yy - perfil[i - 1][1]) / (perfil[i][1] - perfil[i - 1][1]), 0, 1), s = t * t * (3 - 2 * t), baixo = 1 - (yy - y0) / (y1 - y0);
    const R = mix(perfil[i - 1][0], perfil[i][0], mix(t, s, .5)) * (1 + amp * baixo * (sin(a * n) + .5 * sin(a * n * 2.3 + 1)));
    let d = (hypot(p[0], p[2] / zf) - R) * .8;
    if (oco) d = abs(d + oco) - oco;
    const chao = y0 + (rasgo ? rasgo * (.5 + .5 * sin(a * 9 + 2 * sin(a * 4))) : 0);
    return max(d, chao - p[1], p[1] - y1);
  };
};
// Pano: capa, tabardo, trapo. pts: [y, meia largura, z]
const pano = (pts, esp0, { n = 3, amp = .02, curva = 0, rasgo = 0, x0 = 0 } = {}) => (x, y, z) => {
  x -= x0; const esp = esp0 * 1.75, y0 = pts[0][0], y1 = pts[pts.length - 1][0], yy = clamp(y, y1, y0); let i = 1;
  while (i < pts.length - 1 && yy < pts[i][0]) i++;
  const t = clamp((yy - pts[i - 1][0]) / (pts[i][0] - pts[i - 1][0]), 0, 1), w = mix(pts[i - 1][1], pts[i][1], t), b = (y0 - yy) / (y0 - y1);
  const zc = mix(pts[i - 1][2], pts[i][2], t) + amp * b * sin(x / w * PI * n) + curva * (x / w) ** 2;
  const f = y1 + (rasgo ? rasgo * (.5 + .5 * sin(x / w * 11 + 3 * sin(x / w * 5))) : 0);
  return max((abs(z - zc) - esp) * .75, abs(x) - w, f - y, y - y0);
};
// Lâmina: losango que afina na ponta. Vai de a até b; "l" é a meia largura, no plano que contém "lado"
const lamina = (a, b, l, esp, { ponta = .25, lado = [0, 0, 1], dentes = 0, curva = 0 } = {}) => {
  let d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]; const T = hypot(...d); d = d.map(v => v / T);
  const k = lado[0] * d[0] + lado[1] * d[1] + lado[2] * d[2]; let u = lado.map((v, i) => v - d[i] * k); const U = hypot(...u); u = u.map(v => v / U);
  const w = [d[1] * u[2] - d[2] * u[1], d[2] * u[0] - d[0] * u[2], d[0] * u[1] - d[1] * u[0]];
  return (x, y, z) => {
    x -= a[0]; y -= a[1]; z -= a[2]; const t = x * d[0] + y * d[1] + z * d[2], q = clamp(t / T, 0, 1);
    let s = x * u[0] + y * u[1] + z * u[2] - curva * q * q; const e = abs(x * w[0] + y * w[1] + z * w[2]);
    const L = l * (q > 1 - ponta ? (1 - q) / ponta : 1) * (1 - .15 * q) - (dentes ? dentes * max(0, sin(q * 31 + 2 * sin(q * 13))) : 0);
    return max((abs(s) * esp / l + e - esp * max(L, 0) / l) * .85, -t, t - T);
  };
};

// ---------- ruído ----------
const H = (x, y, z) => { let h = (x * 374761393 + y * 668265263 + z * 2147483647) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967295; };
function ru(x, y, z) {
  const X = floor(x), Y = floor(y), Z = floor(z); let a = x - X, b = y - Y, c = z - Z; a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b); c = c * c * (3 - 2 * c);
  const f = (i, j, k) => H(X + i, Y + j, Z + k);
  return mix(mix(mix(f(0, 0, 0), f(1, 0, 0), a), mix(f(0, 1, 0), f(1, 1, 0), a), b), mix(mix(f(0, 0, 1), f(1, 0, 1), a), mix(f(0, 1, 1), f(1, 1, 1), a), b), c);
}
const fbm = (x, y, z) => ru(x, y, z) * .55 + ru(x * 2.1, y * 2.1, z * 2.1) * .3 + ru(x * 4.3, y * 4.3, z * 4.3) * .15;

// ---------- materiais: cor, metal, luz própria, quanto balança ----------
const hex = s => [1, 3, 5].map(i => parseInt(s.slice(i, i + 2), 16) / 255);
const M = (c, metal = 0, luz = 0, extra = {}) => ({ c: hex(c), metal, luz, solta: 0, sujo: .5, ...extra });
const OSSO = M('#eadcb4', 0, 0, { sujo: .9 }), DENTE = M('#efe6c8'), VAZIO = M('#0c080c', 0, 0, { sujo: 0 }), NUCLEO = M('#2c1a26');
const FERRUGEM = M('#b8794e', .5, 0, { sujo: 1 }), FERRO = M('#7c8596', .85, 0, { sujo: .7 }), ACO = M('#b0b9ca', .95), PRATA = M('#c3cad6', .95, 0, { sujo: .35 });
const OURO = M('#d79a34', .9, 0, { sujo: .5 }), COURO = M('#5a3a28'), MADEIRA = M('#6d4a30', 0, 0, { sujo: .9 }), PRETO = M('#17131c', .5);
const OLHO = M('#ff5a22', 0, 1), VERDE = M('#4dffb4', 0, 1), ROXO = M('#a85cff', 0, 1), FOGO = M('#ff9a3a', 0, 1);
const P = (c, solta = 0) => M(c, 0, 0, { solta, sujo: .7 });

// ---------- escultura ----------
class Peca {
  constructor(vox, am = .0022) { this.s = []; this.vox = vox * .72; this.am = am; }
  u(mat, k, ...f) { for (const g of f) this.s.push({ f: g, mat, k, op: 0 }); return this; }
  tira(mat, k, ...f) { for (const g of f) this.s.push({ f: g, mat, k, op: 1 }); return this; }
  espelho(mat, k, ...f) { for (const g of f) this.s.push({ f: g, mat, k, op: 0 }, { f: (x, y, z) => g(-x, y, z), mat, k, op: 0 }); return this; }
  d(x, y, z) {
    let d = 9;
    for (const s of this.s) {
      const e = s.op ? -s.f(x, y, z) : s.f(x, y, z), k = s.k;
      if (s.op) { if (k) { const h = max(k - abs(d - e), 0) / k; d = max(d, e) + h * h * k / 4; } else d = max(d, e); }
      else if (k) { const h = max(k - abs(d - e), 0) / k; d = min(d, e) - h * h * k / 4; } else d = min(d, e);
    }
    // Amassados e lascas: nada é perfeitamente liso
    return d < .05 && this.am ? d + this.am * (ru(x * 24 + 3, y * 24, z * 24) + .6 * ru(x * 52, y * 52 + 9, z * 52) - .8) : d;
  }
  // Mistura dos materiais que encostam neste ponto
  mat(x, y, z) {
    let ds = this.s.map(s => s.f(x, y, z)), tot = 0; for (let i = 0; i < ds.length; i++) if (!this.s[i].op) for (let j = i + 1; j < ds.length; j++) if (this.s[j].op) ds[i] = max(ds[i], -ds[j]); const r = { c: [0, 0, 0], metal: 0, luz: 0, solta: 0, sujo: 0 };
    const base = min(...ds.map((v, i) => this.s[i].op ? 9 : v));
    this.s.forEach((s, i) => { const v = s.op ? abs(ds[i]) - .004 : ds[i] - base; const w = exp(-max(v, 0) / .004); if (w < 1e-4) return; const q = w * (s.op ? 3 : s.mat.luz ? 14 : 1); tot += q; const tom = s.mat.tom ? s.mat.tom(x, y, z) : 1; for (let j = 0; j < 3; j++) r.c[j] += min(s.mat.c[j] * tom, 1) * q; for (const n of ['metal', 'luz', 'solta', 'sujo']) r[n] += (typeof s.mat[n] === 'function' ? s.mat[n](x, y, z) : s.mat[n]) * q; });
    r.c = r.c.map(v => v / tot); for (const n of ['metal', 'luz', 'solta', 'sujo']) r[n] /= tot; return r;
  }
  grad(x, y, z, h = .004) {
    const a = this.d(x + h, y - h, z - h), b = this.d(x - h, y - h, z + h), c = this.d(x - h, y + h, z - h), e = this.d(x + h, y + h, z + h);
    const g = [a - b - c + e, -a - b + c + e, -a + b - c + e], l = hypot(...g) || 1; return g.map(v => v / l);
  }
}

function casca(p, caixa) {
  const v = p.vox, [a, b] = caixa, n = [0, 1, 2].map(i => Math.ceil((b[i] - a[i]) / v) + 1), id = (i, j, k) => i + n[0] * (j + n[1] * k);
  const g = new Float32Array(n[0] * n[1] * n[2]);
  for (let k = 0; k < n[2]; k++) for (let j = 0; j < n[1]; j++) for (let i = 0; i < n[0]; i++) {
    const borda = i == 0 || j == 0 || k == 0 || i == n[0] - 1 || j == n[1] - 1 || k == n[2] - 1;
    const d = p.d(a[0] + i * v, a[1] + j * v, a[2] + k * v);
    if (borda && d < 0) console.log('  AVISO: encosta na caixa em', [a[0] + i * v, a[1] + j * v, a[2] + k * v].map(q => q.toFixed(2)).join(' '));
    g[id(i, j, k)] = borda ? max(d, .001) : d;
  }
  const vi = new Int32Array(g.length).fill(-1), V = [], N = [], T = [];
  for (let k = 0; k < n[2] - 1; k++) for (let j = 0; j < n[1] - 1; j++) for (let i = 0; i < n[0] - 1; i++) {
    let s = [0, 0, 0], q = 0; const c = [];
    for (let e = 0; e < 8; e++) c.push(g[id(i + (e & 1), j + (e >> 1 & 1), k + (e >> 2))]);
    for (let e = 0; e < 8; e++) for (let x = 0; x < 3; x++) { const f = e | 1 << x; if (f === e || (c[e] < 0) === (c[f] < 0)) continue; const t = c[e] / (c[e] - c[f]); for (let y = 0; y < 3; y++) s[y] += (e >> y & 1) + (y === x ? t : 0); q++; }
    if (!q) continue;
    let P0 = [a[0] + (i + s[0] / q) * v, a[1] + (j + s[1] / q) * v, a[2] + (k + s[2] / q) * v]; const o = P0.slice();
    for (let r = 0; r < 4; r++) { const G = p.grad(...P0), d = clamp(p.d(...P0), -v * .4, v * .4); P0 = P0.map((x, y) => clamp(x - G[y] * d, o[y] - v * .6, o[y] + v * .6)); }
    vi[id(i, j, k)] = V.length; V.push(P0); N.push(p.grad(...P0, .007));
  }
  const D = [1, n[0], n[0] * n[1]];
  for (let k = 1; k < n[2] - 1; k++) for (let j = 1; j < n[1] - 1; j++) for (let i = 1; i < n[0] - 1; i++) {
    const o = id(i, j, k);
    for (let x = 0; x < 3; x++) {
      if ((g[o] < 0) === (g[o + D[x]] < 0)) continue;
      const y = D[(x + 1) % 3], z = D[(x + 2) % 3], q = [vi[o], vi[o - y], vi[o - y - z], vi[o - z]]; if (q.includes(-1)) continue;
      for (const t of [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]) {
        const [A, B, C] = t.map(m => V[m]), U = B.map((m, w) => m - A[w]), W = C.map((m, w) => m - A[w]);
        const c = [U[1] * W[2] - U[2] * W[1], U[2] * W[0] - U[0] * W[2], U[0] * W[1] - U[1] * W[0]], m = t.map(w => N[w]);
        const s = [0, 1, 2].reduce((r, w) => r + c[w] * (m[0][w] + m[1][w] + m[2][w]), 0);
        T.push(...(s > 0 ? [t[0], t[2], t[1]] : t)); // no Godot a frente é no sentido do relógio
      }
    }
  }
  return { V, N, T };
}

const semente = { v: 0 };
function grava(nome, p, caixa) {
  const { V, N, T } = casca(p, caixa), n = V.length, F = 13, f = new Float32Array(n * F), q = (semente.v += 7.3);
  V.forEach((P0, i) => {
    const [x, y, z] = P0, N0 = N[i], m = p.mat(x, y, z);
    // Sombra nas dobras: quanto o próprio corpo tapa a luz
    let oc = 0, w = 1; for (let s = 1; s <= 5; s++) { const h = .022 * s * 1.25; oc += max(0, h - p.d(x + N0[0] * h, y + N0[1] * h, z + N0[2] * h)) * w; w *= .72; }
    const ao = clamp(1 - oc * 7.5, .12, 1);
    // Quina (positivo) ou fresta (negativo)
    const h = .014; let L = 0; for (const [a, b, c] of [[h, 0, 0], [-h, 0, 0], [0, h, 0], [0, -h, 0], [0, 0, h], [0, 0, -h]]) L += p.d(x + a, y + b, z + c); L /= 6 * h;
    const quina = clamp(L * 3.2, -1, 1), r1 = fbm(x * 9 + q, y * 9, z * 9), r2 = fbm(x * 34, y * 34 + q, z * 34);
    f.set([x, y, z, ...N0, ...m.c, m.metal, m.luz, m.solta, ao], i * F);
    extras.push(quina, r1, r2, m.sujo);
  });
  const ex = new Float32Array(extras.splice(0)), cab = Buffer.alloc(8); cab.writeUInt32LE(n, 0); cab.writeUInt32LE(T.length, 4);
  fs.writeFileSync(path.join(SAIDA, nome + '.bin'), Buffer.concat([cab, Buffer.from(f.buffer), Buffer.from(ex.buffer), Buffer.from(Uint32Array.from(T).buffer)]));
  console.log(nome.padEnd(20), String(T.length / 3).padStart(6), 'triângulos');
}
const extras = [];

// ---------- pedaços que se repetem ----------
const mao = (p, mat, [x, y, z], k = .012) => {
  p.u(mat, k, el([x, y, z - .014], [.031, .043, .032]));
  for (let i = 0; i < 4; i++) { const h = y + .032 - i * .0215, r = i === 3 ? .0095 : .011; p.u(mat, .003, cap([x - .034, h, z - .008], [x - .031, h, z + .036], r), cap([x - .031, h, z + .036], [x + .018, h - .002, z + .044], r)); }
  p.u(mat, .004, cap([x + .032, y + .012, z - .015], [x + .03, y + .038, z + .022], .0125, .0105)); return p;
};
// Rebites em volta de um aro
const rebites = (p, mat, c, rx, rz, n, g = [0, 0, 0], r = .0115, sobe = 0) => { const m = giro(...g); for (let i = 0; i < n; i++) { const a = i / n * 2 * PI, l = [rx * cos(a), sobe, rz * sin(a)]; p.u(mat, 0, el([0, 1, 2].map(k => c[k] + m[k * 3] * l[0] + m[k * 3 + 1] * l[1] + m[k * 3 + 2] * l[2]), [r, r, r])); } return p; };
const caveirinha = (p, [x, y, z], e = 1) => { p.u(OSSO, .006, el([x, y, z], [.038 * e, .04 * e, .034 * e]), cx([x, y - .037 * e, z + .008 * e], [.02 * e, .017 * e, .017 * e], .009 * e)); p.tira(VAZIO, .003, el([x + .015 * e, y + .002, z + .03 * e], [.011 * e, .012 * e, .014 * e]), el([x - .015 * e, y + .002, z + .03 * e], [.011 * e, .012 * e, .014 * e])); return p; };
const bolsa = (p, [x, y, z]) => { p.u(COURO, .008, cx([x, y, z], [.036, .038, .026], .016)); p.u(M('#7a5238'), .003, cx([x, y + .018, z + .006], [.038, .02, .026], .012)); p.u(OURO, 0, el([x, y, z + .033], [.009, .009, .007])); return p; };
const espada = (p, c, { alto = .7, l = .045, lam = ACO, cabo = COURO, guarda = OURO, dentes = 0, inc = .28, g = .13 } = {}) => {
  const d = [0, cos(inc), sin(inc)], q = t => [c[0], c[1] + d[1] * t, c[2] + d[2] * t];
  p.u(lam, 0, lamina(q(.05), q(.05 + alto), l, .02, { dentes }));
  p.u(guarda, .01, cap([c[0], ...q(.05).slice(1)].map((v, i) => i === 2 ? v - g * cos(inc) : i === 1 ? v + g * sin(inc) * .9 : v), [c[0], ...q(.05).slice(1)].map((v, i) => i === 2 ? v + g * cos(inc) : i === 1 ? v - g * sin(inc) * .5 : v), .02, .02));
  p.u(cabo, 0, cap(q(-.1), q(.05), .017)); p.u(guarda, 0, el(q(-.115), [.028, .028, .028])); return p;
};

// Olho fundo: buraco escuro puxado para cima na ponta (bravo) e só uma brasa pequena lá dentro. bravo negativo = triste
const orbita = (p, [x, y, z], r, cor, bravo = .35, alto = .85) => { p.tira(VAZIO, r * .25, el([x, y, z], [r, r * alto, r * 1.35], [0, 0, bravo]), el([-x, y, z], [r, r * alto, r * 1.35], [0, 0, -bravo])); p.espelho(cor, 0, el([x, y, z - r * .5], [r * .40, r * .36, r * .4])); return p; };

const TUDO = {
  esqueleto() {
    let p = new Peca(.0135);
    p.u(NUCLEO, 0, el([0, .70, -.005], [.105, .15, .072]));
    p.u(OSSO, .02, cap([0, .46, -.03], [0, .88, -.03], .03)); for (let i = 0; i < 6; i++) p.u(OSSO, .012, el([0, .50 + i * .065, -.05], [.028, .017, .035]));
    for (let i = 0; i < 5; i++) p.u(OSSO, .006, anel([0, .60 + i * .052, .004 + .003 * i], .118 + .014 * sin(i * .75), .088 + .008 * i, .0155, [.16, 0, 0]));
    p.u(OSSO, .014, cap([0, .62, .098], [0, .82, .112], .021, .026)); p.espelho(OSSO, .016, cap([.02, .84, .09], [.19, .855, 0], .02)); p.espelho(OSSO, .012, el([.195, .84, .01], [.045, .045, .045]));
    p.espelho(OSSO, .02, el([.075, .465, -.005], [.075, .065, .06], [0, 0, -.5])); p.tira(NUCLEO, .015, el([0, .47, .07], [.04, .045, .05]));
    p.u(COURO, 0, anel([0, .43, 0], .125, .088, .022, null, 1.3)); p.u(FERRUGEM, 0, cx([0, .43, .095], [.035, .03, .012], .008));
    p.u(P('#83352f', .5), 0, pano([[.43, .085, .085], [.2, .07, .12]], .012, { n: 2, amp: .015, rasgo: .08 }), pano([[.43, .10, -.085], [.17, .11, -.13]], .012, { n: 3, amp: .02, rasgo: .1 }));
    p.u(P('#a83a34', .25), .015, anel([0, .885, 0], .085, .08, .036, [.1, 0, .06], 1.1)); p.u(P('#a83a34', .8), .01, pano([[.88, .05, -.09], [.55, .075, -.17]], .012, { n: 2, amp: .015, rasgo: .09, x0: -.04 }));
    p.u(FERRUGEM, 0, torno([-.205, .81, .005], [[.105, 0], [.10, .05], [.05, .10], [0, .115]], { g: [0, 0, .4] })); p.u(FERRUGEM, 0, cap([-.25, .90, .005], [-.30, 1.0, .005], .022, .003));
    grava('esqueleto_corpo', p, [[-.36, .1, -.26], [.29, 1.03, .2]]);

    for (const q of [1, 2, 3]) {
      p = new Peca(.012);
      p.u(OSSO, .02, el([0, .155, -.005], [.118, .112, .128])); p.u(OSSO, .03, cx([0, .075, .055], [.062, .05, .055], .03)); p.espelho(OSSO, .02, el([.075, .10, .07], [.03, .024, .04])); p.espelho(OSSO, .014, cap([.018, .178, .118], [.082, .185, .088], .017, .014));
      p.u(OSSO, .008, cx([0, .010, .066], [.052, .022, .042], .018, [.16, 0, 0])); p.espelho(OSSO, .01, cap([.055, .02, .04], [.07, .09, 0], .015)); p.u(OSSO, .02, cap([0, -.06, -.02], [0, .06, -.02], .03));
      p.espelho(OSSO, .012, cap([.014, .166, .128], [.086, .196, .078], .016, .013)); orbita(p, [.046, .138, .118], .039, OLHO); p.tira(VAZIO, .006, el([.009, .097, .125], [.011, .022, .03], [0, 0, .25]), el([-.009, .097, .125], [.011, .022, .03], [0, 0, -.25]));
      for (let i = -3; i <= 3; i++) { if (i === 2) continue; p.u(DENTE, 0, cx([i * .0155, .052, .108 - abs(i) * .004], [.0065, .015, .009], .004), cx([i * .0155, .027, .106 - abs(i) * .004], [.006, .011, .008], .004)); }
      if (q === 1) {
        p.u(FERRO, 0, anel([0, .195, -.005], .118, .128, .016, [-.12, 0, .05], 1.5)); rebites(p, ACO, [0, .195, -.005], .134, .144, 9, [-.12, 0, .05], .009); p.u(FERRO, .004, cx([0, .21, .122], [.022, .032, .012], .006, [-.2, 0, 0]));
        p.tira(VAZIO, .003, cap([.03, .275, .06], [.055, .25, -.02], .007), cap([.055, .25, -.02], [.03, .262, -.07], .006), cap([.055, .25, -.02], [.09, .22, -.03], .005));
        p.u(OSSO, 0, cap([.095, .215, 0], [.19, .26, .01], .032, .022), cap([.19, .26, .01], [.22, .37, .02], .022, .003), cap([-.095, .215, 0], [-.175, .25, .01], .032, .024));
      } else if (q === 2) {
        p.u(FERRO, 0, torno([0, .195, -.005], [[.21, -.012], [.135, .012], [.125, .06], [.08, .105], [0, .125]], { zf: 1.05, g: [-.12, 0, .04] })); p.u(ACO, 0, anel([0, .2, -.005], .2, .21, .012, [-.12, 0, .04]), cap([0, .21, .13], [0, .322, 0], .012), cap([0, .322, 0], [0, .21, -.14], .012)); rebites(p, ACO, [0, .213, -.005], .137, .145, 10, [-.12, 0, .04], .01);
        p.u(P('#a83a34', .3), .01, pano([[.2, .1, -.125], [-.03, .13, -.16]], .012, { n: 3, amp: .015, rasgo: .05 }));
      } else {
        const C = P('#a83a34', .15); p.u(C, .015, torno([0, -.03, -.02], [[.155, 0], [.158, .12], [.14, .22], [.07, .31], [0, .35]], { n: 6, amp: .05, zf: 1.06, g: [-.14, 0, 0] })); p.u(C, .02, cap([0, .28, -.07], [0, .27, -.2], .045, .01));
        p.tira(C, .012, el([0, .10, .14], [.105, .135, .105])); p.u(P('#c9524a', .1), .01, anel([0, .115, .085], .108, .135, .017, [1.45, 0, 0]));
        // o rosto volta para dentro do capuz
        p.u(OSSO, .02, el([0, .155, .012], [.092, .088, .1])); p.u(OSSO, .02, cx([0, .078, .06], [.05, .045, .05], .025)); p.espelho(OSSO, .01, cap([.012, .164, .112], [.07, .188, .08], .013, .01)); orbita(p, [.04, .138, .114], .033, OLHO); p.tira(VAZIO, .01, el([0, .098, .125], [.012, .018, .024]));
        for (let i = -2; i <= 2; i++) p.u(DENTE, 0, cx([i * .016, .05, .108 - abs(i) * .004], [.0068, .014, .009], .004));
      }
      grava('esqueleto_cabeca' + (q > 1 ? q : ''), p, [[-.26, -.14, -.3], [.28, .44, .24]]);
    }

    p = new Peca(.0125);
    p.u(OSSO, .012, cap([0, 0, 0], [.015, -.2, 0], .022), el([0, 0, 0], [.036, .036, .036]), el([.015, -.2, 0], [.034, .03, .034]), cap([.005, -.2, .01], [-.008, -.21, .19], .015), cap([.03, -.2, .01], [.018, -.215, .19], .014));
    mao(p, OSSO, [0, -.21, .215]); p.u(MADEIRA, 0, cap([0, -.44, .185], [0, .40, .385], .018, .016)); p.u(COURO, 0, cap([0, -.30, .215], [0, -.10, .263], .0215)); p.u(FERRO, .006, cx([0, .33, .37], [.024, .05, .035], .01, [.235, 0, 0]));
    const gume = cil([0, .33, .40], .165, .013, .006, [0, 0, 1.57]), vao = cil([0, .33, .30], .15, .1, .01, [0, 0, 1.57]); p.u(ACO, 0, (x, y, z) => max(gume(x, y, z), -vao(x, y, z), .385 - z)); p.u(ACO, .006, cx([0, .33, .43], [.013, .04, .06], .006), cap([0, .33, .34], [0, .33, .25], .018, .003));
    grava('esqueleto_braco2', p, [[-.09, -.5, -.07], [.09, .55, .61]]);

    p = new Peca(.0125); p.u(OSSO, .012, cap([0, 0, 0], [-.03, -.19, .02], .022), el([0, 0, 0], [.036, .036, .036]), el([-.03, -.19, .02], [.032, .03, .032]), cap([-.03, -.19, .02], [-.05, -.1, .19], .017)); mao(p, OSSO, [-.05, -.085, .215]);
    p.u(MADEIRA, 0, cap([-.05, -.25, .215], [-.05, .15, .27], .017, .024)); p.u(FERRO, 0, anel([-.05, .13, .267], .028, .028, .011, [.13, 0, 0]), anel([-.05, .19, .275], .04, .04, .01, [.13, 0, 0])); p.u(FOGO, .03, el([-.05, .2, .277], [.042, .05, .042]), el([-.045, .27, .28], [.03, .06, .03]), el([-.058, .33, .275], [.014, .05, .014]));
    grava('esqueleto_bracoe2', p, [[-.15, -.31, -.07], [.08, .43, .36]]);

    p = new Peca(.0125);
    p.u(OSSO, .012, cap([0, 0, 0], [.015, -.2, 0], .022), el([0, 0, 0], [.036, .036, .036]), el([.015, -.2, 0], [.034, .03, .034]), cap([.005, -.2, .01], [-.008, -.21, .19], .015), cap([.03, -.2, .01], [.018, -.215, .19], .014));
    mao(p, OSSO, [0, -.21, .215]); espada(p, [0, -.21, .24], { alto: .66, l: .05, lam: FERRUGEM, guarda: FERRO, dentes: .016, g: .1 });
    grava('esqueleto_braco', p, [[-.09, -.4, -.07], [.09, .55, .56]]);

    p = new Peca(.0135);
    p.u(OSSO, .012, cap([0, 0, 0], [-.03, -.19, .02], .022), el([0, 0, 0], [.036, .036, .036]), el([-.03, -.19, .02], [.032, .03, .032]), cap([-.03, -.19, .02], [-.05, -.17, .17], .019)); mao(p, OSSO, [-.05, -.17, .18]);
    const e1 = [1.45, -.35, 0]; p.u(M('#5f86a3', 0, 0, { sujo: 1 }), 0, cil([-.07, -.15, .235], .185, .02, .012, e1)); rebites(p, ACO, [-.07, -.15, .235], .182, .182, 10, e1, .013, .012); p.u(FERRO, 0, anel([-.07, -.15, .235], .18, .18, .021, e1), el([-.078, -.145, .262], [.055, .055, .035]));
    p.u(FERRO, .004, cap([-.24, -.15, .20], [.09, -.15, .29], .013)); p.tira(M('#8a6444'), .01, el([-.2, .02, .22], [.05, .06, .08]));
    grava('esqueleto_bracoe', p, [[-.31, -.4, -.07], [.16, .1, .34]]);

    p = new Peca(.013); p.u(OSSO, .014, cap([0, 0, 0], [0, -.2, .005], .026, .023), el([0, -.005, 0], [.042, .04, .042]), el([0, -.2, .005], [.038, .034, .04])); grava('esqueleto_coxa', p, [[-.08, -.27, -.08], [.08, .07, .08]]);
    p = new Peca(.013); p.u(OSSO, .012, el([0, 0, .012], [.032, .03, .032]), cap([.012, -.01, 0], [.01, -.19, -.005], .018), cap([-.016, -.02, -.005], [-.014, -.18, -.008], .012)); p.u(COURO, .012, el([0, -.185, .035], [.046, .035, .09]), cap([0, -.13, -.005], [0, -.18, 0], .037, .042)); p.u(FERRUGEM, 0, anel([0, -.13, -.004], .04, .042, .013)); grava('esqueleto_canela', p, [[-.08, -.25, -.09], [.08, .07, .16]]);
  },

  cavaleiro() {
    let p = new Peca(.0155); const MAL = M('#5a606f', .7, 0, { sujo: .8 });
    p.u(MAL, .03, el([0, .60, 0], [.155, .19, .115])); p.u(FERRO, .02, el([0, .73, .015], [.195, .175, .15])); p.u(ACO, .012, cx([0, .72, .16], [.014, .13, .022], .012, [.06, 0, 0])); p.espelho(ACO, .008, cap([.03, .80, .155], [.17, .84, .07], .013));
    for (let i = 0; i < 3; i++) p.u(i % 2 ? FERRO : ACO, 0, torno([0, .375 + i * .052, 0], [[.225 - i * .018, 0], [.185 - i * .014, .085]], { zf: .8 }));
    p.u(COURO, 0, anel([0, .545, 0], .172, .13, .021, null, 1.4)); p.u(OURO, 0, cil([0, .545, .137], .035, .014, .008, [1.57, 0, 0]));
    p.u(P('#a32b24', .6), 0, pano([[.53, .085, .15], [.12, .105, .185]], .011, { n: 2, amp: .018, rasgo: .07 })); p.u(OURO, 0, cx([0, .36, .176], [.008, .05, .008], .004), cx([0, .375, .176], [.03, .008, .008], .004));
    p.u(P('#8c211e', 1), 0, pano([[.90, .15, -.125], [.6, .21, -.19], [.06, .28, -.30]], .013, { n: 4, amp: .035, curva: .05, rasgo: .13 }));
    for (const s of [1, -1]) { for (let i = 0; i < 3; i++) p.u(i === 0 ? ACO : FERRO, 0, torno([s * (.225 + i * .025), .855 - i * .055, 0], [[.128 - i * .008, -.03], [.115 - i * .008, .03], [.06, .075], [0, .09]], { g: [0, 0, -s * (.35 + i * .2)] })); p.u(ACO, 0, cap([s * .27, .93, 0], [s * .36, 1.09, -.02], .028, .003), cap([s * .20, .94, -.05], [s * .235, 1.06, -.09], .021, .003)); }
    for (const s of [1, -1]) { rebites(p, OURO, [s * .222, .832, 0], .128, .128, 11, [0, 0, -s * .35], .0105); } rebites(p, OURO, [0, .383, 0], .222, .178, 14, [0, 0, 0], .01); bolsa(p, [-.135, .5, .1]); caveirinha(p, [.13, .505, .115], .95);
    p.u(FERRO, .01, torno([0, .84, 0], [[.13, 0], [.10, .05], [.108, .10]], { oco: .016 }));
    grava('cavaleiro_corpo', p, [[-.42, .02, -.42], [.42, 1.13, .25]]);

    p = new Peca(.0125);
    p.u(FERRO, .015, torno([0, -.02, 0], [[.096, 0], [.122, .08], [.128, .17], [.104, .25], [.05, .315], [0, .345]], { zf: 1.12 })); p.u(FERRO, .03, cap([0, .02, .105], [0, .13, .135], .05, .04)); p.u(ACO, .008, cap([0, -.02, .15], [0, .12, .178], .012), cap([0, .12, .178], [0, .27, .085], .013), cap([0, .27, .085], [0, .33, -.02], .015, .02), cap([0, .33, -.02], [0, .24, -.14], .02, .010));
    p.espelho(ACO, .006, cap([.012, .172, .168], [.118, .224, .062], .0135, .012)); p.tira(VAZIO, .003, cx([.055, .164, .13], [.046, .0125, .06], .004, [0, .38, .32]), cx([-.055, .164, .13], [.046, .0125, .06], .004, [0, -.38, -.32])); p.espelho(OLHO, 0, el([.054, .164, .112], [.03, .0075, .014], [0, .38, .32]));
    for (const s of [1, -1]) for (let i = 0; i < 4; i++) p.tira(VAZIO, 0, cap([s * (.028 + i * .02), .085 + i * .004, .172 - i * .018], [s * (.026 + i * .018), .03 + i * .004, .165 - i * .018], .0062));
    p.espelho(OURO, .006, cil([.122, .205, -.005], .042, .02, .008, [0, 0, 1.4])); p.espelho(OSSO, .008, cap([.12, .205, -.005], [.215, .262, -.03], .038, .034), cap([.215, .262, -.03], [.295, .235, .03], .034, .026), cap([.295, .235, .03], [.305, .175, .115], .026, .015), cap([.305, .175, .115], [.275, .17, .175], .015, .003)); for (let i = 0; i < 3; i++) p.espelho(OSSO, .003, anel([.165 + i * .035, .234 + i * .014, -.018 - i * .004], .037, .037, .006, [0, 0, -1.03]));
    grava('cavaleiro_cabeca', p, [[-.35, -.06, -.19], [.35, .46, .24]]);

    p = new Peca(.0125);
    p.u(FERRO, .01, torno([0, -.015, 0], [[.112, 0], [.128, .08], [.132, .2], [.118, .27], [.05, .295], [0, .3]], { zf: 1.12 })); p.u(ACO, .006, cx([0, .1, .148], [.013, .115, .012], .006), cx([.052, .163, .138], [.055, .011, .012], .005, [0, .35, 0]), cx([-.052, .163, .138], [.055, .011, .012], .005, [0, -.35, 0])); rebites(p, ACO, [0, .235, 0], .13, .145, 12, [0, 0, 0], .009); rebites(p, ACO, [0, .02, 0], .12, .134, 12, [0, 0, 0], .009);
    p.tira(VAZIO, .004, cx([.055, .193, .13], [.04, .016, .05], .007, [0, .35, 0]), cx([-.055, .193, .13], [.04, .016, .05], .007, [0, -.35, 0])); p.espelho(OLHO, 0, cx([.052, .193, .115], [.032, .012, .016], .006, [0, .35, 0])); for (const s of [1, -1]) for (let i = 0; i < 6; i++) p.tira(VAZIO, 0, el([s * (.04 + (i % 3) * .021), .1 - floor(i / 3) * .035, .14 - (i % 3) * .009], [.007, .007, .03]));
    for (let i = 0; i < 8; i++) p.u(P('#8c211e', .2 + i * .08), .03, el([0, .33 + .03 * sin(i * .5) - (i > 4 ? (i - 4) * .045 : 0), .1 - i * .05], [.022, .07, .042], [-.2 - i * .13, 0, 0])); p.u(ACO, .006, cap([0, .27, .1], [0, .29, -.1], .016));
    grava('cavaleiro_cabeca2', p, [[-.19, -.07, -.42], [.19, .48, .24]]);

    p = new Peca(.013); p.u(MAL, .02, cap([0, 0, 0], [.02, -.21, 0], .055, .05)); p.u(FERRO, .01, el([.02, -.21, -.01], [.062, .055, .062]), cap([.018, -.215, .05], [.005, -.225, .17], .055, .045)); p.u(ACO, 0, anel([.006, -.223, .155], .05, .05, .015, [1.5, 0, 0])); mao(p, FERRO, [0, -.225, .22]);
    espada(p, [0, -.225, .245], { alto: .82, l: .055, lam: ACO, guarda: FERRO, g: .15 }); p.u(OLHO, 0, el([0, -.18, .262], [.026, .02, .016]));
    grava('cavaleiro_braco', p, [[-.1, -.46, -.1], [.12, .68, .62]]);

    p = new Peca(.0145); p.u(MAL, .02, cap([0, 0, 0], [-.03, -.2, .02], .055, .05), cap([-.03, -.2, .02], [-.05, -.18, .15], .05, .045));
    const esc = (dx) => (x, y, z) => { x += .07; y += .17; z -= .235 - x * -.35; const w = y > -.02 ? .165 : .165 * sqrt(max(0, 1 - pow((-.02 - y) / .30, 1.7))); return max((abs(z + 1.1 * x * x) - .02 - dx * .5) * .8, (abs(x) - w - dx) * .75, y - .19 - dx, -.32 - dx - y); };
    p.u(ACO, 0, esc(.018)); p.u(P('#8e2723'), 0, (x, y, z) => max(esc(0)(x, y, z + 0 - .012), 0 - 9)); p.u(OURO, .004, cx([-.07, -.17, .265], [.012, .13, .012], .005, [0, -.33, 0]), cx([-.07, -.12, .265], [.08, .012, .012], .005, [0, -.33, 0]), el([-.07, -.12, .27], [.034, .034, .02]));
    grava('cavaleiro_bracoe', p, [[-.33, -.56, -.1], [.2, .1, .42]]);

    p = new Peca(.0145); p.u(MAL, .02, cap([0, .02, 0], [0, -.2, .01], .07, .055)); p.u(FERRO, 0, torno([0, -.17, .01], [[.066, 0], [.082, .13]], {})); p.u(ACO, .008, el([0, -.2, .04], [.055, .05, .045])); grava('cavaleiro_coxa', p, [[-.12, -.29, -.12], [.12, .12, .13]]);
    p = new Peca(.0145); p.u(FERRO, .015, cap([0, 0, 0], [0, -.17, 0], .056, .05), el([0, -.195, .045], [.06, .045, .115])); p.u(ACO, .006, cx([0, -.08, .054], [.012, .085, .012], .006)); p.u(ACO, 0, anel([0, -.155, .005], .056, .062, .013), anel([0, -.19, .09], .055, .04, .011, [1.2, 0, 0])); grava('cavaleiro_canela', p, [[-.1, -.27, -.1], [.1, .09, .2]]);
  },

  coveiro() {
    let p = new Peca(.016); const T1 = P('#48655a', .55), T2 = P('#5c7d6c', .15), CORDA = M('#8a7444');
    p.u(T1, 0, torno([0, 0, 0], [[.34, .0], [.27, .25], [.185, .52], [.22, .74], [.13, .88]], { n: 9, amp: .085, zf: .9, rasgo: .1 })); p.u(T2, .06, el([0, .78, -.07], [.215, .17, .17]));
    p.u(P('#3a5246', .1), .012, torno([0, .66, -.01], [[.265, 0], [.235, .08], [.14, .21]], { n: 11, amp: .05, zf: .92, rasgo: .045, oco: .016 }));
    p.u(CORDA, .004, anel([0, .52, 0], .20, .178, .018), anel([0, .49, .003], .206, .183, .016), cap([.05, .5, .185], [.07, .28, .225], .014), el([.07, .27, .225], [.026, .032, .026]));
    p.u(OSSO, .01, el([-.11, .46, .178], [.042, .045, .036]), cx([-.11, .42, .185], [.022, .02, .018], .01)); p.tira(VAZIO, .004, el([-.125, .465, .208], [.011, .012, .015]), el([-.096, .465, .21], [.011, .012, .015]));
    const caixao = (folga, fundo) => { const L = local([.02, .70, -.285], giro(.10, 0, .2)); return (x, y, z) => { const [a, b, c] = L(x, y, z), w = b > .13 ? mix(.165, .09, (b - .13) / .23) : mix(.10, .165, (b + .36) / .49); return max(abs(a) - w + folga, abs(b) - .36 + folga, abs(c) - fundo) * .8; }; };
    p.u(M('#7a5434', 0, 0, { sujo: 1 }), .004, caixao(0, .062)); p.u(M('#4a3020', 0, 0, { sujo: .9 }), .003, caixao(.03, .072)); const gc = [.10, 0, .2], mc = giro(...gc), pc = (a, b, c) => [0, 1, 2].map(k => [.02, .70, -.285][k] + mc[k * 3] * a + mc[k * 3 + 1] * b + mc[k * 3 + 2] * c);
    p.u(OURO, .003, cap(pc(0, -.16, -.078), pc(0, .24, -.078), .014), cap(pc(-.075, .12, -.078), pc(.075, .12, -.078), .014)); for (const b of [-.24, .0]) p.u(FERRO, .003, cap(pc(-.155, b, -.066), pc(.155, b, -.066), .011)); p.u(CORDA, .004, cap([-.2, .86, .04], [.06, .60, .2], .017), cap([.2, .84, .04], [.0, .58, .2], .017), cap([-.2, .86, .04], [-.12, .84, -.2], .017), cap([.2, .84, .04], [.14, .84, -.2], .017));
    grava('coveiro_corpo', p, [[-.42, -.03, -.46], [.42, 1.12, .4]]);

    p = new Peca(.0125);
    const CHA = P('#4a3f3a', .15), MASC = M('#cdb88c', 0, 0, { sujo: .9 }); p.u(T2, .02, torno([0, -.06, -.02], [[.172, 0], [.15, .09], [.125, .18], [.09, .26]], { n: 7, amp: .06, zf: 1.05 })); p.tira(T1, .015, el([0, .11, .15], [.10, .14, .13]));
    p.u(MASC, .02, el([0, .115, .035], [.083, .098, .085])); p.u(MASC, .025, cap([0, .10, .10], [0, .082, .20], .048, .029), cap([0, .082, .20], [0, .005, .295], .029, .005)); p.u(COURO, .003, cap([0, .152, .118], [0, .11, .215], .0075), anel([0, .088, .165], .04, .04, .0075, [1.42, 0, 0])); p.tira(VAZIO, .002, cap([.03, .068, .20], [.032, .075, .235], .0055), cap([-.03, .068, .20], [-.032, .075, .235], .0055));
    p.espelho(FERRO, .004, cil([.043, .137, .100], .031, .012, .005, [1.57, .42, 0])); p.espelho(VERDE, 0, cil([.045, .137, .106], .0185, .012, .005, [1.57, .42, 0]));
    p.u(CHA, .012, torno([0, .185, -.01], [[.245, 0], [.232, .016], [.120, .036], [.108, .10], [.118, .2], [.09, .222], [0, .226]], { n: 4, amp: .05, g: [-.30, 0, .09] })); p.u(P('#4d9c7a', .1), 0, anel([-.002, .236, -.026], .116, .116, .017, [-.3, 0, .09], 1.3)); p.u(OURO, 0, cx([.045, .272, .082], [.02, .023, .01], .005, [-.3, .4, 0]));
    grava('coveiro_cabeca', p, [[-.33, -.1, -.33], [.33, .47, .32]]);

    p = new Peca(.0135); p.u(T2, .02, cap([0, 0, 0], [.02, -.17, .1], .07, .075), cap([.02, -.17, .1], [0, -.14, .2], .072, .066)); mao(p, OSSO, [0, -.13, .255]);
    p.u(MADEIRA, .006, cap([0, -.62, .275], [0, .50, .275], .02), cap([-.05, -.62, .275], [.05, -.62, .275], .02)); p.u(FERRO, .008, cap([0, .44, .275], [0, .54, .275], .031, .026)); p.u(ACO, .006, (x, y, z) => { y -= .69; z -= .275 - 1.2 * x * x; const w = y > .02 ? .115 * sqrt(max(0, 1 - pow((y - .02) / .17, 2))) : .115; return max((abs(z) - .016) * .8, (abs(x) - w) * .8, -.15 - y, y - .19); });
    grava('coveiro_braco', p, [[-.15, -.66, -.09], [.15, .91, .33]]);

    p = new Peca(.013); p.u(T2, .02, cap([0, 0, 0], [-.03, -.13, .12], .07, .07), cap([-.03, -.13, .12], [-.04, -.06, .22], .068, .064)); mao(p, OSSO, [-.04, -.045, .27]);
    p.u(FERRO, .004, cap([-.04, -.05, .295], [-.04, -.13, .295], .009), anel([-.04, -.15, .295], .045, .045, .013), anel([-.04, -.29, .295], .05, .05, .016), el([-.04, -.13, .295], [.035, .022, .035])); for (let i = 0; i < 4; i++) p.u(FERRO, 0, cap([-.04 + .046 * cos(i * PI / 2 + .8), -.15, .295 + .046 * sin(i * PI / 2 + .8)], [-.04 + .05 * cos(i * PI / 2 + .8), -.29, .295 + .05 * sin(i * PI / 2 + .8)], .009));
    p.u(VERDE, 0, el([-.04, -.222, .295], [.033, .05, .033]));
    grava('coveiro_bracoe', p, [[-.14, -.34, -.09], [.08, .09, .37]]);
  },

  rei() {
    let p = new Peca(.0185); const R1 = P('#5d3a86', .5), PELE = P('#8d8296', .1), AR = M('#746a90', .85, 0, { sujo: .5 });
    p.u(R1, 0, torno([0, 0, 0], [[.40, 0], [.31, .25], [.20, .56], [.24, .80], [.14, .98]], { n: 11, amp: .07, zf: .9, rasgo: .09 })); p.u(AR, .02, el([0, .77, .03], [.215, .20, .165])); p.u(OURO, .008, cx([0, .77, .19], [.013, .16, .018], .008, [.05, 0, 0])); p.espelho(OURO, .008, cap([.02, .72, .195], [.17, .88, .09], .014), cap([.02, .65, .188], [.16, .74, .12], .012));
    p.u(ROXO, 0, el([0, .80, .205], [.034, .046, .022])); p.u(OURO, 0, anel([0, .56, 0], .215, .19, .025, null, 1.4), cil([0, .56, .2], .046, .014, .008, [1.57, 0, 0]));
    p.u(P('#7a1f55', .5), 0, pano([[.55, .085, .205], [.10, .11, .30]], .013, { n: 2, amp: .02, rasgo: .06 })); p.u(OURO, 0, pano([[.17, .1, .285], [.145, .102, .29]], .017, { n: 2, amp: .01 }));
    for (let i = 0; i < 16; i++) { const a = i / 16 * 2 * PI; p.u(PELE, .03, el([.225 * cos(a), .925 + .02 * sin(i * 2.4), .185 * sin(a) - .01], [.075, .062, .07], [0, -a, .3])); }
    caveirinha(p, [.135, .5, .185], 1.25); caveirinha(p, [-.135, .5, .185], 1.25); caveirinha(p, [.215, .52, .09], 1.05); caveirinha(p, [-.215, .52, .09], 1.05); for (const s of [1, -1]) rebites(p, OURO, [s * .318, .895, 0], .162, .162, 12, [0, 0, -s * .4], .013);
    p.u(P('#7a1f55', 1), 0, pano([[.93, .22, -.18], [.5, .32, -.29], [.02, .42, -.44]], .016, { n: 5, amp: .045, curva: .06, rasgo: .12 }));
    for (const s of [1, -1]) { p.u(AR, 0, torno([s * .31, .90, 0], [[.165, -.05], [.145, .03], [.07, .09], [0, .105]], { g: [0, 0, -s * .4] }), torno([s * .35, .82, 0], [[.145, -.05], [.12, .03]], { g: [0, 0, -s * .6] })); p.u(OURO, 0, anel([s * .325, .875, 0], .165, .165, .015, [0, 0, -s * .4])); for (const [dx, dz, h] of [[.03, 0, .26], [-.05, -.07, .2], [-.05, .07, .2]]) p.u(PRATA, 0, cap([s * (.34 + dx), .96, dz], [s * (.41 + dx * 2.4), .96 + h, dz * 1.8], .032, .003)); }
    grava('rei_corpo', p, [[-.58, -.03, -.58], [.58, 1.26, .42]]);

    p = new Peca(.0135);
    p.u(P('#4a2f6c', .1), .02, torno([0, -.03, -.005], [[.14, 0], [.145, .12], [.13, .22], [.06, .30], [0, .33]], { zf: 1.08 })); p.tira(VAZIO, .01, el([0, .125, .15], [.088, .115, .10])); p.u(ROXO, 0, anel([0, .125, .128], .084, .108, .0135, [1.57, 0, 0]), el([.034, .15, .10], [.022, .014, .02], [0, 0, .35]), el([-.034, .15, .10], [.022, .014, .02], [0, 0, -.35]));
    p.u(OURO, .006, torno([0, .20, 0], [[.158, 0], [.155, .03], [.17, .075]], { oco: .016, zf: 1.04 }), anel([0, .205, 0], .16, .166, .017)); for (let i = 0; i < 9; i++) { const a = i / 9 * 2 * PI + PI / 2, h = i === 0 ? .25 : i % 2 ? .13 : .18; p.u(OURO, .008, cap([.163 * cos(a), .26, .17 * sin(a)], [.195 * cos(a), .26 + h, .2 * sin(a)], .025, .004)); if (i % 3 === 0) p.u(ROXO, 0, el([.17 * cos(a), .245, .178 * sin(a)], [.02, .024, .02])); }
    grava('rei_cabeca', p, [[-.24, -.08, -.24], [.24, .56, .25]]);

    p = new Peca(.0155); p.u(R1, .02, cap([0, 0, 0], [.03, -.24, .02], .07, .08)); p.u(AR, .012, cap([.03, -.25, .03], [.005, -.27, .19], .068, .056)); p.u(OURO, 0, anel([.008, -.267, .175], .06, .06, .017, [1.5, 0, 0])); mao(p, AR, [0, -.27, .245]);
    const M2 = M('#8a80b4', .9); p.u(M2, 0, lamina([0, -.19, .28], [0, .90, .50], .10, .028, { ponta: .18 })); p.u(ROXO, 0, lamina([0, -.14, .29], [0, .62, .443], .02, .034, { ponta: .3 })); p.u(OURO, .012, cap([0, -.17, .11], [0, -.24, .45], .03), cap([0, -.17, .11], [0, -.10, .07], .03, .005), cap([0, -.24, .45], [0, -.20, .51], .03, .005)); p.u(COURO, 0, cap([0, -.44, .225], [0, -.2, .275], .022)); p.u(ROXO, 0, el([0, -.46, .22], [.034, .034, .034]));
    grava('rei_braco', p, [[-.13, -.52, -.11], [.14, .93, .65]]);

    p = new Peca(.0145); p.u(R1, .02, cap([0, 0, 0], [-.04, -.22, .03], .07, .08)); p.u(AR, .012, cap([-.04, -.23, .04], [-.06, -.16, .2], .066, .054)); p.u(OURO, 0, anel([-.058, -.17, .18], .058, .058, .017, [1.2, 0, 0])); p.u(AR, .015, el([-.062, -.145, .25], [.05, .035, .055])); for (let i = 0; i < 4; i++) p.u(AR, .006, cap([-.1 + i * .026, -.14, .285], [-.118 + i * .037, -.10, .335], .014, .012), cap([-.118 + i * .037, -.10, .335], [-.112 + i * .034, -.03, .335], .012, .003)); p.u(ROXO, 0, el([-.063, -.06, .275], [.04, .045, .04]));
    grava('rei_bracoe', p, [[-.17, -.34, -.11], [.09, .1, .4]]);
  },

  cao() {
    let p = new Peca(.0135); const PE = M('#6b4d45', 0, 0, { sujo: .9 }), PC = M('#8f6857', 0, 0, { sujo: .7 }), CARNE = M('#7d2620');
    p.u(PE, .05, el([0, .45, .17], [.142, .165, .175]), el([0, .43, -.04], [.09, .105, .17]), el([0, .42, -.23], [.108, .125, .13])); for (let i = 0; i < 4; i++) p.u(OSSO, .008, anel([0, .43 + .004 * i, .02 - i * .05], .096, .112, .0125, [1.57, 0, 0])); p.tira(CARNE, .015, el([.10, .41, -.05], [.055, .07, .10]), el([-.10, .41, -.05], [.055, .07, .10])); p.u(M('#ff5a22', 0, .9), 0, el([0, .41, -.05], [.052, .055, .085])); for (let i = 0; i < 4; i++) p.u(OSSO, .006, anel([0, .43 + .004 * i, .03 - i * .053], .098, .114, .0135, [1.57, 0, 0]));
    p.u(PE, .04, cap([0, .47, .25], [0, .60, .38], .10, .085)); for (let i = 0; i < 8; i++) p.u(OSSO, .006, cap([0, .55 + .02 * sin(i * .5) + (i > 5 ? .05 * (i - 5) : 0), -.28 + i * .083], [0, .64 + .03 * sin(i) + (i > 5 ? .05 * (i - 5) : 0), -.33 + i * .083], .02, .003));
    p.u(PE, .03, el([0, .635, .40], [.098, .088, .10])); p.u(OSSO, .02, el([0, .665, .44], [.082, .07, .095]), cx([0, .64, .56], [.043, .034, .095], .024)); p.tira(VAZIO, .004, el([.013, .655, .655], [.010, .014, .02]), el([-.013, .655, .655], [.010, .014, .02])); p.u(OSSO, .012, cap([0, .575, .42], [0, .515, .585], .034, .022)); p.u(CARNE, 0, cap([0, .60, .44], [0, .548, .575], .024, .014));
    for (const s of [1, -1]) for (let i = 0; i < 4; i++) p.u(DENTE, 0, cap([s * .036, .598, .60 - i * .034], [s * .034, .555 + (i ? .014 : -.012), .612 - i * .034], .0105, .002)); for (const s of [1, -1]) for (let i = 0; i < 3; i++) p.u(DENTE, 0, cap([s * .022, .528 + i * .018, .585 - i * .04], [s * .024, .568 + i * .014, .59 - i * .04], .008, .002)); p.espelho(PE, .012, cap([.06, .70, .37], [.12, .84, .27], .036, .005)); p.espelho(OSSO, .008, cap([.018, .69, .52], [.075, .715, .455], .015, .012)); orbita(p, [.052, .675, .505], .029, OLHO, .4);
    p.u(FERRO, 0, anel([0, .54, .32], .112, .108, .02, [-.85, 0, 0])); for (let i = 0; i < 7; i++) { const a = i / 7 * 2 * PI; p.u(ACO, 0, cap([.115 * cos(a), .54 + .075 * sin(a), .32 + .08 * sin(a)], [.165 * cos(a), .54 + .11 * sin(a), .32 + .115 * sin(a)], .016, .002)); }
    p.u(M('#3a2b2a', 0, 0, { solta: .6 }), .02, cap([0, .47, -.32], [0, .52, -.46], .035, .025), cap([0, .52, -.46], [0, .62, -.56], .025, .005));
    grava('cao_corpo', p, [[-.21, .24, -.6], [.21, .9, .71]]);
    p = new Peca(.013); p.u(PE, .02, el([0, -.02, 0], [.05, .085, .065]), cap([0, -.06, 0], [0, -.19, -.025], .036, .025), cap([0, -.19, -.025], [0, -.33, .012], .024, .022)); p.u(PC, .012, el([0, -.345, .035], [.035, .024, .05])); for (const x of [-.018, 0, .018]) p.u(OSSO, 0, cap([x, -.35, .07], [x, -.36, .105], .009, .002)); grava('cao_pata', p, [[-.08, -.4, -.1], [.08, .1, .13]]);
    p = new Peca(.013); p.u(PE, .02, el([0, -.02, .01], [.055, .11, .09]), cap([0, -.08, .03], [0, -.17, .045], .04, .028), cap([0, -.17, .045], [0, -.24, -.05], .027, .02), cap([0, -.24, -.05], [0, -.335, -.03], .02, .019)); p.u(PC, .012, el([0, -.345, 0], [.035, .024, .05])); for (const x of [-.018, 0, .018]) p.u(OSSO, 0, cap([x, -.35, .035], [x, -.36, .07], .009, .002)); grava('cao_patat', p, [[-.09, -.4, -.12], [.09, .13, .13]]);
  },

  corvo() {
    let p = new Peca(.0125); const PN = M('#46406a', .15), PN2 = M('#655c96', .2), BICO = M('#c79a45', .2);
    p.u(PN, .05, el([0, 0, 0], [.10, .095, .19]), el([0, .015, .11], [.092, .09, .10])); p.u(PN2, .03, el([0, .07, .19], [.075, .07, .08])); p.u(OSSO, .02, el([0, .092, .235], [.066, .064, .078])); for (let i = 0; i < 9; i++) p.u(PN2, .012, cap([.075 * sin(i * 2.4), .02 + .03 * cos(i * 2.4), .15 - i * .008], [.11 * sin(i * 2.4), -.02 + .05 * cos(i * 2.4), .06 - i * .012], .022, .004));
    p.u(M('#2a2530', .3), .012, cap([0, .09, .29], [0, .085, .39], .036, .022), cap([0, .085, .39], [0, .035, .465], .022, .004), cap([0, .045, .28], [0, .015, .385], .018, .005)); p.espelho(OSSO, .006, cap([.02, .125, .295], [.066, .138, .225], .011, .009)); p.tira(VAZIO, .004, el([.056, .102, .262], [.024, .021, .024]), el([-.056, .102, .262], [.024, .021, .024])); p.espelho(OLHO, 0, el([.048, .102, .262], [.0125, .0115, .012]));
    for (let i = -2; i <= 2; i++) p.u(i % 2 ? PN2 : PN, .008, el([i * .038, -.005, -.27 + abs(i) * .02], [.028, .011, .14], [0, i * .22, 0])); for (const s of [1, -1]) { p.u(M('#8a7a55'), .006, cap([s * .04, -.07, -.02], [s * .045, -.15, -.05], .012)); for (const a of [-.5, 0, .5]) p.u(M('#8a7a55'), .004, cap([s * .045, -.15, -.05], [s * .045 + .04 * sin(a), -.18, -.05 + .05 * cos(a)], .01, .002)); }
    for (let i = 0; i < 4; i++) p.u(PN2, .008, cap([0, .14, .2 - i * .025], [0, .19 - i * .01, .15 - i * .035], .018, .003)); grava('corvo_corpo', p, [[-.16, -.22, -.5], [.16, .24, .49]]);
    p = new Peca(.0135); p.u(PN, .02, cap([0, 0, .02], [.24, .03, .07], .042, .034), cap([.24, .03, .07], [.50, .0, .02], .034, .016)); for (let i = 0; i < 9; i++) { const t = i / 8, x = .05 + t * .46, L = .15 + .095 * sin(t * 2.6) - .035 * (i % 3 === 1); p.u(i % 2 ? PN2 : PN, .006, el([x + t * t * .07, .012 - .004 * (i % 2), -.02 - L * .72 + (1 - t) * .02], [.038, .0125, L], [0, -t * .75, 0])); } for (let i = 0; i < 6; i++) p.u(PN2, .008, el([.06 + i * .07, .026, -.03], [.035, .013, .075], [0, -i * .09, 0]));
    grava('corvo_asa', p, [[-.08, -.07, -.5], [.86, .1, .15]]);
  },

  heroi() {
    let p = new Peca(.0145); const MAL = M('#565d6b', .8, 0, { sujo: .7 }), V = '#c02c1c';
    p.u(MAL, .03, el([0, .60, 0], [.145, .18, .105])); p.u(PRATA, .02, el([0, .75, .01], [.192, .165, .138])); p.espelho(PRATA, .022, el([.078, .775, .085], [.092, .078, .062])); p.u(OURO, .008, cx([0, .69, .146], [.010, .10, .018], .008, [.06, 0, 0])); p.espelho(OURO, .006, cap([.02, .665, .15], [.155, .80, .07], .0125)); p.u(OURO, .004, cil([0, .775, .142], .052, .014, .006, [1.5, 0, 0])); p.u(FOGO, 0, cap([0, .762, .16], [0, .812, .158], .023, .004), cap([-.012, .76, .16], [-.028, .79, .157], .013, .003), cap([.012, .76, .16], [.028, .79, .157], .013, .003));
    for (let i = 0; i < 3; i++) p.u(PRATA, 0, torno([0, .385 + i * .05, 0], [[.205 - i * .016, 0], [.17 - i * .012, .08]], { zf: .8 })); p.u(OURO, 0, anel([0, .387, 0], .2, .16, .011)); p.u(COURO, 0, anel([0, .54, 0], .16, .12, .02, null, 1.4)); p.u(OURO, 0, cil([0, .54, .128], .034, .013, .008, [1.57, 0, 0]));
    p.u(P(V, .5), 0, pano([[.52, .075, .142], [.14, .095, .175]], .011, { n: 2, amp: .015 })); p.u(OURO, 0, pano([[.185, .09, .168], [.16, .092, .17]], .015, { n: 2, amp: .013 }));
    p.u(P(V, 1), 0, pano([[.90, .145, -.115], [.6, .21, -.19], [.05, .30, -.33]], .0135, { n: 4, amp: .036, curva: .05 })); p.u(OURO, .004, pano([[.095, .29, -.32], [.06, .297, -.328]], .0175, { n: 4, amp: .034, curva: .05 }));
    for (const s of [1, -1]) { p.u(PRATA, 0, torno([s * .22, .855, 0], [[.128, -.035], [.115, .03], [.06, .075], [0, .09]], { g: [0, 0, -s * .35] }), torno([s * .245, .80, 0], [[.115, -.035], [.10, .02]], { g: [0, 0, -s * .55] })); p.u(OURO, 0, anel([s * .228, .83, 0], .127, .127, .012, [0, 0, -s * .35])); }
    for (const s of [1, -1]) rebites(p, OURO, [s * .215, .872, 0], .115, .115, 10, [0, 0, -s * .35], .009); rebites(p, OURO, [0, .435, 0], .188, .152, 14, [0, 0, 0], .0095); bolsa(p, [-.125, .495, .09]); bolsa(p, [.13, .49, .085]); p.u(COURO, .004, cap([-.15, .56, .08], [.1, .86, .115], .013)); p.u(OURO, .004, el([-.02, .715, .16], [.018, .018, .012]));
    p.u(PRATA, .01, torno([0, .84, 0], [[.12, 0], [.092, .05], [.10, .09]], { oco: .016 })); grava('heroi_corpo', p, [[-.41, .01, -.45], [.41, 1.0, .25]]);

    // Elmo fechado: casco alto com quilha na frente, fresta em T debruada de ouro, brilho lá dentro e penacho em leque
    p = new Peca(.0108, .0012); const ELMO = M('#c9d1de', .95, 0, { sujo: .3 }), CRINA = i => P(i & 1 ? '#ff6a1e' : '#e02c14', .1 + i * .06);
    p.u(ELMO, .02, torno([0, -.035, 0], [[.088, 0], [.106, .07], [.122, .16], [.116, .235], [.08, .30], [0, .335]], { zf: 1.16 })); p.u(ELMO, .03, cap([0, .235, .098], [0, .0, .128], .034, .024));
    p.tira(VAZIO, .003, cx([.05, .152, .13], [.047, .0125, .07], .004, [0, .30, .20]), cx([-.05, .152, .13], [.047, .0125, .07], .004, [0, -.30, -.20]), cx([0, .062, .17], [.0085, .075, .06], .004)); p.u(PRETO, 0, el([0, .11, .035], [.088, .12, .078])); p.espelho(M('#ff9a2a', 0, 1), 0, el([.05, .154, .106], [.03, .0085, .014], [0, .3, .2]));
    p.espelho(OURO, .003, cap([.006, .186, .163], [.1, .202, .098], .0092), cap([.02, .125, .163], [.1, .132, .096], .0072), cap([.02, .125, .163], [.021, -.012, .148], .0072)); p.u(OURO, .004, cap([0, .186, .166], [0, .30, .06], .0105), cap([0, .30, .06], [0, .288, -.08], .0125)); p.u(OURO, 0, anel([0, -.03, 0], .094, .108, .0115));
    p.espelho(OURO, .003, cil([.121, .165, .005], .026, .012, .006, [0, 0, 1.57])); p.u(ELMO, .006, torno([0, -.085, -.01], [[.15, 0], [.108, .06]], { zf: 1.05, oco: .012 })); p.u(OURO, 0, anel([0, -.082, -.01], .149, .156, .0095));
    for (let i = 0; i < 13; i++) { const u = i / 12, q = 1.12 + u * 2.75, R = .245 - .035 * abs(u - .3), y = .165 + sin(q) * R, z = -.02 + cos(q) * R; p.u(CRINA(i), .016, cap([0, .165 + sin(q) * .14, -.02 + cos(q) * .13], [0, y, z], .024, .036)); }
    grava('heroi_cabeca', p, [[-.19, -.12, -.32], [.19, .46, .26]]);

    p = new Peca(.0125); p.u(MAL, .02, cap([0, 0, 0], [.02, -.21, 0], .052, .046)); p.u(PRATA, .01, el([.02, -.21, -.01], [.058, .05, .058]), cap([.018, -.215, .05], [.005, -.225, .17], .052, .042)); p.u(OURO, 0, anel([.006, -.223, .155], .047, .047, .013, [1.5, 0, 0])); mao(p, PRATA, [0, -.225, .22]);
    espada(p, [0, -.225, .245], { alto: .84, l: .058, lam: M('#ffc06a', .6, .45), g: .15 }); p.u(FOGO, 0, lamina([0, -.13, .27], [0, .42, .43], .017, .025, { ponta: .3 }), el([0, -.177, .262], [.026, .022, .017])); grava('heroi_braco', p, [[-.1, -.46, -.1], [.12, .7, .63]]);

    p = new Peca(.014); p.u(MAL, .02, cap([0, 0, 0], [-.03, -.2, .02], .052, .046), cap([-.03, -.2, .02], [-.05, -.18, .15], .046, .042));
    const e2 = [1.45, -.35, 0]; p.u(P(V), 0, cil([-.07, -.17, .23], .185, .022, .014, e2)); p.u(PRATA, 0, anel([-.07, -.17, .23], .18, .18, .025, e2)); rebites(p, OURO, [-.07, -.17, .23], .184, .184, 12, e2, .013, .014); p.u(OURO, .006, el([-.08, -.19, .262], [.05, .062, .024], [0, -.35, 0]), cap([-.08, -.16, .266], [-.085, -.06, .255], .036, .004), cap([-.1, -.18, .258], [-.13, -.10, .243], .024, .003), cap([-.06, -.18, .27], [-.035, -.10, .275], .024, .003)); grava('heroi_bracoe', p, [[-.31, -.42, -.1], [.17, .1, .36]]);

    p = new Peca(.014); p.u(MAL, .02, cap([0, .02, 0], [0, -.2, .01], .064, .05)); p.u(PRATA, 0, torno([0, -.17, .01], [[.06, 0], [.076, .13]], {})); p.u(OURO, .006, el([0, -.2, .04], [.048, .045, .04])); grava('heroi_coxa', p, [[-.11, -.28, -.11], [.11, .12, .12]]);
    p = new Peca(.014); p.u(PRATA, .015, cap([0, 0, 0], [0, -.17, 0], .052, .046), el([0, -.195, .045], [.055, .043, .11])); p.u(OURO, .005, cx([0, -.08, .05], [.01, .08, .011], .005)); p.u(OURO, 0, anel([0, -.155, .005], .052, .058, .011)); grava('heroi_canela', p, [[-.1, -.27, -.09], [.1, .08, .2]]);
  },

  inchado() {
    // Barriga enorme, costurada, acesa por dentro
    let p = new Peca(.017); const PE = M('#8f9a72', 0, 0, { sujo: .9 }), PE2 = M('#a9ac84', 0, 0, { sujo: .8 }), BR = M('#ff7a1e', 0, .85), LINHA = M('#3a2a20'), C = P('#5b3d2c', .4);
    p.u(PE, .06, el([0, .60, .05], [.31, .30, .30]), el([0, .80, -.05], [.25, .15, .19])); p.u(PE2, .05, el([0, .56, .15], [.25, .24, .235]));
    p.espelho(PE, .05, el([.21, .86, -.03], [.12, .10, .11]));
    // a boca da barriga: rasgo aceso, dentes tortos e rachaduras saindo dela
    p.u(PE2, .03, el([0, .69, .325], [.19, .035, .05], [.3, 0, 0]), el([0, .525, .355], [.17, .035, .05], [-.1, 0, 0])); p.tira(M('#2a0d08'), .012, el([0, .605, .37], [.20, .078, .13], [0, 0, .07])); p.u(BR, 0, el([0, .605, .275], [.17, .062, .05], [0, 0, .07]));
    for (let i = -4; i <= 4; i++) { const x = i * .041, z = .385 - x * x * 1.6, c = .068 * sqrt(max(.1, 1 - pow(x / .21, 2))); if (i !== 2) p.u(DENTE, .003, cap([x, .607 + c + x * .07, z - .012], [x + .004, .607 + c * .15 + x * .07, z + .008], .019, .003)); if (i !== -1 && abs(i) < 4) p.u(DENTE, .003, cap([x + .02, .603 - c + x * .07, z + .004], [x + .018, .603 - c * .2 + x * .07, z + .014], .017, .003)); }
    for (const L of [[[.19, .63, .27], [.24, .70, .19], [.24, .78, .12]], [[-.19, .59, .27], [-.25, .64, .18], [-.27, .73, .11]]]) for (let i = 1; i < L.length; i++) p.u(BR, .006, cap(L[i - 1], L[i], .013, .009));
    for (let i = 0; i < 7; i++) p.u(PE2, .02, el([.27 * sin(i * 2.3), .70 + .10 * cos(i * 1.7), .06 + .25 * cos(i * 2.3)], [.032, .032, .028]));
    p.u(C, .01, torno([0, .28, .02], [[.24, 0], [.285, .1], [.29, .15]], { n: 9, amp: .06, rasgo: .06, oco: .016 })); p.u(COURO, 0, anel([0, .425, .03], .298, .29, .026, [.08, 0, 0], 1.3)); p.u(FERRUGEM, 0, cx([0, .42, .325], [.05, .042, .014], .01));
    rebites(p, FERRUGEM, [0, .425, .03], .322, .314, 14, [.08, 0, 0], .012);
    for (const s of [1, -1]) p.u(FERRO, 0, cap([s * .17, .92, -.12], [s * .22, 1.06, -.17], .03, .004), cap([s * .06, .94, -.15], [s * .07, 1.05, -.21], .026, .004));
    grava('inchado_corpo', p, [[-.42, .2, -.4], [.42, 1.12, .52]]);

    p = new Peca(.0125); p.u(PE2, .03, el([0, .085, .01], [.092, .095, .1]), el([0, .03, .045], [.085, .055, .075])); p.u(PE, .02, el([0, -.03, .02], [.1, .04, .09])); p.espelho(PE2, .012, cap([.015, .125, .1], [.07, .112, .085], .016, .013), el([.098, .08, 0], [.022, .035, .025]));
    orbita(p, [.038, .093, .1], .027, OLHO, .4, .7); p.tira(VAZIO, .006, cx([0, .015, .115], [.05, .014, .03], .01));
    p.espelho(DENTE, 0, cap([.035, .005, .115], [.04, .06, .125], .012, .003)); p.u(PE, .012, el([0, .065, .115], [.02, .018, .018])); p.tira(BR, .003, cap([.03, .185, .03], [-.03, .165, -.03], .008)); p.u(FERRUGEM, 0, anel([.11, .045, 0], .02, .02, .007, [1.57, 0, 0]));
    grava('inchado_cabeca', p, [[-.15, -.1, -.13], [.16, .22, .19]]);

    p = new Peca(.0145); p.u(PE, .03, cap([0, 0, 0], [.07, -.2, .02], .08, .068), cap([.07, -.2, .02], [.03, -.31, .15], .068, .058)); p.u(COURO, 0, anel([.042, -.28, .11], .064, .064, .02, [1.05, 0, 0])); mao(p, PE2, [.02, -.335, .21], .016);
    p.u(MADEIRA, .006, cap([.02, -.5, .19], [.02, .12, .33], .026, .036)); p.u(M('#7b7682', 0, 0, { sujo: 1 }), .02, el([.02, .2, .35], [.105, .125, .1])); p.u(FERRO, 0, anel([.02, .13, .333], .085, .085, .018, [.2, 0, 0])); for (let i = 0; i < 6; i++) { const a = i * 1.05; p.u(ACO, 0, cap([.02 + .08 * cos(a), .21, .35 + .08 * sin(a)], [.02 + .165 * cos(a), .235, .35 + .16 * sin(a)], .022, .003)); }
    grava('inchado_braco', p, [[-.18, -.55, -.11], [.22, .37, .56]]);
    p = new Peca(.0145); p.u(PE, .03, cap([0, 0, 0], [-.07, -.2, .02], .08, .068), cap([-.07, -.2, .02], [-.04, -.33, .14], .068, .058)); p.u(COURO, 0, anel([-.05, -.29, .1], .064, .064, .02, [.95, 0, 0])); p.u(PE2, .02, el([-.035, -.36, .175], [.06, .05, .06])); for (let i = 0; i < 4; i++) p.u(PE2, .008, cap([-.08 + i * .03, -.375, .21], [-.082 + i * .031, -.43, .235], .017, .013)); 
    grava('inchado_bracoe', p, [[-.19, -.48, -.11], [.1, .11, .28]]);
    p = new Peca(.0145); p.u(PE, .02, cap([0, .02, 0], [0, -.13, .01], .105, .085)); grava('inchado_coxa', p, [[-.14, -.25, -.14], [.14, .15, .14]]);
    p = new Peca(.0145); p.u(PE, .02, cap([0, .01, 0], [0, -.09, 0], .083, .07)); p.u(PE2, .02, el([0, -.135, .05], [.078, .045, .12])); for (const x of [-.045, 0, .045]) p.u(OSSO, 0, el([x, -.135, .165], [.018, .017, .02])); p.u(FERRUGEM, 0, anel([0, -.07, 0], .078, .078, .018)); grava('inchado_canela', p, [[-.12, -.2, -.12], [.12, .11, .22]]);
  },

  fantasma() {
    // Só pano, mãos e dois olhos: embaixo o manto se desfaz em fiapos
    let p = new Peca(.0155); const V = { ...P('#9cc4d8', .7), luz: .22 }, V2 = { ...P('#c4e2ea', .3), luz: .28 }, V3 = { ...P('#6f9fbd', 1), luz: .2 }, AZ = M('#6fe8ff', 0, 1);
    p.u(V, 0, torno([0, .10, 0], [[.30, 0], [.25, .2], [.17, .45], [.19, .66], [.11, .80]], { n: 8, amp: .11, zf: .85, rasgo: .2 })); p.u(V2, .05, el([0, .78, -.03], [.2, .13, .14]));
    p.u(V2, .012, torno([0, .62, -.01], [[.25, 0], [.225, .1], [.13, .25]], { n: 11, amp: .06, zf: .92, rasgo: .07, oco: .015 }));
    for (let i = 0; i < 9; i++) { const a = i * .7 + .2, r = .2 + .05 * H(i, 1, 2); p.u(V3, .03, cap([r * cos(a), .26, r * .85 * sin(a)], [(r + .1) * cos(a + .3), .03 + .08 * H(i, 2, 2), (r + .08) * sin(a + .3) - .06], .035, .004)); }
    p.u(V3, .01, pano([[.88, .1, -.13], [.5, .2, -.25], [.12, .24, -.42]], .013, { n: 4, amp: .05, rasgo: .16 }));
    p.u(M('#8fa0ae', .7), 0, anel([0, .52, 0], .19, .165, .016, [.1, 0, .08])); for (let i = 0; i < 5; i++) p.u(M('#8fa0ae', .7), 0, anel([.1 + .012 * i, .49 - i * .052, .17 + .008 * i], .02, .03, .009, i & 1 ? [1.57, 0, 0] : [1.57, 1.57, 0]));
    p.u(AZ, 0, el([0, .72, .155], [.03, .04, .02])); 
    grava('fantasma_corpo', p, [[-.46, -.02, -.52], [.46, 1.0, .42]]);
    p = new Peca(.0125); const CARA = { ...M('#e6f4f4', 0, 0, { sujo: .5 }), luz: .22 };
    p.u(V3, .03, el([0, .16, -.045], [.115, .13, .10])); for (let i = 0; i < 15; i++) { const a = i / 14 * PI * 1.3 - .15 * PI, q = H(i, 4, 4), r1 = .085, r2 = .19 + .06 * q, x = cos(a), y = sin(a); p.u(i % 3 ? V : V2, .022, cap([x * r1, .16 + y * .1, -.04], [x * (r2 - .03), .18 + y * r2 * .85, -.13], .034, .023), cap([x * (r2 - .03), .18 + y * r2 * .85, -.13], [x * r2 + .04 * sin(i * 2.1), .24 + y * (r2 + .03), -.235 - .05 * q], .023, .004)); }
    p.u(CARA, .025, el([0, .15, .035], [.083, .092, .075]), el([0, .03, .045], [.056, .10, .052])); p.espelho(CARA, .015, el([.056, .105, .07], [.022, .018, .024])); p.u(CARA, .01, cap([0, .13, .1], [0, .105, .112], .01, .012)); p.espelho(CARA, .01, cap([.016, .205, .095], [.074, .178, .08], .013, .009));
    orbita(p, [.036, .155, .104], .031, AZ, -.45, 1.1); p.u(CARA, .02, el([0, -.01, .05], [.052, .085, .055])); p.tira(VAZIO, .006, el([0, .018, .105], [.034, .062, .07])); p.u(AZ, 0, el([0, .01, .055], [.018, .03, .012]));
    grava('fantasma_cabeca', p, [[-.32, -.12, -.34], [.32, .56, .2]]);
    for (const s of [1, -1]) { p = new Peca(.0125); p.u(V, .02, cap([0, 0, 0], [s * .05, -.1, .14], .065, .075), cap([s * .05, -.1, .14], [s * .03, -.06, .24], .075, .07)); for (let i = 0; i < 4; i++) p.u(V3, .02, cap([s * .05 + (i - 1.5) * .03, -.14, .15 + i * .02], [s * .06 + (i - 1.5) * .045, -.3 - .06 * H(i, s + 1, 1), .1 + i * .02], .03, .004));
      p.tira(VAZIO, .01, el([s * .03, -.055, .3], [.045, .045, .04])); p.u(OSSO, .01, el([s * .03, -.05, .31], [.032, .028, .045])); for (let i = 0; i < 4; i++) { const x = s * .03 + (i - 1.5) * .022; p.u(OSSO, .004, cap([x, -.045, .34], [x * 1.1, -.03, .41], .011, .009), cap([x * 1.1, -.03, .41], [x * 1.15, -.075, .47], .009, .002)); }
      grava('fantasma_braco' + (s > 0 ? '' : 'e'), p, [[-.2, -.42, -.09], [.2, .1, .5]]); }
  },

  bruxa() {
    let p = new Peca(.0155); const R1 = P('#5b3f72', .55), R2 = P('#7a5596', .15), PELE = M('#9db07a', 0, 0, { sujo: .7 }), CAB = P('#b9b4ac', .5), CORDA = M('#8a7444');
    p.u(R1, 0, torno([0, 0, 0], [[.33, 0], [.25, .26], [.15, .5], [.18, .72], [.10, .86]], { n: 10, amp: .09, zf: .88, rasgo: .11 })); p.u(R2, .05, el([0, .76, -.05], [.185, .13, .14]));
    p.u(R2, .012, torno([0, .62, -.01], [[.25, 0], [.21, .09], [.11, .22]], { n: 9, amp: .07, zf: .92, rasgo: .06, oco: .015 })); p.u(CORDA, .004, anel([0, .5, 0], .165, .148, .017), anel([0, .475, .003], .172, .153, .015));
    // frascos na cintura
    for (const [x, z, c] of [[.13, .11, VERDE], [.04, .165, ROXO], [-.08, .15, FOGO]]) { p.u(c, .004, el([x, .40, z + .02], [.032, .036, .032])); p.u(M('#6f7c86', .3), .004, cap([x, .43, z + .015], [x, .475, z + .005], .016, .014)); }
    caveirinha(p, [-.15, .42, .1], 1.1); p.u(CAB, .01, pano([[.9, .09, -.12], [.6, .12, -.2], [.42, .1, -.22]], .014, { n: 4, amp: .02, rasgo: .08 }));
    grava('bruxa_corpo', p, [[-.42, -.03, -.4], [.42, .98, .4]]);
    p = new Peca(.0125); p.u(PELE, .02, el([0, .09, .02], [.082, .095, .09]), cx([0, .02, .06], [.035, .035, .035], .02)); p.u(PELE, .012, cap([0, .085, .1], [0, .05, .185], .024, .008), el([.0, .0, .1], [.02, .02, .025])); p.espelho(PELE, .012, el([.052, .06, .075], [.026, .02, .025])); p.espelho(PELE, .01, cap([.012, .122, .108], [.066, .142, .08], .013, .009)); orbita(p, [.036, .1, .1], .026, ROXO, .4, .7); p.tira(VAZIO, .005, cx([0, .018, .1], [.034, .009, .02], .004)); p.u(PELE, .015, cap([0, -.01, .07], [0, -.045, .105], .026, .012)); for (const x of [-.018, .012]) p.u(DENTE, 0, cx([x, .02, .1], [.006, .008, .006], .002));
    p.u(CAB, .02, el([0, .12, -.03], [.098, .1, .09])); for (const s of [1, -1]) for (let i = 0; i < 3; i++) p.u(CAB, .015, cap([s * (.08 + i * .008), .12, .02 - i * .04], [s * (.1 + i * .015), -.13 + i * .02, .05 - i * .06], .028, .008));
    // chapéu torto
    p.u(R1, .008, torno([0, .15, 0], [[.262, 0], [.25, .014], [.104, .038], [.09, .1], [.058, .2]], { n: 5, amp: .06, g: [-.14, 0, .06] })); p.u(R1, .03, cap([.01, .33, -.03], [.03, .42, -.08], .052, .034), cap([.03, .42, -.08], [.12, .46, -.15], .034, .02), cap([.12, .46, -.15], [.19, .39, -.17], .02, .005)); p.u(COURO, 0, anel([0, .2, -.005], .098, .098, .017, [-.14, 0, .06])); p.u(OURO, 0, cx([0, .205, .094], [.026, .024, .01], .006, [-.14, 0, 0]));
    grava('bruxa_cabeca', p, [[-.32, -.17, -.32], [.32, .54, .32]]);
    p = new Peca(.0135); p.u(R2, .02, cap([0, 0, 0], [.02, -.16, .1], .06, .068), cap([.02, -.16, .1], [0, -.13, .2], .068, .064)); mao(p, PELE, [0, -.125, .25]);
    p.u(MADEIRA, .02, cap([0, -.6, .27], [.01, -.1, .275], .02), cap([.01, -.1, .275], [-.015, .3, .27], .02, .022), cap([-.015, .3, .27], [.05, .46, .27], .022, .02), cap([.05, .46, .27], [.03, .6, .27], .02, .016), cap([.03, .6, .27], [-.06, .63, .27], .016, .012), cap([-.06, .63, .27], [-.085, .54, .27], .012, .004)); p.u(ROXO, .004, el([-.025, .52, .27], [.042, .052, .042])); p.u(CORDA, 0, anel([.0, .29, .27], .028, .028, .012), anel([.002, .26, .27], .028, .028, .012));
    grava('bruxa_braco', p, [[-.15, -.65, -.09], [.14, .7, .35]]);
    p = new Peca(.013); p.u(R2, .02, cap([0, 0, 0], [-.03, -.12, .11], .06, .066), cap([-.03, -.12, .11], [-.04, -.03, .21], .066, .062)); mao(p, PELE, [-.04, 0, .255]); p.u(ROXO, .01, el([-.04, .075, .265], [.036, .04, .036]), el([-.035, .12, .262], [.018, .035, .018]));
    grava('bruxa_bracoe', p, [[-.14, -.22, -.09], [.08, .19, .35]]);
  },

  dragao() {
    // Dragão de ossos: costelas com brasa roxa dentro, pescoço comprido e cauda de vértebras
    let p = new Peca(.018); const OS = M('#d8caa4', 0, 0, { sujo: .9 }), OE = M('#a8946e', 0, 0, { sujo: 1 }), BR = M('#a04bff', 0, .9);
    p.u(BR, 0, el([0, -.02, .02], [.1, .1, .2])); p.u(OS, .02, cap([0, .09, -.32], [0, .13, .28], .05));
    for (let i = 0; i < 6; i++) p.u(OS, .008, anel([0, -.01, .22 - i * .085], .17 - .012 * abs(i - 1.5), .175 - .012 * abs(i - 1.5), .0195, [1.5, 0, 0])); p.u(OS, .015, cap([0, -.16, .2], [0, -.15, -.1], .026)); p.espelho(OS, .02, el([.1, .11, .12], [.085, .055, .09]), el([.08, .02, -.33], [.07, .06, .06]));
    const V = (k, n, a, b) => a.map((v, i) => mix(v, b[i], k / n)); const pesc = [[0, .13, .28], [0, .25, .42], [0, .33, .55], [0, .35, .68]];
    for (let j = 1; j < pesc.length; j++) { p.u(OE, .02, cap(pesc[j - 1], pesc[j], .035)); for (let k = 0; k < 2; k++) { const q = V(k + .5, 2, pesc[j - 1], pesc[j]); p.u(OS, .012, el(q, [.058, .052, .04], [-.6 + j * .18, 0, 0])); p.u(OS, .006, cap([q[0], q[1] + .04, q[2]], [q[0], q[1] + .125, q[2] - .05], .022, .003)); } }
    const cauda = [[0, .09, -.32], [0, .05, -.5], [.03, .03, -.68], [.08, .06, -.86], [.1, .12, -1.02]]; for (let j = 1; j < cauda.length; j++) { const r = .05 - j * .008; p.u(OE, .02, cap(cauda[j - 1], cauda[j], r * .7, r * .6)); for (let k = 0; k < 2; k++) { const q = V(k + .5, 2, cauda[j - 1], cauda[j]); p.u(OS, .01, el(q, [r, r * .95, .038])); p.u(OS, .005, cap([q[0], q[1] + r * .7, q[2]], [q[0], q[1] + r * 2.4, q[2] - .035], .017, .003)); } } p.u(OS, .01, cap([.1, .12, -1.0], [.12, .16, -1.16], .045, .003));
    for (let i = 0; i < 5; i++) p.u(OS, .006, cap([0, .14 + .01 * i, -.24 + i * .11], [0, .28 + .012 * i, -.31 + i * .11], .028, .003));
    // crânio
    p.u(OS, .03, el([0, .39, .76], [.095, .078, .11])); p.u(OS, .03, cx([0, .365, .92], [.05, .035, .11], .025)); p.u(OS, .02, cap([0, .40, .84], [0, .405, 1.0], .03, .02)); p.u(OS, .012, cx([0, .285, .88], [.045, .016, .12], .014, [.2, 0, 0])); p.espelho(OS, .012, cap([.06, .33, .76], [.04, .295, .8], .02)); p.u(BR, 0, el([0, .325, .86], [.03, .022, .08]));
    for (const s of [1, -1]) { for (let i = 0; i < 5; i++) p.u(DENTE, 0, cap([s * .04, .34, 1.0 - i * .038], [s * .041, .3 - (i ? 0 : .015), 1.0 - i * .038], .0115, .002)); p.u(OE, .012, cap([s * .06, .45, .72], [s * .12, .53, .6], .03, .018), cap([s * .12, .53, .6], [s * .13, .62, .5], .018, .003), cap([s * .08, .39, .7], [s * .15, .4, .6], .022, .003)); }
    p.tira(VAZIO, .01, el([.062, .405, .815], [.032, .026, .036]), el([-.062, .405, .815], [.032, .026, .036]), el([.022, .395, 1.02], [.012, .012, .02]), el([-.022, .395, 1.02], [.012, .012, .02])); p.espelho(BR, 0, el([.06, .405, .812], [.026, .022, .026]));
    // patas encolhidas
    for (const s of [1, -1]) for (const z of [.1, -.3]) { p.u(OS, .012, cap([s * .1, -.04, z], [s * .16, -.17, z - .02], .028, .022), cap([s * .16, -.17, z - .02], [s * .13, -.24, z + .1], .022, .018)); for (const a of [-.4, 0, .4]) p.u(OE, .004, cap([s * .13, -.24, z + .1], [s * .13 + .06 * sin(a), -.3, z + .1 + .06 * cos(a)], .014, .002)); }
    grava('dragao_corpo', p, [[-.3, -.36, -1.22], [.3, .72, 1.12]]);
    // asa: braço e dedos de osso, pele rasgada entre eles
    p = new Peca(.0165); const PL = { ...P('#5a3d74', .35), luz: .12 }, om = [0, 0, 0], co = [.32, .13, -.03], pu = [.62, .17, .10], D = [[1.12, .1, .02], [1.0, .06, -.32], [.74, .03, -.52], [.40, .02, -.52]];
    p.u(OS, .012, cap(om, co, .036, .028), cap(co, pu, .028, .023), el(co, [.042, .04, .04]), el(pu, [.034, .034, .034]), cap(pu, [.66, .23, .2], .02, .003)); for (const d of D) p.u(OS, .008, cap(d === D[3] ? co : pu, d, .018, .006));
    p.u(PL, .004, (x, y, z) => { // polígono da pele, com a barra recortada entre os dedos
      const B = [[0, .02], [.32, -.03], [.62, .1], [1.12, .02], [.98, -.16], [1.0, -.32], [.82, -.34], [.74, -.52], [.56, -.42], [.40, -.52], [.24, -.34], [.04, -.34]]; let d = 9, dentro = false;
      for (let i = 0, j = B.length - 1; i < B.length; j = i++) { const [ax, az] = B[i], [bx, bz] = B[j], ex = bx - ax, ez = bz - az, t = clamp(((x - ax) * ex + (z - az) * ez) / (ex * ex + ez * ez), 0, 1); d = min(d, hypot(x - ax - ex * t, z - az - ez * t)); if ((az > z) !== (bz > z) && x < (bx - ax) * (z - az) / (bz - az) + ax) dentro = !dentro; }
      const alt = .17 * min(1, x / .55) - .1 * max(0, x - .6) - .16 * abs(min(z, 0)) * 1.1 - .02, buraco = min(hypot(x - .52, z + .24) - .045, hypot(x - .82, z + .16) - .035, hypot(x - .26, z + .2) - .03);
      return max((dentro ? -d : d) * .8, abs(y - alt) * .8 - .0125, -buraco * .8); });
    grava('dragao_asa', p, [[-.1, -.16, -.62], [1.22, .32, .28]]);
  },
};
// ================= TORRES =================
const tinge = (m, k) => ({ ...m, c: m.c.map(v => clamp(v * k, 0, 1)) });
const mad = i => tinge(M('#94683f', 0, 0, { sujo: .8 }), .72 + .55 * H(i, 3, 7));
const BRONZE = M('#b98a3a', .85, 0, { sujo: .9 }), CARVAO = M('#1d1614', 0, .06), BRASA = M('#ff5a12', 0, .8), BRASA2 = M('#c22c08', 0, .5), CORDA2 = M('#a58a58'), CERA = M('#d8cba4');
// Parede redonda de pedra em fiadas: junta funda, cada bloco com saliência e tom próprios
const bloco = (x, y, z, y0, hc, n) => { const k = floor((y - y0) / hc), u = (atan2(z, x) / (2 * PI) + 1) * n + (k & 1) * .5 + H(k, 5, 1) * .3, i = floor(u); return [k, ((i % n) + n) % n, u - i, (y - y0) / hc - k]; };
const pedraria = (p, y0, y1, r0, r1, { n = 9, hc = .19, cor = '#aeaab4' } = {}) => {
  const f = (x, y, z) => { const R = mix(r0, r1, clamp((y - y0) / (y1 - y0), 0, 1)), raio = hypot(x, z), fora = max(raio - R - .03, y0 - y, y - y1); if (fora > .08) return fora * .75;
    const [k, i, fu, fv] = bloco(x, y, z, y0, hc, n), e = min(min(fu, 1 - fu) * 2 * PI * R / n, min(fv, 1 - fv) * hc), t = clamp(e / .036, 0, 1); return max(raio - (R - .042 + .042 * t * (2 - t) + .026 * H(i, k, 9)), y0 - y, y - y1) * .7; };
  const m = M(cor, 0, 0, { sujo: .8 }); m.tom = (x, y, z) => { const [k, i] = bloco(x, y, z, y0, hc, n); return .72 + .5 * H(i, k, 4); }; p.u(m, 0, f); return p;
};
const roda = (n, f, a0 = 0) => { for (let i = 0; i < n; i++) { const a = a0 + i / n * 2 * PI; f(cos(a), sin(a), PI / 2 - a, i); } };
const merloes = (p, y, R, n, h, m = '#a09ca6') => roda(n, (c, s, g, i) => p.u(tinge(M(m, 0, 0, { sujo: .8 }), .8 + .4 * H(i, 2, 2)), 0, cx([R * c, y + h / 2, R * s], [PI * R / n * .62, h / 2 + .01 * H(i, 8, 1), .055], .018, [0, g, 0])), PI / n);
const bandeira = (p, [x, y, z], alto, cor = '#c8371f') => {
  p.u(mad(4), 0, cap([x, y, z], [x, y + alto, z], .02, .016)); p.u(OURO, 0, el([x, y + alto + .02, z], [.032, .04, .032]));
  const t = y + alto - .13, pn = P(cor); pn.solta = X => -clamp((X - x) / .34, .001, 1);
  p.u(pn, 0, (X, Y, Z) => { const q = (X - x) / .36; return max((abs(Z - z - .02 * sin(q * 7)) - .014) * .8, -q * .36, (X - x - .36 + .12 * (1 - min(abs(Y - t) / .1, 1))) * .7, (abs(Y - t) - .105 + .025 * q) * .9); });
};
const estandarte = (p, y0, y1, z0, z1, w, cor = '#b32c1c') => { p.u(mad(2), 0, cap([-w - .04, y0 + .015, z0 + .005], [w + .04, y0 + .015, z0 + .005], .02)); p.u(P(cor), 0, pano([[y0, w, z0 + .02], [y1, w, z1 + .035]], .011, { n: 2, amp: .015, rasgo: .06 })); const ym = mix(y0, y1, .42), zm = mix(z0, z1, .42) + .045; p.u(OURO, .012, el([0, ym - .02, zm], [.045, .055, .018]), cap([0, ym, zm], [0, ym + .1, zm], .03, .004), cap([-.025, ym - .02, zm], [-.055, ym + .05, zm], .02, .004), cap([.025, ym - .02, zm], [.055, ym + .05, zm], .02, .004)); };
const vela = (p, [x, y, z], h) => { p.u(CERA, .006, cap([x, y, z], [x, y + h, z], .034, .028)); p.u(ROXO, 0, el([x, y + h + .055, z], [.02, .042, .02])); };
const cristal = (p, [x, y, z], [X, Y, Z], r) => p.u(M('#9a55f0', .2, .55), 0, cap([x, y, z], [X, Y, Z], r, .004));

const TORRES = {
  arqueiros(n) {
    let p = new Peca(.022, .004); const h = 1.25 + n * .18;
    if (n < 2) {
      const pe = n ? .55 : 0; if (n) { pedraria(p, 0, .6, .5, .44); p.u(M('#a8a4ae'), .01, cil([0, .61, 0], .47, .035, .015)); }
      for (const x of [-1, 1]) for (const z of [-1, 1]) p.u(mad(x * 2 + z + 9), 0, cap([x * (n ? .35 : .43), pe, z * (n ? .35 : .43)], [x * .33, h + .02, z * .33], .055, .048));
      for (let l = 0; l < 4; l++) { const g = l * PI / 2, q = (a, y, b) => [a * cos(g) + b * sin(g), y, -a * sin(g) + b * cos(g)], b = n ? .7 : .22, t = h - .12, w = n ? .33 : .38; p.u(mad(l + 20), 0, cap(q(-w, b, w), q(.33, t, .34), .028), cap(q(w, b, w + .02), q(-.33, t, .36), .028)); p.u(CORDA2, 0, el(q(0, (b + t) / 2, w), [.045, .05, .045])); }
      for (let k = 0; k < 6; k++) p.u(mad(k), 0, cx([-.40 + k * .16, h, 0], [.074, .036, .5 + .02 * H(k, 1, 1)], .012));
      for (let l = 0; l < 4; l++) { const g = l * PI / 2, q = (a, y, b) => [a * cos(g) + b * sin(g), y, -a * sin(g) + b * cos(g)]; for (let k = 0; k < 6; k++) { const a = -.45 + k * .165, t = h + .22 + .07 * H(k, l, 3); p.u(mad(k * 5 + l), .004, cap(q(a, h - .08, .47), q(a, t, .485), .043), cap(q(a, t, .485), q(a, t + .1, .487), .04, .004)); } p.u(n ? FERRO : CORDA2, 0, cap(q(-.47, h + .12, .53), q(.47, h + .12, .53), .02)); }
      if (n) { const e = [1.5, 0, 0]; for (const x of [-.22, .22]) { p.u(M('#3f78a8', 0, 0, { sujo: .9 }), 0, cil([x, h + .1, .555], .15, .02, .012, e)); p.u(ACO, 0, anel([x, h + .1, .555], .145, .145, .018, e), el([x, h + .1, .585], [.045, .045, .03])); } bandeira(p, [-.44, h, -.44], 1.05); }
    } else {
      pedraria(p, 0, h - .16, .5, .39); p.u(M('#a8a4ae', 0, 0, { sujo: .8 }), .02, torno([0, h - .26, 0], [[.38, 0], [.53, .17], [.53, .27]])); p.u(OURO, 0, anel([0, h - .06, 0], .535, .535, .02), anel([0, .3, 0], .505, .505, .018)); rebites(p, OURO, [0, h - .06, 0], .55, .55, 16, [0, 0, 0], .018);
      merloes(p, h, .47, 9, .25); p.tira(CARVAO, .004, el([0, h + .16, 0], [.41, .17, .41])); estandarte(p, h - .12, .5, .53, .47, .15); for (const x of [-1, 1]) bandeira(p, [x * .38, h, -.3], 1.05); p.tira(VAZIO, .01, cx([.3, .75, .34], [.03, .1, .1], .02, [0, .72, 0]), cx([-.3, .75, .34], [.03, .1, .1], .02, [0, -.72, 0]));
    }
    grava('arqueiros_' + n, p, [[-.72, -.02, -.72], [.82, h + 1.2, .72]]);

    p = new Peca(.0165); const C = P(['#5b8a50', '#3f7fa8', '#e0d5ae'][n]), C2 = tinge(C, .72), PELE = M('#dca47e'), ARCO = n === 2 ? OURO : n ? ACO : mad(3);
    p.u(C2, 0, torno([0, 0, 0], [[.19, 0], [.15, .2], [.125, .38], [.09, .47]], { n: 7, amp: .06, zf: .9 })); p.u(C, .015, torno([0, .28, 0], [[.185, 0], [.16, .1], [.08, .2]], { n: 8, amp: .06, zf: .95, rasgo: .03 })); p.u(COURO, 0, anel([0, .25, 0], .15, .137, .017));
    p.u(C, .02, torno([0, .43, -.01], [[.115, 0], [.13, .1], [.1, .2], [0, .28]], { zf: 1.08 }), cap([0, .66, -.06], [0, .64, -.17], .04, .008)); p.tira(C2, .01, el([0, .53, .13], [.078, .085, .085])); p.u(PELE, .01, el([0, .53, .05], [.066, .07, .055]), el([0, .52, .108], [.014, .018, .016])); p.espelho(VAZIO, 0, el([.027, .545, .1], [.011, .013, .01]));
    if (n) { p.u(n === 2 ? OURO : ACO, 0, anel([0, .6, .0], .118, .128, .017, [-.2, 0, 0])); p.u(n === 2 ? FOGO : ACO, 0, el([0, .625, .128], [.022, .028, .016])); }
    p.u(C, .015, cap([.13, .42, 0], [.13, .43, .18], .05, .042), cap([.13, .43, .18], [.04, .43, .33], .042, .034), cap([-.14, .42, 0], [-.2, .42, -.06], .05, .042), cap([-.2, .42, -.06], [-.04, .44, .08], .04, .032)); p.u(COURO, .008, el([.02, .43, .36], [.038, .042, .038]), el([-.01, .44, .1], [.036, .036, .036]));
    const pt = i => { const y = -.36 + i * .09; return [.02, .43 + y, .38 - 1.15 * y * y + (abs(y) > .33 ? .03 : 0)]; }; for (let i = 0; i < 8; i++) p.u(ARCO, .006, cap(pt(i), pt(i + 1), .013 + .011 * sin((i + .3) / 8 * PI), .013 + .011 * sin((i + 1) / 8 * PI))); p.u(CERA, 0, cap(pt(0), [0, .44, .1], .0065), cap(pt(8), [0, .44, .1], .0065));
    p.u(mad(6), 0, cap([0, .44, .1], [.01, .44, .52], .009)); p.u(n === 2 ? FOGO : ACO, 0, cap([.01, .44, .5], [.01, .44, .6], .024, .003)); p.u(COURO, 0, cap([-.05, .28, -.15], [.07, .52, -.17], .042)); for (let i = 0; i < 3; i++) p.u(M('#d8432c'), 0, cap([.06 + i * .02, .55, -.18 + i * .012], [.09 + i * .02, .63, -.19 + i * .012], .015, .01));
    grava('arqueiros_peca_' + n, p, [[-.32, -.02, -.32], [.32, .88, .68]]);
  },
  braseiro(n) {
    const p = new Peca(.021, .004), y = .95 + n * .15, FE = { ...tinge(FERRO, n === 2 ? .8 : .7), luz: .06 }, BORDA = { ...(n === 2 ? OURO : FERRO), luz: .06 };
    pedraria(p, 0, .17, .52, .5, { n: 10, hc: .17 }); pedraria(p, .16, y - .02, .43, .33, { n: 9 }); p.u(M('#a8a4ae'), .015, cil([0, y - .01, 0], .37, .04, .015));
    p.u(FE, .01, torno([0, y, 0], [[.2, 0], [.38, .12], [.49, .3], [.5, .36]])); p.tira(CARVAO, .01, el([0, y + .42, 0], [.42, .24, .42])); p.u(BORDA, 0, anel([0, y + .345, 0], .49, .49, .032), anel([0, y + .12, 0], .4, .4, .018)); rebites(p, n === 2 ? OURO : ACO, [0, y + .24, 0], .478, .478, 14, [0, 0, 0], .021);
    for (let i = 0; i < 44; i++) { const a = i * 2.4, r = .38 * sqrt((i + .5) / 44); p.u([BRASA, CARVAO, BRASA2, BRASA, CARVAO][i % 5], .004, cx([r * cos(a), y + .25 + .05 * H(i, 1, 5) + .06 * (1 - r / .36), r * sin(a)], [.03 + .035 * H(i, 4, 1), .03, .025 + .03 * H(i, 5, 1)], .012, [H(i, 2, 2) * 1.2 - .6, i * 1.3, H(i, 3, 2) * 1.2 - .6])); }
    if (n === 0) roda(3, (c, s) => p.u(FERRO, .006, cap([.36 * c, y - .3, .36 * s], [.5 * c, y + .3, .5 * s], .026)), .5);
    if (n >= 1) { const G = n === 2 ? OURO : ACO, q = n === 2 ? 6 : 8; roda(q, (c, s) => p.u(G, .012, cap([.47 * c, y + .22, .47 * s], [.61 * c, y + .36, .61 * s], .042, .034), cap([.61 * c, y + .36, .61 * s], [.58 * c, y + (n === 2 ? .68 : .56), .58 * s], .034, .004)), PI / q); roda(n === 2 ? 5 : 3, (c, s) => { caveirinha(p, [.40 * c, y - .13, .40 * s], 1.6); }, PI / 2); }
    if (n === 2) { estandarte(p, y - .24, .2, .385, .47, .13); p.u(OURO, 0, anel([0, .52, 0], .425, .425, .02), anel([0, .17, 0], .515, .515, .02)); for (const x of [-1, 1]) { p.u(FERRO, .01, cap([x * .45, .1, .28], [x * .52, .62, .32], .024)); p.u(tinge(FERRO, .8), 0, cil([x * .52, .66, .32], .08, .04, .02)); p.u(BRASA, 0, el([x * .52, .71, .32], [.06, .04, .06])); } }
    if (n === 1) for (let i = 0; i < 4; i++) { const a = PI / 4 + i * PI / 2; for (let k = 0; k < 5; k++) p.u(FERRO, 0, anel([.43 * cos(a), y - .06 - k * .075, .43 * sin(a)], .026, .036, .011, k & 1 ? [1.57, a, 0] : [1.57, a + 1.57, 0])); }
    grava('braseiro_' + n, p, [[-.72, -.02, -.72], [.72, y + .78, .72]]);
  },
  sino(n) {
    let p = new Peca(.021, .004); const h = 1.5 + n * .12, V = n === 2 ? tinge(M('#5a4a6a', 0, 0, { sujo: .8 }), 1.1) : mad(5);
    pedraria(p, 0, .2, .57, .55, { n: 10, hc: .2, cor: '#a39db0' }); pedraria(p, .19, .38, .47, .45, { n: 10, hc: .19, cor: '#aea8ba' });
    for (const s of [-1, 1]) {
      if (n < 2) { p.u(mad(s + 3), 0, cap([s * .46, .3, .0], [s * .41, h + .22, 0], .072, .06)); p.u(mad(s + 8), 0, cap([s * .43, h - .28, 0], [s * .14, h + .2, 0], .035), cap([s * .46, .34, .28], [s * .43, .95, .03], .038), cap([s * .46, .34, -.28], [s * .43, .95, -.03], .038)); }
      else { for (let k = 0; k < 8; k++) p.u(tinge(V, .8 + .5 * H(k, s + 2, 1)), 0, cx([s * (.45 - k * .005), .46 + k * .2, 0], [.095 + .012 * (k & 1), .096, .11 + .012 * (k & 1)], .02)); p.u(OURO, 0, cx([s * .44, .62, 0], [.115, .025, .13], .01), cx([s * .42, h - .06, 0], [.115, .025, .13], .01)); }
      if (n === 1) for (const q of [.62, 1.0, h - .02]) p.u(FERRO, 0, cil([s * (.46 - (q - .3) * .035), q, 0], .083, .03, .008));
      p.u(n === 2 ? OURO : n ? FERRO : mad(7), .02, cap([s * .56, h + .26, 0], [s * .68, h + .34, 0], .06, .05), cap([s * .68, h + .34, 0], [s * (n === 2 ? .66 : .71), h + (n === 2 ? .72 : .5), 0], .05, .005));
    }
    p.u(n === 2 ? V : mad(11), 0, cx([0, h + .26, 0], [.6, .07, .085], .02)); p.u(n ? (n === 2 ? OURO : FERRO) : CORDA2, 0, cx([0, h + .26, 0], [.05, .082, .1], .012), cx([.3, h + .26, 0], [.025, .078, .094], .008), cx([-.3, h + .26, 0], [.025, .078, .094], .008));
    caveirinha(p, [0, h + .3, .12], n === 2 ? 2.4 : 1.9);
    if (n) { for (const [x, z, a] of [[.24, .36, .1], [-.26, .35, .15], [-.38, .22, .07], [.38, .24, .13]]) vela(p, [x, .37, z], a); }
    if (n === 2) { roda(5, (c, s, g, i) => { cristal(p, [.5 * c, .12, .5 * s], [.64 * c, .55 + .15 * H(i, 1, 1), .64 * s], .07); cristal(p, [.53 * c + .07 * s, .12, .53 * s - .07 * c], [.68 * c + .16 * s, .38, .68 * s - .16 * c], .045); }, PI / 5); }
    grava('sino_' + n, p, [[-.84, -.02, -.84], [.84, h + .85, .84]]);

    const b = new Peca(.0175, .0045), S = [BRONZE, M('#6d7a78', .85, 0, { sujo: .8 }), OURO][n]; b.u(S, 0, torno([0, -.64, 0], [[.35, 0], [.315, .06], [.245, .2], [.21, .38], [.14, .5], [0, .555]])); b.tira(VAZIO, .01, el([0, -.66, 0], [.29, .3, .29])); b.u(tinge(S, .75), 0, anel([0, -.6, 0], .345, .345, .026), anel([0, -.3, 0], .232, .232, .016), anel([0, -.52, 0], .29, .29, .012)); b.u(FERRO, .01, cap([0, -.4, 0], [0, -.64, 0], .022), el([0, -.67, 0], [.065, .07, .065])); b.u(S, .012, anel([0, -.05, 0], .05, .065, .022, [1.57, 0, 0]));
    roda(n === 0 ? 5 : 8, (c, s, g, i) => { const R = .268; b.u(ROXO, 0, cx([R * c, -.41, R * s], [.012, .05, .02], .005, [0, g, 0]), cx([(R + .002) * c, -.41 + (i % 3 - 1) * .025, (R + .002) * s], [.03, .01, .02], .004, [0, g, .5 * (i % 2 ? 1 : -1)])); }, PI / 2);
    grava('sino_peca_' + n, b, [[-.42, -.78, -.42], [.42, .06, .42]]);
  },
  balista(n) {
    let p = new Peca(.021, .004); const y = .88 + n * .2;
    pedraria(p, 0, .2, .55, .53, { n: 10, hc: .2 }); pedraria(p, .19, y - .05, .5, .42); p.u(M('#a8a4ae', 0, 0, { sujo: .8 }), .02, torno([0, y - .2, 0], [[.4, 0], [.53, .13], [.53, .2]]));
    const deck = cil([0, y + .012, 0], .47, .03, .01); for (let k = 0; k < 7; k++) { const c = cx([-.42 + k * .14, y + .012, 0], [.065, .034, .5], .01); p.u(mad(k + 30), 0, (a, b, d) => max(deck(a, b, d), c(a, b, d))); }
    p.u(n === 2 ? OURO : FERRO, 0, anel([0, y - .02, 0], .535, .535, n === 2 ? .028 : .02)); rebites(p, n === 2 ? OURO : ACO, [0, y - .02, 0], .553, .553, 16, [0, 0, 0], .018); p.tira(VAZIO, .012, cx([0, .42, .5], [.09, .15, .12], .06)); p.u(mad(12), 0, cx([0, .4, .43], [.085, .17, .02], .01)); p.u(FERRO, 0, cx([0, .46, .455], [.085, .014, .008], .004), cx([0, .33, .455], [.085, .014, .008], .004));
    if (n) merloes(p, y + .02, .5, 9, n === 2 ? .15 : .12); if (n === 1) bandeira(p, [-.4, y, -.36], .95); if (n === 2) { for (const x of [-1, 1]) bandeira(p, [x * .4, y, -.36], .95); estandarte(p, y - .06, .62, .545, .5, .14); p.u(OURO, 0, anel([0, .2, 0], .53, .53, .02)); }
    for (let i = 0; i < 4; i++) { p.u(mad(i + 40), 0, cap([.48 + .03 * i, .02, .3 - i * .055], [.42 + .02 * i, .62, .2 - i * .05], .018)); p.u(ACO, 0, cap([.42 + .02 * i, .6, .2 - i * .05], [.407 + .02 * i, .73, .18 - i * .05], .032, .003)); }
    grava('balista_' + n, p, [[-.72, -.02, -.72], [.82, y + (n ? 1.12 : .3), .72]]);

    p = new Peca(.0185, .003); const G = [mad(3), ACO, OURO][n], K = n === 2 ? M('#6d2418') : mad(1);
    p.u(FERRO, .01, cil([0, .04, 0], .15, .04, .015), cap([0, .04, 0], [0, .24, 0], .06, .05)); p.u(K, 0, cx([0, .29, .02], [.07, .055, .55], .02)); p.u(mad(9), 0, cx([0, .345, .05], [.028, .012, .5], .006)); p.u(n === 2 ? OURO : FERRO, 0, cx([0, .29, .42], [.1, .075, .05], .015), cx([0, .29, -.3], [.08, .066, .03], .01), cx([0, .29, .12], [.08, .064, .02], .01));
    const lado = (yy, e) => { for (const s of [-1, 1]) { const a = [s * .08, yy, .42], b = [s * .36 * e, yy + .01, .40], c = [s * .60 * e, yy + .015, .22]; p.u(G, .012, cap(a, b, .056, .046), cap(b, c, .046, .026)); p.u(n === 2 ? OURO : FERRO, 0, el([s * .2 * e, yy, .415], [.03, .064, .064])); p.u(CERA, 0, cap(c, [s * .02, .36, -.14], .011)); } };
    lado(.30, 1); if (n === 2) lado(.42, .82); p.u(CORDA2, 0, el([.0, .36, -.14], [.04, .03, .03]));
    p.u(mad(6), 0, cap([0, .385, -.14], [0, .385, .66], .02)); p.u(n === 2 ? FOGO : ACO, 0, lamina([0, .385, .6], [0, .385, .86], .07, .035, { ponta: .75, lado: [1, 0, 0] })); for (const s of [-1, 1]) { p.u(M('#c8371f'), 0, cx([s * .03, .39, -.05], [.03, .008, .06], .004)); p.u(mad(15), 0, cil([s * .12, .29, -.42], .085, .018, .008, [0, 0, 1.57])); for (let i = 0; i < 4; i++) p.u(FERRO, 0, cap([s * .13, .29, -.42], [s * .13, .29 + .12 * cos(i * PI / 2 + .4), -.42 + .12 * sin(i * PI / 2 + .4)], .014)); }
    if (n) caveirinha(p, [0, .31, .49], n === 2 ? 2 : 1.5);
    grava('balista_peca_' + n, p, [[-.72, -.02, -.66], [.72, .62, .92]]);
  },
  obelisco(n) {
    let p = new Peca(.021, .004); const h = 1.5 + n * .16, AZ = M('#3fc4ff', 0, .95), ES = M(['#6b6880', '#565a78', '#454a6e'][n], .1, 0, { sujo: .8 }), G = [FERRO, ACO, OURO][n];
    pedraria(p, 0, .2, .56, .54, { n: 10, hc: .2 }); pedraria(p, .19, .36, .46, .44, { n: 9, hc: .17 });
    // agulha de quatro lados, que afina para cima e tem a ponta partida em garras
    const lado = y => mix(.27, .165, clamp((y - .34) / (h - .34), 0, 1)); p.u(ES, .01, (x, y, z) => { const w = lado(y), a = abs(x), b = abs(z); return max(max(a, b) - w, (a + b) * .7071 - w * 1.22, .3 - y, y - h) * .92; });
    p.u(G, 0, cx([0, .42, 0], [.3, .05, .3], .02)); if (n) p.u(G, 0, cx([0, h * .62, 0], [lado(h * .62) + .025, .032, lado(h * .62) + .025], .012));
    for (let l = 0; l < 4; l++) { const g = l * PI / 2, q = (a, y, b) => [a * cos(g) + b * sin(g), y, -a * sin(g) + b * cos(g)];
      // runas acesas em cada face
      for (let k = 0; k < 4 + n; k++) { const y = .58 + k * .17; if (y > h - .14 || (n && abs(y - h * .62) < .07)) continue; const w = lado(y) + .002; p.u(AZ, 0, cap(q(0, y - .05, w), q(0, y + .05, w - .008), .014)); const v = H(k, l, 5); if (v < .4) p.u(AZ, 0, cap(q(-.05, y + .03, w), q(.05, y - .02, w), .012)); else if (v < .7) p.u(AZ, 0, cap(q(-.055, y, w), q(0, y + .05, w - .006), .012), cap(q(.055, y, w), q(0, y + .05, w - .006), .012)); else p.u(AZ, 0, cap(q(-.045, y - .035, w), q(.045, y - .035, w), .012)); }
      // garras que seguram o cristal
      const g2 = g + PI / 4, r = lado(h) * 1.15, c = cos(g2), s = sin(g2); p.u(G, .012, cap([r * c, h - .1, r * s], [.29 * c, h + .16, .29 * s], .05, .036), cap([.29 * c, h + .16, .29 * s], [.2 * c, h + .4 + n * .05, .2 * s], .036, .006)); }
    if (n) roda(4, (c, s) => { p.u(ES, .01, cap([.47 * c, .1, .47 * s], [.45 * c, .62, .45 * s], .07, .045)); p.u(AZ, 0, cap([.45 * c, .6, .45 * s], [.44 * c, .82 + n * .05, .44 * s], .046, .004)); }, PI / 4);
    if (n === 2) { estandarte(p, .98, .5, .22, .29, .11, '#2b5f9e'); p.u(OURO, 0, anel([0, .17, 0], .55, .55, .02)); roda(4, (c, s, g) => { for (let k = 0; k < 5; k++) p.u(OURO, 0, anel([mix(.45, .24, k / 4) * c, .74 + k * .075 - .05 * sin(k / 4 * PI), mix(.45, .24, k / 4) * s], .024, .034, .01, k & 1 ? [1.57, g, 0] : [1.57, g + 1.57, 0])); }, PI / 4); }
    grava('obelisco_' + n, p, [[-.72, -.02, -.72], [.72, h + .56, .72]]);
    // o cristal flutua e gira
    p = new Peca(.0155, .002); const C = M('#58d0ff', .2, .75), C2 = M('#b8f0ff', .1, .95), R = .115 + n * .02, A = .22 + n * .045; const gema = (c, r, a) => (x, y, z) => { x -= c[0]; y -= c[1]; z -= c[2]; let m = 0; for (let i = 0; i < 6; i++) m = max(m, x * cos(i * PI / 3) + z * sin(i * PI / 3)); return (m + abs(y) * r / a - r) * .8; };
    p.u(C, 0, gema([0, 0, 0], R, A)); p.u(C2, 0, gema([0, 0, 0], R * .55, A * 1.12)); for (let i = 0; i < 2 + n; i++) { const a = i / (2 + n) * 2 * PI; p.u(C, 0, gema([.235 * cos(a), .07 * sin(i * 2), .235 * sin(a)], .035, .085)); }
    if (n) p.u(G, 0, anel([0, 0, 0], .2, .2, .013, [.35, 0, .2]));
    grava('obelisco_peca_' + n, p, [[-.32, -A - .08, -.32], [.32, A + .08, .32]]);
  },
  caldeirao(n) {
    const p = new Peca(.021, .004), y = .72 + n * .12, VD = M('#63ff3a', 0, .85), VD2 = M('#2fb52a', 0, .6), FE = { ...tinge(FERRO, .72), luz: .03 }, G = [FERRO, ACO, OURO][n];
    pedraria(p, 0, .18, .55, .53, { n: 10, hc: .18 }); pedraria(p, .17, y - .22, .42, .37, { n: 9 });
    // brasa embaixo da panela
    roda(8, (c, s, g, i) => { p.u(mad(i), 0, cap([.44 * c, y - .2, .44 * s], [.16 * c, y - .1, .16 * s], .045, .04)); p.u(BRASA, .01, el([.3 * c, y - .15, .3 * s], [.05, .035, .05])); }, .2);
    // panela bojuda
    p.u(FE, .01, torno([0, y - .12, 0], [[.18, 0], [.40, .12], [.475, .3], [.43, .47], [.40, .54]])); p.tira(CARVAO, .01, cil([0, y + .46, 0], .36, .12, .02)); p.u(G, 0, anel([0, y + .425, 0], .425, .425, .042)); p.u(FE, 0, anel([0, y + .17, 0], .482, .482, .02)); rebites(p, G, [0, y + .17, 0], .49, .49, 14, [0, 0, 0], .021);
    p.u(VD2, 0, cil([0, y + .365, 0], .375, .025, .01)); for (let i = 0; i < 13; i++) { const a = i * 2.4, r = .31 * sqrt((i + .5) / 13); p.u(i % 3 ? VD : VD2, .012, el([r * cos(a), y + .385 + .01 * (i % 2), r * sin(a)], [.045 + .035 * H(i, 2, 7), .035 + .035 * H(i, 4, 7), .045 + .035 * H(i, 2, 7)])); }
    // ácido que escorre pela borda
    for (const [a, L] of [[1.2, .34], [1.75, .22], [2.5, .3], [.4, .2], [4.4, .3]]) { const c = cos(a), s = sin(a); p.u(VD, .015, cap([.36 * c, y + .4, .36 * s], [.462 * c, y + .43, .462 * s], .05, .045), cap([.468 * c, y + .42, .468 * s], [.49 * c, y + .42 - L, .49 * s], .036, .022), el([.492 * c, y + .41 - L, .492 * s], [.034, .045, .034])); }
    caveirinha(p, [-.02, y + .16, .475], 2.2);
    for (const s of [1, -1]) { p.u(G, .008, el([s * .47, y + .3, 0], [.05, .06, .07])); p.u(G, 0, anel([s * .535, y + .22, 0], .085, .085, .02, [1.57, 0, 0])); }
    if (n) roda(n === 2 ? 4 : 3, (c, s) => p.u(G, .012, cap([.52 * c, .12, .52 * s], [.53 * c, y - .05, .53 * s], .045, .04), cap([.53 * c, y - .05, .53 * s], [.46 * c, y + .12, .46 * s], .04), cap([.5 * c, y + .3, .5 * s], [.56 * c, y + .56, .56 * s], .036, .004)), n === 2 ? PI / 4 : PI / 6);
    // colher e frascos
    p.u(mad(6), 0, cap([-.12, y + .36, -.1], [-.36, y + .86, -.26], .028, .024)); if (n) for (const [x, z, c] of [[.44, .3, VD], [-.42, .33, ROXO], [.52, -.12, FOGO]]) { p.u(c, .004, el([x, .24, z], [.05, .055, .05])); p.u(M('#6f7c86', .3), .004, cap([x, .28, z], [x, .345, z], .024, .02)); }
    if (n === 2) { p.u(OURO, 0, anel([0, .16, 0], .54, .54, .02), anel([0, y + .05, 0], .455, .455, .02)); for (const x of [-1, 1]) bandeira(p, [x * .42, .16, -.4], 1.2 + .1, '#3f8a34'); }
    grava('caldeirao_' + n, p, [[-.72, -.02, -.72], [.86, y + 1.1, .72]]);
  },
};
for (const t in TORRES) for (const n of [0, 1, 2]) TUDO[t + n] = () => TORRES[t](n);
// ================= CASTELO E CÍRCULO DE PEDRA =================
const JANELA = M('#ff9434', 0, .8), PEDRA_M = '#a9a5b0', LAJE = M('#a8a4ae', 0, 0, { sujo: .8 });
// Muro reto de pedra em fiadas, de a até b (no chão), com "esp" de meia espessura
const muro = (p, a, b, y1, esp, { lb = .27, hc = .19, cor = PEDRA_M } = {}) => {
  const T = hypot(b[0] - a[0], b[1] - a[1]), dx = (b[0] - a[0]) / T, dz = (b[1] - a[1]) / T;
  const q = (x, y, z) => { const u = (x - a[0]) * dx + (z - a[1]) * dz, w = -(x - a[0]) * dz + (z - a[1]) * dx, k = floor(y / hc), s = u / lb + (k & 1) * .5 + H(k, 7, 2) * .3, i = floor(s); return [u, w, k, i, s - i, y / hc - k]; };
  const m = M(cor, 0, 0, { sujo: .8 }); m.tom = (x, y, z) => { const [, w, k, i] = q(x, y, z); return .72 + .5 * H(i, k, w > 0 ? 4 : 6); };
  p.u(m, 0, (x, y, z) => { const [u, w, k, i, fu, fv] = q(x, y, z), fora = max(abs(w) - esp, -u, u - T, -y, y - y1); if (fora > .08) return fora * .75; const e = min(min(fu, 1 - fu) * lb, min(fv, 1 - fv) * hc), t = clamp(e / .036, 0, 1); return max(abs(w) - (esp - .042 + .042 * t * (2 - t) + .024 * (H(i, k, 9) - 1)), -u, u - T, -y, y - y1) * .7; });
};
const merlaoReto = (p, a, b, y, n, h) => { const g = -atan2(b[1] - a[1], b[0] - a[0]), T = hypot(b[0] - a[0], b[1] - a[1]); for (let i = 0; i < n; i++) { const t = (i + .5) / n; p.u(tinge(LAJE, .8 + .4 * H(i, 4, n)), 0, cx([mix(a[0], b[0], t), y + h / 2, mix(a[1], b[1], t)], [T / n * .33, h / 2 + .012 * H(i, 1, 3), .06], .02, [0, g, 0])); } };
// Telhado de telhas: cada fiada passa por cima da de baixo
const telhado = (p, y0, y1, R, linhas, cor) => {
  const q = (x, y, z) => { const v = (y - y0) / (y1 - y0) * linhas, k = floor(v), n = max(7, 17 - 2 * k), s = (atan2(z, x) / (2 * PI) + 1) * n + (k & 1) * .5, i = floor(s); return [k, ((i % n) + n) % n, s - i, v - k, n]; };
  const m = M(cor, 0, 0, { sujo: .8 }); m.tom = (x, y, z) => { const [k, i] = q(x, y, z); return .7 + .6 * H(i, k, 5); };
  p.u(m, 0, (x, y, z) => { const r = hypot(x, z), base = R * (1 - (y - y0) / (y1 - y0)), fora = max(r - base - .06, y0 - y, y - y1); if (fora > .1) return fora * .6; const [k, i, fu, fv, n] = q(x, y, z), e = min(fu, 1 - fu) * 2 * PI * max(base, .05) / n; return max((r - base - .045 * (1 - fv) - .014 * H(i, k, 2) + .022 * (1 - clamp(e / .025, 0, 1))) * .55, y0 - y, y - y1); });
};
const janela = (p, a, y, R, w = .05, h = .14) => { const s = sin(a), c = cos(a); p.u(LAJE, .01, cx([s * R, y, c * R], [w + .04, h + .04, .04], .015, [0, a, 0])); p.tira(VAZIO, .004, cx([s * (R + .03), y, c * (R + .03)], [w, h, .075], .03, [0, a, 0])); p.u(JANELA, 0, cx([s * (R - .035), y, c * (R - .035)], [w, h, .02], .01, [0, a, 0])); p.u(FERRO, 0, cap([s * (R + .02), y - h, c * (R + .02)], [s * (R + .02), y + h, c * (R + .02)], .013)); };

// Torre de menagem: é nela que a chama arde
TUDO.forte0 = () => {
  const p = new Peca(.026, .005);
  pedraria(p, 0, .3, .88, .84, { n: 15, cor: PEDRA_M }); pedraria(p, .28, 2.24, .75, .67, { n: 13, cor: PEDRA_M });
  p.u(LAJE, .02, torno([0, 2.16, 0], [[.64, 0], [.86, .24], [.86, .44]])); for (let i = 0; i < 16; i++) { const a = (i + .5) / 16 * 2 * PI; p.u(tinge(LAJE, .85), .01, cx([.78 * cos(a), 2.2, .78 * sin(a)], [.05, .1, .07], .02, [0, PI / 2 - a, 0])); }
  p.u(OURO, 0, anel([0, 2.47, 0], .865, .865, .028)); rebites(p, OURO, [0, 2.54, 0], .865, .865, 20, [0, 0, 0], .022); merloes(p, 2.6, .78, 12, .3);
  const F = { ...tinge(FERRO, .75), luz: .06 }, B = { ...OURO, luz: .06 };
  p.u(F, .01, torno([0, 2.58, 0], [[.3, 0], [.46, .1], [.54, .22]])); p.tira(CARVAO, .01, el([0, 2.86, 0], [.47, .2, .47])); p.u(B, 0, anel([0, 2.8, 0], .53, .53, .034));
  for (let i = 0; i < 46; i++) { const a = i * 2.4, r = .43 * sqrt((i + .5) / 46); p.u([BRASA, CARVAO, BRASA2, BRASA][i % 4], .004, cx([r * cos(a), 2.7 + .05 * H(i, 1, 5) + .06 * (1 - r / .43), r * sin(a)], [.035 + .04 * H(i, 4, 1), .034, .03 + .03 * H(i, 5, 1)], .012, [H(i, 2, 2) * 1.2 - .6, i * 1.3, H(i, 3, 2) * 1.2 - .6])); }
  for (const a of [-.75, .75, -1.75, 1.75]) janela(p, a, 1.78, .69);
  estandarte(p, 2.12, 1.42, .78, .74, .2); for (const x of [-1, 1]) bandeira(p, [x * .66, 2.6, -.4], 1.05);
  grava('forte_0', p, [[-1.0, -.02, -1.0], [1.12, 3.8, 1.0]]);
};
// Torre da frente: o jogo põe duas
TUDO.forte1 = () => {
  const p = new Peca(.025, .005);
  pedraria(p, 0, .24, .6, .57, { n: 11, hc: .24, cor: PEDRA_M }); pedraria(p, .22, 1.8, .5, .43, { n: 9, cor: PEDRA_M });
  p.u(LAJE, .02, torno([0, 1.7, 0], [[.4, 0], [.56, .2], [.56, .34]])); p.u(OURO, 0, anel([0, 1.97, 0], .565, .565, .024));
  telhado(p, 2.03, 2.98, .58, 6, '#8e3a34'); p.u(mad(4), 0, anel([0, 2.04, 0], .57, .57, .03)); bandeira(p, [0, 2.96, 0], .52);
  janela(p, 0, 1.42, .455); janela(p, 1.3, 1.42, .455); janela(p, -1.3, 1.42, .455);
  const e = [1.5, 0, 0]; p.u(M('#b32c1c', 0, 0, { sujo: .9 }), 0, cil([0, .92, .49], .19, .025, .015, e)); p.u(OURO, 0, anel([0, .92, .5], .185, .185, .024, e), el([0, .92, .53], [.06, .06, .035]));
  grava('forte_1', p, [[-.74, -.02, -.74], [.74, 3.56, .74]]);
};
// Muralha com o portão
TUDO.forte2 = () => {
  const p = new Peca(.025, .005);
  for (const s of [-1, 1]) { muro(p, [s * 1.12, .4], [s * .55, -.55], 1.12, .14); merlaoReto(p, [s * 1.0, .2], [s * .62, -.43], 1.12, 3, .2); }
  muro(p, [-.85, .6], [.85, .6], 1.26, .17); merlaoReto(p, [-.8, .7], [-.5, .7], 1.26, 1, .22); merlaoReto(p, [.5, .7], [.8, .7], 1.26, 1, .22);
  muro(p, [-.52, .68], [.52, .68], 1.5, .27); p.u(LAJE, .015, cx([0, 1.5, .68], [.57, .045, .32], .02)); merlaoReto(p, [-.55, .92], [.55, .92], 1.54, 5, .24); merlaoReto(p, [-.55, .44], [.55, .44], 1.54, 5, .24);
  // Aduelas do arco, vão, grade e luz de dentro
  for (let i = 0; i < 9; i++) { const a = PI * (i + .5) / 9; p.u(tinge(LAJE, .85 + .35 * H(i, 2, 8)), 0, cx([.37 * cos(a), .7 + .37 * sin(a), .95], [.075, .058, .05], .015, [0, 0, a])); }
  for (const s of [-1, 1]) for (let k = 0; k < 4; k++) p.u(tinge(LAJE, .8 + .4 * H(k, s + 1, 4)), 0, cx([s * .37, .09 + k * .17, .95], [.08 + .015 * (k & 1), .078, .05], .015));
  p.tira(VAZIO, .004, cx([0, .32, .9], [.29, .4, .2], .01), cil([0, .7, .9], .29, .2, .01, [PI / 2, 0, 0]));
  p.u(M('#ff7a22', 0, .4), 0, (x, y, z) => max(abs(z - .72) - .02, min(max(abs(x) - .28, y - .7), hypot(x, y - .7) - .28), -y) * .9);
  for (let i = -2; i <= 2; i++) { const x = i * .115, t = .7 + sqrt(max(.29 * .29 - x * x, 0)); p.u(FERRO, 0, cap([x, .16, .88], [x, t, .88], .022)); p.u(ACO, 0, cap([x, .17, .88], [x, .07, .88], .03, .004)); }
  for (const y of [.3, .52, .74]) p.u(FERRO, 0, cap([-.27, y, .885], [.27, y, .885], .02));
  p.u(LAJE, 0, cx([0, .02, 1.05], [.4, .045, .12], .015));
  // Brasão da chama e tochas
  p.u(OURO, .01, el([0, 1.2, .955], [.12, .12, .035])); p.u(FOGO, .008, el([0, 1.18, .985], [.05, .055, .02]), cap([0, 1.2, .985], [0, 1.31, .985], .035, .005));
  for (const s of [-1, 1]) { p.u(FERRO, .01, cap([s * .62, .74, .78], [s * .62, .84, .95], .026), cil([s * .62, .9, .95], .075, .05, .02)); p.u(BRASA, 0, el([s * .62, .95, .95], [.055, .03, .055])); estandarteLado(p, s); }
  grava('forte_2', p, [[-1.3, -.02, -.75], [1.3, 1.9, 1.25]]);
};
const estandarteLado = (p, s) => p.u(P('#b32c1c'), 0, pano([[1.2, .075, .8], [.62, .075, .81]], .011, { n: 1, amp: .01, rasgo: .06, x0: s * .76 }));
TUDO.circulo = () => {
  const p = new Peca(.021, .005);
  // Lajes gastas no meio e pedras tortas em volta, algumas deitadas
  for (let i = 0; i < 7; i++) { const a = i * 1.047, r = i === 6 ? 0 : .27, l = i === 6 ? .13 : .125; p.u(tinge(M('#6f6258', 0, .06, { sujo: 1 }), .8 + .3 * H(i, 2, 6)), 0, cx([r * cos(a), .015 + .02 * H(i, 1, 1), r * sin(a)], [l, .035, l], .025, [.06 * (H(i, 3, 3) - .5), H(i, 4, 4) * .5 - a, .06 * (H(i, 5, 3) - .5)])); }
  const n = 11; for (let i = 0; i < n; i++) { const a = (i + .25 * (H(i, 1, 9) - .5)) / n * 2 * PI, h = .1 + .055 * H(i, 2, 9), R = .54 + .03 * (H(i, 6, 9) - .5), t = tinge(LAJE, .78 + .5 * H(i, 3, 9)); p.u(t, 0, cx([R * cos(a), h * .75, R * sin(a)], [.105 + .02 * H(i, 7, 9), h, .125], .045, [.2 * (H(i, 4, 9) - .5), -a, .24 * (H(i, 5, 9) - .5)])); }
  for (let i = 0; i < 5; i++) { const a = i * 1.3 + .4; p.u(tinge(LAJE, .7), 0, el([.7 * cos(a), .02, .7 * sin(a)], [.05, .04, .04], [0, a, 0])); }
  grava('circulo', p, [[-.8, -.02, -.8], [.8, .42, .8]]);
};
// ================= CENÁRIO (pinheiros: faz_plantas.gd): árvore seca, lápides, cruzes e pedras =================
const NEVE = M('#e4eaf6', 0, .06, { sujo: 0 }), PEDRAG = M('#8b8894', 0, 0, { sujo: .9 });
TUDO.seca = () => {
  const p = new Peca(.026, .006), T = M('#5b4a48', 0, 0, { sujo: 1 }); let s = 1; const rd = () => H(s++, 17, 5);
  const galho = (a, d, L, r, k) => { let q = a; const N = 3; for (let i = 0; i < N; i++) { const b = [q[0] + d[0] * L / N, q[1] + d[1] * L / N, q[2] + d[2] * L / N]; p.u(T, .02, cap(q, b, r * (1 - i * .2), r * (1 - (i + 1) * .2))); if (k < 3 && i > (k ? 0 : 0)) for (let j = 0; j < (k ? 1 : 2); j++) { const g = rd() * 6.28, e = .75 + rd() * .5; const D = [d[0] * .5 + cos(g) * e, max(d[1] * .6 + .1, .15) + rd() * .3, d[2] * .5 + sin(g) * e], m = hypot(...D); galho(b, D.map(v => v / m), L * .56, r * (.62 - i * .06), k + 1); if (rd() > .45) p.u(NEVE, .01, el([b[0] + D[0] * .1, b[1] + D[1] * .1 + r * .7, b[2] + D[2] * .1], [.075, .028, .06])); } q = b; d = [d[0] + (rd() - .5) * .5, d[1], d[2] + (rd() - .5) * .5]; } };
  galho([0, -.02, 0], [.06, 1, 0], 1.45, .105, 0); for (let i = 0; i < 6; i++) { const a = i * 1.05; p.u(T, .03, cap([.04 * cos(a), .14, .04 * sin(a)], [.24 * cos(a), -.03, .24 * sin(a)], .055, .02)); } p.tira(VAZIO, .015, el([.02, .5, .1], [.035, .07, .05]));
  grava('seca', p, [[-1.2, -.03, -1.2], [1.2, 2.3, 1.2]]);
};
const monte = (p, w = .24) => { p.u(M('#5a4536', 0, 0, { sujo: 1 }), .02, el([0, -.01, .16], [w * .85, .065, .27])); p.u(NEVE, .02, el([0, -.01, -.03], [w, .06, .12]), el([w * .7, -.01, .2], [.1, .04, .14])); };
const pedra2 = (p, sdf, y0, cor = PEDRAG) => { const m = { ...cor }; m.tom = (x, y, z) => .8 + .4 * ru(x * 14, y * 14, z * 14); p.u(m, 0, (x, y, z) => sdf(x, y, z) * .9 + .012 * (fbm(x * 9, y * 9, z * 9) - .5) * 2); };
const gravado = (p, y, z, e = 1) => { p.tira(VAZIO, .004, cap([0, y - .09 * e, z], [0, y + .08 * e, z], .016), cap([-.055 * e, y + .025, z], [.055 * e, y + .025, z], .016)); };
TUDO.lapide0 = () => { const p = new Peca(.017, .004); monte(p); const c = cx([0, .22, 0], [.17, .24, .055], .02), t = cil([0, .44, 0], .17, .055, .02, [PI / 2, 0, 0]); pedra2(p, (x, y, z) => min(c(x, y, z), t(x, y, z))); p.u(PEDRAG, .01, cx([0, .05, 0], [.23, .055, .1], .02)); gravado(p, .42, .06); for (let i = 0; i < 3; i++) p.tira(VAZIO, .003, cap([-.09 + .01 * i, .27 - i * .05, .06], [.1 - .03 * i, .27 - i * .05, .06], .009)); p.u(NEVE, .012, (x, y, z) => max(anel([0, .45, 0], .165, .165, .03, [PI / 2, 0, 0], 1.7)(x, y, z), .52 - y)); grava('lapide_0', p, [[-.34, -.03, -.24], [.36, .72, .5]]); };
TUDO.lapide1 = () => { const p = new Peca(.017, .004); monte(p, .26); const c = cx([0, .2, 0], [.19, .3, .06], .025), corte = (x, y, z) => (y - .4 - x * .75 - .05 * sin(x * 40)) * .75; pedra2(p, (x, y, z) => max(c(x, y, z), corte(x, y, z))); caveirinha(p, [0, .28, .062], 1.7); const q = cx([.25, .05, .24], [.12, .045, .1], .02, [.1, .7, .15]); pedra2(p, q); p.u(NEVE, .015, cap([-.12, .33, 0], [.13, .51, 0], .038), el([.25, .1, .24], [.08, .025, .07])); grava('lapide_1', p, [[-.36, -.03, -.24], [.44, .64, .5]]); };
TUDO.lapide2 = () => { const p = new Peca(.017, .004); monte(p, .26); const a = cx([0, .34, 0], [.05, .36, .045], .015), b = cx([0, .5, 0], [.18, .05, .045], .015), e = anel([0, .5, 0], .125, .125, .032, [PI / 2, 0, 0]); pedra2(p, (x, y, z) => min(a(x, y, z), b(x, y, z), e(x, y, z))); pedra2(p, cx([0, .06, 0], [.17, .08, .12], .03)); p.u(ROXO, 0, el([0, .5, .045], [.026, .034, .014])); p.u(NEVE, .012, cap([-.03, .705, 0], [.03, .705, 0], .04), cap([.13, .555, 0], [.17, .555, 0], .032), cap([-.13, .555, 0], [-.17, .555, 0], .032)); grava('lapide_2', p, [[-.36, -.03, -.24], [.38, .8, .5]]); };
TUDO.cruz0 = () => { const p = new Peca(.017, .004); monte(p); p.u(mad(2), 0, cx([0, .36, 0], [.042, .4, .036], .012, [0, 0, .04])); p.u(mad(5), 0, cx([0, .52, .02], [.22, .04, .034], .012, [0, 0, -.1])); for (const g of [.7, -.7]) p.u(CORDA2, 0, anel([0, .52, .01], .075, .062, .014, [PI / 2 - .2, 0, 0].map((v, i) => i === 2 ? g : v))); p.u(NEVE, .012, cap([-.17, .585, .02], [-.07, .572, .02], .03), cap([.08, .557, .02], [.18, .547, .02], .03), el([-.01, .77, 0], [.05, .03, .045])); grava('cruz_0', p, [[-.34, -.03, -.24], [.36, .86, .5]]); };
// Cova de soldado: espada fincada com o elmo pendurado
TUDO.cruz1 = () => { const p = new Peca(.0165, .004); monte(p, .27); p.u(FERRUGEM, 0, lamina([0, .62, 0], [0, -.03, 0], .042, .014, { ponta: .1, lado: [1, 0, 0] })); p.u(FERRO, .006, cap([-.15, .6, 0], [.15, .62, 0], .026)); p.u(COURO, 0, cap([0, .62, 0], [0, .78, 0], .025)); p.u(OURO, 0, el([0, .81, 0], [.038, .038, .038])); p.u(FERRO, .012, torno([.12, .4, .03], [[.115, 0], [.12, .1], [.09, .19], [0, .235]], { g: [.15, .3, -.35] })); p.tira(VAZIO, .004, cx([.16, .46, .14], [.07, .018, .05], .006, [.15, .3, -.35])); p.u(P('#8c2a1e', .25), 0, pano([[.58, .06, -.03], [.2, .085, -.05]], .011, { n: 2, amp: .015, rasgo: .08, x0: -.08 })); p.u(NEVE, .012, el([.17, .64, .02], [.07, .025, .06])); grava('cruz_1', p, [[-.36, -.03, -.24], [.38, .9, .5]]); };
// Pedra: planos cortando uma bola, com neve na face de cima
const rocha = (c, r, s, alto = .8) => { const D = []; for (let i = 0; i < 13; i++) { const y = 1 - 2 * (i + .5) / 13, q = sqrt(1 - y * y), a = i * 2.4 + s; D.push([q * cos(a), y, q * sin(a), r * (.68 + .3 * H(i, s, 4))]); } return (x, y, z) => { x -= c[0]; y = (y - c[1]) / alto; z -= c[2]; let d = hypot(x, y, z) - r * 1.05; for (const k of D) d = max(d, x * k[0] + y * k[1] + z * k[2] - k[3]); return d * .8; }; };
const pedras = (nome, L) => { const p = new Peca(.017, .005); for (const [c, r, s] of L) { const q = rocha(c, r, s); pedra2(p, q, 0, tinge(PEDRAG, .85 + .35 * H(s, 1, 1))); const cima = c[1] + r * .8 * .66; p.u(NEVE, 0, (x, y, z) => max(q(x, y - .022, z) - .004, (cima - y + .05 * (ru(x * 13, 1, z * 13) - .3)) * .8)); } p.u(NEVE, .02, el([0, -.015, .02], [.3, .035, .26])); grava(nome, p, [[-.42, -.03, -.38], [.42, .46, .38]]); };
TUDO.pedra0 = () => pedras('pedra_0', [[[0, .08, 0], .24, 3], [[.25, .03, .12], .1, 8]]);
TUDO.pedra1 = () => pedras('pedra_1', [[[-.1, .06, 0], .19, 11], [[.16, .05, .06], .15, 5], [[.02, .03, .22], .09, 7]]);
TUDO.pedra2 = () => pedras('pedra_2', [[[0, .11, 0], .2, 21], [[-.22, .02, .1], .08, 2], [[.2, .02, -.08], .1, 14]]);
// ---------- os dez rivais, que entram em pessoa na última onda ----------
const PALIDA = M('#cfd6de', 0, 0, { sujo: .25 }), CIANO = M('#4fe6ff', 0, 1), RUBRO = M('#ff2a1a', 0, 1), LILAS = M('#c56bff', 0, 1), GELO = M('#9fdcff', .3, .45);
const PELO = c => M(c, 0, 0, { sujo: .9, solta: .1 });
const caveira = (p, olho) => {
  p.u(OSSO, .02, el([0, .155, -.005], [.112, .11, .122])); p.u(OSSO, .03, cx([0, .072, .055], [.058, .048, .052], .028)); p.espelho(OSSO, .02, el([.072, .10, .07], [.03, .024, .038]));
  p.tira(VAZIO, .006, el([.046, .142, .118], [.034, .032, .05]), el([-.046, .142, .118], [.034, .032, .05]), el([0, .098, .125], [.014, .022, .03])); p.espelho(olho, 0, el([.046, .142, .088], [.024, .022, .02]));
  for (let i = -2; i <= 2; i++) p.u(DENTE, 0, cx([i * .02, .052, .112 - abs(i) * .005], [.0085, .017, .008], .004));
};
const rosto = (p, pele, olho, { barba } = {}) => {
  p.u(pele, .02, el([0, .10, .015], [.083, .105, .09]), cx([0, .025, .05], [.036, .035, .034], .024)); p.u(pele, .01, cap([0, .115, .098], [0, .075, .113], .010, .014)); p.espelho(pele, .012, el([.045, .072, .07], [.028, .02, .026]));
  p.tira(VAZIO, .005, el([.036, .112, .1], [.021, .013, .02]), el([-.036, .112, .1], [.021, .013, .02])); p.espelho(olho, 0, el([.036, .112, .092], [.017, .01, .013])); if (!barba) p.u(M('#7a4550'), .004, cx([0, .036, .088], [.02, .006, .008], .004));
  if (barba) { p.u(PELO(barba), .02, el([0, .005, .06], [.07, .06, .055]), cap([0, -.02, .07], [0, -.12, .085], .045, .012)); p.espelho(PELO(barba), .015, cap([.075, .10, .02], [.055, .0, .06], .024)); }
};
const capuz = (p, mat, bico = .0) => { p.u(mat, .02, torno([0, -.05, -.01], [[.15, 0], [.148, .13], [.128, .235], [.06, .315], [0, .345]], { zf: 1.1 })); if (bico) p.u(mat, .04, cap([0, .26, -.02], [0, .33 + bico, -.09], .06, .02)); p.tira(VAZIO, .012, el([0, .115, .155], [.088, .122, .105])); };
const manga = (p, pano1, pele, punho = OURO) => { p.u(pano1, .02, cap([0, 0, 0], [.02, -.17, .1], .062, .07), cap([.02, -.17, .1], [0, -.14, .2], .07, .064)); p.u(punho, 0, anel([0, -.138, .205], .062, .062, .014, [1.5, 0, 0])); mao(p, pele, [0, -.135, .25]); };
const mangae = (p, pano1, pele, punho = OURO) => { p.u(pano1, .02, cap([0, 0, 0], [-.03, -.13, .11], .06, .066), cap([-.03, -.13, .11], [-.04, -.04, .21], .066, .062)); p.u(punho, 0, anel([-.04, -.045, .205], .06, .06, .014, [1.1, 0, 0])); mao(p, pele, [-.04, -.01, .255]); };
const bracoFerro = (p, a, b) => { p.u(b, .02, cap([0, 0, 0], [.02, -.21, 0], .06, .055)); p.u(a, .01, el([.02, -.21, -.01], [.066, .058, .066]), cap([.018, -.215, .05], [.005, -.225, .17], .06, .05)); p.u(OURO, 0, anel([.006, -.223, .155], .055, .055, .014, [1.5, 0, 0])); mao(p, a, [0, -.225, .22]); };
const bracoeFerro = (p, a, b) => { p.u(b, .02, cap([0, 0, 0], [-.03, -.2, .02], .06, .055)); p.u(a, .01, el([-.03, -.2, .01], [.064, .056, .064]), cap([-.03, -.2, .05], [-.05, -.18, .17], .058, .05)); mao(p, a, [-.05, -.175, .22]); };
const ombreiras = (p, mat, borda, { x = .235, y = .86, r = .135, n = 3 } = {}) => { for (const s of [1, -1]) { for (let i = 0; i < n; i++) p.u(mat, 0, torno([s * (x + i * .027), y - i * .056, 0], [[r - i * .008, -.03], [r - .012 - i * .008, .03], [r * .5, .075], [0, .09]], { g: [0, 0, -s * (.35 + i * .2)] })); p.u(borda, 0, anel([s * x, y - .025, 0], r + .002, r + .002, .012, [0, 0, -s * .35])); } };
const chamaMao = (p, mat, c) => { for (const [dx, h, dz, r] of [[0, .15, 0, .045], [.03, .1, .015, .028], [-.032, .11, -.01, .03]]) p.u(mat, .02, el([c[0] + dx * .5, c[1], c[2]], [.05, .045, .05]), cap([c[0] + dx, c[1], c[2] + dz], [c[0] + dx * 1.7, c[1] + h, c[2] + dz], r, .004)); };

// Curva macia por vários pontos: chifre, galho, gancho
const curva = (pts, r0, r1, n = 5) => { const f = [], q = [], L = pts.length - 1; const g = i => pts[clamp(i, 0, L)]; for (let i = 0; i < L; i++) for (let j = 0; j < n; j++) { const u = j / n, a = g(i - 1), b = g(i), c = g(i + 1), d = g(i + 2); q.push([0, 1, 2].map(k => .5 * (2 * b[k] + (c[k] - a[k]) * u + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * u * u + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * u ** 3))); } q.push(pts[L]); for (let i = 0; i < q.length - 1; i++) f.push(cap(q[i], q[i + 1], mix(r0, r1, i / (q.length - 1)), mix(r0, r1, (i + 1) / (q.length - 1)))); return (x, y, z) => { let d = 9; for (const h of f) d = min(d, h(x, y, z)); return d; }; };
// Desenhos chapados para a capa (x para o lado, y para cima)
const seg = (a, b, c, d, r) => (x, y) => { const ex = c - a, ey = d - b, u = clamp(((x - a) * ex + (y - b) * ey) / (ex * ex + ey * ey || 1), 0, 1); return hypot(x - a - ex * u, y - b - ey * u) - r; };
const arco2 = (a, b, R, r) => (x, y) => abs(hypot(x - a, y - b) - R) - r, bola = (a, b, rx, ry = rx) => (x, y) => (hypot((x - a) / rx, (y - b) / ry) - 1) * min(rx, ry);
const junta = (...f) => (x, y) => { let d = 9; for (const g of f) d = min(d, g(x, y)); return d; };
// Capa de chefe: pano com barra em volta e o símbolo dele nas costas
const capa = (p, cor, barra, pts, esp, o, simbolo, cy = .5) => {
  const y0 = pts[0][0], y1 = pts[pts.length - 1][0]; const base = pano(pts, esp, o), grossa = pano(pts, esp + .0045, o);
  const w = y => { const yy = clamp(y, y1, y0); let i = 1; while (i < pts.length - 1 && yy < pts[i][0]) i++; return mix(pts[i - 1][1], pts[i][1], clamp((yy - pts[i - 1][0]) / (pts[i][0] - pts[i - 1][0]), 0, 1)); };
  p.u(cor, 0, base);
  p.u(barra, 0, (x, y, z) => { const f = y1 + (o.rasgo ? o.rasgo * (.5 + .5 * sin(x / w(y) * 11 + 3 * sin(x / w(y) * 5))) : 0); return max(grossa(x, y, z), min(w(y) - .022 - abs(x) > 0 ? w(y) - .026 - abs(x) : -.001, y - f - .03)); });
  if (simbolo) p.u(barra, 0, (x, y, z) => { const e = pano(pts, esp + .007, { ...o, rasgo: 0 })(x, y, z); return max(e, simbolo(x / 1.3, (y - cy) / 1.3) * 1.05); });
};
const SIMBOLO = {
  escudeiro: junta(arco2(0, 0, .1, .013), seg(-.1, 0, .1, 0, .012), seg(0, -.1, 0, .1, .012), bola(0, 0, .034)),
  monge: junta(seg(-.12, .02, -.06, -.035, .012), seg(-.06, -.035, .06, -.035, .012), seg(.06, -.035, .12, .02, .012), seg(-.075, -.05, -.1, -.1, .009), seg(0, -.045, 0, -.115, .009), seg(.075, -.05, .1, -.1, .009), arco2(0, .09, .03, .009)),
  barao: junta(bola(0, -.03, .05, .06), seg(0, -.05, 0, -.12, .02), seg(-.045, 0, -.1, .035, .017), seg(-.1, .035, -.095, .12, .011), seg(.045, 0, .1, .035, .017), seg(.1, .035, .095, .12, .011)),
  irmas: junta(bola(0, -.05, .06, .055), seg(-.022, -.03, 0, .1, .02), seg(.022, -.03, 0, .1, .02), bola(-.095, -.055, .018), bola(.095, -.055, .018)),
  carrasco: junta(seg(0, -.15, 0, .12, .013), (x, y) => max(hypot(x, y - .05) - .105, -(hypot(x, y - .145) - .055), -(hypot(x, y + .045) - .055))),
  rainha: junta(...[0, 1, 2].flatMap(i => { const a = i * PI / 3 + PI / 2, c = cos(a), q = sin(a); return [seg(-.12 * c, -.12 * q, .12 * c, .12 * q, .009), ...[1, -1].flatMap(l => [seg(l * .075 * c, l * .075 * q, l * .105 * c - .035 * q, l * .105 * q + .035 * c, .007), seg(l * .075 * c, l * .075 * q, l * .105 * c + .035 * q, l * .105 * q - .035 * c, .007)])]; })),
  bispo: junta(seg(0, -.17, 0, .13, .018), seg(-.095, .04, .095, .04, .018), arco2(0, .04, .058, .01), bola(0, .14, .028), bola(-.105, .04, .028), bola(.105, .04, .028), bola(0, -.175, .028)),
  senhor: junta(bola(0, -.04, .062, .05), bola(-.085, .025, .025, .036), bola(-.032, .07, .026, .038), bola(.032, .07, .026, .038), bola(.085, .025, .025, .036)),
  viuva: junta(...[0, 1, 2, 3].map(i => seg(-.19 * cos(i * PI / 4), -.19 * sin(i * PI / 4), .19 * cos(i * PI / 4), .19 * sin(i * PI / 4), .0065)), ...[.06, .115, .165].flatMap(R => Array.from({ length: 8 }, (_, i) => seg(R * cos(i * PI / 4), R * sin(i * PI / 4), R * cos((i + 1) * PI / 4), R * sin((i + 1) * PI / 4), .0065)))),
  afogado: junta(seg(0, -.17, 0, .14, .014), seg(-.075, .03, .075, .03, .013), seg(-.075, .03, -.085, .12, .012), seg(.075, .03, .085, .12, .012), seg(-.05, -.12, -.02, -.15, .009), seg(.05, -.12, .02, -.15, .009)),
};

Object.assign(TUDO, {
  escudeiro() {
    const PELAGEM = PELO('#8f8577');
    let p = new Peca(.0165); p.u(NUCLEO, 0, el([0, .68, -.005], [.115, .17, .08])); p.u(OSSO, .02, cap([0, .44, -.03], [0, .88, -.03], .034));
    for (let i = 0; i < 5; i++) p.u(OSSO, .006, anel([0, .575 + i * .052, .004 + .003 * i], .132 + .014 * sin(i * .75), .098 + .008 * i, .018, [.16, 0, 0])); p.u(OSSO, .014, cap([0, .6, .108], [0, .82, .122], .023, .028));
    for (let i = 0; i < 20; i++) { const a = i / 20 * 2 * PI; p.u(PELAGEM, .02, el([.21 * cos(a), .875 + .02 * sin(i * 2.4), .16 * sin(a)], [.07, .075, .065], [0, -a, .4]), cap([.24 * cos(a), .84, .185 * sin(a)], [.285 * cos(a + .1), .72 + .04 * sin(i * 3), .225 * sin(a + .1)], .038, .006)); }
    ombreiras(p, FERRO, FERRUGEM, { x: .25, y: .93, r: .12, n: 2 });
    p.u(COURO, 0, anel([0, .47, 0], .15, .115, .024, null, 1.5)); p.u(FERRO, 0, cil([0, .47, .125], .042, .014, .008, [1.57, 0, 0])); caveirinha(p, [.12, .43, .1], 1.1); bolsa(p, [-.12, .42, .1]);
    p.u(P('#c0612c', .5), 0, pano([[.46, .1, .1], [.15, .09, .15]], .013, { n: 2, amp: .018, rasgo: .09 })); p.u(P('#7d3c22', .5), 0, pano([[.46, .13, -.095], [.13, .15, -.15]], .013, { n: 3, amp: .02, rasgo: .1 }));
    capa(p, P('#b4532a', 1), FERRUGEM, [[.90, .17, -.15], [.5, .25, -.24], [.08, .3, -.33]], .014, { n: 4, amp: .035, curva: .05, rasgo: .14 }, SIMBOLO.escudeiro, 0.46);
    grava('escudeiro_corpo', p, [[-.46, .02, -.48], [.46, 1.1, .32]]);
    p = new Peca(.0125); caveira(p, RUBRO); p.u(FERRO, .008, torno([0, .13, -.01], [[.142, 0], [.14, .06], [.11, .13], [0, .18]], { zf: 1.08, oco: .014 })); p.u(ACO, .006, cap([0, .16, .145], [0, .315, -.01], .014), cap([0, .315, -.01], [0, .15, -.16], .014), cx([0, .125, .15], [.013, .05, .01], .006)); p.u(FERRUGEM, 0, anel([0, .145, -.01], .144, .156, .015)); rebites(p, ACO, [0, .147, -.01], .152, .165, 14, [0, 0, 0], .009);
    p.espelho(FERRO, .006, cx([.122, .08, .04], [.01, .075, .045], .01, [0, .15, .1])); for (let i = 0; i < 8; i++) p.u(P('#d0662c', .2 + i * .08), .03, el([0, .34 + .03 * sin(i * .5) - (i > 4 ? (i - 4) * .045 : 0), .1 - i * .05], [.028, .088, .046], [-.2 - i * .16, 0, 0]));
    grava('escudeiro_cabeca', p, [[-.2, -.08, -.42], [.2, .5, .23]]);
    p = new Peca(.0135); p.u(OSSO, .012, cap([0, 0, 0], [.02, -.2, 0], .03, .026), el([.02, -.205, 0], [.036, .036, .036]), cap([.02, -.21, .03], [0, -.225, .18], .026, .024)); p.u(FERRO, .006, cap([.014, -.217, .07], [.005, -.223, .15], .045, .042)); mao(p, OSSO, [0, -.225, .22]); espada(p, [0, -.225, .245], { alto: .74, l: .06, lam: ACO, guarda: FERRUGEM, g: .13, dentes: .006 });
    grava('escudeiro_braco', p, [[-.1, -.46, -.1], [.12, .62, .6]]);
    p = new Peca(.0145); p.u(OSSO, .012, cap([0, 0, 0], [-.03, -.19, .03], .03, .026), cap([-.03, -.19, .03], [-.06, -.17, .17], .026)); mao(p, OSSO, [-.06, -.17, .19]);
    { const c = [-.07, -.16, .26], g = [1.45, -.25, 0]; const mm = M('#7c5636', 0, 0, { sujo: .9 }); mm.tom = (x) => .75 + .45 * H(floor((x + 1) / .062), 3, 1); p.u(mm, 0, cil(c, .27, .018, .01, g)); p.u(FERRO, 0, anel(c, .268, .268, .024, g)); p.u(FERRO, .012, el([c[0], c[1], c[2] + .03], [.07, .07, .05])); p.u(FERRUGEM, 0, anel([c[0], c[1], c[2] + .02], .085, .085, .014, g)); rebites(p, ACO, [c[0], c[1], c[2] + .018], .268, .268, 14, g, .013); for (const a of [.5, 1.55, 2.6]) p.u(FERRO, 0, cap([c[0] - .25 * cos(a), c[1] - .25 * sin(a), c[2] + .025 + .05 * cos(a)], [c[0] + .25 * cos(a), c[1] + .25 * sin(a), c[2] + .025 - .05 * cos(a)], .013)); }
    grava('escudeiro_bracoe', p, [[-.4, -.49, -.1], [.25, .17, .44]]);
  },
  monge() {
    const R1 = P('#2f7a6b', .5), R2 = P('#4a9c86', .2), CORDA = M('#b89a5c'), PELE = M('#a9917c');
    let p = new Peca(.0165); p.u(R1, 0, torno([0, 0, 0], [[.36, 0], [.29, .25], [.20, .52], [.225, .76], [.12, .92]], { n: 10, amp: .07, zf: .88, rasgo: .06 })); p.u(R2, .02, torno([0, .62, 0], [[.30, 0], [.27, .1], [.2, .24], [.12, .31]], { n: 8, amp: .06, zf: .88, rasgo: .07, oco: .018 }));
    for (let i = 0; i < 3; i++) p.u(CORDA, .004, anel([0, .50 + i * .03, 0], .215, .19, .019, [0, 0, .06 * (i - 1)])); p.u(CORDA, .006, el([.05, .52, .195], [.045, .04, .035]), cap([.04, .5, .205], [.03, .2, .29], .018), cap([.075, .5, .2], [.1, .26, .275], .018), el([.03, .19, .293], [.028, .034, .028]), el([.1, .25, .278], [.028, .034, .028]));
    p.u(R2, 0, pano([[.5, .075, .2], [.08, .1, .31]], .012, { n: 2, amp: .015, rasgo: .05, x0: -.06 })); caveirinha(p, [-.17, .47, .14], 1.2); p.u(R2, .03, anel([0, .905, .0], .145, .13, .045));
    capa(p, P('#2f7a68', 1), CORDA, [[.9, .17, -.14], [.5, .27, -.24], [.03, .34, -.36]], .014, { n: 4, amp: .035, curva: .05, rasgo: .1 }, SIMBOLO.monge, 0.44);
    grava('monge_corpo', p, [[-.46, -.03, -.5], [.46, 1.02, .42]]);
    p = new Peca(.0125); capuz(p, R1, .02); p.u(PELE, .015, el([0, .085, .06], [.074, .092, .072]), cx([0, .02, .085], [.034, .03, .03], .02), cap([0, .1, .125], [0, .068, .143], .012, .015)); p.u(M('#e8e4d6', 0, 0, { sujo: .6 }), .004, anel([0, .125, .055], .08, .082, .026, [-.08, 0, 0], 1.25)); p.u(PELO('#b7aea0'), .012, cap([0, .0, .1], [0, -.1, .12], .035, .01)); p.u(R2, .006, anel([0, .115, .115], .092, .125, .016, [1.5, 0, 0]));
    grava('monge_cabeca', p, [[-.2, -.15, -.24], [.2, .42, .22]]);
    p = new Peca(.0135); manga(p, R1, PELE, CORDA); p.u(MADEIRA, .01, cap([0, -.62, .27], [.012, .1, .272], .021), cap([.012, .1, .272], [-.01, .55, .27], .02, .024), cap([-.01, .55, .27], [.07, .66, .27], .024, .02), cap([.07, .66, .27], [.03, .76, .27], .02, .017), cap([.03, .76, .27], [-.06, .75, .27], .017, .008)); p.u(CORDA, 0, anel([0, .42, .27], .03, .03, .013), anel([0, .45, .27], .03, .03, .013));
    grava('monge_braco', p, [[-.12, -.67, -.1], [.14, .82, .36]]);
    p = new Peca(.0135); mangae(p, R1, PELE, CORDA); const X = -.04, Z = .3, Y = -.17; p.u(FERRO, 0, cap([X, -.01, .28], [X, Y + .12, Z], .008), cap([X - .06, Y + .06, Z], [X, Y + .13, Z], .009), cap([X + .06, Y + .06, Z], [X, Y + .13, Z], .009)); p.u(FERRO, .004, cil([X, Y + .07, Z], .062, .012, .006), cil([X, Y - .115, Z], .068, .016, .006), torno([X, Y + .08, Z], [[.05, 0], [.015, .05]])); p.u(M('#6fffe0', 0, 1), .01, el([X, Y - .02, Z], [.05, .075, .05])); for (let i = 0; i < 4; i++) { const a = i * PI / 2 + .4; p.u(FERRO, 0, cap([X + .058 * cos(a), Y + .07, Z + .058 * sin(a)], [X + .062 * cos(a), Y - .11, Z + .062 * sin(a)], .0085)); }
    grava('monge_bracoe', p, [[-.15, -.36, -.1], [.1, .12, .41]]);
  },
  barao() {
    const NEGRO = M('#3d3a48', .85, 0, { sujo: .5 }), NEGRO2 = M('#5b5668', .9, 0, { sujo: .5 }), V = P('#b01e1e', .6);
    let p = new Peca(.0165); p.u(NEGRO, .02, el([0, .60, 0], [.17, .2, .125]), el([0, .74, .015], [.215, .185, .16])); p.u(NEGRO2, .012, cx([0, .73, .17], [.015, .14, .022], .012, [.06, 0, 0])); p.espelho(NEGRO2, .008, cap([.03, .82, .165], [.19, .86, .07], .015), cap([.03, .68, .172], [.17, .75, .1], .012)); p.u(RUBRO, 0, el([0, .80, .186], [.026, .034, .018]));
    for (let i = 0; i < 4; i++) p.u(i % 2 ? NEGRO2 : NEGRO, 0, torno([0, .33 + i * .055, 0], [[.255 - i * .02, 0], [.205 - i * .014, .09]], { zf: .82 })); p.u(OURO, 0, anel([0, .555, 0], .19, .145, .023, null, 1.4)); caveirinha(p, [0, .55, .155], 1.35);
    p.u(V, 0, pano([[.52, .09, .165], [.08, .115, .2]], .012, { n: 2, amp: .018, rasgo: .09 })); capa(p, P('#a8181c', 1), M('#c9a24a', .8), [[.92, .18, -.14], [.6, .26, -.21], [.03, .36, -.36]], .015, { n: 5, amp: .04, curva: .06, rasgo: .15 }, SIMBOLO.barao, 0.52);
    ombreiras(p, NEGRO, RUBRO.luz ? M('#c8281e', .4) : V, { x: .255, y: .87, r: .15 }); for (const s of [1, -1]) for (const [dx, y, z, h] of [[.0, .95, 0, .2], [.09, .9, .02, .17], [-.03, .94, -.09, .15], [.05, .92, .1, .14], [.1, .84, -.08, .13]]) p.u(PRATA, 0, cap([s * (.26 + dx), y, z], [s * (.30 + dx * 2.1), y + h, z * 2], .027, .003));
    p.u(NEGRO, .01, torno([0, .86, 0], [[.14, 0], [.11, .06], [.118, .1]], { oco: .016 }));
    grava('barao_corpo', p, [[-.56, -.02, -.5], [.56, 1.22, .3]]);
    p = new Peca(.0125); p.u(NEGRO, .008, torno([0, -.03, 0], [[.108, 0], [.13, .08], [.136, .2], [.115, .28], [.05, .345], [0, .36]], { zf: 1.1 }));
    p.u(NEGRO, .012, cap([0, .21, .1], [0, .0, .165], .06, .03), cx([0, .06, .1], [.075, .085, .05], .03, [.12, 0, 0])); p.u(NEGRO2, .006, cap([0, -.03, .168], [0, .2, .158], .011), cap([0, .2, .158], [0, .325, .03], .013), cap([0, .325, .03], [0, .25, -.13], .013)); p.espelho(NEGRO2, .005, cap([0, .195, .162], [.13, .215, .065], .012), cap([.13, .215, .065], [.137, .2, -.03], .012)); p.u(NEGRO2, 0, anel([0, -.025, .0], .115, .13, .013));
    p.tira(VAZIO, .004, cx([.055, .165, .14], [.043, .013, .05], .006, [0, .3, .2]), cx([-.055, .165, .14], [.043, .013, .05], .006, [0, -.3, -.2])); for (let i = 0; i < 3; i++) p.tira(VAZIO, .002, cx([.032 + i * .02, .07 - i * .004, .15 - i * .012], [.005, .034 - i * .006, .04], .003), cx([-.032 - i * .02, .07 - i * .004, .15 - i * .012], [.005, .034 - i * .006, .04], .003));
    p.espelho(RUBRO, 0, cx([.053, .165, .113], [.036, .011, .018], .005, [0, .3, .2])); rebites(p, ACO, [0, -.0, 0], .122, .136, 12, [0, 0, 0], .009);
    { const CH = M('#a08d6d', .1, 0, { sujo: .9 }); for (const l of [1, -1]) { const q = [[.1, .22, 0], [.2, .225, .01], [.29, .29, .03], [.31, .41, .06], [.25, .52, .09]].map(v => [v[0] * l, v[1], v[2]]); p.u(CH, .008, curva(q, .046, .004)); p.u(NEGRO2, .003, anel([.128 * l, .222, .002], .05, .05, .013, [0, 0, 1.5 * l])); for (const [a, b, r, g] of [[.185, .223, .045, 1.45], [.235, .243, .041, 1.1], [.277, .28, .036, .7], [.302, .335, .031, .3], [.307, .395, .025, 0]]) p.u(CH, .004, anel([a * l, b, .012 + (b - .22) * .22], r, r, .0065, [0, 0, g * l])); } }
    grava('barao_cabeca', p, [[-.36, -.09, -.21], [.36, .6, .24]]);
    p = new Peca(.0145); bracoFerro(p, NEGRO2, NEGRO); p.u(M('#6b6577', .95, 0, { sujo: .6 }), 0, lamina([0, -.17, .27], [0, .95, .56], .105, .03, { ponta: .16 })); p.u(RUBRO, 0, lamina([0, -.1, .29], [0, .68, .49], .018, .036, { ponta: .3 })); p.u(OURO, .012, cap([0, -.13, .11], [0, -.21, .43], .028), cap([0, -.13, .11], [0, -.05, .06], .028, .005), cap([0, -.21, .43], [0, -.16, .51], .028, .005)); p.u(COURO, 0, cap([0, -.44, .2], [0, -.17, .27], .021)); caveirinha(p, [0, -.46, .19], .9);
    grava('barao_braco', p, [[-.12, -.54, -.1], [.12, .99, .66]]);
    p = new Peca(.0145); bracoeFerro(p, NEGRO2, NEGRO); for (const [y, h] of [[-.17, .1], [-.2, .09]]) p.u(PRATA, 0, cap([-.075, y, .08], [-.17, y - .01, .05], .02, .003)); p.u(RUBRO, 0, el([-.05, -.13, .225], [.018, .014, .022]));
    grava('barao_bracoe', p, [[-.2, -.32, -.1], [.1, .1, .32]]);
  },
  irmas() {
    const LILASF = M('#c7a3ea', .2, .06), R1 = P('#6d46a6', .6), R2 = P('#a765e0', .3), VEU = P('#5a3d8c', .8), ESPINHO = M('#a58a5e');
    let p = new Peca(.0155); p.u(R1, 0, torno([0, 0, 0], [[.37, 0], [.27, .24], [.125, .54], [.155, .74], [.075, .9]], { n: 11, amp: .1, zf: .9, rasgo: .1 })); p.u(R2, .01, pano([[.55, .06, .125], [.03, .15, .32]], .012, { n: 3, amp: .025, rasgo: .06 })); p.u(PRATA, 0, anel([0, .54, 0], .14, .128, .016)); p.u(LILAS, 0, el([0, .54, .14], [.026, .03, .016]));
    for (let i = 0; i < 4; i++) p.u(PRATA, 0, cap([-.045 + i * .003, .59 + i * .045, .13 + i * .003], [.045 - i * .003, .60 + i * .045, .13 + i * .003], .006)); p.u(R2, .02, torno([0, .7, -.01], [[.24, 0], [.2, .08], [.09, .2]], { n: 7, amp: .06, zf: .85, rasgo: .06, oco: .015 })); p.u(PALIDA, .01, cap([0, .85, 0], [0, .95, .01], .045));
    capa(p, P('#4b3278', .8), LILASF, [[.95, .12, -.12], [.5, .22, -.2], [.02, .33, -.38]], .013, { n: 5, amp: .04, curva: .06, rasgo: .15 }, SIMBOLO.irmas, 0.42);
    grava('irmas_corpo', p, [[-.46, -.03, -.5], [.46, 1.03, .42]]);
    p = new Peca(.0125); p.u(VEU, .015, torno([0, -.08, -.02], [[.165, 0], [.14, .12], [.13, .24], [.07, .31], [0, .33]], { zf: 1.08, rasgo: .05 })); p.tira(VAZIO, .01, el([0, .1, .14], [.083, .118, .1])); rosto(p, PALIDA, LILAS); p.espelho(LILAS, 0, cap([.036, .09, .1], [.04, .05, .092], .0045, .002));
    for (let i = 0; i < 12; i++) { const a = i / 12 * 2 * PI, b = (i + 1) / 12 * 2 * PI, y = i => .245 + .02 * sin(i * 2.6); p.u(ESPINHO, .004, cap([.155 * cos(a), y(i), .165 * sin(a) - .01], [.155 * cos(b), y((i + 1) % 12), .165 * sin(b) - .01], .0125), cap([.15 * cos(a + .2), .25, .16 * sin(a + .2)], [.155 * cos(b), .27 - .03 * sin(i * 2.6), .165 * sin(b)], .010)); p.u(ESPINHO, 0, cap([.155 * cos(a), .25, .165 * sin(a) - .01], [.21 * cos(a), .25 + .1 + .04 * sin(i * 4), .22 * sin(a) - .01], .013, .002)); }
    grava('irmas_cabeca', p, [[-.25, -.1, -.26], [.25, .44, .25]]);
    p = new Peca(.013); manga(p, R1, PALIDA, PRATA); chamaMao(p, LILAS, [0, -.07, .28]); grava('irmas_braco', p, [[-.12, -.26, -.1], [.12, .14, .38]]);
    p = new Peca(.013); mangae(p, R1, PALIDA, PRATA); chamaMao(p, LILAS, [-.04, .055, .28]); grava('irmas_bracoe', p, [[-.15, -.22, -.1], [.1, .27, .38]]);
  },
  carrasco() {
    const R1 = P('#3f5876', .4), R2 = P('#5f7fa3', .2), CO = M('#6e4a34', 0, 0, { sujo: .8 });
    let p = new Peca(.0165); p.u(R1, 0, torno([0, 0, 0], [[.34, 0], [.27, .25], [.215, .5], [.255, .76], [.14, .93]], { n: 9, amp: .06, zf: .86, rasgo: .07 })); p.u(CO, .02, el([0, .73, .03], [.225, .18, .165])); p.u(FERRO, 0, cap([-.17, .87, .1], [.17, .58, .15], .024)); rebites(p, ACO, [0, .73, .165], .001, .001, 1, [0, 0, 0], .03);
    p.u(CO, 0, anel([0, .52, 0], .235, .2, .034, null, 1.7)); p.u(FERRO, .004, cx([0, .52, .212], [.06, .048, .016], .012)); caveirinha(p, [0, .52, .225], .95); for (const [x, z] of [[.15, .15], [-.15, .15]]) p.u(CO, 0, pano([[.5, .05, z + .03], [.27, .055, z + .08]], .014, { x0: x, amp: .005 }));
    p.u(P('#8c2a24', .5), 0, pano([[.49, .085, .2], [.07, .11, .3]], .013, { n: 2, amp: .018, rasgo: .09 })); p.u(R2, .02, torno([0, .76, 0], [[.33, 0], [.28, .08], [.13, .21]], { n: 8, amp: .05, zf: .84, rasgo: .06, oco: .02 })); ombreiras(p, FERRO, CO, { x: .27, y: .9, r: .13, n: 2 });
    capa(p, P('#365a86', 1), ACO, [[.9, .2, -.15], [.5, .28, -.23], [.05, .33, -.32]], .015, { n: 4, amp: .03, curva: .05, rasgo: .1 }, SIMBOLO.carrasco, 0.46);
    grava('carrasco_corpo', p, [[-.48, -.03, -.46], [.48, 1.06, .4]]);
    p = new Peca(.0125); capuz(p, R1, .05); p.u(M('#c9c6bd', .1, 0, { sujo: .8 }), .01, el([0, .1, .07], [.075, .1, .07]), cap([0, .1, .135], [0, .03, .14], .014, .012)); p.tira(VAZIO, .003, cx([.034, .118, .135], [.024, .009, .03], .004, [0, 0, -.15]), cx([-.034, .118, .135], [.024, .009, .03], .004, [0, 0, .15]), cx([0, .028, .14], [.006, .026, .03], .003)); p.espelho(CIANO, 0, cx([.034, .118, .115], [.019, .008, .012], .004, [0, 0, -.15])); p.u(R2, .006, anel([0, .115, .12], .094, .126, .017, [1.5, 0, 0]));
    grava('carrasco_cabeca', p, [[-.2, -.09, -.25], [.2, .46, .23]]);
    p = new Peca(.0145); bracoFerro(p, CO, R1); p.u(MADEIRA, 0, cap([0, -.6, .245], [0, .74, .25], .025)); p.u(FERRO, 0, anel([0, .32, .25], .032, .032, .014), anel([0, .66, .25], .033, .033, .015), cap([0, .74, .25], [0, .86, .25], .026, .003), anel([0, -.55, .245], .03, .03, .014));
    { const disco = (z0, r1, dx, r2, lado) => (x, y, z) => { const yy = y - .52, zz = (z - z0) * lado, a = hypot(yy, zz) - r1, b = -(hypot(yy, zz + dx) - r2), e = abs(x) - .03 * clamp(1 - zz / (r1 * 1.25), .1, 1); const cava = max(.13 - hypot(y - .84, z - .3), .13 - hypot(y - .2, z - .3)); return max(a, b, e, -zz, cava) * .8; }; p.u(ACO, 0, disco(.25, .30, .0, .0, 1)); p.u(ACO, 0, cap([0, .52, .23], [0, .54, .06], .045, .006)); p.u(M('#8c2a24', .5), 0, (x, y, z) => max(abs(hypot(y - .52, z - .25) - .28) - .02, .25 + .1 - z, abs(x) - .012)); p.u(FERRO, .004, cx([0, .52, .25], [.036, .09, .05], .012)); }
    grava('carrasco_braco', p, [[-.12, -.66, -.1], [.12, .92, .6]]);
    p = new Peca(.0145); bracoeFerro(p, CO, R1); for (let i = 0; i < 5; i++) p.u(FERRO, 0, anel([-.05, -.24 - i * .042, .235], .018, .025, .0075, [i % 2 ? 1.57 : 0, 0, 1.57])); p.u(FERRO, .01, cap([-.05, -.45, .235], [-.05, -.5, .26], .014), cap([-.05, -.5, .26], [-.05, -.46, .3], .013, .004)); grava('carrasco_bracoe', p, [[-.15, -.56, -.1], [.1, .1, .35]]);
  },
  rainha() {
    const R1 = P('#c8dcf0', .6), R2 = P('#7fb4dc', .4), AR = M('#a9bdd6', .9, 0, { sujo: .3 }), CAB = PELO('#f2f5fb');
    let p = new Peca(.0155); p.u(R1, 0, torno([0, 0, 0], [[.38, 0], [.27, .26], [.125, .55], [.16, .75], [.08, .9]], { n: 12, amp: .09, zf: .9, rasgo: .06 })); p.u(R2, .01, pano([[.55, .055, .125], [.02, .13, .34]], .012, { n: 2, amp: .02, rasgo: .06 })); p.u(AR, .012, el([0, .72, .03], [.155, .13, .12])); p.espelho(AR, .015, el([.062, .745, .115], [.058, .052, .05])); p.u(PRATA, 0, anel([0, .55, 0], .142, .13, .018, [0, 0, 0], 1.3)); p.u(CIANO, 0, el([0, .55, .142], [.026, .034, .016]), el([0, .80, .135], [.016, .022, .012]));
    for (let i = 0; i < 14; i++) { const a = i / 14 * 2 * PI; p.u(GELO, .006, cap([.355 * cos(a), .04, .32 * sin(a)], [.375 * cos(a), .16 + .05 * sin(i * 3), .34 * sin(a)], .024, .003)); }
    ombreiras(p, AR, PRATA, { x: .2, y: .87, r: .11, n: 2 }); for (const s of [1, -1]) for (const [dx, h, z] of [[0, .2, 0], [.055, .15, .03], [.05, .14, -.05]]) p.u(GELO, 0, cap([s * (.2 + dx), .92, z], [s * (.27 + dx * 2), .92 + h, z * 1.6], .024, .003));
    for (const s of [1, -1]) p.u(CAB, .02, cap([s * .08, .93, .02], [s * .11, .74, .125], .035, .03), cap([s * .11, .74, .125], [s * .085, .56, .15], .03, .008)); p.u(PALIDA, .01, cap([0, .85, .01], [0, .96, .01], .042));
    capa(p, P('#3f78bd', 1), PRATA, [[.93, .15, -.14], [.5, .27, -.24], [.01, .40, -.42]], .014, { n: 5, amp: .045, curva: .06, rasgo: .08 }, SIMBOLO.rainha, 0.47);
    grava('rainha_corpo', p, [[-.48, -.03, -.54], [.48, 1.18, .44]]);
    p = new Peca(.0125); rosto(p, PALIDA, CIANO); p.u(CAB, .02, el([0, .135, -.03], [.1, .1, .095])); for (const s of [1, -1]) for (let i = 0; i < 3; i++) p.u(CAB, .015, cap([s * (.088 + i * .006), .13, .03 - i * .045], [s * (.105 + i * .01), -.12, .03 - i * .055], .032, .012)); p.u(CAB, .02, cap([0, .1, -.1], [0, -.14, -.12], .07, .05));
    for (let i = 0; i < 5; i++) { const x = (i - 2) * .042; p.u(CAB, .012, curva([[x, .12, -.09], [x * 1.3, -.02, -.15], [x * 1.5, -.18, -.165], [x * 1.25, -.33 + abs(i - 2) * .035, -.2]], .034, .006, 4)); }
    p.u(PRATA, .004, torno([0, .185, -.01], [[.118, 0], [.116, .045], [.13, .085]], { oco: .013 }), anel([0, .19, -.01], .121, .121, .013), anel([0, .235, -.01], .121, .121, .009));
    for (let i = 0; i < 8; i++) { const a = i / 8 * 2 * PI + PI / 2, c = cos(a), q = sin(a), alto = i === 0 ? .15 : i % 2 ? .06 : .1, R = .13, b = [R * c, .265, R * q - .01], pt = (l, h, r = R) => [r * c - l * q, .265 + h, r * q + l * c - .01]; p.u(PRATA, .005, cap(b, pt(0, alto), .011, .009)); p.u(i % 2 ? PRATA : GELO, .004, cap(pt(0, alto - .01), pt(0, alto + .075, R + .006), .02, .002), cap(pt(0, alto), pt(.034, alto + .028), .011, .004), cap(pt(0, alto), pt(-.034, alto + .028), .011, .004)); p.u(CIANO, 0, el([(R + .001) * c, .214, (R + .001) * q - .01], [.013, .015, .013])); }
    p.u(CAB, .01, el([0, .23, -.01], [.106, .085, .106])); p.u(PRATA, .006, cap([0, .3, -.01], [0, .27, -.115], .012), cap([-.08, .285, -.01], [.08, .285, -.01], .011));
    grava('rainha_cabeca', p, [[-.2, -.4, -.26], [.2, .56, .2]]);
    p = new Peca(.0135); manga(p, R1, AR, PRATA); p.u(M('#6d7f96', .8), 0, cap([0, -.64, .27], [0, .58, .27], .018)); p.u(PRATA, 0, el([0, -.65, .27], [.026, .04, .026]), anel([0, .5, .27], .03, .03, .012)); p.u(GELO, 0, lamina([0, .56, .27], [0, 1.02, .27], .075, .024, { ponta: .75 })); p.u(PRATA, .008, cap([0, .58, .27], [0, .66, .39], .022, .012), cap([0, .66, .39], [0, .8, .37], .014, .003), cap([0, .58, .27], [0, .66, .15], .022, .012), cap([0, .66, .15], [0, .8, .17], .014, .003)); p.u(CIANO, 0, el([0, .57, .27], [.034, .034, .034]));
    grava('rainha_braco', p, [[-.12, -.72, -.1], [.12, 1.06, .44]]);
    p = new Peca(.013); mangae(p, R1, AR, PRATA); for (const [dx, h, dz] of [[0, .17, 0], [.04, .1, .02], [-.04, .12, -.01], [.0, .1, .045]]) p.u(GELO, .005, cap([-.04 + dx * .5, .04, .28 + dz * .5], [-.04 + dx * 1.6, .05 + h, .28 + dz * 1.4], .026, .003)); p.u(CIANO, .01, el([-.04, .05, .28], [.034, .03, .034])); grava('rainha_bracoe', p, [[-.15, -.22, -.1], [.1, .27, .4]]);
  },
  bispo() {
    const R1 = P('#b4441f', .4), R2 = P('#e8bd58', .2), FE = M('#a9aebb', .9, 0, { sujo: .45 });
    let p = new Peca(.0165); p.u(R1, 0, torno([0, 0, 0], [[.39, 0], [.31, .25], [.215, .54], [.24, .78], [.13, .94]], { n: 10, amp: .06, zf: .86, rasgo: .04 })); p.u(FE, .02, el([0, .75, .02], [.22, .18, .16])); p.u(OURO, .006, cx([0, .75, .175], [.018, .13, .016], .008, [.05, 0, 0]), cx([0, .79, .178], [.085, .018, .016], .008)); p.u(FOGO, 0, el([0, .79, .195], [.024, .024, .014]));
    p.u(R2, 0, pano([[.58, .07, .195], [.04, .1, .345]], .014, { n: 1, amp: .008, rasgo: .02 })); for (let i = 0; i < 4; i++) { const y = .48 - i * .12, z = .235 + i * .036; p.u(M('#7a2c18', .2), 0, cx([0, y, z], [.012, .04, .014], .004, [-.28, 0, 0]), cx([0, y + .01, z], [.035, .011, .014], .004, [-.28, 0, 0])); } p.u(FE, 0, anel([0, .57, 0], .235, .2, .03, null, 1.6)); p.u(OURO, 0, cil([0, .57, .205], .05, .016, .008, [1.57, 0, 0]));
    p.u(R2, .012, torno([0, .76, 0], [[.325, 0], [.29, .07], [.14, .2]], { zf: .84, oco: .02 })); rebites(p, FE, [0, .785, 0], .325, .275, 18, [0, 0, 0], .017); p.u(FE, .01, torno([0, .9, 0], [[.13, 0], [.12, .08]], { oco: .018 }));
    capa(p, P('#8f2f1a', 1), OURO, [[.93, .2, -.15], [.5, .3, -.25], [.01, .42, -.42]], .016, { n: 4, amp: .035, curva: .06, rasgo: .04 }, SIMBOLO.bispo, 0.5);
    grava('bispo_corpo', p, [[-.5, -.03, -.54], [.5, 1.04, .44]]);
    p = new Peca(.0125); p.u(FE, .012, el([0, .1, .015], [.092, .115, .1]), cx([0, .02, .06], [.042, .04, .036], .024)); p.u(FE, .008, cap([0, .125, .115], [0, .075, .13], .011, .016)); p.tira(VAZIO, .004, el([.037, .115, .115], [.023, .014, .028]), el([-.037, .115, .115], [.023, .014, .028]), cx([0, .025, .105], [.026, .006, .02], .003)); p.espelho(FOGO, 0, el([.037, .115, .097], [.02, .012, .014])); p.u(P('#7a2c18', .2), .012, (x, y, z) => max(torno([0, -.08, -.02], [[.15, 0], [.125, .1], [.122, .29]], { zf: 1.05, oco: .02 })(x, y, z), (z - .06) * .8));
    { const mitra = (e) => (x, y, z) => { const t = clamp((y - .17) / .42, 0, 1), w = (.125 + .035 * sin(t * 2.6)) * (t < .45 ? 1 : 1 - (t - .45) / .56) + e; return max((abs(x) - w) * .8, (hypot(x * .55, z + .005) - .115 * (1 - t * .75) - e) * .8, .17 - y, y - .6 - e); }; p.u(R2, 0, mitra(0)); p.u(FE, .004, cap([0, .2, .118], [0, .57, .03], .013)); p.u(FE, 0, anel([0, .185, -.005], .122, .118, .021, null, 1.4)); p.u(FE, 0, cap([-.06, .38, .085], [.06, .38, .085], .012)); p.u(FE, .004, cap([0, .2, -.128], [0, .57, -.04], .012), cap([-.06, .4, -.09], [.06, .4, -.09], .011)); for (const a of [.35, .95, 2.2, 2.8, 3.6, 4.7, 5.8]) p.u(FOGO, 0, el([.128 * cos(a), .187, .128 * sin(a) - .005], [.014, .014, .014])); p.espelho(P('#8f2f1a', 1), 0, (x, y, z) => max(cx([.05, .06, -.15], [.02, .16, .008], .004, [-.12, 0, 0])(x, y, z), -9)); p.espelho(OURO, 0, cx([.05, -.09, -.168], [.023, .012, .012], .004)); p.u(FOGO, 0, el([0, .38, .095], [.023, .028, .014])); p.u(OURO, 0, el([0, .62, .0], [.02, .028, .02])); }
    grava('bispo_cabeca', p, [[-.2, -.15, -.23], [.2, .68, .2]]);
    p = new Peca(.0135); manga(p, R1, FE, OURO); p.u(FE, 0, cap([0, -.64, .27], [0, .6, .27], .02)); p.u(OURO, .004, el([0, .3, .27], [.034, .026, .034]), el([0, .58, .27], [.04, .034, .04]), cap([0, .6, .27], [0, .98, .27], .018, .012), cap([-.14, .8, .27], [.14, .8, .27], .018)); p.u(OURO, .006, el([-.145, .8, .27], [.032, .032, .026]), el([.145, .8, .27], [.032, .032, .026]), el([0, .99, .27], [.032, .032, .026])); p.u(OURO, 0, anel([0, .8, .27], .085, .085, .013, [1.57, 0, 0])); p.u(FOGO, 0, el([0, .8, .29], [.034, .034, .02]));
    grava('bispo_braco', p, [[-.21, -.7, -.1], [.21, 1.05, .36]]);
    p = new Peca(.013); mangae(p, R1, FE, OURO); chamaMao(p, FOGO, [-.04, .06, .28]); p.u(BRASA, .02, el([-.04, .05, .28], [.04, .035, .04])); grava('bispo_bracoe', p, [[-.16, -.22, -.1], [.1, .27, .38]]);
  },
  senhor() {
    const CO = M('#6a4630', 0, 0, { sujo: .8 }), AR = M('#7a6d68', .75, 0, { sujo: .8 }), PELAGEM = PELO('#b06a34'), PELE = M('#c79a78');
    let p = new Peca(.0165); p.u(CO, .02, el([0, .59, 0], [.165, .2, .125]), el([0, .73, .015], [.215, .185, .16])); p.u(AR, .012, el([0, .76, .06], [.16, .12, .125])); p.u(CO, 0, cap([-.18, .88, .09], [.17, .56, .14], .026)); p.u(OURO, 0, cx([-.01, .72, .19], [.026, .03, .01], .006, [0, 0, .7]));
    for (let i = 0; i < 3; i++) p.u(i % 2 ? AR : CO, 0, torno([0, .355 + i * .055, 0], [[.235 - i * .018, 0], [.195 - i * .012, .09]], { zf: .82 })); p.u(CO, 0, anel([0, .54, 0], .19, .15, .03, null, 1.6)); p.u(OURO, .004, cil([0, .54, .155], .05, .016, .008, [1.57, 0, 0])); caveirinha(p, [.15, .47, .11], 1.1);
    p.u(P('#7d2a1c', .5), 0, pano([[.52, .09, .16], [.12, .1, .2]], .013, { n: 2, amp: .016, rasgo: .07 }));
    // corneta de caça na cintura
    p.u(OSSO, .01, cap([-.13, .5, .13], [-.2, .42, .16], .02, .028), cap([-.2, .42, .16], [-.27, .44, .17], .028, .045)); p.u(OURO, 0, anel([-.268, .44, .17], .046, .046, .012, [0, 0, 1.3]), anel([-.17, .455, .147], .028, .028, .009, [0, 0, .8]));
    ombreiras(p, AR, OURO, { x: .25, y: .86, r: .14 }); for (let i = 0; i < 20; i++) { const a = i / 20 * 2 * PI; p.u(PELAGEM, .018, el([.2 * cos(a), .925 + .015 * sin(i * 2.4), .15 * sin(a) - .02], [.066, .06, .06], [0, -a, .4]), cap([.225 * cos(a), .9, .17 * sin(a) - .02], [.29 * cos(a + .15), .83 + .03 * sin(i * 3), .22 * sin(a + .15) - .02], .03, .005)); }
    // caveira de cão no ombro
    p.u(OSSO, .015, el([.29, .99, .03], [.062, .055, .07]), cap([.29, .98, .08], [.3, .955, .18], .036, .022)); p.tira(VAZIO, .003, el([.322, 1.005, .075], [.015, .015, .022]), el([.258, 1.005, .075], [.015, .015, .022])); p.u(OSSO, 0, cap([.33, 1.02, 0], [.36, 1.09, -.03], .02, .003), cap([.25, 1.02, 0], [.23, 1.09, -.03], .02, .003));
    capa(p, P('#b23a22', 1), OURO, [[.92, .19, -.16], [.55, .27, -.23], [.04, .37, -.36]], .015, { n: 5, amp: .04, curva: .06, rasgo: .15 }, SIMBOLO.senhor, 0.48);
    grava('senhor_corpo', p, [[-.46, -.02, -.5], [.46, 1.13, .32]]);
    p = new Peca(.0125); rosto(p, PELE, FOGO, { barba: '#4a2f22' }); const CAB = PELO('#4a2f22'); p.u(CAB, .02, el([0, .15, -.03], [.098, .088, .1])); p.u(CAB, .02, cap([0, .2, -.09], [0, .1, -.17], .045, .03), cap([0, .1, -.17], [0, -.1, -.18], .032, .01)); p.u(OURO, 0, anel([0, .165, -.005], .1, .103, .012)); p.espelho(PELE, .008, el([.088, .1, .0], [.016, .026, .02]));
    grava('senhor_cabeca', p, [[-.16, -.17, -.26], [.16, .28, .18]]);
    p = new Peca(.0145); bracoFerro(p, AR, CO); p.u(MADEIRA, 0, cap([0, -.62, .245], [0, .62, .25], .022)); p.u(PELAGEM, .012, el([0, .56, .25], [.05, .045, .05]), cap([0, .56, .25], [.03, .42, .28], .025, .006), cap([0, .56, .25], [-.03, .43, .23], .025, .006)); p.u(ACO, 0, lamina([0, .58, .25], [0, 1.0, .25], .085, .028, { ponta: .7 })); p.u(ACO, .004, cap([0, .66, .25], [0, .6, .37], .02, .004), cap([0, .66, .25], [0, .6, .13], .02, .004));
    grava('senhor_braco', p, [[-.12, -.68, -.1], [.12, 1.04, .42]]);
    p = new Peca(.0145); bracoeFerro(p, AR, CO); for (let i = 0; i < 7; i++) p.u(FERRO, 0, anel([-.05 - i * .004, -.22 - i * .04, .235 + i * .012], .017, .026, .0075, [i % 2 ? 1.57 : 0, 0, 1.57])); p.u(CO, 0, anel([-.08, -.53, .32], .06, .06, .018, [1.2, 0, 0])); for (let i = 0; i < 7; i++) { const a = i / 7 * 2 * PI; p.u(PRATA, 0, cap([-.08 + .065 * cos(a), -.53 + .06 * sin(a), .32], [-.08 + .105 * cos(a), -.53 + .1 * sin(a), .33], .012, .002)); }
    grava('senhor_bracoe', p, [[-.22, -.67, -.1], [.1, .1, .42]]);
  },
  viuva() {
    const R1 = P('#8f9db3', .7), R2 = P('#cfd8e4', .4), AR = M('#8d97a8', .85, 0, { sujo: .6 }), TEIA = M('#f1f4fa', 0, .15, { sujo: 0 });
    let p = new Peca(.0155); p.u(R1, 0, torno([0, 0, 0], [[.36, 0], [.26, .26], [.13, .55], [.165, .75], [.08, .9]], { n: 9, amp: .1, zf: .9, rasgo: .16 })); p.u(R2, .01, pano([[.56, .06, .13], [.1, .12, .3]], .012, { n: 2, amp: .02, rasgo: .1 })); p.u(AR, .012, el([0, .72, .025], [.16, .13, .122])); p.u(COURO, 0, anel([0, .56, 0], .152, .138, .02, null, 1.5), anel([0, .52, 0], .17, .15, .016, [0, 0, .25])); p.u(PRATA, 0, el([0, .56, .15], [.034, .028, .014]));
    // aranha no peito
    p.u(PRETO, .006, el([0, .74, .152], [.026, .034, .018]), el([0, .785, .15], [.017, .018, .014])); p.u(RUBRO, 0, el([0, .735, .17], [.009, .014, .006])); for (const s of [1, -1]) for (let i = 0; i < 4; i++) p.u(PRETO, 0, cap([s * .015, .775 - i * .016, .152], [s * .065, .80 - i * .026, .158], .006), cap([s * .065, .80 - i * .026, .158], [s * .095, .765 - i * .035, .14], .006, .002));
    ombreiras(p, AR, PRATA, { x: .195, y: .87, r: .11, n: 3 }); p.u(R2, .02, torno([0, .84, -.01], [[.2, 0], [.16, .05], [.1, .11]], { n: 6, amp: .06, zf: .9, oco: .018 }));
    capa(p, P('#66748a', 1), M('#dfe6f0', .1, .03), [[.93, .15, -.13], [.5, .26, -.22], [.0, .38, -.42]], .014, { n: 4, amp: .035, curva: .05, rasgo: .2 }, SIMBOLO.viuva, 0.48);
    grava('viuva_corpo', p, [[-.46, -.03, -.54], [.46, 1.02, .4]]);
    p = new Peca(.0125); capuz(p, R1, .06); rosto(p, PALIDA, RUBRO); p.u(R2, .006, anel([0, .115, .115], .092, .127, .017, [1.5, 0, 0])); p.espelho(PELO('#e4e8ee'), .01, cap([.062, .19, .08], [.078, -.02, .085], .02, .008)); for (const s of [1, -1]) p.u(TEIA, 0, cap([s * .09, .02, .12], [s * .12, .28, -.02], .005)); p.u(TEIA, 0, cap([-.115, .24, .04], [.115, .24, .04], .005));
    grava('viuva_cabeca', p, [[-.2, -.1, -.26], [.2, .47, .24]]);
    p = new Peca(.0135); manga(p, R1, AR, PRATA); p.u(COURO, 0, cap([0, -.27, .245], [0, -.09, .285], .018)); p.u(PRATA, .008, cap([-.0, -.085, .2], [0, -.095, .37], .016)); p.u(PRATA, 0, el([0, -.29, .24], [.026, .026, .026])); p.u(ACO, 0, lamina([0, -.08, .285], [0, .76, .4], .042, .02, { ponta: .45, curva: .2 })); p.u(TEIA, 0, lamina([0, -.04, .30], [0, .6, .385], .007, .024, { ponta: .3, curva: .14 }));
    grava('viuva_braco', p, [[-.12, -.35, -.1], [.12, .82, .72]]);
    p = new Peca(.013); mangae(p, R1, AR, PRATA); p.u(TEIA, .01, el([-.04, .065, .28], [.05, .046, .05])); for (let i = 0; i < 6; i++) { const a = i / 6 * 2 * PI; p.u(TEIA, 0, cap([-.04 + .05 * cos(a), .065, .28 + .05 * sin(a)], [-.04 + .1 * cos(a), .0 - .05 * (i % 2), .28 + .09 * sin(a)], .006, .003)); } p.u(PRETO, 0, el([-.03, .115, .29], [.02, .016, .024])); grava('viuva_bracoe', p, [[-.18, -.22, -.1], [.1, .17, .41]]);
  },
  afogado() {
    const R1 = P('#1f7f82', .6), R2 = P('#34a99c', .4), LAMA = M('#5d8a52', 0, 0, { solta: .5, sujo: .8 }), OURO2 = M('#e0ae3e', .9, 0, { sujo: .7 }), CRACA = M('#d8d2c0', 0, 0, { sujo: .9 });
    let p = new Peca(.0165); p.u(R1, 0, torno([0, 0, 0], [[.40, 0], [.30, .22], [.20, .48], [.16, .56]], { n: 11, amp: .08, zf: .88, rasgo: .08 })); p.u(NUCLEO, 0, el([0, .71, -.005], [.12, .17, .085])); p.u(OSSO, .02, cap([0, .5, -.03], [0, .9, -.03], .034)); for (let i = 0; i < 5; i++) p.u(OSSO, .006, anel([0, .60 + i * .054, .004 + .003 * i], .138 + .014 * sin(i * .75), .1 + .008 * i, .0185, [.16, 0, 0])); p.u(OSSO, .014, cap([0, .62, .112], [0, .85, .126], .023, .028));
    p.u(OURO2, 0, anel([0, .54, 0], .19, .165, .03, null, 1.4)); p.u(CIANO, 0, el([0, .54, .185], [.034, .034, .02])); for (let i = 0; i < 9; i++) { const a = i / 9 * 2 * PI; p.u(LAMA, .006, cap([.2 * cos(a), .52, .175 * sin(a)], [.27 * cos(a + .2), .28 + .06 * sin(i * 3), .245 * sin(a + .2)], .018, .006)); }
    p.u(R2, .015, torno([0, .78, -.01], [[.31, 0], [.27, .08], [.15, .19]], { n: 9, amp: .07, zf: .86, rasgo: .08, oco: .02 })); ombreiras(p, OURO2, R1, { x: .26, y: .92, r: .125, n: 2 }); for (const [x, y, z, r] of [[.27, 1.0, .05, .03], [.32, .97, -.02, .024], [-.24, 1.0, .03, .026], [-.31, .96, .05, .03], [-.3, .98, -.05, .022]]) p.u(CRACA, .006, torno([x, y, z], [[r, 0], [r * .55, r * 1.2]], { oco: r * .3 }));
    for (const s of [1, -1]) p.u(OSSO, .01, cap([s * .33, .9, .0], [s * .43, .97, .02], .03, .022), cap([s * .43, .97, .02], [s * .45, 1.1, .05], .022, .003)); for (let i = 0; i < 4; i++) p.u(LAMA, .006, cap([-.16 + i * .1, .84, .17], [-.17 + i * .11, .62 + .05 * sin(i * 2), .21], .016, .005));
    capa(p, P('#176c78', 1), OURO2, [[.93, .2, -.16], [.5, .3, -.25], [.0, .43, -.42]], .016, { n: 5, amp: .045, curva: .06, rasgo: .17 }, SIMBOLO.afogado, 0.48);
    grava('afogado_corpo', p, [[-.54, -.03, -.56], [.54, 1.15, .44]]);
    p = new Peca(.0125); caveira(p, CIANO); p.u(OURO2, .006, torno([0, .20, -.01], [[.128, 0], [.128, .035], [.145, .08]], { oco: .015, zf: 1.06 }), anel([0, .205, -.01], .13, .138, .016)); for (let i = 0; i < 9; i++) { const a = i / 9 * 2 * PI + PI / 2, h = i === 0 ? .22 : i % 2 ? .12 : .17; p.u(OURO2, .008, cap([.14 * cos(a), .27, .145 * sin(a) - .01], [.17 * cos(a + .06), .27 + h * .55, .175 * sin(a + .06) - .01], .023, .015), cap([.17 * cos(a + .06), .27 + h * .55, .175 * sin(a + .06) - .01], [.155 * cos(a - .05), .27 + h, .16 * sin(a - .05) - .01], .015, .003)); } p.u(CIANO, 0, el([0, .245, .14], [.02, .026, .014]));
    for (const [x, z, y] of [[.1, .05, -.1], [-.105, .03, -.13], [.09, -.07, -.15], [-.08, -.08, -.12], [-.05, .1, -.06], [.045, .095, -.09]]) p.u(LAMA, .01, cap([x, .06, z], [x * 1.2, y, z * 1.15], .018, .006)); p.u(CRACA, .004, torno([.08, .22, .06], [[.024, 0], [.012, .03]], { oco: .007 }));
    p.u(P('#145a66', .6), .01, el([0, .25, -.01], [.122, .085, .128])); p.u(OURO2, .006, cap([0, .325, .1], [0, .325, -.12], .013), cap([-.11, .315, -.01], [.11, .315, -.01], .013)); p.u(CIANO, 0, el([0, .34, -.01], [.03, .026, .03]));
    grava('afogado_cabeca', p, [[-.22, -.19, -.23], [.22, .54, .23]]);
    p = new Peca(.0135); p.u(R1, .02, cap([0, 0, 0], [.02, -.13, .06], .066, .075)); p.u(OSSO, .012, cap([.02, -.14, .06], [0, -.14, .2], .027, .025)); p.u(OURO2, 0, anel([.005, -.14, .16], .045, .045, .016, [1.5, 0, 0])); mao(p, OSSO, [0, -.135, .25]); p.u(OURO2, 0, cap([0, -.64, .27], [0, .56, .27], .021)); p.u(OURO2, .01, el([0, .55, .27], [.045, .036, .045]), cap([0, .58, .27], [0, 1.02, .27], .024, .004)); p.espelho(OURO2, .01, cap([0, .58, .27], [.12, .68, .27], .022, .021), cap([.12, .68, .27], [.105, .95, .27], .021, .004), cap([.11, .84, .27], [.155, .8, .27], .014, .003)); p.u(CIANO, 0, el([0, .6, .285], [.03, .034, .026])); p.u(LAMA, .006, cap([.02, .5, .29], [.05, .3, .3], .016, .005), cap([-.02, .5, .28], [-.04, .34, .3], .016, .005));
    grava('afogado_braco', p, [[-.19, -.7, -.1], [.19, 1.06, .35]]);
    p = new Peca(.013); p.u(R1, .02, cap([0, 0, 0], [-.03, -.12, .08], .062, .072)); p.u(OSSO, .012, cap([-.03, -.12, .08], [-.04, -.04, .2], .027, .025)); mao(p, OSSO, [-.04, -.01, .25]); p.u(CIANO, .02, el([-.04, .08, .27], [.05, .05, .05]), cap([-.04, .08, .27], [-.0, .18, .27], .03, .004), cap([-.04, .08, .27], [-.09, .16, .28], .025, .004)); grava('afogado_bracoe', p, [[-.15, -.22, -.1], [.1, .23, .36]]);
  },
});

// ---------- os outros heróis
Object.assign(TUDO, {
  arqueira() {
    const V = P('#4f9450', .4), V2 = P('#357343', .6), COU = M('#8f5a36', 0, 0, { sujo: .6 }), COU2 = M('#b9814e', 0, 0, { sujo: .5 }), PELE = M('#ffd2b0', 0, 0, { sujo: 0 });
    let p = new Peca(.0135);
    p.u(COU, .03, el([0, .56, 0], [.112, .16, .085]), el([0, .73, .01], [.132, .14, .105])); p.u(COU, .02, el([.05, .735, .07], [.055, .05, .05]), el([-.05, .735, .07], [.055, .05, .05]));
    p.u(COU2, .004, cap([.12, .83, .05], [-.12, .55, .085], .015), cap([-.07, .5, .09], [-.07, .66, .1], .008), cap([.07, .5, .09], [.07, .66, .1], .008)); p.u(OURO, 0, el([0, .69, .115], [.02, .02, .012]));
    p.u(COU2, 0, anel([0, .505, 0], .128, .1, .019, null, 1.3)); p.u(OURO, 0, cil([0, .505, .104], .026, .011, .006, [1.57, 0, 0])); bolsa(p, [.11, .475, .075]);
    p.u(V, 0, torno([0, .31, 0], [[.205, 0], [.16, .1], [.115, .21]], { n: 7, amp: .08, zf: .86, rasgo: .07, oco: .013 }));
    p.u(V2, 0, pano([[.88, .15, -.10], [.6, .2, -.17], [.12, .27, -.29]], .0135, { n: 4, amp: .036, curva: .05, rasgo: .13 }));
    p.u(V, .03, torno([0, .78, -.005], [[.19, 0], [.165, .06], [.09, .13]], { n: 6, amp: .03, zf: .85 })); p.u(OURO, .004, el([.05, .855, .105], [.024, .024, .014]));
    // aljava nas costas, com as flechas aparecendo
    p.u(COU2, 0, cap([-.10, .56, -.17], [.09, .88, -.17], .05, .055)); p.u(OURO, 0, anel([.085, .87, -.17], .056, .056, .011, [0, 0, -.53]), anel([-.05, .64, -.17], .053, .053, .009, [0, 0, -.53]));
    for (const [dx, dz, h] of [[0, 0, .2], [.03, .015, .17], [-.028, .01, .18], [.01, -.03, .19]]) { p.u(MADEIRA, 0, cap([.08 + dx, .87, -.17 + dz], [.08 + dx + h * .55, .87 + h, -.17 + dz], .007)); p.u(M('#f0e6cf'), 0, cx([.08 + dx + h * .5, .87 + h * .92, -.17 + dz], [.021, .034, .005], .003, [0, 0, -.5]), cx([.08 + dx + h * .5, .87 + h * .92, -.17 + dz], [.005, .034, .021], .003, [0, 0, -.5])); }
    grava('arqueira_corpo', p, [[-.33, .1, -.42], [.33, 1.12, .22]]);
    // Capuz fundo com bico, lenço no rosto e só os olhos de fora; duas tranças escapam para a frente
    p = new Peca(.0104, .001); const PELE2 = M('#ffd2ae', 0, .05, { sujo: 0 }), CAB2 = P('#ee7a2c', .2), CAB3 = P('#a8421a', .2), LENCO = P('#3f8f63', .2), LENCO2 = P('#2b6a48', .1);
    p.u(V, .02, torno([0, -.05, -.04], [[.14, 0], [.14, .13], [.126, .235], [.066, .305], [0, .33]], { zf: 1.06 })); p.u(V, .05, cap([0, .225, .03], [0, .20, .112], .058, .02)); p.u(V, .06, cap([0, .262, -.03], [0, .255, -.20], .062, .014));
    p.tira(tinge(V2, .6), .012, el([0, .088, .15], [.104, .128, .165])); p.espelho(OURO, .003, cap([0, .172, .124], [.084, .15, .078], .0078), cap([.084, .15, .078], [.1, .05, .06], .0078));
    p.u(PELE2, .02, el([0, .112, .034], [.084, .085, .084])); p.u(LENCO, .02, el([0, .032, .04], [.088, .05, .084]), el([0, .05, .072], [.05, .032, .055])); p.u(LENCO2, .004, cap([-.08, .078, .06], [0, .074, .126], .007), cap([.08, .078, .06], [0, .074, .126], .007), cap([-.07, .02, .08], [.03, .045, .122], .006)); p.u(LENCO, .03, torno([0, -.09, -.005], [[.125, 0], [.09, .075]], { n: 5, amp: .06 }));
    p.espelho(M('#2a1210', 0, 0, { sujo: 0 }), .002, el([.036, .112, .098], [.029, .0135, .014], [0, .36, .24])); p.espelho(M('#6dff7a', 0, .9, { sujo: 0 }), 0, el([.036, .111, .1055], [.0195, .0078, .010], [0, .36, .24]));
    p.u(CAB2, .014, cap([-.03, .182, .082], [.076, .142, .076], .024, .014), cap([-.03, .182, .082], [-.08, .135, .066], .022, .013)); p.u(CAB3, .006, cap([-.01, .183, .101], [.062, .155, .092], .009, .005));
    for (const s of [1, -1]) { for (let i = 0; i < 5; i++) p.u(i & 1 ? CAB3 : CAB2, .008, el([s * (.104 - i * .002), .035 - i * .043, .094 + .012 * sin(i * .7)], [.0235 - i * .0012, .028, .0225 - i * .001], [0, 0, (i & 1 ? .5 : -.5)])); p.u(OURO, 0, anel([s * .096, -.158, .09], .0165, .0165, .007)); p.u(CAB2, .006, cap([s * .096, -.166, .09], [s * .094, -.208, .088], .015, .003)); }
    grava('arqueira_cabeca', p, [[-.18, -.26, -.24], [.18, .42, .21]]);
    p = new Peca(.0122); p.u(V, .02, cap([0, 0, 0], [.02, -.12, .02], .052, .046)); p.u(PELE, .01, cap([.02, -.12, .02], [.01, -.19, .1], .033, .032)); p.u(COU, .006, cap([.012, -.175, .08], [0, -.17, .2], .043, .038)); p.u(OURO, 0, anel([.004, -.172, .15], .042, .042, .008, [1.55, 0, 0])); mao(p, COU2, [0, -.165, .245]);
    p.u(MADEIRA, 0, cap([-.02, -.16, .28], [-.13, -.10, .62], .0085)); p.u(ACO, 0, cap([-.13, -.10, .62], [-.155, -.087, .69], .02, .002)); p.u(FOGO, .01, el([-.137, -.098, .64], [.034, .036, .05])); p.u(M('#f0e6cf'), 0, cx([-.03, -.155, .32], [.02, .004, .03], .003), cx([-.03, -.155, .32], [.004, .02, .03], .003));
    grava('arqueira_braco', p, [[-.22, -.26, -.08], [.1, .08, .74]]);
    // braço do arco: já vai estendido para a frente
    p = new Peca(.0122); p.u(V, .02, cap([0, 0, 0], [0, -.07, .11], .052, .046)); p.u(PELE, .01, cap([0, -.07, .11], [.01, -.085, .2], .034, .032)); p.u(COU, .006, cap([.008, -.08, .18], [.02, -.09, .31], .043, .037)); mao(p, COU2, [.02, -.085, .36]);
    const arc = [[.02, -.52, .23], [.02, -.42, .345], [.02, -.27, .41], [.02, -.085, .395], [.02, .10, .41], [.02, .25, .345], [.02, .35, .23]];
    for (let i = 0; i < 6; i++) p.u(COU2, .006, cap(arc[i], arc[i + 1], i === 0 ? .010 : i === 5 ? .019 : .021, i === 5 ? .010 : i === 0 ? .019 : .021)); p.u(OURO, .004, el(arc[0], [.018, .024, .018]), el(arc[6], [.018, .024, .018]), anel([.02, .0, .402], .023, .023, .007), anel([.02, -.17, .402], .023, .023, .007)); p.u(M('#fff0c8', 0, .35), 0, cap([.02, -.51, .235], [.02, -.085, .19], .0045), cap([.02, -.085, .19], [.02, .34, .235], .0045));
    grava('arqueira_bracoe', p, [[-.08, -.58, -.08], [.12, .42, .48]]);
    p = new Peca(.013); p.u(COU, .02, cap([0, .02, 0], [0, -.2, .01], .056, .044)); p.u(COU2, 0, anel([0, -.09, .005], .054, .054, .01)); grava('arqueira_coxa', p, [[-.1, -.28, -.1], [.1, .12, .11]]);
    p = new Peca(.013); p.u(COU2, .015, cap([0, 0, 0], [0, -.17, 0], .046, .04), el([0, -.198, .042], [.046, .04, .098])); p.u(COU, 0, torno([0, -.05, 0], [[.052, 0], [.06, .06]], {})); p.u(OURO, .004, cx([0, -.1, .043], [.022, .009, .008], .003)); grava('arqueira_canela', p, [[-.09, -.27, -.08], [.09, .08, .18]]);
  },
  mago() {
    const R1 = P('#23407e', .5), R2 = P('#36599f', .15), DOU = M('#e0a83c', .7, 0, { sujo: .35 }), PELE = M('#d9a98a', 0, 0, { sujo: .4 }), AZUL = M('#59c8ff', 0, 1);
    let p = new Peca(.0145);
    p.u(R1, 0, torno([0, 0, 0], [[.33, 0], [.25, .24], [.155, .5], [.18, .72], [.10, .87]], { n: 9, amp: .08, zf: .88, rasgo: .05 })); p.u(R2, .03, el([0, .74, 0], [.175, .13, .13]));
    p.u(R2, 0, pano([[.80, .085, .135], [.5, .075, .165], [.08, .13, .30]], .012, { n: 2, amp: .014 })); p.u(DOU, .003, cap([.088, .8, .145], [.078, .5, .175], .011), cap([.078, .5, .175], [.132, .09, .312], .011), cap([-.088, .8, .145], [-.078, .5, .175], .011), cap([-.078, .5, .175], [-.132, .09, .312], .011));
    p.u(AZUL, 0, el([0, .36, .214], [.022, .036, .014]), el([0, .23, .255], [.018, .028, .014])); p.u(COURO, 0, anel([0, .505, 0], .168, .148, .021, null, 1.3)); p.u(DOU, 0, cil([0, .505, .165], .032, .012, .008, [1.57, 0, 0])); p.u(AZUL, 0, el([0, .505, .178], [.017, .017, .01]));
    p.u(COURO, .005, cx([.155, .43, .07], [.04, .055, .028], .008, [0, .5, .1])); p.u(DOU, 0, cx([.17, .43, .092], [.016, .02, .008], .004, [0, .5, .1])); 
    p.u(R1, .02, torno([0, .76, -.01], [[.225, 0], [.205, .05], [.10, .14]], { n: 6, amp: .03, zf: .84 })); p.u(DOU, .003, anel([0, .765, -.01], .222, .188, .012)); p.u(AZUL, 0, el([0, .815, .155], [.024, .028, .016])); p.u(DOU, .003, anel([0, .815, .15], .03, .034, .008, [1.45, 0, 0]));
    p.u(R1, 0, pano([[.86, .15, -.12], [.5, .22, -.21], [.05, .30, -.32]], .0135, { n: 4, amp: .034, curva: .05 }));
    grava('mago_corpo', p, [[-.42, -.03, -.42], [.42, .98, .4]]);
    p = new Peca(.0118); rosto(p, PELE, AZUL, { barba: '#d5d8de' }); const B1 = PELO('#d5d8de'); p.u(B1, .02, el([0, .09, -.045], [.1, .12, .08])); p.u(B1, .02, cap([0, -.02, .08], [0, -.2, .115], .062, .036), cap([0, -.2, .115], [.01, -.31, .12], .036, .008), cap([.04, 0, .075], [.05, -.16, .1], .034, .014), cap([-.04, 0, .075], [-.05, -.17, .1], .034, .014)); p.espelho(B1, .008, cap([.012, .05, .105], [.065, .02, .1], .015, .007)); p.espelho(B1, .004, cap([.015, .145, .1], [.062, .15, .085], .013, .008));
    // chapéu de bico, dobrado para trás
    p.u(R1, .008, torno([0, .165, -.005], [[.225, 0], [.21, .014], [.112, .035], [.092, .12], [.058, .23]], { n: 5, amp: .03, g: [-.16, 0, .05] })); p.u(R1, .03, cap([.01, .37, -.05], [.03, .47, -.11], .055, .036), cap([.03, .47, -.11], [.07, .50, -.21], .036, .008)); p.u(DOU, 0, anel([0, .215, -.01], .106, .106, .015, [-.16, 0, .05]), anel([0, .168, -.004], .222, .222, .009, [-.16, 0, .05])); p.u(AZUL, 0, el([0, .235, .095], [.022, .028, .013]));
    grava('mago_cabeca', p, [[-.27, -.35, -.3], [.27, .56, .28]]);
    p = new Peca(.013); manga(p, R2, PELE, DOU);
    p.u(MADEIRA, .02, cap([0, -.62, .27], [.008, -.1, .27], .021), cap([.008, -.1, .27], [0, .42, .27], .021, .023)); p.u(DOU, 0, anel([0, .36, .27], .03, .03, .012), anel([.004, .02, .27], .028, .028, .01), anel([0, -.55, .27], .027, .027, .012)); p.u(DOU, .01, cap([0, .42, .27], [.085, .5, .27], .02, .017), cap([.085, .5, .27], [.075, .64, .27], .017, .005), cap([0, .42, .27], [-.085, .5, .27], .02, .017), cap([-.085, .5, .27], [-.075, .64, .27], .017, .005));
    p.u(AZUL, 0, cap([0, .49, .27], [0, .58, .27], .024, .046), cap([0, .58, .27], [0, .70, .27], .046, .004)); grava('mago_braco', p, [[-.15, -.67, -.1], [.15, .74, .36]]);
    p = new Peca(.013); mangae(p, R2, PELE, DOU); chamaMao(p, AZUL, [-.04, .07, .265]); grava('mago_bracoe', p, [[-.15, -.22, -.1], [.1, .28, .36]]);
  },
});

// ---------- peças da cripta e do porto
const LIMO = M('#5d6f4e', 0, 0, { sujo: 1, solta: .1 }), TABUA = i => tinge(M('#6e5a48', 0, 0, { sujo: 1 }), .75 + .5 * H(i, 7, 1)), CRAVO = M('#5d5a58', .6, 0, { sujo: 1 }), CABO = M('#a08c62', 0, 0, { sujo: .8 });
Object.assign(TUDO, {
  coluna0() {
    const p = new Peca(.024, .004); pedra2(p, cx([0, .1, 0], [.36, .1, .36], .03), 0, LAJE); pedra2(p, torno([0, .18, 0], [[.31, 0], [.27, .08], [.235, .14]]), 0, LAJE);
    p.u(tinge(LAJE, .95), .01, torno([0, .3, 0], [[.225, 0], [.205, 1.9]])); for (let i = 0; i < 10; i++) { const a = i / 10 * 2 * PI; p.tira(tinge(LAJE, .55), .02, cap([.232 * cos(a), .42, .232 * sin(a)], [.212 * cos(a), 2.05, .212 * sin(a)], .026)); }
    pedra2(p, torno([0, 2.16, 0], [[.215, 0], [.25, .06], [.33, .17]]), 0, LAJE); pedra2(p, cx([0, 2.4, 0], [.37, .08, .37], .02), 0, LAJE); caveirinha(p, [0, 2.27, .3], 1.7);
    p.u(NEVE, .02, el([.05, 2.49, .02], [.3, .03, .28]), el([.2, .2, .2], [.13, .025, .12])); grava('coluna_0', p, [[-.42, -.02, -.42], [.42, 2.56, .46]]);
  },
  coluna1() {
    const p = new Peca(.022, .004); pedra2(p, cx([0, .1, 0], [.36, .1, .36], .03), 0, LAJE); pedra2(p, torno([0, .18, 0], [[.31, 0], [.27, .08], [.235, .14]]), 0, LAJE);
    p.u(tinge(LAJE, .95), .01, torno([0, .3, 0], [[.225, 0], [.215, .85]])); for (let i = 0; i < 10; i++) { const a = i / 10 * 2 * PI; p.tira(tinge(LAJE, .55), .02, cap([.232 * cos(a), .42, .232 * sin(a)], [.222 * cos(a), 1.3, .222 * sin(a)], .026)); }
    p.tira(tinge(LAJE, .8), .02, cx([.13, 1.24, 0], [.3, .2, .5], .02, [0, 0, .6]), cx([-.2, 1.3, .1], [.2, .16, .3], .02, [.3, 0, -.5]));
    // o pedaço que caiu
    pedra2(p, cil([.52, .2, .34], .2, .24, .02, [1.45, .7, 0]), 0, LAJE); pedra2(p, rocha([-.42, .07, .36], .13, 4), 0, LAJE); pedra2(p, rocha([.2, .06, .55], .09, 9), 0, LAJE); p.u(NEVE, .02, el([-.02, 1.05, -.04], [.14, .03, .13]), el([.52, .4, .34], [.15, .025, .14])); grava('coluna_1', p, [[-.6, -.02, -.42], [.86, 1.4, .72]]);
  },
  tumba0() {
    const p = new Peca(.017, .004); pedra2(p, cx([0, .05, 0], [.33, .05, .58], .015), 0, LAJE); pedra2(p, cx([0, .22, 0], [.27, .15, .51], .02), 0, tinge(LAJE, .9)); for (const z of [-.3, 0, .3]) for (const s of [1, -1]) p.tira(tinge(LAJE, .5), .01, cx([s * .275, .22, z], [.02, .085, .11], .01));
    pedra2(p, cx([.05, .41, .03], [.31, .045, .56], .015, [0, .13, 0]), 0, tinge(LAJE, 1.1));
    // cavaleiro deitado na tampa
    p.u(tinge(LAJE, 1.15), .03, el([.03, .47, .02], [.12, .065, .3]), el([-.02, .5, -.35], [.07, .065, .08])); p.u(tinge(LAJE, 1.2), .01, cap([.03, .54, -.18], [.08, .53, .32], .016), cap([-.03, .545, -.12], [.11, .545, -.1], .014)); caveirinha(p, [0, .2, .53], 1.5); p.u(NEVE, .015, el([.2, .455, .3], [.1, .018, .18])); grava('tumba_0', p, [[-.4, -.02, -.64], [.46, .6, .66]]);
  },
  poste0() {
    const p = new Peca(.016, .004); for (const [x, z, h, i] of [[0, 0, 1.25, 1], [.22, .12, .85, 2], [-.2, .16, 1.0, 3]]) { p.u(TABUA(i), 0, cap([x, -.05, z], [x * 1.12, h, z], .095, .085)); p.u(LIMO, .02, torno([x, 0, z], [[.112, 0], [.105, .2], [.09, .34]], { n: 5, amp: .08 })); }
    for (let i = 0; i < 4; i++) p.u(CABO, .004, anel([.0, .72 + i * .045, .08], .315, .2, .026, [.03, 0, .04])); p.u(CABO, .01, cap([.26, .72, .22], [.36, .3, .38], .024), cap([.36, .3, .38], [.3, .05, .52], .024)); p.u(NEVE, .02, el([0, 1.33, 0], [.085, .02, .085]), el([-.225, 1.08, .16], [.08, .018, .08])); grava('poste_0', p, [[-.42, -.02, -.24], [.5, 1.4, .62]]);
  },
  barril0() {
    const p = new Peca(.015, .003); const f = torno([0, 0, 0], [[.2, 0], [.25, .28], [.2, .58]]); const m = { ...M('#7a5534', 0, 0, { sujo: .9 }) }; m.tom = (x, y, z) => .78 + .34 * H(floor((atan2(z, x) + PI) / (2 * PI) * 14), 1, 1); p.u(m, 0, f); p.tira(tinge(m, .5), .004, cil([0, .6, 0], .17, .035, .005)); for (const [y, r] of [[.08, .22], [.2, .243], [.38, .243], [.5, .222]]) p.u(CRAVO, 0, anel([0, y, 0], r, r, .015, null, 1.5));
    p.u(m, 0, cx([.42, .17, .16], [.19, .17, .17], .012, [0, .5, 0])); for (const y of [.05, .29]) p.u(tinge(m, 1.3), 0, cx([.42, y, .16], [.2, .025, .18], .008, [0, .5, 0])); p.u(CABO, .004, cap([.2, .02, .42], [.05, .03, .5], .025), anel([-.02, .03, .44], .1, .1, .026), anel([-.02, .07, .44], .09, .09, .026)); grava('barril_0', p, [[-.3, -.02, -.3], [.72, .66, .6]]);
  },
  ponte0() {
    const p = new Peca(.026, .004), Q = tinge(LAJE, .92);
    pedra2(p, cx([-.35, .3, 0], [.42, .36, .62], .03), 0, LAJE); pedra2(p, cx([-.35, .74, 0], [.46, .09, .68], .02), 0, Q);
    // o arco, pedra por pedra, até onde quebrou
    for (let i = 0; i < 5; i++) { const a = 1.62 - i * .24, R = 1.0; pedra2(p, cx([.05 + R * cos(a) * 1.05 + .06, -.42 + R * sin(a) * 1.12, 0], [.13, .16, .56 - .03 * i], .025, [0, 0, a - PI / 2]), 0, i & 1 ? LAJE : Q); }
    for (let i = 0; i < 4; i++) pedra2(p, cx([.16 + i * .2, .76 - .012 * i * i, (i & 1 ? .03 : -.02)], [.105, .07, .6 - .05 * i], .02, [0, .03 * (i - 1), -.03 * i]), 0, i & 1 ? Q : LAJE);
    pedra2(p, cx([.92, .66, -.22], [.1, .06, .22], .02, [.1, .2, -.25]), 0, LAJE);
    // parapeito dos dois lados, com falhas
    for (const z of [-.56, .56]) { for (let i = 0; i < (z < 0 ? 5 : 3); i++) pedra2(p, cx([-.68 + i * .25, .97 - (i === 2 ? .05 : 0), z], [.115, .16 - (i === 2 ? .05 : 0), .08], .02, [0, .04 * i, 0]), 0, i & 1 ? Q : LAJE); pedra2(p, cx([-.74, 1.08, z], [.11, .28, .12], .02), 0, LAJE); pedra2(p, cx([-.74, 1.39, z], [.14, .05, .15], .015), 0, Q); }
    // o que caiu na água
    pedra2(p, rocha([1.05, .06, .3], .17, 3), 0, LAJE); pedra2(p, rocha([1.35, .02, -.18], .14, 8), 0, Q); pedra2(p, cx([.78, .05, -.5], [.2, .1, .13], .03, [.3, .6, .2]), 0, LAJE);
    p.u(LIMO, .03, el([-.3, .06, .5], [.5, .08, .2]), el([.2, .84, .1], [.2, .02, .2])); p.u(NEVE, .02, el([-.4, .84, .1], [.3, .025, .3])); grava('ponte_0', p, [[-.98, -.05, -.8], [1.6, 1.5, .82]]);
  },
  barco0() {
    // casco virado de lado, com as costelas à mostra
    const p = new Peca(.026, .004); const q = (z, a) => [ (.62 * (1 - (z / 1.5) ** 2) + .06) * sin(a) + .1, .5 - .5 * (1 - .5 * (z / 1.5) ** 2) * cos(a) + (z / 1.5) ** 4 * .25, z ];
    for (let k = 0; k < 7; k++) { const z = -1.2 + k * .4; for (let i = 0; i < 6; i++) { const a0 = -1.5 + i * .5, a1 = a0 + .5; if (k > 3 && i === 5) continue; p.u(TABUA(k), .01, cap(q(z, a0), q(z, a1), .04)); } }
    for (let j = 0; j < 6; j++) { const a = -1.35 + j * .5, fim = j > 3 ? 4 + (j & 1) : 8; for (let k = 0; k < fim; k++) { const z0 = -1.4 + k * .35; p.u(TABUA(j + 9), .004, cap(q(z0, a), q(z0 + .36, a), .062)); p.u(TABUA(j + 20), .004, cap(q(z0, a + .22), q(z0 + .36, a + .22), .06)); } }
    p.u(TABUA(4), .02, cap([.1, .02, -1.45], [.1, .12, 1.42], .06), cap([.1, .1, 1.35], [.1, .95, 1.62], .07, .05), cap([.12, .2, -.2], [.45, 1.75, -.35], .06, .045)); p.u(CABO, .004, anel([.36, 1.32, -.31], .065, .065, .025)); p.u(P('#7d7566', .8), 0, pano([[1.62, .28, -.28], [1.2, .34, -.2], [.75, .24, -.24]], .012, { n: 3, amp: .05, rasgo: .25, x0: .12 }));
    p.u(LIMO, .03, el([.1, .02, .4], [.6, .1, .5])); p.u(NEVE, .02, el([-.4, .55, .1], [.1, .03, .5])); grava('barco_0', p, [[-.75, -.03, -1.55], [.9, 1.85, 1.72]]);
  },
});

const PRATEADO = M('#d5dde8', .85, 0, { sujo: .25 });
// ---------- as armas da Build: braços trocados dos três heróis
Object.assign(TUDO, {
  armas1() {
    const PRATA = M('#c9ced8', .85, 0, { sujo: .35 }), MAL = M('#5d6270', .7), V = P('#c23a2c', .4), PO = M('#4a2f20'), LAM = M('#ffb45c', .6, .3);
    let p = new Peca(.0125); p.u(MAL, .02, cap([0, 0, 0], [.02, -.21, 0], .052, .046)); p.u(PRATA, .01, el([.02, -.21, -.01], [.058, .05, .058]), cap([.018, -.215, .05], [.005, -.225, .17], .052, .042)); p.u(OURO, 0, anel([.006, -.223, .155], .047, .047, .013, [1.5, 0, 0])); mao(p, PRATA, [0, -.225, .22]);
    // machado: cabo comprido e duas folhas largas no alto
    const q = t => [0, -.225 + .96 * t, .245 + .27 * t], c = q(.68);
    p.u(PO, .004, cap(q(-.34), q(.86), .02)); p.u(OURO, 0, el(q(-.36), [.03, .03, .03]), anel(q(.5), .026, .026, .011, [.27, 0, 0]), anel(q(.84), .026, .026, .011, [.27, 0, 0])); p.u(PRATA, .008, cap(q(.56), q(.8), .036));
    for (const s of [1, -1]) { p.u(PRATA, .01, lamina([0, c[1], c[2] + s * .02], [0, c[1] + .02, c[2] + s * .19], .10, .022, { ponta: .01, lado: [0, 1, 0] })); p.u(LAM, .006, cap([0, c[1] - .16, c[2] + s * .175], [0, c[1], c[2] + s * .235], .016, .02), cap([0, c[1], c[2] + s * .235], [0, c[1] + .19, c[2] + s * .185], .02, .014)); p.u(PRATA, .008, cap([0, c[1] - .11, c[2] + s * .165], [0, c[1] + .13, c[2] + s * .175], .024)); }
    p.u(LAM, 0, lamina(q(.86), q(1.03), .03, .02, { ponta: .5 })); grava('heroi_braco2', p, [[-.1, -.62, -.1], [.12, .86, .85]]);
    // escudo torre: chapa alta e curva, com cruz de ouro
    p = new Peca(.0145); p.u(MAL, .02, cap([0, 0, 0], [-.03, -.2, .02], .052, .046), cap([-.03, -.2, .02], [-.05, -.18, .15], .046, .042));
    for (let i = -2; i <= 2; i++) p.u(i % 2 ? PRATA : MAL, .006, cx([-.07 + i * .085, -.13, .27 - .013 * i * i], [.045, .37, .018], .012, [0, i * .1, 0]));
    p.u(OURO, .004, cx([-.07, .245, .26], [.225, .022, .03], .01), cx([-.07, -.505, .26], [.225, .022, .03], .01), cx([-.285, -.13, .215], [.02, .38, .028], .01), cx([.145, -.13, .215], [.02, .38, .028], .01)); p.u(V, .004, cx([-.07, -.13, .292], [.05, .33, .008], .006)); p.u(OURO, .006, cx([-.07, -.09, .30], [.018, .2, .012], .006), cx([-.07, -.02, .30], [.12, .018, .012], .006), el([-.07, -.02, .312], [.04, .04, .02]));
    for (const x of [-.24, .1]) for (const y of [-.44, -.27, -.1, .07, .19]) p.u(OURO, 0, el([x, y, .262], [.014, .014, .012])); grava('heroi_bracoe2', p, [[-.36, -.58, -.1], [.21, .32, .38]]);
  },
  armas2() {
    const V = P('#4f9450', .4), COU = M('#8f5a36', 0, 0, { sujo: .6 }), COU2 = M('#b9814e', 0, 0, { sujo: .5 }), PELE = M('#ffd2b0', 0, 0, { sujo: 0 }), FIO = M('#ffc27a', .5, .35), NOZ = M('#6b4128', 0, 0, { sujo: .5 });
    const dir = p => { p.u(V, .02, cap([0, 0, 0], [.02, -.12, .02], .052, .046)); p.u(PELE, .01, cap([.02, -.12, .02], [.01, -.19, .1], .033, .032)); p.u(COU, .006, cap([.012, -.175, .08], [0, -.17, .2], .043, .038)); p.u(OURO, 0, anel([.004, -.172, .15], .042, .042, .008, [1.55, 0, 0])); mao(p, COU2, [0, -.165, .245]); return p; };
    const esq = p => { p.u(V, .02, cap([0, 0, 0], [0, -.07, .11], .052, .046)); p.u(PELE, .01, cap([0, -.07, .11], [.01, -.085, .2], .034, .032)); p.u(COU, .006, cap([.008, -.08, .18], [.02, -.09, .31], .043, .037)); mao(p, COU2, [.02, -.085, .36]); return p; };
    grava('arqueira_braco2', dir(new Peca(.0122)), [[-.12, -.26, -.08], [.12, .08, .36]]);
    // besta: coronha para a frente e arco de aço deitado
    let p = esq(new Peca(.0125)); p.u(NOZ, .008, cx([.05, -.045, .30], [.03, .03, .30], .014), cx([.05, -.085, .06], [.028, .055, .09], .02)); p.u(ACO, .004, cx([.05, -.012, .34], [.012, .008, .25], .004)); p.u(OURO, .004, cx([.05, -.045, .55], [.04, .04, .022], .01));
    const arc = [[-.30, -.03, .40], [-.2, -.03, .52], [-.06, -.03, .585], [.16, -.03, .585], [.30, -.03, .52], [.40, -.03, .40]]; for (let i = 0; i < 5; i++) p.u(ACO, .006, cap(arc[i], arc[i + 1], i === 0 ? .014 : .024, i === 4 ? .014 : .024)); p.u(OURO, 0, el(arc[0], [.022, .022, .022]), el(arc[5], [.022, .022, .022])); p.u(M('#fff0c8', 0, .35), 0, cap(arc[0], [.05, -.005, .22], .006), cap([.05, -.005, .22], arc[5], .006));
    p.u(MADEIRA, 0, cap([.05, .006, .22], [.05, .006, .6], .009)); p.u(FIO, 0, lamina([.05, .006, .58], [.05, .006, .71], .03, .016, { lado: [1, 0, 0], ponta: .7 })); grava('arqueira_bracoe2', p, [[-.34, -.2, -.08], [.44, .08, .74]]);
    // adagas: uma em cada mão, com o fio polido
    const adaga = (p, x, y, z) => { p.u(COU, 0, cap([x, y - .05, z - .012], [x, y + .055, z + .02], .016)); p.u(OURO, .004, cap([x, y + .05, z - .05], [x, y + .075, z + .085], .013), el([x, y - .065, z - .016], [.02, .02, .02])); p.u(ACO, .004, lamina([x, y + .06, z + .022], [x, y + .30, z + .16], .036, .016, { ponta: .5 })); p.u(FIO, 0, cap([x, y + .10, z + .05], [x, y + .28, z + .15], .010, .005)); };
    p = dir(new Peca(.0118)); adaga(p, 0, -.165, .255); grava('arqueira_braco3', p, [[-.12, -.28, -.08], [.12, .2, .5]]);
    p = esq(new Peca(.0118)); adaga(p, .02, -.085, .37); grava('arqueira_bracoe3', p, [[-.08, -.2, -.08], [.12, .28, .62]]);
  },
  armas3() {
    const R2 = P('#36599f', .15), DOU = M('#e0a83c', .7, 0, { sujo: .35 }), PELE = M('#d9a98a', 0, 0, { sujo: .4 }), AZUL = M('#59c8ff', 0, 1), GEL = M('#c4f0ff', .2, .55), COUR = M('#5b2f6e', 0, 0, { sujo: .4 }), PAG = M('#f3e6c4', 0, .15, { sujo: .1 });
    // cajado com orbe gelado
    let p = new Peca(.013); manga(p, R2, PELE, DOU); p.u(MADEIRA, .02, cap([0, -.62, .27], [.008, -.1, .27], .021), cap([.008, -.1, .27], [0, .42, .27], .021, .023)); p.u(PRATEADO, 0, anel([0, .36, .27], .03, .03, .012), anel([.004, .02, .27], .028, .028, .01), anel([0, -.55, .27], .027, .027, .012));
    for (let i = 0; i < 4; i++) { const a = i * PI / 2 + .4, x = cos(a), z = sin(a); p.u(PRATEADO, .006, cap([0, .41, .27], [x * .1, .48, .27 + z * .1], .018, .015), cap([x * .1, .48, .27 + z * .1], [x * .098, .60, .27 + z * .098], .015, .005)); }
    p.u(GEL, 0, el([0, .56, .27], [.092, .092, .092])); for (const [x, y, z, h] of [[0, 1, 0, .2], [.7, .7, .1, .16], [-.7, .75, -.1, .17], [.1, .6, .8, .13], [-.1, .6, -.8, .13]]) p.u(GEL, 0, cap([x * .06, .56 + y * .06, .27 + z * .06], [x * (.06 + h), .56 + y * (.06 + h), .27 + z * (.06 + h)], .026, .003)); p.u(AZUL, 0, el([0, .565, .345], [.045, .045, .03])); grava('mago_braco2', p, [[-.24, -.67, -.1], [.24, .88, .5]]);
    // grimório aberto na outra mão
    p = new Peca(.013); mangae(p, R2, PELE, DOU);
    for (const s of [1, -1]) { p.u(COUR, .004, cx([-.04 + s * .10, .055, .29], [.105, .012, .13], .008, [-.35, 0, s * .22])); p.u(PAG, .004, cx([-.04 + s * .095, .078, .285], [.092, .014, .115], .008, [-.35, 0, s * .22])); p.u(DOU, 0, el([-.04 + s * .19, .125, .37], [.018, .014, .018]), el([-.04 + s * .195, .04, .185], [.018, .014, .018])); for (let i = 0; i < 3; i++) p.u(AZUL, 0, cx([-.04 + s * .095, .1 + (i - 1) * .02, .285 + (i - 1) * .055], [.055 - i * .01, .005, .009], .003, [-.35, 0, s * .22])); }
    p.u(DOU, .004, cap([-.04, .0, .17], [-.04, .085, .40], .016)); grava('mago_bracoe2', p, [[-.3, -.22, -.1], [.22, .24, .48]]);
  },
});

const quais = process.argv[2] ? [process.argv[2]] : Object.keys(TUDO);
for (const q of quais) TUDO[q]();
