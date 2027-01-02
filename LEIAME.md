# Dark Fort Duel

Tower defense medieval sombrio com duelo, para celular na horizontal. Godot 4.8.

## Jogar
Dois cliques em `Jogar Dark Fort Duel.bat`.

## Como é
- Segure 10 ondas sem deixar a chama apagar. Quem apagar primeiro perde; se as duas resistirem, vence a chama maior.
- Matar rende ouro (torres) e almas (monstros mandados para o rival).
- A última melhoria de cada torre é uma escolha entre dois caminhos (`CAMINHOS` em `regras/dados.gd`; `D.num()` devolve o número que vale). As cartas são `arte/menu/caminho_<torre>_<0 ou 1>.jpg`; a cor é `COR_CAMINHO` em `jogo/partida3d.gd`. `testes/caminhos.gd` compara a força dos dois e `testes/fotos_caminhos.gd` fotografa os doze atirando.
- Relíquias (só na escada): nas ondas `RELIQUIA_ONDAS` a partida para e a pessoa escolhe uma de três (`RELIQUIAS` em `regras/dados.gd`; efeito em `Campo.rel()`). A partir do duelo `RELIQUIA_RIVAL` o rival também pega, menos na primeira vez. Cartas: `arte/menu/reliquia_<id>.jpg`. Força de cada uma: `testes/forca_reliquias.gd`; tela: `testes/fotos_reliquias.gd`.
- Seis torres, sete tipos de ataque (quatro por mapa) e chefes: cada um dos dez rivais entra em pessoa na última onda do duelo dele; o Rei Sem Rosto e o Dragão de Ossos ficam para o online e o campo do rival (voa).
- Cada rival da escada tem um golpe só dele (`PODERES`, em `regras/dados.gd`), avisado 2 segundos antes.
- Modos (botão Modos): **Duelo** (a escada), **Guerra** (`regras/guerra.gd`: os dois castelos no mesmo campo, tropas brigam quando se encontram; chefe na onda 6 e na 12; números em `GUERRA`) e **Sem Fim** (`regras/semfim.gd`: ondas sem parar, chefe a cada 5, almas compram preces em vez de ataques; números em `SEMFIM_*` e `PRECES`), **Torre dos Reis** (`regras/torre.gd`: os dez reis em sequência, a chama não volta, uma relíquia entre um e outro; números em `TORRE`) e **Desafio do Dia** (`regras/desafio.gd`: a data escolhe regra, mapa, herói e sorte, iguais para todos; regras em `REGRAS_DIA`; não usa forja nem treino; o dia vira à meia-noite de Brasília). Os três últimos têm um castelo só (`duelo.sozinho`). Só a escada libera rival.
- Heróis (`HEROIS` em `regras/dados.gd`): Guardião, Arqueira (vence o duelo 2) e Mago (vence o duelo 4). Nos duelos online quem luta é sempre o Guardião, e só saem os quatro primeiros mapas: por isso `VERSAO` continua 3.
- Partidas seguidas (o campo tem de começar vazio): `testes/seguidas.gd`.
- Medir modos e heróis: `testes/modos.gd`; regras deles: `testes/regras_modos.gd`; fotos: `testes/fotos_modos.gd`.
- Três missões por dia, iguais para todos, pagas em cinzas (`regras/missoes.gd`).
- O herói anda até onde você tocar, segura até 2 inimigos na estrada e tem 2 poderes.

## Pastas
- `regras/`: a partida, sem nada de tela. Todos os números estão em `dados.gd`.
- `jogo/`: tela e toque (`principal.gd`), cenário 3D (`cena3d.gd`), partida em 3D (`partida3d.gd`), som (`som.gd`) e progresso guardado (`progresso.gd`). `desenho.gd` ainda desenha os símbolos do painel.
- `arte/cena/` e `som/`: tudo criado por código nosso: `testes/faz_texturas.gd` e `faz_sons.js`. Mudou um desses, rode de novo. As pinturas do chão (`arte/cena/pinta_*.jpg`) vêm do gerador local, como as do menu, emendadas para repetir sem marca; quem usa cada uma está em `jogo/climas.gd`.
- `testes/`: `confere.sh` (5 segundos, antes de tudo), `regras.gd` (regras), `simula.gd` (equilíbrio, computador contra computador), `carreira.gd` com `pessoa.gd` (dificuldade da escada para novato, médio e bom; rode `bash testes/roda_carreira.sh`, cerca de 1 minuto; os números de cada rival estão em `ESCADA`, em `regras/dados.gd`) e `fotos.gd` (joga pela tela e tira fotos).
- `fontes/`: Grenze Gotisch e Alegreya Sans, grátis pela licença SIL OFL (textos na pasta).

