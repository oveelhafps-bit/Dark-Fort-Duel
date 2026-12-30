-- Banco do online (Cloudflare D1). Sem e-mail, IP ou qualquer dado pessoal.
-- Da senha só existe um resumo com sal, feito em cima do que o aparelho já embaralhou: a senha nunca chega aqui.
CREATE TABLE IF NOT EXISTS jogadores (
	id TEXT PRIMARY KEY,
	chave TEXT NOT NULL,           -- resumo SHA-256; a chave de verdade só existe no aparelho
	nome TEXT NOT NULL,
	pontos INTEGER NOT NULL DEFAULT 1000,
	jogos INTEGER NOT NULL DEFAULT 0,
	vitorias INTEGER NOT NULL DEFAULT 0,
	rosto INTEGER NOT NULL DEFAULT 1,
	visto INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS por_pontos ON jogadores (pontos DESC, id) WHERE jogos > 0;

CREATE TABLE IF NOT EXISTS partidas (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	jogador TEXT NOT NULL,
	versao INTEGER NOT NULL,
	mapa INTEGER NOT NULL,
	pontos INTEGER NOT NULL,
	fim INTEGER NOT NULL,          -- passo em que a partida acabou
	forja TEXT NOT NULL,
	ordens TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS por_nivel ON partidas (versao, pontos);
CREATE INDEX IF NOT EXISTS por_dono ON partidas (jogador, id);

-- Um bilhete por duelo pedido: sem ele, ninguém manda resultado. Só existe um por jogador.
CREATE TABLE IF NOT EXISTS bilhetes (
	jogador TEXT PRIMARY KEY,
	id TEXT NOT NULL,
	mapa INTEGER NOT NULL,
	contra INTEGER NOT NULL,       -- pontos do rival; 0 quando foi o computador
	criado INTEGER NOT NULL
);

-- Modo Sem Fim: a melhor onda de cada um. "bilhete" e "abriu" são da partida em andamento.
CREATE TABLE IF NOT EXISTS semfim (
	jogador TEXT PRIMARY KEY,
	onda INTEGER NOT NULL DEFAULT 0,
	mortes INTEGER NOT NULL DEFAULT 0,
	bilhete TEXT,
	abriu INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS por_onda ON semfim (onda DESC, mortes DESC, jogador) WHERE onda > 0;

-- Desafio do Dia: um só registro por pessoa, com o dia dele. Num dia novo, começa do zero.
CREATE TABLE IF NOT EXISTS desafio (
	jogador TEXT PRIMARY KEY,
	dia INTEGER NOT NULL,
	onda INTEGER NOT NULL DEFAULT 0,
	mortes INTEGER NOT NULL DEFAULT 0,
	bilhete TEXT,
	abriu INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS do_dia ON desafio (dia, onda DESC, mortes DESC, jogador) WHERE onda > 0;

-- Conta com login e senha: leva o progresso de um aparelho para o outro.
CREATE TABLE IF NOT EXISTS contas (
	login TEXT PRIMARY KEY,        -- em minúsculas; não aparece para os outros jogadores
	jogador TEXT NOT NULL UNIQUE,
	sal TEXT NOT NULL,
	senha TEXT NOT NULL,           -- SHA-256 de sal + prova (a prova é PBKDF2 da senha, feito no aparelho)
	erros INTEGER NOT NULL DEFAULT 0,
	trava INTEGER NOT NULL DEFAULT 0, -- até quando não aceita tentativa
	progresso TEXT NOT NULL DEFAULT '{}',
	versao INTEGER NOT NULL DEFAULT 1,
	criada INTEGER NOT NULL,
	visto INTEGER NOT NULL DEFAULT 0, -- última vez que abriu o jogo ou guardou
	dono INTEGER NOT NULL DEFAULT 0   -- 1: vê quantos jogadores o jogo tem (só se muda direto no banco)
);
CREATE INDEX IF NOT EXISTS por_visto ON contas (visto);
CREATE INDEX IF NOT EXISTS por_criada ON contas (criada);

-- Uma chave por aparelho que entrou com a senha
CREATE TABLE IF NOT EXISTS sessoes (
	chave TEXT PRIMARY KEY,        -- resumo SHA-256
	jogador TEXT NOT NULL,
	criada INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS por_aparelho ON sessoes (jogador, criada);
