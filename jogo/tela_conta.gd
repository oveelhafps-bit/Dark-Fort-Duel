extends RefCounted
## A janela de cadastro e login. É página de verdade (HTML) por cima do jogo: assim o teclado do celular abre
## direito e o próprio aparelho se oferece para guardar a senha. A senha é embaralhada aqui (PBKDF2) e só a "prova" sai.

const JS := """
window.DFD ||= (() => {
	const est = document.createElement('style');
	est.textContent = `
	#dfd{position:fixed;inset:0;z-index:9;display:flex;overflow:auto;-webkit-overflow-scrolling:touch;background:rgba(4,3,8,.72);touch-action:pan-y;
		padding:12px max(12px,env(safe-area-inset-right)) 12px max(12px,env(safe-area-inset-left));box-sizing:border-box;font:600 17px/1.35 'Trebuchet MS','Avenir Next',system-ui,sans-serif;color:#f3e6cf}
	#dfd *{box-sizing:border-box}
	#dfd form{margin:auto;width:min(430px,100%);background:linear-gradient(#17131f,#0d0b13);border:1.5px solid rgba(255,190,110,.42);border-radius:18px;padding:16px 20px 18px;box-shadow:0 14px 50px #000b;position:relative}
	#dfd h2{margin:0 40px 8px 0;font:700 27px/1.15 Georgia,'Times New Roman',serif;color:#ffc46b}
	#dfd p{margin:6px 0 10px;font-size:15px;color:#cdbfa9}
	#dfd label{display:block;margin:9px 0 4px;font-size:15px;color:#e4d6bd}
	#dfd input{width:100%;height:46px;border-radius:11px;border:1.5px solid rgba(255,255,255,.24);background:#08070c;color:#fff;font:600 18px/1 inherit;font-family:inherit;padding:0 13px;outline:0;-webkit-user-select:text;user-select:text}
	#dfd input:focus{border-color:#ff9a3c;box-shadow:0 0 0 3px rgba(255,130,40,.28)}
	#dfd button{width:100%;min-height:48px;margin-top:12px;border-radius:12px;font:700 18px/1.2 inherit;font-family:inherit;color:#f3e6cf;background:#1b1724;border:1.5px solid rgba(255,255,255,.24);cursor:pointer}
	#dfd button.forte{background:linear-gradient(#e0671c,#a5330c);border-color:#ffc46b;color:#fff}
	#dfd [hidden]{display:none!important}
	#dfd button.perigo{color:#ff9c8d;border-color:rgba(255,90,70,.5)}
	#dfd button:disabled{opacity:.55}
	#dfd button:focus-visible{outline:3px solid #ffc46b}
	#dfd .x{position:absolute;top:10px;right:10px;width:44px;min-height:44px;margin:0;font-size:22px;background:none;border:0}
	#dfd .erro{color:#ff9c8d;min-height:0;margin:10px 0 0;font-weight:700}
	#dfd .linha{display:flex;gap:10px} #dfd .linha button{flex:1}
	#dfd ol{margin:8px 0 4px;padding:0;list-style:none;counter-reset:n} #dfd li{counter-increment:n;display:flex;gap:11px;align-items:flex-start;margin:0 0 9px;font-size:16px}
	#dfd li::before{content:counter(n);flex:0 0 26px;height:26px;border-radius:50%;background:#c4501a;color:#fff;text-align:center;line-height:26px;font-size:15px}
	#dfd li b{color:#ffc46b}
	#dfd .linha label{flex:1;min-width:0} @media (max-width:599px){#dfd .linha:has(label){display:block}}
	@media (max-height:520px) and (min-width:600px){
		#dfd{padding-top:8px;padding-bottom:8px} #dfd form{width:min(700px,100%);padding:11px 18px 13px} #dfd h2{font-size:23px;margin-bottom:3px}
		#dfd p{margin:3px 0 5px;font-size:14px} #dfd label{margin:5px 0 2px} #dfd input{height:42px} #dfd button{min-height:44px;margin-top:10px} #dfd .x{margin:0;top:4px}
		#dfd ol{columns:2;column-gap:22px} #dfd li{break-inside:avoid;font-size:15px}
		#dfd .fim{display:flex;gap:10px;flex-direction:row-reverse} #dfd .fim>*{flex:1}
	}
	#dfd dl{display:grid;grid-template-columns:1fr auto;gap:3px 14px;margin:10px 0 2px;padding:10px 14px;border-radius:12px;background:#08070c}
	#dfd dt{color:#cdbfa9} #dfd dd{margin:0;color:#ffc46b;font-weight:700}`;
	document.head.append(est);
	let cb = null, caixa = null, dados = {}, foi = null;
	const el = (t, p = {}, ...f) => { const e = document.createElement(t); Object.assign(e, p); e.append(...f); return e; };
	const hex = (b) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');
	const prova = async (login, senha) => {
		const c = new TextEncoder(), k = await crypto.subtle.importKey('raw', c.encode(senha.normalize('NFC')), 'PBKDF2', false, ['deriveBits']);
		return hex(await crypto.subtle.deriveBits({ name: 'PBKDF2', hash: 'SHA-256', salt: c.encode('dark-fort-duel/' + login), iterations: 600000 }, k, 256));
	};
	const fecha = () => { if (!caixa) return; caixa.remove(); caixa = null; scrollTo(0, 0); foi?.focus?.(); };
	const manda = (d) => cb(JSON.stringify(d));
	const erro = (s, caiu) => { if (!caixa) return;
		// O servidor falhou, e não a pessoa: ninguém fica sem jogar por isso
		const p = caixa.querySelector('.porta'); if (p) p.hidden = !caiu;
		 caixa.querySelector('.erro').textContent = s; caixa.querySelectorAll('button').forEach((b) => b.disabled = false); };
	const porta = () => dados.obrigatorio ? [Object.assign(botao('Jogar sem conta desta vez', 'porta', () => { fecha(); manda({ acao: 'passa' }); }), { hidden: true })] : [];
	const espera = () => { erro(''); caixa.querySelectorAll('button').forEach((b) => b.disabled = true); };
	const campo = (nome, rotulo, senha, auto) => el('label', {}, rotulo, el('input', { name: nome, type: senha ? 'password' : 'text', autocomplete: auto, autocapitalize: 'none', spellcheck: false, maxLength: senha ? 72 : 20, enterKeyHint: 'next' }));
	const botao = (s, classe, f) => el('button', { type: f ? 'button' : 'submit', textContent: s, className: classe, onclick: f || null });
	const passo = (s) => { const li = el('li'), d = el('div'); s.split('*').forEach((x, i) => d.append(i % 2 ? el('b', { textContent: x }) : x)); li.append(d); return li; };
	const apple = /iPhone|iPad|iPod/.test(navigator.userAgent) || (/Macintosh/.test(navigator.userAgent) && navigator.maxTouchPoints > 1);
	const PASSOS = apple ? ['Abra este jogo no *Safari*.', 'Toque em *Compartilhar* (o quadrado com a seta para cima). Não achou? Toque antes nos *três pontinhos*.', 'Desça a lista e toque em *Adicionar à Tela de Início*.', 'Se aparecer *Abrir como App*, deixe ligado. Toque em *Adicionar*.', 'Abra pelo ícone novo, com o celular *deitado*.']
		: ['Abra este jogo no *Chrome*.', 'Toque nos *três pontinhos*, no canto de cima.', 'Toque em *Adicionar à tela inicial* (ou *Instalar app*) e confirme.', 'Abra pelo ícone novo, com o celular *deitado*.'];
	const TELAS = {
		app: () => ['Virar app no celular', [el('ol', {}, ...PASSOS.map(passo)), ...(apple ? [el('p', { textContent: dados.login ? 'O app começa do zero: entre nele com a sua conta (' + dados.login + ') e seu progresso volta.' : 'O app começa do zero, porque o iPhone separa ele do Safari. Crie uma conta antes e entre com ela no app: seu progresso vai junto.' })] : [])],
			[...(apple && !dados.login ? [botao('Criar conta primeiro', 'forte', () => mostra('cria'))] : []), botao('Entendi', '', () => { fecha(); manda({ acao: 'fechou' }); })], null],
		entra: () => ['Entrar na conta', [el('div', { className: 'linha' }, campo('login', 'Login', false, 'username'), campo('senha', 'Senha', true, 'current-password'))],
			[botao('Entrar', 'forte'), botao('Criar conta nova', '', () => mostra('cria')), ...porta()],
			async (v) => ({ acao: 'entra', login: v.login, prova: await prova(v.login, v.senha) })],
		cria: () => ['Criar conta', [el('p', { textContent: (dados.obrigatorio ? 'Crie sua conta para jogar, é rápido. Ela guarda' : 'Guarda') + ' seu progresso e leva para qualquer aparelho. Não pedimos e-mail: anote a senha, porque sem ela não dá para recuperar a conta.' }),
			campo('login', 'Login (3 a 20 letras ou números)', false, 'username'), el('div', { className: 'linha' }, campo('senha', 'Senha (8 letras ou mais)', true, 'new-password'), campo('senha2', 'Repita a senha', true, 'new-password'))],
			[botao('Criar conta', 'forte'), botao('Já tenho conta', '', () => mostra('entra')), ...porta()],
			async (v) => ({ acao: 'cria', login: v.login, prova: await prova(v.login, v.senha) })],
		painel: () => ['Conta: ' + dados.login, [el('p', { textContent: dados.recado }), ...(dados.numeros ? [el('dl', {}, ...dados.numeros.flatMap(([a, b]) => [el('dt', { textContent: a }), el('dd', { textContent: b })]))] : [])],
			[el('div', { className: 'linha' }, botao('Trocar senha', '', () => mostra('senha')), botao('Sair', '', () => { espera(); manda({ acao: 'sai' }); })), botao('Apagar conta', 'perigo', () => mostra('apaga'))], null],
		senha: () => ['Trocar senha', [el('input', { name: 'usuario', autocomplete: 'username', value: dados.login, hidden: true, readOnly: true }), campo('antiga', 'Senha de agora', true, 'current-password'), el('div', { className: 'linha' }, campo('senha', 'Senha nova (8 ou mais)', true, 'new-password'), campo('senha2', 'Repita a senha nova', true, 'new-password'))],
			[botao('Trocar', 'forte'), botao('Voltar', '', () => mostra('painel'))],
			async (v) => ({ acao: 'senha', prova: await prova(dados.login, v.antiga), nova: await prova(dados.login, v.senha) })],
		apaga: () => ['Apagar conta', [el('p', { textContent: 'Apaga a conta, os pontos e o lugar no ranking. Não tem volta. O progresso continua só neste aparelho.' }), campo('antiga', 'Senha', true, 'current-password')],
			[botao('Apagar para sempre', 'perigo'), botao('Voltar', '', () => mostra('painel'))],
			async (v) => ({ acao: 'apaga', prova: await prova(dados.login, v.antiga) })],
		escolhe: () => ['Qual progresso fica?', [el('p', { textContent: 'Este aparelho está mais adiantado do que a conta. O outro progresso será trocado.' })],
			[botao('O deste aparelho', 'forte', () => { espera(); manda({ acao: 'fica', qual: 'aqui' }); }), botao('O da conta', '', () => { espera(); manda({ acao: 'fica', qual: 'conta' }); })], null],
	};
	const mostra = (tela) => {
		const [titulo, meio, fim, envia] = TELAS[tela]();
		const f = el('form', { noValidate: true, autocomplete: 'on' }, el('h2', { textContent: titulo }), ...meio, el('div', { className: 'erro', role: 'alert' }), el('div', { className: 'fim' }, ...fim));
		if (tela !== 'escolhe' && !dados.obrigatorio) f.append(el('button', { type: 'button', className: 'x', textContent: '\\u00d7', ariaLabel: 'Fechar', onclick: () => { fecha(); manda({ acao: 'fechou' }); } }));
		f.onsubmit = async (e) => {
			e.preventDefault();
			if (!envia || f.querySelector('button').disabled) return;
			const v = Object.fromEntries(new FormData(f));
			if ('login' in v) {
				v.login = v.login.trim().toLowerCase();
				if (!/^[a-z0-9._-]{3,20}$/.test(v.login)) return erro('O login precisa de 3 a 20 letras sem acento, números, ponto ou traço.');
			}
			if (tela !== 'entra' && 'senha' in v && [...v.senha].length < 8) return erro('A senha precisa de 8 letras ou mais.');
			if ('senha2' in v && v.senha !== v.senha2) return erro('As duas senhas não são iguais.');
			if (v.senha === '' || v.antiga === '') return erro('Escreva a senha.');
			espera();
			document.activeElement?.blur();
			try { manda(await envia(v)); } catch { erro('Este navegador não conseguiu proteger a senha.'); }
		};
		if (!caixa) { foi = document.activeElement; caixa = el('div', { id: 'dfd', role: 'dialog', ariaModal: 'true' }); document.body.append(caixa); }
		caixa.replaceChildren(f);
	};
	return { abre: (tela, d, f) => { cb = f; dados = JSON.parse(d); mostra(tela); }, erro, fecha, aberta: () => !!caixa };
})();
"""

signal pediu(d: Dictionary)
var _volta_js
var _tela


static func tem() -> bool:
	return OS.has_feature("web")


func abre(qual: String, dados := {}) -> void:
	if _tela == null:
		JavaScriptBridge.eval(JS, true)
		_tela = JavaScriptBridge.get_interface("DFD")
		_volta_js = JavaScriptBridge.create_callback(func(a: Array):
			var d = JSON.parse_string(str(a[0]))
			if d is Dictionary:
				pediu.emit(d))
	_tela.abre(qual, JSON.stringify(dados), _volta_js)


## O jogo já foi aberto pelo ícone da tela de início?
static func ja_e_app() -> bool:
	return not tem() or JavaScriptBridge.eval("!!navigator.standalone||matchMedia('(display-mode: standalone)').matches", true) == true


func erro(s: String, caiu := false) -> void:
	if _tela != null:
		_tela.erro(s, caiu)


func fecha() -> void:
	if _tela != null:
		_tela.fecha()