## Base para o online
Toda jogada passa por `duelo.manda()` e fica gravada em `duelo.ordens`. Refazer as mesmas ordens repete a partida
(conferido em `testes/regras.gd` neste PC). É o que permite jogar contra a gravação de outra pessoa.
Mudou torre, monstro ou número das regras: aumente `VERSAO` em `regras/dados.gd`. O servidor só junta gravações da mesma versão.

## Celular
Cada envio para a `main` publica as duas versões (`.github/workflows/construir.yml`):
- navegador (iPhone, Android e PC): https://oveelhafps-bit.github.io/Dark-Fort-Duel/
- app de Windows com instalador: https://github.com/oveelhafps-bit/Dark-Fort-Duel/releases/latest/download/DarkFortDuel-Instalar.exe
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
`testes/faz_marca.py testes/marca arte` (logotipo, ícone e tela de carregamento, a partir do emblema do dono em `testes/marca/emblema.jpg`) e as tochas, o brilho no metal e as faíscas são `jogo/logo.gdshader`.

## Mapas

O campo de cada duelo está em `MAPA_DO_RIVAL` (`regras/dados.gd`). `MAPAS` são os quatro do online; `EXTRAS` são Cripta Verde, Porto Afundado, Vale da Guerra e Ponte Quebrada; `TODOS` junta os dois.
- Ponte Quebrada tem duas estradas (`caminho` e `caminho2`), que se juntam perto do castelo; cada monstro guarda a sua em `rota`.
- `regras/mapas.gd`: caminho, forte, lugares de torre e onde o Guardião começa.
- `jogo/climas.gd`: cores, céu, luz, lagos, árvores e o que cai do céu, na mesma ordem.
- Mudou caminho, lugar ou lago: rode `testes/faz_texturas.gd` (pinta `arte/cena/chao_N.png`), depois `testes/regras.gd`
  (confere distâncias), `testes/simula.gd -- 40 N` (equilíbrio) e `testes/roda_mapas.sh C:/pasta` (fotos).

As ilustrações das cartas (`arte/menu/carta_*.jpg`) vêm do gerador local; `rostos.jpg` junta os rostos dos dez rivais, recortados das pinturas `tela_r*.jpg`. `jogo/fundo.gdshader` dá vida às pinturas de tela cheia.

## Online (duelo gravado)

- Cada um enfrenta a partida que outra pessoa jogou (`regras/gravacao.gd` repete as ordens). Pontos e ranking ficam no servidor.
- `servidor/`: `servidor.js` (Cloudflare Workers), `esquema.sql` (banco D1), `local.js` (o mesmo servidor no PC) e `teste.js`.
- O endereço fica em `SERVIDOR`, em `jogo/rede.gd`. Vazio, o botão Online não aparece.
- Mudou regra, número ou mapa? Some 1 em `VERSAO`, em `regras/dados.gd`: as gravações antigas saem de cena.
- Ranking do Sem Fim: tabela `semfim` e caminhos `/semfim/abre`, `/semfim/fecha` e `/semfim/painel`. O servidor confere pelo relógio dele se a onda era possível. Tabela nova: rode `npx wrangler d1 execute dark-fort-duel --remote --file esquema.sql` antes do deploy.
- Ranking do Desafio do Dia: tabela `desafio` e caminhos `/desafio/abre`, `/desafio/fecha` e `/desafio/painel`; vale só o dia de hoje.
- Publicar o servidor: `cd servidor && npm install && npx wrangler deploy`. Conferir o que está no ar: `node servidor/no_ar.js <endereço>`.
- Pente fino: `testes/macaco.gd -- C:/pasta semente [segundos]` toca ao acaso em todas as telas e cobra regras que nunca podem quebrar;
  `testes/pente.gd` fotografa todas as telas com o recorte de câmera do iPhone; `testes/custo.gd` mede quanto pesa cada quadro.
