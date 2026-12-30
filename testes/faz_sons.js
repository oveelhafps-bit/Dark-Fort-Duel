// Cria todos os sons e a música do jogo por conta própria (nada baixado, nada com dono).
// Rodar: node testes/faz_sons.js
const fs = require('fs'), path = require('path');
const R = 22050, PASTA = path.join(__dirname, '..', 'som');
fs.mkdirSync(PASTA, { recursive: true });
let semente = 7;
const rnd = () => ((semente = (semente * 16807) % 2147483647) / 2147483647) * 2 - 1;
const novo = s => new Float32Array(Math.round(s * R));
const env = (t, a, d) => (t < 0 ? 0 : t < a ? t / a : Math.exp(-(t - a) / d));

function soma(b, em, dur, f) {
  const i0 = Math.round(em * R), n = Math.round(dur * R);
  for (let i = 0; i < n; i++) { const k = i0 + i; if (k >= 0 && k < b.length) b[k] += f(i / R); }
}
// Ruído filtrado: "corte" pode mudar com o tempo
function ruido(b, em, dur, vol, a, d, corte, agudo = 0) {
  let y = 0, z = 0;
  soma(b, em, dur, t => {
    const c = 1 - Math.exp(-2 * Math.PI * corte(t) / R);
    y += c * (rnd() - y);
    z += (1 - Math.exp(-2 * Math.PI * agudo / R)) * (y - z);
    return (agudo ? y - z : y) * vol * env(t, a, d);
  });
}
function tom(b, em, dur, vol, a, d, freq, onda = Math.sin) {
  let fase = 0;
  soma(b, em, dur, t => { fase += 2 * Math.PI * freq(t) / R; return onda(fase) * vol * env(t, a, d); });
}
const serra = f => { const x = f / (2 * Math.PI); return 2 * (x - Math.floor(x + 0.5)); };
function sino(b, em, f, vol, d) {
  [[0.5, 1, 1.6], [1, .8, 1], [1.19, .55, .8], [1.5, .4, .6], [2, .5, .5], [2.74, .3, .3], [3.76, .2, .2], [5.4, .12, .1]].forEach(([m, v, k]) =>
    tom(b, em, d * 4, vol * v * .4, .002, d * k, () => f * m));
}
function eco(b, tempo, volta, vezes) {
  const s = Float32Array.from(b);
  for (let v = 1; v <= vezes; v++) { const n = Math.round(tempo * v * R), g = volta ** v; for (let i = n; i < b.length; i++) b[i] += s[i - n] * g; }
}
function grava(nome, b, pico, laco) {
  let m = 0; for (const x of b) m = Math.max(m, Math.abs(x));
  const g = pico / m, n = b.length, extra = laco ? 68 : 0;
  if (!laco) for (let i = 0; i < 200; i++) b[n - 1 - i] *= i / 200;
  const w = Buffer.alloc(44 + n * 2 + extra);
  w.write('RIFF', 0); w.writeUInt32LE(36 + n * 2 + extra, 4); w.write('WAVEfmt ', 8); w.writeUInt32LE(16, 16);
  w.writeUInt16LE(1, 20); w.writeUInt16LE(1, 22); w.writeUInt32LE(R, 24); w.writeUInt32LE(R * 2, 28); w.writeUInt16LE(2, 32); w.writeUInt16LE(16, 34);
  w.write('data', 36); w.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) w.writeInt16LE(Math.round(Math.tanh(b[i] * g * 1.1) / Math.tanh(1.1) * 32000), 44 + i * 2);
  if (laco) { // marca de repetição, que o Godot lê sozinho
    const o = 44 + n * 2; w.write('smpl', o); w.writeUInt32LE(60, o + 4); w.writeUInt32LE(1, o + 8 + 28);
    w.writeUInt32LE(0, o + 44 + 8); w.writeUInt32LE(n - 1, o + 44 + 12);
  }
  fs.writeFileSync(path.join(PASTA, nome + '.wav'), w);
}
let b;
b = novo(.22); ruido(b, 0, .2, 1, .004, .05, t => 5000 - 14000 * t, 900); tom(b, 0, .08, .35, .001, .02, t => 420 - 1800 * t); grava('flecha', b, .5);
b = novo(.6); tom(b, 0, .4, 1, .001, .09, t => 130 - 150 * t); ruido(b, 0, .3, .9, .001, .05, () => 2600); ruido(b, .02, .4, .5, .02, .1, t => 4000 - 6000 * t, 700); grava('balista', b, .8);
b = novo(.8); ruido(b, 0, .75, 1, .06, .2, t => 500 + 1500 * Math.exp(-t * 6)); tom(b, 0, .5, .5, .02, .15, t => 90 - 50 * t); grava('fogo', b, .75);
b = novo(2.2); sino(b, 0, 196, 1, .55); ruido(b, 0, .05, .4, .001, .01, () => 5000); grava('sino', b, .6);
b = novo(.4); ruido(b, 0, .12, .8, .002, .03, () => 7000, 1500); [1870, 2630, 3410, 4720].forEach((f, i) => tom(b, .015, .35, .28 / (i + 1), .001, .08, () => f)); grava('espada', b, .5);
b = novo(1.5); tom(b, 0, 1, 1.2, .002, .3, t => 95 * Math.exp(-t * 2.2) + 32); ruido(b, 0, 1.4, 1, .004, .32, t => 300 + 3800 * Math.exp(-t * 7)); [980, 1510, 2240].forEach(f => tom(b, 0, .6, .15, .001, .16, () => f)); grava('golpe', b, .95);
b = novo(1.2); ruido(b, 0, 1.1, 1, .12, .3, t => 350 + 1400 * Math.exp(-t * 3)); tom(b, 0, 1, .5, .05, .35, t => 60 + 25 * t); grava('muralha', b, .8);
b = novo(.4); [0, .05, .09, .16, .2].forEach((t, i) => { tom(b, t, .08, .7 - i * .1, .001, .014, () => 820 + 260 * ((i * 7) % 4)); ruido(b, t, .05, .5, .001, .01, () => 3500, 600); }); grava('morte', b, .5);
b = novo(.8); [0, .17, .34].forEach((t, i) => { tom(b, t, .25, 1, .001, .045, x => 170 + i * 25 - 300 * x); ruido(b, t, .2, .8, .001, .03, () => 1900); tom(b, t, .2, .18, .001, .05, () => 1450 + i * 120); }); grava('constroi', b, .75);
b = novo(.12); tom(b, 0, .1, 1, .001, .018, () => 640); ruido(b, 0, .03, .3, .001, .006, () => 4000); grava('toque', b, .35);
b = novo(.3); tom(b, 0, .12, .6, .004, .05, () => 150, serra); tom(b, .13, .15, .6, .004, .05, () => 120, serra); grava('nao', b, .35);
b = novo(2.2); [[1, 1], [1.5, .5], [2, .5], [3, .25]].forEach(([m, v]) => { let y = 0; let f = 0; soma(b, 0, 2.1, t => { f += 2 * Math.PI * (98 * m * (1 - .12 * Math.exp(-t * 9)) + Math.sin(t * 30) * .6) / R; y += .12 * (serra(f) - y); return y * v * Math.min(t / .15, 1) * (t < 1.3 ? 1 : Math.exp(-(t - 1.3) * 5)); }); }); eco(b, .19, .35, 3); grava('onda', b, .6);
b = novo(2.4); { let y = 0, f = 0; soma(b, 0, 2.2, t => { f += 2 * Math.PI * (62 - 14 * t) / R; const g = serra(f) * (.6 + .4 * Math.sin(t * 2 * Math.PI * 27)) + rnd() * .5; y += (.06 + .10 * Math.sin(Math.min(t * 2, 3.1))) * (g - y); return y * Math.min(t / .1, 1) * Math.exp(-Math.max(t - .7, 0) * 2.4); }); } eco(b, .23, .4, 3); grava('rei', b, .9);
b = novo(1.1); tom(b, 0, 1, 1, .002, .28, t => 74 - 26 * t); ruido(b, 0, .5, .6, .002, .1, () => 700); tom(b, .02, .8, .3, .01, .25, t => 330 - 170 * t); grava('perdeu_chama', b, .85);
b = novo(1); tom(b, 0, .9, .8, .01, .25, t => 300 - 200 * t, serra); ruido(b, 0, .5, .5, .01, .12, () => 1200); grava('heroi_caiu', b, .6);
b = novo(1.1); [523, 784, 1047].forEach((f, i) => sino(b, i * .07, f, .5, .16)); ruido(b, 0, .3, .3, .01, .08, () => 6000, 2000); grava('forja', b, .55);
b = novo(4.5); [[0, 294], [.22, 349], [.44, 440], [.8, 587]].forEach(([t, f]) => { sino(b, t, f, .6, .5); tom(b, t, 2.5, .22, .05, .9, () => f / 2, serra); }); tom(b, .8, 2, 1, .002, .5, t => 73 - 10 * t); eco(b, .27, .35, 4); grava('vitoria', b, .8);
b = novo(4.5); [[0, 220], [.45, 208], [.9, 175], [1.5, 147]].forEach(([t, f]) => { sino(b, t, f, .6, .6); tom(b, t, 2, .2, .1, .7, () => f / 2, serra); }); eco(b, .31, .4, 4); grava('derrota', b, .75);

