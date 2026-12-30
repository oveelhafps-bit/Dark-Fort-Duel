-- Banco do online (Cloudflare D1). Sem e-mail, senha, IP ou qualquer dado pessoal.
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