- Testar tudo no PC: `bash testes/roda_online.sh C:/pasta` (cerca de 1 minuto).
- Guarda apelido sorteado, pontos, partidas e, para quem criar, a conta (login, prova da senha e progresso; nada de e-mail). O servidor confia no resultado que o jogo manda: há travas simples, não impede trapaça de quem entende do assunto.

## Treino, Build, reis que crescem e Guerra online

- **Treino:** o herói que luta ganha experiência em qualquer modo. São 10 níveis (4% de vida e dano cada) e três dons (níveis 3, 6 e 9), cada um com duas escolhas que podem ser trocadas. Não vale nas partidas online. Números em `regras/dados.gd` (`TREINO_*`, `DONS`).
- **Build** (carta do herói no menu, abre depois do Duelo 2): herói, quatro das seis torres, uma arma (`ARMAS`) e um selo (`SELOS`); três builds guardadas. Armas e selos vêm de duelos vencidos e de reis da Torre. Vale em Duelo, Guerra, Sem Fim e Torre; no online e no Desafio do Dia não entra. A primeira arma não muda nada. As armas em 3D são braços trocados (`armas1..3` em `testes/esculpe.js`, `VARIA` em `jogo/boneco3d.gd`). Comparar builds: `bash testes/roda_builds.sh arma|selo|torres`.
- **Reis que crescem** (no lugar do antigo Difícil): `D.evolucao` soma forja, nível do herói e Build, e a tropa e a forja do rival sobem junto (`EVOLUI`), menos do que a pessoa ganhou. Do Duelo 3 em diante o rei tem mais vida e, com metade dela, enfurece e alterna o poder com outro (`REI`, `FURIAS`). A força de cada rei está em `DUREZA_REI`, medida para a vitória de primeira cair sempre. Medir: `roda_carreira.sh` (a escada toda), `roda_dureza.sh` (acha o número de cada rei), `roda_evoluido.sh` (evoluir ajuda?), `torre_mede.gd`. Mexeu em arma, forja ou treino: medir de novo. No online o rival não cresce.
- **Guerra online:** mesma ideia do Duelo gravado, no campo da Guerra. Usa `VERSAO_GUERRA` (1000 para cima); mudou número ou regra da Guerra, suba essa versão. Os pontos são os mesmos do Duelo. Publicar o servidor antes do jogo.
- Testes: `testes/regras_novas.gd`, `testes/fotos_novas.gd`, `bash testes/roda_online.sh C:/pasta 8792 online_guerra`.
- **Forja em duas páginas**: 18 itens em `FORJA`; a segunda página (`NOVOS`, aba Arsenal) guarda em `vale` o efeito por nível, lido por `campo.fj(id)`. Item da segunda página pesa menos no crescimento do rei (`FORJA_PESO_NOVO`), e pesa mais conforme se acumulam. Item novo: pôr também na lista `FORJA` de `servidor/servidor.js` (publicar o servidor ANTES do site) e a carta `arte/menu/carta_<id>.jpg`. Medir: `bash testes/roda_forja.sh [pessoas] [reis] ["jeito:níveis ..."]` (jeito `mais_<item>` mede um item só). Telas: `testes/forja_tela.gd`. As estacas do Espinheiro são `estaca` em `testes/reis.js`.
- **Item lendário** (antes "Forja Dourada"): o item no nível 10 ganha um poder (`LENDAS` em `regras/dados.gd`, `campo.lenda(id)`). A torre mantém as cores e ganha acabamento melhor e uma coroa girando em cima (`lenda` em `boneco3d.gdshader`) e solta um tiro especial a cada `LENDA_TIRO` disparos; os outros itens têm efeito próprio. Cada poder conta `LENDA_PESO` níveis a mais no crescimento do rei. O rei também ganha o poder quando a forja dele chega ao 10. Medir quem junta tudo num item só: `bash testes/roda_forja.sh 14 8,12,20 "foca:20 foca:40"`.
- **Menu em movimento**: tudo em `_move_menu` (`principal.gd`): a pintura "olha" para o cursor (`olhar`), a troca de tela desliza e acende (`_FUNDURA` diz o lado), a pintura nova queima a antiga (`fundo.gdshader`, pela transparência), e a luta entra por um portão (`_pelo_portao`; a partida é montada com ele fechado). Nos testes o portão fica desligado (`portao_vivo`). Testar e filmar: `testes/menu_vivo.gd`.
- **Cursor**: `arte/menu/cursor.png` e `cursor_aperta.png`, trocados em `_poe_cursor`. Só fora do celular.
- **Atalhos do PC** (`_atalho`): 1 a 4 tropas, 5 e 6 magias (o segundo 6 solta no cursor), 7 velocidade, 8 rival; com o menu de um círculo aberto, 1 em diante escolhe a carta (vender só no clique); relíquias 1 a 3. Vale o teclado numérico. Testar: `testes/teclas.gd`.
- **App de PC**: predefinição "Windows Desktop" com a marca `app_pc`; instalador em `instalador/instalador.nsi`, montado no GitHub. A conta usa `jogo/tela_pc.gd` (mesma senha embaralhada da página). O app compara a sua versão com `versao_pc.txt` do site e mostra "Atualizar". No Windows o desenho passa pelo ANGLE. Testar a conta: `bash testes/roda_online.sh C:/pasta 8794 conta_pc`.
- **Tela cheia**: o app abre em tela cheia (`window/size/mode.app_pc=3`), F11 alterna, e o botão da porta sai do jogo (dois cliques). Nos testes, `no_app = true` mostra os botões do app. Fotos: `testes/pc_tela.gd`.
- **Repetir a fase**: cada vitória num duelo faz ele voltar mais difícil (`REPETE` em `regras/dados.gd`: +12% de vida na tropa, +2 de forja no rival, +10% de cinzas, até o dobro). Perder não muda nada. Guardado em `repete` no progresso. Testes: `testes/repete.gd` e, para a dificuldade, `testes/repete_mede.gd`.
- **Atualização por dentro do app** (`jogo/atualiza.gd`): o site publica `versao_pc.json` e `DarkFortDuel-N.pck`; o app baixa só o pacote, confere a soma, monta a pasta `novo` ao lado, abre a versão nova por cima e a antiga fecha quando a nova aparece. Depois a nova troca o pacote da pasta principal. Mudou a versão do Godot? O campo `motor` faz o botão abrir o instalador. Fotos das fases: `testes/atualiza_tela.gd`. O programa publicado não aceita `--main-pack`.
- **Números ao passar o mouse** (`jogo/ficha.gd` faz a conta, `_embaixo_do_rato` no `principal.gd` acha o alvo; só com mouse): torres, cartas de construir e melhorar, monstros, herói, magias, tropas, preces, relíquias, castelo, Forja, heróis, armas, torres e selos da Build. A ficha só lê as regras. Mudou uma conta no `campo.gd`? Mude a ficha e rode `testes/ficha.gd`, que compara cada número com o que o campo faz. Telas: `testes/ficha_tela.gd` e `ficha_guerra.gd`.
- **Discord** (`jogo/discord.gd`, só no app de PC): fala com o Discord aberto pelo cano `discord-ipc-N`. Precisa do número do aplicativo (público) em `APP_ID`; vazio fica desligado. O nome do adversário online não vai. Testar: `bash testes/roda_discord.sh`.
- **Dificuldade sempre crescente** (regra do jogo): cada onda pesa mais que a anterior em todo modo sem internet (`duelo.crescente`, `peso_da_onda`, `CRESCE`). No online fica desligado, porque as gravações foram jogadas sem isso. A curva do Sem Fim é `peso_semfim`. Medir: `testes/crescente.gd`, `bash testes/roda_carreira.sh` e `bash testes/roda_semfim.sh [forja] [pessoas] [semfim, torre ou desafio] ["mapas ou dias"]`.
- **Sem engasgo**: `Partida3D.alivia` só pode mudar no meio da luta o que não refaz material (desligar sombra travava 0,8 s; religar o brilho, 0,09 s): por isso a sombra sai pelo `shadow_caster_mask` e a qualidade só sobe no começo da partida (`nova_chance`). No celular o campo é desenhado com no máximo 860 linhas (`_resolucao`). As cartas são lidas antes (`_enche_fila`). Medir no PC: `testes/engasgo.gd`; no navegador trava mais, então confira pelo link.
- **Música e narrador**: `som/musica_*.wav` (ACE-Step 1.5, licença MIT, emendadas por `testes/faz_musica.py`) e `som/voz_*.wav` (Kokoro, licença Apache-2.0, por `testes/faz_voz.py`); as duas ferramentas ficam em C:/FerramentasIA. As músicas precisam de `edit/loop_mode=2` no `.import`. No navegador todos os sons são preparados ao abrir. Testar: `testes/sons.gd`.
- **Opções**: engrenagem no menu e botão na pausa (`estado = "opcoes"`, `opcoes_de` diz de onde veio). Volumes em `progresso.sons`, imagem em `progresso.grafico` (auto, bonita, leve; fora do auto `cena.fixo` impede a troca sozinha), tremor em `progresso.treme`. Testar: `testes/opcoes.gd`.
- **Fumaça e lascas**: `_fumaca`, `_poeira`, `_voa_lasca` e `_estrela` em `partida3d.gd` (material `fumaca3d.gdshader`); a quantidade cai com `leveza`. Veneno, fogo e gelo no corpo vão em `estado` (INSTANCE_CUSTOM), não na cor da cópia. Ver: `testes/impactos.gd` (golpes) e `testes/vitrine.gd` (cena fixa para antes e depois).
- **Torres no último nível**: `_final` em `partida3d.gd` desenha a marca de cada um dos 12 caminhos (some só no nível 3 de leveza) e `_coluna` a luz de quando a torre chega lá. Ver: `testes/torres_finais.gd`; os oito monstros de perto: `testes/monstros.gd`.
- **Contas** (login e senha, só no navegador; obrigatórias para jogar: `obrigatorio` em `jogo/conta.gd`; se o servidor cair, a janela oferece jogar sem conta daquela vez): `jogo/tela_conta.gd` é a janela em HTML, `jogo/conta.gd` leva e traz o progresso, tabelas `contas` e `sessoes` no servidor (caminhos `/conta/...`). A senha vira uma prova no próprio aparelho (PBKDF2) e nunca sai dele. Som, imagem e tremor não vão para a conta. Dois aparelhos ao mesmo tempo: fica o progresso que andou mais (`Progresso.avanco`). Sem e-mail não há como recuperar senha. Testar: `bash testes/roda_online.sh C:/pasta 8793 conta`; a janela só pelo navegador.
- **Quantos jogadores**: a conta com `dono = 1` vê os números na janela da conta. Só se liga no banco: `UPDATE contas SET dono = 1 WHERE login = '...'`. Quem joga sem conta e nunca abriu o Online não aparece.
- **Virar app**: botão no menu do celular com o passo a passo (iPhone e Android); some quando o jogo já foi aberto pelo ícone. No iPhone o app guarda tudo separado do Safari: quem quer levar o progresso precisa da conta.
- **Tela de carregando**: `pagina/casca_base.html` é a página (barra, porcentagem, dicas) e `python -I testes/faz_carregando.py` põe a pintura, o brasão e os números dentro dela e grava `pagina/casca.html`, que é a usada no site. Até 88% é o que já baixou; o resto é o jogo abrindo; `principal.gd` chama `dfdPronto()` quando o menu já foi desenhado, e só aí ela sai.
- **Botões de magia**: `_botao_magia` em `principal.gd`, com `arte/menu/aro_magia.png` e `poder_<magia>.jpg`. Fotos dos três heróis em todos os estados: `testes/botoes.gd`.
- **Reis**: esculpidos em `testes/reis.js` (`node testes/esculpe.js <rei> [peça,peça]`); fotos dos dez com `testes/rivais.gd` (`perto` mostra só os rostos).
- **Peso no celular**: as malhas `_l` saem de `testes/emagrece.js` (chamado por `testes/faz_bonecos.gd`); contar com `testes/triangulos.gd`. `driver/depth_prepass` fica desligado: no Safari cada peça era desenhada duas vezes. Se faltar fôlego, `Partida3D` primeiro baixa a definição do campo (`APERTOS`, vale até na imagem Bonita) e só depois corta efeitos (só no automático). No painel, nada de `StyleBoxFlat` nem polígono grande a cada quadro: use `_vidro`/`A.placa` (textura esticada) e `_quadro` (recorte guardado), senão o Safari refaz tudo 60 vezes por segundo.
- **Testar sem incomodar**: `nice -n 19`, `--audio-driver Dummy --max-fps 60`, um teste por vez.
