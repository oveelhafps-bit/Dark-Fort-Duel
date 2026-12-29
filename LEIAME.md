# Dark Fort Duel

Tower defense medieval sombrio com duelo, para celular na horizontal. Godot 4.8.

## Jogar
Dois cliques em `Jogar Dark Fort Duel.bat`.

## Como é
- Segure 10 ondas sem deixar a chama apagar. Quem apagar primeiro perde; se as duas resistirem, vence a chama maior.
- Matar rende ouro (torres) e almas (monstros mandados para o rival).
- O herói anda até onde você tocar, segura até 2 inimigos na estrada e tem 2 poderes.

## Pastas
- `regras/`: a partida, sem nada de tela. Todos os números estão em `dados.gd`.
- `jogo/`: tela e toque (`principal.gd`) e desenhos provisórios (`desenho.gd`).
- `testes/`: `regras.gd` (regras), `simula.gd` (equilíbrio, computador contra computador) e `fotos.gd` (joga pela tela e tira fotos).
- `fontes/`: Grenze Gotisch e Alegreya Sans, grátis pela licença SIL OFL (textos na pasta).

## Base para o online
Toda jogada passa por `duelo.manda()` e fica gravada em `duelo.ordens`. Refazer as mesmas ordens repete a partida
(conferido em `testes/regras.gd` neste PC). É o que permite jogar contra a gravação de outra pessoa.
Antes do online, conferir se o celular e o PC dão o mesmo resultado, porque as contas usam números quebrados.

## Falta
Arte pintada, som, evolução entre partidas, gravação do progresso e online.

## Celular
Cada envio para a `main` publica as duas versões (`.github/workflows/construir.yml`):
- navegador (iPhone, Android e PC): https://oveelhafps-bit.github.io/Dark-Fort-Duel/
- APK para Android:
https://github.com/oveelhafps-bit/Dark-Fort-Duel/releases/latest
A chave em `android/` serve só para esses APKs de teste. Para a Play Store, criar outra e guardar fora do repositório.
