// Discord de mentira para testes/discord.gd: confere o que o jogo manda e fecha depois de 16 s
const net = require('net');
const manda = (s, t, d) => { const r = Buffer.from(JSON.stringify(d)), h = Buffer.alloc(8); h.writeInt32LE(t, 0); h.writeInt32LE(r.length, 4); s.write(Buffer.concat([h, r])); };
net.createServer(s => {
  let b = Buffer.alloc(0);
  s.on('error', () => {});
  s.on('data', d => {
    b = Buffer.concat([b, d]);
    while (b.length >= 8 && b.length >= 8 + b.readInt32LE(4)) {
      const t = b.readInt32LE(0), n = b.readInt32LE(4), j = JSON.parse(b.slice(8, 8 + n)); b = b.slice(8 + n);
      console.log(t, JSON.stringify(j));
      if (t === 0) { manda(s, 1, { cmd: 'DISPATCH', evt: 'READY' }); manda(s, 3, { oi: 1 }); }
      if (t === 1) manda(s, 1, { cmd: j.cmd, evt: null });
    }
  });
}).listen('\\\\.\\pipe\\dfd-teste');
setTimeout(() => process.exit(), 16500);
