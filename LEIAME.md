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
- `arte/cena/` e `som/`: tudo criado por código nosso: `testes/faz_texturas.gd` e `faz_sons.js`. Mudou um desses, rode de novo. As pinturas do chão (`arte/cena/pinta_*.jpg`) vêm do gerador local, como as do menu, emendadas para repetir sem marca; quem usa cada uma está em `jogo/climas.gd`.
- `testes/`: `regras.gd` (regras), `simula.gd` (equilíbrio, computador contra computador), `carreira.gd` com `pessoa.gd` (dificuldade da escada para novato, médio e bom; rode `bash testes/roda_carreira.sh`, cerca de 1 minuto; os números de cada rival estão em `ESCADA`, em `regras/dados.gd`) e `fotos.gd` (joga pela tela e tira fotos).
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
Depois de mudar um personagem, rode também `--import`.
Esqueleto e cavaleiro têm peças trocadas conforme o número do monstro (`VARIA`). O traço escuro em volta é
`contorno3d.gdshader`.
As quatro torres seguem o mesmo caminho (`TORRES` em `esculpe.js`): `<torre>_<nível>` é o corpo e
`<torre>_peca_<nível>` é o que se mexe (arqueiro, sino, balista); `testes/torres.gd` fotografa todas.
O castelo (`forte_0` torre da chama, `forte_1` torre da frente, `forte_2` muralha) e o `circulo` também; são postos em
campo por `cena3d.gd` (`PARTES_FORTE`) e não têm versão `_l`. Árvore seca, lápides, cruzes e pedras
também são esculpidos; `arvores()` e `soltos()` dizem onde ficam.
Os pinheiros e as outras plantas são montados galho por galho em `testes/faz_plantas.gd`.
As `_p` não ficam no repositório: `refaz_bonecos.sh` cria de novo.

## Menu

`arte/menu/` (também usado no painel da partida): `tela_r1` a `tela_r10` são os dez rivais, `tela_heroi` a vitória e `tela_forja` a Forja; pinturas e peças feitas no gerador local (FLUX.1-schnell, licença Apache 2.0) e recortadas; `logo.png` sai de
`testes/faz_logo.gd` e o fogo do nome é `jogo/logo.gdshader`.

## Mapas

Cada duelo é num campo (duelo 1 no primeiro mapa, 2 no segundo, e recomeça depois do último).
- `regras/mapas.gd`: caminho, forte, lugares de torre e onde o Guardião começa.
- `jogo/climas.gd`: cores, céu, luz, lagos, árvores e o que cai do céu, na mesma ordem.
- Mudou caminho, lugar ou lago: rode `testes/faz_texturas.gd` (pinta `arte/cena/chao_N.png`), depois `testes/regras.gd`
  (confere distâncias), `testes/simula.gd -- 40 N` (equilíbrio) e `testes/roda_mapas.sh C:/pasta` (fotos).

As ilustrações das cartas (`arte/menu/carta_*.jpg`) vêm do gerador local; `rostos.jpg` junta os rostos dos dez rivais, recortados das pinturas `tela_r*.jpg`. `jogo/fundo.gdshader` dá vida às pinturas de tela cheia.
