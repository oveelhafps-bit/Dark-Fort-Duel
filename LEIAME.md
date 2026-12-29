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
- `jogo/`: tela e toque (`principal.gd`), cenário 3D (`cena3d.gd`), partida em 3D (`partida3d.gd`), som (`som.gd`) e progresso guardado (`progresso.gd`). `desenho.gd` ainda desenha os símbolos do painel.
- `arte/cena/` e `som/`: tudo criado por código nosso: `testes/faz_texturas.gd`, `faz_icones3d.gd` e `faz_sons.js`. Mudou um desses, rode de novo.
- `testes/`: `regras.gd` (regras), `simula.gd` (equilíbrio, computador contra computador), `carreira.gd` (ritmo da escada de duelos e da forja) e `fotos.gd` (joga pela tela e tira fotos).
- `fontes/`: Grenze Gotisch e Alegreya Sans, grátis pela licença SIL OFL (textos na pasta).

## Base para o online
Toda jogada passa por `duelo.manda()` e fica gravada em `duelo.ordens`. Refazer as mesmas ordens repete a partida
(conferido em `testes/regras.gd` neste PC). É o que permite jogar contra a gravação de outra pessoa.
Antes do online, conferir se o celular e o PC dão o mesmo resultado, porque as contas usam números quebrados.

## Falta
Online (duelo contra a gravação de outra pessoa).

## Celular
Cada envio para a `main` publica as duas versões (`.github/workflows/construir.yml`):
- navegador (iPhone, Android e PC): https://oveelhafps-bit.github.io/Dark-Fort-Duel/
- APK para Android:
https://github.com/oveelhafps-bit/Dark-Fort-Duel/releases/latest
A chave em `android/` serve só para esses APKs de teste. Para a Play Store, criar outra e guardar fora do repositório.

## Personagens

Esculpidos por código em `testes/esculpe.js` (volumes macios viram casca de triângulos, com cor, metal,
luz própria, sombra nas dobras e quinas gastas em cada ponto). `bash testes/refaz_bonecos.sh C:/pasta`
esculpe, grava em `arte/cena/bonecos/` e fotografa de perto, inclusive as nove técnicas uma a uma.
Versões de cada peça: normal (partida), `_l` (celular fraco) e `_p` (perto, só para ícones; não vai no jogo).
Juntas e movimento ficam em `jogo/boneco3d.gd`; o material, em `jogo/boneco3d.gdshader`.
Depois de mudar um personagem, rode também `testes/faz_icones3d.gd` e `--import`.
Esqueleto e cavaleiro têm peças trocadas conforme o número do monstro (`VARIA`). O traço escuro em volta é
`contorno3d.gdshader`. Versão `_m`: menu e fim de duelo, desenhados por `jogo/palco.gd`.
As quatro torres seguem o mesmo caminho (`TORRES` em `esculpe.js`): `<torre>_<nível>` é o corpo e
`<torre>_peca_<nível>` é o que se mexe (arqueiro, sino, balista); `testes/torres.gd` fotografa todas.
O castelo (`forte_0` torre da chama, `forte_1` torre da frente, `forte_2` muralha) e o `circulo` também; são postos em
campo por `cena3d.gd` (`PARTES_FORTE`) e não têm versão `_l`. Árvore seca, lápides, cruzes e pedras
também são esculpidos; `arvores()` e `soltos()` dizem onde ficam.
Os pinheiros são montados galho por galho em `testes/faz_pinheiros.gd`.
As `_p` não ficam no repositório: `refaz_bonecos.sh` cria de novo.