// Música: ré menor, lenta, tambor de guerra e coro grave. 16 compassos que se emendam.
const BPM = 72, T = 60 / BPM, C = T * 4, N = 16, dur = C * N, cauda = 5;
b = novo(dur + cauda);
const nota = n => 440 * 2 ** ((n - 69) / 12);
const acordes = [[38, 53, 57, 62], [38, 53, 57, 62], [34, 53, 58, 62], [34, 50, 58, 65], [31, 50, 55, 58], [31, 50, 58, 62], [33, 52, 57, 61], [33, 52, 57, 64]];
for (let c = 0; c < N; c++) {
  const ac = acordes[c % 8];
  ac.forEach((n, i) => [-.35, .35].forEach(des => {
    let f = Math.abs(rnd()) * 6, y = 0; const fr = nota(n) * (1 + des / 180);
    soma(b, c * C, C + 1.2, t => { f += 2 * Math.PI * fr * (1 + .002 * Math.sin(t * 4.5 + i)) / R; y += (i ? .035 : .05) * (serra(f) - y); return y * (i ? .5 : .8) * Math.min(t / .9, 1) * (t < C ? 1 : Math.max(0, 1 - (t - C) / 1.2)); });
  }));
  const bumbo = (t, v) => { tom(b, c * C + t, .8, v, .002, .2, x => 58 + 50 * Math.exp(-x * 22)); ruido(b, c * C + t, .15, v * .35, .001, .03, () => 900); };
  bumbo(0, 1.1); bumbo(T * 2.5, .6); bumbo(T * 3, .8);
  if (c >= 8) { bumbo(T * 1.5, .5); for (let k = 0; k < 8; k++) ruido(b, c * C + k * T / 2, .09, k % 2 ? .10 : .17, .001, .02, () => 6500, 2500); }
}
const mel = [[0, 74, 2], [2, 77, 1], [3, 76, 1], [4, 74, 3], [8, 70, 2], [10, 74, 2], [12, 77, 2], [14, 74, 2], [16, 70, 2], [18, 67, 2], [20, 70, 2], [22, 74, 2], [24, 73, 3], [27, 76, 1], [28, 69, 4]];
mel.forEach(([em, n, d]) => { sino(b, em * T, nota(n) / 2, .16, .5); tom(b, (32 + em) * T, d * T + .5, .16, .12, d * T * .7, t => nota(n) * (1 + .004 * Math.sin(t * 31))); });
eco(b, T * .75, .3, 3);
const fim = Math.round(dur * R);
for (let i = fim; i < b.length; i++) b[i - fim] += b[i]; // a cauda entra no começo: não dá para ouvir a emenda
// Desde 30/12 as músicas são as de testes/faz_musica.py; esta ficou só de lembrança.
for (const f of fs.readdirSync(PASTA).filter(f => f.endsWith('.wav'))) console.log(f, (fs.statSync(path.join(PASTA, f)).size / 1024 | 0) + ' KB');

// Obelisco, Caldeirão, Inchado, Dragão, golpes dos rivais e Bruxa
b = novo(.5); for (let i = 0; i < 9; i++) ruido(b, i * .022 + .012 * rnd(), .05, 1 - i * .08, .001, .012, () => 8500, 2200); tom(b, 0, .3, .35, .001, .06, t => 1900 - 5200 * t, serra); ruido(b, 0, .4, .5, .002, .09, t => 3000 - 5500 * t, 300); grava('raio', b, .5);
b = novo(.7); ruido(b, 0, .5, .8, .01, .1, t => 2600 - 3600 * t, 200); for (let i = 0; i < 7; i++) { const f = 240 + 90 * i + 60 * rnd(); tom(b, .06 + i * .06, .09, .55, .004, .03, t => f + 2600 * t); } grava('acido', b, .5);
b = novo(1); tom(b, 0, .7, 1, .002, .16, t => 120 * Math.exp(-t * 4) + 30); ruido(b, 0, .8, 1, .002, .14, t => 500 + 3000 * Math.exp(-t * 9)); for (let i = 0; i < 8; i++) ruido(b, .08 + i * .05, .08, .5, .003, .02, () => 1500, 200); grava('estouro', b, .75);
b = novo(2.2); let fz = 0; soma(b, 0, 2, t => { const f = 74 + 40 * Math.sin(Math.min(t * 2.2, 3.1)) + 9 * Math.sin(t * 61); fz += 2 * Math.PI * f / R; return (serra(fz) * .6 + serra(fz * 1.51) * .35 + rnd() * .35) * env(t, .16, .62); }); ruido(b, .1, 1.8, .9, .2, .5, t => 900 + 900 * Math.sin(t * 2)); eco(b, .13, .35, 3); grava('dragao', b, .8);
b = novo(1.9); for (const m of [1, 1.06, 1.5, 1.59]) tom(b, 0, 1.6, .4, .25, .5, t => 110 * m * (1 + .5 * t)); ruido(b, 0, 1.6, .7, .5, .3, t => 400 + 2600 * t, 200); eco(b, .17, .4, 3); grava('feitico', b, .7);
b = novo(1); [660, 880, 1320].forEach((f, i) => tom(b, i * .07, .8, .4, .02, .22, () => f)); ruido(b, 0, .6, .15, .1, .15, () => 6000, 2500); grava('cura', b, .45);
